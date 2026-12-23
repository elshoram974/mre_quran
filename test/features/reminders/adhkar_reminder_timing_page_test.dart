import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/app/router.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/features/adhkar/domain/reminder_setting.dart';
import 'package:mre_quran/features/prayer/domain/prayer_times.dart';

import '../../helpers/adhkar_app.dart';
import '../../helpers/adhkar_fixtures.dart';

MemoryRemindersRepository _allOnByDefault() => MemoryRemindersRepository()
  ..saved = {
    for (final id in ['morning', 'evening', 'sleep'])
      id: const ReminderSetting(enabled: true, minutes: 0, usesDefault: true),
  };

void main() {
  testWidgets('Arabic: each reminder says when it comes, and that it is the '
      'default', (tester) async {
    await pumpAdhkarApp(
      tester,
      at: AppRoute.reminders.path,
      catalog: fixtureCatalogWithSleep(),
      reminders: _allOnByDefault(),
    );
    expect(find.textContaining('بعد الفجر بـ ٣٠ دقيقة'), findsOneWidget);
    expect(find.textContaining('بعد العصر بـ ٣٠ دقيقة'), findsOneWidget);
    expect(find.textContaining('بعد العشاء بـ ٦٠ دقيقة'), findsOneWidget);
    expect(find.textContaining('الافتراضي'), findsNWidgets(3));
    expect(find.textContaining('بعد المغرب'), findsNothing);
  });

  testWidgets('English: the same, written the English way', (tester) async {
    await pumpAdhkarApp(
      tester,
      at: AppRoute.reminders.path,
      locale: 'en',
      catalog: fixtureCatalogWithSleep(),
      reminders: _allOnByDefault(),
    );
    // The digits are the app's own, Arabic-Indic here by default.
    expect(find.textContaining('٣٠ minutes after Fajr'), findsOneWidget);
    expect(find.textContaining('٣٠ minutes after Asr'), findsOneWidget);
    expect(find.textContaining('٦٠ minutes after Isha'), findsOneWidget);
    expect(find.textContaining('default'), findsNWidgets(3));
  });

  testWidgets('a reminder the person set is not called the default', (
    tester,
  ) async {
    await pumpAdhkarApp(
      tester,
      at: AppRoute.reminders.path,
      locale: 'en',
      catalog: fixtureCatalogWithSleep(),
      reminders: MemoryRemindersRepository()
        ..saved = {
          'morning': const ReminderSetting(
            enabled: true,
            minutes: 0,
            prayer: DailyPrayer.dhuhr,
            offset: -15,
          ),
          'evening': const ReminderSetting(enabled: true, minutes: 18 * 60),
        },
    );
    expect(find.text('١٥ minutes before Dhuhr'), findsOneWidget);
    expect(find.textContaining('٦:٠٠'), findsWidgets);
    // Only sleep, which the person never set, is the default.
    expect(find.textContaining('default'), findsOneWidget);
    expect(find.textContaining('minutes after Isha · default'), findsOneWidget);
  });

  testWidgets('a reminder can be switched to a fixed time and back', (
    tester,
  ) async {
    final repo = _allOnByDefault();
    await pumpAdhkarApp(
      tester,
      at: AppRoute.reminders.path,
      locale: 'en',
      catalog: fixtureCatalogWithSleep(),
      reminders: repo,
    );
    await tapVisible(tester, find.textContaining('minutes after Fajr'));
    await tester.pumpAndSettle();
    final mode = find.text('Tied to a prayer').first;
    await tester.ensureVisible(mode);
    await tester.tap(mode);
    await tester.pumpAndSettle();
    await tester.tap(find.text('At a fixed time').last);
    await tester.pumpAndSettle();

    final morning = repo.saved['morning']!;
    expect(morning.prayer, isNull);
    expect(morning.usesDefault, isFalse);
    expect(morning.minutes, 330);
    expect(find.text('٥:٣٠ AM'), findsWidgets);
    // The others stay folded.
    expect(find.text('Tied to a prayer'), findsNothing);
  });

  for (final (name, size, scale, locale, theme) in [
    ('compact, large text', const Size(320, 640), 2.0, 'ar', null),
    ('English, dark', const Size(390, 844), 1.0, 'en', AppTheme.dark),
    ('expanded', const Size(1100, 800), 1.0, 'ar', null),
  ]) {
    testWidgets('the timing choices fit: $name', (tester) async {
      await pumpAdhkarApp(
        tester,
        at: AppRoute.reminders.path,
        size: size,
        textScale: scale,
        locale: locale,
        theme: theme,
        catalog: fixtureCatalogWithSleep(),
        reminders: _allOnByDefault(),
      );
      expect(tester.takeException(), isNull);
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -400));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
