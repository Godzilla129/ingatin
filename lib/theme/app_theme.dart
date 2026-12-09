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

@immutable
class AppVisualStyle extends ThemeExtension<AppVisualStyle> {
  final double cardRadius;
  final double focusRadius;
  final double tagRadius;
  final double borderWidth;
  final String? headingFont;
  final bool isGame;

  const AppVisualStyle({
    this.cardRadius = 16,
    this.focusRadius = 20,
    this.tagRadius = 8,
    this.borderWidth = 1,
    this.headingFont,
    this.isGame = false,
  });

  factory AppVisualStyle.fromColor(AppColor color) => AppVisualStyle(
    cardRadius: color.cardRadius,
    focusRadius: color.focusRadius,
    tagRadius: color.tagRadius,
    borderWidth: color.borderWidth,
    headingFont: color.headingFont,
    isGame: color.isGame,
  );

  static const fallback = AppVisualStyle();

  static AppVisualStyle of(BuildContext context) =>
      Theme.of(context).extension<AppVisualStyle>() ?? fallback;

  @override
  AppVisualStyle copyWith({
    double? cardRadius,
    double? focusRadius,
    double? tagRadius,
    double? borderWidth,
    String? headingFont,
    bool? isGame,
  }) {
    return AppVisualStyle(
      cardRadius: cardRadius ?? this.cardRadius,
      focusRadius: focusRadius ?? this.focusRadius,
      tagRadius: tagRadius ?? this.tagRadius,
      borderWidth: borderWidth ?? this.borderWidth,
      headingFont: headingFont ?? this.headingFont,
      isGame: isGame ?? this.isGame,
    );
  }

  @override
  AppVisualStyle lerp(AppVisualStyle? other, double t) {
    if (other == null) return this;
    return AppVisualStyle(
      cardRadius: cardRadius + (other.cardRadius - cardRadius) * t,
      focusRadius: focusRadius + (other.focusRadius - focusRadius) * t,
      tagRadius: tagRadius + (other.tagRadius - tagRadius) * t,
      borderWidth: borderWidth + (other.borderWidth - borderWidth) * t,
      headingFont: t < 0.5 ? headingFont : other.headingFont,
      isGame: t < 0.5 ? isGame : other.isGame,
    );
  }
}

class AppTheme {
  static ThemeData build(AppColor color, Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final p = color.of(brightness);
    final visual = AppVisualStyle.fromColor(color);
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
    final font = visual.headingFont;
    TextTheme? textTheme;
    if (font != null) {
      final baseText = ThemeData(useMaterial3: true, colorScheme: scheme).textTheme;
      textTheme = baseText.copyWith(
        headlineLarge: baseText.headlineLarge?.copyWith(fontFamily: font),
        headlineMedium: baseText.headlineMedium?.copyWith(fontFamily: font),
        headlineSmall: baseText.headlineSmall?.copyWith(fontFamily: font),
        titleLarge: baseText.titleLarge?.copyWith(fontFamily: font),
        titleMedium: baseText.titleMedium?.copyWith(fontFamily: font),
        titleSmall: baseText.titleSmall?.copyWith(fontFamily: font),
      );
    }
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      textTheme: textTheme,
      scaffoldBackgroundColor: p.background,
      // Info follows the theme; danger, warning and success keep their meaning in every theme.
      extensions: [base.copyWith(info: p.primary), visual],
      cardTheme: CardThemeData(
        color: p.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(visual.cardRadius),
          side: BorderSide(color: p.outline, width: visual.borderWidth),
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        foregroundColor: p.text,
        titleTextStyle: font == null ? null : TextStyle(fontFamily: font, color: p.text, fontSize: 20, fontWeight: FontWeight.w900),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: p.surface,
        indicatorColor: p.container,
        indicatorShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(visual.tagRadius + 4)),
      ),
    );
  }
}
