import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/core/widgets/app_prompt.dart';
import 'package:mre_quran/core/notifications/reminder_scheduler.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/core/theme/app_tokens.dart';
import 'package:mre_quran/core/widgets/app_inert.dart';
import 'package:mre_quran/core/widgets/app_shimmer.dart';
import 'package:mre_quran/core/widgets/app_hero_card.dart';
import 'package:mre_quran/features/prayer/application/prayer_provider.dart';
import 'package:mre_quran/features/prayer/data/prayer_activity_platform.dart';
import 'package:mre_quran/features/prayer/domain/prayer_alerts.dart';
import 'package:mre_quran/features/prayer/domain/prayer_times.dart';
import 'package:mre_quran/features/prayer/presentation/iqama_page.dart';
import 'package:mre_quran/features/prayer/presentation/prayer_times_card.dart';
import 'package:mre_quran/features/prayer/presentation/prayer_times_page.dart';

import '../../helpers/prayer_pages.dart';
import '../../helpers/prayer_soon_fixtures.dart';

Future<PrayerPageHarness> _pump(
  WidgetTester tester, {
  PrayerSettings settings = const PrayerSettings(),
  bool allowNotifications = true,
  String locale = 'ar',
  // Tall enough for the five prayers' rows below the switches.
  Size size = const Size(390, 1400),
  double textScale = 1,
  ThemeData? theme,
  Widget? home,
  Future<void>? hold,
}) => pumpPrayerPage(
  tester,
  home: home ?? const IqamaPage(),
  settings: settings,
  allowNotifications: allowNotifications,
  locale: locale,
  size: size,
  textScale: textScale,
  theme: theme,
  hold: hold,
);

Iterable<int> _iqamas(PrayerPageHarness h) => [
  for (final MapEntry(:key, :value) in handedOver(h.scheduler, h.soon).entries)
    if (value.channel == ReminderChannel.iqama) key,
];

