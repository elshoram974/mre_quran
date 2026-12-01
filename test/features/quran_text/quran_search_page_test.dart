import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mre_quran/core/l10n/l10n.dart';
import 'package:mre_quran/core/search/search_query.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/core/theme/app_tokens.dart';
import 'package:mre_quran/core/widgets/app_shimmer.dart';
import 'package:mre_quran/features/quran_index/application/quran_metadata_provider.dart';
import 'package:mre_quran/features/quran_index/domain/quran_metadata.dart';
import 'package:mre_quran/features/quran_index/domain/reader_destination.dart';
import 'package:mre_quran/features/quran_text/application/quran_search_results.dart';
import 'package:mre_quran/features/quran_text/application/quran_text_providers.dart';
import 'package:mre_quran/features/quran_text/domain/quran_search.dart';
import 'package:mre_quran/features/quran_text/presentation/quran_search_page.dart';
import 'package:mre_quran/features/settings/application/settings_provider.dart';
import 'package:mre_quran/features/settings/domain/app_settings.dart';
import 'package:mre_quran/l10n/generated/app_localizations.dart';

import '../../helpers/fake_quran_metadata_source.dart';
import '../../helpers/fake_quran_text_source.dart';
import '../../helpers/memory_settings_repository.dart';

/// Runs a search in place: the fake clock of a widget test cannot wait for
/// another isolate.
Future<R> _inline<R>(FutureOr<R> Function() work) async => work();

/// Types [text] into the search field and waits for its results.
Future<void> _type(WidgetTester tester, String text) async {
  await tester.enterText(find.byType(TextField), text);
  await tester.pump(searchPause);
  await tester.pumpAndSettle();
}

final _sources = [
  quranMetadataSourceProvider.overrideWithValue(FakeQuranMetadataSource()),
  quranTextSourceProvider.overrideWithValue(FakeQuranTextSource()),
];

/// Builds the search over the real text. The search keys are built on
/// another isolate, which runs in real time, so the search is built first and
/// handed to the page's container: a future made in real time would not
/// complete on the test's fake clock.
Future<QuranSearch> _loadSearch(WidgetTester tester) async {
  final loader = ProviderContainer(overrides: _sources);
  addTearDown(loader.dispose);
  return (await tester.runAsync(
    () => loader.read(quranSearchProvider.future),
  ))!;
}

