import 'package:flutter_test/flutter_test.dart';
import 'package:ingatin/models/reminder_item.dart';
import 'package:ingatin/providers/reminder_provider.dart';
import 'package:ingatin/services/db_service.dart';
import 'package:ingatin/services/notification_service.dart';
import 'package:ingatin/utils/time_text.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:ingatin/services/widget_sync_service.dart';

void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));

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

  test('relative time reads like a countdown', () {
    final now = DateTime(2026, 11, 26, 10, 0);
    expect(relativeTime(now.add(const Duration(minutes: 25)), now: now).text, 'Sisa 25 menit');
    expect(relativeTime(now.add(const Duration(hours: 1, minutes: 30)), now: now).text, 'Sisa 1 jam 30 menit');
    expect(relativeTime(now.subtract(const Duration(hours: 2)), now: now).urgency, Urgency.overdue);
    expect(relativeTime(DateTime(2026, 11, 27, 18, 0), now: now).text, 'Besok, 18:00');
    expect(relativeTime(now, completed: true, now: now).text, 'Selesai');
  });

  test('widget rows flag overdue and near deadlines', () {
    final now = DateTime(2026, 11, 26, 10, 0);
    final overdue = WidgetSyncService.row(base.copyWith(scheduledAt: DateTime(2026, 11, 26, 9, 0)), now);
    expect(overdue.alert, isTrue);
    expect(overdue.meta, 'Terlewat · Deadline');
    expect(overdue.day, 'Hari ini');
    final later = WidgetSyncService.row(
      base.copyWith(type: ReminderType.today, priority: 'Rendah', scheduledAt: DateTime(2026, 11, 27, 8, 0)),
      now,
    );
    expect(later.alert, isFalse);
    expect(later.day, 'Besok');
    expect(later.meta, 'Kegiatan · Rendah');
  });

  test('deadline sections put overdue first and finished ones apart', () {
    final provider = ReminderProvider(
      db: DbService.instance,
      notifications: NotificationService.instance,
      widgetSync: WidgetSyncService(),
    );
    final now = DateTime.now();
    provider.items = [
      base.copyWith(id: 1, scheduledAt: now.subtract(const Duration(hours: 3))),
      base.copyWith(id: 2, scheduledAt: now.add(const Duration(days: 3))),
      base.copyWith(id: 3, scheduledAt: now.add(const Duration(days: 30))),
      base.copyWith(id: 4, scheduledAt: now.add(const Duration(days: 2)), isCompleted: true),
    ];
    final sections = provider.deadlineSections();
    expect(sections.first.label, 'Terlewat');
    expect(sections.first.items.single.id, 1);
    expect(sections.map((s) => s.label), containsAll(['7 hari ke depan', 'Nanti']));
    expect(provider.completedDeadlines().single.id, 4);
    expect(provider.nextDeadline?.id, 1);
  });

  test('focus countdown does not repeat "Besok"', () {
    final now = DateTime(2026, 11, 26, 20, 0);
    expect(focusCountdown(DateTime(2026, 11, 27, 23, 0), now: now), 'Sisa 27 jam');
    expect(focusCountdown(DateTime(2026, 11, 26, 20, 25), now: now), 'Sisa 25 menit');
  });
}
