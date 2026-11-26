import 'package:material_ui/material_ui.dart';

import '../utils/time_text.dart';
import 'app_palette.dart';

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
  static ThemeData build(AppColor color, Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final p = color.of(brightness);
    final scheme = ColorScheme.fromSeed(seedColor: p.primary, brightness: brightness).copyWith(
      primary: p.primary,
      onPrimary: p.onPrimary,
      primaryContainer: p.container,
      onPrimaryContainer: p.onContainer,
      secondaryContainer: p.container,
      onSecondaryContainer: p.onContainer,
      surface: p.surface,
      onSurface: p.text,
      onSurfaceVariant: p.muted,
      outlineVariant: p.outline,
    );
    final base = dark ? StatusColors.dark : StatusColors.light;
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: p.background,
      // Info follows the theme; danger, warning and success keep their meaning in every theme.
      extensions: [base.copyWith(info: p.primary)],
      cardTheme: CardThemeData(
        color: p.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: p.outline),
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        foregroundColor: p.text,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: p.surface,
        indicatorColor: p.container,
      ),
    );
  }
}
