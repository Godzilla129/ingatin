import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/reminder_item.dart';
import '../models/subtask_item.dart';

class DbService {
  DbService._();
  static final DbService instance = DbService._();
  static const schemaVersion = 3;
  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await open(join(await getDatabasesPath(), 'ingatin.db'));
    return _database!;
  }

  // Separate from [database] so tests can open a file with an in-memory factory.
  static Future<Database> open(String path, {DatabaseFactory? factory}) {
    final options = OpenDatabaseOptions(
      version: schemaVersion,
      // Deleting a reminder deletes its subtasks.
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
    return (factory ?? databaseFactory).openDatabase(path, options: options);
  }

  static Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE reminders(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        notes TEXT,
        type TEXT NOT NULL,
        priority TEXT NOT NULL,
        scheduledAt TEXT NOT NULL,
        isCompleted INTEGER NOT NULL,
        isSnoozed INTEGER NOT NULL,
        snoozedUntil TEXT,
        reminderH3 INTEGER NOT NULL,
        reminderH1 INTEGER NOT NULL,
        reminder2H INTEGER NOT NULL,
        reminderAtDue INTEGER NOT NULL DEFAULT 1,
        completedAt TEXT,
        leadMinutes INTEGER NOT NULL DEFAULT 0,
        repeatRule TEXT NOT NULL DEFAULT 'none',
        repeatDays TEXT,
        repeatUntil TEXT
      )
    ''');
    await _createSubtasks(db);
  }

  static Future<void> _createSubtasks(Database db) => db.execute('''
      CREATE TABLE subtasks(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        reminderId INTEGER NOT NULL,
        title TEXT NOT NULL,
        isCompleted INTEGER NOT NULL DEFAULT 0,
        sortOrder INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (reminderId) REFERENCES reminders(id) ON DELETE CASCADE
      )
    ''');

  static Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('ALTER TABLE reminders ADD COLUMN snoozedUntil TEXT');
      await db.execute('ALTER TABLE reminders ADD COLUMN reminderAtDue INTEGER NOT NULL DEFAULT 1');
    }
    if (oldVersion < 3) {
      await db.execute('ALTER TABLE reminders ADD COLUMN completedAt TEXT');
      await db.execute('ALTER TABLE reminders ADD COLUMN leadMinutes INTEGER NOT NULL DEFAULT 0');
      await db.execute("ALTER TABLE reminders ADD COLUMN repeatRule TEXT NOT NULL DEFAULT 'none'");
      await db.execute('ALTER TABLE reminders ADD COLUMN repeatDays TEXT');
      await db.execute('ALTER TABLE reminders ADD COLUMN repeatUntil TEXT');
      await _createSubtasks(db);
      // Older versions never recorded when something was finished; start the auto-clean clock now.
      await db.update('reminders', {'completedAt': DateTime.now().toIso8601String()}, where: 'isCompleted = 1');
    }
  }

  Future<List<ReminderItem>> getAll() async {
    final db = await database;
    final rows = await db.query('reminders', orderBy: 'scheduledAt ASC');
    final subtaskRows = await db.query('subtasks', orderBy: 'reminderId, sortOrder, id');
    final byReminder = <int, List<SubtaskItem>>{};
    for (final row in subtaskRows) {
      byReminder.putIfAbsent(row['reminderId'] as int, () => []).add(SubtaskItem(
            id: row['id'] as int,
            title: row['title'] as String,
            isCompleted: (row['isCompleted'] as int? ?? 0) == 1,
          ));
    }
    return rows.map((row) => ReminderItem.fromMap(row, subtasks: byReminder[row['id']] ?? const [])).toList();
  }

  Future<ReminderItem?> getById(int id) async {
    final db = await database;
    final rows = await db.query('reminders', where: 'id = ?', whereArgs: [id], limit: 1);
    if (rows.isEmpty) return null;
    final subtaskRows = await db.query('subtasks', where: 'reminderId = ?', whereArgs: [id], orderBy: 'sortOrder, id');
    return ReminderItem.fromMap(rows.first,
        subtasks: subtaskRows
            .map((row) => SubtaskItem(
                  id: row['id'] as int,
                  title: row['title'] as String,
                  isCompleted: (row['isCompleted'] as int? ?? 0) == 1,
                ))
            .toList());
  }

  static Future<void> _writeSubtasks(DatabaseExecutor db, int reminderId, List<SubtaskItem> subtasks) async {
    await db.delete('subtasks', where: 'reminderId = ?', whereArgs: [reminderId]);
    for (var i = 0; i < subtasks.length; i++) {
      await db.insert('subtasks', {
        'reminderId': reminderId,
        'title': subtasks[i].title,
        'isCompleted': subtasks[i].isCompleted ? 1 : 0,
        'sortOrder': i,
      });
    }
  }

  static Future<int> _insert(DatabaseExecutor db, ReminderItem item) async {
    final map = item.toMap();
    // Keeping the id lets "Urungkan" restore a deleted row with its original notification ids.
    if (item.id == null) map.remove('id');
    final id = await db.insert('reminders', map, conflictAlgorithm: ConflictAlgorithm.replace);
    await _writeSubtasks(db, id, item.subtasks);
    return id;
  }

  Future<int> insert(ReminderItem item) async {
    final db = await database;
    return db.transaction((txn) => _insert(txn, item));
  }

  Future<void> update(ReminderItem item) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.update('reminders', item.toMap(), where: 'id = ?', whereArgs: [item.id]);
      await _writeSubtasks(txn, item.id!, item.subtasks);
    });
  }

  Future<void> delete(int id) async {
    final db = await database;
    await db.delete('reminders', where: 'id = ?', whereArgs: [id]);
  }

  // Returns the ids removed so their notifications can be cancelled.
  Future<List<int>> deleteCompleted({String? type, DateTime? finishedBefore}) async {
    final db = await database;
    final where = <String>['isCompleted = 1'];
    final args = <Object>[];
    if (type != null) {
      where.add('type = ?');
      args.add(type);
    }
    if (finishedBefore != null) {
      where.add('completedAt IS NOT NULL AND completedAt < ?');
      args.add(finishedBefore.toIso8601String());
    }
    final clause = where.join(' AND ');
    final rows = await db.query('reminders', columns: ['id'], where: clause, whereArgs: args);
    await db.delete('reminders', where: clause, whereArgs: args);
    return rows.map((row) => row['id'] as int).toList();
  }

  // Restore from a backup: ids are assigned fresh so nothing collides with what is already here.
  Future<void> importAll(List<ReminderItem> items, {required bool replace}) async {
    final db = await database;
    await db.transaction((txn) async {
      if (replace) {
        await txn.delete('subtasks');
        await txn.delete('reminders');
      }
      for (final item in items) {
        await _insert(txn, item.withoutId());
      }
    });
  }
}

extension on ReminderItem {
  // copyWith cannot clear a non-nullable-looking id, so rebuild without it.
  ReminderItem withoutId() => ReminderItem(
        title: title,
        notes: notes,
        type: type,
        priority: priority,
        scheduledAt: scheduledAt,
        isCompleted: isCompleted,
        completedAt: completedAt,
        snoozedUntil: snoozedUntil,
        reminderH3: reminderH3,
        reminderH1: reminderH1,
        reminder2H: reminder2H,
        reminderAtDue: reminderAtDue,
        leadMinutes: leadMinutes,
        repeat: repeat,
        repeatDays: repeatDays,
        repeatUntil: repeatUntil,
        subtasks: subtasks,
      );
}
