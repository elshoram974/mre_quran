import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/app/router.dart';
import 'package:mre_quran/core/features/app_feature.dart';
import 'package:mre_quran/core/features/features_provider.dart';
import 'package:mre_quran/core/hints/hints.dart';
import 'package:mre_quran/core/l10n/l10n.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/core/time/ticking_clock.dart';
import 'package:mre_quran/features/bookmarks/application/bookmarks_provider.dart';
import 'package:mre_quran/features/mushaf/application/reader_immersive_provider.dart';
import 'package:mre_quran/features/mushaf/application/reading_position_provider.dart';
import 'package:mre_quran/features/mushaf/presentation/mushaf_page.dart';
import 'package:mre_quran/features/mushaf/presentation/reader_prayer_pill.dart';
import 'package:mre_quran/features/prayer/application/prayer_provider.dart';
import 'package:mre_quran/features/prayer/domain/prayer_alerts.dart';
import 'package:mre_quran/features/prayer/domain/prayer_times.dart';
import 'package:mre_quran/features/quran_index/application/quran_metadata_provider.dart';
import 'package:mre_quran/features/quran_text/application/quran_text_providers.dart';
import 'package:mre_quran/features/settings/application/digits_provider.dart';
import 'package:mre_quran/features/settings/application/settings_provider.dart';
import 'package:mre_quran/features/settings/domain/app_settings.dart';
import 'package:mre_quran/l10n/generated/app_localizations.dart';

import '../../helpers/fake_quran_metadata_source.dart';
import '../../helpers/fake_quran_text_source.dart';
import '../../helpers/memory_bookmarks_repository.dart';
import '../../helpers/memory_reading_position_repository.dart';
import '../../helpers/memory_settings_repository.dart';
import '../../helpers/no_hints_repository.dart';
import '../../helpers/quran_fonts.dart';

/// The settings the prayers are counted with.
var _prayerSettings = const PrayerSettings();

/// Prayers counted in Cairo.
class _WithPlace extends PrayerNotifier {
  @override
  Future<PrayerState> build() async =>
      PrayerState(settings: _prayerSettings, place: PrayerPlace(30.04, 31.24));
}

/// No place chosen yet.
class _NoPlace extends PrayerNotifier {
  @override
  Future<PrayerState> build() async =>
      const PrayerState(settings: PrayerSettings());
}

/// The time the tests start at, a Thursday morning; moved on by the tests.
late DateTime _now;

