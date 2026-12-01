import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/core/l10n/l10n.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/core/widgets/app_reading_blocks.dart';
import 'package:mre_quran/features/bookmarks/application/bookmarks_provider.dart';
import 'package:mre_quran/features/mushaf/presentation/asbab_sheet.dart';
import 'package:mre_quran/features/mushaf/presentation/ayah_actions_sheet.dart';
import 'package:mre_quran/features/quran_index/application/quran_metadata_provider.dart';
import 'package:mre_quran/features/quran_index/domain/quran_metadata.dart';
import 'package:mre_quran/features/quran_text/application/asbab_provider.dart';
import 'package:mre_quran/features/quran_text/application/quran_text_providers.dart';
import 'package:mre_quran/features/quran_text/domain/asbab.dart';
import 'package:mre_quran/features/quran_text/domain/ayah_texts.dart';
import 'package:mre_quran/l10n/generated/app_localizations.dart';

import '../../helpers/fake_quran_metadata_source.dart';
import '../../helpers/fake_quran_text_source.dart';
import '../../helpers/memory_bookmarks_repository.dart';

final _asbab = Asbab(
  version: '2026-08-10',
  texts: const [
    'قال ابن عباس: نزلت ﴿ٱللَّهُ لَآ إِلَٰهَ إِلَّا هُوَ﴾ في سبب معروف.',
    // As the book lays a passage out: the ayah it is about, a chain of
    // narrators, the narration it leads to, and where else it is found.
    'قوله تعالى: ﴿الۤمۤ * ذَلِكَ ٱلْكِتَابُ﴾. [١-٢].\n\n'
        'أخبرنا أبو عثمان، حدَّثنا شِبْل، عن مجاهد قال:\n\n'
        'أربع آيات من أول هذه السورة نزلت في المؤمنين.\n\n'
        'رواه مسلم عن أبي بكر بن أبي شيبة.',
  ],
  index: {
    const AyahRef(112, 1): [0],
    const AyahRef(2, 1): [1],
    const AyahRef(2, 2): [1],
  },
);

ProviderContainer _container() => ProviderContainer(
  overrides: [
    quranMetadataSourceProvider.overrideWithValue(FakeQuranMetadataSource()),
    quranTextSourceProvider.overrideWithValue(FakeQuranTextSource()),
    bookmarksRepositoryProvider.overrideWithValue(MemoryBookmarksRepository()),
    asbabProvider.overrideWith((ref) async => _asbab),
  ],
);

/// Shows a surah's occasions in [locale] and [theme], [width] wide, with text
/// scaled by [textScale].
Future<void> _pumpSurahAsbab(
  WidgetTester tester, {
  Locale locale = const Locale('ar'),
  ThemeData? theme,
  double width = 390,
  double textScale = 1,
}) async {
  tester.view.physicalSize = Size(width, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final container = _container();
  addTearDown(container.dispose);
  await container.read(asbabProvider.future);
  final scroll = ScrollController();
  addTearDown(scroll.dispose);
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
          body: AsbabSheet(
            ayahs: const [AyahRef(2, 1), AyahRef(2, 2)],
            place: 'البقرة',
            scroll: scroll,
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _open(WidgetTester tester, AyahRef ayah) async {
  final container = _container();
  addTearDown(container.dispose);
  final text = await container.read(quranTextProvider.future);
  await container.read(quranMetadataProvider.future);
  await container.read(asbabProvider.future);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: appLocalizationsDelegates,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => showAyahActions(
                context,
                HafsAyahTexts(text, fontFamily: 'KfgqpcHafs'),
                ayah,
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('an ayah\'s occasion opens as its tafsir does, and steps on', (
    tester,
  ) async {
    await _open(tester, const AyahRef(112, 1));
    await tester.ensureVisible(find.text('سبب النزول'));
    await tester.tap(find.text('سبب النزول'));
    await tester.pumpAndSettle();
    expect(find.text('أسباب النزول'), findsOneWidget);
    expect(find.textContaining('الإخلاص'), findsWidgets);
    expect(
      find.textContaining('قال ابن عباس', findRichText: true),
      findsOneWidget,
    );
    expect(find.textContaining('quranpedia.net'), findsOneWidget);
    // The next ayah has none: said plainly.
    await tester.tap(find.byTooltip('الآية التالية'));
    await tester.pumpAndSettle();
    expect(
      find.text('لا يوجد لدينا سبب نزول مسجَّل لهذه الآية.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('an ayah with none still offers it, and says none is recorded', (
    tester,
  ) async {
    await _open(tester, const AyahRef(2, 254));
    expect(find.text('التفسير'), findsOneWidget);
    await tester.ensureVisible(find.text('سبب النزول'));
    await tester.tap(find.text('سبب النزول'));
    await tester.pumpAndSettle();
    expect(
      find.text('لا يوجد لدينا سبب نزول مسجَّل لهذه الآية.'),
      findsOneWidget,
    );
  });

  testWidgets('a long ayah glides through itself on the sheet, and a finger '
      'stops it', (tester) async {
    // The longest ayah: far longer than one line.
    await _open(tester, const AyahRef(2, 282));
    final line = find.byWidgetPredicate(
      (widget) =>
          widget is SingleChildScrollView &&
          widget.scrollDirection == Axis.horizontal,
    );
    expect(line, findsOneWidget);
    ScrollPosition position() => tester
        .state<ScrollableState>(
          find.descendant(of: line, matching: find.byType(Scrollable)),
        )
        .position;
    expect(position().pixels, 0);
    await tester.pump(const Duration(milliseconds: 1500));
    await tester.pump(const Duration(seconds: 2));
    expect(position().pixels, greaterThan(0));
    // A finger on it: it stays where it is taken.
    await tester.drag(line, const Offset(40, 0));
    await tester.pump(const Duration(milliseconds: 100));
    final held = position().pixels;
    await tester.pump(const Duration(seconds: 5));
    expect(position().pixels, held);
  });

  group('a passage is laid out in layers', () {
    testWidgets('the narration is quoted, the chain and the citation muted', (
      tester,
    ) async {
      await _pumpSurahAsbab(tester);
      final quote = find.byType(AppReadingQuote);
      expect(quote, findsOneWidget);
      expect(
        find.descendant(
          of: quote,
          matching: find.textContaining('أربع آيات من أول', findRichText: true),
        ),
        findsOneWidget,
      );
      final scheme = AppTheme.light.colorScheme;
      TextStyle styleOf(String words) => tester
          .widget<RichText>(find.textContaining(words, findRichText: true))
          .text
          .style!;
      final narration = styleOf('أربع آيات من أول');
      final chain = styleOf('أخبرنا أبو عثمان');
      expect(chain.color, scheme.onSurfaceVariant);
      expect(chain.fontSize, lessThan(narration.fontSize!));
      expect(styleOf('رواه مسلم').color, scheme.onSurfaceVariant);
      // Every word of the source is there, in order.
      expect(
        find.textContaining('قوله تعالى: ﴿الۤمۤ', findRichText: true),
        findsOneWidget,
      );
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
        await _pumpSurahAsbab(
          tester,
          locale: locale,
          theme: theme,
          width: width,
          textScale: scale,
        );
        expect(find.byType(AppReadingQuote), findsOneWidget);
        // The book is Arabic in every app language.
        expect(
          Directionality.of(
            tester.element(
              find.textContaining('أربع آيات', findRichText: true),
            ),
          ),
          TextDirection.rtl,
        );
        expect(tester.takeException(), isNull);
      });
    }
  });
}
