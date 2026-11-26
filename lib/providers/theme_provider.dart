import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeProvider extends ChangeNotifier {
  // Follows the phone setting until the user picks a mode.
  ThemeMode _mode = ThemeMode.system;
  ThemeMode get mode => _mode;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getBool('dark_mode');
    if (saved == null) return;
    _mode = saved ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
  }

  Future<void> toggle({required bool currentlyDark}) async {
    _mode = currentlyDark ? ThemeMode.light : ThemeMode.dark;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('dark_mode', !currentlyDark);
  }
}
