import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/notification_service.dart';
import '../services/system_service.dart';

enum HealthIssue {
  notifications('Notifikasi IngatIn dimatikan', 'Tanpa izin ini tidak ada pengingat yang muncul.', 'Izinkan'),
  channel('Kategori notifikasi IngatIn dimatikan', 'Alarm atau pengingat dimatikan di pengaturan notifikasi HP.', 'Buka pengaturan'),
  exactAlarm('Alarm tepat waktu belum diizinkan', 'Pengingat bisa terlambat atau tidak muncul.', 'Izinkan'),
  battery('Penghemat baterai membatasi IngatIn', 'HP bisa menghentikan IngatIn sehingga pengingat tidak muncul.', 'Izinkan'),
  autostart('Izinkan IngatIn berjalan otomatis', 'Di HP merek ini, aktifkan "Autostart" atau "Mulai otomatis" untuk IngatIn.', 'Buka pengaturan');

  const HealthIssue(this.title, this.detail, this.action);
  final String title;
  final String detail;
  final String action;
}

// Everything that can stop a scheduled reminder from showing up on this phone.
class HealthProvider extends ChangeNotifier {
  final _notifications = NotificationService.instance;
  final _system = SystemService.instance;
  static const _autostartKey = 'autostart_confirmed';

  bool checked = false;
  List<HealthIssue> issues = const [];
  bool? notificationsOn;
  bool? exactAllowed;
  bool? batteryIgnored;
  bool? channelsBlocked;
  bool needsAutostart = false;
  bool autostartConfirmed = false;

  // Fired when exact alarms become allowed, so inexact alarms get rescheduled as exact.
  VoidCallback? onExactAlarmGranted;

  Future<void> refresh() async {
    final hadExact = exactAllowed;
    final results = await Future.wait<Object?>([
      _notifications.notificationsEnabled(),
      _notifications.canScheduleExact(),
      _system.batteryOptimizationIgnored(),
      _notifications.channelsBlocked(),
      _system.manufacturer(),
      SharedPreferences.getInstance(),
    ]);
    notificationsOn = results[0] as bool?;
    exactAllowed = results[1] as bool?;
    batteryIgnored = results[2] as bool?;
    channelsBlocked = results[3] as bool?;
    final maker = results[4] as String;
    autostartConfirmed = (results[5] as SharedPreferences).getBool(_autostartKey) ?? false;
    needsAutostart = autostartMakers.any(maker.contains);
    issues = [
      if (notificationsOn == false) HealthIssue.notifications,
      if (notificationsOn != false && channelsBlocked == true) HealthIssue.channel,
      if (exactAllowed == false) HealthIssue.exactAlarm,
      if (batteryIgnored == false) HealthIssue.battery,
      if (needsAutostart && !autostartConfirmed) HealthIssue.autostart,
    ];
    checked = true;
    notifyListeners();
    if (hadExact == false && exactAllowed == true) onExactAlarmGranted?.call();
  }

  Future<void> fix(HealthIssue issue) async {
    switch (issue) {
      case HealthIssue.notifications:
        final granted = await _notifications.requestPermissions();
        // After a second "Jangan izinkan" Android stops asking; the settings screen is the only way left.
        if (!granted) await _system.openNotificationSettings();
      case HealthIssue.channel:
        await _system.openNotificationSettings();
      case HealthIssue.exactAlarm:
        await _notifications.requestExactAlarms();
      case HealthIssue.battery:
        await _system.requestIgnoreBatteryOptimization();
      case HealthIssue.autostart:
        await _system.openAutostartSettings();
    }
    await refresh();
  }

  // Autostart cannot be read back, so the user confirms it once.
  Future<void> confirmAutostart() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_autostartKey, true);
    await refresh();
  }
}
