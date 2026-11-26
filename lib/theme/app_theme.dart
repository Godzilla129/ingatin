import 'package:material_ui/material_ui.dart';

import '../utils/time_text.dart';

// Status colors per mode, each checked at >= 4.5:1 on its own card and tinted chip.
@immutable
class StatusColors extends ThemeExtension<StatusColors> {
  final Color danger;
  final Color warning;
  final Color success;
  final Color info;
  final double tintAlpha;

  const StatusColors({
    required this.danger,
    required this.warning,
    required this.success,
    required this.info,
    required this.tintAlpha,
  });

  static const light = StatusColors(
    danger: Color(0xFFBE123C),
    warning: Color(0xFF92400E),
    success: Color(0xFF047857),
    info: Color(0xFF4338CA),
    tintAlpha: 0.12,
  );

  static const dark = StatusColors(
    danger: Color(0xFFFDA4AF),
    warning: Color(0xFFFCD34D),
    success: Color(0xFF6EE7B7),
    info: Color(0xFFA5B4FC),
    tintAlpha: 0.14,
  );

  static StatusColors of(BuildContext context) =>
      Theme.of(context).extension<StatusColors>() ?? light;

  Color tint(Color color) => color.withValues(alpha: tintAlpha);

  Color forPriority(String priority) => switch (priority) {
    'Tinggi' => danger,
    'Sedang' => warning,
    _ => success,
  };

  Color forUrgency(Urgency urgency) => switch (urgency) {
    Urgency.done => success,
    Urgency.overdue || Urgency.urgent => danger,
    Urgency.soon => warning,
    Urgency.later => info,
  };

  @override
  StatusColors copyWith({Color? danger, Color? warning, Color? success, Color? info, double? tintAlpha}) {
    return StatusColors(
      danger: danger ?? this.danger,
      warning: warning ?? this.warning,
      success: success ?? this.success,
      info: info ?? this.info,
      tintAlpha: tintAlpha ?? this.tintAlpha,
    );
  }

  @override
  StatusColors lerp(StatusColors? other, double t) {
    if (other == null) return this;
    return StatusColors(
      danger: Color.lerp(danger, other.danger, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      success: Color.lerp(success, other.success, t)!,
      info: Color.lerp(info, other.info, t)!,
      tintAlpha: tintAlpha + (other.tintAlpha - tintAlpha) * t,
    );
  }
}

class AppTheme {
  static const indigo = Color(0xFF4F46E5);

  static ThemeData light() => _theme(Brightness.light);
  static ThemeData dark() => _theme(Brightness.dark);

  static ThemeData _theme(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final surface = dark ? const Color(0xFF1E293B) : Colors.white;
    final scheme = ColorScheme.fromSeed(
      seedColor: indigo,
      brightness: brightness,
      surface: surface,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: dark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
      extensions: [dark ? StatusColors.dark : StatusColors.light],
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        foregroundColor: scheme.onSurface,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        indicatorColor: scheme.primaryContainer,
      ),
    );
  }
}
