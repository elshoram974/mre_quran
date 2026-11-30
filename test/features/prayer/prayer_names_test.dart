import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/features/prayer/domain/prayer_times.dart';
import 'package:mre_quran/features/prayer/presentation/prayer_times_card.dart';
import 'package:mre_quran/features/prayer/presentation/prayer_times_page.dart';

import '../../helpers/prayer_pages.dart';

final _cairo = PrayerPlace(30.04, 31.24);

/// Friday 9 October 2026, nine in the morning: Dhuhr is next.
final _friday = DateTime(2026, 10, 9, 9);

void main() {
  group('on a Friday', () {
    testWidgets('ar: the next prayer and its row are the Friday prayer', (
      tester,
    ) async {
      await pumpPrayerPage(
        tester,
        home: const Scaffold(body: PrayerTimesPage()),
        place: _cairo,
        now: _friday,
      );
      // The next-prayer card and the row in the day's times.
      expect(find.text('الجمعة'), findsNWidgets(2));
      expect(find.text('الظهر'), findsNothing);
    });

    testWidgets('en: the card elsewhere names it too', (tester) async {
      await pumpPrayerPage(
        tester,
        home: const Scaffold(body: Center(child: PrayerTimesCard())),
        place: _cairo,
        now: _friday,
        locale: 'en',
      );
      expect(find.textContaining("Jumu'ah ·"), findsOneWidget);
      expect(find.textContaining('Dhuhr'), findsNothing);
    });

    testWidgets('on another day Dhuhr keeps its name', (tester) async {
      await pumpPrayerPage(
        tester,
        home: const Scaffold(body: PrayerTimesPage()),
        place: _cairo,
        locale: 'en',
        now: DateTime(2026, 10, 8, 9),
      );
      expect(find.text('Dhuhr'), findsNWidgets(2));
      expect(find.text("Jumu'ah"), findsNothing);
    });
  });

  group('the clock the phone is set to', () {
    testWidgets('24-hour: afternoon times read 13 and on', (tester) async {
      await pumpPrayerPage(
        tester,
        home: const Scaffold(body: PrayerTimesPage()),
        place: _cairo,
        locale: 'en',
        now: DateTime(2026, 10, 8, 9),
        use24Hour: true,
      );
      // In either digits the app may show.
      expect(
        find.textContaining(RegExp(r'^[1١][2-9٢-٩]:[0-9٠-٩]{2}$')),
        findsWidgets,
      );
      expect(find.textContaining('PM'), findsNothing);
    });

    testWidgets('12-hour: with AM and PM', (tester) async {
      await pumpPrayerPage(
        tester,
        home: const Scaffold(body: PrayerTimesPage()),
        place: _cairo,
        locale: 'en',
        now: DateTime(2026, 10, 8, 9),
      );
      expect(find.textContaining('PM'), findsWidgets);
    });
  });
}
