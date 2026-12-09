import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/reminder_provider.dart';
import '../services/battery_service.dart';
import '../services/notification_service.dart';
import '../services/update_service.dart';
import '../services/widget_sync_service.dart';
import '../theme/app_theme.dart';
import '../widgets/help_center_sheet.dart';
import '../widgets/theme_picker.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _battery = BatteryService();
  final _notifications = NotificationService.instance;
  late final AppLifecycleListener _lifecycle;

  bool _checking = true;
  bool _checkingUpdate = false;
  bool? _notificationsOn;
  bool? _exactAllowed;
  bool? _saverOn;

  bool get _isAndroid => defaultTargetPlatform == TargetPlatform.android;

  @override
  void initState() {
    super.initState();
    // Permissions are granted in system settings, so re-check when the user comes back.
    _lifecycle = AppLifecycleListener(onResume: _refresh);
    _refresh();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    final hadExact = _exactAllowed;
    final results = await Future.wait<bool?>([
      _notifications.notificationsEnabled(),
      _notifications.canScheduleExact(),
      _battery.isSaverOn(),
    ]);
    if (!mounted) return;
    setState(() {
      _notificationsOn = results[0];
      _exactAllowed = results[1];
      _saverOn = results[2];
      _checking = false;
    });
    // Alarms created while the grant was missing were scheduled inexact; upgrade them now.
    if (hadExact == false && _exactAllowed == true) {
      await context.read<ReminderProvider>().rescheduleAll();
    }
  }

  Future<void> _askNotifications() async {
    await _notifications.requestPermissions();
    await _refresh();
  }

  Future<void> _askExact() async {
    await _notifications.requestExactAlarms();
    await _refresh();
  }

  Future<void> _sendTest() async {
    final messenger = ScaffoldMessenger.of(context);
    await _notifications.showTestNotification();
    messenger.showSnackBar(const SnackBar(content: Text('Alarm tes dikirim. Begini bunyi pengingat prioritas tinggi.')));
  }

  Future<void> _askFullScreen() async {
    final messenger = ScaffoldMessenger.of(context);
    final granted = await _notifications.requestFullScreen();
    if (granted == null) return;
    messenger.showSnackBar(SnackBar(
      content: Text(granted
          ? 'Alarm layar penuh diizinkan.'
          : 'Belum diizinkan. Aktifkan "Notifikasi layar penuh" untuk IngatIn di pengaturan HP.'),
    ));
  }

  Future<void> _syncWidget(ReminderProvider provider) async {
    final messenger = ScaffoldMessenger.of(context);
    final ok = await provider.widgetSync.sync(provider.items);
    messenger.showSnackBar(SnackBar(
      content: Text(ok ? 'Widget diperbarui.' : 'Widget belum tersedia di perangkat ini.'),
    ));
  }

  void _openHelpCenter() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => const HelpCenterSheet(),
    );
  }

  Future<void> _checkUpdateManual() async {
    if (_checkingUpdate) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _checkingUpdate = true);
    final info = await UpdateService.instance.checkForUpdate();
    if (!mounted) return;
    setState(() => _checkingUpdate = false);
    if (info == null) {
      messenger.showSnackBar(const SnackBar(
        content: Text('IngatIn sudah versi terbaru (v${UpdateService.currentVersion}).'),
      ));
      return;
    }
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Update tersedia (${info.latestVersion})'),
        content: Text(
          info.releaseNotes.isEmpty
              ? 'Versi terbaru IngatIn sudah tersedia di website unduhan.'
              : info.releaseNotes,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Nanti'),
          ),
          FilledButton.icon(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              UpdateService.openDownloadPage();
            },
            icon: const Icon(Icons.open_in_new, size: 18),
            label: const Text('Update sekarang'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final status = StatusColors.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Consumer<ReminderProvider>(
      builder: (context, provider, _) {
        final preview = WidgetSyncService.pick(provider.items);
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            const ThemePicker(),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Supaya pengingat tidak telat', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    if (_checking)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: Center(child: CircularProgressIndicator(semanticsLabel: 'Memeriksa izin')),
                      )
                    else ...[
                      _CheckRow(
                        icon: Icons.notifications_outlined,
                        title: 'Izin notifikasi',
                        ok: _notificationsOn,
                        okText: 'Aktif',
                        problemText: 'Mati. Pengingat tidak akan muncul sama sekali.',
                        actionLabel: 'Izinkan',
                        onAction: _askNotifications,
                      ),
                      if (_isAndroid)
                        _CheckRow(
                          icon: Icons.alarm_on_outlined,
                          title: 'Alarm tepat waktu',
                          ok: _exactAllowed,
                          okText: 'Diizinkan',
                          problemText: 'Belum diizinkan. Notifikasi bisa terlambat beberapa menit.',
                          actionLabel: 'Buka pengaturan',
                          onAction: _askExact,
                        ),
                      if (_isAndroid)
                        _CheckRow(
                          icon: Icons.battery_saver_outlined,
                          title: 'Penghemat baterai',
                          ok: _saverOn == null ? null : !_saverOn!,
                          okText: 'Mati',
                          problemText: 'Menyala. Sebagian HP menunda notifikasi saat mode ini aktif.',
                        ),
                      if (_isAndroid)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.fullscreen),
                          title: const Text('Alarm layar penuh'),
                          subtitle: Text(
                            'Pengingat prioritas tinggi muncul memenuhi layar walau HP terkunci.',
                            style: TextStyle(color: scheme.onSurfaceVariant),
                          ),
                          trailing: TextButton(onPressed: _askFullScreen, child: const Text('Periksa')),
                        ),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: _sendTest,
                          icon: const Icon(Icons.alarm),
                          label: const Text('Coba bunyi alarm'),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Widget layar utama', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    Text(
                      _isAndroid
                          ? 'Tekan lama layar utama HP, pilih Widget, lalu cari IngatIn. Widget menampilkan ${WidgetSyncService.maxRows} pengingat terdekat yang belum selesai:'
                          : 'Widget layar utama baru tersedia untuk Android.',
                      style: TextStyle(color: scheme.onSurfaceVariant),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: preview.isEmpty
                          ? Text('Tidak ada pengingat aktif. Widget akan tampil kosong.', style: TextStyle(color: scheme.onSurfaceVariant))
                          : Column(
                              children: preview.map((item) {
                                final row = WidgetSyncService.row(item);
                                return Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 6),
                                  child: Row(
                                    children: [
                                      SizedBox(
                                        width: 72,
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(row.time, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: row.alert ? status.danger : status.info)),
                                            Text(row.day, style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant)),
                                          ],
                                        ),
                                      ),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(row.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                                            Text(row.meta, style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant)),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }).toList(),
                            ),
                    ),
                    if (_isAndroid) ...[
                      const SizedBox(height: 8),
                      TextButton.icon(
                        onPressed: () => _syncWidget(provider),
                        icon: const Icon(Icons.sync),
                        label: const Text('Perbarui widget sekarang'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Pusat bantuan & pembaruan',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 4),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.bug_report_outlined),
                      title: const Text('Laporkan bug'),
                      subtitle: Text(
                        'Kirim kendala langsung ke email pembuat aplikasi.',
                        style: TextStyle(color: scheme.onSurfaceVariant),
                      ),
                      trailing: TextButton(onPressed: _openHelpCenter, child: const Text('Lapor')),
                      onTap: _openHelpCenter,
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.system_update_alt),
                      title: const Text('Pembaruan aplikasi'),
                      subtitle: Text(
                        'Versi saat ini: v${UpdateService.currentVersion}',
                        style: TextStyle(color: scheme.onSurfaceVariant),
                      ),
                      trailing: TextButton(
                        onPressed: _checkingUpdate ? null : _checkUpdateManual,
                        child: Text(_checkingUpdate ? 'Mengecek...' : 'Cek update'),
                      ),
                      onTap: _checkingUpdate ? null : _checkUpdateManual,
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _CheckRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final bool? ok;
  final String okText;
  final String problemText;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _CheckRow({
    required this.icon,
    required this.title,
    required this.ok,
    required this.okText,
    required this.problemText,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final status = StatusColors.of(context);
    final scheme = Theme.of(context).colorScheme;
    final (text, color, mark) = switch (ok) {
      true => (okText, status.success, Icons.check_circle),
      false => (problemText, status.warning, Icons.warning_amber_rounded),
      null => ('Tidak bisa dicek di perangkat ini', scheme.onSurfaceVariant, Icons.help_outline),
    };
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon),
      title: Text(title),
      subtitle: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(padding: const EdgeInsets.only(top: 2), child: Icon(mark, size: 16, color: color)),
          const SizedBox(width: 4),
          Expanded(child: Text(text, style: TextStyle(color: color))),
        ],
      ),
      trailing: ok == false && onAction != null
          ? TextButton(onPressed: onAction, child: Text(actionLabel!))
          : null,
    );
  }
}
