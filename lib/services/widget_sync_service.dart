import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';
import 'package:intl/intl.dart';

import '../models/reminder_item.dart';

class WidgetRow {
  final String time;
  final String day;
  final String title;
  final String meta;
  final bool alert;

  const WidgetRow({required this.time, required this.day, required this.title, required this.meta, required this.alert});
}

class WidgetSyncService {
  static const maxRows = 3;

  static List<ReminderItem> active(List<ReminderItem> items) =>
      items.where((item) => !item.isCompleted).toList()..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));

  static List<ReminderItem> pick(List<ReminderItem> items) => active(items).take(maxRows).toList();

  static DateTime _day(DateTime value) => DateTime(value.year, value.month, value.day);

  static String dayLabel(DateTime when, [DateTime? now]) {
    final today = _day(now ?? DateTime.now());
    final days = (_day(when).difference(today).inHours / 24).round();
    if (days == 0) return 'Hari ini';
    if (days == 1) return 'Besok';
    if (days == -1) return 'Kemarin';
    return DateFormat('EEE d MMM', 'id_ID').format(when);
  }

  static WidgetRow row(ReminderItem item, [DateTime? now]) {
    final reference = now ?? DateTime.now();
    final overdue = item.scheduledAt.isBefore(reference);
    final soon = item.isDeadline && item.scheduledAt.isBefore(reference.add(const Duration(hours: 24)));
    final kind = item.isDeadline ? 'Deadline' : 'Kegiatan';
    return WidgetRow(
      time: DateFormat('HH:mm').format(item.scheduledAt),
      day: dayLabel(item.scheduledAt, reference),
      title: item.title,
      meta: overdue ? 'Terlewat · $kind' : '$kind · ${item.priority}',
      alert: overdue || soon,
    );
  }

  // Returns false when no home-screen widget is installed for this platform build.
  Future<bool> sync(List<ReminderItem> items) async {
    try {
      final pending = active(items);
      final selected = pending.take(maxRows).toList();
      // Stored as strings so the Kotlin side never trips over Int vs Long.
      await HomeWidget.saveWidgetData<String>('widget_count', '${selected.length}');
      await HomeWidget.saveWidgetData<String>(
        'widget_summary',
        pending.isEmpty ? '' : '${pending.length} belum selesai',
      );
      for (var i = 0; i < selected.length; i++) {
        final data = row(selected[i]);
        await HomeWidget.saveWidgetData<String>('widget_time_$i', data.time);
        await HomeWidget.saveWidgetData<String>('widget_day_$i', data.day);
        await HomeWidget.saveWidgetData<String>('widget_title_$i', data.title);
        await HomeWidget.saveWidgetData<String>('widget_meta_$i', data.meta);
        await HomeWidget.saveWidgetData<String>('widget_alert_$i', data.alert ? '1' : '0');
      }
      await HomeWidget.updateWidget(name: 'IngatInWidgetProvider', iOSName: 'IngatInWidget');
      return true;
    } catch (error) {
      debugPrint('Widget tidak diperbarui: $error');
      return false;
    }
  }
}
