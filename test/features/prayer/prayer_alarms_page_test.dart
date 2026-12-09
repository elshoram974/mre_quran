import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/features/prayer/domain/prayer_alarm.dart';
import 'package:mre_quran/features/prayer/presentation/prayer_alarms_page.dart';

import '../../helpers/prayer_pages.dart';

void main() {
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
    // The alarm's switch, above the alarm settings' vibration switch.
    await tester.tap(find.byType(Switch).first);
    await tester.pumpAndSettle();
    expect(h.alarms.alarms.single.enabled, isFalse);
    expect(h.alarmClock.rings, isEmpty);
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
    h.alarmClock.picked = const AlarmTone(
      source: AlarmToneSource.phone,
      uri: 'content://media/internal/audio/media/7',
      name: 'Dawn',
    );
    await tester.tap(find.text('التكبير (الافتراضي)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('اختيار من نغمات الهاتف').last);
    await tester.pumpAndSettle();
    // Choosing stopped the sound being heard.
    expect(h.alarmClock.previewing, isNull);
    expect(find.text('Dawn'), findsOneWidget);
    await revealOnPage(tester, find.text('حفظ المنبه'));
    await tester.tap(find.text('حفظ المنبه'));
    await tester.pumpAndSettle();
    expect(h.alarms.alarms.single.tone, h.alarmClock.picked);
    expect(h.alarmClock.rings.first.tone, h.alarmClock.picked);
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