Future<ProviderContainer> _pump(
  WidgetTester tester, {
  bool place = true,
  Features features = Features.all,
  String locale = 'ar',
  double width = 390,
  double height = 844,
  double textScale = 1,
  ThemeData? theme,
}) async {
  tester.view.physicalSize = Size(width, height);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const Scaffold(body: MushafPage()),
      ),
      GoRoute(
        path: AppRoute.prayerTimes.path,
        builder: (_, _) => const Scaffold(body: Text('prayer times')),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        hintsRepositoryProvider.overrideWithValue(NoHintsRepository()),
        quranMetadataSourceProvider.overrideWithValue(
          FakeQuranMetadataSource(),
        ),
        quranTextSourceProvider.overrideWithValue(FakeQuranTextSource()),
        bookmarksRepositoryProvider.overrideWithValue(
          MemoryBookmarksRepository(),
        ),
        readingPositionRepositoryProvider.overrideWithValue(
          MemoryReadingPositionRepository(),
        ),
        settingsRepositoryProvider.overrideWithValue(
          MemorySettingsRepository()
            ..settings = AppSettings(
              localeCode: locale,
              readerMode: ReaderMode.text,
            ),
        ),
        prayerProvider.overrideWith(place ? _WithPlace.new : _NoPlace.new),
        initialFeaturesProvider.overrideWithValue(features),
        clockProvider.overrideWithValue(() => _now),
      ],
      child: MediaQuery(
        data: MediaQueryData.fromView(tester.view)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: MaterialApp.router(
          theme: theme ?? AppTheme.light,
          locale: Locale(locale),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: appLocalizationsDelegates,
          routerConfig: router,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return ProviderScope.containerOf(tester.element(find.byType(MushafPage)));
}

/// What the pill should say now, worked out the way the page does.
String _expected(ProviderContainer container, {String locale = 'ar'}) {
  final next = container.read(nextPrayerProvider)!;
  final l10n = lookupAppLocalizations(Locale(locale));
  final clock = formatDisplayDigits(
    formatCountdownClock(next.at.difference(_now)),
    arabic: locale == 'ar',
  );
  return '${prayerNameOn(l10n, next.prayer, next.at)} ${l10n.prayerIn(clock)}';
}

Finder get _countdown => find.byType(ReaderPrayerCountdown);

String _shownText(WidgetTester tester) => tester
    .widget<Text>(find.descendant(of: _countdown, matching: find.byType(Text)))
    .data!;

void main() {
  setUpAll(() => loadQuranFonts(uiFont: true));
  setUp(() {
    _now = DateTime(2026, 10, 8, 9);
    _prayerSettings = const PrayerSettings();
  });

  test('the clock reads h:mm:ss and never goes below zero', () {
    expect(
      formatCountdownClock(const Duration(hours: 1, minutes: 24, seconds: 5)),
      '1:24:05',
    );
    expect(formatCountdownClock(const Duration(seconds: 9)), '0:00:09');
    expect(formatCountdownClock(const Duration(seconds: -3)), '0:00:00');
  });

  testWidgets('shows the next prayer and counts down to the second', (
    tester,
  ) async {
    final container = await _pump(tester);
    expect(_countdown.hitTestable(), findsOneWidget);
    final first = _expected(container);
    expect(first, contains('بعد'));
    expect(find.text(first), findsOneWidget);
    expect(find.text(first).hitTestable(), findsOneWidget);

    _now = _now.add(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    final second = _expected(container);
    expect(second, isNot(first));
    expect(_shownText(tester), second);
    expect(tester.takeException(), isNull);
  });

  testWidgets('hides with the bars and stops ticking while hidden', (
    tester,
  ) async {
    final container = await _pump(tester);
    container.read(readerImmersiveProvider.notifier).hide();
    await tester.pumpAndSettle();
    expect(_countdown.hitTestable(), findsNothing);
    final frozen = _shownText(tester);

    _now = _now.add(const Duration(seconds: 3));
    await tester.pump(const Duration(seconds: 3));
    expect(_shownText(tester), frozen, reason: 'no tick while hidden');

    container.read(readerImmersiveProvider.notifier).exit();
    await tester.pumpAndSettle();
    expect(_countdown.hitTestable(), findsOneWidget);
    expect(_shownText(tester), _expected(container));
  });

  testWidgets('a tap opens the prayer times, from a target 48dp high', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await _pump(tester);
    final pill = tester.getRect(find.byType(ReaderPrayerPill));
    expect(pill.height, greaterThanOrEqualTo(48));
    expect(
      tester.getSemantics(find.byType(ReaderPrayerCountdown)),
      isSemantics(isButton: true, hasTapAction: true),
    );
    // Above the visible pill, still inside its target.
    await tester.tapAt(Offset(pill.center.dx, pill.top + 2));
    await tester.pumpAndSettle();
    expect(find.text('prayer times'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('with the prayer times off it is no button and opens nothing', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await _pump(
      tester,
      features: Features({
        for (final feature in AppFeature.values)
          if (feature != AppFeature.prayerTimes) feature,
      }),
    );
    expect(
      tester.getSemantics(find.byType(ReaderPrayerCountdown)),
      isSemantics(isButton: false, hasTapAction: false),
    );
    await tester.tap(find.byType(ReaderPrayerPill));
    await tester.pumpAndSettle();
    expect(find.text('prayer times'), findsNothing);
    semantics.dispose();
  });

  testWidgets('a hidden pill takes no tap', (tester) async {
    final container = await _pump(tester);
    final centre = tester.getCenter(find.byType(ReaderPrayerPill));
    container.read(readerImmersiveProvider.notifier).hide();
    await tester.pumpAndSettle();
    await tester.tapAt(centre);
    await tester.pumpAndSettle();
    expect(find.text('prayer times'), findsNothing);
  });

  testWidgets('from Fajr the iqama leads, then sunrise, then the next prayer, '
      'each at once, and a clock set back is followed', (tester) async {
    _prayerSettings = const PrayerSettings(iqamaReminder: true);
    final day = PrayerDay.compute(
      PrayerPlace(30.04, 31.24),
      PrayerMethod.egyptian,
      DateTime(2026, 10, 8),
    );
    final iqama = day.fajr.add(
      Duration(minutes: _prayerSettings.iqamaAfter(DailyPrayer.fajr)),
    );
    const second = Duration(seconds: 1);
    _now = day.fajr.subtract(second);
    await _pump(tester);

    // Moves the clock and lets one tick go by, far short of the half minute.
    Future<String> at(DateTime time) async {
      _now = time;
      await tester.pump(second);
      await tester.pump();
      await tester.pump(second);
      return _shownText(tester);
    }

    expect(await at(day.fajr.subtract(second)), startsWith('الفجر بعد'));
    expect(await at(day.fajr.add(second)), startsWith('الفجر · الإقامة بعد'));
    expect(await at(iqama.add(second)), startsWith('الشروق بعد'));
    expect(await at(day.sunrise.add(second)), startsWith('الظهر بعد'));
    expect(await at(day.sunrise.subtract(second)), startsWith('الشروق بعد'));
  });

  testWidgets('the iqama fits a narrow screen with large text', (tester) async {
    _prayerSettings = const PrayerSettings(iqamaReminder: true);
    _now = PrayerDay.compute(
      PrayerPlace(30.04, 31.24),
      PrayerMethod.egyptian,
      _now,
    ).dhuhr.add(const Duration(minutes: 2));
    await _pump(tester, width: 320, height: 640, textScale: 2);
    expect(_shownText(tester), contains('الإقامة بعد'));
    final pill = tester.getRect(find.byType(ReaderPrayerPill));
    expect(pill.left, greaterThanOrEqualTo(0));
    expect(pill.right, lessThanOrEqualTo(320));
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows nothing while there is no place', (tester) async {
    await _pump(tester, place: false);
    expect(find.byType(ReaderPrayerPill), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('English, left to right', (tester) async {
    final container = await _pump(tester, locale: 'en');
    final text = _expected(container, locale: 'en');
    expect(text, matches(RegExp(r' in \d+:\d\d:\d\d$')));
    expect(find.text(text).hitTestable(), findsOneWidget);
    expect(Directionality.of(tester.element(_countdown)), TextDirection.ltr);
  });

  testWidgets('Arabic, right to left', (tester) async {
    await _pump(tester);
    expect(Directionality.of(tester.element(_countdown)), TextDirection.rtl);
  });

  testWidgets('dark mode', (tester) async {
    final container = await _pump(tester, theme: AppTheme.dark);
    expect(find.text(_expected(container)).hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final (name, width, height) in [
    ('compact', 320.0, 640.0),
    ('medium', 700.0, 1000.0),
    ('expanded', 1200.0, 900.0),
  ]) {
    for (final locale in ['ar', 'en']) {
      testWidgets('fits at $name width, large text, $locale', (tester) async {
        await _pump(
          tester,
          locale: locale,
          width: width,
          height: height,
          textScale: 2,
        );
        expect(_countdown.hitTestable(), findsOneWidget);
        final pill = tester.getRect(find.byType(ReaderPrayerPill));
        expect(pill.left, greaterThanOrEqualTo(0));
        expect(pill.right, lessThanOrEqualTo(width));
        // Centred on the screen.
        expect((pill.center.dx - width / 2).abs(), lessThan(1));
        expect(tester.takeException(), isNull);
      });
    }
  }
}
