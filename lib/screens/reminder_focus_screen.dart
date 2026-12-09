import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/reminder_item.dart';
import '../providers/reminder_provider.dart';
import '../services/notification_service.dart';
import '../theme/app_theme.dart';
import '../utils/recurrence.dart';
import '../utils/time_text.dart';
import '../widgets/add_reminder_sheet.dart';
import '../widgets/reminder_actions.dart';

// Opens when a notification is tapped or a high-priority alarm goes full screen.
class ReminderFocusScreen extends StatefulWidget {
  final int reminderId;
  final int? notificationId;

  const ReminderFocusScreen({super.key, required this.reminderId, this.notificationId});

  @override
  State<ReminderFocusScreen> createState() => _ReminderFocusScreenState();
}

class _ReminderFocusScreenState extends State<ReminderFocusScreen> {
  bool _busy = false;

  @override
  void dispose() {
    _stopRinging();
    super.dispose();
  }

  void _stopRinging() {
    final id = widget.notificationId;
    if (id != null) NotificationService.instance.dismiss(id);
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    HapticFeedback.mediumImpact();
    _stopRinging();
    await action();
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ReminderProvider>(
      builder: (context, provider, _) {
        final item = provider.byId(widget.reminderId);
        return Scaffold(
          appBar: AppBar(
            leading: IconButton(
              tooltip: 'Tutup',
              icon: const Icon(Icons.close),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
          body: SafeArea(
            child: provider.isLoading
                ? const Center(child: CircularProgressIndicator(semanticsLabel: 'Memuat pengingat'))
                : item == null
                    ? const _Missing()
                    : _Details(item: item, busy: _busy, run: _run),
          ),
        );
      },
    );
  }
}

class _Missing extends StatelessWidget {
  const _Missing();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          'Pengingat ini sudah dihapus.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleMedium,
        ),
      ),
    );
  }
}

class _Details extends StatelessWidget {
  final ReminderItem item;
  final bool busy;
  final Future<void> Function(Future<void> Function() action) run;

  const _Details({required this.item, required this.busy, required this.run});

  @override
  Widget build(BuildContext context) {
    final provider = context.read<ReminderProvider>();
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final status = StatusColors.of(context);
    final relative = relativeTime(item.scheduledAt, completed: item.isCompleted);
    final relativeColor = status.forUrgency(relative.urgency);
    final priorityColor = status.forPriority(item.priority);

    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _Pill(text: item.isDeadline ? 'Deadline' : 'Kegiatan', background: scheme.primaryContainer, foreground: scheme.onPrimaryContainer),
            _Pill(text: 'Prioritas ${item.priority.toLowerCase()}', background: status.tint(priorityColor), foreground: priorityColor),
            if (item.isRepeating)
              _Pill(text: repeatLabel(item), background: scheme.secondaryContainer, foreground: scheme.onSecondaryContainer),
          ],
        ),
        const SizedBox(height: 20),
        Text(item.title, style: textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 12),
        Text(whenText(item.scheduledAt), style: textTheme.titleLarge),
        const SizedBox(height: 8),
        Text(relative.text, style: textTheme.titleMedium?.copyWith(color: relativeColor, fontWeight: FontWeight.w800)),
        if (item.notes?.isNotEmpty == true) ...[
          const SizedBox(height: 20),
          Text(item.notes!, style: textTheme.bodyLarge?.copyWith(color: scheme.onSurfaceVariant)),
        ],
        if (item.subtasks.isNotEmpty) ...[
          const SizedBox(height: 24),
          Text(
            'Sub-tugas ${item.subtasksDone}/${item.subtasks.length}',
            style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: item.subtasksDone / item.subtasks.length,
              minHeight: 6,
              semanticsLabel: 'Kemajuan sub-tugas',
            ),
          ),
          for (var i = 0; i < item.subtasks.length; i++)
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: item.subtasks[i].isCompleted,
              onChanged: busy || item.isCompleted ? null : (_) => provider.toggleSubtask(item, i),
              title: Text(
                item.subtasks[i].title,
                style: item.subtasks[i].isCompleted
                    ? TextStyle(decoration: TextDecoration.lineThrough, color: scheme.onSurfaceVariant)
                    : null,
              ),
            ),
        ],
        const SizedBox(height: 40),
        if (!item.isCompleted) ...[
          SizedBox(
            height: 56,
            child: FilledButton.icon(
              onPressed: busy ? null : () => run(() => toggleWithFeedback(context, item)),
              icon: const Icon(Icons.check),
              label: const Text('Tandai selesai', style: TextStyle(fontSize: 16)),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 56,
            child: OutlinedButton.icon(
              onPressed: busy ? null : () => run(() => provider.snooze(item)),
              icon: const Icon(Icons.snooze),
              label: Text('Ingatkan lagi ${provider.settings.snoozeMinutes} menit', style: const TextStyle(fontSize: 16)),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final minutes in const [5, 30, 60])
                if (minutes != provider.settings.snoozeMinutes)
                  ActionChip(
                    label: Text(minutes == 60 ? '1 jam' : '$minutes menit'),
                    onPressed: busy ? null : () => run(() => provider.snooze(item, Duration(minutes: minutes))),
                  ),
              ActionChip(
                label: const Text('Besok 08.00'),
                onPressed: busy ? null : () => run(() => provider.snooze(item, _untilTomorrowMorning())),
              ),
            ],
          ),
        ] else
          SizedBox(
            height: 56,
            child: OutlinedButton.icon(
              onPressed: busy ? null : () => run(() => provider.toggleCompleted(item)),
              icon: const Icon(Icons.undo),
              label: const Text('Tandai belum selesai', style: TextStyle(fontSize: 16)),
            ),
          ),
        const SizedBox(height: 12),
        TextButton.icon(
          onPressed: busy
              ? null
              : () => showModalBottomSheet<void>(
                    context: context,
                    isScrollControlled: true,
                    useSafeArea: true,
                    showDragHandle: true,
                    builder: (_) => AddReminderSheet(item: item),
                  ),
          icon: const Icon(Icons.edit_outlined),
          label: const Text('Ubah pengingat'),
        ),
      ],
    );
  }
}

Duration _untilTomorrowMorning() {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day + 1, 8).difference(now);
}

class _Pill extends StatelessWidget {
  final String text;
  final Color background;
  final Color foreground;

  const _Pill({required this.text, required this.background, required this.foreground});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(8)),
      child: Text(text, style: TextStyle(color: foreground, fontWeight: FontWeight.w700)),
    );
  }
}
