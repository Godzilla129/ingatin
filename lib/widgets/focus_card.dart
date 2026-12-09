import 'package:material_ui/material_ui.dart';

import '../models/reminder_item.dart';
import '../theme/app_theme.dart';
import '../utils/time_text.dart';

// The card at the top of each tab: the one thing that needs attention next.
class FocusCard extends StatelessWidget {
  final String label;
  final ReminderItem? item;
  final String emptyText;
  final Widget? footer;
  final VoidCallback? onTap;

  const FocusCard({
    super.key,
    required this.label,
    required this.item,
    required this.emptyText,
    this.footer,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final visual = AppVisualStyle.of(context);
    final current = item;
    final onPrimary = scheme.onPrimary;

    return Material(
      color: scheme.primary,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(visual.focusRadius),
        side: visual.isGame ? BorderSide(color: scheme.outlineVariant, width: visual.borderWidth) : BorderSide.none,
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: current == null ? null : onTap,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(color: onPrimary, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              if (current == null)
                Text(emptyText, style: textTheme.titleMedium?.copyWith(color: onPrimary))
              else ...[
                Text(
                  current.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.headlineSmall?.copyWith(color: onPrimary, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                Text(
                  '${whenText(current.scheduledAt)} · ${focusCountdown(current.scheduledAt)}',
                  style: TextStyle(color: onPrimary, fontWeight: FontWeight.w600),
                ),
              ],
              if (footer != null) ...[
                const SizedBox(height: 14),
                Divider(height: 1, color: onPrimary.withValues(alpha: 0.3)),
                const SizedBox(height: 12),
                DefaultTextStyle.merge(style: TextStyle(color: onPrimary), child: footer!),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class ProgressFooter extends StatelessWidget {
  final int total;
  final int completed;

  const ProgressFooter({super.key, required this.total, required this.completed});

  @override
  Widget build(BuildContext context) {
    final onPrimary = Theme.of(context).colorScheme.onPrimary;
    final visual = AppVisualStyle.of(context);
    final percent = total == 0 ? 0 : completed * 100 ~/ total;
    final text = total == 0
        ? 'Belum ada kegiatan untuk hari ini'
        : completed == total
            ? 'Semua $total kegiatan hari ini beres'
            : '$completed dari $total kegiatan hari ini selesai';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(text),
        if (total > 0) ...[
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(visual.tagRadius),
            child: LinearProgressIndicator(
              value: completed / total,
              minHeight: 8,
              backgroundColor: onPrimary.withValues(alpha: 0.3),
              valueColor: AlwaysStoppedAnimation(onPrimary),
              semanticsLabel: 'Progres hari ini',
              semanticsValue: '$percent persen',
            ),
          ),
        ],
      ],
    );
  }
}
