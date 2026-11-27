import 'dart:convert';

import 'package:intl/intl.dart';

import '../models/reminder_item.dart';
import 'app_settings.dart';

class BackupContents {
  final List<ReminderItem> reminders;
  final AppSettings? settings;
  final DateTime? exportedAt;

  const BackupContents(this.reminders, this.settings, this.exportedAt);

  int get subtaskCount => reminders.fold(0, (sum, item) => sum + item.subtasks.length);
}

class BackupFormatException implements Exception {
  final String message;
  const BackupFormatException(this.message);

  @override
  String toString() => message;
}

class BackupService {
  static const schemaVersion = 3;

  static String fileName(DateTime now) => 'ingatin_backup_${DateFormat('yyyyMMdd_HHmm').format(now)}.json';

  static String encode(List<ReminderItem> items, AppSettings settings, DateTime now) {
    return const JsonEncoder.withIndent('  ').convert({
      'app': 'IngatIn',
      'schemaVersion': schemaVersion,
      'exportedAt': now.toIso8601String(),
      'settings': settings.toJson(),
      'reminders': items.map((item) => item.toJson()).toList(),
    });
  }

  // Rejects anything that is not an IngatIn backup instead of importing half of it.
  static BackupContents decode(String text) {
    final Object? root;
    try {
      root = jsonDecode(text);
    } on FormatException {
      throw const BackupFormatException('File ini bukan JSON yang valid.');
    }
    if (root is! Map || root['app'] != 'IngatIn') {
      throw const BackupFormatException('File ini bukan cadangan IngatIn.');
    }
    final version = root['schemaVersion'];
    if (version is! int || version > schemaVersion) {
      throw const BackupFormatException('Cadangan ini dibuat versi IngatIn yang lebih baru. Perbarui aplikasinya dulu.');
    }
    final list = root['reminders'];
    if (list is! List) throw const BackupFormatException('Isi cadangan tidak lengkap.');
    final reminders = <ReminderItem>[];
    for (final entry in list) {
      try {
        reminders.add(ReminderItem.fromJson(Map<String, Object?>.from(entry as Map)));
      } catch (_) {
        throw const BackupFormatException('Ada pengingat yang rusak di file cadangan.');
      }
    }
    final settings = root['settings'] is Map ? AppSettings.fromJson(Map<String, Object?>.from(root['settings'] as Map)) : null;
    final exportedAt = root['exportedAt'] is String ? DateTime.tryParse(root['exportedAt'] as String) : null;
    return BackupContents(reminders, settings, exportedAt);
  }
}
