import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/reminder_provider.dart';
import 'reminder_actions.dart';

class ReminderSearchDelegate extends SearchDelegate<void> {
  ReminderSearchDelegate() : super(searchFieldLabel: 'Cari judul, catatan, sub-tugas');

  @override
  List<Widget> buildActions(BuildContext context) => [
        if (query.isNotEmpty)
          IconButton(tooltip: 'Hapus pencarian', icon: const Icon(Icons.close), onPressed: () => query = ''),
      ];

  @override
  Widget buildLeading(BuildContext context) =>
      IconButton(tooltip: 'Kembali', icon: const Icon(Icons.arrow_back), onPressed: () => close(context, null));

  @override
  Widget buildResults(BuildContext context) => _results(context);

  @override
  Widget buildSuggestions(BuildContext context) => _results(context);

  Widget _results(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (query.trim().isEmpty) {
      return Center(
        child: Text('Ketik untuk mencari pengingat.', style: TextStyle(color: scheme.onSurfaceVariant)),
      );
    }
    final found = context.watch<ReminderProvider>().search(query);
    if (found.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text('Tidak ada yang cocok dengan "$query".', textAlign: TextAlign.center, style: TextStyle(color: scheme.onSurfaceVariant)),
        ),
      );
    }
    final format = DateFormat('EEE d MMM y · HH:mm', 'id_ID');
    return ListView.separated(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: found.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final item = found[index];
        return ListTile(
          leading: Icon(
            item.isCompleted
                ? Icons.check_circle
                : item.isDeadline
                    ? Icons.assignment_outlined
                    : Icons.event_outlined,
            color: item.isCompleted ? scheme.onSurfaceVariant : scheme.primary,
          ),
          title: Text(
            item.title,
            style: item.isCompleted ? TextStyle(decoration: TextDecoration.lineThrough, color: scheme.onSurfaceVariant) : null,
          ),
          subtitle: Text('${item.isDeadline ? 'Deadline' : 'Kegiatan'} · ${format.format(item.scheduledAt)}'),
          onTap: () => openReminderFocus(context, item.id!),
        );
      },
    );
  }
}

