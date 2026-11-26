import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/reminder_item.dart';
import '../providers/reminder_provider.dart';
import '../theme/app_theme.dart';

class AddReminderSheet extends StatefulWidget {
  final ReminderItem? item;
  final String? initialType;
  const AddReminderSheet({super.key, this.item, this.initialType});

  @override
  State<AddReminderSheet> createState() => _AddReminderSheetState();
}

class _AddReminderSheetState extends State<AddReminderSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _notes;
  late String _type;
  late String _priority;
  late DateTime _date;
  late TimeOfDay _time;
  late bool _h3;
  late bool _h1;
  late bool _h2;
  late bool _atDue;
  bool _saving = false;

  bool get _isEdit => widget.item != null;
  bool get _isDeadline => _type == ReminderType.deadline;

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    _title = TextEditingController(text: item?.title);
    _notes = TextEditingController(text: item?.notes);
    _type = item?.type ?? widget.initialType ?? ReminderType.today;
    _priority = item?.priority ?? 'Sedang';
    final start = item?.scheduledAt ?? DateTime.now().add(const Duration(hours: 1));
    _date = DateTime(start.year, start.month, start.day);
    _time = TimeOfDay.fromDateTime(start);
    _h3 = item?.reminderH3 ?? true;
    _h1 = item?.reminderH1 ?? true;
    _h2 = item?.reminder2H ?? true;
    _atDue = item?.reminderAtDue ?? true;
  }

  @override
  void dispose() {
    _title.dispose();
    _notes.dispose();
    super.dispose();
  }

  static const _quickDays = {'Hari ini': 0, 'Besok': 1, 'Lusa': 2, 'Minggu depan': 7};

  DateTime get _today {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  DateTime get _scheduled => DateTime(_date.year, _date.month, _date.day, _time.hour, _time.minute);

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    final scheme = Theme.of(context).colorScheme;
    final inPast = !_scheduled.isAfter(DateTime.now());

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
              Text(_isEdit ? 'Ubah pengingat' : 'Pengingat baru',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: ReminderType.today, label: Text('Kegiatan'), icon: Icon(Icons.event_outlined)),
                    ButtonSegment(value: ReminderType.deadline, label: Text('Deadline'), icon: Icon(Icons.assignment_outlined)),
                  ],
                  selected: {_type},
                  onSelectionChanged: (value) => setState(() => _type = value.first),
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _title,
                autofocus: !_isEdit,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: _isDeadline ? 'Nama tugas' : 'Nama kegiatan',
                  hintText: _isDeadline ? 'Contoh: Laporan praktikum Basis Data' : 'Contoh: Kuliah Statistika',
                  border: const OutlineInputBorder(),
                ),
                validator: (value) => value == null || value.trim().isEmpty ? 'Judul wajib diisi' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _notes,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Catatan (opsional)',
                  hintText: 'Ikut tampil di notifikasi',
                  border: OutlineInputBorder(),
                ),
                maxLines: 2,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _priority,
                decoration: const InputDecoration(
                  labelText: 'Prioritas',
                  helperText: 'Prioritas tinggi berbunyi seperti alarm',
                  border: OutlineInputBorder(),
                ),
                items: const ['Tinggi', 'Sedang', 'Rendah']
                    .map((value) => DropdownMenuItem(value: value, child: Text(value)))
                    .toList(),
                onChanged: (value) => setState(() => _priority = value ?? 'Sedang'),
              ),
              const SizedBox(height: 4),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.calendar_month_outlined),
                title: Text(_isDeadline ? 'Tanggal tenggat' : 'Tanggal'),
                subtitle: Text(DateFormat('EEEE, d MMMM y', 'id_ID').format(_date)),
                onTap: _pickDate,
              ),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: _quickDays.entries.map((entry) {
                  final day = _today.add(Duration(days: entry.value));
                  return ChoiceChip(
                    label: Text(entry.key),
                    selected: _date == day,
                    onSelected: (_) => setState(() => _date = day),
                  );
                }).toList(),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.schedule),
                title: Text(_isDeadline ? 'Jam tenggat' : 'Jam'),
                subtitle: Text(_time.format(context)),
                onTap: _pickTime,
              ),
              if (inPast)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    'Waktu ini sudah lewat, jadi tidak ada notifikasi yang akan muncul.',
                    style: TextStyle(color: StatusColors.of(context).warning),
                  ),
                ),
              if (_isDeadline) ...[
                const SizedBox(height: 4),
                Text('Ingatkan saya', style: Theme.of(context).textTheme.titleSmall),
                CheckboxListTile(contentPadding: EdgeInsets.zero, value: _h3, title: const Text('3 hari sebelum'), onChanged: (v) => setState(() => _h3 = v ?? false)),
                CheckboxListTile(contentPadding: EdgeInsets.zero, value: _h1, title: const Text('1 hari sebelum'), onChanged: (v) => setState(() => _h1 = v ?? false)),
                CheckboxListTile(contentPadding: EdgeInsets.zero, value: _h2, title: const Text('2 jam sebelum'), onChanged: (v) => setState(() => _h2 = v ?? false)),
                CheckboxListTile(contentPadding: EdgeInsets.zero, value: _atDue, title: const Text('Saat tenggat'), onChanged: (v) => setState(() => _atDue = v ?? false)),
                if (!_h3 && !_h1 && !_h2 && !_atDue)
                  Text('Tanpa pilihan di atas, deadline ini tidak akan mengirim notifikasi.',
                      style: TextStyle(color: scheme.onSurfaceVariant)),
              ],
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _saving ? null : _save,
                  child: Text(_saving ? 'Menyimpan...' : (_isEdit ? 'Simpan perubahan' : 'Simpan pengingat')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final first = _date.isBefore(now) ? _date : now.subtract(const Duration(days: 365));
    final value = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: first,
      lastDate: now.add(const Duration(days: 365 * 3)),
    );
    if (value != null) setState(() => _date = value);
  }

  Future<void> _pickTime() async {
    final value = await showTimePicker(context: context, initialTime: _time);
    if (value != null) setState(() => _time = value);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final provider = context.read<ReminderProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final original = widget.item;
    final scheduled = _scheduled;
    final timeChanged = original != null && original.scheduledAt != scheduled;
    final notes = _notes.text.trim();

    final item = ReminderItem(
      id: original?.id,
      title: _title.text.trim(),
      notes: notes.isEmpty ? null : notes,
      type: _type,
      priority: _priority,
      scheduledAt: scheduled,
      isCompleted: original?.isCompleted ?? false,
      // A new time replaces any pending snooze.
      snoozedUntil: timeChanged ? null : original?.snoozedUntil,
      reminderH3: _h3,
      reminderH1: _h1,
      reminder2H: _h2,
      reminderAtDue: _atDue,
    );

    setState(() => _saving = true);
    try {
      final scheduledOk = original == null ? await provider.add(item) : await provider.update(item);
      if (mounted) navigator.pop();
      if (!scheduledOk) {
        messenger.showSnackBar(const SnackBar(
          content: Text('Tersimpan, tapi notifikasi gagal dijadwalkan. Cek tab Pengaturan.'),
        ));
      }
    } catch (_) {
      if (mounted) setState(() => _saving = false);
      messenger.showSnackBar(const SnackBar(content: Text('Gagal menyimpan. Coba lagi.')));
    }
  }
}
