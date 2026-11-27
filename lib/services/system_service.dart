import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

// Android-only helpers implemented in MainActivity.kt. Every call returns a safe default elsewhere.
class SystemService {
  SystemService._();
  static final SystemService instance = SystemService._();
  static const _channel = MethodChannel('ingatin/system');

  bool get _android => defaultTargetPlatform == TargetPlatform.android;

  Future<T?> _call<T>(String method, [Map<String, Object?>? args]) async {
    if (!_android) return null;
    try {
      return await _channel.invokeMethod<T>(method, args);
    } on PlatformException catch (error) {
      debugPrint('ingatin/system $method gagal: ${error.message}');
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  Future<String> manufacturer() async => (await _call<String>('manufacturer') ?? '').toLowerCase();

  // Null when unknown (not Android).
  Future<bool?> batteryOptimizationIgnored() => _call<bool>('isIgnoringBatteryOptimizations');

  Future<void> requestIgnoreBatteryOptimization() => _call<void>('requestIgnoreBatteryOptimizations');

  // True when a maker-specific autostart screen opened, false when it fell back to app info.
  Future<bool> openAutostartSettings() async => await _call<bool>('openAutostartSettings') ?? false;

  Future<void> openNotificationSettings() => _call<void>('openNotificationSettings');

  // Returns false when the user cancelled the save dialog.
  Future<bool> saveTextFile(String fileName, String content) async =>
      await _call<bool>('createDocument', {'fileName': fileName, 'content': content}) ?? false;

  // Null when the user cancelled.
  Future<String?> openTextFile() => _call<String>('openDocument');
}

// Phone makers known to stop background alarms unless "autostart" is allowed for the app.
const autostartMakers = {'xiaomi', 'redmi', 'poco', 'oppo', 'realme', 'oneplus', 'vivo', 'iqoo', 'huawei', 'honor', 'infinix', 'tecno', 'itel', 'asus', 'letv'};
