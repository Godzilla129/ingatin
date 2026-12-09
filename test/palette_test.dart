import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:ingatin/theme/app_palette.dart';
import 'package:ingatin/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

double _channel(double c) => c <= 0.03928 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();

double _luminance(Color color) =>
    0.2126 * _channel(color.r) + 0.7152 * _channel(color.g) + 0.0722 * _channel(color.b);

double contrast(Color a, Color b) {
  final la = _luminance(a);
  final lb = _luminance(b);
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  for (final color in AppColor.values) {
    for (final brightness in Brightness.values) {
      test('${color.label} ${brightness.name}: every text pair meets WCAG AA', () {
        final p = color.of(brightness);
        final status = brightness == Brightness.dark ? StatusColors.dark : StatusColors.light;
        final pairs = {
          'onPrimary on primary': (p.onPrimary, p.primary),
          'text on background': (p.text, p.background),
          'text on surface': (p.text, p.surface),
          'muted on surface': (p.muted, p.surface),
          'muted on background': (p.muted, p.background),
          'onContainer on container': (p.onContainer, p.container),
          'primary on surface': (p.primary, p.surface),
          'danger on surface': (status.danger, p.surface),
          'warning on surface': (status.warning, p.surface),
          'success on surface': (status.success, p.surface),
        };
        for (final MapEntry(key: name, value: (fg, bg)) in pairs.entries) {
          expect(contrast(fg, bg), greaterThanOrEqualTo(4.5), reason: name);
        }
      });
    }
  }

  test('an unknown saved theme name falls back to Indigo', () {
    expect(AppColor.byName('ungu-tua'), AppColor.indigo);
    expect(AppColor.byName(null), AppColor.indigo);
    expect(AppColor.byName('peach'), AppColor.peach);
    expect(AppColor.byName('cozy'), AppColor.cozy);
    expect(AppColor.byName('pixel'), AppColor.pixel);
    expect(AppColor.byName('rpg'), AppColor.rpg);
    expect(AppColor.byName('arcade'), AppColor.arcade);
  });

  test('standard and game themes partition all AppColor values', () {
    expect(AppColor.standardColors.length, 6);
    expect(AppColor.gameThemes.length, 4);
    expect(AppColor.standardColors.length + AppColor.gameThemes.length, AppColor.values.length);
  });

  test('AppTheme.build attaches AppVisualStyle matching the selected theme', () {
    for (final color in AppColor.values) {
      final theme = AppTheme.build(color, Brightness.light);
      final visual = theme.extension<AppVisualStyle>();
      expect(visual, isNotNull);
      expect(visual!.isGame, color.isGame);
      expect(visual.cardRadius, color.cardRadius);
      expect(visual.headingFont, color.headingFont);
    }
  });
}
