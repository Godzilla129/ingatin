import 'dart:ui' show Brightness, Color;

// Every text pair here is checked for WCAG AA contrast in test/palette_test.dart.
class Palette {
  final Color primary;
  final Color onPrimary;
  final Color container;
  final Color onContainer;
  final Color background;
  final Color surface;
  final Color text;
  final Color muted;
  final Color outline;

  const Palette({
    required this.primary,
    required this.onPrimary,
    required this.container,
    required this.onContainer,
    required this.background,
    required this.surface,
    required this.text,
    required this.muted,
    required this.outline,
  });
}

enum AppColor {
  indigo(
    'Indigo',
    light: Palette(
      primary: Color(0xFF4F46E5),
      onPrimary: Color(0xFFFFFFFF),
      container: Color(0xFFE0E7FF),
      onContainer: Color(0xFF312E81),
      background: Color(0xFFF8FAFC),
      surface: Color(0xFFFFFFFF),
      text: Color(0xFF0F172A),
      muted: Color(0xFF475569),
      outline: Color(0xFFE2E8F0),
    ),
    dark: Palette(
      primary: Color(0xFFA5B4FC),
      onPrimary: Color(0xFF1E1B4B),
      container: Color(0xFF312E81),
      onContainer: Color(0xFFE0E7FF),
      background: Color(0xFF0F172A),
      surface: Color(0xFF1E293B),
      text: Color(0xFFF1F5F9),
      muted: Color(0xFFCBD5E1),
      outline: Color(0xFF334155),
    ),
  ),
  pink(
    'Pink',
    light: Palette(
      primary: Color(0xFFBE185D),
      onPrimary: Color(0xFFFFFFFF),
      container: Color(0xFFFCE7F3),
      onContainer: Color(0xFF831843),
      background: Color(0xFFFFF5F9),
      surface: Color(0xFFFFFFFF),
      text: Color(0xFF2A1520),
      muted: Color(0xFF6B4A5A),
      outline: Color(0xFFF5D3E3),
    ),
    dark: Palette(
      primary: Color(0xFFF9A8D4),
      onPrimary: Color(0xFF500724),
      container: Color(0xFF5B1A3A),
      onContainer: Color(0xFFFCE7F3),
      background: Color(0xFF1C1218),
      surface: Color(0xFF2B1C24),
      text: Color(0xFFFBEFF5),
      muted: Color(0xFFDDC3CF),
      outline: Color(0xFF4A3341),
    ),
  ),
  peach(
    'Peach',
    light: Palette(
      primary: Color(0xFFC2410C),
      onPrimary: Color(0xFFFFFFFF),
      container: Color(0xFFFFE4D6),
      onContainer: Color(0xFF7C2D12),
      background: Color(0xFFFFF8F3),
      surface: Color(0xFFFFFFFF),
      text: Color(0xFF2B1A12),
      muted: Color(0xFF6B5144),
      outline: Color(0xFFF6D9C8),
    ),
    dark: Palette(
      primary: Color(0xFFFDBA8C),
      onPrimary: Color(0xFF4A1A06),
      container: Color(0xFF5C2A14),
      onContainer: Color(0xFFFFE4D6),
      background: Color(0xFF1C1410),
      surface: Color(0xFF2B201A),
      text: Color(0xFFFBF1EB),
      muted: Color(0xFFDCC6BA),
      outline: Color(0xFF4A372D),
    ),
  ),
  lavender(
    'Lavender',
    light: Palette(
      primary: Color(0xFF6D28D9),
      onPrimary: Color(0xFFFFFFFF),
      container: Color(0xFFEDE9FE),
      onContainer: Color(0xFF4C1D95),
      background: Color(0xFFFAF8FF),
      surface: Color(0xFFFFFFFF),
      text: Color(0xFF1E1530),
      muted: Color(0xFF5B5070),
      outline: Color(0xFFE4DDF7),
    ),
    dark: Palette(
      primary: Color(0xFFC4B5FD),
      onPrimary: Color(0xFF2E1065),
      container: Color(0xFF3F2A6B),
      onContainer: Color(0xFFEDE9FE),
      background: Color(0xFF15121E),
      surface: Color(0xFF221D2E),
      text: Color(0xFFF3F0FA),
      muted: Color(0xFFCFC7E0),
      outline: Color(0xFF3B3350),
    ),
  ),
  mint(
    'Mint',
    light: Palette(
      primary: Color(0xFF0F766E),
      onPrimary: Color(0xFFFFFFFF),
      container: Color(0xFFCCFBF1),
      onContainer: Color(0xFF134E4A),
      background: Color(0xFFF3FBF8),
      surface: Color(0xFFFFFFFF),
      text: Color(0xFF10201D),
      muted: Color(0xFF46605A),
      outline: Color(0xFFD3EDE6),
    ),
    dark: Palette(
      primary: Color(0xFF5EEAD4),
      onPrimary: Color(0xFF042F2E),
      container: Color(0xFF134E4A),
      onContainer: Color(0xFFCCFBF1),
      background: Color(0xFF0E1816),
      surface: Color(0xFF182622),
      text: Color(0xFFEEF8F5),
      muted: Color(0xFFBFD6D0),
      outline: Color(0xFF2E443F),
    ),
  ),
  sky(
    'Biru Langit',
    light: Palette(
      primary: Color(0xFF0369A1),
      onPrimary: Color(0xFFFFFFFF),
      container: Color(0xFFE0F2FE),
      onContainer: Color(0xFF0C4A6E),
      background: Color(0xFFF4F9FD),
      surface: Color(0xFFFFFFFF),
      text: Color(0xFF0F1B26),
      muted: Color(0xFF47596B),
      outline: Color(0xFFD6E8F5),
    ),
    dark: Palette(
      primary: Color(0xFF7DD3FC),
      onPrimary: Color(0xFF082F49),
      container: Color(0xFF0C4A6E),
      onContainer: Color(0xFFE0F2FE),
      background: Color(0xFF0D151C),
      surface: Color(0xFF17222C),
      text: Color(0xFFEEF5FA),
      muted: Color(0xFFC0D1DE),
      outline: Color(0xFF2C3D4B),
    ),
  );

  const AppColor(this.label, {required this.light, required this.dark});

  final String label;
  final Palette light;
  final Palette dark;

  Palette of(Brightness brightness) => brightness == Brightness.dark ? dark : light;

  static AppColor byName(String? name) =>
      AppColor.values.firstWhere((color) => color.name == name, orElse: () => AppColor.indigo);
}
