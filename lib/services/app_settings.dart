import 'package:shared_preferences/shared_preferences.dart';

enum AlarmScope { all, high }

// Reminder preferences shared by the app and the notification background isolate.
class AppSettings {
  final AlarmScope alarmScope;
  final int snoozeMinutes;
  final bool quietEnabled;
  // Minutes after midnight.
  final int quietStart;
  final int quietEnd;
  // 0 keeps finished reminders forever.
  final int autoCleanDays;

  const AppSettings({
    this.alarmScope = AlarmScope.all,
    this.snoozeMinutes = 15,
    this.quietEnabled = false,
    this.quietStart = 22 * 60,
    this.quietEnd = 6 * 60,
    this.autoCleanDays = 0,
  });

  static const snoozeChoices = [5, 10, 15, 30];
  static const autoCleanChoices = [0, 7, 30];

  static AppSettings current = const AppSettings();

  Duration get snooze => Duration(minutes: snoozeMinutes);

  bool isQuiet(DateTime time) {
    if (!quietEnabled || quietStart == quietEnd) return false;
    final minute = time.hour * 60 + time.minute;
    // A range like 22:00 to 06:00 wraps past midnight.
    return quietStart < quietEnd
        ? minute >= quietStart && minute < quietEnd
        : minute >= quietStart || minute < quietEnd;
  }

  AppSettings copyWith({
    AlarmScope? alarmScope,
    int? snoozeMinutes,
    bool? quietEnabled,
    int? quietStart,
    int? quietEnd,
    int? autoCleanDays,
  }) {
    return AppSettings(
      alarmScope: alarmScope ?? this.alarmScope,
      snoozeMinutes: snoozeMinutes ?? this.snoozeMinutes,
      quietEnabled: quietEnabled ?? this.quietEnabled,
      quietStart: quietStart ?? this.quietStart,
      quietEnd: quietEnd ?? this.quietEnd,
      autoCleanDays: autoCleanDays ?? this.autoCleanDays,
    );
  }

  Map<String, Object> toJson() => {
    'alarmScope': alarmScope.name,
    'snoozeMinutes': snoozeMinutes,
    'quietEnabled': quietEnabled,
    'quietStart': quietStart,
    'quietEnd': quietEnd,
    'autoCleanDays': autoCleanDays,
  };

  static AppSettings fromJson(Map<String, Object?> json) {
    const d = AppSettings();
    int pick(String key, int fallback, {int min = 0, int max = 24 * 60}) {
      final value = json[key];
      return value is int && value >= min && value <= max ? value : fallback;
    }

    return AppSettings(
      alarmScope: json['alarmScope'] == AlarmScope.high.name ? AlarmScope.high : AlarmScope.all,
      snoozeMinutes: pick('snoozeMinutes', d.snoozeMinutes, min: 1, max: 24 * 60),
      quietEnabled: json['quietEnabled'] == true,
      quietStart: pick('quietStart', d.quietStart, max: 24 * 60 - 1),
      quietEnd: pick('quietEnd', d.quietEnd, max: 24 * 60 - 1),
      autoCleanDays: pick('autoCleanDays', d.autoCleanDays, max: 365),
    );
  }

  static const _prefix = 'settings_';

  static Future<AppSettings> load() async {
    final prefs = await SharedPreferences.getInstance();
    // The background isolate may have a stale cache; read what the app last wrote.
    await prefs.reload();
    final json = <String, Object?>{};
    for (final key in const AppSettings().toJson().keys) {
      json[key] = prefs.get('$_prefix$key');
    }
    current = fromJson(json);
    return current;
  }

  Future<void> save() async {
    current = this;
    final prefs = await SharedPreferences.getInstance();
    for (final MapEntry(:key, :value) in toJson().entries) {
      switch (value) {
        case final int v:
          await prefs.setInt('$_prefix$key', v);
        case final bool v:
          await prefs.setBool('$_prefix$key', v);
        case final String v:
          await prefs.setString('$_prefix$key', v);
      }
    }
  }
}
