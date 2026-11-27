import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/reminder_item.dart';
import '../providers/reminder_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/focus_card.dart';
import '../widgets/health_banner.dart';
import '../widgets/reminder_actions.dart';
import '../widgets/reminder_card.dart';

class TodayScreen extends StatefulWidget {
  const TodayScreen({super.key});

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    // "Berikutnya" and the countdowns depend on the clock, not only on data changes.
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
    return Consumer<ReminderProvider>(
      builder: (context, provider, _) {
        final todays = provider.todaysActivities;
        final completedToday = todays.where((item) => item.isCompleted).length;
        final next = provider.nextActivity;
        final sections = provider.activitySections();

        Widget card(ReminderItem item, {bool showDate = false}) => ReminderCard(
              key: ValueKey(item.id),
              item: item,
              showDate: showDate,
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
              label: 'Berikutnya',
              item: next,
              emptyText: todays.isEmpty ? 'Hari ini masih kosong' : 'Tidak ada kegiatan tersisa hari ini',
              onTap: next == null ? null : () => openReminderFocus(context, next.id!),
              footer: ProgressFooter(total: todays.length, completed: completedToday),
            ),
            const SizedBox(height: 8),
            if (!provider.hasActivities)
              EmptyState(
                icon: Icons.event_available_outlined,
                title: 'Belum ada kegiatan',
                message: 'Tambahkan jadwal seperti kuliah atau rapat. Geser kartu ke kanan untuk menandai selesai, ke kiri untuk menghapus.',
                actionLabel: 'Tambah kegiatan',
                onAction: () => openReminderSheet(context, type: ReminderType.today),
              )
            else if (sections.isEmpty)
              const EmptyState(
                icon: Icons.task_alt,
                title: 'Semua kegiatan sudah selesai',
                message: 'Yang sudah selesai ada di bawah kalau perlu dibuka lagi.',
              ),
            for (final section in sections) ...[
              SectionLabel(
                '${section.label} (${section.items.length})',
                color: section.alert ? StatusColors.of(context).danger : null,
              ),
              ...section.items.map((item) => card(item, showDate: section.label != 'Hari ini')),
            ],
            CompletedSection(
              items: provider.completedActivities(),
              itemBuilder: (item) => card(item, showDate: true),
              onClear: () => confirmClearCompleted(context, ReminderType.today, provider.completedActivities().length),
            ),
          ],
        );
      },
    );
  }
}
