import 'dart:isolate';
import 'dart:ui' show IsolateNameServer;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'providers/reminder_provider.dart';
import 'providers/theme_provider.dart';
import 'screens/main_navigation.dart';
import 'services/db_service.dart';
import 'services/notification_service.dart';
import 'services/widget_sync_service.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotificationService.instance.init();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  runApp(const IngatInApp());
}

class IngatInApp extends StatefulWidget {
  const IngatInApp({super.key});

  @override
  State<IngatInApp> createState() => _IngatInAppState();
}

class _IngatInAppState extends State<IngatInApp> with WidgetsBindingObserver {
  final themeProvider = ThemeProvider();
  late final ReminderProvider reminderProvider;
  final _dataChangedPort = ReceivePort();

  @override
  void initState() {
    super.initState();
    reminderProvider = ReminderProvider(
      db: DbService.instance,
      notifications: NotificationService.instance,
      widgetSync: WidgetSyncService(),
    );
    WidgetsBinding.instance.addObserver(this);

    // Notification actions run in a background isolate and edit the database directly.
    IsolateNameServer.removePortNameMapping(dataChangedPortName);
    IsolateNameServer.registerPortWithName(_dataChangedPort.sendPort, dataChangedPortName);
    _dataChangedPort.listen((_) => reminderProvider.reload());
    NotificationService.instance.onDataChanged = reminderProvider.reload;

    themeProvider.load();
    NotificationService.instance.requestPermissions();
    reminderProvider.load();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !reminderProvider.isLoading) {
      reminderProvider.reload();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    IsolateNameServer.removePortNameMapping(dataChangedPortName);
    _dataChangedPort.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: themeProvider),
        ChangeNotifierProvider.value(value: reminderProvider),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, theme, _) => MaterialApp(
          title: 'IngatIn',
          debugShowCheckedModeBanner: false,
          themeMode: theme.mode,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          home: const MainNavigation(),
        ),
      ),
    );
  }
}
