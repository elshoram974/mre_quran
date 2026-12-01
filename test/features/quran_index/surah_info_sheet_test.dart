import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/core/l10n/l10n.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/features/quran_index/application/quran_metadata_provider.dart';
import 'package:mre_quran/features/quran_index/presentation/surah_info_sheet.dart';
import 'package:mre_quran/features/quran_text/application/asbab_provider.dart';
import 'package:mre_quran/features/quran_text/domain/asbab.dart';
import 'package:mre_quran/l10n/generated/app_localizations.dart';

import '../../helpers/fake_quran_metadata_source.dart';

Future<void> _pump(
  WidgetTester tester, {
  Locale locale = const Locale('ar'),
  ThemeData? theme,
  double width = 390,
  double textScale = 1,
}) async {
  tester.view.physicalSize = Size(width, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final container = ProviderContainer(
    overrides: [
      quranMetadataSourceProvider.overrideWithValue(FakeQuranMetadataSource()),
      asbabProvider.overrideWith(
        (ref) async => Asbab(version: 'v', texts: const [], index: const {}),
      ),
    ],
  );
  addTearDown(container.dispose);
  final metadata = await container.read(quranMetadataProvider.future);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: theme ?? AppTheme.light,
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: appLocalizationsDelegates,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: Scaffold(
          body: SingleChildScrollView(
            child: SurahInfo(
              metadata: metadata,
              surah: metadata.surah(2),
              digits: (number) => '$number',
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the facts stand in two groups, each under its heading', (
    tester,
  ) async {
    await _pump(tester);
    double top(String text) => tester.getTopLeft(find.text(text)).dy;
    // In the Mushaf: its place, ayahs, pages and juz.
    expect(top('في المصحف'), lessThan(top('ترتيبها في المصحف')));
    expect(top('الجزء'), lessThan(top('نزولها')));
    // Its revelation: where, when, and what came before and after.
    expect(top('نزولها'), lessThan(top('مكان النزول')));
    expect(top('مكان النزول'), lessThan(top('ترتيبها في النزول')));
    expect(top('ترتيبها في النزول'), lessThan(top('نزلت بعد')));
    expect(tester.takeException(), isNull);
  });

  for (final (name, locale, theme, width, scale) in [
    ('English, compact', const Locale('en'), AppTheme.light, 390.0, 1.0),
    ('Arabic, dark, medium', const Locale('ar'), AppTheme.dark, 700.0, 1.0),
    (
      'Arabic, text at 2, compact',
      const Locale('ar'),
      AppTheme.light,
      390.0,
      2.0,
    ),
    (
      'English, dark, text at 2, expanded',
      const Locale('en'),
      AppTheme.dark,
      1000.0,
      2.0,
    ),
  ]) {
    testWidgets('lays out without error: $name', (tester) async {
      await _pump(
        tester,
        locale: locale,
        theme: theme,
        width: width,
        textScale: scale,
      );
      expect(
        find.text(locale.languageCode == 'en' ? 'In the Mushaf' : 'في المصحف'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
