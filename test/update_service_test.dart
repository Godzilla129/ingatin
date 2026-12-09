import 'package:flutter_test/flutter_test.dart';
import 'package:ingatin/services/update_service.dart';

void main() {
  test('isNewerVersion compares semantic versions with or without v prefix', () {
    expect(UpdateService.isNewerVersion('v2.1', '2.0.0'), isTrue);
    expect(UpdateService.isNewerVersion('v2.0.1', '2.0.0'), isTrue);
    expect(UpdateService.isNewerVersion('3.0.0', '2.9.9'), isTrue);
    expect(UpdateService.isNewerVersion('v2.0', '2.0.0'), isFalse);
    expect(UpdateService.isNewerVersion('v2.0.0', '2.0.0'), isFalse);
    expect(UpdateService.isNewerVersion('v1.9.5', '2.0.0'), isFalse);
  });

  test('buildBugReportUri targets developer email and encodes spaces cleanly', () {
    final uri = UpdateService.buildBugReportUri(
      category: 'Notifikasi / Alarm',
      description: 'Alarm tidak berbunyi saat layar mati',
      steps: 'Buat jadwal lalu kunci layar',
      platformLabel: 'android',
    );
    expect(uri.scheme, 'mailto');
    expect(uri.path, 'rahmadadib74@gmail.com');
    expect(uri.query, contains('subject='));
    expect(uri.query, contains('body='));
    expect(uri.query, isNot(contains('+')));
    expect(Uri.decodeComponent(uri.query), contains('Notifikasi / Alarm'));
    expect(Uri.decodeComponent(uri.query), contains('Alarm tidak berbunyi saat layar mati'));
    expect(Uri.decodeComponent(uri.query), contains('Buat jadwal lalu kunci layar'));
  });

  test('downloadUrl points to the IngatIn download website', () {
    expect(UpdateService.downloadUrl, 'https://ingatin.codeinhub.my.id');
  });
}
