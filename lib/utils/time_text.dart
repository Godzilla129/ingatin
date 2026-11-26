import 'dart:math' as math;

import 'package:intl/intl.dart';

enum Urgency { done, overdue, urgent, soon, later }

class RelativeTime {
  final String text;
  final Urgency urgency;

  const RelativeTime(this.text, this.urgency);
}

DateTime dayOf(DateTime value) => DateTime(value.year, value.month, value.day);

int calendarDaysBetween(DateTime from, DateTime to) =>
    (dayOf(to).difference(dayOf(from)).inHours / 24).round();

// "Sisa 25 menit", "Terlewat 2 jam", "Besok, 08:00", "5 hari lagi".
RelativeTime relativeTime(DateTime due, {bool completed = false, DateTime? now}) {
  if (completed) return const RelativeTime('Selesai', Urgency.done);
  final reference = now ?? DateTime.now();
  final diff = due.difference(reference);
  if (diff.isNegative) {
    final late = reference.difference(due);
    if (late.inMinutes < 60) return RelativeTime('Terlewat ${math.max(1, late.inMinutes)} menit', Urgency.overdue);
    if (late.inHours < 24) return RelativeTime('Terlewat ${late.inHours} jam', Urgency.overdue);
    return RelativeTime('Terlewat ${late.inDays} hari', Urgency.overdue);
  }
  if (diff.inMinutes < 60) return RelativeTime('Sisa ${math.max(1, diff.inMinutes)} menit', Urgency.urgent);
  if (diff.inHours < 24) {
    final minutes = diff.inMinutes % 60;
    final text = minutes == 0 || diff.inHours >= 3
        ? 'Sisa ${diff.inHours} jam'
        : 'Sisa ${diff.inHours} jam $minutes menit';
    return RelativeTime(text, Urgency.urgent);
  }
  final days = calendarDaysBetween(reference, due);
  if (days <= 1) return RelativeTime('Besok, ${DateFormat('HH:mm').format(due)}', Urgency.soon);
  if (days <= 3) return RelativeTime('$days hari lagi', Urgency.soon);
  return RelativeTime('$days hari lagi', Urgency.later);
}

// "Hari ini 13:30", "Besok 08:00", "Jum 28 Nov 23:59".
String whenText(DateTime when, {DateTime? now}) {
  final days = calendarDaysBetween(now ?? DateTime.now(), when);
  final clock = DateFormat('HH:mm').format(when);
  if (days == 0) return 'Hari ini $clock';
  if (days == 1) return 'Besok $clock';
  if (days == -1) return 'Kemarin $clock';
  return '${DateFormat('EEE d MMM', 'id_ID').format(when)} $clock';
}

// whenText already says "Besok", so the countdown next to it gives hours instead of repeating the day.
String focusCountdown(DateTime due, {DateTime? now}) {
  final reference = now ?? DateTime.now();
  final relative = relativeTime(due, now: reference);
  if (!relative.text.startsWith('Besok')) return relative.text;
  return 'Sisa ${due.difference(reference).inHours} jam';
}
