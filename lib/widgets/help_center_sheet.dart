import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../services/update_service.dart';

class HelpCenterSheet extends StatefulWidget {
  const HelpCenterSheet({super.key});

  @override
  State<HelpCenterSheet> createState() => _HelpCenterSheetState();
}

class _HelpCenterSheetState extends State<HelpCenterSheet> {
  final _formKey = GlobalKey<FormState>();
  final _description = TextEditingController();
  final _steps = TextEditingController();
  String _category = _categories.first;
  bool _sending = false;

  static const _categories = [
    'Notifikasi / Alarm',
    'Tema & Tampilan',
    'Widget Layar Utama',
    'Jadwal & Deadline',
    'Lainnya',
  ];

  @override
  void dispose() {
    _description.dispose();
    _steps.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    setState(() => _sending = true);
    try {
      final launched = await UpdateService.sendBugReport(
        category: _category,
        description: _description.text,
        steps: _steps.text,
      );
      if (!mounted) return;
      if (launched) {
        navigator.pop();
        messenger.showSnackBar(const SnackBar(
          content: Text('Aplikasi email dibuka. Tekan Kirim untuk mengirim laporan ke pembuat aplikasi.'),
        ));
      } else {
        setState(() => _sending = false);
        messenger.showSnackBar(const SnackBar(
          content: Text('Tidak ada aplikasi email di HP ini. Salin alamat email di bawah untuk melapor.'),
        ));
      }
    } catch (_) {
      if (mounted) setState(() => _sending = false);
      messenger.showSnackBar(const SnackBar(
        content: Text('Gagal membuka aplikasi email. Coba salin alamat email di bawah.'),
      ));
    }
  }

  Future<void> _copyEmail() async {
    await Clipboard.setData(const ClipboardData(text: UpdateService.supportEmail));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      content: Text('Email ${UpdateService.supportEmail} disalin.'),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Pusat bantuan', style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(
                'Temukan bug atau kendala? Kirim laporanmu langsung ke email pembuat aplikasi.',
                style: TextStyle(color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _category,
                decoration: const InputDecoration(
                  labelText: 'Kategori masalah',
                  border: OutlineInputBorder(),
                ),
                items: _categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                onChanged: (value) => setState(() => _category = value ?? _categories.first),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _description,
                textCapitalization: TextCapitalization.sentences,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Ceritakan bug yang terjadi',
                  hintText: 'Contoh: Notifikasi tidak muncul saat layar mati',
                  border: OutlineInputBorder(),
                ),
                validator: (value) =>
                    value == null || value.trim().isEmpty ? 'Deskripsi bug wajib diisi' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _steps,
                textCapitalization: TextCapitalization.sentences,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Langkah kejadian (opsional)',
                  hintText: 'Contoh: Tambah kegiatan lalu pilih prioritas tinggi',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _sending ? null : _submit,
                  icon: const Icon(Icons.send_outlined),
                  label: Text(_sending ? 'Membuka email...' : 'Kirim laporan ke email'),
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Tujuan: ${UpdateService.supportEmail}',
                      style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _copyEmail,
                    icon: const Icon(Icons.copy, size: 16),
                    label: const Text('Salin email'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
