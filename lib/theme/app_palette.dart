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
  ),
  cozy(
    'Cozy Village',
    subtitle: 'Santai & estetik',
    isGame: true,
    cardRadius: 20,
    focusRadius: 24,
    tagRadius: 12,
    borderWidth: 1.5,
    light: Palette(
      primary: Color(0xFF37664F),
      onPrimary: Color(0xFFFFFFFF),
      container: Color(0xFFE2F0E8),
      onContainer: Color(0xFF1F3D2E),
      background: Color(0xFFFDF8F0),
      surface: Color(0xFFFFFFFF),
      text: Color(0xFF2F2421),
      muted: Color(0xFF63514C),
      outline: Color(0xFFE6D5C3),
    ),
    dark: Palette(
      primary: Color(0xFF8CD1AE),
      onPrimary: Color(0xFF112B1E),
      container: Color(0xFF214031),
      onContainer: Color(0xFFE2F0E8),
      background: Color(0xFF171412),
      surface: Color(0xFF231E1B),
      text: Color(0xFFF7EFE8),
      muted: Color(0xFFD4C4B8),
      outline: Color(0xFF3F3630),
    ),
  ),
  pixel(
    'Retro Pixel',
    subtitle: 'Klasik 8-bit',
    isGame: true,
    cardRadius: 4,
    focusRadius: 4,
    tagRadius: 2,
    borderWidth: 2,
    headingFont: 'monospace',
    light: Palette(
      primary: Color(0xFF2B5726),
      onPrimary: Color(0xFFF4F9E9),
      container: Color(0xFFCDE0A8),
      onContainer: Color(0xFF0F380F),
      background: Color(0xFFEBF3D8),
      surface: Color(0xFFF7FBF0),
      text: Color(0xFF0F380F),
      muted: Color(0xFF2F522B),
      outline: Color(0xFF306230),
    ),
    dark: Palette(
      primary: Color(0xFF9BBC0F),
      onPrimary: Color(0xFF0F260F),
      container: Color(0xFF224622),
      onContainer: Color(0xFFE4F2C2),
      background: Color(0xFF0B190B),
      surface: Color(0xFF132613),
      text: Color(0xFFE8F5CC),
      muted: Color(0xFFB7CF97),
      outline: Color(0xFF356135),
    ),
  ),
  rpg(
    'RPG Quest',
    subtitle: 'Papan misi',
    isGame: true,
    cardRadius: 10,
    focusRadius: 12,
    tagRadius: 6,
    borderWidth: 1.5,
    headingFont: 'serif',
    light: Palette(
      primary: Color(0xFF9A3412),
      onPrimary: Color(0xFFFFFBF0),
      container: Color(0xFFFBE4C4),
      onContainer: Color(0xFF5C240E),
      background: Color(0xFFFAF3E0),
      surface: Color(0xFFFFFDF7),
      text: Color(0xFF2E190C),
      muted: Color(0xFF694A35),
      outline: Color(0xFFD9BF96),
    ),
    dark: Palette(
      primary: Color(0xFFF5B971),
      onPrimary: Color(0xFF3A1A06),
      container: Color(0xFF522E14),
      onContainer: Color(0xFFFDEBD2),
      background: Color(0xFF19120D),
      surface: Color(0xFF261C14),
      text: Color(0xFFFAF0E4),
      muted: Color(0xFFD9C2AC),
      outline: Color(0xFF4A3728),
    ),
  ),
  arcade(
    'Neon Arcade',
    subtitle: 'Futuristik',
    isGame: true,
    cardRadius: 10,
    focusRadius: 12,
    tagRadius: 6,
    borderWidth: 1.5,
    headingFont: 'monospace',
    light: Palette(
      primary: Color(0xFF0E6B8A),
      onPrimary: Color(0xFFFFFFFF),
      container: Color(0xFFD4F4FF),
      onContainer: Color(0xFF08384D),
      background: Color(0xFFF0F9FC),
      surface: Color(0xFFFFFFFF),
      text: Color(0xFF0B1626),
      muted: Color(0xFF42546E),
      outline: Color(0xFFC2DFEC),
    ),
    dark: Palette(
      primary: Color(0xFF38E8FF),
      onPrimary: Color(0xFF061926),
      container: Color(0xFF152B4A),
      onContainer: Color(0xFFD4F4FF),
      background: Color(0xFF090C16),
      surface: Color(0xFF12182B),
      text: Color(0xFFF0F6FF),
      muted: Color(0xFFB8C7E0),
      outline: Color(0xFF29375C),
    ),
  );

  const AppColor(
    this.label, {
    required this.light,
    required this.dark,
    this.subtitle,
    this.isGame = false,
    this.cardRadius = 16,
    this.focusRadius = 20,
    this.tagRadius = 8,
    this.borderWidth = 1,
    this.headingFont,
  });

  final String label;
  final String? subtitle;
  final bool isGame;
  final double cardRadius;
  final double focusRadius;
  final double tagRadius;
  final double borderWidth;
  final String? headingFont;
  final Palette light;
  final Palette dark;

  static List<AppColor> get standardColors => values.where((c) => !c.isGame).toList();
  static List<AppColor> get gameThemes => values.where((c) => c.isGame).toList();

  Palette of(Brightness brightness) => brightness == Brightness.dark ? dark : light;

  static AppColor byName(String? name) =>
      AppColor.values.firstWhere((color) => color.name == name, orElse: () => AppColor.indigo);
}
