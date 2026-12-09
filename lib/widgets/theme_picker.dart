import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/theme_provider.dart';
import '../theme/app_palette.dart';

class ThemePicker extends StatelessWidget {
  const ThemePicker({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>();
    final brightness = Theme.of(context).brightness;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Tema warna', style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
            Text('Berlaku untuk aplikasi dan widget', style: TextStyle(color: scheme.onSurfaceVariant)),
            const SizedBox(height: 14),
            GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 1.1,
              children: AppColor.standardColors
                  .map((color) => _Swatch(
                        color: color,
                        palette: color.of(brightness),
                        selected: color == theme.color,
                        onTap: () => theme.setColor(color),
                      ))
                  .toList(),
            ),
            const SizedBox(height: 18),
            Text('Tema game', style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text('Ubah warna, sudut kartu, dan gaya judul', style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13)),
            const SizedBox(height: 10),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 2.05,
              children: AppColor.gameThemes
                  .map((color) => _GameSwatch(
                        color: color,
                        palette: color.of(brightness),
                        selected: color == theme.color,
                        onTap: () => theme.setColor(color),
                      ))
                  .toList(),
            ),
            const SizedBox(height: 18),
            Text('Mode', style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<ThemeMode>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: ThemeMode.light, label: Text('Terang')),
                  ButtonSegment(value: ThemeMode.dark, label: Text('Gelap')),
                  ButtonSegment(value: ThemeMode.system, label: Text('Ikuti HP')),
                ],
                selected: {theme.mode},
                onSelectionChanged: (value) => theme.setMode(value.first),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Swatch extends StatelessWidget {
  final AppColor color;
  final Palette palette;
  final bool selected;
  final VoidCallback onTap;

  const _Swatch({required this.color, required this.palette, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      label: 'Tema ${color.label}',
      excludeSemantics: true,
      child: Material(
        color: selected ? scheme.primaryContainer : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: selected ? scheme.primary : scheme.outlineVariant, width: 2),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Half primary, quarter container: the two colors the theme is built from.
              ClipOval(
                child: SizedBox(
                  width: 44,
                  height: 44,
                  child: Stack(
                    children: [
                      Positioned.fill(child: ColoredBox(color: palette.primary)),
                      Positioned(
                        right: 0,
                        bottom: 0,
                        width: 22,
                        height: 22,
                        child: ColoredBox(color: palette.container),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                color.label,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                  color: selected ? scheme.onPrimaryContainer : scheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GameSwatch extends StatelessWidget {
  final AppColor color;
  final Palette palette;
  final bool selected;
  final VoidCallback onTap;

  const _GameSwatch({required this.color, required this.palette, required this.selected, required this.onTap});

  IconData get _icon => switch (color) {
    AppColor.cozy => Icons.eco_outlined,
    AppColor.pixel => Icons.videogame_asset_outlined,
    AppColor.rpg => Icons.shield_outlined,
    AppColor.arcade => Icons.sports_esports_outlined,
    _ => Icons.palette_outlined,
  };

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(color.cardRadius.clamp(4, 16).toDouble());
    return Semantics(
      button: true,
      selected: selected,
      label: 'Tema game ${color.label}',
      excludeSemantics: true,
      child: Material(
        color: selected ? scheme.primaryContainer : palette.background,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(
            color: selected ? scheme.primary : palette.outline,
            width: selected ? 2 : color.borderWidth,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: palette.primary,
                    borderRadius: BorderRadius.circular(color.tagRadius.clamp(2, 10).toDouble()),
                  ),
                  child: Icon(_icon, size: 18, color: palette.onPrimary),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        color.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontFamily: color.headingFont,
                          fontWeight: FontWeight.w800,
                          color: selected ? scheme.onPrimaryContainer : palette.text,
                        ),
                      ),
                      if (color.subtitle != null)
                        Text(
                          color.subtitle!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            color: selected ? scheme.onPrimaryContainer : palette.muted,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
