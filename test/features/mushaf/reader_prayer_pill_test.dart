import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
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

/// Prayers counted in Cairo.
class _WithPlace extends PrayerNotifier {
  @override
  Future<PrayerState> build() async => PrayerState(
    settings: const PrayerSettings(),
    place: PrayerPlace(30.04, 31.24),
  );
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
        clockProvider.overrideWithValue(() => _now),
      ],
      child: MediaQuery(
        data: MediaQueryData.fromView(tester.view)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: MaterialApp(
          theme: theme ?? AppTheme.light,
          locale: Locale(locale),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: appLocalizationsDelegates,
          home: const Scaffold(body: MushafPage()),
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
  setUp(() => _now = DateTime(2026, 10, 8, 9));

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
