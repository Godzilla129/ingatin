import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/health_provider.dart';
import '../providers/reminder_provider.dart';
import '../services/app_settings.dart';
import '../services/backup_service.dart';
import '../services/battery_service.dart';
import '../services/notification_service.dart';
import '../services/system_service.dart';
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
  final _notifications = NotificationService.instance;
  bool _checkingUpdate = false;
  bool? _saverOn;
  bool _busy = false;

  bool get _isAndroid => defaultTargetPlatform == TargetPlatform.android;

  @override
  void initState() {
    super.initState();
    BatteryService().isSaverOn().then((value) {
      if (mounted) setState(() => _saverOn = value);
    });
  }

  Future<void> _sendTest() async {
    final messenger = ScaffoldMessenger.of(context);
    await _notifications.showTestNotification();
    messenger.showSnackBar(const SnackBar(content: Text('Alarm tes dikirim. Begini bunyi alarm pengingat.')));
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

  Future<void> _pickQuietTime(ReminderProvider provider, {required bool start}) async {
    final s = provider.settings;
    final minutes = start ? s.quietStart : s.quietEnd;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
    );
    if (picked == null) return;
    final value = picked.hour * 60 + picked.minute;
    await provider.updateSettings(start ? s.copyWith(quietStart: value) : s.copyWith(quietEnd: value));
  }

  Future<void> _backup(ReminderProvider provider) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    final now = DateTime.now();
    final saved = await SystemService.instance.saveTextFile(
      BackupService.fileName(now),
      BackupService.encode(provider.items, provider.settings, now),
    );
    if (mounted) setState(() => _busy = false);
    if (saved) {
      messenger.showSnackBar(SnackBar(content: Text('${provider.items.length} pengingat dicadangkan.')));
    }
  }

  Future<void> _restore(ReminderProvider provider) async {
    final messenger = ScaffoldMessenger.of(context);
    final text = await SystemService.instance.openTextFile();
    if (text == null || !mounted) return;
    final BackupContents contents;
    try {
      contents = BackupService.decode(text);
    } on BackupFormatException catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(error.message)));
      return;
    }
    final replace = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Pulihkan cadangan?'),
        content: Text(
          'File ini berisi ${contents.reminders.length} pengingat'
          '${contents.subtaskCount > 0 ? ' dan ${contents.subtaskCount} sub-tugas' : ''}.\n\n'
          '"Gabungkan" menambahkannya ke data sekarang. "Ganti semua" menghapus data sekarang dulu.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Ganti semua')),
          FilledButton(onPressed: () => Navigator.pop(context, false), child: const Text('Gabungkan')),
        ],
      ),
    );
    if (replace == null) return;
    setState(() => _busy = true);
    try {
      await provider.importBackup(contents.reminders, replace: replace);
      if (contents.settings != null) await provider.updateSettings(contents.settings!);
      messenger.showSnackBar(SnackBar(content: Text('${contents.reminders.length} pengingat dipulihkan.')));
    } catch (_) {
      messenger.showSnackBar(const SnackBar(content: Text('Gagal memulihkan. Data sekarang tidak berubah.')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  static String _clock(int minutes) =>
      '${(minutes ~/ 60).toString().padLeft(2, '0')}:${(minutes % 60).toString().padLeft(2, '0')}';

  Widget _cardTitle(BuildContext context, String title, [String? subtitle]) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
        if (subtitle != null) ...[
          const SizedBox(height: 2),
          Text(subtitle, style: TextStyle(color: scheme.onSurfaceVariant)),
        ],
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _label(BuildContext context, String text) => Padding(
        padding: const EdgeInsets.only(top: 12, bottom: 6),
        child: Text(text, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
      );

  @override
  Widget build(BuildContext context) {
    final status = StatusColors.of(context);
    final scheme = Theme.of(context).colorScheme;
    final health = context.watch<HealthProvider>();
    return Consumer<ReminderProvider>(
      builder: (context, provider, _) {
        final preview = WidgetSyncService.pick(provider.items);
        final s = provider.settings;
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _cardTitle(context, 'Supaya pengingat muncul', 'Periksa ini kalau ada pengingat yang tidak muncul.'),
                    if (!health.checked)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: Center(child: CircularProgressIndicator(semanticsLabel: 'Memeriksa izin')),
                      )
                    else ...[
                      _CheckRow(
                        icon: Icons.notifications_outlined,
                        title: 'Izin notifikasi',
                        ok: health.notificationsOn == null ? null : health.notificationsOn! && health.channelsBlocked != true,
                        okText: 'Aktif',
                        problemText: health.notificationsOn == false
                            ? 'Mati. Pengingat tidak akan muncul sama sekali.'
                            : 'Sebagian kategori notifikasi IngatIn dimatikan.',
                        actionLabel: 'Perbaiki',
                        onAction: () => health.fix(health.notificationsOn == false ? HealthIssue.notifications : HealthIssue.channel),
                      ),
                      if (_isAndroid) ...[
                        _CheckRow(
                          icon: Icons.alarm_on_outlined,
                          title: 'Alarm tepat waktu',
                          ok: health.exactAllowed,
                          okText: 'Diizinkan',
                          problemText: 'Belum diizinkan. Pengingat bisa terlambat.',
                          actionLabel: 'Izinkan',
                          onAction: () => health.fix(HealthIssue.exactAlarm),
                        ),
                        _CheckRow(
                          icon: Icons.battery_alert_outlined,
                          title: 'Optimasi baterai',
                          ok: health.batteryIgnored,
                          okText: 'IngatIn dikecualikan',
                          problemText: 'HP bisa menghentikan IngatIn sehingga pengingat tidak muncul.',
                          actionLabel: 'Kecualikan',
                          onAction: () => health.fix(HealthIssue.battery),
                        ),
                        if (health.needsAutostart)
                          _CheckRow(
                            icon: Icons.restart_alt,
                            title: 'Mulai otomatis (Autostart)',
                            ok: health.autostartConfirmed,
                            okText: 'Sudah kamu atur',
                            problemText: 'Di HP merek ini, aktifkan Autostart untuk IngatIn, lalu tekan "Sudah".',
                            actionLabel: 'Buka',
                            onAction: () => health.fix(HealthIssue.autostart),
                            secondaryLabel: 'Sudah',
                            onSecondary: health.confirmAutostart,
                          ),
                        _CheckRow(
                          icon: Icons.battery_saver_outlined,
                          title: 'Penghemat baterai',
                          ok: _saverOn == null ? null : !_saverOn!,
                          okText: 'Mati',
                          problemText: 'Menyala. Sebagian HP menunda notifikasi saat mode ini aktif.',
                        ),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.fullscreen),
                          title: const Text('Alarm layar penuh'),
                          subtitle: Text(
                            'Alarm muncul memenuhi layar walau HP terkunci.',
                            style: TextStyle(color: scheme.onSurfaceVariant),
                          ),
                          trailing: TextButton(onPressed: _askFullScreen, child: const Text('Periksa')),
                        ),
                      ],
                      Wrap(
                        spacing: 8,
                        children: [
                          TextButton.icon(
                            onPressed: _sendTest,
                            icon: const Icon(Icons.alarm),
                            label: const Text('Coba bunyi alarm'),
                          ),
                          if (_isAndroid)
                            TextButton.icon(
                              onPressed: SystemService.instance.openNotificationSettings,
                              icon: const Icon(Icons.settings_outlined),
                              label: const Text('Pengaturan notifikasi HP'),
                            ),
                        ],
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
                    _cardTitle(context, 'Cara mengingatkan'),
                    _label(context, 'Bunyi alarm untuk'),
                    SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<AlarmScope>(
                        showSelectedIcon: false,
                        segments: const [
                          ButtonSegment(value: AlarmScope.all, label: Text('Semua pengingat')),
                          ButtonSegment(value: AlarmScope.high, label: Text('Prioritas tinggi')),
                        ],
                        selected: {s.alarmScope},
                        onSelectionChanged: (value) => provider.updateSettings(s.copyWith(alarmScope: value.first)),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Alarm berbunyi terus sampai ditanggapi, saat jam kegiatan atau saat tenggat. Pengingat H-3, H-1, dan 2 jam tetap notifikasi biasa.',
                      style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
                    ),
                    _label(context, 'Durasi tunda'),
                    Wrap(
                      spacing: 8,
                      children: AppSettings.snoozeChoices
                          .map((m) => ChoiceChip(
                                label: Text('$m menit'),
                                selected: s.snoozeMinutes == m,
                                onSelected: (_) => provider.updateSettings(s.copyWith(snoozeMinutes: m)),
                              ))
                          .toList(),
                    ),
                    const SizedBox(height: 4),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Jam sunyi'),
                      subtitle: Text(
                        'Prioritas sedang dan rendah tetap muncul tapi tanpa bunyi. Prioritas tinggi tetap berbunyi.',
                        style: TextStyle(color: scheme.onSurfaceVariant),
                      ),
                      value: s.quietEnabled,
                      onChanged: (value) => provider.updateSettings(s.copyWith(quietEnabled: value)),
                    ),
                    if (s.quietEnabled)
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => _pickQuietTime(provider, start: true),
                              child: Text('Mulai ${_clock(s.quietStart)}'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => _pickQuietTime(provider, start: false),
                              child: Text('Selesai ${_clock(s.quietEnd)}'),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            const ThemePicker(),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _cardTitle(context, 'Data', 'Semua data tersimpan di HP ini. Cadangkan sebelum ganti HP.'),
                    if (_isAndroid)
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          FilledButton.tonalIcon(
                            onPressed: _busy ? null : () => _backup(provider),
                            icon: const Icon(Icons.save_alt),
                            label: const Text('Cadangkan ke file'),
                          ),
                          OutlinedButton.icon(
                            onPressed: _busy ? null : () => _restore(provider),
                            icon: const Icon(Icons.restore),
                            label: const Text('Pulihkan dari file'),
                          ),
                        ],
                      )
                    else
                      Text('Cadangan baru tersedia untuk Android.', style: TextStyle(color: scheme.onSurfaceVariant)),
                    _label(context, 'Hapus otomatis riwayat selesai'),
                    Wrap(
                      spacing: 8,
                      children: AppSettings.autoCleanChoices
                          .map((days) => ChoiceChip(
                                label: Text(days == 0 ? 'Tidak pernah' : 'Setelah $days hari'),
                                selected: s.autoCleanDays == days,
                                onSelected: (_) => provider.updateSettings(s.copyWith(autoCleanDays: days)),
                              ))
                          .toList(),
                    ),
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
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  const _CheckRow({
    required this.icon,
    required this.title,
    required this.ok,
    required this.okText,
    required this.problemText,
    this.actionLabel,
    this.onAction,
    this.secondaryLabel,
    this.onSecondary,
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
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextButton(onPressed: onAction, child: Text(actionLabel!)),
                if (onSecondary != null) TextButton(onPressed: onSecondary, child: Text(secondaryLabel!)),
              ],
            )
          : null,
    );
  }
}
