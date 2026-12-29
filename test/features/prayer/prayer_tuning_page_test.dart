import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/core/l10n/l10n.dart';
import 'package:mre_quran/core/notifications/reminder_scheduler_provider.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/core/theme/app_tokens.dart';
import 'package:mre_quran/core/widgets/app_inert.dart';
import 'package:mre_quran/core/widgets/app_label_value_row.dart';
import 'package:mre_quran/core/widgets/app_shimmer.dart';
import 'package:mre_quran/features/prayer/application/prayer_provider.dart';
import 'package:mre_quran/features/prayer/domain/prayer_alerts.dart';
import 'package:mre_quran/features/prayer/domain/prayer_times.dart';
import 'package:mre_quran/features/prayer/domain/prayer_tuning.dart';
import 'package:mre_quran/features/prayer/presentation/prayer_times_page.dart';
import 'package:mre_quran/features/prayer/presentation/prayer_tuning_page.dart';
import 'package:mre_quran/features/settings/application/digits_provider.dart';
import 'package:mre_quran/features/settings/application/settings_provider.dart';
import 'package:mre_quran/l10n/generated/app_localizations.dart';

import '../../helpers/adhkar_fixtures.dart';
import '../../helpers/memory_settings_repository.dart';
import '../../helpers/prayer_pages.dart';
import '../../helpers/prayer_soon_fixtures.dart';

final _cairo = PrayerPlace(30.04, 31.24);

/// Pumps the tuning page and gives back what was saved.
Future<MemoryPrayerRepository> _pumpTuning(
  WidgetTester tester, {
  PrayerPlace? place,
  PrayerSettings settings = const PrayerSettings(),
  String locale = 'ar',
  Size size = const Size(390, 844),
  double textScale = 1,
  ThemeData? theme,
  Widget? home,
  Future<void>? hold,
}) async => (await pumpPrayerPage(
  tester,
  home: home,
  place: place ?? _cairo,
  settings: settings,
  locale: locale,
  size: size,
  textScale: textScale,
  theme: theme,
  hold: hold,
)).repository;

/// What the height card says is used.
String _status(WidgetTester tester) => tester
    .widget<Text>(
      find
          .descendant(
            of: find.byType(AppLabelValueRow),
            matching: find.byType(Text),
          )
          .last,
    )
    .data!;

