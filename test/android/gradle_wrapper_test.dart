import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Penjaga `android/gradle/wrapper/gradle-wrapper.properties`. File ini hanya
/// dibaca CI dan Gradle, jadi kesalahan di dalamnya tidak ketahuan dari
/// `flutter analyze` maupun test fitur — build APK baru gagal di GitHub Actions.
void main() {
  final wrapper = File('android/gradle/wrapper/gradle-wrapper.properties')
      .readAsStringSync();
  final distributionUrl = RegExp(r'^distributionUrl=(.+)$', multiLine: true)
      .firstMatch(wrapper)!
      .group(1)!
      .replaceAll(r'\:', ':');

  test('wrapper memakai distribusi -all, bukan -bin', () {
    // -all membawa source dan dokumentasi Gradle yang dipakai IDE. Menukarnya
    // ke -bin hanya menghemat unduhan, tapi diam-diam menghapus isi itu.
    expect(distributionUrl, endsWith('-all.zip'));
  });

  test('versi Gradle memenuhi minimum AGP di settings.gradle.kts', () {
    final settings = File('android/settings.gradle.kts').readAsStringSync();
    final agp = RegExp(r'id\("com\.android\.application"\) version "([^"]+)"')
        .firstMatch(settings)!
        .group(1)!;

    // Minimum Gradle per AGP minor, dari release notes AGP. Tambahkan baris
    // saat AGP dinaikkan; test sengaja gagal kalau barisnya belum ada.
    const minGradle = {'9.3': '9.5.0', '9.5': '9.6.0'};
    final need = minGradle[agp.split('.').take(2).join('.')];
    expect(need, isNotNull, reason: 'AGP $agp belum punya baris minimum Gradle');

    final have = RegExp(r'gradle-(\d+\.\d+(?:\.\d+)?)-')
        .firstMatch(distributionUrl)!
        .group(1)!;
    expect(
      _compare(have, need!),
      greaterThanOrEqualTo(0),
      reason: 'AGP $agp butuh Gradle >= $need, wrapper memakai $have',
    );
  });
}

int _compare(String a, String b) {
  final x = [...a.split('.').map(int.parse), 0, 0];
  final y = [...b.split('.').map(int.parse), 0, 0];
  for (var i = 0; i < 3; i++) {
    if (x[i] != y[i]) return x[i] - y[i];
  }
  return 0;
}
