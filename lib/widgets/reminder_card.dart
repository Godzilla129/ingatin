import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../models/reminder_item.dart';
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
    final priorityColor = status.forPriority(item.priority);
    final when = showDate
        ? DateFormat('EEE d MMM · HH:mm', 'id_ID').format(item.scheduledAt)
        : DateFormat('HH:mm').format(item.scheduledAt);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Dismissible(
        key: ValueKey('reminder-${item.id}'),
        direction: DismissDirection.endToStart,
        onDismissed: (_) => onDelete(),
        background: Container(
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: 20),
          decoration: BoxDecoration(color: scheme.error, borderRadius: BorderRadius.circular(16)),
          child: Icon(Icons.delete_outline, color: scheme.onError, semanticLabel: 'Hapus'),
        ),
        child: Card(
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onEdit,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(4, 8, 4, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  IconButton(
                    onPressed: onToggle,
                    tooltip: item.isCompleted ? 'Tandai belum selesai' : 'Tandai selesai',
                    icon: Icon(
                      item.isCompleted ? Icons.check_circle : Icons.radio_button_unchecked,
                      color: item.isCompleted ? status.success : priorityColor,
                      size: 28,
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
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            item.title,
                            style: TextStyle(
                              fontSize: 16,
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
                    IconButton(onPressed: onSnooze, tooltip: 'Ingatkan lagi 15 menit', icon: const Icon(Icons.snooze_outlined)),
                ],
              ),
            ),
          ),
        ),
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(8)),
      child: Text(text, style: TextStyle(color: foreground, fontWeight: FontWeight.w700, fontSize: 13)),
    );
  }
}
