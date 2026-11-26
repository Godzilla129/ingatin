import 'package:flutter_test/flutter_test.dart';
import 'package:ingatin/models/reminder_item.dart';
import 'package:ingatin/services/widget_sync_service.dart';

void main() {
  final due = DateTime(2026, 12, 1, 23, 59);
  final base = ReminderItem(
    id: 7,
    title: 'Laporan praktikum',
    notes: 'Bab 3 dan 4',
    type: ReminderType.deadline,
    priority: 'Tinggi',
    scheduledAt: due,
  );

  test('copyWith keeps notes unless they are cleared on purpose', () {
    expect(base.copyWith(isCompleted: true).notes, 'Bab 3 dan 4');
    expect(base.copyWith(notes: null).notes, isNull);
  });

  test('snoozing never moves the deadline itself', () {
    final snoozed = base.copyWith(snoozedUntil: DateTime.now().add(const Duration(minutes: 15)));
    expect(snoozed.scheduledAt, due);
    expect(snoozed.isSnoozed, isTrue);
    expect(snoozed.copyWith(snoozedUntil: null).isSnoozed, isFalse);
  });

  test('a completed reminder is never shown as snoozed', () {
    final item = base.copyWith(isCompleted: true, snoozedUntil: DateTime.now().add(const Duration(minutes: 5)));
    expect(item.isSnoozed, isFalse);
  });

  test('toMap and fromMap round-trip every field', () {
    final original = base.copyWith(
      snoozedUntil: DateTime(2026, 11, 30, 10, 15),
      reminderH3: false,
      reminderAtDue: false,
    );
    final restored = ReminderItem.fromMap(original.toMap());
    expect(restored.title, original.title);
    expect(restored.notes, original.notes);
    expect(restored.scheduledAt, original.scheduledAt);
    expect(restored.snoozedUntil, original.snoozedUntil);
    expect(restored.reminderH3, isFalse);
    expect(restored.reminderAtDue, isFalse);
  });

  test('rows from a schema v1 database default the new columns', () {
    final row = base.toMap()
      ..remove('snoozedUntil')
      ..remove('reminderAtDue');
    final restored = ReminderItem.fromMap(row);
    expect(restored.snoozedUntil, isNull);
    expect(restored.reminderAtDue, isTrue);
  });

  test('widget shows the nearest unfinished reminders only', () {
    final items = [
      for (var i = 0; i < 6; i++)
        base.copyWith(id: i, scheduledAt: due.add(Duration(hours: i)), isCompleted: i == 0),
    ];
    final picked = WidgetSyncService.pick(items);
    expect(picked.length, WidgetSyncService.maxRows);
    expect(picked.first.id, 1);
  });
}
