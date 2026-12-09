import 'package:flutter_test/flutter_test.dart';
import 'package:ingatin/models/reminder_item.dart';
import 'package:ingatin/models/subtask_item.dart';
import 'package:ingatin/services/app_settings.dart';
import 'package:ingatin/services/backup_service.dart';
import 'package:ingatin/services/notification_service.dart';
import 'package:ingatin/utils/recurrence.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));
  tearDown(() => AppSettings.current = const AppSettings());

  // 2026-11-27 is a Friday.
  final friday = DateTime(2026, 11, 27, 7, 30);
  ReminderItem activity({String repeat = Repeat.none, List<int> days = const [], String priority = 'Sedang'}) => ReminderItem(
        id: 3,
        title: 'Kuliah Statistika',
        type: ReminderType.today,
        priority: priority,
        scheduledAt: friday,
        repeat: repeat,
        repeatDays: days,
      );

  group('recurrence', () {
    test('daily moves to the next day at the same time', () {
      expect(nextOccurrence(activity(repeat: Repeat.daily), friday), DateTime(2026, 11, 28, 7, 30));
    });

    test('weekdays skip the weekend', () {
      expect(nextOccurrence(activity(repeat: Repeat.weekdays), friday), DateTime(2026, 11, 30, 7, 30));
    });

    test('weekly follows the chosen days', () {
      final item = activity(repeat: Repeat.weekly, days: [2, 5]);
      expect(nextOccurrence(item, friday), DateTime(2026, 12, 1, 7, 30));
    });

    test('monthly clamps to the last day of a short month', () {
      final item = activity(repeat: Repeat.monthly).copyWith(scheduledAt: DateTime(2026, 1, 31, 9));
      expect(nextOccurrence(item, DateTime(2026, 1, 31, 9)), DateTime(2026, 2, 28, 9));
    });

    test('a repeat stops after its end date', () {
      final item = activity(repeat: Repeat.daily).copyWith(repeatUntil: DateTime(2026, 11, 27));
      expect(nextOccurrence(item, friday), isNull);
    });

    test('completing a repeating reminder moves it and resets subtasks', () {
      final item = activity(repeat: Repeat.daily).copyWith(
        subtasks: const [SubtaskItem(title: 'Bawa laptop', isCompleted: true)],
      );
      final next = completeOnce(item, friday.add(const Duration(minutes: 5)));
      expect(next.isCompleted, isFalse);
      expect(next.scheduledAt, DateTime(2026, 11, 28, 7, 30));
      expect(next.subtasks.single.isCompleted, isFalse);
    });

    test('completing a one-off reminder records when it was finished', () {
      final now = friday.add(const Duration(minutes: 5));
      final done = completeOnce(activity(), now);
      expect(done.isCompleted, isTrue);
      expect(done.completedAt, now);
    });

    test('repeat label reads naturally', () {
      expect(repeatLabel(activity(repeat: Repeat.weekly, days: [5, 2])), 'Setiap Sel, Jum');
      expect(repeatLabel(activity(repeat: Repeat.weekdays)), 'Hari kerja');
    });
  });

  group('alarm tone', () {
    test('every main moment rings as an alarm by default', () {
      expect(NotificationService.toneFor(activity(), friday, mainMoment: true), ReminderTone.alarm);
      expect(NotificationService.toneFor(activity(), friday, mainMoment: false), ReminderTone.reminder);
    });

    test('high-only scope keeps medium priority as a normal notification', () {
      AppSettings.current = const AppSettings(alarmScope: AlarmScope.high);
      expect(NotificationService.toneFor(activity(), friday, mainMoment: true), ReminderTone.reminder);
      expect(NotificationService.toneFor(activity(priority: 'Tinggi'), friday, mainMoment: true), ReminderTone.alarm);
    });

    test('quiet hours silence everything except high priority', () {
      AppSettings.current = const AppSettings(quietEnabled: true, quietStart: 22 * 60, quietEnd: 6 * 60);
      final night = DateTime(2026, 11, 27, 23, 15);
      expect(NotificationService.toneFor(activity(), night, mainMoment: true), ReminderTone.quiet);
      expect(NotificationService.toneFor(activity(priority: 'Tinggi'), night, mainMoment: true), ReminderTone.alarm);
      expect(AppSettings.current.isQuiet(DateTime(2026, 11, 28, 5, 59)), isTrue);
      expect(AppSettings.current.isQuiet(DateTime(2026, 11, 28, 6, 0)), isFalse);
    });
  });

  group('settings and backup', () {
    test('settings survive a json round trip and reject bad values', () {
      const custom = AppSettings(alarmScope: AlarmScope.high, snoozeMinutes: 30, quietEnabled: true, autoCleanDays: 7);
      final restored = AppSettings.fromJson(custom.toJson());
      expect(restored.alarmScope, AlarmScope.high);
      expect(restored.snoozeMinutes, 30);
      expect(restored.quietEnabled, isTrue);
      expect(restored.autoCleanDays, 7);
      expect(AppSettings.fromJson({'snoozeMinutes': -4}).snoozeMinutes, 15);
    });

    test('a backup restores reminders with their subtasks and repeat', () {
      final item = ReminderItem(
        id: 9,
        title: 'Laporan praktikum',
        type: ReminderType.deadline,
        priority: 'Tinggi',
        scheduledAt: DateTime(2026, 12, 1, 23, 59),
        repeat: Repeat.weekly,
        repeatDays: const [2],
        subtasks: const [SubtaskItem(title: 'Bab 1', isCompleted: true), SubtaskItem(title: 'Bab 2')],
      );
      final text = BackupService.encode([item], const AppSettings(snoozeMinutes: 10), friday);
      final contents = BackupService.decode(text);
      final restored = contents.reminders.single;
      expect(restored.title, item.title);
      expect(restored.scheduledAt, item.scheduledAt);
      expect(restored.repeatDays, [2]);
      expect(restored.subtasks.map((s) => s.title), ['Bab 1', 'Bab 2']);
      expect(restored.subtasksDone, 1);
      expect(contents.subtaskCount, 2);
      expect(contents.settings?.snoozeMinutes, 10);
    });

    test('a file that is not an IngatIn backup is refused', () {
      expect(() => BackupService.decode('bukan json'), throwsA(isA<BackupFormatException>()));
      expect(() => BackupService.decode('{"app":"lain"}'), throwsA(isA<BackupFormatException>()));
    });
  });
}
