import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/core/l10n/l10n.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/core/theme/app_tokens.dart';
import 'package:mre_quran/core/widgets/app_inert.dart';
import 'package:mre_quran/core/widgets/app_shimmer.dart';
import 'package:mre_quran/features/bookmarks/application/bookmarks_provider.dart';
import 'package:mre_quran/features/quran_index/application/quran_metadata_provider.dart';
import 'package:mre_quran/features/quran_index/domain/quran_metadata.dart';
import 'package:mre_quran/features/quran_index/presentation/index_tiles.dart';
import 'package:mre_quran/features/quran_index/presentation/quran_index_page.dart';
import 'package:mre_quran/features/quran_text/application/quran_text_providers.dart';
import 'package:mre_quran/features/settings/application/settings_provider.dart';
import 'package:mre_quran/features/settings/domain/app_settings.dart';
import 'package:mre_quran/l10n/generated/app_localizations.dart';

import '../../helpers/fake_quran_metadata_source.dart';
import '../../helpers/fake_quran_text_source.dart';
import '../../helpers/memory_bookmarks_repository.dart';
import '../../helpers/memory_settings_repository.dart';

/// The bundled index, read only when the test opens [gate].
class _SlowMetadata extends FakeQuranMetadataSource {
  final Completer<void> gate = Completer<void>();

  @override
  Future<QuranMetadata> load() async {
    await gate.future;
    return super.load();
  }
}

Future<_SlowMetadata> _pump(
  WidgetTester tester, {
  String locale = 'ar',
  ThemeData? theme,
  double textScale = 1,
  double width = 390,
  ScrollController? sheetScroll,
}) async {
  tester.view.physicalSize = Size(width, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final metadata = _SlowMetadata();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        quranMetadataSourceProvider.overrideWithValue(metadata),
        quranTextSourceProvider.overrideWithValue(FakeQuranTextSource()),
        bookmarksRepositoryProvider.overrideWithValue(
          MemoryBookmarksRepository(),
        ),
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
        home: sheetScroll == null
            ? const QuranIndexPage()
            : Scaffold(body: QuranIndexPage(sheetScroll: sheetScroll)),
      ),
    ),
  );
  await tester.pump();
  return metadata;
}

AppInert _header(WidgetTester tester) =>
    tester.widget<AppInert>(find.byType(AppInert));

void main() {
  testWidgets('the tabs and the search are drawn at once, inert, and come '
      'alive where they stand', (tester) async {
    final metadata = await _pump(tester);
    expect(find.byType(AppShimmer), findsNothing);
    expect(find.text('السور'), findsOneWidget);
    expect(find.text('ابحث بالاسم أو الرقم'), findsOneWidget);
    expect(find.byType(SurahTile), findsNothing);
    expect(_header(tester).inert, isTrue);
    final tabs = tester.getRect(find.text('السور'));

    // A tap on a tab while it waits does nothing.
    await tester.tap(find.text('الأجزاء'), warnIfMissed: false);
    await tester.pump(AppTokens.loaderDelay);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);

    metadata.gate.complete();
    await tester.pumpAndSettle();
    expect(_header(tester).inert, isFalse);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(find.byType(SurahTile), findsWidgets);
    expect(tester.getRect(find.text('السور')), tabs);
  });

  for (final (name, locale, theme, scale, width) in [
    ('English', 'en', null, 1.0, 390.0),
    ('dark', 'ar', AppTheme.dark, 1.0, 390.0),
    ('large text', 'ar', null, 2.0, 390.0),
    ('expanded', 'ar', null, 1.0, 1000.0),
  ]) {
    testWidgets('while it loads it lays out: $name', (tester) async {
      final metadata = await _pump(
        tester,
        locale: locale,
        theme: theme,
        textScale: scale,
        width: width,
      );
      expect(tester.takeException(), isNull);
      expect(_header(tester).inert, isTrue);
      metadata.gate.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(_header(tester).inert, isFalse);
    });
  }

  testWidgets('in the reader\'s sheet, which has no bar, the empty lists say '
      'they are loading after a moment, and the lists replace it', (
    tester,
  ) async {
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    final metadata = await _pump(tester, sheetScroll: scroll);
    expect(_header(tester).inert, isTrue);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    await tester.pump(AppTokens.loaderDelay);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    metadata.gate.complete();
    await tester.pumpAndSettle();
    expect(_header(tester).inert, isFalse);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
