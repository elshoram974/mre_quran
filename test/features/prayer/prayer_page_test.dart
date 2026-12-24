import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mre_quran/core/widgets/place_name_credit.dart';
import 'package:mre_quran/core/widgets/app_hero_card.dart';
import 'package:mre_quran/core/widgets/app_prompt.dart';
import 'package:mre_quran/core/features/app_feature.dart';
import 'package:mre_quran/core/features/features_provider.dart';
import 'package:mre_quran/core/l10n/l10n.dart';
import 'package:mre_quran/core/maps/google_storage.dart';
import 'package:mre_quran/app/router.dart';
import 'package:mre_quran/core/notifications/reminder_payload.dart';
import 'package:mre_quran/core/notifications/reminder_scheduler.dart';
import 'package:mre_quran/core/notifications/reminder_scheduler_provider.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/core/widgets/app_inert.dart';
import 'package:mre_quran/core/widgets/app_shimmer.dart';
import 'package:mre_quran/core/time/ticking_clock.dart';
import 'package:mre_quran/features/adhan/application/adhan_providers.dart';
import 'package:mre_quran/features/prayer/application/prayer_provider.dart';
import 'package:mre_quran/features/prayer/data/location_source.dart';
import 'package:mre_quran/features/prayer/data/prayer_soon_platform.dart';
import 'package:mre_quran/features/prayer/domain/prayer_alerts.dart';
import 'package:mre_quran/features/prayer/domain/prayer_times.dart';
import 'package:mre_quran/features/prayer/presentation/prayer_times_card.dart';
import 'package:mre_quran/features/prayer/presentation/prayer_times_page.dart';
import 'package:mre_quran/features/prayer_hadith/application/prayer_hadith_providers.dart';
import 'package:mre_quran/features/settings/application/settings_provider.dart';
import 'package:mre_quran/l10n/generated/app_localizations.dart';
import 'package:mre_quran/core/hints/hints.dart';

import '../../helpers/no_hints_repository.dart';
import '../../helpers/adhkar_fixtures.dart';
import '../../helpers/memory_settings_repository.dart';
import '../../helpers/prayer_hadith_fixtures.dart';
import '../../helpers/prayer_pages.dart';
import '../../helpers/prayer_soon_fixtures.dart';
import '../../helpers/adhan_fixtures.dart';

import 'package:mre_quran/core/maps/place_name_provider.dart';

final _cairo = PrayerPlace(30.04, 31.24);

/// A phone whose fix comes only when the test says so.
class _SlowFix extends FakeLocationSource {
  final Completer<PrayerPlace?> fix = Completer<PrayerPlace?>();

  @override
  Future<PrayerPlace?> request() {
    requests++;
    return fix.future;
  }
}

/// A store that cannot be read.
class _BrokenRepository extends MemoryPrayerRepository {
  @override
  Future<PrayerSettings> loadSettings() async => throw StateError('broken');
}

/// A bell's tooltip, whichever prayer it is for.
final _alertOn = RegExp(r'^تنبيه .+ مفعّل$');
final _alertOff = RegExp(r'^تنبيه .+ متوقف$');

/// Scrolls the page until [finder] is on screen, as a person would.
Future<void> _reveal(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
}

class _Harness {
  _Harness({
    required this.scheduler,
    required this.soon,
    required this.location,
    required this.repository,
  });

  final FakeReminderScheduler scheduler;
  final FakePrayerSoonPlatform soon;
  final FakeLocationSource location;
  final MemoryPrayerRepository repository;
}

