import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/reminder_item.dart';
import '../providers/reminder_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/progress_header_card.dart';
import '../widgets/reminder_actions.dart';
import '../widgets/reminder_card.dart';

class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ReminderProvider>(
      builder: (context, provider, _) {
        final groups = provider.activityGroups();
        final todays = provider.todaysActivities;
        final completed = todays.where((item) => item.isCompleted).length;
        final hasAny = provider.items.any((item) => !item.isDeadline);

        Widget card(ReminderItem item, {bool showDate = false}) => ReminderCard(
              key: ValueKey(item.id),
              item: item,
              showDate: showDate,
              onToggle: () => provider.toggleCompleted(item),
              onEdit: () => openReminderSheet(context, item: item),
              onDelete: () => deleteWithUndo(context, item),
              onSnooze: () => provider.snooze(item),
            );

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
          children: [
            ProgressHeaderCard(total: todays.length, completed: completed),
            const SizedBox(height: 16),
            StatusFilterChips(
              selected: provider.todayFilter,
              onChanged: (filter) => provider.todayFilter = filter,
            ),
            const SizedBox(height: 8),
            if (!hasAny)
              EmptyState(
                icon: Icons.event_available_outlined,
                title: 'Belum ada kegiatan',
                message: 'Tambahkan jadwal seperti kuliah atau rapat, nanti IngatIn kirim notifikasi tepat di jamnya.',
                actionLabel: 'Tambah kegiatan',
                onAction: () => openReminderSheet(context, type: ReminderType.today),
              )
            else if (groups.isEmpty)
              EmptyState(
                icon: Icons.filter_alt_off_outlined,
                title: provider.todayFilter == StatusFilter.pending ? 'Semua kegiatan sudah selesai' : 'Belum ada yang selesai',
                message: 'Pilih "Semua" untuk melihat seluruh kegiatan.',
                actionLabel: 'Tampilkan semua',
                onAction: () => provider.todayFilter = StatusFilter.all,
              )
            else ...[
              if (groups.overdue.isNotEmpty) ...[
                SectionLabel('Belum selesai dari hari sebelumnya', color: StatusColors.of(context).danger),
                ...groups.overdue.map((item) => card(item, showDate: true)),
              ],
              if (groups.today.isNotEmpty) ...[
                const SectionLabel('Hari ini'),
                ...groups.today.map(card),
              ],
              if (groups.upcoming.isNotEmpty) ...[
                const SectionLabel('Mendatang'),
                ...groups.upcoming.map((item) => card(item, showDate: true)),
              ],
            ],
          ],
        );
      },
    );
  }
}
