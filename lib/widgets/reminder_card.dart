import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../models/reminder_item.dart';
import '../services/app_settings.dart';
import '../utils/recurrence.dart';
import '../theme/app_theme.dart';

class ReminderCard extends StatelessWidget {
  final ReminderItem item;
  final VoidCallback onToggle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onSnooze;
  final bool showDate;
  final Widget? header;

  const ReminderCard({
    super.key,
    required this.item,
    required this.onToggle,
    required this.onEdit,
    required this.onDelete,
    required this.onSnooze,
    this.showDate = false,
    this.header,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final status = StatusColors.of(context);
    final visual = AppVisualStyle.of(context);
    final priorityColor = status.forPriority(item.priority);
    final when = showDate
        ? DateFormat('EEE d MMM · HH:mm', 'id_ID').format(item.scheduledAt)
        : DateFormat('HH:mm').format(item.scheduledAt);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Dismissible(
        key: ValueKey('reminder-${item.id}'),
        // Swipe right toggles done and the card stays; swipe left deletes it.
        confirmDismiss: (direction) async {
          if (direction == DismissDirection.startToEnd) {
            HapticFeedback.mediumImpact();
            onToggle();
            return false;
          }
          return true;
        },
        onDismissed: (_) => onDelete(),
        background: _SwipeBackground(
          alignment: Alignment.centerLeft,
          color: status.success,
          icon: item.isCompleted ? Icons.undo : Icons.check,
          label: item.isCompleted ? 'Batal selesai' : 'Selesai',
        ),
        secondaryBackground: _SwipeBackground(
          alignment: Alignment.centerRight,
          color: scheme.error,
          icon: Icons.delete_outline,
          label: 'Hapus',
        ),
        child: Card(
          child: InkWell(
            borderRadius: BorderRadius.circular(visual.cardRadius),
            onTap: onEdit,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(4, 8, 4, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  IconButton(
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      onToggle();
                    },
                    tooltip: item.isCompleted ? 'Tandai belum selesai' : 'Tandai selesai',
                    icon: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      transitionBuilder: (child, animation) => ScaleTransition(scale: animation, child: child),
                      child: Icon(
                        item.isCompleted ? Icons.check_circle : Icons.radio_button_unchecked,
                        key: ValueKey(item.isCompleted),
                        color: item.isCompleted ? status.success : priorityColor,
                        size: 28,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (header != null) ...[header!, const SizedBox(height: 8)],
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              _Tag(text: when, background: scheme.primaryContainer, foreground: scheme.onPrimaryContainer),
                              _Tag(text: item.priority, background: status.tint(priorityColor), foreground: priorityColor),
                              if (item.isRepeating)
                                _Tag(text: repeatLabel(item), background: scheme.secondaryContainer, foreground: scheme.onSecondaryContainer),
                              if (item.subtasks.isNotEmpty)
                                _Tag(
                                  text: '${item.subtasksDone}/${item.subtasks.length} sub-tugas',
                                  background: item.subtasksDone == item.subtasks.length ? status.tint(status.success) : scheme.surfaceContainerHighest,
                                  foreground: item.subtasksDone == item.subtasks.length ? status.success : scheme.onSurface,
                                ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            item.title,
                            style: TextStyle(
                              fontSize: 16,
                              fontFamily: visual.headingFont,
                              fontWeight: FontWeight.w700,
                              decoration: item.isCompleted ? TextDecoration.lineThrough : null,
                            ),
                          ),
                          if (item.notes?.isNotEmpty == true) ...[
                            const SizedBox(height: 4),
                            Text(item.notes!, style: TextStyle(color: scheme.onSurfaceVariant)),
                          ],
                          if (item.isSnoozed) ...[
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Icon(Icons.snooze, size: 16, color: scheme.onSurfaceVariant),
                                const SizedBox(width: 4),
                                Text(
                                  'Diingatkan lagi jam ${DateFormat('HH:mm').format(item.snoozedUntil!)}',
                                  style: TextStyle(color: scheme.onSurfaceVariant),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  if (!item.isCompleted)
                    IconButton(onPressed: onSnooze, tooltip: 'Ingatkan lagi ${AppSettings.current.snoozeMinutes} menit', icon: const Icon(Icons.snooze_outlined)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SwipeBackground extends StatelessWidget {
  final Alignment alignment;
  final Color color;
  final IconData icon;
  final String label;

  const _SwipeBackground({required this.alignment, required this.color, required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    final visual = AppVisualStyle.of(context);
    final onColor = ThemeData.estimateBrightnessForColor(color) == Brightness.dark ? Colors.white : Colors.black;
    final content = [
      Icon(icon, color: onColor),
      const SizedBox(width: 8),
      Text(label, style: TextStyle(color: onColor, fontWeight: FontWeight.w700)),
    ];
    return Container(
      alignment: alignment,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(visual.cardRadius)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: alignment == Alignment.centerLeft ? content : content.reversed.toList(),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  final String text;
  final Color background;
  final Color foreground;

  const _Tag({required this.text, required this.background, required this.foreground});

  @override
  Widget build(BuildContext context) {
    final visual = AppVisualStyle.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(visual.tagRadius)),
      child: Text(text, style: TextStyle(color: foreground, fontWeight: FontWeight.w700, fontSize: 13)),
    );
  }
}