/// Opens the search page. [index] stands for the search index, built when
/// the page opens; by default it is ready. Unless [settle] is false, waits
/// for the page to come in.
Future<List<ReaderDestination?>> _pumpSearch(
  WidgetTester tester, {
  String locale = 'ar',
  double width = 390,
  double textScale = 1,
  bool dark = false,
  SearchRunner runner = _inline,
  Future<QuranSearch>? index,
  bool settle = true,
}) async {
  tester.view.physicalSize = Size(width, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final popped = <ReaderDestination?>[];
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => Scaffold(
          body: TextButton(
            onPressed: () async =>
                popped.add(await context.push<ReaderDestination>('/search')),
            child: const Text('open'),
          ),
        ),
      ),
      GoRoute(
        path: '/search',
        builder: (context, state) => const QuranSearchPage(),
      ),
    ],
  );
  final search = index ?? Future.value(await _loadSearch(tester));
  final container = ProviderContainer(
    overrides: [
      ..._sources,
      quranSearchProvider.overrideWith((ref) => search),
      searchRunnerProvider.overrideWithValue(runner),
      settingsRepositoryProvider.overrideWithValue(
        MemorySettingsRepository()..settings = AppSettings(localeCode: locale),
      ),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
        child: MaterialApp.router(
          theme: dark ? AppTheme.dark : AppTheme.light,
          locale: Locale(locale),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: appLocalizationsDelegates,
          routerConfig: router,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('open'));
  if (settle) await tester.pumpAndSettle();
  return popped;
}

const String _prompt = 'ابحث عن سورة أو آية أو كلمات';

void main() {
  testWidgets('shows a prompt before typing', (tester) async {
    await _pumpSearch(tester);
    expect(find.text(_prompt), findsOneWidget);
  });

  testWidgets('draws the prompt at once while the index is being built', (
    tester,
  ) async {
    final search = await _loadSearch(tester);
    final index = Completer<QuranSearch>();
    await _pumpSearch(tester, index: index.future);
    // Nothing waits on the index, and nothing shimmers over the transition.
    expect(find.text(_prompt), findsOneWidget);
    expect(find.byType(AppShimmer), findsNothing);

    // A query typed before the index is ready waits under the skeleton,
    // only after a moment: a quick build shows no loader at all.
    await tester.enterText(find.byType(TextField), 'الحمد لله');
    await tester.pump(searchPause);
    expect(find.byType(AppShimmer), findsNothing);
    await tester.pump(AppTokens.loaderDelay);
    expect(find.byType(AppShimmer), findsOneWidget);
    expect(find.text(_prompt), findsNothing);

    index.complete(search);
    await tester.pumpAndSettle();
    expect(find.textContaining('نتائج النص'), findsOneWidget);
    expect(find.byType(AppShimmer), findsNothing);
  });

  testWidgets('the keyboard rises once the page has come in', (tester) async {
    await _pumpSearch(tester, settle: false);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    // While the page underneath is still drawn, no keyboard.
    expect(find.text(_prompt), findsOneWidget);
    expect(tester.testTextInput.isVisible, isFalse);

    await tester.pumpAndSettle();
    final field = tester.widget<EditableText>(find.byType(EditableText));
    expect(field.focusNode.hasFocus, isTrue);
    expect(tester.testTextInput.isVisible, isTrue);
  });

  for (final (locale, width, dark, textScale, title) in [
    ('ar', 390.0, false, 1.0, _prompt),
    ('ar', 700.0, true, 2.0, _prompt),
    ('en', 1000.0, true, 1.0, 'Find a surah, an ayah, or words'),
    ('en', 320.0, false, 2.0, 'Find a surah, an ayah, or words'),
  ]) {
    testWidgets('the prompt fits: $locale, width $width, '
        '${dark ? 'dark' : 'light'}, text x$textScale', (tester) async {
      await _pumpSearch(
        tester,
        locale: locale,
        width: width,
        dark: dark,
        textScale: textScale,
      );
      expect(find.text(title), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a reference jumps to its ayah and returns its page', (
    tester,
  ) async {
    final popped = await _pumpSearch(tester);
    await _type(tester, 'البقرة 255');
    expect(find.text('انتقال مباشر'), findsOneWidget);
    expect(find.text('البقرة · آية ٢٥٥'), findsOneWidget);
    await tester.tap(find.text('البقرة · آية ٢٥٥'));
    await tester.pumpAndSettle();
    expect(popped, [const ReaderDestination(page: 42, ayah: AyahRef(2, 255))]);
  });

  testWidgets('words without tashkeel list text results with a count', (
    tester,
  ) async {
    await _pumpSearch(tester);
    await _type(tester, 'الحمد لله رب العالمين');
    expect(find.textContaining('نتائج النص'), findsOneWidget);
    expect(find.text('الفاتحة · آية ٢'), findsOneWidget);
  });

  testWidgets('a page number opens that page', (tester) async {
    final popped = await _pumpSearch(tester);
    await _type(tester, 'صفحة 300');
    expect(find.text('صفحة ٣٠٠'), findsWidgets);
    await tester.tap(find.text('صفحة ٣٠٠').first);
    await tester.pumpAndSettle();
    expect(popped, [const ReaderDestination(page: 300)]);
  });

  testWidgets('"ص 10" offers page 10 and Surah Sad\'s ayah 10', (tester) async {
    await _pumpSearch(tester);
    await _type(tester, 'ص 10');
    expect(find.text('ص · آية ١٠'), findsOneWidget);
    expect(find.text('صفحة ١٠'), findsWidgets);
  });

  testWidgets('searches once typing pauses, not on every key', (tester) async {
    var runs = 0;
    Future<R> counting<R>(FutureOr<R> Function() work) async {
      runs++;
      return work();
    }

    await _pumpSearch(tester, runner: counting);
    for (final text in ['ا', 'ال', 'الل', 'الله']) {
      await tester.enterText(find.byType(TextField), text);
      await tester.pump(searchPause ~/ 2);
    }
    expect(runs, 0);
    await tester.pump(searchPause);
    await tester.pumpAndSettle();
    expect(runs, 1);
    expect(find.textContaining('نتائج النص'), findsOneWidget);

    // A rebuild of the page, here a new window size, does not search again.
    tester.view.physicalSize = const Size(700, 900);
    await tester.pumpAndSettle();
    expect(runs, 1);

    // Clearing the field shows the prompt at once, without a search.
    await tester.enterText(find.byType(TextField), '');
    await tester.pump();
    expect(find.text(_prompt), findsOneWidget);
    expect(runs, 1);
  });

  testWidgets('no match shows the empty state', (tester) async {
    await _pumpSearch(tester);
    await _type(tester, 'zzzzzz');
    expect(find.text('لا توجد نتائج'), findsOneWidget);
  });

  testWidgets('English, large text, and a narrow screen do not overflow', (
    tester,
  ) async {
    await _pumpSearch(tester, locale: 'en', width: 320, textScale: 2);
    await _type(tester, 'الله');
    expect(find.textContaining('Results in the text'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
