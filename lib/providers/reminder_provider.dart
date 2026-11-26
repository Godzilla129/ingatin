import 'package:flutter/foundation.dart';

import '../models/reminder_item.dart';
import '../services/db_service.dart';
import '../services/notification_service.dart';
import '../services/widget_sync_service.dart';

enum StatusFilter {
  all('Semua'),
  pending('Belum'),
  done('Selesai');

  const StatusFilter(this.label);
  final String label;
}

class ActivityGroups {
  final List<ReminderItem> overdue;
  final List<ReminderItem> today;
  final List<ReminderItem> upcoming;

  const ActivityGroups(this.overdue, this.today, this.upcoming);

  bool get isEmpty => overdue.isEmpty && today.isEmpty && upcoming.isEmpty;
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

  StatusFilter _todayFilter = StatusFilter.all;
  StatusFilter get todayFilter => _todayFilter;
  set todayFilter(StatusFilter value) {
    _todayFilter = value;
    notifyListeners();
  }

  StatusFilter _deadlineFilter = StatusFilter.all;
  StatusFilter get deadlineFilter => _deadlineFilter;
  set deadlineFilter(StatusFilter value) {
    _deadlineFilter = value;
    notifyListeners();
  }

  Future<void> load() async {
    isLoading = true;
    loadError = null;
    notifyListeners();
    try {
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

  static DateTime _day(DateTime value) => DateTime(value.year, value.month, value.day);

  static int _byStatusThenTime(ReminderItem a, ReminderItem b) {
    if (a.isCompleted != b.isCompleted) return a.isCompleted ? 1 : -1;
    return a.scheduledAt.compareTo(b.scheduledAt);
  }

  List<ReminderItem> _applyFilter(Iterable<ReminderItem> source, StatusFilter filter) {
    final Iterable<ReminderItem> filtered = switch (filter) {
      StatusFilter.pending => source.where((item) => !item.isCompleted),
      StatusFilter.done => source.where((item) => item.isCompleted),
      StatusFilter.all => source,
    };
    final result = filtered.toList();
    result.sort(_byStatusThenTime);
    return result;
  }

  Iterable<ReminderItem> get _activities => items.where((item) => !item.isDeadline);

  List<ReminderItem> get todaysActivities {
    final today = _day(DateTime.now());
    return _activities.where((item) => _day(item.scheduledAt) == today).toList();
  }

  ActivityGroups activityGroups() {
    final today = _day(DateTime.now());
    final overdue = _activities.where((item) => !item.isCompleted && _day(item.scheduledAt).isBefore(today));
    final todays = _activities.where((item) => _day(item.scheduledAt) == today);
    final upcoming = _activities.where((item) => _day(item.scheduledAt).isAfter(today));
    return ActivityGroups(
      _applyFilter(overdue, _todayFilter),
      _applyFilter(todays, _todayFilter),
      _applyFilter(upcoming, _todayFilter),
    );
  }

  List<ReminderItem> deadlineItems() =>
      _applyFilter(items.where((item) => item.isDeadline), _deadlineFilter);

  bool get hasDeadlines => items.any((item) => item.isDeadline);

  // Overdue deadlines count as urgent: they still need doing.
  int get urgentDeadlineCount {
    final limit = DateTime.now().add(const Duration(hours: 24));
    return items.where((item) => item.isDeadline && !item.isCompleted && item.scheduledAt.isBefore(limit)).length;
  }

  int get activeDeadlineCount => items.where((item) => item.isDeadline && !item.isCompleted).length;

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

  Future<void> toggleCompleted(ReminderItem item) async {
    await update(item.copyWith(isCompleted: !item.isCompleted, snoozedUntil: null));
  }

  Future<void> snooze(ReminderItem item) async {
    await update(item.copyWith(snoozedUntil: DateTime.now().add(snoozeDuration)));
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
