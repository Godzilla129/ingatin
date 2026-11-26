import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/reminder_item.dart';
import '../providers/reminder_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/reminder_actions.dart';
import '../widgets/reminder_card.dart';

class DeadlineScreen extends StatefulWidget {
  const DeadlineScreen({super.key});

  @override
  State<DeadlineScreen> createState() => _DeadlineScreenState();
}

class _DeadlineScreenState extends State<DeadlineScreen> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    // Countdown text is time-based, so it needs a rebuild even when no data changes.
    _ticker = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final status = StatusColors.of(context);
    return Consumer<ReminderProvider>(
      builder: (context, provider, _) {
        final items = provider.deadlineItems();
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
          children: [
            Row(
              children: [
                Expanded(child: _Stat(label: 'Mendesak (24 jam)', value: provider.urgentDeadlineCount, color: status.danger)),
                const SizedBox(width: 12),
                Expanded(child: _Stat(label: 'Belum selesai', value: provider.activeDeadlineCount, color: status.info)),
              ],
            ),
            const SizedBox(height: 16),
            StatusFilterChips(
              selected: provider.deadlineFilter,
              onChanged: (filter) => provider.deadlineFilter = filter,
            ),
            const SizedBox(height: 12),
            if (!provider.hasDeadlines)
              EmptyState(
                icon: Icons.assignment_outlined,
                title: 'Belum ada deadline',
                message: 'Catat tugas dan tenggatnya. IngatIn mengingatkan H-3, H-1, 2 jam sebelum, dan saat tenggat.',
                actionLabel: 'Tambah deadline',
                onAction: () => openReminderSheet(context, type: ReminderType.deadline),
              )
            else if (items.isEmpty)
              EmptyState(
                icon: Icons.filter_alt_off_outlined,
                title: provider.deadlineFilter == StatusFilter.pending ? 'Semua deadline sudah selesai' : 'Belum ada deadline yang selesai',
                message: 'Pilih "Semua" untuk melihat seluruh deadline.',
                actionLabel: 'Tampilkan semua',
                onAction: () => provider.deadlineFilter = StatusFilter.all,
              )
            else
              ...items.map((item) => ReminderCard(
                    key: ValueKey(item.id),
                    item: item,
                    showDate: true,
                    header: _DeadlineHeader(item: item),
                    onToggle: () => provider.toggleCompleted(item),
                    onEdit: () => openReminderSheet(context, item: item),
                    onDelete: () => deleteWithUndo(context, item),
                    onSnooze: () => provider.snooze(item),
                  )),
          ],
        );
      },
    );
  }
}

class _Stat extends StatelessWidget {
  final String label;
  final int value;
  final Color color;

  const _Stat({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('$value', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: color)),
            Text(label, style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)),
          ],
        ),
      ),
    );
  }
}

class _DeadlineHeader extends StatelessWidget {
  final ReminderItem item;

  const _DeadlineHeader({required this.item});

  static DateTime _day(DateTime value) => DateTime(value.year, value.month, value.day);

  (String, Color) _countdown(StatusColors status) {
    if (item.isCompleted) return ('Selesai', status.success);
    final now = DateTime.now();
    final due = item.scheduledAt;
    final diff = due.difference(now);
    if (diff.isNegative) {
      final late = now.difference(due);
      if (late.inMinutes < 60) return ('Terlewat ${math.max(1, late.inMinutes)} menit', status.danger);
      if (late.inHours < 24) return ('Terlewat ${late.inHours} jam', status.danger);
      return ('Terlewat ${late.inDays} hari', status.danger);
    }
    if (diff.inMinutes < 60) return ('Sisa ${math.max(1, diff.inMinutes)} menit', status.danger);
    if (diff.inHours < 24) return ('Sisa ${diff.inHours} jam', status.danger);
    final days = (_day(due).difference(_day(now)).inHours / 24).round();
    if (days <= 1) return ('Besok, ${DateFormat('HH:mm').format(due)}', status.warning);
    if (days <= 3) return ('$days hari lagi', status.warning);
    return ('$days hari lagi', status.info);
  }

  String? _offsets() {
    final parts = [
      if (item.reminderH3) 'H-3',
      if (item.reminderH1) 'H-1',
      if (item.reminder2H) '2 jam',
      if (item.reminderAtDue) 'saat tenggat',
    ];
    return parts.isEmpty ? null : 'Diingatkan: ${parts.join(', ')}';
  }

  @override
  Widget build(BuildContext context) {
    final status = StatusColors.of(context);
    final (text, color) = _countdown(status);
    final offsets = item.isCompleted ? null : _offsets();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(color: status.tint(color), borderRadius: BorderRadius.circular(8)),
          child: Text(text, style: TextStyle(color: color, fontWeight: FontWeight.w800)),
        ),
        if (offsets != null) ...[
          const SizedBox(height: 6),
          Text(offsets, style: TextStyle(fontSize: 13, color: Theme.of(context).colorScheme.onSurfaceVariant)),
        ],
      ],
    );
  }
}
