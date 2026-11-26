import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';
import 'package:intl/intl.dart';

import '../models/reminder_item.dart';

class WidgetSyncService {
  static const maxRows = 4;

  static List<ReminderItem> pick(List<ReminderItem> items) {
    final active = items.where((item) => !item.isCompleted).toList()
      ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
    return active.take(maxRows).toList();
  }

  static String timeLabel(ReminderItem item, [DateTime? now]) {
    final reference = now ?? DateTime.now();
    final sameDay = item.scheduledAt.year == reference.year &&
        item.scheduledAt.month == reference.month &&
        item.scheduledAt.day == reference.day;
    return sameDay
        ? DateFormat('HH:mm').format(item.scheduledAt)
        : DateFormat('d MMM HH:mm', 'id_ID').format(item.scheduledAt);
  }

  // Returns false when no home-screen widget is installed for this platform build.
  Future<bool> sync(List<ReminderItem> items) async {
    try {
      final selected = pick(items);
      // Stored as strings so the Kotlin side never trips over Int vs Long.
      await HomeWidget.saveWidgetData<String>('widget_count', '${selected.length}');
      for (var i = 0; i < selected.length; i++) {
        await HomeWidget.saveWidgetData<String>('widget_title_$i', selected[i].title);
        await HomeWidget.saveWidgetData<String>('widget_time_$i', timeLabel(selected[i]));
      }
      await HomeWidget.updateWidget(name: 'IngatInWidgetProvider', iOSName: 'IngatInWidget');
      return true;
    } catch (error) {
      debugPrint('Widget tidak diperbarui: $error');
      return false;
    }
  }
}
