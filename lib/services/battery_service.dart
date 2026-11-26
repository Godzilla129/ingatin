import 'package:battery_plus/battery_plus.dart';

class BatteryService {
  final Battery _battery = Battery();

  // Null when the platform cannot report it.
  Future<bool?> isSaverOn() async {
    try {
      return await _battery.isInBatterySaveMode;
    } catch (_) {
      return null;
    }
  }
}
