import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/app/router.dart';
import 'package:mre_quran/core/features/app_feature.dart';

void main() {
  test('only a list naming a known feature restricts', () {
    for (final names in [
      <Object?>[],
      ['unknown'],
      [3],
    ]) {
      expect(Features.of(names), Features.all);
    }
    final some = Features.of(['adhkar', 'unknown']);
    expect(some.has(AppFeature.adhkar), isTrue);
    expect(some.has(AppFeature.listen), isFalse);
  });

  test('a feature is off without what it needs', () {
    final some = Features.of(['playlists', 'adhan']);
    expect(some.has(AppFeature.playlists), isFalse);
    expect(some.has(AppFeature.adhan), isFalse);
    expect(some.recites, isFalse);
  });

  test('routes of a feature that is off are turned away', () {
    final some = Features.of(['adhkar']);
    for (final route in [
      AppRoute.listen,
      AppRoute.listenPlaylists,
      AppRoute.listenCar,
      AppRoute.listenSleep,
      AppRoute.listenDownloads,
      AppRoute.prayerTimes,
      AppRoute.prayerAlarms,
      AppRoute.prayerCalendar,
      AppRoute.qibla,
      AppRoute.mosques,
      AppRoute.mosqueAdd,
      AppRoute.reminders,
      AppRoute.widgets,
      AppRoute.adhan,
      AppRoute.quranSearch,
      AppRoute.prayerGuide,
      AppRoute.toolsDuas,
      AppRoute.settingsOffline,
      AppRoute.recitationStorage,
      AppRoute.settingsDownloads,
      AppRoute.settingsTafsirDownloads,
    ]) {
      expect(isLocationAllowed(some, route.path), isFalse, reason: route.path);
      expect(isLocationAllowed(Features.all, route.path), isTrue);
    }
    expect(isLocationAllowed(some, '/adhkar/morning'), isTrue);
    expect(isLocationAllowed(some, AppRoute.toolsAdhkar.path), isTrue);
  });

  test('the Mushaf, its index, the settings and the licences stay', () {
    final nothing = Features.of(['qibla']);
    for (final route in [
      AppRoute.reader,
      AppRoute.quranIndex,
      AppRoute.settings,
      AppRoute.settingsView,
      AppRoute.settingsPrivacy,
      AppRoute.privacyPolicy,
      AppRoute.licences,
    ]) {
      expect(isLocationAllowed(nothing, route.path), isTrue);
    }
    expect(isTabAllowed(nothing, AppRoute.listen), isFalse);
    expect(isTabAllowed(nothing, AppRoute.tools), isTrue);
    expect(isTabAllowed(Features.of(['licences']), AppRoute.tools), isFalse);
  });
}
