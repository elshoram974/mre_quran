import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/core/l10n/l10n.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/core/theme/app_tokens.dart';
import 'package:mre_quran/core/widgets/app_shimmer.dart';
import 'package:mre_quran/features/quran_text/application/quran_search_results.dart';
import 'package:mre_quran/features/quran_text/application/quran_text_providers.dart';
import 'package:mre_quran/features/quran_text/domain/quran_search.dart';
import 'package:mre_quran/features/quran_text/presentation/quran_search_page.dart';
import 'package:mre_quran/features/settings/application/settings_provider.dart';
import 'package:mre_quran/features/settings/domain/app_settings.dart';
import 'package:mre_quran/l10n/generated/app_localizations.dart';

import '../../helpers/memory_settings_repository.dart';

/// Pumps the search page over an index that is still being built.
Future<void> _pump(
  WidgetTester tester, {
  String locale = 'ar',
  ThemeData? theme,
  double textScale = 1,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final building = Completer<QuranSearch>();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        quranSearchProvider.overrideWith((ref) => building.future),
        settingsRepositoryProvider.overrideWithValue(
          MemorySettingsRepository()
            ..settings = AppSettings(localeCode: locale),
        ),
      ],
      child: MaterialApp(
        theme: theme ?? AppTheme.light,
        locale: Locale(locale),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: appLocalizationsDelegates,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: const QuranSearchPage(),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  for (final (name, locale, theme, scale, prompt) in [
    ('Arabic', 'ar', null, 1.0, 'ابحث عن سورة أو آية أو كلمات'),
    ('English, dark, large text', 'en', AppTheme.dark, 2.0, null),
  ]) {
    testWidgets('while the index is built the prompt shows, not a skeleton: '
        '$name', (tester) async {
      await _pump(tester, locale: locale, theme: theme, textScale: scale);
      await tester.pump(AppTokens.loaderDelay);
      expect(find.byType(AppShimmer), findsNothing);
      expect(find.byType(TextField), findsOneWidget);
      expect(find.byIcon(Icons.manage_search), findsOneWidget);
      if (prompt != null) expect(find.text(prompt), findsOneWidget);
      // The bar says the index is still being built.
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a query typed while the index is built waits under the '
      'shimmer, only after a moment', (tester) async {
    await _pump(tester);
    await tester.enterText(find.byType(TextField), 'الرحمن');
    await tester.pump(searchPause);
    expect(find.byIcon(Icons.manage_search), findsNothing);
    expect(find.byType(AppShimmer), findsNothing);
    await tester.pump(AppTokens.loaderDelay);
    expect(find.byType(AppShimmer), findsOneWidget);
  });
}
