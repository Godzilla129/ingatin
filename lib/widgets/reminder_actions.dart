import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:intl/intl.dart';

import '../models/reminder_item.dart';
import '../providers/reminder_provider.dart';
import '../screens/reminder_focus_screen.dart';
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

Future<void> openReminderFocus(BuildContext context, int reminderId, {int? notificationId}) {
  return Navigator.of(context).push(MaterialPageRoute<void>(
    builder: (_) => ReminderFocusScreen(reminderId: reminderId, notificationId: notificationId),
  ));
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

// A repeating reminder does not close; it jumps ahead, so say where it went and offer a way back.
Future<void> toggleWithFeedback(BuildContext context, ReminderItem item) async {
  final provider = context.read<ReminderProvider>();
  final messenger = ScaffoldMessenger.of(context);
  final next = await provider.toggleCompleted(item);
  if (item.isCompleted || !item.isRepeating || next.isCompleted) return;
  final when = DateFormat('EEEE, d MMM HH:mm', 'id_ID').format(next.scheduledAt);
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text('Selesai. Berikutnya $when'),
      action: SnackBarAction(label: 'Urungkan', onPressed: () => provider.update(item)),
    ));
}

Future<void> confirmClearCompleted(BuildContext context, String type, int count) async {
  final provider = context.read<ReminderProvider>();
  final messenger = ScaffoldMessenger.of(context);
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Hapus riwayat selesai?'),
      content: Text('$count ${type == ReminderType.today ? 'kegiatan' : 'deadline'} yang sudah selesai akan dihapus permanen.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Hapus')),
      ],
    ),
  );
  if (ok != true) return;
  final removed = await provider.clearCompleted(type);
  messenger.showSnackBar(SnackBar(content: Text('$removed riwayat dihapus.')));
}

// Finished items stay reachable but out of the way.
class CompletedSection extends StatelessWidget {
  final List<ReminderItem> items;
  final Widget Function(ReminderItem item) itemBuilder;
  final VoidCallback? onClear;

  const CompletedSection({super.key, required this.items, required this.itemBuilder, this.onClear});

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: EdgeInsets.zero,
        childrenPadding: EdgeInsets.zero,
        title: Text(
          'Sudah selesai (${items.length})',
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: scheme.onSurfaceVariant,
              ),
        ),
        children: [
          ...items.map(itemBuilder),
          if (onClear != null)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: onClear,
                icon: const Icon(Icons.delete_sweep_outlined),
                label: const Text('Hapus semua yang selesai'),
              ),
            ),
        ],
      ),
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
