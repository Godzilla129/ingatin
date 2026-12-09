import 'package:flutter/foundation.dart';

import '../models/reminder_item.dart';
import '../services/app_settings.dart';
import '../services/db_service.dart';
import '../services/notification_service.dart';
import '../services/widget_sync_service.dart';
import '../utils/recurrence.dart';

class ReminderSection {
  final String label;
  final List<ReminderItem> items;
  final bool alert;

  const ReminderSection(this.label, this.items, {this.alert = false});
}

class ReminderProvider extends ChangeNotifier {
  final DbService db;
  final NotificationService notifications;
  final WidgetSyncService widgetSync;

  ReminderProvider({
    required this.db,
    required this.notifications,
    required this.widgetSync,
  });

  List<ReminderItem> items = [];
  bool isLoading = true;
  String? loadError;
  AppSettings settings = AppSettings.current;

  Future<void> load() async {
    isLoading = true;
    loadError = null;
    notifyListeners();
    try {
      settings = await AppSettings.load();
      await _autoClean();
      items = await db.getAll();
    } catch (error) {
      debugPrint('Gagal membaca database: $error');
      loadError = 'Data pengingat tidak bisa dibuka.';
    }
    isLoading = false;
    notifyListeners();
    if (loadError != null) return;
    // Re-arm every alarm on start: covers upgrades from older builds and permissions granted later.
    await notifications.rescheduleAll(items.where((item) => !item.isCompleted).toList());
    await widgetSync.sync(items);
  }

  Future<void> reload() async {
    try {
      items = await db.getAll();
      notifyListeners();
    } catch (error) {
      debugPrint('Gagal memuat ulang: $error');
    }
  }

  Future<void> _autoClean() async {
    if (settings.autoCleanDays <= 0) return;
    final cutoff = DateTime.now().subtract(Duration(days: settings.autoCleanDays));
    for (final id in await db.deleteCompleted(finishedBefore: cutoff)) {
      await notifications.cancelReminder(id);
    }
  }

  Future<void> updateSettings(AppSettings next) async {
    settings = next;
    notifyListeners();
    await next.save();
    // Alarm scope, quiet hours and snooze label are baked into each scheduled notification.
    await rescheduleAll();
  }

  // Title and notes, finished ones included.
  List<ReminderItem> search(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return const [];
    final found = items.where((item) =>
        item.title.toLowerCase().contains(q) ||
        (item.notes?.toLowerCase().contains(q) ?? false) ||
        item.subtasks.any((s) => s.title.toLowerCase().contains(q)));
    final list = found.toList()
      ..sort((a, b) {
        if (a.isCompleted != b.isCompleted) return a.isCompleted ? 1 : -1;
        return a.scheduledAt.compareTo(b.scheduledAt);
      });
    return list;
  }

  static DateTime _day(DateTime value) => DateTime(value.year, value.month, value.day);

  static int _byTime(ReminderItem a, ReminderItem b) => a.scheduledAt.compareTo(b.scheduledAt);

  List<ReminderItem> _sorted(Iterable<ReminderItem> source, {bool newestFirst = false}) {
    final list = source.toList()..sort(_byTime);
    return newestFirst ? list.reversed.toList() : list;
  }

  Iterable<ReminderItem> get _activities => items.where((item) => !item.isDeadline);
  Iterable<ReminderItem> get _deadlines => items.where((item) => item.isDeadline);

  bool get hasActivities => _activities.isNotEmpty;
  bool get hasDeadlines => _deadlines.isNotEmpty;

  List<ReminderItem> get todaysActivities {
    final today = _day(DateTime.now());
    return _activities.where((item) => _day(item.scheduledAt) == today).toList();
  }

  // The first unfinished activity of today that has not passed yet.
  ReminderItem? get nextActivity {
    final now = DateTime.now();
    final candidates = todaysActivities.where((item) => !item.isCompleted && item.scheduledAt.isAfter(now));
    return candidates.isEmpty ? null : _sorted(candidates).first;
  }

  ReminderItem? get nextDeadline {
    final pending = _deadlines.where((item) => !item.isCompleted);
    return pending.isEmpty ? null : _sorted(pending).first;
  }

  // Pending items first, grouped by when they happen; finished ones go to their own list.
  List<ReminderSection> activitySections() {
    final today = _day(DateTime.now());
    final pending = _activities.where((item) => !item.isCompleted);
    return [
      ReminderSection('Belum selesai dari hari sebelumnya',
          _sorted(pending.where((item) => _day(item.scheduledAt).isBefore(today))), alert: true),
      ReminderSection('Hari ini', _sorted(pending.where((item) => _day(item.scheduledAt) == today))),
      ReminderSection('Mendatang', _sorted(pending.where((item) => _day(item.scheduledAt).isAfter(today)))),
    ].where((section) => section.items.isNotEmpty).toList();
  }

