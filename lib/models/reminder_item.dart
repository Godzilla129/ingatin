import 'subtask_item.dart';

class ReminderType {
  static const today = 'today';
  static const deadline = 'deadline';
}

class Repeat {
  static const none = 'none';
  static const daily = 'daily';
  static const weekdays = 'weekdays';
  static const weekly = 'weekly';
  static const monthly = 'monthly';

  static const all = [none, daily, weekdays, weekly, monthly];
}

class ReminderItem {
  final int? id;
  final String title;
  final String? notes;
  final String type;
  final String priority;
  final DateTime scheduledAt;
  final bool isCompleted;
  final DateTime? completedAt;
  final DateTime? snoozedUntil;
  final bool reminderH3;
  final bool reminderH1;
  final bool reminder2H;
  final bool reminderAtDue;
  final int leadMinutes;
  final String repeat;
  // DateTime.weekday numbers (1 = Senin) for weekly repeats.
  final List<int> repeatDays;
  final DateTime? repeatUntil;
  final List<SubtaskItem> subtasks;

  const ReminderItem({
    this.id,
    required this.title,
    this.notes,
    required this.type,
    required this.priority,
    required this.scheduledAt,
    this.isCompleted = false,
    this.completedAt,
    this.snoozedUntil,
    this.reminderH3 = true,
    this.reminderH1 = true,
    this.reminder2H = true,
    this.reminderAtDue = true,
    this.leadMinutes = 0,
    this.repeat = Repeat.none,
    this.repeatDays = const [],
    this.repeatUntil,
    this.subtasks = const [],
  });

  bool get isDeadline => type == ReminderType.deadline;

  bool get isRepeating => repeat != Repeat.none;

  bool get isSnoozed =>
      !isCompleted && snoozedUntil != null && snoozedUntil!.isAfter(DateTime.now());

  int get subtasksDone => subtasks.where((s) => s.isCompleted).length;

  static const _unset = Object();

  // Nullable fields use a sentinel so callers can clear them with null.
  ReminderItem copyWith({
    int? id,
    String? title,
    Object? notes = _unset,
    String? type,
    String? priority,
    DateTime? scheduledAt,
    bool? isCompleted,
    Object? completedAt = _unset,
    Object? snoozedUntil = _unset,
    bool? reminderH3,
    bool? reminderH1,
    bool? reminder2H,
    bool? reminderAtDue,
    int? leadMinutes,
    String? repeat,
    List<int>? repeatDays,
    Object? repeatUntil = _unset,
    List<SubtaskItem>? subtasks,
  }) {
    return ReminderItem(
      id: id ?? this.id,
      title: title ?? this.title,
      notes: identical(notes, _unset) ? this.notes : notes as String?,
      type: type ?? this.type,
      priority: priority ?? this.priority,
      scheduledAt: scheduledAt ?? this.scheduledAt,
      isCompleted: isCompleted ?? this.isCompleted,
      completedAt: identical(completedAt, _unset) ? this.completedAt : completedAt as DateTime?,
      snoozedUntil: identical(snoozedUntil, _unset) ? this.snoozedUntil : snoozedUntil as DateTime?,
      reminderH3: reminderH3 ?? this.reminderH3,
      reminderH1: reminderH1 ?? this.reminderH1,
      reminder2H: reminder2H ?? this.reminder2H,
      reminderAtDue: reminderAtDue ?? this.reminderAtDue,
      leadMinutes: leadMinutes ?? this.leadMinutes,
      repeat: repeat ?? this.repeat,
      repeatDays: repeatDays ?? this.repeatDays,
      repeatUntil: identical(repeatUntil, _unset) ? this.repeatUntil : repeatUntil as DateTime?,
      subtasks: subtasks ?? this.subtasks,
    );
  }

  // Row for the reminders table; subtasks live in their own table.
  Map<String, Object?> toMap() => {
    'id': id,
    'title': title,
    'notes': notes,
    'type': type,
    'priority': priority,
    'scheduledAt': scheduledAt.toIso8601String(),
    'isCompleted': isCompleted ? 1 : 0,
    'completedAt': completedAt?.toIso8601String(),
    // Column kept from schema v1; snoozedUntil is the source of truth now.
    'isSnoozed': snoozedUntil != null ? 1 : 0,
    'snoozedUntil': snoozedUntil?.toIso8601String(),
    'reminderH3': reminderH3 ? 1 : 0,
    'reminderH1': reminderH1 ? 1 : 0,
    'reminder2H': reminder2H ? 1 : 0,
    'reminderAtDue': reminderAtDue ? 1 : 0,
    'leadMinutes': leadMinutes,
    'repeatRule': repeat,
    'repeatDays': repeatDays.isEmpty ? null : repeatDays.join(','),
    'repeatUntil': repeatUntil?.toIso8601String(),
  };

  static DateTime? _date(Object? value) => value is String ? DateTime.tryParse(value) : null;

  factory ReminderItem.fromMap(Map<String, Object?> map, {List<SubtaskItem> subtasks = const []}) {
    final days = map['repeatDays'] as String?;
    final rule = map['repeatRule'] as String?;
    return ReminderItem(
      id: map['id'] as int?,
      title: map['title'] as String,
      notes: map['notes'] as String?,
      type: map['type'] as String,
      priority: map['priority'] as String,
      scheduledAt: DateTime.parse(map['scheduledAt'] as String),
      isCompleted: (map['isCompleted'] as int? ?? 0) == 1,
      completedAt: _date(map['completedAt']),
      snoozedUntil: _date(map['snoozedUntil']),
      reminderH3: (map['reminderH3'] as int? ?? 1) == 1,
      reminderH1: (map['reminderH1'] as int? ?? 1) == 1,
      reminder2H: (map['reminder2H'] as int? ?? 1) == 1,
      reminderAtDue: (map['reminderAtDue'] as int? ?? 1) == 1,
      leadMinutes: map['leadMinutes'] as int? ?? 0,
      repeat: Repeat.all.contains(rule) ? rule! : Repeat.none,
      repeatDays: days == null || days.isEmpty
          ? const []
          : days.split(',').map(int.tryParse).whereType<int>().where((d) => d >= 1 && d <= 7).toList(),
      repeatUntil: _date(map['repeatUntil']),
      subtasks: subtasks,
    );
  }

  // Backup format: the row plus its subtasks, without ids that only mean something on this phone.
  Map<String, Object?> toJson() {
    final map = Map<String, Object?>.from(toMap())..remove('isSnoozed');
    map['subtasks'] = subtasks.map((s) => s.toJson()).toList();
    return map;
  }

  factory ReminderItem.fromJson(Map<String, Object?> json) {
    final subtasks = (json['subtasks'] as List?)
            ?.whereType<Map>()
            .map((s) => SubtaskItem.fromJson(Map<String, Object?>.from(s)))
            .toList() ??
        const <SubtaskItem>[];
    final row = Map<String, Object?>.from(json)..remove('subtasks');
    for (final key in ['isCompleted', 'reminderH3', 'reminderH1', 'reminder2H', 'reminderAtDue']) {
      final value = row[key];
      if (value is bool) row[key] = value ? 1 : 0;
    }
    return ReminderItem.fromMap(row, subtasks: subtasks);
  }
}
