import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/reminder_item.dart';
import '../providers/reminder_provider.dart';
import '../theme/app_theme.dart';
import '../utils/time_text.dart';
import '../widgets/focus_card.dart';
import '../widgets/health_banner.dart';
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
        final next = provider.nextDeadline;
        final sections = provider.deadlineSections();
        final urgent = provider.urgentDeadlineCount;
        final active = provider.activeDeadlineCount;

        Widget card(ReminderItem item) => ReminderCard(
              key: ValueKey(item.id),
              item: item,
              showDate: true,
              header: _DeadlineHeader(item: item),
              onToggle: () => toggleWithFeedback(context, item),
              onEdit: () => openReminderSheet(context, item: item),
              onDelete: () => deleteWithUndo(context, item),
              onSnooze: () => provider.snooze(item),
            );

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
          children: [
            const HealthBanner(),
            FocusCard(
              label: 'Deadline terdekat',
              item: next,
              emptyText: provider.hasDeadlines ? 'Semua deadline sudah selesai' : 'Belum ada deadline',
              onTap: next == null ? null : () => openReminderFocus(context, next.id!),
              footer: active == 0
                  ? null
                  : Text(urgent > 0 ? '$urgent mendesak (24 jam) · $active belum selesai' : '$active belum selesai'),
            ),
            const SizedBox(height: 8),
            if (!provider.hasDeadlines)
              EmptyState(
                icon: Icons.assignment_outlined,
                title: 'Belum ada deadline',
                message: 'Catat tugas dan tenggatnya. IngatIn mengingatkan H-3, H-1, 2 jam sebelum, dan saat tenggat.',
                actionLabel: 'Tambah deadline',
                onAction: () => openReminderSheet(context, type: ReminderType.deadline),
              ),
            for (final section in sections) ...[
              SectionLabel(
                '${section.label} (${section.items.length})',
                color: section.alert ? status.danger : null,
              ),
              ...section.items.map(card),
            ],
            CompletedSection(
              items: provider.completedDeadlines(),
              itemBuilder: card,
              onClear: () => confirmClearCompleted(context, ReminderType.deadline, provider.completedDeadlines().length),
            ),
          ],
        );
      },
    );
  }
}

class _DeadlineHeader extends StatelessWidget {
  final ReminderItem item;

  const _DeadlineHeader({required this.item});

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
    final visual = AppVisualStyle.of(context);
    final relative = relativeTime(item.scheduledAt, completed: item.isCompleted);
    final color = status.forUrgency(relative.urgency);
    final offsets = item.isCompleted ? null : _offsets();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(color: status.tint(color), borderRadius: BorderRadius.circular(visual.tagRadius)),
          child: Text(relative.text, style: TextStyle(color: color, fontWeight: FontWeight.w800)),
        ),
        if (offsets != null) ...[
          const SizedBox(height: 6),
          Text(offsets, style: TextStyle(fontSize: 13, color: Theme.of(context).colorScheme.onSurfaceVariant)),
        ],
      ],
    );
  }
}
