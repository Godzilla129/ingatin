import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/reminder_item.dart';
import '../providers/reminder_provider.dart';
import '../providers/theme_provider.dart';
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
    return IndexedStack(
      index: index,
      children: const [TodayScreen(), DeadlineScreen(), SettingsScreen()],
    );
  }
}
