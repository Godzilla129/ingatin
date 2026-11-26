import 'package:material_ui/material_ui.dart';

class ProgressHeaderCard extends StatelessWidget {
  final int total;
  final int completed;

  const ProgressHeaderCard({super.key, required this.total, required this.completed});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final remaining = total - completed;
    final percent = total == 0 ? 0 : (completed * 100 ~/ total);
    final summary = total == 0
        ? 'Belum ada kegiatan untuk hari ini'
        : remaining == 0
            ? 'Semua kegiatan hari ini beres'
            : '$completed dari $total selesai, sisa $remaining';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: scheme.primary, borderRadius: BorderRadius.circular(20)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Progres hari ini', style: TextStyle(color: scheme.onPrimary, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('$percent%', style: TextStyle(color: scheme.onPrimary, fontSize: 34, fontWeight: FontWeight.w800, height: 1.1)),
              const SizedBox(width: 12),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 5),
                  child: Text(summary, style: TextStyle(color: scheme.onPrimary)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: total == 0 ? 0 : completed / total,
              minHeight: 8,
              backgroundColor: scheme.onPrimary.withValues(alpha: 0.3),
              valueColor: AlwaysStoppedAnimation(scheme.onPrimary),
              semanticsLabel: 'Progres hari ini',
              semanticsValue: '$percent persen',
            ),
          ),
        ],
      ),
    );
  }
}
