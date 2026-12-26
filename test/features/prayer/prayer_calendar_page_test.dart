import 'dart:async';

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/app/router.dart';
import 'package:mre_quran/core/theme/app_palette.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/core/widgets/app_inert.dart';
import 'package:mre_quran/core/widgets/app_tag.dart';
import 'package:mre_quran/features/prayer/domain/hijri_date.dart';
import 'package:mre_quran/features/prayer/domain/prayer_alerts.dart';
import 'package:mre_quran/features/prayer/domain/prayer_times.dart';
import 'package:mre_quran/features/prayer/presentation/prayer_calendar_day.dart';
import 'package:mre_quran/features/prayer/presentation/prayer_calendar_page.dart';
import 'package:mre_quran/features/prayer/presentation/prayer_labels.dart';
import 'package:mre_quran/features/prayer/presentation/prayer_times_page.dart';
import 'package:mre_quran/features/settings/application/digits_provider.dart';

import '../../helpers/prayer_pages.dart';

final _cairo = PrayerPlace(30.04, 31.24);

/// Nine in the morning of Thursday 8 October 2026, the harness's clock.
final _now = DateTime(2026, 10, 8, 9);

Future<PrayerPageHarness> _pump(
  WidgetTester tester, {
  PrayerSettings settings = const PrayerSettings(),
  PrayerPlace? place,
  bool placed = true,
  String locale = 'ar',
  Size size = const Size(390, 844),
  double textScale = 1,
  ThemeData? theme,
  DateTime? now,
  bool use24Hour = false,
  Future<void>? hold,
  Widget home = const PrayerCalendarPage(),
}) => pumpPrayerPage(
  tester,
  home: home,
  settings: settings,
  place: place,
  placed: placed,
  locale: locale,
  size: size,
  textScale: textScale,
  theme: theme,
  now: now,
  use24Hour: use24Hour,
  hold: hold,
  routes: [
    GoRoute(
      path: AppRoute.prayerCalendar.path,
      builder: (_, _) => const PrayerCalendarPage(),
    ),
    GoRoute(
      path: AppRoute.prayerLocationPicker.path,
      builder: (_, _) => const Scaffold(body: Text('map')),
    ),
  ],
);

/// Today's card: the one carrying the «today» tag.
Finder _todayCard(String today) => find.ancestor(
  of: find.widgetWithText(AppTag, today),
  matching: find.byType(PrayerCalendarDay),
);

/// The days of the month on screen.
List<PrayerCalendarDay> _days(WidgetTester tester) => tester
    .widgetList<PrayerCalendarDay>(find.byType(PrayerCalendarDay))
    .toList();

/// [time] as the page writes it.
String _clock(WidgetTester tester, DateTime time, {bool arabic = true}) =>
    formatPrayerTime(
      tester.element(find.byType(PrayerCalendarDay).first),
      time,
      (value) => formatDisplayDigits(value, arabic: arabic),
    );

