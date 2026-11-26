import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/reminder_item.dart';

class DbService {
  DbService._();
  static final DbService instance = DbService._();
  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    final path = join(await getDatabasesPath(), 'ingatin.db');
    _database = await openDatabase(
      path,
      version: 2,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
    return _database!;
  }

  Future<void> _onCreate(Database db, int version) async {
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
        reminderAtDue INTEGER NOT NULL DEFAULT 1
      )
    ''');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('ALTER TABLE reminders ADD COLUMN snoozedUntil TEXT');
      await db.execute('ALTER TABLE reminders ADD COLUMN reminderAtDue INTEGER NOT NULL DEFAULT 1');
    }
  }

  Future<List<ReminderItem>> getAll() async {
    final db = await database;
    final rows = await db.query('reminders', orderBy: 'scheduledAt ASC');
    return rows.map(ReminderItem.fromMap).toList();
  }

  Future<ReminderItem?> getById(int id) async {
    final db = await database;
    final rows = await db.query('reminders', where: 'id = ?', whereArgs: [id], limit: 1);
    return rows.isEmpty ? null : ReminderItem.fromMap(rows.first);
  }

  Future<int> insert(ReminderItem item) async {
    final db = await database;
    final map = item.toMap();
    // Keeping the id lets "Urungkan" restore a deleted row with its original notification ids.
    if (item.id == null) map.remove('id');
    return db.insert('reminders', map, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> update(ReminderItem item) async {
    final db = await database;
    await db.update('reminders', item.toMap(), where: 'id = ?', whereArgs: [item.id]);
  }

  Future<void> delete(int id) async {
    final db = await database;
    await db.delete('reminders', where: 'id = ?', whereArgs: [id]);
  }
}
