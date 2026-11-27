import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/health_provider.dart';
import '../theme/app_theme.dart';

// Sits on the main tabs because most people never open Pengaturan.
class HealthBanner extends StatelessWidget {
  const HealthBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final health = context.watch<HealthProvider>();
    if (!health.checked || health.issues.isEmpty) return const SizedBox.shrink();
    final status = StatusColors.of(context);
    final scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 8, 6),
        decoration: BoxDecoration(
          color: status.tint(status.danger),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: status.danger),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.notifications_off_outlined, color: status.danger),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Pengingat bisa tidak muncul di HP ini',
                    style: TextStyle(fontWeight: FontWeight.w800, color: scheme.onSurface),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            for (final issue in health.issues)
              Row(
                children: [
                  Expanded(child: Text(issue.title, style: TextStyle(color: scheme.onSurface))),
                  if (issue == HealthIssue.autostart)
                    TextButton(onPressed: health.confirmAutostart, child: const Text('Sudah')),
                  TextButton(onPressed: () => health.fix(issue), child: Text(issue.action)),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