void main() {
  testWidgets('says what the iqama notice is, and starts with a switch off', (
    tester,
  ) async {
    await _pump(tester);
    expect(find.textContaining('قد قامت الصلاة، قد قامت الصلاة'), findsWidgets);
    expect(find.text('تنبيه الإقامة'), findsOneWidget);
    // Nothing to set until it is on.
    expect(find.text('كم بعد الأذان؟'), findsNothing);
    expect(find.byTooltip('زيادة دقيقة'), findsNothing);
  });

  group('while the choices are read', () {
    // Tall enough for the switch to be on screen at large text.
    for (final (name, locale, theme, scale, switchTitle) in [
      ('Arabic', 'ar', null, 1.0, 'تنبيه الإقامة'),
      ('English, dark, large text', 'en', AppTheme.dark, 2.0, 'Iqama notice'),
    ]) {
      testWidgets('the page is drawn at once, inert, and comes alive: $name', (
        tester,
      ) async {
        final gate = Completer<void>();
        final harness = await _pump(
          tester,
          locale: locale,
          theme: theme,
          textScale: scale,
          size: const Size(390, 1600),
          hold: gate.future,
        );
        // The real page, not a skeleton: dimmed and deaf to touches.
        expect(find.byType(AppShimmer), findsNothing);
        expect(find.text(switchTitle), findsOneWidget);
        final inert = find.byType(AppInert);
        expect(tester.widget<AppInert>(inert).inert, isTrue);
        final row = tester.getRect(find.text(switchTitle));
        await tester.tap(find.text(switchTitle), warnIfMissed: false);
        await tester.pump(AppTokens.loaderDelay);
        expect(find.byType(LinearProgressIndicator), findsOneWidget);
        expect(tester.takeException(), isNull);

        gate.complete();
        await tester.pumpAndSettle();
        expect(tester.widget<AppInert>(inert).inert, isFalse);
        expect(find.byType(LinearProgressIndicator), findsNothing);
        expect(tester.getRect(find.text(switchTitle)), row);
        // The tap while it waited changed nothing.
        expect(harness.repository.settings.iqamaReminder, isFalse);
      });
    }
  });

  testWidgets('turning it on shows each prayer\'s iqama and schedules it', (
    tester,
  ) async {
    final harness = await _pump(tester);
    await tester.tap(find.text('تنبيه الإقامة'));
    await tester.pumpAndSettle();
    expect(harness.repository.settings.iqamaReminder, isTrue);
    expect(_iqamas(harness), isNotEmpty);
    expect(find.text('كم بعد الأذان؟'), findsOneWidget);
    expect(find.byTooltip('زيادة دقيقة'), findsNWidgets(5));
    // Fajr, then Dhuhr: the usual gaps, in words and as a time.
    expect(find.text('بعد الأذان بـ ٢٠ دقيقة'), findsOneWidget);
    expect(find.text('بعد الأذان بـ ١٥ دقيقة'), findsNWidgets(3));
    expect(find.text('بعد الأذان بـ ١٠ دقائق'), findsOneWidget);
    expect(find.textContaining('الإقامة '), findsWidgets);
  });

  testWidgets('a step changes that prayer\'s gap, and all go back to the '
      'usual', (tester) async {
    final harness = await _pump(
      tester,
      settings: const PrayerSettings(iqamaReminder: true),
    );
    await tester.tap(find.byTooltip('زيادة دقيقة').first);
    await tester.pumpAndSettle();
    expect(harness.repository.settings.iqamaMinutes, {DailyPrayer.fajr: 21});
    expect(find.text('بعد الأذان بـ ٢١ دقيقة'), findsOneWidget);
    final lessAtMaghrib = find.byTooltip('تقليل دقيقة').at(3);
    await tester.ensureVisible(lessAtMaghrib);
    await tester.pumpAndSettle();
    await tester.tap(lessAtMaghrib);
    await tester.pumpAndSettle();
    expect(harness.repository.settings.iqamaAfter(DailyPrayer.maghrib), 9);

    await tester.ensureVisible(find.text('إعادة المعتاد لكل الصلوات'));
    await tester.tap(find.text('إعادة المعتاد لكل الصلوات'));
    await tester.pumpAndSettle();
    expect(harness.repository.settings.iqamaMinutes, isEmpty);
    expect(find.text('إعادة المعتاد لكل الصلوات'), findsNothing);
  });

  testWidgets('each prayer\'s iqama turns off by itself, and its notices go', (
    tester,
  ) async {
    final harness = await _pump(
      tester,
      settings: const PrayerSettings(iqamaReminder: true),
    );
    final fajr = handedOver(
      harness.scheduler,
      harness.soon,
    ).values.where((value) => value.channel == ReminderChannel.iqama).length;
    // The Fajr row's switch is the first after the main ones.
    await tester.tap(find.text('الفجر'));
    await tester.pumpAndSettle();
    expect(harness.repository.settings.iqamaOff, {DailyPrayer.fajr});
    expect(harness.repository.settings.iqamaFor(DailyPrayer.fajr), isFalse);
    expect(find.text('متوقفة لهذه الصلاة'), findsOneWidget);
    // Its stepper goes; the four others keep theirs.
    expect(find.byTooltip('زيادة دقيقة'), findsNWidgets(4));
    final left = handedOver(
      harness.scheduler,
      harness.soon,
    ).values.where((value) => value.channel == ReminderChannel.iqama).length;
    expect(left, lessThan(fajr));
    await tester.tap(find.text('الفجر'));
    await tester.pumpAndSettle();
    expect(harness.repository.settings.iqamaOff, isEmpty);
  });

  testWidgets('the gap stops at five minutes and an hour', (tester) async {
    await _pump(
      tester,
      settings: const PrayerSettings(
        iqamaReminder: true,
        iqamaMinutes: {DailyPrayer.fajr: 5, DailyPrayer.isha: 60},
      ),
    );
    IconButton button(Finder tooltip) => tester.widget<IconButton>(
      find.ancestor(of: tooltip, matching: find.byType(IconButton)).first,
    );
    expect(button(find.byTooltip('تقليل دقيقة').first).onPressed, isNull);
    expect(button(find.byTooltip('زيادة دقيقة').last).onPressed, isNull);
    expect(button(find.byTooltip('زيادة دقيقة').first).onPressed, isNotNull);
  });

  testWidgets('the sound can be turned off, which silences the notices', (
    tester,
  ) async {
    final harness = await _pump(
      tester,
      settings: const PrayerSettings(iqamaReminder: true),
    );
    await tester.tap(find.text('صوت التنبيه'));
    await tester.pumpAndSettle();
    expect(harness.repository.settings.iqamaSound, isFalse);
    expect(
      handedOver(harness.scheduler, harness.soon).values
          .where((value) => value.channel == ReminderChannel.iqama)
          .every((value) => value.silent),
      isTrue,
    );
  });

  testWidgets('the count down to the iqama is off until turned on, then '
      'comes silent at each adhan', (tester) async {
    final harness = await _pump(
      tester,
      settings: const PrayerSettings(iqamaReminder: true),
    );
    final notices = _iqamas(harness).length;
    expect(harness.soon.countdowns, isEmpty);
    await tester.tap(find.text('عدّ تنازلي حتى الإقامة'));
    await tester.pumpAndSettle();
    expect(harness.repository.settings.iqamaCountdown, isTrue);
    final countdowns = harness.soon.countdowns;
    expect(countdowns, isNotEmpty);
    for (final alarm in countdowns) {
      final map = alarm.toMap();
      expect(map['silent'], isTrue);
      expect(map['channel'], ReminderChannel.iqamaCountdown.id);
      expect(map.containsKey('endsAdhan'), isFalse);
      expect(map.containsKey('sound'), isFalse);
      final gap = alarm.adhan.difference(alarm.at).inMinutes;
      expect(PrayerSettings.defaultIqamaMinutes.values, contains(gap));
      expect(alarm.title, startsWith('إقامة صلاة '));
    }
    // The notices at the iqama are as they were.
    expect(_iqamas(harness), hasLength(notices));
  });

  testWidgets('the count down is offered only where the phone can keep it, '
      'and only with the iqama on', (tester) async {
    await _pump(tester);
    expect(find.text('عدّ تنازلي حتى الإقامة'), findsNothing);
  });

  testWidgets('a phone that cannot count down has no switch for it', (
    tester,
  ) async {
    await pumpPrayerPage(
      tester,
      home: const IqamaPage(),
      settings: const PrayerSettings(iqamaReminder: true),
      overrides: [prayerCountdownSupportedProvider.overrideWithValue(false)],
    );
    expect(find.text('صوت التنبيه'), findsOneWidget);
    expect(find.text('عدّ تنازلي حتى الإقامة'), findsNothing);
  });

  for (final (support, words) in [
    (PrayerActivitySupport.enabled, 'على شاشة القفل'),
    (PrayerActivitySupport.disabled, 'متوقفة لهذا التطبيق'),
  ]) {
    testWidgets('on an iPhone the count down says where it shows, or that '
        'Live Activities are off: ${support.name}', (tester) async {
      final activities = FakePrayerActivityPlatform()..answer = support;
      await pumpPrayerPage(
        tester,
        home: const IqamaPage(),
        settings: const PrayerSettings(iqamaReminder: true),
        overrides: [
          prayerActivityPlatformProvider.overrideWithValue(activities),
        ],
      );
      await tester.pumpAndSettle();
      expect(find.text('عدّ تنازلي حتى الإقامة'), findsOneWidget);
      expect(find.textContaining(words), findsOneWidget);
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
  }

  testWidgets('turning Live Activities on in the settings is seen on coming '
      'back', (tester) async {
    final activities = FakePrayerActivityPlatform()
      ..answer = PrayerActivitySupport.disabled;
    await pumpPrayerPage(
      tester,
      home: const IqamaPage(),
      settings: const PrayerSettings(iqamaReminder: true),
      overrides: [prayerActivityPlatformProvider.overrideWithValue(activities)],
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('متوقفة لهذا التطبيق'), findsOneWidget);
    activities.answer = PrayerActivitySupport.enabled;
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.textContaining('متوقفة لهذا التطبيق'), findsNothing);
    expect(find.textContaining('على شاشة القفل'), findsOneWidget);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  for (final support in [
    PrayerActivitySupport.enabled,
    PrayerActivitySupport.disabled,
  ]) {
    testWidgets('the iPhone hints fit in English at twice the text size: '
        '${support.name}', (tester) async {
      final activities = FakePrayerActivityPlatform()..answer = support;
      await pumpPrayerPage(
        tester,
        home: const IqamaPage(),
        settings: const PrayerSettings(iqamaReminder: true),
        locale: 'en',
        textScale: 2,
        overrides: [
          prayerActivityPlatformProvider.overrideWithValue(activities),
        ],
      );
      await tester.pumpAndSettle();
      final words = find.textContaining(
        support == PrayerActivitySupport.enabled
            ? 'Dynamic Island'
            : 'Live Activities are off',
      );
      await revealOnPage(tester, words);
      expect(words, findsOneWidget);
      expect(tester.takeException(), isNull);
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
  }

  testWidgets('an iPhone before iOS 26 has no switch for it', (tester) async {
    final activities = FakePrayerActivityPlatform()
      ..answer = PrayerActivitySupport.unsupported;
    await pumpPrayerPage(
      tester,
      home: const IqamaPage(),
      settings: const PrayerSettings(iqamaReminder: true),
      overrides: [prayerActivityPlatformProvider.overrideWithValue(activities)],
    );
    await tester.pumpAndSettle();
    expect(find.text('عدّ تنازلي حتى الإقامة'), findsNothing);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('without the notification permission it stays off, and says '
      'so in red', (tester) async {
    final harness = await _pump(tester, allowNotifications: false);
    await tester.tap(find.text('تنبيه الإقامة'));
    await tester.pumpAndSettle();
    expect(harness.repository.settings.iqamaReminder, isFalse);
    // Said in a dialog too, with the way to put it right.
    expect(find.byType(AppPrompt), findsOneWidget);
    await tester.tap(find.text('لاحقًا'));
    await tester.pumpAndSettle();
    expect(find.textContaining('الإشعارات مغلقة'), findsOneWidget);
  });

  testWidgets('the prayer times page leads here', (tester) async {
    await _pump(tester, home: const Scaffold(body: PrayerTimesPage()));
    await revealOnPage(tester, find.text('الإقامة'));
    await tester.tap(find.text('الإقامة'));
    await tester.pumpAndSettle();
    expect(find.text('تنبيه الإقامة'), findsOneWidget);
  });

  testWidgets('the reminder before a prayer has a sound switch there', (
    tester,
  ) async {
    final harness = await _pump(
      tester,
      settings: const PrayerSettings(alerts: {DailyPrayer.fajr}),
      home: const Scaffold(body: PrayerTimesPage()),
    );
    await revealOnPage(tester, find.text('صوت التذكير'));
    await tester.tap(find.text('صوت التذكير'));
    await tester.pumpAndSettle();
    expect(harness.repository.settings.beforeSound, isFalse);
  });

  group('layout', () {
    for (final (name, size) in [
      ('compact', const Size(320, 640)),
      ('medium', const Size(700, 900)),
      ('expanded', const Size(1100, 800)),
    ]) {
      testWidgets('Arabic fits when $name', (tester) async {
        await _pump(
          tester,
          size: size,
          settings: const PrayerSettings(iqamaReminder: true),
        );
        await revealOnPage(tester, find.text('كم بعد الأذان؟'));
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('English LTR in dark mode at text scale 2', (tester) async {
      await _pump(
        tester,
        locale: 'en',
        theme: AppTheme.dark,
        size: const Size(320, 640),
        textScale: 2,
        settings: const PrayerSettings(iqamaReminder: true),
      );
      await revealOnPage(tester, find.text('Iqama notice'));
      await revealOnPage(tester, find.text('How long after the adhan?'));
      expect(tester.takeException(), isNull);
    });
  });

  group('the countdown to the iqama in the app', () {
    final place = PrayerPlace(30.04, 31.24);
    // Dhuhr of Thursday 8 October 2026, and of Friday the 9th.
    final thursday = PrayerDay.compute(
      place,
      PrayerMethod.egyptian,
      DateTime(2026, 10, 8),
    );
    final friday = PrayerDay.compute(
      place,
      PrayerMethod.egyptian,
      DateTime(2026, 10, 9),
    );

    Future<PrayerPageHarness> prayerPage(
      WidgetTester tester,
      DateTime now, {
      bool iqama = true,
      Widget home = const Scaffold(body: PrayerTimesPage()),
    }) => pumpPrayerPage(
      tester,
      home: home,
      now: now,
      place: place,
      settings: PrayerSettings(iqamaReminder: iqama),
    );

    testWidgets('is not shown before the adhan, nor with the notice off', (
      tester,
    ) async {
      await prayerPage(
        tester,
        thursday.dhuhr.subtract(const Duration(minutes: 1)),
      );
      // Only the next prayer's card.
      expect(find.byType(AppHeroCard), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await prayerPage(
        tester,
        thursday.dhuhr.add(const Duration(minutes: 3)),
        iqama: false,
      );
      expect(find.byType(AppHeroCard), findsOneWidget);
    });

    testWidgets('from the adhan, it counts down to the iqama, and says when '
        'it comes', (tester) async {
      await prayerPage(tester, thursday.dhuhr.add(const Duration(minutes: 3)));
      // Fifteen minutes after the adhan, three gone: twelve left.
      expect(find.text('بعد ١٢:٠٠'), findsOneWidget);
      // Its card comes with the next prayer's, and says when the iqama is.
      expect(find.byType(AppHeroCard), findsNWidgets(2));
      expect(find.textContaining('الإقامة '), findsOneWidget);
      expect(find.text('الظهر'), findsWidgets);
    });

    testWidgets('counts down to no iqama on Friday: the sermon follows the '
        'adhan', (tester) async {
      await prayerPage(tester, friday.dhuhr.add(const Duration(minutes: 2)));
      // Fifteen minutes after the adhan on another day, two gone.
      expect(find.text('بعد ١٣:٠٠'), findsNothing);
      expect(find.text('الجمعة'), findsWidgets);
    });

    testWidgets('the shortcut on the adhkar tab says it too, in minutes', (
      tester,
    ) async {
      await prayerPage(
        tester,
        thursday.dhuhr.add(const Duration(minutes: 3)),
        home: const Scaffold(body: PrayerTimesCard()),
      );
      expect(find.textContaining('الظهر · الإقامة بعد'), findsOneWidget);
    });
  });
}
