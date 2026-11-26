import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/reminder_item.dart';
import '../providers/reminder_provider.dart';
import 'add_reminder_sheet.dart';

Future<void> openReminderSheet(BuildContext context, {ReminderItem? item, String? type}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => AddReminderSheet(item: item, initialType: type),
  );
}

Future<void> deleteWithUndo(BuildContext context, ReminderItem item) async {
  final provider = context.read<ReminderProvider>();
  final messenger = ScaffoldMessenger.of(context);
  try {
    await provider.delete(item);
  } catch (_) {
    messenger.showSnackBar(const SnackBar(content: Text('Gagal menghapus. Coba lagi.')));
    return;
  }
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text('"${item.title}" dihapus'),
      action: SnackBarAction(label: 'Urungkan', onPressed: () => provider.restore(item)),
    ));
}

class StatusFilterChips extends StatelessWidget {
  final StatusFilter selected;
  final ValueChanged<StatusFilter> onChanged;

  const StatusFilterChips({super.key, required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      children: StatusFilter.values
          .map((filter) => ChoiceChip(
                label: Text(filter.label),
                selected: selected == filter,
                onSelected: (_) => onChanged(filter),
              ))
          .toList(),
    );
  }
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
      child: Column(
        children: [
          Icon(icon, size: 40, color: scheme.onSurfaceVariant),
          const SizedBox(height: 12),
          Text(title, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(message, textAlign: TextAlign.center, style: TextStyle(color: scheme.onSurfaceVariant)),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 16),
            OutlinedButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ],
      ),
    );
  }
}

class SectionLabel extends StatelessWidget {
  final String text;
  final Color? color;

  const SectionLabel(this.text, {super.key, this.color});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 8),
      child: Text(
        text,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: color ?? Theme.of(context).colorScheme.onSurfaceVariant,
            ),
      ),
    );
  }
}
