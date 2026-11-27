import 'dart:isolate';
import 'dart:ui' show IsolateNameServer;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'providers/health_provider.dart';
import 'providers/reminder_provider.dart';
import 'providers/theme_provider.dart';
import 'screens/main_navigation.dart';
import 'screens/reminder_focus_screen.dart';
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
  // Loaded before the first frame so the app never flashes the default color.
  final themeProvider = ThemeProvider();
  await themeProvider.load();
  runApp(IngatInApp(themeProvider: themeProvider));
}

class IngatInApp extends StatefulWidget {
  final ThemeProvider themeProvider;

  const IngatInApp({super.key, required this.themeProvider});

  @override
  State<IngatInApp> createState() => _IngatInAppState();
}

class _IngatInAppState extends State<IngatInApp> with WidgetsBindingObserver {
  late final ThemeProvider themeProvider = widget.themeProvider;
  late final ReminderProvider reminderProvider;
  final healthProvider = HealthProvider();
  final _dataChangedPort = ReceivePort();
  final _navigatorKey = GlobalKey<NavigatorState>();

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
    NotificationService.instance.onOpenReminder = _openReminder;

    themeProvider.addListener(_syncWidgetTheme);
    _syncWidgetTheme();
    healthProvider.onExactAlarmGranted = reminderProvider.rescheduleAll;
    NotificationService.instance.requestPermissions().then((_) => healthProvider.refresh());
    reminderProvider.load();
    _openLaunchReminder();
  }

  void _syncWidgetTheme() => WidgetSyncService.syncTheme(themeProvider.color, themeProvider.mode);

  String? _lastOpened;

  void _openReminder(int reminderId, int? notificationId) {
    // A cold start can report the same tap through both the callback and the launch details.
    final key = '$reminderId/$notificationId';
    if (_lastOpened == key) return;
    _lastOpened = key;
    Future.delayed(const Duration(seconds: 2), () => _lastOpened = null);
    _navigatorKey.currentState?.push(MaterialPageRoute<void>(
      builder: (_) => ReminderFocusScreen(reminderId: reminderId, notificationId: notificationId),
    ));
  }

  // A cold start from a notification tap or a full-screen alarm lands on that reminder.
  Future<void> _openLaunchReminder() async {
    final launch = await NotificationService.instance.launchReminder();
    if (launch == null) return;
    if (_navigatorKey.currentState != null) {
      _openReminder(launch.$1, launch.$2);
      return;
    }
    WidgetsBinding.instance
      ..addPostFrameCallback((_) => _openReminder(launch.$1, launch.$2))
      ..scheduleFrame();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    // Permissions are changed in system settings, so look again whenever the user comes back.
    healthProvider.refresh();
    if (!reminderProvider.isLoading) reminderProvider.reload();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    themeProvider.removeListener(_syncWidgetTheme);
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
        ChangeNotifierProvider.value(value: healthProvider),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, theme, _) => MaterialApp(
          title: 'IngatIn',
          navigatorKey: _navigatorKey,
          debugShowCheckedModeBanner: false,
          themeMode: theme.mode,
          theme: AppTheme.build(theme.color, Brightness.light),
          darkTheme: AppTheme.build(theme.color, Brightness.dark),
          home: const MainNavigation(),
        ),
      ),
    );
  }
}