/// The bar's back button and the month arrows share the icon, so the arrows
/// are found by what they say.
Future<void> _press(WidgetTester tester, String tooltip) async {
  await tester.tap(find.byTooltip(tooltip));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shows today\'s Hijri month under its name and Gregorian '
      'days, with today marked, in view and at its own times', (tester) async {
    await _pump(tester);
    // 8 October 2026 is 27 Rabi' al-Thani 1448.
    expect(HijriDate.of(_now).month, 4);
    expect(find.text('ربيع الآخر ١٤٤٨ هـ'), findsOneWidget);
    expect(find.textContaining('٢٠٢٦ – '), findsOneWidget);
    final days = _days(tester);
    expect(days.length, anyOf(29, 30));
    expect(
      [for (final d in days) d.day.hijriDay],
      [for (var i = 1; i <= days.length; i++) i],
    );
    final card = _todayCard('اليوم');
    expect(card, findsOneWidget);
    final today = tester.widget<PrayerCalendarDay>(card);
    expect(today.day.hijriDay, HijriDate.of(_now).day);
    // Scrolled to: the whole card is on screen, under the header.
    final rect = tester.getRect(card);
    expect(rect.top, greaterThan(0));
    expect(rect.bottom, lessThanOrEqualTo(844));
    // The times are the ones the app works out for today.
    final times = PrayerDay.compute(_cairo, PrayerMethod.egyptian, _now);
    for (final time in [
      times.fajr,
      times.sunrise,
      times.dhuhr,
      times.asr,
      times.maghrib,
      times.isha,
    ]) {
      expect(
        find.descendant(of: card, matching: find.text(_clock(tester, time))),
        findsOneWidget,
      );
    }
  });

  testWidgets('every day is at the person\'s method and tuning, on the '
      '24-hour clock when the phone is', (tester) async {
    const settings = PrayerSettings(
      method: PrayerMethod.ummAlQura,
      offsets: {DailyPrayer.fajr: 7},
      elevation: 400,
    );
    await _pump(tester, settings: settings, use24Hour: true, locale: 'en');
    for (final card in _days(tester)) {
      expect(
        card.day.times,
        PrayerDay.compute(
          _cairo,
          PrayerMethod.ummAlQura,
          card.day.date,
          tuning: settings.tuningAt(_cairo),
        ),
      );
    }
    final today = _todayCard('Today');
    final fajr = tester.widget<PrayerCalendarDay>(today).day.times!.fajr;
    final written = _clock(tester, fajr, arabic: false);
    expect(written, matches(r'^\d\d:\d\d$'));
    expect(
      find.descendant(of: today, matching: find.text(written)),
      findsOneWidget,
    );
  });

  testWidgets('the person\'s Hijri date moves the days', (tester) async {
    await _pump(tester, settings: const PrayerSettings(hijriShift: 1));
    final today = tester.widget<PrayerCalendarDay>(_todayCard('اليوم'));
    expect(today.day.hijriDay, HijriDate.of(_now, shift: 1).day);
    expect(today.day.date.day, _now.day);
    final first = _days(tester).first.day.date;
    expect(HijriDate.of(first, shift: 1).day, 1);
  });

  testWidgets('the arrows move a month at a time, and today comes back', (
    tester,
  ) async {
    await _pump(tester);
    await _press(tester, 'الشهر التالي');
    expect(find.text('جمادى الأولى ١٤٤٨ هـ'), findsOneWidget);
    expect(find.widgetWithText(AppTag, 'اليوم'), findsNothing);
    // A month without today opens at its first day.
    expect(
      tester.getRect(find.byType(PrayerCalendarDay).first).top,
      greaterThan(0),
    );
    await _press(tester, 'الشهر التالي');
    await tester.tap(find.byIcon(Icons.today_outlined));
    await tester.pumpAndSettle();
    expect(find.text('ربيع الآخر ١٤٤٨ هـ'), findsOneWidget);
    expect(_todayCard('اليوم'), findsOneWidget);
    await _press(tester, 'الشهر السابق');
    expect(find.text('ربيع الأول ١٤٤٨ هـ'), findsOneWidget);
  });

  testWidgets('today also scrolls back to today in its own month', (
    tester,
  ) async {
    await _pump(tester);
    final card = _todayCard('اليوم');
    final rest = tester.getRect(card);
    await tester.drag(card, const Offset(0, 600));
    await tester.pumpAndSettle();
    expect(tester.getRect(card).top, greaterThan(rest.top));
    await tester.tap(find.byIcon(Icons.today_outlined));
    await tester.pumpAndSettle();
    expect(tester.getRect(card), rest);
  });

  for (final (locale, towardsNext, next, here) in [
    ('ar', 320.0, 'جمادى الأولى ١٤٤٨ هـ', 'ربيع الآخر ١٤٤٨ هـ'),
    ('en', -320.0, 'Jumada al-Awwal 1448 AH', 'Rabi\' al-Thani 1448 AH'),
  ]) {
    testWidgets('a swipe moves between months the way $locale reads', (
      tester,
    ) async {
      await _pump(tester, locale: locale);
      final list = find.byType(PageView);
      await tester.fling(list, Offset(towardsNext, 0), 1000);
      await tester.pumpAndSettle();
      expect(find.text(next), findsOneWidget);
      await tester.fling(list, Offset(-towardsNext, 0), 1000);
      await tester.pumpAndSettle();
      expect(find.text(here), findsOneWidget);
    });
  }

  testWidgets('Dhu al-Hijjah turns into Muharram of the next year', (
    tester,
  ) async {
    await _pump(tester, now: DateTime(2026, 6, 1, 9));
    expect(find.text('ذو الحجة ١٤٤٧ هـ'), findsOneWidget);
    await _press(tester, 'الشهر التالي');
    expect(find.text('محرم ١٤٤٨ هـ'), findsOneWidget);
    await _press(tester, 'الشهر السابق');
    expect(find.text('ذو الحجة ١٤٤٧ هـ'), findsOneWidget);
  });

  testWidgets('a Friday carries the mosque and Jumu\'ah for Dhuhr', (
    tester,
  ) async {
    await _pump(tester, locale: 'en');
    final days = _days(tester);
    final fridays = days
        .where((d) => d.day.date.weekday == DateTime.friday)
        .length;
    expect(fridays, greaterThanOrEqualTo(4));
    expect(find.text('Friday'), findsNWidgets(fridays));
    expect(find.byIcon(Icons.mosque_outlined), findsNWidgets(fridays));
    expect(find.text('Jumu\'ah'), findsNWidgets(fridays));
    expect(find.text('Dhuhr'), findsNWidgets(days.length - fridays));
  });

  testWidgets('says so where the sun does not set', (tester) async {
    await _pump(
      tester,
      place: PrayerPlace(69.65, 18.96),
      now: DateTime(2026, 6, 20, 9),
      locale: 'en',
    );
    expect(find.textContaining('does not rise or set'), findsOneWidget);
  });

  testWidgets('with no place, asks for one', (tester) async {
    await _pump(tester, placed: false);
    expect(find.byType(PrayerCalendarDay), findsNothing);
    expect(find.text('استخدم موقعي'), findsOneWidget);
    await tester.tap(find.text('اختر موقعًا من الخريطة'));
    await tester.pumpAndSettle();
    expect(find.text('map'), findsOneWidget);
  });

  testWidgets('is drawn at once, inert, and comes alive with the times', (
    tester,
  ) async {
    final gate = Completer<void>();
    await _pump(tester, hold: gate.future);
    expect(find.text('ربيع الآخر ١٤٤٨ هـ'), findsOneWidget);
    expect(_days(tester).every((d) => d.day.times == null), isTrue);
    final inert = find.byType(AppInert);
    expect(tester.widget<AppInert>(inert).inert, isTrue);
    gate.complete();
    await tester.pumpAndSettle();
    expect(tester.widget<AppInert>(inert).inert, isFalse);
    expect(_days(tester).every((d) => d.day.times != null), isTrue);
    expect(_todayCard('اليوم'), findsOneWidget);
  });

  for (final (name, locale, size, scale, theme) in [
    ('360 wide', 'ar', const Size(360, 640), 1.0, AppTheme.light),
    ('360 wide, large text', 'ar', const Size(360, 640), 2.0, AppTheme.dark),
    ('English, large text', 'en', const Size(360, 640), 2.0, AppTheme.light),
    ('narrowest, large text', 'en', const Size(320, 568), 2.0, AppTheme.dark),
    (
      'sepia',
      'ar',
      const Size(390, 844),
      1.3,
      AppTheme.of(AppPaper.sepia, AppAccent.gold),
    ),
    ('medium', 'en', const Size(700, 900), 1.0, AppTheme.light),
    ('expanded', 'en', const Size(1200, 800), 1.0, AppTheme.light),
    ('expanded, large text', 'ar', const Size(1200, 800), 2.0, AppTheme.dark),
    ('a phone on its side', 'ar', const Size(800, 360), 1.0, AppTheme.light),
    ('on its side, large', 'en', const Size(640, 360), 2.0, AppTheme.light),
  ]) {
    testWidgets('fits: $name', (tester) async {
      await _pump(
        tester,
        locale: locale,
        size: size,
        textScale: scale,
        theme: theme,
      );
      expect(tester.takeException(), isNull);
      // No time or name is wrapped in the middle: each is on one line.
      final today = _todayCard(locale == 'ar' ? 'اليوم' : 'Today');
      expect(today, findsOneWidget);
      final card = tester.widget<PrayerCalendarDay>(today);
      for (final time in [card.day.times!.fajr, card.day.times!.isha]) {
        final written = find.descendant(
          of: today,
          matching: find.text(_clock(tester, time, arabic: locale == 'ar')),
        );
        final paragraph = tester.renderObject<RenderParagraph>(
          find.descendant(of: written, matching: find.byType(RichText)),
        );
        expect(
          paragraph.size.height,
          lessThan(paragraph.getMaxIntrinsicHeight(double.infinity) + 1),
        );
      }
    });
  }

  testWidgets('a narrow page stacks fewer times in a row; a wide one puts '
      'the date beside all six', (tester) async {
    await _pump(tester, size: const Size(360, 640));
    // The test's font is far wider than a phone's, so the exact count is the
    // font's business.
    expect(_days(tester).first.layout.columns, lessThan(6));
    expect(_days(tester).first.layout.beside, isFalse);
    tester.view.physicalSize = const Size(1200, 800);
    await tester.pumpAndSettle();
    expect(_days(tester).first.layout.columns, 6);
    expect(_days(tester).first.layout.beside, isTrue);
  });

  testWidgets('a short window scrolls the month\'s name with the days', (
    tester,
  ) async {
    await _pump(tester, size: const Size(800, 360));
    expect(
      find.ancestor(
        of: find.text('ربيع الآخر ١٤٤٨ هـ'),
        matching: find.byType(SingleChildScrollView),
      ),
      findsOneWidget,
    );
  });

  testWidgets('goes to a Gregorian date, marked among its month\'s days', (
    tester,
  ) async {
    await _pump(tester);
    await tester.tap(find.text('انتقل لتاريخ'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ميلادي'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(ValueKey(DateTime(2026, 10, 25, 12))));
    await tester.pumpAndSettle();
    // The same day in both calendars, before it is opened.
    expect(find.text('١٤ جمادى الأولى ١٤٤٨ هـ'), findsOneWidget);
    await tester.tap(find.text('اعرض مواقيت هذا اليوم'));
    await tester.pumpAndSettle();
    expect(find.text('جمادى الأولى ١٤٤٨ هـ'), findsOneWidget);
    final card = _todayCard('المختار');
    expect(tester.widget<PrayerCalendarDay>(card).day.date.day, 25);
    final rect = tester.getRect(card);
    expect(rect.top, greaterThan(0));
    expect(rect.bottom, lessThanOrEqualTo(844));
    // «today» comes back and drops the mark.
    await tester.tap(find.byIcon(Icons.today_outlined));
    await tester.pumpAndSettle();
    expect(find.text('ربيع الآخر ١٤٤٨ هـ'), findsOneWidget);
    expect(find.widgetWithText(AppTag, 'المختار'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('in the month on screen, today comes back from the day gone to, '
      'and the same day is gone to again', (tester) async {
    await _pump(tester);
    final rest = tester.getRect(_todayCard('اليوم'));
    Future<void> goToTheFourth() async {
      await tester.tap(find.text('انتقل لتاريخ'));
      await tester.pumpAndSettle();
      // 15 September 2026, early in today's Hijri month.
      await tester.tap(find.byKey(ValueKey(DateTime(2026, 9, 15, 12))));
      await tester.pumpAndSettle();
      await tester.tap(find.text('اعرض مواقيت هذا اليوم'));
      await tester.pumpAndSettle();
    }

    await goToTheFourth();
    final chosen = tester.getRect(_todayCard('المختار'));
    expect(chosen.top, inExclusiveRange(0, 844));
    expect(tester.getRect(_todayCard('اليوم')).top, greaterThan(844));
    await tester.tap(find.byIcon(Icons.today_outlined));
    await tester.pumpAndSettle();
    expect(tester.getRect(_todayCard('اليوم')), rest);

    await goToTheFourth();
    await tester.drag(_todayCard('المختار'), const Offset(0, -600));
    await tester.pumpAndSettle();
    await goToTheFourth();
    expect(tester.getRect(_todayCard('المختار')), chosen);
    expect(tester.takeException(), isNull);
  });

  testWidgets('goes to any year\'s month from its lists', (tester) async {
    await _pump(tester, locale: 'en');
    await tester.tap(find.text('Go to date'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('1448'));
    await tester.pumpAndSettle();
    // The list opens at the year shown, and takes digits typed.
    expect(find.widgetWithText(ListTile, '1448').hitTestable(), findsOneWidget);
    await tester.enterText(find.byType(TextField), '١٤٥٠');
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, '1450'));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Show this day's times"));
    await tester.pumpAndSettle();
    expect(find.textContaining('1450 AH'), findsOneWidget);
    expect(_todayCard('Chosen'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final (name, locale, size, scale, theme) in [
    ('a small phone', 'ar', const Size(320, 640), 1.0, AppTheme.light),
    ('large text', 'en', const Size(390, 844), 2.0, AppTheme.dark),
    ('a phone on its side', 'ar', const Size(800, 360), 1.0, AppTheme.light),
    ('expanded', 'en', const Size(1200, 800), 1.0, AppTheme.light),
  ]) {
    testWidgets('the date sheet fits: $name', (tester) async {
      await _pump(
        tester,
        locale: locale,
        size: size,
        textScale: scale,
        theme: theme,
      );
      await tester.ensureVisible(find.byIcon(Icons.event_outlined));
      await tester.tap(find.byIcon(Icons.event_outlined));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('the prayer times page leads to it', (tester) async {
    // A tab: the shell gives it its Scaffold.
    await _pump(tester, home: const Scaffold(body: PrayerTimesPage()));
    await revealOnPage(tester, find.text('تقويم الصلاة'));
    await tester.tap(find.text('تقويم الصلاة'));
    await tester.pumpAndSettle();
    expect(find.byType(PrayerCalendarPage), findsOneWidget);
    expect(find.text('ربيع الآخر ١٤٤٨ هـ'), findsOneWidget);
  });
}
