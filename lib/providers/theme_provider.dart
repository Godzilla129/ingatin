import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../theme/app_palette.dart';

class ThemeProvider extends ChangeNotifier {
  // Follows the phone setting until the user picks a mode.
  ThemeMode _mode = ThemeMode.system;
  AppColor _color = AppColor.indigo;

  ThemeMode get mode => _mode;
  AppColor get color => _color;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _color = AppColor.byName(prefs.getString('theme_color'));
    final savedMode = prefs.getString('theme_mode');
    if (savedMode != null) {
      _mode = ThemeMode.values.firstWhere((m) => m.name == savedMode, orElse: () => ThemeMode.system);
    } else {
      // v1.x stored only a dark/light flag.
      final legacy = prefs.getBool('dark_mode');
      if (legacy != null) _mode = legacy ? ThemeMode.dark : ThemeMode.light;
    }
    notifyListeners();
  }

  Future<void> setColor(AppColor color) async {
    if (color == _color) return;
    _color = color;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('theme_color', color.name);
  }

  Future<void> setMode(ThemeMode mode) async {
    if (mode == _mode) return;
    _mode = mode;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('theme_mode', mode.name);
  }

  Future<void> toggle({required bool currentlyDark}) =>
      setMode(currentlyDark ? ThemeMode.light : ThemeMode.dark);
}
