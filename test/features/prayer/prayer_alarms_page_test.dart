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
    await tester.tap(find.byType(Switch));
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
}
