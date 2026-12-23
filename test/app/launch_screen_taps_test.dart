import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/core/downloads/system_downloader.dart';
import 'package:mre_quran/features/mushaf/domain/mushaf_edition.dart';

/// Android decides the launch screen of a tap from the options its
/// PendingIntent was made with (D-218), and nothing in the theme can stand in
/// for them. These hold the native code to that.
void main() {
  const main = 'android/app/src/main';
  const kotlin = '$main/kotlin/net/mrecode/mre_quran';
  String read(String path) => File(path).readAsStringSync();

  test('only openAppIntent makes a PendingIntent that opens the app', () {
    // The others open a screen with no launch screen of the app's.
    const others = <String, int>{
      'LaunchOptions.kt': 1,
      // WidgetTapActivity, which draws nothing, and the ringing alarm.
      'TasbihWidgetProvider.kt': 1,
      'PrayerWidgetRenderer.kt': 1,
      'PrayerAlarmService.kt': 1,
    };
    final found = <String, int>{};
    for (final file in Directory(kotlin).listSync().whereType<File>()) {
      final count = RegExp(r'PendingIntent\s*\.\s*getActivit(y|ies)\(')
          .allMatches(file.readAsStringSync())
          .length;
      if (count > 0) found[file.uri.pathSegments.last] = count;
    }
    expect(found, others, reason: 'open MainActivity with openAppIntent');
  });

  test('every download group has its tap made first', () {
    final list = RegExp(r'DOWNLOAD_GROUPS = listOf\(([^)]*)\)')
        .firstMatch(read('$kotlin/PluginTaps.kt'))![1]!;
    expect(
      {for (final match in RegExp('"([^"]+)"').allMatches(list)) match[1]},
      {
        for (final e in MushafEditions.all) e.downloadGroup,
        SystemDownloader.recitationGroup,
        SystemDownloader.voiceGroup,
        SystemDownloader.tafsirGroup,
      },
    );
  });

  test('the plugins are the versions whose PendingIntents were read', () {
    final lock = read('pubspec.lock');
    for (final MapEntry(key: name, value: version) in const {
      // ReminderReceiver.
      'flutter_local_notifications': '22.3.1',
      // PluginTaps.
      'background_downloader': '9.6.3',
      'audio_service': '0.18.19',
    }.entries) {
      final block = RegExp('\n  $name:\n(?:    .*\n|      .*\n)+')
          .firstMatch(lock)![0]!;
      expect(block, contains('version: "$version"'), reason: name);
    }
  });

  test('the theme asks for the icon on every other start', () {
    for (final values in ['values-v31', 'values-night-v31']) {
      expect(
        read('$main/res/$values/styles.xml'),
        contains('windowSplashScreenBehavior" tools:targetApi="33">icon_'),
      );
    }
  });
}
