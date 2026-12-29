import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/core/widgets/app_prompt.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mre_quran/core/notifications/reminder_payload.dart';
import 'package:mre_quran/core/notifications/reminder_scheduler.dart';
import 'package:mre_quran/features/prayer/application/prayer_alarms_provider.dart';
import 'package:mre_quran/features/prayer/domain/prayer_alarm.dart';
import 'package:mre_quran/features/prayer/presentation/alarm_off_sheet.dart';
import 'package:mre_quran/features/prayer/presentation/prayer_alarms_page.dart';

import '../../helpers/adhan_fixtures.dart';
import '../../helpers/prayer_pages.dart';

/// Switches off the alarm at [at] and answers how, altogether unless [off]
/// says otherwise.
Future<void> _switchOff(
  WidgetTester tester, {
  int at = 0,
  AlarmOff off = AlarmOff.always,
}) async {
  await tester.tap(find.byType(Switch).at(at));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(ValueKey(off)));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a phone whose maker adds auto start offers its page beside the '
      'alarms, the battery already free', (tester) async {
    final adhan = FakeAdhanPlatform(supported: false)..autostart = true;
    await pumpPrayerPage(
      tester,
      home: const PrayerAlarmsPage(),
      size: const Size(390, 1400),
      adhan: adhan,
      alarms: const [
        PrayerAlarm(id: 'a', anchor: AlarmAnchor.isha, minutes: 0),
      ],
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('توقّف المنبه بعد إعادة تشغيل'), findsOneWidget);
    await tester.tap(find.text('السماح بالتشغيل التلقائي'));
    expect(adhan.autostartOpened, 1);
  });

  testWidgets('with none set, it says so; an alarm added rings before Fajr '
      'and is handed to the alarm clock', (tester) async {
    final h = await pumpPrayerPage(tester, home: const PrayerAlarmsPage());
    expect(find.text('لا منبهات بعد'), findsOneWidget);
    await tester.tap(find.text('إضافة منبه'));
    await tester.pumpAndSettle();
    expect(find.text('منبه جديد'), findsOneWidget);
    // Thirty minutes before Fajr unless changed: an hour more.
    await tester.tap(find.byTooltip('أكثر').first);
    await tester.pumpAndSettle();
    await revealOnPage(tester, find.textContaining('يرن بعد ذلك'));
    expect(find.textContaining('يرن بعد ذلك'), findsOneWidget);
    await revealOnPage(tester, find.text('حفظ المنبه'));
    await tester.tap(find.text('حفظ المنبه'));
    await tester.pumpAndSettle();
    expect(h.alarms.alarms, hasLength(1));
    expect(h.alarms.alarms.single.hours, 1);
    expect(h.alarms.alarms.single.minutes, 30);
    expect(find.textContaining('قبل الفجر'), findsOneWidget);
    expect(h.alarmClock.rings, isNotEmpty);
    expect(h.alarmClock.rings.first.title, startsWith('قبل الفجر'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('with no day chosen the list says every day, the form says '
      'when it rings next, and the phone gets a month of rings', (
    tester,
  ) async {
    final h = await pumpPrayerPage(
      tester,
      home: const PrayerAlarmsPage(),
      now: DateTime(2026, 10, 8, 3),
      alarms: const [
        PrayerAlarm(id: 'a', anchor: AlarmAnchor.isha, minutes: 0),
      ],
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('كل يوم'), findsWidgets);
    final days = {
      for (final ring in h.alarmClock.rings)
        DateTime(ring.at.year, ring.at.month, ring.at.day),
    };
    expect(h.alarmClock.rings, hasLength(30));
    expect(days, hasLength(30));
    await tester.tap(find.textContaining('عند العشاء').first);
    await tester.pumpAndSettle();
    await revealOnPage(tester, find.textContaining('يرن بعد ذلك'));
    expect(find.textContaining('يرن بعد ذلك'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('its switch turns it off, and nothing is left to ring', (
    tester,
  ) async {
    final h = await pumpPrayerPage(
      tester,
      home: const PrayerAlarmsPage(),
      alarms: const [
        PrayerAlarm(id: 'a', anchor: AlarmAnchor.isha, before: false),
      ],
    );
    await tester.pumpAndSettle();
    expect(h.alarmClock.rings, isNotEmpty);
    // The phone is told which alarms are on: a ring not stopped yet of any
    // other is let go (D-235).
    expect(h.alarmClock.config?.alarmIds, ['a']);
    // The alarm's switch, above the alarm settings' vibration switch.
    await _switchOff(tester);
    expect(h.alarms.alarms.single.enabled, isFalse);
    expect(h.alarmClock.rings, isEmpty);
    expect(h.alarmClock.keptOnCancel, isEmpty);
    expect(find.textContaining('متوقف'), findsOneWidget);
  });

  for (final (name, locale, theme, scale, size) in [
    (
      'English LTR, dark, large text',
      'en',
      AppTheme.dark,
      2.0,
      const Size(390, 844),
    ),
    ('Arabic, wide window', 'ar', AppTheme.light, 1.0, const Size(1200, 900)),
    ('English, medium window', 'en', AppTheme.light, 1.0, const Size(700, 900)),
  ]) {
    testWidgets('the list and the form draw in $name', (tester) async {
      await pumpPrayerPage(
        tester,
        home: const PrayerAlarmsPage(),
        locale: locale,
        theme: theme,
        textScale: scale,
        size: size,
        alarms: const [
          PrayerAlarm(
            id: 'a',
            anchor: AlarmAnchor.fajr,
            hours: 1,
            minutes: 15,
            weekdays: {DateTime.friday},
            label: 'Tahajjud',
          ),
        ],
      );
      await revealOnPage(tester, find.text('Tahajjud'));
      expect(find.text('Tahajjud'), findsOneWidget);
      await tester.tap(find.text('Tahajjud'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('an alarm rings the takbir unless another sound is picked from '
      'the phone, and the ring carries it', (tester) async {
    final h = await pumpPrayerPage(tester, home: const PrayerAlarmsPage());
    await tester.tap(find.text('إضافة منبه'));
    await tester.pumpAndSettle();
    await revealOnPage(tester, find.text('التكبير (الافتراضي)'));
    expect(find.text('التكبير (الافتراضي)'), findsOneWidget);
    await tester.tap(find.text('استماع'));
    await tester.pumpAndSettle();
    expect(h.alarmClock.previewing, AlarmTone.takbir);
    // A sound that ends by itself leaves the button ready to play again.
    await tester.tap(find.text('إيقاف'));
    h.alarmClock.endsAtOnce = true;
    await tester.pumpAndSettle();
    await tester.tap(find.text('استماع'));
    await tester.pumpAndSettle();
    expect(find.text('استماع'), findsOneWidget);
    h.alarmClock.endsAtOnce = false;
    await tester.tap(find.text('استماع'));
    await tester.pumpAndSettle();
    h.alarmClock.picked = const AlarmTone(
      source: AlarmToneSource.phone,
      uri: 'content://media/internal/audio/media/7',
      name: 'Dawn',
    );
    await tester.tap(find.text('التكبير (الافتراضي)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('اختيار من نغمات الهاتف').last);
    await tester.pumpAndSettle();
    // What is chosen is heard at once.
    expect(h.alarmClock.previewing, h.alarmClock.picked);
    expect(find.text('Dawn'), findsOneWidget);
    await revealOnPage(tester, find.text('حفظ المنبه'));
    await tester.tap(find.text('حفظ المنبه'));
    await tester.pumpAndSettle();
    expect(h.alarms.alarms.single.tone, h.alarmClock.picked);
    expect(h.alarmClock.rings.first.tone, h.alarmClock.picked);
  });

  testWidgets('a sound file may be brought, tried and kept', (tester) async {
    final h = await pumpPrayerPage(tester, home: const PrayerAlarmsPage());
    await tester.tap(find.text('إضافة منبه'));
    await tester.pumpAndSettle();
    h.alarmClock.file = const AlarmTone(
      source: AlarmToneSource.file,
      uri: 'tone_1',
      name: 'فجر',
    );
    await revealOnPage(tester, find.text('التكبير (الافتراضي)'));
    await tester.tap(find.text('التكبير (الافتراضي)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('اختيار ملف صوت').last);
    await tester.pumpAndSettle();
    await revealOnPage(tester, find.text('جرّب المنبه الآن'));
    await tester.tap(find.text('جرّب المنبه الآن'));
    await tester.pumpAndSettle();
    final (ring, _) = h.alarmClock.tried.single;
    expect(ring.tone, h.alarmClock.file);
    expect(h.alarms.alarms, isEmpty);
    await revealOnPage(tester, find.text('حفظ المنبه'));
    await tester.tap(find.text('حفظ المنبه'));
    await tester.pumpAndSettle();
    expect(h.alarms.alarms.single.tone, h.alarmClock.file);
    expect(h.alarmClock.kept.last, ['tone_1']);
  });

  testWidgets('a trial does not ring without the notification permission', (
    tester,
  ) async {
    final h = await pumpPrayerPage(
      tester,
      home: const PrayerAlarmsPage(),
      allowNotifications: false,
    );
    await tester.tap(find.text('إضافة منبه'));
    await tester.pumpAndSettle();
    await revealOnPage(tester, find.text('جرّب المنبه الآن'));
    await tester.tap(find.text('جرّب المنبه الآن'));
    await tester.pumpAndSettle();
    expect(h.alarmClock.tried, isEmpty);
  });

  testWidgets('an app installed before the new choices hides them, and rings '
      'the takbir for a further tone', (tester) async {
    final h = await pumpPrayerPage(
      tester,
      home: const PrayerAlarmsPage(),
      extras: false,
      alarms: const [
        PrayerAlarm(
          id: 'a',
          anchor: AlarmAnchor.fajr,
          tone: AlarmTone(source: AlarmToneSource.beeps),
        ),
      ],
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('alarmVolume')), findsNothing);
    await tester.tap(find.text('قبل الفجر بـ ٣٠ دقيقة'));
    await tester.pumpAndSettle();
    await revealOnPage(tester, find.text('التكبير (الافتراضي)'));
    expect(find.text('جرّب المنبه الآن'), findsNothing);
    expect(h.alarmClock.tried, isEmpty);
  });

  testWidgets('the volume, the rise and the ring’s length go to the phone, '
      'and the defaults come back', (tester) async {
    final h = await pumpPrayerPage(
      tester,
      home: const PrayerAlarmsPage(),
      alarms: const [PrayerAlarm(id: 'a', anchor: AlarmAnchor.fajr)],
    );
    await tester.pumpAndSettle();
    Future<void> choose(String field, String option) async {
      await revealOnPage(tester, find.byKey(ValueKey(field)));
      await tester.tap(find.byKey(ValueKey(field)));
      await tester.pumpAndSettle();
      await tester.tap(find.text(option).last);
      await tester.pumpAndSettle();
    }

    await choose('alarmVolume', '١٠٠٪');
    await choose('alarmRise', 'يعلو تدريجيًا خلال ٣٠ ثانية');
    await choose('alarmRingLength', '٥ دقائق');
    expect(h.alarmClock.config?.volume, 100);
    expect(h.alarmClock.config?.riseSeconds, 30);
    expect(h.alarmClock.config?.ringMinutes, 5);
    await revealOnPage(tester, find.byKey(const ValueKey('alarmReset')));
    await tester.tap(find.byKey(const ValueKey('alarmReset')));
    await tester.pumpAndSettle();
    expect(h.alarms.options, const PrayerAlarmOptions());
    expect(h.alarmClock.config?.volume, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the alarm settings set the snooze, the volume buttons and '
      'the vibration of every alarm', (tester) async {
    final h = await pumpPrayerPage(
      tester,
      home: const PrayerAlarmsPage(),
      alarms: const [PrayerAlarm(id: 'a', anchor: AlarmAnchor.fajr)],
    );
    await tester.pumpAndSettle();
    expect(h.alarmClock.config?.snoozeMinutes, 10);
    await revealOnPage(tester, find.text('مدة الغفوة'));
    await tester.tap(find.text('مدة الغفوة'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('١٥ دقيقة').last);
    await tester.pumpAndSettle();
    expect(h.alarms.options.snoozeMinutes, 15);
    expect(h.alarmClock.config?.snoozeMinutes, 15);
    expect(h.alarmClock.config?.snoozeLabel, 'غفوة ١٥ دقيقة');
    await revealOnPage(tester, find.text('أزرار الصوت أثناء الرنين'));
    await tester.tap(find.text('أزرار الصوت أثناء الرنين'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('إيقاف').last);
    await tester.pumpAndSettle();
    expect(h.alarmClock.config?.volumeKeys, AlarmVolumeKeys.stop);
    await revealOnPage(tester, find.text('الاهتزاز'));
    await tester.tap(find.text('الاهتزاز'));
    await tester.pumpAndSettle();
    expect(h.alarmClock.config?.vibrate, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('when a ringing alarm may not fill the screen, the page says '
      'so and opens the setting', (tester) async {
    final h = await pumpPrayerPage(
      tester,
      home: const PrayerAlarmsPage(),
      alarms: const [PrayerAlarm(id: 'a', anchor: AlarmAnchor.fajr)],
      fillsScreen: false,
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('لا يستطيع المنبه أن يملأ الشاشة'), findsOne);
    await tester.tap(find.text('السماح'));
    await tester.pumpAndSettle();
    expect(h.alarmClock.fillScreenSettingsOpened, 1);
  });

  testWidgets('the phone is told what a snoozed alarm says, in the app\'s '
      'language and digits', (tester) async {
    final h = await pumpPrayerPage(
      tester,
      home: const PrayerAlarmsPage(),
      alarms: const [PrayerAlarm(id: 'a', anchor: AlarmAnchor.fajr)],
    );
    await tester.pumpAndSettle();
    final config = h.alarmClock.config!;
    expect(config.snoozedText, 'مؤجّل — سيرنّ الساعة {time}');
    expect(config.ringNowLabel, 'رنّ الآن');
    expect(config.snoozeStopLabel, 'إلغاء الغفوة');
    expect(config.language, 'ar');
    expect(config.digits, '٠١٢٣٤٥٦٧٨٩');
    expect(config.toMap()['snoozedText'], contains('{time}'));
  });

  testWidgets('on Android an engine with no alarm platform (the media '
      'service\'s) plans nothing, and gives the plugin no copy of the '
      'rings', (tester) async {
    final h = await pumpPrayerPage(
      tester,
      home: const PrayerAlarmsPage(),
      now: DateTime(2026, 10, 8, 3),
      alarms: const [PrayerAlarm(id: 'a', anchor: AlarmAnchor.fajr)],
      alarmClock: false,
    );
    await tester.pumpAndSettle();
    expect(h.alarms.alarms, hasLength(1));
    expect(h.alarmClock.rings, isEmpty);
    expect(
      h.scheduler.once.values.where(
        (notice) => notice.channel == ReminderChannel.alarm,
      ),
      isEmpty,
    );
  });

  group('what a real alarm clock needs from the phone', () {
    const alarm = [PrayerAlarm(id: 'a', anchor: AlarmAnchor.fajr)];

    testWidgets('nothing is asked or said while no alarm is on', (
      tester,
    ) async {
      final h = await pumpPrayerPage(
        tester,
        home: const PrayerAlarmsPage(),
        alarms: const [
          PrayerAlarm(id: 'a', anchor: AlarmAnchor.fajr, enabled: false),
        ],
        exact: false,
      );
      h.alarmClock.notifies = false;
      await tester.pumpAndSettle();
      expect(find.text('السماح بالإشعارات'), findsNothing);
      expect(find.text('السماح بالمنبهات الدقيقة'), findsNothing);
      expect(h.scheduler.permissionRequests, 0);
      expect(h.scheduler.exactRequests, 0);
    });

    testWidgets('notifications off: a card asks, and goes once allowed', (
      tester,
    ) async {
      final h = await pumpPrayerPage(
        tester,
        home: const PrayerAlarmsPage(),
        alarms: alarm,
      );
      h.alarmClock.notifies = false;
      _comeBack(tester);
      await tester.pumpAndSettle();
      expect(find.text('السماح بالإشعارات'), findsOneWidget);
      await tester.tap(find.text('السماح بالإشعارات'));
      await tester.pumpAndSettle();
      expect(find.text('السماح بالإشعارات'), findsNothing);
      expect(h.alarmClock.notificationSettingsOpened, 0);
    });

    testWidgets('notifications refused for good: the button opens the '
        'phone\'s settings, and the card goes when the app comes back '
        'allowed', (tester) async {
      final h = await pumpPrayerPage(
        tester,
        home: const PrayerAlarmsPage(),
        alarms: alarm,
        allowNotifications: false,
      );
      h.alarmClock.notifies = false;
      _comeBack(tester);
      await tester.pumpAndSettle();
      await tester.tap(find.text('السماح بالإشعارات'));
      await tester.pumpAndSettle();
      expect(h.alarmClock.notificationSettingsOpened, 1);
      expect(find.text('السماح بالإشعارات'), findsOneWidget);
      h.alarmClock.notifies = true;
      _comeBack(tester);
      await tester.pumpAndSettle();
      expect(find.text('السماح بالإشعارات'), findsNothing);
    });

    testWidgets('exact alarms off: a card opens the setting and goes once '
        'allowed', (tester) async {
      final h = await pumpPrayerPage(
        tester,
        home: const PrayerAlarmsPage(),
        alarms: alarm,
        exact: false,
      );
      await tester.pumpAndSettle();
      expect(find.text('السماح بالمنبهات الدقيقة'), findsOneWidget);
      // The person allows it in the phone's page the button opens.
      h.scheduler.exactAllowed = true;
      await tester.tap(find.text('السماح بالمنبهات الدقيقة'));
      await tester.pumpAndSettle();
      expect(h.scheduler.exactRequests, 1);
      expect(find.text('السماح بالمنبهات الدقيقة'), findsNothing);
    });

    testWidgets('the cards draw in English, dark, large text, compact', (
      tester,
    ) async {
      await pumpPrayerPage(
        tester,
        home: const PrayerAlarmsPage(),
        alarms: alarm,
        exact: false,
        fillsScreen: false,
        locale: 'en',
        theme: AppTheme.dark,
        textScale: 2,
      ).then((h) async {
        h.alarmClock.notifies = false;
        _comeBack(tester);
      });
      await tester.pumpAndSettle();
      await revealOnPage(tester, find.text('Allow notifications'));
      expect(find.text('Allow notifications'), findsOneWidget);
      await revealOnPage(tester, find.text('Allow exact alarms'));
      expect(find.text('Allow exact alarms'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('the notice before an alarm, and the switch of each alarm', () {
    const fajr = PrayerAlarm(id: 'a', anchor: AlarmAnchor.fajr);

    testWidgets('each ring carries a quiet notice an hour before it, '
        'in the app\'s words and digits', (tester) async {
      final h = await pumpPrayerPage(
        tester,
        home: const PrayerAlarmsPage(),
        alarms: const [fajr],
      );
      await tester.pumpAndSettle();
      final ring = h.alarmClock.rings.first;
      expect(ring.noticeAt, ring.at.subtract(const Duration(hours: 1)));
      expect(ring.noticeBody, startsWith('منبه الفجر الساعة '));
      expect(h.alarmClock.config?.noticeTitle, 'منبه قادم');
      expect(h.alarmClock.config?.skipLabel, 'إيقاف المنبه اليوم');
      expect(h.alarmClock.config?.dismissLabel, 'إخفاء الإشعار');
    });

    testWidgets('an alarm that rings sooner than the lead is told at once '
        'with what is left', (tester) async {
      final h = await pumpPrayerPage(
        tester,
        home: const PrayerAlarmsPage(),
        alarms: const [
          PrayerAlarm(id: 'a', anchor: AlarmAnchor.dhuhr, hours: 2, minutes: 0),
        ],
      );
      h.alarms.options = const PrayerAlarmOptions(upcomingMinutes: 120);
      await tester.pumpAndSettle();
      await h.alarms.saveOptions(h.alarms.options);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(PrayerAlarmsPage)),
      );
      await container.read(prayerAlarmsProvider.notifier).reschedule();
      final ring = h.alarmClock.rings.first;
      expect(ring.noticeAt!.isBefore(DateTime(2026, 10, 8, 9)), isTrue);
      expect(ring.noticeBody, startsWith('منبه الظهر الساعة '));
    });

    for (final (name, locale, theme, scale, size) in [
      ('Arabic, compact', 'ar', AppTheme.light, 1.0, const Size(360, 640)),
      (
        'English, dark, large text',
        'en',
        AppTheme.dark,
        2.0,
        const Size(390, 844),
      ),
      ('Arabic, medium', 'ar', AppTheme.dark, 1.0, const Size(700, 900)),
      ('English, expanded', 'en', AppTheme.light, 1.0, const Size(1200, 900)),
    ]) {
      testWidgets('the setting changes the lead and the notice follows, in '
          '$name', (tester) async {
        final h = await pumpPrayerPage(
          tester,
          home: const PrayerAlarmsPage(),
          locale: locale,
          theme: theme,
          textScale: scale,
          size: size,
          alarms: const [fajr],
        );
        await tester.pumpAndSettle();
        final label = locale == 'ar'
            ? 'إشعار قبل المنبه'
            : 'Notice before an alarm';
        await revealOnPage(tester, find.text(label));
        expect(h.alarms.options.upcomingMinutes, 60);
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
        await tester.tap(find.text(locale == 'ar' ? 'بدون' : 'Off').last);
        await tester.pumpAndSettle();
        expect(h.alarms.options.upcomingMinutes, 0);
        expect(h.alarmClock.rings.first.noticeAt, isNull);
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
        await tester.tap(find.text(locale == 'ar' ? 'ساعة' : '1 hour').last);
        await tester.pumpAndSettle();
        expect(h.alarms.options.upcomingMinutes, 60);
        final ring = h.alarmClock.rings.first;
        expect(ring.noticeAt, ring.at.subtract(const Duration(hours: 1)));
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('a ring dismissed from its notice is said on its row, and '
        'can be turned back on', (tester) async {
      final h = await pumpPrayerPage(
        tester,
        home: const PrayerAlarmsPage(),
        alarms: const [fajr],
      );
      await tester.pumpAndSettle();
      final first = h.alarmClock.rings.first;
      expect(find.textContaining('أُوقف'), findsNothing);
      // Pressed in the shade, with the app behind it.
      h.alarmClock.skippedRings[first.key] = first.at;
      _comeBack(tester);
      await tester.pumpAndSettle();
      expect(find.textContaining('أُوقف'), findsOneWidget);
      expect(find.textContaining('يرن بعد ذلك'), findsOneWidget);
      await tester.tap(find.text('إعادة تشغيله'));
      await tester.pumpAndSettle();
      expect(h.alarmClock.skippedRings, isEmpty);
      expect(find.textContaining('أُوقف'), findsNothing);
      expect(h.alarmClock.rings.first.key, first.key);
    });

    testWidgets('switching off asks: the next ring only leaves it on, and '
        'closing the question changes nothing', (tester) async {
      final h = await pumpPrayerPage(
        tester,
        home: const PrayerAlarmsPage(),
        alarms: const [fajr],
      );
      await tester.pumpAndSettle();
      final first = h.alarmClock.rings.first;

      await tester.tap(find.byType(Switch).first);
      await tester.pumpAndSettle();
      expect(find.text('المرة القادمة فقط'), findsOneWidget);
      expect(find.textContaining('لن يرن '), findsOneWidget);
      Navigator.of(tester.element(find.text('المرة القادمة فقط'))).pop();
      await tester.pumpAndSettle();
      expect(h.alarms.alarms.single.enabled, isTrue);
      expect(h.alarmClock.rings.first.key, first.key);

      await _switchOff(tester, off: AlarmOff.once);
      expect(h.alarms.alarms.single.enabled, isTrue);
      expect(h.alarmClock.rings.any((ring) => ring.key == first.key), isFalse);
      expect(find.textContaining('أُوقف'), findsOneWidget);
      await tester.tap(find.text('إعادة تشغيله'));
      await tester.pumpAndSettle();
      expect(h.alarmClock.rings.first.key, first.key);
    });

    testWidgets('switching an alarm off and on again, or deleting it, '
        'forgets what was dismissed', (tester) async {
      final h = await pumpPrayerPage(
        tester,
        home: const PrayerAlarmsPage(),
        alarms: const [fajr],
      );
      await tester.pumpAndSettle();
      final first = h.alarmClock.rings.first;
      h.alarmClock.skippedRings[first.key] = first.at;
      await _switchOff(tester);
      await tester.tap(find.byType(Switch).first);
      await tester.pumpAndSettle();
      expect(h.alarmClock.skippedRings, isEmpty);
      h.alarmClock.skippedRings[first.key] = first.at;
      final container = ProviderScope.containerOf(
        tester.element(find.byType(PrayerAlarmsPage)),
      );
      await container.read(prayerAlarmsProvider.notifier).remove('a');
      await tester.pumpAndSettle();
      expect(h.alarmClock.skippedRings, isEmpty);
    });

    testWidgets('a switched-off alarm hands nothing over and shows no next '
        'ring; switched on again it is planned at once', (tester) async {
      final h = await pumpPrayerPage(
        tester,
        home: const PrayerAlarmsPage(),
        alarms: const [
          fajr,
          PrayerAlarm(id: 'b', anchor: AlarmAnchor.isha),
        ],
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('يرن بعد ذلك'), findsNWidgets(2));
      final before = h.alarmClock.rings.length;
      await _switchOff(tester);
      expect(h.alarms.alarms.first.enabled, isFalse);
      expect(h.alarms.alarms.last.enabled, isTrue);
      expect(find.textContaining('يرن بعد ذلك'), findsOneWidget);
      expect(h.alarmClock.rings.length, lessThan(before));
      expect(
        h.alarmClock.rings.every((ring) => ring.key.contains('alarm:b:')),
        isTrue,
      );
      // Off with its sole sibling off too: nothing at all.
      await _switchOff(tester, at: 1);
      expect(h.alarmClock.rings, isEmpty);
      expect(find.textContaining('يرن بعد ذلك'), findsNothing);
      await tester.tap(find.byType(Switch).first);
      await tester.pumpAndSettle();
      expect(h.alarms.alarms.first.enabled, isTrue);
      expect(h.alarmClock.rings, isNotEmpty);
      expect(find.textContaining('يرن بعد ذلك'), findsOneWidget);
    });

    testWidgets('an alarm with no weekday chosen can be switched off and '
        'on', (tester) async {
      final h = await pumpPrayerPage(
        tester,
        home: const PrayerAlarmsPage(),
        now: DateTime(2026, 10, 8, 3),
        alarms: const [fajr],
      );
      await tester.pumpAndSettle();
      expect(fajr.weekdays, isEmpty);
      await _switchOff(tester);
      expect(h.alarmClock.rings, isEmpty);
      await tester.tap(find.byType(Switch).first);
      await tester.pumpAndSettle();
      expect(h.alarmClock.rings, hasLength(30));
    });
  });

  group('on iPhone', () {
    testWidgets('iOS 26 rings them as its alarm clock: the takbir or its '
        'own sound, only the snooze to set, and asked once tapped', (
      tester,
    ) async {
      final h = await pumpPrayerPage(tester, home: const PrayerAlarmsPage());
      expect(find.textContaining('قبل iOS 26'), findsNothing);
      await tester.tap(find.text('إضافة منبه'));
      await tester.pumpAndSettle();
      await revealOnPage(tester, find.text('التكبير (الافتراضي)'));
      await tester.tap(find.text('التكبير (الافتراضي)'));
      await tester.pumpAndSettle();
      // iOS lets no app use the phone's own sounds.
      expect(find.text('اختيار من نغمات الهاتف'), findsNothing);
      await tester.tap(find.text('نغمة المنبه في الهاتف').last);
      await tester.pumpAndSettle();
      // Its default sound is heard only when the alarm rings.
      expect(find.text('استماع'), findsNothing);
      expect(h.alarmClock.permissionAsked, 0);
      await revealOnPage(tester, find.text('حفظ المنبه'));
      await tester.tap(find.text('حفظ المنبه'));
      await tester.pumpAndSettle();
      expect(h.alarmClock.permissionAsked, 1);
      expect(h.alarmClock.rings, isNotEmpty);
      expect(h.alarmClock.rings.first.tone, AlarmTone.phoneDefault);
      await revealOnPage(tester, find.text('مدة الغفوة'));
      expect(find.text('أزرار الصوت أثناء الرنين'), findsNothing);
      expect(find.text('الاهتزاز'), findsNothing);
      expect(tester.takeException(), isNull);
    }, variant: _iPhone);

    testWidgets('the next alarms get a quiet notice through the planner, '
        'none while an alarm is off', (tester) async {
      final h = await pumpPrayerPage(
        tester,
        home: const PrayerAlarmsPage(),
        alarms: const [PrayerAlarm(id: 'a', anchor: AlarmAnchor.fajr)],
      );
      await tester.pumpAndSettle();
      final rings = h.alarmClock.rings;
      expect(rings.first.noticeAt, isNull, reason: 'iOS shows it as a notice');
      final notices = {
        for (final entry in h.scheduler.once.entries)
          if (entry.key >= PrayerAlarmPlan.firstNoticeId)
            entry.key: entry.value,
      };
      expect(notices, hasLength(PrayerAlarmsNotifier.upcomingLimit));
      final first = notices.entries.first.value;
      expect(first.at, rings.first.at.subtract(const Duration(hours: 1)));
      expect(ReminderPayload.isUpcomingAlarm(first.payload), isTrue);
      expect(first.silent, isTrue);
      expect(first.channel, ReminderChannel.alarm);
      expect(first.title, 'منبه قادم');
      expect(first.body, startsWith('منبه الفجر الساعة '));
      await _switchOff(tester);
      expect(h.scheduler.once.keys.any(PrayerAlarmPlan.owns), isFalse);
    }, variant: _iPhone);

    testWidgets('the notice\'s button takes that one ring out, and the row '
        'turns it back on', (tester) async {
      final h = await pumpPrayerPage(
        tester,
        home: const PrayerAlarmsPage(),
        alarms: const [PrayerAlarm(id: 'a', anchor: AlarmAnchor.fajr)],
      );
      await tester.pumpAndSettle();
      final first = h.alarmClock.rings.first;
      final second = h.alarmClock.rings[1];
      final container = ProviderScope.containerOf(
        tester.element(find.byType(PrayerAlarmsPage)),
      );
      await container
          .read(prayerAlarmsProvider.notifier)
          .skip(first.key, first.at);
      await tester.pumpAndSettle();
      expect(h.alarmClock.rings.first.key, second.key);
      expect(h.alarms.dismissed.keys, [first.key]);
      expect(
        h.scheduler.once.values.map((notice) => notice.payload),
        isNot(contains(ReminderPayload.upcomingAlarm(first.key, first.at))),
      );
      await tester.tap(find.text('إعادة تشغيله'));
      await tester.pumpAndSettle();
      expect(h.alarmClock.rings.first.key, first.key);
      expect(h.alarms.dismissed, isEmpty);
    }, variant: _iPhone);

    testWidgets('a ring already inside the hour is told about at once, and '
        'only once', (tester) async {
      var now = DateTime(2026, 10, 8, 11);
      final h = await pumpPrayerPage(
        tester,
        home: const PrayerAlarmsPage(),
        now: now,
        alarms: const [
          // Dhuhr in Cairo is just before one: ten minutes from eleven.
          PrayerAlarm(id: 'a', anchor: AlarmAnchor.dhuhr, hours: 1),
        ],
      );
      await tester.pumpAndSettle();
      final ring = h.alarmClock.rings.first;
      expect(ring.at.difference(now), lessThan(const Duration(hours: 1)));
      int count() => h.scheduler.once.values
          .where(
            (notice) =>
                notice.payload ==
                ReminderPayload.upcomingAlarm(ring.key, ring.at),
          )
          .length;
      expect(count(), 1);
      final at = h.alarms.notices[ring.key]!.at;
      expect(at, now.add(const Duration(seconds: 5)));
      final container = ProviderScope.containerOf(
        tester.element(find.byType(PrayerAlarmsPage)),
      );
      await container.read(prayerAlarmsProvider.notifier).reschedule();
      expect(count(), 1);
      expect(h.alarms.notices[ring.key]!.at, at);
    }, variant: _iPhone);

    testWidgets('a refused alarm clock is said, and opens the settings', (
      tester,
    ) async {
      final h = await pumpPrayerPage(
        tester,
        home: const PrayerAlarmsPage(),
        alarms: const [PrayerAlarm(id: 'a', anchor: AlarmAnchor.fajr)],
        fillsScreen: false,
      );
      await tester.pumpAndSettle();
      // Said in a dialog too, with the way to put it right.
      expect(find.byType(AppPrompt), findsOneWidget);
      await tester.tap(find.text('لاحقًا'));
      await tester.pumpAndSettle();
      expect(find.textContaining('لا يُسمح للتطبيق بضبط المنبهات'), findsOne);
      await tester.tap(find.text('السماح'));
      await tester.pumpAndSettle();
      expect(h.alarmClock.fillScreenSettingsOpened, 1);
    }, variant: _iPhone);

    testWidgets('before iOS 26 they come as notices, with no sound or '
        'settings to choose', (tester) async {
      final h = await pumpPrayerPage(
        tester,
        home: const PrayerAlarmsPage(),
        alarmClock: false,
      );
      expect(find.textContaining('قبل iOS 26'), findsOneWidget);
      expect(find.text('مدة الغفوة'), findsNothing);
      await tester.tap(find.text('إضافة منبه'));
      await tester.pumpAndSettle();
      expect(find.text('التكبير (الافتراضي)'), findsNothing);
      await revealOnPage(tester, find.text('حفظ المنبه'));
      await tester.tap(find.text('حفظ المنبه'));
      await tester.pumpAndSettle();
      expect(h.alarms.alarms, hasLength(1));
      expect(h.alarmClock.rings, isEmpty);
      expect(tester.takeException(), isNull);
    }, variant: _iPhone);
  });
}

/// iOS, where the page offers only what iOS lets the app choose.
final _iPhone = TargetPlatformVariant.only(TargetPlatform.iOS);

/// The app goes away and comes back, as when the person visits the phone's
/// settings.
void _comeBack(WidgetTester tester) {
  for (final state in [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]) {
    tester.binding.handleAppLifecycleStateChanged(state);
  }
}
