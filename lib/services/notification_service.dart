import 'dart:ui' show DartPluginRegistrant, IsolateNameServer;

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../models/reminder_item.dart';
import 'db_service.dart';
import 'widget_sync_service.dart';

const dataChangedPortName = 'ingatin_data_changed';
const _actionSnooze = 'SNOOZE';
const _actionComplete = 'COMPLETE';
const snoozeDuration = Duration(minutes: 15);

// Runs in a separate isolate when "Tunda" or "Selesai" is tapped without opening the app.
@pragma('vm:entry-point')
Future<void> notificationActionBackground(NotificationResponse response) async {
  DartPluginRegistrant.ensureInitialized();
  await NotificationService.instance.prepareLocale();
  await NotificationService.instance.handleResponse(response);
  IsolateNameServer.lookupPortByName(dataChangedPortName)?.send(null);
}

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();
  static final FlutterLocalNotificationsPlugin plugin = FlutterLocalNotificationsPlugin();

  static const urgentChannel = AndroidNotificationChannel(
    'ingatin_urgent',
    'Prioritas tinggi',
    description: 'Berbunyi seperti alarm untuk pengingat prioritas tinggi',
    importance: Importance.max,
  );

  static const normalChannel = AndroidNotificationChannel(
    'ingatin_normal',
    'Prioritas sedang & rendah',
    description: 'Pengingat biasa untuk kegiatan dan deadline',
    importance: Importance.high,
  );

  VoidCallback? onDataChanged;
  bool _localeReady = false;

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  Future<void> prepareLocale() async {
    if (_localeReady) return;
    tz.initializeTimeZones();
    try {
      final timezoneName = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(timezoneName.identifier));
    } catch (_) {
      tz.setLocalLocation(tz.getLocation('Asia/Jakarta'));
    }
    await initializeDateFormatting('id_ID');
    _localeReady = true;
  }

  Future<void> init() async {
    await prepareLocale();
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    await plugin.initialize(
      settings: const InitializationSettings(android: android, iOS: ios),
      onDidReceiveNotificationResponse: _onForegroundResponse,
      onDidReceiveBackgroundNotificationResponse: notificationActionBackground,
    );
    await _android?.createNotificationChannel(urgentChannel);
    await _android?.createNotificationChannel(normalChannel);
  }

  Future<bool> requestPermissions() async {
    await plugin
        .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()
        ?.requestPermissions(alert: true, badge: true, sound: true);
    final granted = await _android?.requestNotificationsPermission();
    return granted ?? true;
  }

  // Null means the check does not exist on this platform.
  Future<bool?> notificationsEnabled() async => _android?.areNotificationsEnabled();

  Future<bool?> canScheduleExact() async => _android?.canScheduleExactNotifications();

  Future<bool?> requestExactAlarms() async => _android?.requestExactAlarmsPermission();

  Future<void> showTestNotification() async {
    await plugin.show(
      id: 999999,
      title: 'Tes notifikasi IngatIn',
      body: 'Kalau ini muncul dan berbunyi, pengingatmu akan sampai.',
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          urgentChannel.id,
          urgentChannel.name,
          channelDescription: urgentChannel.description,
          importance: Importance.max,
          priority: Priority.max,
        ),
        iOS: const DarwinNotificationDetails(presentAlert: true, presentSound: true),
      ),
      payload: 'test',
    );
  }

  NotificationDetails _details(ReminderItem item) {
    final high = item.priority == 'Tinggi';
    final channel = high ? urgentChannel : normalChannel;
    return NotificationDetails(
      android: AndroidNotificationDetails(
        channel.id,
        channel.name,
        channelDescription: channel.description,
        importance: channel.importance,
        priority: high ? Priority.max : Priority.high,
        category: high ? AndroidNotificationCategory.alarm : AndroidNotificationCategory.reminder,
        actions: const <AndroidNotificationAction>[
          AndroidNotificationAction(_actionSnooze, 'Tunda 15 menit'),
          AndroidNotificationAction(_actionComplete, 'Tandai selesai'),
        ],
      ),
      iOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );
  }

  String _dueText(DateTime due) => DateFormat('EEE d MMM, HH:mm', 'id_ID').format(due);

  String _withNotes(String lead, String? notes) =>
      notes == null || notes.isEmpty ? lead : '$lead. $notes';

  // Notification ids per reminder: id*10 (main / at due), +1 H-3, +2 H-1, +3 2 jam, +4 snooze.
  Future<bool> scheduleReminder(ReminderItem item) async {
    final id = item.id;
    if (id == null) return true;
    await cancelReminder(id);
    if (item.isCompleted) return true;

    final alarms = <int, (DateTime, String)>{};
    final due = item.scheduledAt;
    if (!item.isDeadline) {
      alarms[id * 10] = (due, _withNotes('Jadwal jam ${DateFormat('HH:mm').format(due)}', item.notes));
    } else {
      if (item.reminderH3) {
        alarms[id * 10 + 1] = (due.subtract(const Duration(days: 3)), _withNotes('Tenggat 3 hari lagi, ${_dueText(due)}', item.notes));
      }
      if (item.reminderH1) {
        alarms[id * 10 + 2] = (due.subtract(const Duration(days: 1)), _withNotes('Tenggat besok, ${_dueText(due)}', item.notes));
      }
      if (item.reminder2H) {
        alarms[id * 10 + 3] = (due.subtract(const Duration(hours: 2)), _withNotes('Tenggat 2 jam lagi, jam ${DateFormat('HH:mm').format(due)}', item.notes));
      }
      if (item.reminderAtDue) {
        alarms[id * 10] = (due, _withNotes('Tenggatnya sekarang', item.notes));
      }
    }
    if (item.isSnoozed) {
      alarms[id * 10 + 4] = (item.snoozedUntil!, _withNotes('Pengingat yang kamu tunda', item.notes));
    }

    final mode = await _scheduleMode();
    final now = DateTime.now();
    var allScheduled = true;
    for (final MapEntry(key: notificationId, value: (time, body)) in alarms.entries) {
      if (!time.isAfter(now)) continue;
      try {
        await plugin.zonedSchedule(
          id: notificationId,
          title: item.title,
          body: body,
          scheduledDate: tz.TZDateTime.from(time, tz.local),
          notificationDetails: _details(item),
          androidScheduleMode: mode,
          payload: 'r:$id',
        );
      } catch (error) {
        debugPrint('Gagal menjadwalkan notifikasi $notificationId: $error');
        allScheduled = false;
      }
    }
    return allScheduled;
  }

  // Without the exact-alarm grant, exact scheduling throws; inexact can arrive minutes late but still arrives.
  Future<AndroidScheduleMode> _scheduleMode() async {
    try {
      final exact = await _android?.canScheduleExactNotifications() ?? true;
      return exact ? AndroidScheduleMode.exactAllowWhileIdle : AndroidScheduleMode.inexactAllowWhileIdle;
    } catch (_) {
      return AndroidScheduleMode.inexactAllowWhileIdle;
    }
  }

  Future<int> rescheduleAll(List<ReminderItem> items) async {
    var failed = 0;
    for (final item in items) {
      if (!await scheduleReminder(item)) failed++;
    }
    return failed;
  }

  Future<void> cancelReminder(int id) async {
    for (var offset = 0; offset <= 4; offset++) {
      await plugin.cancel(id: id * 10 + offset);
    }
  }

  int? _reminderIdFromPayload(String? payload) {
    if (payload == null || payload == 'test') return null;
    if (payload.startsWith('r:')) return int.tryParse(payload.substring(2));
    // Payloads scheduled before this version carried the notification id.
    final legacy = int.tryParse(payload);
    return legacy == null ? null : legacy ~/ 10;
  }

  Future<void> handleResponse(NotificationResponse response) async {
    final reminderId = _reminderIdFromPayload(response.payload);
    if (reminderId == null) return;
    final item = await DbService.instance.getById(reminderId);
    if (item == null) return;

    if (response.actionId == _actionSnooze) {
      final snoozed = item.copyWith(snoozedUntil: DateTime.now().add(snoozeDuration));
      await DbService.instance.update(snoozed);
      await scheduleReminder(snoozed);
    } else if (response.actionId == _actionComplete) {
      await DbService.instance.update(item.copyWith(isCompleted: true, snoozedUntil: null));
      await cancelReminder(reminderId);
    } else {
      return;
    }
    await WidgetSyncService().sync(await DbService.instance.getAll());
  }

  static void _onForegroundResponse(NotificationResponse response) {
    instance.handleResponse(response).then((_) => instance.onDataChanged?.call());
  }
}
