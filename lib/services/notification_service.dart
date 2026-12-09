import 'dart:ui' show Color, DartPluginRegistrant, IsolateNameServer;

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../models/reminder_item.dart';
import '../utils/recurrence.dart';
import 'app_settings.dart';
import 'db_service.dart';
import 'widget_sync_service.dart';

const dataChangedPortName = 'ingatin_data_changed';
const _actionSnooze = 'SNOOZE';
const _actionComplete = 'COMPLETE';

// Android FLAG_INSISTENT: sound and vibration repeat until the user reacts.
const _flagInsistent = 4;

// Runs in a separate isolate when "Tunda" or "Selesai" is tapped without opening the app.
@pragma('vm:entry-point')
Future<void> notificationActionBackground(NotificationResponse response) async {
  DartPluginRegistrant.ensureInitialized();
  await NotificationService.instance.prepareLocale();
  await AppSettings.load();
  await NotificationService.instance.handleResponse(response);
  IsolateNameServer.lookupPortByName(dataChangedPortName)?.send(null);
}

typedef OpenReminderCallback = void Function(int reminderId, int? notificationId);

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();
  static final FlutterLocalNotificationsPlugin plugin = FlutterLocalNotificationsPlugin();

  static const _icon = 'ic_stat_ingatin';
  static const _accent = Color(0xFF4F46E5);

  // Channel sound and vibration are fixed once created, so new behaviour needs new channel ids.
  static final alarmChannel = AndroidNotificationChannel(
    'ingatin_alarm_v2',
    'Alarm pengingat',
    description: 'Berbunyi dan bergetar terus sampai kamu menanggapinya',
    importance: Importance.max,
    sound: const UriAndroidNotificationSound('content://settings/system/alarm_alert'),
    audioAttributesUsage: AudioAttributesUsage.alarm,
    vibrationPattern: Int64List.fromList([0, 900, 400, 900, 400, 900]),
  );

  static final reminderChannel = AndroidNotificationChannel(
    'ingatin_reminder_v2',
    'Pengingat',
    description: 'Pengingat kegiatan dan deadline, dengan getaran',
    importance: Importance.high,
    vibrationPattern: Int64List.fromList([0, 400, 200, 400]),
  );

  // Quiet hours: the notification still lands in the shade, just without sound or vibration.
  static final quietChannel = AndroidNotificationChannel(
    'ingatin_quiet_v1',
    'Jam sunyi',
    description: 'Pengingat yang jatuh di jam sunyi, tanpa bunyi dan getar',
    importance: Importance.low,
    playSound: false,
    enableVibration: false,
  );

  static const _retiredChannels = ['ingatin_urgent', 'ingatin_normal'];

  VoidCallback? onDataChanged;
  OpenReminderCallback? onOpenReminder;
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
    const android = AndroidInitializationSettings(_icon);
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
    final androidPlugin = _android;
    if (androidPlugin != null) {
      for (final id in _retiredChannels) {
        await androidPlugin.deleteNotificationChannel(channelId: id);
      }
      await androidPlugin.createNotificationChannel(alarmChannel);
      await androidPlugin.createNotificationChannel(reminderChannel);
      await androidPlugin.createNotificationChannel(quietChannel);
    }
  }

  // The reminder the app was cold-started for, when the user tapped a notification or an alarm went full screen.
  Future<(int, int?)?> launchReminder() async {
    final details = await plugin.getNotificationAppLaunchDetails();
    final response = details?.notificationResponse;
    if (details?.didNotificationLaunchApp != true || response == null || response.actionId != null) return null;
    final reminderId = _reminderIdFromPayload(response.payload);
    return reminderId == null ? null : (reminderId, response.id);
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

  // True when the user switched off one of IngatIn's notification categories in system settings.
  Future<bool?> channelsBlocked() async {
    final channels = await _android?.getNotificationChannels();
    if (channels == null) return null;
    const ours = {'ingatin_alarm_v2', 'ingatin_reminder_v2'};
    return channels.any((c) => ours.contains(c.id) && c.importance == Importance.none);
  }

  Future<bool?> requestFullScreen() async => _android?.requestFullScreenIntentPermission();

  Future<void> showTestNotification() async {
    await plugin.show(
      id: 999999,
      title: 'Tes alarm IngatIn',
      body: 'Begini bunyi dan getaran pengingat prioritas tinggi.',
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          alarmChannel.id,
          alarmChannel.name,
          channelDescription: alarmChannel.description,
          icon: _icon,
          color: _accent,
          importance: Importance.max,
          priority: Priority.max,
          category: AndroidNotificationCategory.alarm,
          audioAttributesUsage: AudioAttributesUsage.alarm,
        ),
        iOS: const DarwinNotificationDetails(presentAlert: true, presentSound: true),
      ),
      payload: 'test',
    );
  }

  NotificationDetails _details(String body, ReminderTone tone) {
    final ringing = tone == ReminderTone.alarm;
    final channel = switch (tone) {
      ReminderTone.alarm => alarmChannel,
      ReminderTone.reminder => reminderChannel,
      ReminderTone.quiet => quietChannel,
    };
    final snoozeLabel = 'Tunda ${AppSettings.current.snoozeMinutes} menit';
    return NotificationDetails(
      android: AndroidNotificationDetails(
        channel.id,
        channel.name,
        channelDescription: channel.description,
        icon: _icon,
        color: _accent,
        importance: channel.importance,
        // Android 7 and older have no channels and read these per notification.
        sound: channel.sound,
        playSound: channel.playSound,
        enableVibration: channel.enableVibration,
        vibrationPattern: channel.vibrationPattern,
        priority: ringing ? Priority.max : (tone == ReminderTone.quiet ? Priority.low : Priority.high),
        category: ringing ? AndroidNotificationCategory.alarm : AndroidNotificationCategory.reminder,
        audioAttributesUsage: ringing ? AudioAttributesUsage.alarm : AudioAttributesUsage.notification,
        visibility: NotificationVisibility.public,
        styleInformation: BigTextStyleInformation(body),
        fullScreenIntent: ringing,
        additionalFlags: ringing ? Int32List.fromList(const [_flagInsistent]) : null,
        // An unanswered alarm stops after 10 minutes; the reminder stays in the app as overdue.
        timeoutAfter: ringing ? const Duration(minutes: 10).inMilliseconds : null,
        actions: <AndroidNotificationAction>[
          AndroidNotificationAction(_actionSnooze, snoozeLabel),
          const AndroidNotificationAction(_actionComplete, 'Tandai selesai'),
        ],
      ),
      iOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );
  }

  // Main moments ring as an alarm unless settings or quiet hours say otherwise; early nudges never ring.
  static ReminderTone toneFor(ReminderItem item, DateTime time, {required bool mainMoment}) {
    final settings = AppSettings.current;
    final high = item.priority == 'Tinggi';
    if (settings.isQuiet(time) && !high) return ReminderTone.quiet;
    if (!mainMoment) return ReminderTone.reminder;
    return settings.alarmScope == AlarmScope.all || high ? ReminderTone.alarm : ReminderTone.reminder;
  }

  String _dueText(DateTime due) => DateFormat('EEE d MMM, HH:mm', 'id_ID').format(due);

  String _withNotes(String lead, String? notes) =>
      notes == null || notes.isEmpty ? lead : '$lead. $notes';

  // Notification ids per reminder: id*10 (main / at due), +1 H-3, +2 H-1, +3 2 jam, +4 snooze, +5 lead.
  Future<bool> scheduleReminder(ReminderItem item) async {
    final id = item.id;
    if (id == null) return true;
    await cancelReminder(id);
    if (item.isCompleted) return true;

    final alarms = <int, (DateTime, String, bool)>{};
    final due = item.scheduledAt;
    final clock = DateFormat('HH:mm').format(due);
    if (!item.isDeadline) {
      alarms[id * 10] = (due, _withNotes('Sekarang jam $clock', item.notes), true);
      if (item.leadMinutes > 0) {
        alarms[id * 10 + 5] = (
          due.subtract(Duration(minutes: item.leadMinutes)),
          _withNotes('Mulai ${_leadText(item.leadMinutes)} lagi, jam $clock', item.notes),
          false,
        );
      }
    } else {
      if (item.reminderH3) {
        alarms[id * 10 + 1] = (due.subtract(const Duration(days: 3)), _withNotes('Tenggat 3 hari lagi, ${_dueText(due)}', item.notes), false);
      }
      if (item.reminderH1) {
        alarms[id * 10 + 2] = (due.subtract(const Duration(days: 1)), _withNotes('Tenggat besok, ${_dueText(due)}', item.notes), false);
      }
      if (item.reminder2H) {
        alarms[id * 10 + 3] = (due.subtract(const Duration(hours: 2)), _withNotes('Tenggat 2 jam lagi, jam $clock', item.notes), false);
      }
      if (item.reminderAtDue) {
        alarms[id * 10] = (due, _withNotes('Tenggatnya sekarang', item.notes), true);
      }
    }
    if (item.isSnoozed) {
      alarms[id * 10 + 4] = (item.snoozedUntil!, _withNotes('Pengingat yang kamu tunda', item.notes), true);
    }

    final mode = await _scheduleMode();
    final now = DateTime.now();
    var allScheduled = true;
    for (final MapEntry(key: notificationId, value: (time, body, mainMoment)) in alarms.entries) {
      if (!time.isAfter(now)) continue;
      try {
        await plugin.zonedSchedule(
          id: notificationId,
          title: item.title,
          body: body,
          scheduledDate: tz.TZDateTime.from(time, tz.local),
          notificationDetails: _details(body, toneFor(item, time, mainMoment: mainMoment)),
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

  String _leadText(int minutes) => minutes % 60 == 0 ? '${minutes ~/ 60} jam' : '$minutes menit';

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
    for (var offset = 0; offset <= 5; offset++) {
      await plugin.cancel(id: id * 10 + offset);
    }
  }

  // Stops a ringing notification without touching the reminder's future alarms.
  Future<void> dismiss(int notificationId) => plugin.cancel(id: notificationId);

  int? _reminderIdFromPayload(String? payload) {
    if (payload == null || payload == 'test') return null;
    if (payload.startsWith('r:')) return int.tryParse(payload.substring(2));
    // Payloads scheduled before v1.0 carried the notification id.
    final legacy = int.tryParse(payload);
    return legacy == null ? null : legacy ~/ 10;
  }

  Future<void> handleResponse(NotificationResponse response) async {
    final reminderId = _reminderIdFromPayload(response.payload);
    if (reminderId == null) return;
    final item = await DbService.instance.getById(reminderId);
    if (item == null) return;

    if (response.actionId == _actionSnooze) {
      final snoozed = item.copyWith(snoozedUntil: DateTime.now().add(AppSettings.current.snooze));
      await DbService.instance.update(snoozed);
      await scheduleReminder(snoozed);
    } else if (response.actionId == _actionComplete) {
      // Repeating reminders move to their next time and get their alarms back.
      final done = completeOnce(item, DateTime.now());
      await DbService.instance.update(done);
      await scheduleReminder(done);
    } else {
      return;
    }
    await WidgetSyncService().sync(await DbService.instance.getAll());
  }

  static void _onForegroundResponse(NotificationResponse response) {
    if (response.actionId == null) {
      // A tap on the notification body, or an alarm that opened the app full screen.
      final reminderId = instance._reminderIdFromPayload(response.payload);
      if (reminderId != null) instance.onOpenReminder?.call(reminderId, response.id);
      return;
    }
    instance.handleResponse(response).then((_) => instance.onDataChanged?.call());
  }
}

enum ReminderTone { alarm, reminder, quiet }
