class ReminderType {
  static const today = 'today';
  static const deadline = 'deadline';
}

class ReminderItem {
  final int? id;
  final String title;
  final String? notes;
  final String type;
  final String priority;
  final DateTime scheduledAt;
  final bool isCompleted;
  final DateTime? snoozedUntil;
  final bool reminderH3;
  final bool reminderH1;
  final bool reminder2H;
  final bool reminderAtDue;

  const ReminderItem({
    this.id,
    required this.title,
    this.notes,
    required this.type,
    required this.priority,
    required this.scheduledAt,
    this.isCompleted = false,
    this.snoozedUntil,
    this.reminderH3 = true,
    this.reminderH1 = true,
    this.reminder2H = true,
    this.reminderAtDue = true,
  });

  bool get isDeadline => type == ReminderType.deadline;

  bool get isSnoozed =>
      !isCompleted && snoozedUntil != null && snoozedUntil!.isAfter(DateTime.now());

  static const _unset = Object();

  // notes and snoozedUntil use a sentinel so callers can clear them with null.
  ReminderItem copyWith({
    int? id,
    String? title,
    Object? notes = _unset,
    String? type,
    String? priority,
    DateTime? scheduledAt,
    bool? isCompleted,
    Object? snoozedUntil = _unset,
    bool? reminderH3,
    bool? reminderH1,
    bool? reminder2H,
    bool? reminderAtDue,
  }) {
    return ReminderItem(
      id: id ?? this.id,
      title: title ?? this.title,
      notes: identical(notes, _unset) ? this.notes : notes as String?,
      type: type ?? this.type,
      priority: priority ?? this.priority,
      scheduledAt: scheduledAt ?? this.scheduledAt,
      isCompleted: isCompleted ?? this.isCompleted,
      snoozedUntil: identical(snoozedUntil, _unset) ? this.snoozedUntil : snoozedUntil as DateTime?,
      reminderH3: reminderH3 ?? this.reminderH3,
      reminderH1: reminderH1 ?? this.reminderH1,
      reminder2H: reminder2H ?? this.reminder2H,
      reminderAtDue: reminderAtDue ?? this.reminderAtDue,
    );
  }

  Map<String, Object?> toMap() => {
    'id': id,
    'title': title,
    'notes': notes,
    'type': type,
    'priority': priority,
    'scheduledAt': scheduledAt.toIso8601String(),
    'isCompleted': isCompleted ? 1 : 0,
    // Column kept from schema v1; snoozedUntil is the source of truth now.
    'isSnoozed': snoozedUntil != null ? 1 : 0,
    'snoozedUntil': snoozedUntil?.toIso8601String(),
    'reminderH3': reminderH3 ? 1 : 0,
    'reminderH1': reminderH1 ? 1 : 0,
    'reminder2H': reminder2H ? 1 : 0,
    'reminderAtDue': reminderAtDue ? 1 : 0,
  };

  factory ReminderItem.fromMap(Map<String, Object?> map) => ReminderItem(
    id: map['id'] as int?,
    title: map['title'] as String,
    notes: map['notes'] as String?,
    type: map['type'] as String,
    priority: map['priority'] as String,
    scheduledAt: DateTime.parse(map['scheduledAt'] as String),
    isCompleted: (map['isCompleted'] as int? ?? 0) == 1,
    snoozedUntil: map['snoozedUntil'] == null ? null : DateTime.tryParse(map['snoozedUntil'] as String),
    reminderH3: (map['reminderH3'] as int? ?? 1) == 1,
    reminderH1: (map['reminderH1'] as int? ?? 1) == 1,
    reminder2H: (map['reminder2H'] as int? ?? 1) == 1,
    reminderAtDue: (map['reminderAtDue'] as int? ?? 1) == 1,
  );
}