  List<ReminderSection> deadlineSections() {
    final now = DateTime.now();
    final today = _day(now);
    final weekEnd = today.add(const Duration(days: 8));
    final pending = _deadlines.where((item) => !item.isCompleted);
    return [
      ReminderSection('Terlewat', _sorted(pending.where((item) => item.scheduledAt.isBefore(now))), alert: true),
      ReminderSection('Hari ini',
          _sorted(pending.where((item) => !item.scheduledAt.isBefore(now) && _day(item.scheduledAt) == today))),
      ReminderSection('7 hari ke depan',
          _sorted(pending.where((item) => _day(item.scheduledAt).isAfter(today) && item.scheduledAt.isBefore(weekEnd)))),
      ReminderSection('Nanti', _sorted(pending.where((item) => !item.scheduledAt.isBefore(weekEnd)))),
    ].where((section) => section.items.isNotEmpty).toList();
  }

  List<ReminderItem> completedActivities() => _sorted(_activities.where((item) => item.isCompleted), newestFirst: true);

  List<ReminderItem> completedDeadlines() => _sorted(_deadlines.where((item) => item.isCompleted), newestFirst: true);

  ReminderItem? byId(int id) {
    for (final item in items) {
      if (item.id == id) return item;
    }
    return null;
  }

  // Overdue deadlines count as urgent: they still need doing.
  int get urgentDeadlineCount {
    final limit = DateTime.now().add(const Duration(hours: 24));
    return _deadlines.where((item) => !item.isCompleted && item.scheduledAt.isBefore(limit)).length;
  }

  int get activeDeadlineCount => _deadlines.where((item) => !item.isCompleted).length;

  void _replace(ReminderItem item) {
    final index = items.indexWhere((element) => element.id == item.id);
    if (index >= 0) items[index] = item;
  }

  // Returns false when the item was saved but a notification could not be scheduled.
  Future<bool> add(ReminderItem item) async {
    final id = await db.insert(item);
    final saved = item.copyWith(id: id);
    items.add(saved);
    notifyListeners();
    final scheduled = await notifications.scheduleReminder(saved);
    await widgetSync.sync(items);
    return scheduled;
  }

  Future<bool> update(ReminderItem item) async {
    await db.update(item);
    _replace(item);
    notifyListeners();
    final scheduled = await notifications.scheduleReminder(item);
    await widgetSync.sync(items);
    return scheduled;
  }

  // A repeating reminder moves to its next time instead of closing; the caller gets the new item.
  Future<ReminderItem> toggleCompleted(ReminderItem item) async {
    final next = item.isCompleted
        ? item.copyWith(isCompleted: false, completedAt: null)
        : completeOnce(item, DateTime.now());
    await update(next);
    return next;
  }

  Future<void> snooze(ReminderItem item, [Duration? duration]) async {
    await update(item.copyWith(snoozedUntil: DateTime.now().add(duration ?? settings.snooze)));
  }

  Future<void> toggleSubtask(ReminderItem item, int index) async {
    final subtasks = [...item.subtasks];
    subtasks[index] = subtasks[index].copyWith(isCompleted: !subtasks[index].isCompleted);
    await update(item.copyWith(subtasks: subtasks));
  }

  // Returns how many were removed.
  Future<int> clearCompleted(String type) async {
    final ids = await db.deleteCompleted(type: type);
    for (final id in ids) {
      await notifications.cancelReminder(id);
    }
    items.removeWhere((item) => ids.contains(item.id));
    notifyListeners();
    await widgetSync.sync(items);
    return ids.length;
  }

  Future<void> importBackup(List<ReminderItem> imported, {required bool replace}) async {
    if (replace) {
      for (final item in items) {
        if (item.id != null) await notifications.cancelReminder(item.id!);
      }
    }
    await db.importAll(imported, replace: replace);
    items = await db.getAll();
    notifyListeners();
    await rescheduleAll();
    await widgetSync.sync(items);
  }

  // The list changes first so a swiped Dismissible is gone before the next frame.
  Future<void> delete(ReminderItem item) async {
    items.removeWhere((element) => element.id == item.id);
    notifyListeners();
    try {
      await db.delete(item.id!);
      await notifications.cancelReminder(item.id!);
    } catch (error) {
      debugPrint('Gagal menghapus: $error');
      await reload();
      rethrow;
    }
    await widgetSync.sync(items);
  }

  Future<void> restore(ReminderItem item) async {
    await db.insert(item);
    items.add(item);
    notifyListeners();
    await notifications.scheduleReminder(item);
    await widgetSync.sync(items);
  }

  Future<int> rescheduleAll() =>
      notifications.rescheduleAll(items.where((item) => !item.isCompleted).toList());
}