/// Opens the sheet where the height is chosen.
Future<void> _editHeight(WidgetTester tester, [String label = 'تعديل']) async {
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

/// Taps one of the sheet's choices.
Future<void> _pick(WidgetTester tester, ElevationSource source) async {
  await tester.tap(find.byKey(ValueKey(source)));
  await tester.pumpAndSettle();
}

/// Whether the sheet's save button can be pressed.
bool _saveEnabled(WidgetTester tester) => tester
    .widget<FilledButton>(find.widgetWithText(FilledButton, 'حفظ'))
    .enabled;

void main() {
  group('the summary at the top', () {
    testWidgets('says what the times are of, and that nothing is changed', (
      tester,
    ) async {
      await _pumpTuning(
        tester,
        place: PrayerPlace(30.04, 31.24, name: 'القاهرة، مصر'),
      );
      expect(find.textContaining('هذه مواقيت القاهرة، مصر'), findsOneWidget);
      expect(find.textContaining('لم تغيّر شيئًا'), findsOneWidget);
      expect(find.text('ما غيّرته عن الحساب:'), findsNothing);
    });

    testWidgets('lists every change, each in words', (tester) async {
      await _pumpTuning(
        tester,
        settings: const PrayerSettings(
          offsets: {DailyPrayer.dhuhr: 3, DailyPrayer.fajr: -2},
          daylight: DaylightSaving.summer,
          elevation: 120,
          hijriShift: 1,
        ),
      );
      expect(find.text('ما غيّرته عن الحساب:'), findsOneWidget);
      expect(find.text('الفجر: تقديم دقيقتين'), findsOneWidget);
      expect(find.text('الظهر: تأخير ٣ دقائق'), findsOneWidget);
      expect(find.text('التوقيت: صيفي'), findsOneWidget);
      expect(find.text('الارتفاع: ١٢٠ م'), findsOneWidget);
      expect(find.text('الهجري: يوم للأمام'), findsOneWidget);
      expect(find.textContaining('لم تغيّر شيئًا'), findsNothing);
    });

    testWidgets('the phone\'s height is a change only once it is chosen', (
      tester,
    ) async {
      await _pumpTuning(tester, place: PrayerPlace(30.04, 31.24, altitude: 80));
      expect(find.textContaining('لم تغيّر شيئًا'), findsOneWidget);
      await _editHeight(tester);
      await _pick(tester, ElevationSource.device);
      await revealOnPage(tester, find.text('الارتفاع: ٨٠ م'));
      expect(find.text('الارتفاع: ٨٠ م'), findsOneWidget);
    });
  });

  group('a moved time says what it was', () {
    testWidgets('only for the prayer that was moved', (tester) async {
      await _pumpTuning(
        tester,
        settings: const PrayerSettings(offsets: {DailyPrayer.dhuhr: 3}),
      );
      expect(find.textContaining('المحسوب '), findsOneWidget);
    });

    testWidgets('and not at all when nothing is moved', (tester) async {
      await _pumpTuning(tester);
      expect(find.textContaining('المحسوب '), findsNothing);
    });
  });

  group('minutes for each prayer', () {
    testWidgets('a step later or earlier moves that prayer and its words', (
      tester,
    ) async {
      // Tall enough for the five rows below the height and the summary.
      final repository = await _pumpTuning(tester, size: const Size(390, 1400));
      expect(find.text('كما هو محسوب'), findsNWidgets(5));

      final later = find.byTooltip('تأخير دقيقة').first;
      await tester.tap(later);
      await tester.pumpAndSettle();
      expect(repository.settings.offsets, {DailyPrayer.fajr: 1});
      expect(find.text('تأخير دقيقة'), findsOneWidget);
      await tester.tap(later);
      await tester.pumpAndSettle();
      expect(repository.settings.offsets, {DailyPrayer.fajr: 2});
      expect(find.text('تأخير دقيقتين'), findsOneWidget);

      await tester.tap(find.byTooltip('تقديم دقيقة').at(2));
      await tester.pumpAndSettle();
      expect(repository.settings.offsets[DailyPrayer.asr], -1);
      expect(find.text('تقديم دقيقة'), findsOneWidget);
    });

    testWidgets('the time shown is the moved one, and all can be put back', (
      tester,
    ) async {
      final repository = await _pumpTuning(tester);
      final plain = PrayerDay.compute(
        _cairo,
        PrayerMethod.egyptian,
        DateTime(2026, 10, 8, 9),
      );
      // The digits are Arabic-Indic, as the app shows them by default.
      String clock(DateTime at) {
        final hour = at.hour % 12 == 0 ? 12 : at.hour % 12;
        return formatDisplayDigits(
          '$hour:${at.minute.toString().padLeft(2, '0')}',
          arabic: true,
        );
      }

      expect(find.textContaining(clock(plain.fajr)), findsWidgets);
      await tester.tap(find.byTooltip('تأخير دقيقة').first);
      await tester.pumpAndSettle();
      final moved = plain.fajr.add(const Duration(minutes: 1));
      expect(find.textContaining(clock(moved)), findsWidgets);

      await revealOnPage(tester, find.text('إعادة كل الصلوات للوقت المحسوب'));
      await tester.tap(find.text('إعادة كل الصلوات للوقت المحسوب'));
      await tester.pumpAndSettle();
      expect(repository.settings.offsets, isEmpty);
      expect(find.text('إعادة كل الصلوات للوقت المحسوب'), findsNothing);
    });

    testWidgets('stops at half an hour either way', (tester) async {
      await _pumpTuning(
        tester,
        settings: const PrayerSettings(offsets: {DailyPrayer.fajr: 30}),
      );
      final button = tester.widget<IconButton>(
        find
            .ancestor(
              of: find.byTooltip('تأخير دقيقة').first,
              matching: find.byType(IconButton),
            )
            .first,
      );
      expect(button.onPressed, isNull);
    });
  });

  group('summer time', () {
    testWidgets('follows the phone until the person says otherwise', (
      tester,
    ) async {
      final repository = await _pumpTuning(tester);
      await revealOnPage(tester, find.text('التوقيت الصيفي'));
      expect(repository.settings.daylight, DaylightSaving.automatic);
      expect(find.textContaining('ساعة هاتفك الآن على التوقيت'), findsOne);
      await tester.tap(find.text('صيفي'));
      await tester.pumpAndSettle();
      expect(repository.settings.daylight, DaylightSaving.summer);
      await tester.tap(find.text('حسب الهاتف'));
      await tester.pumpAndSettle();
      expect(repository.settings.daylight, DaylightSaving.automatic);
    });
  });

  group('height above sea level', () {
    testWidgets('stands first on the page, counted by nothing until chosen', (
      tester,
    ) async {
      final repository = await _pumpTuning(
        tester,
        place: PrayerPlace(30.04, 31.24, altitude: 40),
      );
      expect(_status(tester), 'غير محسوب');
      expect(find.byType(EditableText), findsNothing);
      expect(
        tester.getTopLeft(find.text('الارتفاع عن سطح البحر')).dy,
        lessThan(tester.getTopLeft(find.textContaining('هذه مواقيت')).dy),
      );
      // The value stands at the row's end, the words at its start.
      expect(
        tester.getCenter(find.text('غير محسوب')).dx,
        lessThan(tester.getCenter(find.text('في الحساب')).dx),
      );
      expect(repository.settings.elevationSource, ElevationSource.off);
    });

    testWidgets('a typed height, the phone\'s reading, and none', (
      tester,
    ) async {
      final repository = await _pumpTuning(
        tester,
        place: PrayerPlace(30.04, 31.24, altitude: 40),
      );
      await _editHeight(tester);
      // No field until the person says they will type.
      expect(find.byType(EditableText), findsNothing);
      expect(find.textContaining('قراءة GPS: ٤٠ م'), findsOneWidget);
      await _pick(tester, ElevationSource.manual);
      await tester.enterText(find.byType(EditableText), '٣٠٠');
      await tester.pump();
      await tester.tap(find.text('حفظ'));
      await tester.pumpAndSettle();
      expect(repository.settings.elevation, 300);
      expect(_status(tester), '٣٠٠ م');
      // What it does to the day.
      expect(find.textContaining('الشروق أبكر والمغرب أبعد بنحو'), findsOne);

      await _editHeight(tester);
      // The sheet comes back with the typed number in its field.
      expect(
        tester.widget<EditableText>(find.byType(EditableText)).controller.text,
        '٣٠٠',
      );
      await _pick(tester, ElevationSource.device);
      expect(repository.settings.elevationSource, ElevationSource.device);
      expect(_status(tester), 'تلقائي: ٤٠ م');

      await _editHeight(tester);
      await _pick(tester, ElevationSource.off);
      expect(repository.settings.elevationSource, ElevationSource.off);
      expect(_status(tester), 'غير محسوب');
      expect(find.textContaining('الشروق أبكر'), findsNothing);
    });

    testWidgets('a number out of range is refused with the range', (
      tester,
    ) async {
      final repository = await _pumpTuning(tester);
      await _editHeight(tester);
      await _pick(tester, ElevationSource.manual);
      expect(_saveEnabled(tester), isFalse);
      await tester.enterText(find.byType(EditableText), '99999');
      await tester.pumpAndSettle();
      expect(find.text('اكتب رقمًا من ٠ إلى ٩٠٠٠'), findsOneWidget);
      expect(_saveEnabled(tester), isFalse);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(repository.settings.elevationSource, ElevationSource.off);

      await tester.enterText(find.byType(EditableText), '60');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(repository.settings.elevation, 60);
      expect(find.byType(EditableText), findsNothing);
    });

    testWidgets('automatic with no reading from the phone says so', (
      tester,
    ) async {
      await _pumpTuning(tester);
      await _editHeight(tester);
      expect(find.textContaining('لم يعطِ الهاتف ارتفاعًا'), findsOneWidget);
      await _pick(tester, ElevationSource.device);
      expect(_status(tester), 'تلقائي، بلا قراءة');
    });

    testWidgets('the sheet fits a narrow phone with large text, in English '
        'and dark', (tester) async {
      final repository = await _pumpTuning(
        tester,
        locale: 'en',
        theme: AppTheme.dark,
        size: const Size(320, 640),
        textScale: 2,
        place: PrayerPlace(30.04, 31.24, altitude: 40),
      );
      await revealOnPage(tester, find.text('Change'));
      await _editHeight(tester, 'Change');
      await tester.ensureVisible(
        find.byKey(const ValueKey(ElevationSource.manual)),
      );
      await _pick(tester, ElevationSource.manual);
      await tester.ensureVisible(find.text('Save'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(repository.settings.elevation, 40);
    });
  });

  group('the Hijri date', () {
    testWidgets('moves a day at a time, two at most', (tester) async {
      final repository = await _pumpTuning(tester);
      await revealOnPage(tester, find.text('تعديل التاريخ الهجري'));
      expect(find.text('كما في التقويم'), findsOneWidget);
      final forward = find.byTooltip('يوم للأمام');
      await tester.tap(forward);
      await tester.pumpAndSettle();
      expect(repository.settings.hijriShift, 1);
      expect(find.text('يوم للأمام'), findsOneWidget);
      await tester.tap(forward);
      await tester.pumpAndSettle();
      expect(find.text('يومان للأمام'), findsOneWidget);
      final button = tester.widget<IconButton>(
        find.ancestor(of: forward, matching: find.byType(IconButton)).first,
      );
      expect(button.onPressed, isNull);
      expect(find.textContaining('اليوم: '), findsOneWidget);
    });
  });

  group('while the choices are read', () {
    for (final (name, locale, theme, scale, size, heading) in [
      ('Arabic', 'ar', null, 1.0, const Size(390, 844), 'تقديم وتأخير الصلوات'),
      (
        'English, dark, large text',
        'en',
        AppTheme.dark,
        2.0,
        const Size(390, 1600),
        'Move the prayers',
      ),
      (
        'expanded',
        'ar',
        null,
        1.0,
        const Size(1100, 800),
        'تقديم وتأخير الصلوات',
      ),
    ]) {
      testWidgets('the page is drawn at once, inert, and comes alive: $name', (
        tester,
      ) async {
        final gate = Completer<void>();
        final repository = await _pumpTuning(
          tester,
          locale: locale,
          theme: theme,
          textScale: scale,
          size: size,
          hold: gate.future,
        );
        // The real page, not a skeleton: its sections in place, with nothing
        // said of the place or its times yet, dimmed and deaf to touches.
        expect(find.byType(AppShimmer), findsNothing);
        expect(find.text(heading), findsOneWidget);
        expect(
          find.byTooltip(locale == 'ar' ? 'تأخير دقيقة' : 'One minute later'),
          findsWidgets,
        );
        expect(find.textContaining('القاهرة'), findsNothing);
        final inert = find.byType(AppInert);
        expect(tester.widget<AppInert>(inert).inert, isTrue);
        await tester.tap(
          find
              .byTooltip(locale == 'ar' ? 'تأخير دقيقة' : 'One minute later')
              .first,
          warnIfMissed: false,
        );
        await tester.pump(AppTokens.loaderDelay);
        expect(find.byType(LinearProgressIndicator), findsOneWidget);
        expect(tester.takeException(), isNull);

        gate.complete();
        await tester.pumpAndSettle();
        expect(tester.widget<AppInert>(inert).inert, isFalse);
        expect(find.byType(LinearProgressIndicator), findsNothing);
        // The summary now says what the times are of.
        expect(
          find.textContaining(
            locale == 'ar' ? 'هذه مواقيت' : 'These are the times of',
          ),
          findsOneWidget,
        );
        // The tap while it waited moved nothing.
        expect(repository.settings.offsets, isEmpty);
      });
    }
  });

  testWidgets('without a place, it asks for one first', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          reminderSchedulerProvider.overrideWithValue(FakeReminderScheduler()),
          prayerSoonPlatformProvider.overrideWithValue(
            FakePrayerSoonPlatform(),
          ),
          locationSourceProvider.overrideWithValue(FakeLocationSource()),
          prayerRepositoryProvider.overrideWithValue(MemoryPrayerRepository()),
          settingsRepositoryProvider.overrideWithValue(
            MemorySettingsRepository(),
          ),
        ],
        child: MaterialApp(
          locale: const Locale('ar'),
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: AppTheme.light,
          home: const PrayerTuningPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('اختر مكانك أولًا'), findsOneWidget);
    expect(find.text('اختر موقعًا من الخريطة'), findsOneWidget);
    expect(find.byTooltip('تأخير دقيقة'), findsNothing);
  });

  testWidgets('the prayer times page leads here', (tester) async {
    await _pumpTuning(tester, home: const Scaffold(body: PrayerTimesPage()));
    await revealOnPage(tester, find.text('ضبط المواقيت'));
    await tester.tap(find.text('ضبط المواقيت'));
    await tester.pumpAndSettle();
    expect(find.text('تقديم وتأخير الصلوات'), findsOneWidget);
  });

  group('layout', () {
    for (final (name, size) in [
      ('compact', const Size(320, 640)),
      ('medium', const Size(700, 900)),
      ('expanded', const Size(1100, 800)),
    ]) {
      testWidgets('Arabic fits when $name', (tester) async {
        await _pumpTuning(tester, size: size);
        for (final title in [
          'الارتفاع عن سطح البحر',
          'تقديم وتأخير الصلوات',
          'التوقيت الصيفي',
          'تعديل التاريخ الهجري',
        ]) {
          await revealOnPage(tester, find.text(title));
        }
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('English LTR in dark mode at text scale 2', (tester) async {
      await _pumpTuning(
        tester,
        locale: 'en',
        theme: AppTheme.dark,
        size: const Size(320, 640),
        textScale: 2,
      );
      await revealOnPage(tester, find.text('Height above sea level'));
      // The summary says what the times are of, and that nothing is changed.
      await revealOnPage(
        tester,
        find.textContaining('You have changed nothing'),
      );
      for (final title in [
        'Move the prayers',
        'Summer time',
        'Adjust the Hijri date',
      ]) {
        await revealOnPage(tester, find.text(title));
      }
      expect(tester.takeException(), isNull);
    });
  });
}
