import '../models/reminder_item.dart';

const dayShort = {1: 'Sen', 2: 'Sel', 3: 'Rab', 4: 'Kam', 5: 'Jum', 6: 'Sab', 7: 'Min'};

int _daysInMonth(int year, int month) => DateTime(year, month + 1, 0).day;

// Same wall-clock time on another date; day overflow (31 Feb) clamps to the month's last day.
DateTime _onDate(DateTime time, int year, int month, int day) {
  final clamped = day.clamp(1, _daysInMonth(year, month));
  return DateTime(year, month, clamped, time.hour, time.minute);
}

// The first occurrence strictly after [after], or null when the repeat has ended.
DateTime? nextOccurrence(ReminderItem item, DateTime after) {
  final base = item.scheduledAt;
  DateTime? next;
  switch (item.repeat) {
    case Repeat.daily:
    case Repeat.weekdays:
    case Repeat.weekly:
      final days = switch (item.repeat) {
        Repeat.weekdays => const [1, 2, 3, 4, 5],
        Repeat.weekly => item.repeatDays.isEmpty ? [base.weekday] : item.repeatDays,
        _ => const [1, 2, 3, 4, 5, 6, 7],
      };
      final start = after.isBefore(base) ? base.subtract(const Duration(days: 1)) : after;
      for (var offset = 0; offset <= 8; offset++) {
        final day = DateTime(start.year, start.month, start.day + offset, base.hour, base.minute);
        if (day.isAfter(after) && !day.isBefore(base) && days.contains(day.weekday)) {
          next = day;
          break;
        }
      }
    case Repeat.monthly:
      for (var offset = 0; offset <= 24; offset++) {
        final candidate = _onDate(base, base.year, base.month + offset, base.day);
        // DateTime normalises month 13 to January of the next year.
        if (candidate.isAfter(after)) {
          next = candidate;
          break;
        }
      }
    default:
      return null;
  }
  final until = item.repeatUntil;
  if (next == null) return null;
  if (until != null && next.isAfter(DateTime(until.year, until.month, until.day, 23, 59, 59))) return null;
  return next;
}

// "Selesai" on a repeating reminder moves it to the next time instead of closing it.
ReminderItem completeOnce(ReminderItem item, DateTime now) {
  if (item.isRepeating) {
    final from = item.scheduledAt.isAfter(now) ? item.scheduledAt : now;
    final next = nextOccurrence(item, from);
    if (next != null) {
      return item.copyWith(
        scheduledAt: next,
        snoozedUntil: null,
        subtasks: item.subtasks.map((s) => s.copyWith(isCompleted: false)).toList(),
      );
    }
  }
  return item.copyWith(isCompleted: true, completedAt: now, snoozedUntil: null);
}

String repeatLabel(ReminderItem item) {
  switch (item.repeat) {
    case Repeat.daily:
      return 'Setiap hari';
    case Repeat.weekdays:
      return 'Hari kerja';
    case Repeat.weekly:
      final days = (item.repeatDays.isEmpty ? [item.scheduledAt.weekday] : [...item.repeatDays])..sort();
      return 'Setiap ${days.map((d) => dayShort[d]).join(', ')}';
    case Repeat.monthly:
      return 'Setiap tanggal ${item.scheduledAt.day}';
    default:
      return '';
  }
}
