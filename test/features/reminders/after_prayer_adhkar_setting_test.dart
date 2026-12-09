import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/features/prayer/domain/prayer_alerts.dart';
import 'package:mre_quran/features/prayer/domain/prayer_times.dart';
import 'package:mre_quran/features/reminders/presentation/after_prayer_adhkar_setting.dart';
import 'package:mre_quran/l10n/generated/app_localizations.dart';

Future<void> _pump(
  WidgetTester tester, {
  String locale = 'ar',
  int? afterMinutes,
  PrayerSettings settings = const PrayerSettings(),
  Size size = const Size(390, 844),
  double textScale = 1,
  Brightness brightness = Brightness.light,
  ValueChanged<int?>? onChanged,
  DateTime? today,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      locale: Locale(locale),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: ThemeData(brightness: brightness),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: Scaffold(
        body: SingleChildScrollView(
          child: AfterPrayerAdhkarSetting(
            afterMinutes: afterMinutes,
            settings: settings,
            digits: (n) => '$n',
            onChanged: onChanged ?? (_) {},
            today: today ?? DateTime(2026, 10, 8),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Arabic: says after the iqama and the prayer, with the minutes', (
    tester,
  ) async {
    await _pump(tester);
    expect(find.text('بعد الإقامة والصلاة تقريبًا'), findsOneWidget);
    expect(find.text('بعد الأذان بنحو 26 دقيقة'), findsOneWidget);
    expect(find.text('بعد الأذان بنحو 17 دقيقة'), findsOneWidget);
    expect(find.textContaining('اختر عددًا من الدقائق'), findsOneWidget);
  });

  testWidgets('English: the same words and the iqama the person set', (
    tester,
  ) async {
    await _pump(
      tester,
      locale: 'en',
      settings: const PrayerSettings(
        iqamaReminder: true,
        iqamaMinutes: {DailyPrayer.fajr: 30},
      ),
    );
    expect(find.text('After the iqama and the prayer, about'), findsOneWidget);
    expect(find.text('About 36 minutes after the adhan'), findsOneWidget);
  });

  testWidgets('Friday shows the Friday prayer\'s 35 minutes', (tester) async {
    await _pump(tester, locale: 'en', today: DateTime(2026, 10, 9));
    expect(find.text('About 35 minutes after the adhan'), findsOneWidget);
    expect(find.text("Jumu'ah"), findsOneWidget);
  });

  testWidgets('a delay the person chose shows no estimate and can go back', (
    tester,
  ) async {
    int? changed = -1;
    await _pump(
      tester,
      locale: 'en',
      afterMinutes: 20,
      onChanged: (v) => changed = v,
    );
    expect(find.textContaining('About'), findsNothing);
    expect(find.text('20 minutes'), findsOneWidget);
    await tester.tap(find.text('20 minutes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('After the iqama and the prayer, about'));
    await tester.pumpAndSettle();
    expect(changed, isNull);
  });

  testWidgets('choosing a number of minutes is reported', (tester) async {
    int? changed;
    await _pump(tester, locale: 'en', onChanged: (v) => changed = v);
    await tester.tap(find.text('After the iqama and the prayer, about'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('45 minutes'));
    await tester.pumpAndSettle();
    expect(changed, 45);
  });

  for (final (name, size, scale, brightness) in [
    ('compact large text', const Size(320, 640), 2.0, Brightness.light),
    ('medium dark', const Size(700, 900), 1.0, Brightness.dark),
    ('expanded', const Size(1200, 800), 1.0, Brightness.light),
  ]) {
    for (final locale in ['ar', 'en']) {
      testWidgets('fits without overflow: $name, $locale', (tester) async {
        await _pump(
          tester,
          locale: locale,
          size: size,
          textScale: scale,
          brightness: brightness,
        );
        expect(tester.takeException(), isNull);
      });
    }
  }
}
