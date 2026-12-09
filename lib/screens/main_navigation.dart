import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/reminder_item.dart';
import '../providers/reminder_provider.dart';
import '../providers/theme_provider.dart';
import '../services/update_service.dart';
import '../theme/app_theme.dart';
import '../widgets/ingatin_logo.dart';
import '../widgets/reminder_actions.dart';
import '../widgets/reminder_search.dart';
import 'deadline_screen.dart';
import 'settings_screen.dart';
import 'today_screen.dart';

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int index = 0;
  UpdateInfo? _update;
  bool _updateDismissed = false;

  @override
  void initState() {
    super.initState();
    _checkUpdate();
  }

  Future<void> _checkUpdate() async {
    final info = await UpdateService.instance.checkForUpdate();
    if (!mounted || info == null) return;
    setState(() => _update = info);
  }

  Future<void> _openUpdateWebsite() async {
    final messenger = ScaffoldMessenger.of(context);
    final opened = await UpdateService.openDownloadPage();
    if (!opened && mounted) {
      messenger.showSnackBar(const SnackBar(
        content: Text('Gagal membuka website. Buka ${UpdateService.downloadUrl} di browser.'),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ReminderProvider>();
    final theme = context.read<ThemeProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final scheme = Theme.of(context).colorScheme;
    final urgent = provider.urgentDeadlineCount;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            IngatInLogo(size: 40, background: scheme.primary, foreground: scheme.onPrimary),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('IngatIn', style: TextStyle(fontWeight: FontWeight.w900)),
                  StreamBuilder<DateTime>(
                    stream: Stream.periodic(const Duration(minutes: 1), (_) => DateTime.now()),
                    initialData: DateTime.now(),
                    builder: (context, snapshot) => Text(
                      DateFormat('EEEE, d MMM', 'id_ID').format(snapshot.data ?? DateTime.now()),
                      style: Theme.of(context).textTheme.labelMedium,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          if (index != 2 && provider.items.isNotEmpty)
            IconButton(
              tooltip: 'Cari pengingat',
              onPressed: () => showSearch(context: context, delegate: ReminderSearchDelegate()),
              icon: const Icon(Icons.search),
            ),
          IconButton(
            tooltip: isDark ? 'Mode terang' : 'Mode gelap',
            onPressed: () => theme.toggle(currentlyDark: isDark),
            icon: Icon(isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
          ),
        ],
      ),
      body: _body(provider),
      floatingActionButton: index == 2 || provider.isLoading || provider.loadError != null
          ? null
          : FloatingActionButton.extended(
              onPressed: () => openReminderSheet(
                context,
                type: index == 1 ? ReminderType.deadline : ReminderType.today,
              ),
              icon: const Icon(Icons.add),
              label: Text(index == 1 ? 'Deadline' : 'Kegiatan'),
            ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (value) => setState(() => index = value),
        destinations: [
          const NavigationDestination(icon: Icon(Icons.today_outlined), selectedIcon: Icon(Icons.today), label: 'Hari Ini'),
          NavigationDestination(
            icon: Badge.count(count: urgent, isLabelVisible: urgent > 0, child: const Icon(Icons.assignment_outlined)),
            selectedIcon: Badge.count(count: urgent, isLabelVisible: urgent > 0, child: const Icon(Icons.assignment)),
            label: 'Deadline',
            tooltip: urgent > 0 ? '$urgent deadline mendesak' : 'Deadline',
          ),
          const NavigationDestination(icon: Icon(Icons.tune_outlined), selectedIcon: Icon(Icons.tune), label: 'Pengaturan'),
        ],
      ),
    );
  }

  Widget _body(ReminderProvider provider) {
    if (provider.isLoading) {
      return const Center(child: CircularProgressIndicator(semanticsLabel: 'Memuat pengingat'));
    }
    if (provider.loadError != null) {
      return Center(
        child: EmptyState(
          icon: Icons.error_outline,
          title: provider.loadError!,
          message: 'Database di HP tidak terbaca. Coba muat ulang, atau mulai ulang aplikasi.',
          actionLabel: 'Muat ulang',
          onAction: provider.load,
        ),
      );
    }
    return Column(
      children: [
        if (_update != null && !_updateDismissed)
          _UpdateBanner(
            info: _update!,
            onUpdate: _openUpdateWebsite,
            onDismiss: () => setState(() => _updateDismissed = true),
          ),
        Expanded(
          child: IndexedStack(
            index: index,
            children: const [TodayScreen(), DeadlineScreen(), SettingsScreen()],
          ),
        ),
      ],
    );
  }
}

class _UpdateBanner extends StatelessWidget {
  final UpdateInfo info;
  final VoidCallback onUpdate;
  final VoidCallback onDismiss;

  const _UpdateBanner({
    required this.info,
    required this.onUpdate,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final visual = AppVisualStyle.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
      child: Material(
        color: scheme.primaryContainer,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(visual.cardRadius),
          side: BorderSide(color: scheme.primary, width: visual.borderWidth),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
          child: Row(
            children: [
              Icon(Icons.system_update_alt, color: scheme.onPrimaryContainer),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Update tersedia (${info.latestVersion})',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontFamily: visual.headingFont,
                        color: scheme.onPrimaryContainer,
                      ),
                    ),
                    Text(
                      'Versi baru IngatIn sudah bisa diunduh.',
                      style: TextStyle(fontSize: 12, color: scheme.onPrimaryContainer),
                    ),
                  ],
                ),
              ),
              FilledButton(
                onPressed: onUpdate,
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  minimumSize: const Size(0, 36),
                ),
                child: const Text('Update'),
              ),
              IconButton(
                onPressed: onDismiss,
                tooltip: 'Tutup',
                icon: Icon(Icons.close, size: 18, color: scheme.onPrimaryContainer),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
