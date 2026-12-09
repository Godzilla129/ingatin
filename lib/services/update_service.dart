import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

class UpdateInfo {
  final String latestVersion;
  final String releaseNotes;
  final String downloadUrl;

  const UpdateInfo({
    required this.latestVersion,
    required this.releaseNotes,
    required this.downloadUrl,
  });
}

class UpdateService {
  UpdateService._();
  static final UpdateService instance = UpdateService._();

  // Keep in sync with pubspec.yaml version (without +build).
  static const currentVersion = '3.1.0';
  static const downloadUrl = 'https://ingatin.codeinhub.my.id';
  static const supportEmail = 'rahmadadib74@gmail.com';
  static const _releasesApi = 'https://api.github.com/repos/Godzilla129/ingatin/releases/latest';

  static List<int> _parseParts(String version) {
    final cleaned = version.trim().replaceFirst(RegExp(r'^[vV]'), '').split('+').first.split('-').first;
    final parts = cleaned.split('.').map((p) => int.tryParse(p) ?? 0).toList();
    while (parts.length < 3) {
      parts.add(0);
    }
    return parts.take(3).toList();
  }

  static bool isNewerVersion(String latest, String current) {
    final a = _parseParts(latest);
    final b = _parseParts(current);
    for (var i = 0; i < 3; i++) {
      if (a[i] != b[i]) return a[i] > b[i];
    }
    return false;
  }

  Future<UpdateInfo?> checkForUpdate() async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 6);
    try {
      final request = await client.getUrl(Uri.parse(_releasesApi));
      request.headers.set(HttpHeaders.userAgentHeader, 'IngatIn/$currentVersion');
      request.headers.set(HttpHeaders.acceptHeader, 'application/vnd.github+json');
      final response = await request.close().timeout(const Duration(seconds: 6));
      if (response.statusCode != 200) return null;

      final body = await response.transform(utf8.decoder).join();
      final data = jsonDecode(body);
      if (data is! Map<String, dynamic>) return null;
      if (data['draft'] == true || data['prerelease'] == true) return null;

      final tag = (data['tag_name'] as String?)?.trim() ?? '';
      if (tag.isEmpty || !isNewerVersion(tag, currentVersion)) return null;

      return UpdateInfo(
        latestVersion: tag,
        releaseNotes: (data['body'] as String?)?.trim() ?? '',
        downloadUrl: downloadUrl,
      );
    } catch (error) {
      debugPrint('Cek update dilewati: $error');
      return null;
    } finally {
      client.close(force: true);
    }
  }

  static Future<bool> openDownloadPage() async {
    final uri = Uri.parse(downloadUrl);
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  static String _encodeQuery(Map<String, String> params) => params.entries
      .map((e) => '${Uri.encodeComponent(e.key)}=${Uri.encodeComponent(e.value)}')
      .join('&');

  static Uri buildBugReportUri({
    required String category,
    required String description,
    String? steps,
    String? platformLabel,
  }) {
    final platform = platformLabel ?? defaultTargetPlatform.name;
    final buffer = StringBuffer()
      ..writeln('Halo Tim IngatIn,')
      ..writeln()
      ..writeln('Kategori masalah: $category')
      ..writeln('Deskripsi bug:')
      ..writeln(description.trim());
    if (steps != null && steps.trim().isNotEmpty) {
      buffer
        ..writeln()
        ..writeln('Langkah kejadian:')
        ..writeln(steps.trim());
    }
    buffer
      ..writeln()
      ..writeln('---')
      ..writeln('Versi aplikasi: v$currentVersion')
      ..writeln('Platform: $platform');

    return Uri(
      scheme: 'mailto',
      path: supportEmail,
      query: _encodeQuery({
        'subject': '[IngatIn v$currentVersion] Laporan Bug: $category',
        'body': buffer.toString(),
      }),
    );
  }

  static Future<bool> sendBugReport({
    required String category,
    required String description,
    String? steps,
  }) async {
    final uri = buildBugReportUri(
      category: category,
      description: description,
      steps: steps,
    );
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}