Future<_Harness> _pump(
  WidgetTester tester, {
  PrayerPlace? place,
  PrayerSettings? settings,
  Features features = Features.all,
  FakeLocationSource? location,
  FakeReminderScheduler? scheduler,
  String locale = 'ar',
  Size size = const Size(390, 844),
  double textScale = 1,
  ThemeData? theme,
  Widget? home,
  HintsRepository? hints,
  Future<void>? hold,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final harness = _Harness(
    scheduler: scheduler ?? FakeReminderScheduler(),
    soon: FakePrayerSoonPlatform(),
    location: location ?? FakeLocationSource(requestResult: _cairo),
    repository: MemoryPrayerRepository()
      ..place = place
      ..settings = settings ?? const PrayerSettings()
      ..hold = hold,
  );
  final router = GoRouter(
    routes: [
      // A tab: the shell's scaffold is what it sits in.
      GoRoute(
        path: '/',
        builder: (_, _) => home ?? const Scaffold(body: PrayerTimesPage()),
      ),
      GoRoute(
        path: AppRoute.prayerTimes.path,
        builder: (_, _) => const Scaffold(body: PrayerTimesPage()),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        hintsRepositoryProvider.overrideWithValue(hints ?? NoHintsRepository()),
        reminderSchedulerProvider.overrideWithValue(harness.scheduler),
        prayerSoonPlatformProvider.overrideWithValue(harness.soon),
        // A phone that cannot play the adhan by itself: the alerts at the
        // prayer time stay notices, and no call reaches a real channel.
        adhanPlatformProvider.overrideWithValue(
          FakeAdhanPlatform(supported: false),
        ),
        locationSourceProvider.overrideWithValue(harness.location),
        placeNameSourceProvider.overrideWithValue(FakePlaceNameSource()),
        prayerRepositoryProvider.overrideWithValue(harness.repository),
        clockProvider.overrideWithValue(() => DateTime(2026, 10, 8, 9)),
        initialFeaturesProvider.overrideWithValue(features),
        prayerHadithSourceProvider.overrideWithValue(DiskPrayerHadithSource()),
        settingsRepositoryProvider.overrideWithValue(
          MemorySettingsRepository(),
        ),
      ],
      child: MaterialApp.router(
        routerConfig: router,
        locale: Locale(locale),
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: theme ?? AppTheme.light,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
      ),
    ),
  );
  if (hold != null) {
    await tester.pump();
  } else {
    await tester.pumpAndSettle();
  }
  return harness;
}

void main() {
  testWidgets('the next prayer counts down large, and at night the middle of '
      'the night and its last third count down under it', (tester) async {
    await pumpPrayerPage(
      tester,
      home: const Scaffold(body: PrayerTimesPage()),
      place: _cairo,
      now: DateTime(2026, 10, 8, 22, 10),
    );
    expect(find.text('متبقٍ'), findsOneWidget);
    expect(find.textContaining('منتصف الليل بعد'), findsOneWidget);
    expect(find.textContaining('الثلث الأخير من الليل بعد'), findsOneWidget);
    expect(find.text('الشروق'), findsOneWidget, reason: 'the list row only');
    expect(tester.takeException(), isNull);
  });

  testWidgets('once the middle of the night has gone by it says when it '
      'was, and the last third still counts down', (tester) async {
    await pumpPrayerPage(
      tester,
      home: const Scaffold(body: PrayerTimesPage()),
      place: _cairo,
      now: DateTime(2026, 12, 23, 0, 30),
    );
    expect(find.textContaining('انتصف الليل في'), findsOneWidget);
    expect(find.textContaining('الثلث الأخير من الليل بعد'), findsOneWidget);
    expect(find.textContaining('منتصف الليل بعد'), findsNothing);
  });

  for (final scale in [1.0, 1.3, 2.0]) {
    testWidgets('after midnight, with both gone by, both are still named with '
        'their times at text scale $scale', (tester) async {
      await pumpPrayerPage(
        tester,
        home: const Scaffold(body: PrayerTimesPage()),
        place: _cairo,
        now: DateTime(2026, 12, 23, 1, 20),
        size: const Size(392, 850),
        textScale: scale,
      );
      for (final (icon, words, time) in [
        (Icons.bedtime_outlined, 'انتصف الليل في', '١١:٠٧'),
        (Icons.nights_stay_outlined, 'بدأ الثلث الأخير من الليل في', '١:١٠'),
      ]) {
        final line = find.textContaining(words);
        expect(line, findsOneWidget);
        expect(tester.widget<Text>(line).data, contains(time));
        expect(tester.getSize(line).height, greaterThan(0));
        // Its icon stands on its own line, not on another.
        final row = find.ancestor(of: line, matching: find.byType(Row)).first;
        expect(
          find.descendant(of: row, matching: find.byIcon(icon)),
          findsOneWidget,
        );
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('round the clock no moment\'s icon stands without its words, '
      'and no rule without a moment under it', (tester) async {
    var now = DateTime(2026, 12, 24);
    await pumpPrayerPage(
      tester,
      home: const Scaffold(body: PrayerTimesPage()),
      place: _cairo,
      now: now,
      clock: () => now,
    );
    final day = PrayerDay.compute(_cairo, PrayerMethod.egyptian, now);
    final night = DayMarks.at(_cairo, PrayerMethod.egyptian, now);
    // Every half hour of a Thursday and a Friday, and a second either side
    // of each moment the card changes at.
    final times = [
      for (var i = 0; i < 96; i++) DateTime(2026, 12, 24, 0, i * 30),
      for (final at in [
        day.fajr,
        day.sunrise,
        day.maghrib,
        night.midnight!,
        night.lastThird!,
      ]) ...[
        at.subtract(const Duration(seconds: 1)),
        at.add(const Duration(seconds: 1)),
      ],
    ];
    // Both orders: the person may set the clock back.
    for (final time in [...times, ...times.reversed]) {
      now = time;
      // Past the half minute the marks are read at.
      await tester.pump(const Duration(seconds: 31));
      await tester.pump();
      final rule = find.byType(Divider);
      var named = 0;
      for (final icon in [Icons.bedtime_outlined, Icons.nights_stay_outlined]) {
        // The list of prayers has moons of its own: a mark's is the small one.
        final mark = find.byWidgetPredicate(
          (w) => w is Icon && w.icon == icon && w.size == 18,
        );
        for (final element in mark.evaluate()) {
          final row = find
              .ancestor(
                of: find.byWidget(element.widget),
                matching: find.byType(Row),
              )
              .first;
          final words = tester.widgetList<Text>(
            find.descendant(of: row, matching: find.byType(Text)),
          );
          expect(words, isNotEmpty, reason: '$time');
          expect(words.first.data, isNotEmpty, reason: '$time');
          named++;
        }
      }
      // Sunrise leading the card has the next prayer on a line under it.
      if (find.text('ينتهي وقت الفجر').evaluate().isNotEmpty) {
        expect(
          find.textContaining(RegExp('(الظهر|الجمعة) بعد')),
          findsOneWidget,
          reason: '$time',
        );
      } else if (named == 0) {
        expect(rule, findsNothing, reason: '$time');
      }
      expect(tester.takeException(), isNull, reason: '$time');
    }
    // Sunrise passes between two half minutes: the next tick reads the time
    // again, so it gives its place up at once and leaves no rule behind.
    now = day.sunrise.subtract(const Duration(seconds: 2));
    await tester.pump(const Duration(seconds: 31));
    await tester.pump();
    expect(find.text('ينتهي وقت الفجر'), findsOneWidget);
    now = day.sunrise.add(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(find.text('ينتهي وقت الفجر'), findsNothing);
    expect(find.text('الصلاة القادمة'), findsOneWidget);
    expect(find.byType(Divider), findsNothing);
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('after Fajr, sunrise leads the card in place of the next '
        'prayer, which keeps a line under it, at text scale $scale', (
      tester,
    ) async {
      await pumpPrayerPage(
        tester,
        home: const Scaffold(body: PrayerTimesPage()),
        place: _cairo,
        now: DateTime(2026, 10, 8, 5, 40),
        textScale: scale,
      );
      expect(find.text('ينتهي وقت الفجر'), findsOneWidget);
      expect(find.text('الصلاة القادمة'), findsNothing);
      expect(find.textContaining('الظهر بعد'), findsOneWidget);
      expect(find.textContaining('الشروق بعد'), findsNothing);
      expect(find.textContaining('منتصف الليل بعد'), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('just after Fajr with the iqama on, its card stands over '
      'sunrise, and goes at once when the iqama comes', (tester) async {
    const settings = PrayerSettings(iqamaReminder: true);
    final day = PrayerDay.compute(
      _cairo,
      PrayerMethod.egyptian,
      DateTime(2026, 10, 8),
    );
    final iqama = day.fajr.add(
      Duration(minutes: settings.iqamaAfter(DailyPrayer.fajr)),
    );
    var now = iqama.subtract(const Duration(seconds: 2));
    await pumpPrayerPage(
      tester,
      home: const Scaffold(body: PrayerTimesPage()),
      place: _cairo,
      settings: settings,
      now: now,
      clock: () => now,
    );
    expect(find.byType(AppHeroCard), findsNWidgets(2));
    expect(find.text('ينتهي وقت الفجر'), findsOneWidget);
    expect(find.textContaining('الظهر بعد'), findsOneWidget);
    now = iqama.add(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(find.byType(AppHeroCard), findsOneWidget);
    expect(find.text('ينتهي وقت الفجر'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('on an Eid its prayer shows after sunrise', (tester) async {
    await pumpPrayerPage(
      tester,
      home: const Scaffold(body: PrayerTimesPage()),
      place: _cairo,
      // Eid al-Fitr 1448.
      now: DateTime(2027, 3, 9, 5),
    );
    expect(find.text('صلاة عيد الفطر'), findsOneWidget);
    expect(find.textContaining('نحو '), findsOneWidget);
  });

  testWidgets('on another day no Eid prayer shows', (tester) async {
    await pumpPrayerPage(
      tester,
      home: const Scaffold(body: PrayerTimesPage()),
      place: _cairo,
      now: DateTime(2027, 3, 10, 5),
    );
    expect(find.textContaining('صلاة عيد'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  group('the place and what stops it', () {
    testWidgets('a named place shows its name, not its numbers', (
      tester,
    ) async {
      final named = PrayerPlace(30.04, 31.24, name: 'القاهرة، مصر');
      await _pump(tester, place: named);
      await _reveal(tester, find.text('الموقع: القاهرة، مصر'));
      expect(find.textContaining('الإحداثيات'), findsNothing);
    });

    testWidgets('a name Google gave shows with «Google Maps»; another does '
        'not', (tester) async {
      final google = PrayerPlace(30.04, 31.24).withName(
        'مدينة نصر، القاهرة، مصر',
        language: 'ar',
        source: PlaceSource.google,
      );
      await _pump(tester, place: google);
      await _reveal(tester, find.text('الموقع: مدينة نصر، القاهرة، مصر'));
      await _reveal(tester, find.text('Google Maps'));
    });

    testWidgets('a name from OpenStreetMap has no Google credit', (
      tester,
    ) async {
      final osm = PrayerPlace(30.04, 31.24).withName(
        'مدينة نصر، القاهرة، مصر',
        language: 'ar',
        source: PlaceSource.openStreetMap,
      );
      await _pump(tester, place: osm);
      await _reveal(tester, find.text('الموقع: مدينة نصر، القاهرة، مصر'));
      expect(find.text('Google Maps'), findsNothing);
      await _reveal(tester, find.byIcon(openStreetMapSourceIcon));
    });

    testWidgets('a place with no name yet shows its numbers', (tester) async {
      await _pump(tester, place: _cairo);
      await _reveal(tester, find.textContaining('الإحداثيات'));
    });

    testWidgets(
      'location switched off says so, with a button to the settings',
      (tester) async {
        final location = FakeLocationSource()
          ..blocking = LocationProblem.serviceOff;
        await _pump(tester, location: location);
        await tester.tap(find.text('استخدم موقعي'));
        await tester.pumpAndSettle();
        // Said in a dialog too, with the way to put it right.
        expect(find.byType(AppPrompt), findsOneWidget);
        await tester.tap(find.text('لاحقًا'));
        await tester.pumpAndSettle();
        expect(find.textContaining('الموقع مقفول على هاتفك'), findsOneWidget);
        await tester.tap(find.text('تشغيل الموقع'));
        await tester.pumpAndSettle();
        expect(location.openedSettings, [LocationProblem.serviceOff]);
      },
    );

    testWidgets('an allowance blocked for good has a button too', (
      tester,
    ) async {
      final location = FakeLocationSource()..blocking = LocationProblem.blocked;
      await _pump(tester, location: location);
      await tester.tap(find.text('استخدم موقعي'));
      await tester.pumpAndSettle();
      // Said in a dialog too, with the way to put it right.
      expect(find.byType(AppPrompt), findsOneWidget);
      await tester.tap(find.text('لاحقًا'));
      await tester.pumpAndSettle();
      expect(find.textContaining('إذن الموقع مقفول'), findsOneWidget);
      await tester.tap(find.text('فتح الإعدادات'));
      await tester.pumpAndSettle();
      expect(location.openedSettings, [LocationProblem.blocked]);
    });

    testWidgets(
      'a plain refusal says to press again, with no settings button',
      (tester) async {
        final location = FakeLocationSource()
          ..blocking = LocationProblem.denied;
        await _pump(tester, location: location);
        await tester.tap(find.text('استخدم موقعي'));
        await tester.pumpAndSettle();
        // Said in a dialog too, with the way to put it right.
        expect(find.byType(AppPrompt), findsOneWidget);
        await tester.tap(find.text('لاحقًا'));
        await tester.pumpAndSettle();
        expect(find.textContaining('اضغط الزر مرة أخرى'), findsOneWidget);
        expect(find.text('فتح الإعدادات'), findsNothing);
        expect(find.text('تشغيل الموقع'), findsNothing);
      },
    );
  });

  group('while the place is read', () {
    testWidgets('the button says so, and a second tap asks nothing more', (
      tester,
    ) async {
      final location = _SlowFix();
      await _pump(tester, location: location);
      await tester.tap(find.text('استخدم موقعي'));
      await tester.pump();
      expect(find.text('جارٍ تحديد موقعك…'), findsOneWidget);
      expect(find.text('استخدم موقعي'), findsNothing);
      expect(location.requests, 1);

      location.fix.complete(_cairo);
      await tester.pumpAndSettle();
      expect(find.text('الصلاة القادمة'), findsOneWidget);
      expect(find.text('جارٍ تحديد موقعك…'), findsNothing);
    });

    testWidgets('updating the place: the button is busy until the fix comes', (
      tester,
    ) async {
      final location = _SlowFix();
      await _pump(tester, place: _cairo, location: location, locale: 'en');
      await _reveal(tester, find.text('Update my location'));
      await tester.tap(find.text('Update my location'));
      await tester.pump();
      expect(find.text('Finding your location…'), findsOneWidget);
      final button = tester.widget<ButtonStyleButton>(
        find.ancestor(
          of: find.text('Finding your location…'),
          matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
        ),
      );
      expect(button.onPressed, isNull);
      location.fix.complete(null);
      await tester.pumpAndSettle();
      expect(find.text('Update my location'), findsOneWidget);
      expect(
        find.textContaining('could not find where you are'),
        findsOneWidget,
      );
      expect(location.requests, 1);
    });
  });

  testWidgets('a store that cannot be read says the prayer times could not '
      'be loaded, with a retry', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          hintsRepositoryProvider.overrideWithValue(NoHintsRepository()),
          reminderSchedulerProvider.overrideWithValue(FakeReminderScheduler()),
          prayerRepositoryProvider.overrideWithValue(_BrokenRepository()),
          settingsRepositoryProvider.overrideWithValue(
            MemorySettingsRepository(),
          ),
        ],
        child: const MaterialApp(
          locale: Locale('ar'),
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: PrayerTimesPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('تعذّر تحميل مواقيت الصلاة.'), findsOneWidget);
    expect(find.textContaining('الأذكار'), findsNothing);
    expect(find.text('إعادة المحاولة'), findsOneWidget);
  });

  group('while the choices and the place are read', () {
    for (final (name, locale, theme, scale, size, next, fajr) in [
      (
        'Arabic',
        'ar',
        null,
        1.0,
        const Size(390, 844),
        'الصلاة القادمة',
        'الفجر',
      ),
      (
        'English, dark, large text',
        'en',
        AppTheme.dark,
        2.0,
        const Size(390, 1600),
        'Next prayer',
        'Fajr',
      ),
      (
        'expanded',
        'ar',
        null,
        1.0,
        const Size(1100, 800),
        'الصلاة القادمة',
        'الفجر',
      ),
    ]) {
      testWidgets('the five prayers are drawn at once, inert, and come alive: '
          '$name', (tester) async {
        final gate = Completer<void>();
        final harness = await _pump(
          tester,
          place: _cairo,
          locale: locale,
          theme: theme,
          textScale: scale,
          size: size,
          hold: gate.future,
        );
        // The real page, not a skeleton: the next prayer's card and the
        // prayers by name, with no times yet, dimmed and deaf to touches.
        expect(find.byType(AppShimmer), findsNothing);
        expect(find.text(next), findsOneWidget);
        expect(find.text(fajr), findsOneWidget);
        expect(find.textContaining(RegExp('[0-9٠-٩]')), findsNothing);
        final inert = find.byType(AppInert);
        expect(tester.widget<AppInert>(inert).inert, isTrue);
        final card = tester.getRect(find.text(next));
        await tester.tap(find.byType(IconButton).first, warnIfMissed: false);
        await tester.pump();
        expect(tester.takeException(), isNull);

        gate.complete();
        await tester.pumpAndSettle();
        expect(tester.widget<AppInert>(inert).inert, isFalse);
        expect(tester.getRect(find.text(next)), card);
        expect(find.textContaining(RegExp('[0-9٠-٩]')), findsWidgets);
        // The tap while it waited turned no alert on.
        expect(harness.repository.settings.alerts, isEmpty);
      });
    }
  });

  group('without a place', () {
    testWidgets('asks to use the location, then shows the day', (tester) async {
      final harness = await _pump(tester);
      expect(find.text('اعرف مواقيت الصلاة'), findsOneWidget);
      expect(find.text('الصلاة القادمة'), findsNothing);

      await tester.tap(find.text('استخدم موقعي'));
      await tester.pumpAndSettle();

      expect(harness.location.requests, 1);
      expect(harness.repository.place, _cairo);
      expect(find.text('الصلاة القادمة'), findsOneWidget);
      for (final name in [
        'الفجر',
        'الشروق',
        'الظهر',
        'العصر',
        'المغرب',
        'العشاء',
      ]) {
        expect(find.text(name), findsWidgets, reason: name);
      }
    });

    testWidgets('a fix that does not come is not called "location is off"', (
      tester,
    ) async {
      // Nothing stands in the way, and still no place comes (indoors).
      await _pump(tester, location: FakeLocationSource());
      await tester.tap(find.text('استخدم موقعي'));
      await tester.pumpAndSettle();
      expect(find.textContaining('لم يستطع هاتفك تحديد مكانك'), findsOneWidget);
      expect(find.textContaining('الموقع متوقف'), findsNothing);
      expect(find.text('الصلاة القادمة'), findsNothing);
    });
  });

  group('with a place', () {
    testWidgets('the method follows the place until one is chosen', (
      tester,
    ) async {
      final harness = await _pump(tester, place: PrayerPlace(24.71, 46.68));
      await _reveal(tester, find.text('تلقائي: أم القرى، مكة المكرمة'));
      expect(find.text('تلقائي: أم القرى، مكة المكرمة'), findsOneWidget);

      await _reveal(tester, find.text('طريقة الحساب'));
      await tester.tap(find.text('طريقة الحساب'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('الكويت'),
        100,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.text('الكويت'));
      await tester.pumpAndSettle();
      expect(harness.repository.settings.method, PrayerMethod.kuwait);

      await _reveal(tester, find.text('طريقة الحساب'));
      await tester.tap(find.text('طريقة الحساب'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('تلقائي حسب مكانك'));
      await tester.pumpAndSettle();
      expect(harness.repository.settings.method, isNull);
    });

    testWidgets('a bell turns the alert for one prayer on and off', (
      tester,
    ) async {
      final harness = await _pump(tester, place: _cairo);
      // Each bell names its prayer, for a screen reader.
      expect(find.byTooltip(_alertOff), findsNWidgets(5));

      await tester.tap(find.byTooltip('تنبيه الفجر متوقف'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('تنبيه الفجر مفعّل'), findsOneWidget);
      // 09:00 on the fixed day: today's Fajr has passed, the rest of the
      // planned days follow, each with its reminder before it.
      final days = PrayerNotifier.planDays - 1;
      final items = handedOver(harness.scheduler, harness.soon).values;
      expect(
        items.where((i) => i.channel == ReminderChannel.prayer),
        hasLength(days),
      );
      // Each with its reminder before it, which the platform keeps.
      expect(harness.soon.countdowns, hasLength(days));
      expect(items.where((i) => i.channel.isPrayerSoon), isEmpty);
      expect(items.every((item) => item.exact), isTrue);

      await tester.tap(find.byTooltip('تنبيه الفجر مفعّل'));
      await tester.pumpAndSettle();
      expect(handedOver(harness.scheduler, harness.soon), isEmpty);
    });

    testWidgets('a place with no alerts is offered them, saying what is asked, '
        'then the adhan is offered to try', (tester) async {
      final harness = await _pump(tester, place: _cairo, hints: _AllHints());
      // Before anything is asked for.
      expect(find.text('تنبيه وقت الصلاة'), findsOneWidget);
      expect(harness.scheduler.permissionRequests, 0);
      await tester.tap(find.text('تفعيل التنبيهات'));
      await tester.pumpAndSettle();
      expect(harness.scheduler.permissionRequests, 1);
      expect(harness.repository.settings.alerts, DailyPrayer.values.toSet());
      expect(handedOver(harness.scheduler, harness.soon), isNotEmpty);
      expect(find.text('جرّب الأذان الآن'), findsOneWidget);
      await tester.tap(find.text('لاحقًا'));
      await tester.pumpAndSettle();
      expect(find.text('جرّب الأذان الآن'), findsNothing);
    });

    testWidgets('the offer put off asks nothing, and the switch still turns '
        'the alerts on', (tester) async {
      final harness = await _pump(tester, place: _cairo, hints: _AllHints());
      await tester.tap(find.text('لاحقًا'));
      await tester.pumpAndSettle();
      expect(harness.scheduler.permissionRequests, 0);
      expect(harness.repository.settings.alerts, isEmpty);
      await _reveal(tester, find.text('تنبيه للصلوات الخمس'));
      await tester.tap(find.text('تنبيه للصلوات الخمس'));
      await tester.pumpAndSettle();
      expect(harness.scheduler.permissionRequests, 1);
      expect(harness.repository.settings.alerts, DailyPrayer.values.toSet());
    });

    testWidgets('the location given here says what is asked first, and the '
        'alerts come on with it', (tester) async {
      final harness = await _pump(tester, hints: _AllHints());
      await tester.tap(find.text('استخدم موقعي'));
      await tester.pumpAndSettle();
      expect(find.text('سنطلب إذنين'), findsOneWidget);
      expect(harness.location.requests, 0);
      expect(harness.scheduler.permissionRequests, 0);
      await tester.tap(find.text('متابعة'));
      await tester.pumpAndSettle();
      expect(harness.location.requests, 1);
      expect(harness.scheduler.permissionRequests, 1);
      expect(harness.repository.settings.alerts, DailyPrayer.values.toSet());
    });

    testWidgets('all five at once, with a way to allow exact timing', (
      tester,
    ) async {
      final scheduler = FakeReminderScheduler()..exactAllowed = false;
      final harness = await _pump(tester, place: _cairo, scheduler: scheduler);
      expect(find.text('السماح بالتوقيت الدقيق'), findsNothing);

      await _reveal(tester, find.text('تنبيه للصلوات الخمس'));
      await tester.tap(find.text('تنبيه للصلوات الخمس'));
      await tester.pumpAndSettle();
      // Every prayer of the planned days, today's Fajr (gone by nine) aside,
      // each with its reminder before it (which the platform keeps): within
      // what the system is given at once. And birdsong at each sunrise but
      // today's.
      final prayers = handedOver(
        harness.scheduler,
        harness.soon,
      ).values.where((notice) => notice.channel != ReminderChannel.sunrise);
      expect(
        prayers.length + harness.soon.countdowns.length,
        PrayerNotifier.planDays * DailyPrayer.values.length * 2 - 2,
      );
      expect(
        prayers.length + harness.soon.countdowns.length,
        lessThanOrEqualTo(PrayerNotifier.notificationLimit),
      );
      expect(
        handedOver(
          harness.scheduler,
          harness.soon,
        ).values.where((notice) => notice.channel == ReminderChannel.sunrise),
        hasLength(PrayerNotifier.planDays - 1),
      );
      // The reminder before them can be moved.
      await _reveal(tester, find.text('تذكير قبل الصلاة'));
      expect(find.text('١٥ دقيقة'), findsOneWidget);
      // It counts down to the adhan, until the person turns that off.
      await _reveal(tester, find.text('عدّ تنازلي حتى الأذان'));
      // The reminders are the platform's, with their countdown.
      expect(harness.soon.countdowns, isNotEmpty);
      final reminder = harness.soon.countdowns.first.id;
      expect(
        handedOver(harness.scheduler, harness.soon),
        isNot(contains(reminder)),
      );
      await tester.tap(find.text('عدّ تنازلي حتى الأذان'));
      await tester.pumpAndSettle();
      // Off, the first of them is a notification that says how long is left.
      expect(harness.soon.countdowns, isEmpty);
      expect(
        handedOver(harness.scheduler, harness.soon)[reminder]!.body,
        startsWith('باقي '),
      );
      // Back up to the day's times, which the page scrolled past.
      await tester.drag(find.byType(Scrollable).first, const Offset(0, 3000));
      await tester.pumpAndSettle();
      expect(find.byTooltip(_alertOn), findsNWidgets(5));
      // The note stands right under the times.
      await _reveal(tester, find.textContaining('قد يؤخّر أندرويد'));
      expect(find.textContaining('قد يؤخّر أندرويد'), findsOneWidget);

      // The note is red and boxed: the alerts depend on it.
      final note = find.textContaining('قد يؤخّر أندرويد التنبيه');
      expect(
        tester.widget<Text>(note).style?.color,
        AppTheme.light.colorScheme.error,
      );
      expect(
        find.ancestor(of: note, matching: find.byType(DecoratedBox)),
        findsWidgets,
      );
      await tester.tap(find.text('السماح بالتوقيت الدقيق'));
      await tester.pumpAndSettle();
      expect(scheduler.exactRequests, 1);
    });

    testWidgets('explains exact timing when the first alert is enabled', (
      tester,
    ) async {
      final scheduler = FakeReminderScheduler()..exactAllowed = false;
      await _pump(
        tester,
        place: _cairo,
        scheduler: scheduler,
        hints: _AllHints(),
      );
      await tester.tap(find.text('تفعيل التنبيهات'));
      await tester.pumpAndSettle();
      expect(find.text('السماح بالتوقيت الدقيق'), findsWidgets);
      expect(scheduler.exactRequests, 0);
      await tester.tap(find.text('لاحقًا'));
      await tester.pumpAndSettle();
      expect(find.text('جرّب الأذان الآن'), findsOneWidget);
    });

    testWidgets('no exact-alarm note when exact alarms are already allowed', (
      tester,
    ) async {
      await _pump(tester, place: _cairo);
      await _reveal(tester, find.text('تنبيه للصلوات الخمس'));
      await tester.tap(find.text('تنبيه للصلوات الخمس'));
      await tester.pumpAndSettle();
      expect(find.text('السماح بالتوقيت الدقيق'), findsNothing);
    });

    testWidgets('the adhkar reminder switch lives here too', (tester) async {
      final harness = await _pump(tester, place: _cairo);
      await _reveal(tester, find.text('ذكّرني بعد كل صلاة'));
      await tester.tap(find.text('ذكّرني بعد كل صلاة'));
      await tester.pumpAndSettle();
      expect(harness.repository.settings.adhkarReminder, isTrue);
      // Today's Fajr reminder has passed; every other prayer of the planned
      // days has one.
      expect(
        handedOver(harness.scheduler, harness.soon),
        hasLength(PrayerNotifier.planDays * 5 - 1),
      );
    });

    testWidgets('updating the location asks again', (tester) async {
      final harness = await _pump(tester, place: _cairo);
      await _reveal(tester, find.text('حدّث موقعي'));
      await tester.tap(find.text('حدّث موقعي'));
      await tester.pumpAndSettle();
      expect(harness.location.requests, 1);
    });
  });

  group('the hadith switch', () {
    const alerting = PrayerSettings(alerts: {DailyPrayer.fajr});

    /// The notices at a prayer's time that carry a hadith: a tap on them opens
    /// it. Android's own scheduler holds them.
    Iterable<PrayerSoonAlarm> hadithNotices(_Harness harness) => harness
        .soon
        .plain
        .where((alarm) => ReminderPayload.hadithId(alarm.payload!) != null);

    testWidgets('is on with the prayers that alert, and saves its change', (
      tester,
    ) async {
      final harness = await _pump(tester, place: _cairo, settings: alerting);
      await _reveal(tester, find.text('حديث عن الصلاة'));
      expect(find.text('حديث عن الصلاة'), findsOneWidget);
      expect(harness.repository.settings.hadithReminder, isTrue);
      expect(hadithNotices(harness), isNotEmpty);
      // Only the prayer that alerts has them.
      expect(
        hadithNotices(harness).every((alarm) => alarm.key.contains(':fajr:')),
        isTrue,
      );

      await tester.tap(find.text('حديث عن الصلاة'));
      await tester.pumpAndSettle();
      expect(harness.repository.settings.hadithReminder, isFalse);
      expect(hadithNotices(harness), isEmpty);
      // The notices stay, without it.
      expect(harness.soon.plain, isNotEmpty);

      await tester.tap(find.text('حديث عن الصلاة'));
      await tester.pumpAndSettle();
      expect(harness.repository.settings.hadithReminder, isTrue);
      expect(hadithNotices(harness), isNotEmpty);
    });

    testWidgets('is not shown while no prayer alerts', (tester) async {
      await _pump(tester, place: _cairo);
      expect(find.text('حديث عن الصلاة'), findsNothing);
    });

    testWidgets('is not shown, and plans nothing, with the feature off', (
      tester,
    ) async {
      final harness = await _pump(
        tester,
        place: _cairo,
        settings: alerting,
        features: Features({
          for (final feature in AppFeature.values)
            if (feature != AppFeature.prayerHadith) feature,
        }),
      );
      await _reveal(tester, find.text('ذكّرني بعد كل صلاة'));
      expect(find.text('حديث عن الصلاة'), findsNothing);
      expect(hadithNotices(harness), isEmpty);
    });

    for (final (name, size) in [
      ('compact', const Size(320, 640)),
      ('expanded', const Size(1100, 800)),
    ]) {
      testWidgets('Arabic fits when $name', (tester) async {
        await _pump(tester, place: _cairo, settings: alerting, size: size);
        await _reveal(tester, find.text('حديث عن الصلاة'));
        expect(tester.takeException(), isNull);
        expect(find.textContaining('حديث من البخاري أو مسلم'), findsOneWidget);
      });
    }

    testWidgets('English LTR in dark mode at text scale 2', (tester) async {
      await _pump(
        tester,
        place: _cairo,
        settings: alerting,
        locale: 'en',
        textScale: 2,
        size: const Size(320, 640),
        theme: AppTheme.dark,
      );
      await _reveal(tester, find.text('A hadith about the prayer'));
      expect(tester.takeException(), isNull);
      expect(find.textContaining('al-Bukhari or Muslim'), findsOneWidget);
      expect(
        Directionality.of(
          tester.element(find.text('A hadith about the prayer')),
        ),
        TextDirection.ltr,
      );
    });
  });

  group('layout', () {
    for (final (name, size) in [
      ('compact', const Size(320, 640)),
      ('medium', const Size(700, 900)),
      ('expanded', const Size(1100, 800)),
    ]) {
      testWidgets('Arabic fits when $name', (tester) async {
        await _pump(tester, place: _cairo, size: size);
        expect(tester.takeException(), isNull);
        expect(find.text('الصلاة القادمة'), findsOneWidget);
      });
    }

    testWidgets('English LTR in dark mode at text scale 2', (tester) async {
      await _pump(
        tester,
        place: _cairo,
        locale: 'en',
        textScale: 2,
        size: const Size(320, 640),
        theme: AppTheme.dark,
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Next prayer'), findsOneWidget);
      expect(
        Directionality.of(tester.element(find.byType(PrayerTimesPage))),
        TextDirection.ltr,
      );
    });
  });

  group('the card on the adhkar tab', () {
    testWidgets('invites before there is a place, then shows the next prayer', (
      tester,
    ) async {
      await _pump(tester, home: const Scaffold(body: PrayerTimesCard()));
      expect(find.text('مواقيت الصلاة'), findsOneWidget);
      expect(find.text('اعرف مواقيت الصلاة'), findsOneWidget);
    });

    testWidgets('between Fajr and sunrise it counts to sunrise', (
      tester,
    ) async {
      await pumpPrayerPage(
        tester,
        home: const Scaffold(body: PrayerTimesCard()),
        place: _cairo,
        now: DateTime(2026, 10, 8, 5, 40),
      );
      expect(find.textContaining('الشروق ·'), findsOneWidget);
      expect(find.textContaining('الظهر'), findsNothing);
    });

    testWidgets('shows the next prayer and opens the page', (tester) async {
      await _pump(
        tester,
        place: _cairo,
        home: const Scaffold(body: PrayerTimesCard()),
      );
      expect(find.textContaining('بعد '), findsOneWidget);
      await tester.tap(find.text('مواقيت الصلاة'));
      await tester.pumpAndSettle();
      expect(find.byType(PrayerTimesPage), findsOneWidget);
    });
  });
}

/// No hint turned off.
class _AllHints implements HintsRepository {
  @override
  Future<Set<AppHint>> dismissed() async => const {};

  @override
  Future<void> dismiss(AppHint hint) async {}

  @override
  Future<DateTime?> shownAt(AppHint hint) async => null;

  @override
  Future<void> markShown(AppHint hint, DateTime at) async {}
}
