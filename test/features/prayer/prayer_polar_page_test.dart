import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/features/prayer/domain/prayer_times.dart';
import 'package:mre_quran/features/prayer/presentation/prayer_times_page.dart';

import '../../helpers/prayer_pages.dart';

/// Tromso: no sunset in midsummer.
final _tromso = PrayerPlace(69.6492, 18.9553);

void main() {
  for (final (locale, words) in [
    ('ar', 'لا تشرق الشمس ولا تغرب'),
    ('en', 'The sun does not rise or set'),
  ]) {
    testWidgets('$locale: the page says the times are of another latitude', (
      tester,
    ) async {
      await pumpPrayerPage(
        tester,
        home: const Scaffold(body: PrayerTimesPage()),
        place: _tromso,
        locale: locale,
        now: DateTime(2026, 6, 21, 12),
      );
      expect(find.textContaining(words), findsOneWidget);
      expect(find.textContaining(RegExp(r'48\.5|٤٨\.٥')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a place with a sunset has no such notice', (tester) async {
    await pumpPrayerPage(
      tester,
      home: const Scaffold(body: PrayerTimesPage()),
      place: PrayerPlace(30.04, 31.24),
      locale: 'en',
      now: DateTime(2026, 6, 21, 12),
    );
    expect(find.textContaining('does not rise or set'), findsNothing);
  });
}
