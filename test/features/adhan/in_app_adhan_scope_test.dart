import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/features/adhan/application/in_app_adhan.dart';
import 'package:mre_quran/features/adhan/presentation/in_app_adhan_scope.dart';
import 'package:mre_quran/l10n/generated/app_localizations.dart';

/// The in-app adhan, playing or not, that counts the stops.
class _Adhan extends InAppAdhan {
  _Adhan({required this.playing});

  final bool playing;
  int stops = 0;

  @override
  InAppAdhanState build() => InAppAdhanState(playing: playing);

  @override
  Future<void> stop() async {
    stops++;
    state = const InAppAdhanState();
  }
}

Future<_Adhan> _pump(
  WidgetTester tester, {
  bool playing = true,
  String locale = 'ar',
  Size size = const Size(390, 844),
  double textScale = 1,
  ThemeData? theme,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final adhan = _Adhan(playing: playing);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [inAppAdhanProvider.overrideWith(() => adhan)],
      child: MaterialApp(
        locale: Locale(locale),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: theme ?? AppTheme.light,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: InAppAdhanScope(child: child!),
        ),
        home: const Scaffold(body: Center(child: Text('page'))),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return adhan;
}

void main() {
  testWidgets('nothing shows while the adhan is not playing, and the page '
      'is there', (tester) async {
    await _pump(tester, playing: false);
    expect(find.text('page'), findsOneWidget);
    expect(find.text('الأذان يُرفع الآن'), findsNothing);
  });

  testWidgets('while it plays, a card says so and stops it with a tap', (
    tester,
  ) async {
    final adhan = await _pump(tester);
    expect(find.text('page'), findsOneWidget);
    expect(find.text('الأذان يُرفع الآن'), findsOneWidget);
    expect(find.text('اضغط هنا لإيقافه'), findsOneWidget);
    await tester.tap(find.text('الأذان يُرفع الآن'));
    await tester.pumpAndSettle();
    expect(adhan.stops, 1);
    expect(find.text('الأذان يُرفع الآن'), findsNothing);
  });

  testWidgets('the page keeps its state when the card comes and goes', (
    tester,
  ) async {
    final adhan = await _pump(tester);
    final before = tester.element(find.text('page'));
    await tester.tap(find.text('الأذان يُرفع الآن'));
    await tester.pumpAndSettle();
    expect(adhan.stops, 1);
    expect(tester.element(find.text('page')), same(before));
  });

  testWidgets('in English, and in the dark', (tester) async {
    await _pump(tester, locale: 'en', theme: AppTheme.dark);
    expect(find.text('The adhan is playing'), findsOneWidget);
    expect(find.text('Tap here to stop it'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final (name, size, scale) in [
    ('compact, large text', const Size(320, 640), 2.0),
    ('medium', const Size(700, 900), 1.0),
    ('expanded', const Size(1100, 800), 1.0),
  ]) {
    testWidgets('fits when $name', (tester) async {
      await _pump(tester, size: size, textScale: scale);
      expect(find.text('الأذان يُرفع الآن'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
