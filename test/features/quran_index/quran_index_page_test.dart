import 'package:flutter/semantics.dart' show SemanticsAction;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mre_quran/core/l10n/l10n.dart';
import 'package:mre_quran/features/bookmarks/application/bookmarks_provider.dart';
import 'package:mre_quran/features/bookmarks/domain/bookmark.dart';
import 'package:mre_quran/features/quran_index/application/quran_metadata_provider.dart';
import 'package:mre_quran/features/quran_index/domain/quran_metadata.dart';
import 'package:mre_quran/features/quran_index/domain/reader_destination.dart';
import 'package:mre_quran/features/quran_index/presentation/index_tiles.dart';
import 'package:mre_quran/features/quran_index/presentation/quran_index_page.dart';
import 'package:mre_quran/features/quran_text/application/asbab_provider.dart';
import 'package:mre_quran/features/quran_text/application/quran_text_providers.dart';
import 'package:mre_quran/features/quran_text/domain/asbab.dart';
import 'package:mre_quran/features/settings/application/settings_provider.dart';
import 'package:mre_quran/features/settings/domain/app_settings.dart';
import 'package:mre_quran/l10n/generated/app_localizations.dart';

import '../../helpers/fake_quran_metadata_source.dart';
import '../../helpers/fake_quran_text_source.dart';
import '../../helpers/memory_bookmarks_repository.dart';
import '../../helpers/memory_settings_repository.dart';

/// What the index was closed with, by the last [_pumpIndex].
Object? _chosen;

Future<ProviderContainer> _pumpIndex(
  WidgetTester tester, {
  String locale = 'ar',
  double width = 390,
  double textScale = 1,
  bool reduceMotion = false,
  List<Bookmark> bookmarks = const [],
  Asbab? asbab,
  QuranIndexPage index = const QuranIndexPage(),
}) async {
  _chosen = null;
  tester.view.physicalSize = Size(width, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => Scaffold(
          body: TextButton(
            onPressed: () async =>
                _chosen = await context.push<Object?>('/index'),
            child: const Text('open'),
          ),
        ),
      ),
      GoRoute(path: '/index', builder: (context, state) => index),
    ],
  );
  final container = ProviderContainer(
    overrides: [
      quranMetadataSourceProvider.overrideWithValue(FakeQuranMetadataSource()),
      quranTextSourceProvider.overrideWithValue(FakeQuranTextSource()),
      bookmarksRepositoryProvider.overrideWithValue(
        MemoryBookmarksRepository()..items = [...bookmarks],
      ),
      if (asbab != null) asbabProvider.overrideWith((ref) async => asbab),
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
        data: MediaQueryData.fromView(tester.view).copyWith(
          textScaler: TextScaler.linear(textScale),
          disableAnimations: reduceMotion,
        ),
        child: MaterialApp.router(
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
  await tester.pumpAndSettle();
  return container;
}

/// Brings the tab [label] into view and opens it.
Future<void> _openTab(WidgetTester tester, String label) async {
  await tester.ensureVisible(find.text(label));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

void main() {
  group('opened from the reader', () {
    // Page 467 is in Surat Ghafir (40), juz 24, hizb 47.
    const page = 467;

    bool marked(WidgetTester tester, String title) {
      final row = find.ancestor(
        of: find.text(title),
        matching: find.byType(IndexRow),
      );
      return tester.widget<IndexRow>(row.first).current;
    }

    testWidgets('from the surah\'s name it opens at that surah, marked', (
      tester,
    ) async {
      await _pumpIndex(
        tester,
        index: const QuranIndexPage(
          readerPage: page,
          opening: IndexOpening.surah,
        ),
      );
      expect(find.text('غافر'), findsOneWidget);
      expect(tester.getTopLeft(find.text('غافر')).dy, lessThan(844));
      expect(marked(tester, 'غافر'), isTrue);
      expect(find.text('أنت هنا'), findsOneWidget);
      // The first surahs are far above it, not built.
      expect(find.text('الفاتحة'), findsNothing);
    });

    testWidgets('from the juz it opens on the juz list at that juz', (
      tester,
    ) async {
      await _pumpIndex(
        tester,
        index: const QuranIndexPage(
          readerPage: page,
          opening: IndexOpening.juz,
        ),
      );
      final tabs = tester.widget<TabBarView>(find.byType(TabBarView));
      expect(tabs.controller!.index, 1);
      expect(find.text('الجزء ٢٤'), findsWidgets);
      expect(marked(tester, 'الجزء ٢٤'), isTrue);
    });

    testWidgets('from the hizb it opens on the hizb list at that hizb', (
      tester,
    ) async {
      await _pumpIndex(
        tester,
        index: const QuranIndexPage(
          readerPage: page,
          opening: IndexOpening.hizb,
        ),
      );
      final tabs = tester.widget<TabBarView>(find.byType(TabBarView));
      expect(tabs.controller!.index, 2);
      expect(find.text('الحزب ٤٧'), findsOneWidget);
      expect(tester.getTopLeft(find.text('الحزب ٤٧')).dy, lessThan(844));
      expect(marked(tester, 'الحزب ٤٧'), isTrue);
      // The first hizb are far above it, not built.
      expect(find.text('الحزب ١'), findsNothing);
    });

    testWidgets('a page a hizb begins on part way down is marked as that '
        'hizb, as the page itself is labelled', (tester) async {
      // Hizb 2 begins at 2:75, part way down page 11: the page's first ayah
      // is still in hizb 1, and its label and margin say hizb 2.
      await _pumpIndex(
        tester,
        index: const QuranIndexPage(readerPage: 11, opening: IndexOpening.hizb),
      );
      expect(marked(tester, 'الحزب ٢'), isTrue);
      expect(marked(tester, 'الحزب ١'), isFalse);
      expect(find.text('أنت هنا'), findsOneWidget);
    });

    testWidgets('from the menu it opens at the top, the surah still marked', (
      tester,
    ) async {
      await _pumpIndex(tester, index: const QuranIndexPage(readerPage: page));
      expect(find.text('الفاتحة'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('غافر'),
        600,
        scrollable: find.byType(Scrollable).last,
      );
      expect(marked(tester, 'غافر'), isTrue);
      expect(marked(tester, 'الزمر'), isFalse);
    });
  });

  testWidgets('changing index tabs respects reduced motion', (tester) async {
    await _pumpIndex(tester, reduceMotion: true);
    await tester.tap(find.text('الأجزاء'));
    await tester.pump();
    final tabs = tester.widget<TabBarView>(find.byType(TabBarView)).controller!;
    expect(tabs.index, 1);
    expect(tabs.animation!.value, 1);
    await tester.pumpAndSettle();
    expect(find.text('الجزء ٢'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('lists surahs in Arabic and filters by search', (tester) async {
    await _pumpIndex(tester);
    expect(find.text('الفاتحة'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'بقره');
    await tester.pumpAndSettle();
    expect(find.text('البقرة'), findsOneWidget);
    expect(find.text('الفاتحة'), findsNothing);
    await tester.enterText(find.byType(TextField), 'zzzz');
    await tester.pumpAndSettle();
    expect(find.text('لا توجد نتائج'), findsOneWidget);
  });

  testWidgets('switches to the juz list', (tester) async {
    await _pumpIndex(tester);
    await tester.tap(find.text('الأجزاء'));
    await tester.pumpAndSettle();
    expect(find.text('الجزء ٢'), findsOneWidget);
  });

  testWidgets('the surahs are divided by the juz they begin in', (
    tester,
  ) async {
    await _pumpIndex(tester);
    // Al-Fatiha and Al-Baqara begin in juz 1, Al-Imran in juz 3; no surah
    // begins in juz 2, so it has no heading.
    expect(find.text('الجزء ١'), findsOneWidget);
    expect(find.text('الجزء ٣'), findsOneWidget);
    expect(find.text('الجزء ٢'), findsNothing);
    final first = tester.getTopLeft(find.text('الجزء ١')).dy;
    expect(first, lessThan(tester.getTopLeft(find.text('الفاتحة')).dy));
    expect(
      tester.getTopLeft(find.text('الجزء ٣')).dy,
      greaterThan(tester.getTopLeft(find.text('البقرة')).dy),
    );
    expect(
      tester.getTopLeft(find.text('الجزء ٣')).dy,
      lessThan(tester.getTopLeft(find.text('آل عمران')).dy),
    );
    // A search lists what it finds, with no headings.
    await tester.enterText(find.byType(TextField), 'بقره');
    await tester.pumpAndSettle();
    expect(find.text('البقرة'), findsOneWidget);
    expect(find.text('الجزء ١'), findsNothing);
  });

  testWidgets('lists the sajda ayahs, in order, with their juz', (
    tester,
  ) async {
    await _pumpIndex(tester);
    await tester.ensureVisible(find.text('السجدات'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('السجدات'));
    await tester.pumpAndSettle();
    expect(find.text('سجدة الأعراف'), findsOneWidget);
    expect(find.text('الآية ٢٠٦ · الجزء ٩'), findsOneWidget);
    // Al-Hajj has two.
    expect(find.text('سجدة الحج'), findsNWidgets(2));
    expect(
      tester.getTopLeft(find.text('سجدة الأعراف')).dy,
      lessThan(tester.getTopLeft(find.text('سجدة الرعد')).dy),
    );
    await tester.enterText(find.byType(TextField), 'الحج');
    await tester.pumpAndSettle();
    expect(find.text('سجدة الحج'), findsNWidgets(2));
    expect(find.text('سجدة الأعراف'), findsNothing);
  });

  testWidgets('on a narrow screen at 2x text the tabs scroll, and each can '
      'be reached', (tester) async {
    await _pumpIndex(tester, locale: 'en', width: 320, textScale: 2);
    await tester.ensureVisible(find.text('Sajdas'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sajdas'));
    await tester.pumpAndSettle();
    expect(find.text("Sajda in Al-A'raaf"), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('lists the hizb under the juz they are halves of', (
    tester,
  ) async {
    await _pumpIndex(tester);
    await tester.tap(find.text('الأحزاب'));
    await tester.pumpAndSettle();
    expect(find.text('الجزء ١'), findsOneWidget);
    expect(find.text('الحزب ١'), findsOneWidget);
    expect(find.text('الحزب ٢'), findsOneWidget);
    expect(find.text('الجزء ٢'), findsOneWidget);
    // The third hizb opens the second juz, in Al-Baqara on page 22.
    expect(find.text('الحزب ٣'), findsOneWidget);
    expect(find.text('يبدأ من البقرة، الآية ١٤٢'), findsOneWidget);
    // The page is its number alone, and a screen reader hears what it is.
    expect(find.text('٢٢'), findsOneWidget);
    expect(tester.widget<Text>(find.text('٢٢')).semanticsLabel, 'صفحة ٢٢');
    // Each heading comes before its hizb.
    expect(
      tester.getTopLeft(find.text('الجزء ٢')).dy,
      greaterThan(tester.getTopLeft(find.text('الحزب ٢')).dy),
    );
    expect(
      tester.getTopLeft(find.text('الجزء ٢')).dy,
      lessThan(tester.getTopLeft(find.text('الحزب ٣')).dy),
    );
  });

  testWidgets('a search in the hizb list finds hizb, without headings', (
    tester,
  ) async {
    await _pumpIndex(tester);
    await tester.tap(find.text('الأحزاب'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '٣');
    await tester.pumpAndSettle();
    expect(find.text('الحزب ٣'), findsOneWidget);
    expect(find.text('الحزب ١'), findsNothing);
    expect(find.text('الجزء ٢'), findsNothing);
    await tester.enterText(find.byType(TextField), 'zzzz');
    await tester.pumpAndSettle();
    expect(find.text('لا توجد نتائج'), findsOneWidget);
  });

  testWidgets('the hizb list reads in English at a narrow width and 2x text', (
    tester,
  ) async {
    await _pumpIndex(tester, locale: 'en', width: 320, textScale: 2);
    await tester.ensureVisible(find.text('Hizb'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hizb'));
    await tester.pumpAndSettle();
    // The numbers keep the app's digit style, here the default Arabic-Indic.
    expect(find.text('Hizb 1'), findsOneWidget);
    expect(find.text('Juz 1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('English, large text, and a narrow screen do not overflow', (
    tester,
  ) async {
    await _pumpIndex(tester, locale: 'en', width: 320, textScale: 2);
    expect(find.text('Index'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('in English the surahs go by their English names', (
    tester,
  ) async {
    final container = await _pumpIndex(tester, locale: 'en');
    final metadata = await container.read(quranMetadataProvider.future);
    final fatiha = metadata.surah(1);
    expect(find.text(fatiha.transliteration), findsOneWidget);
    expect(find.text(fatiha.englishName), findsOneWidget);
    expect(find.text(fatiha.arabicName), findsNothing);
    expect(find.textContaining('Meccan · '), findsWidgets);
    expect(find.textContaining('Revelation order '), findsNothing);
    expect(
      find.byTooltip('About surah ${fatiha.transliteration}'),
      findsOneWidget,
    );
    // Each juz names the surah it begins in the same way.
    await _openTab(tester, 'Juz');
    expect(find.textContaining(fatiha.transliteration), findsWidgets);
  });

  testWidgets('the tabs stay on screen while a list scrolls', (tester) async {
    await _pumpIndex(tester);
    await tester.fling(
      find.byType(Scrollable).last,
      const Offset(0, -2000),
      3000,
    );
    await tester.pumpAndSettle();
    expect(find.text('الفاتحة'), findsNothing, reason: 'the list moved');
    expect(find.text('الأجزاء').hitTestable(), findsOneWidget);
  });

  testWidgets('a swipe goes from the surahs to the juz and the tab follows', (
    tester,
  ) async {
    await _pumpIndex(tester);
    // The Mushaf's lists run right to left like the app: the next tab is
    // to the left, so a swipe to the right brings it.
    await tester.fling(find.byType(TabBarView), const Offset(300, 0), 1500);
    await tester.pumpAndSettle();
    expect(find.text('الجزء ٢'), findsOneWidget);
    expect(find.text('الفاتحة'), findsNothing);
  });

  testWidgets('the bookmarks are a section of the index; one opens at its '
      'ayah', (tester) async {
    await _pumpIndex(
      tester,
      bookmarks: [
        Bookmark(ref: const AyahRef(2, 255), createdAt: DateTime(2026, 11)),
      ],
    );
    await _openTab(tester, 'العلامات');
    expect(find.text('البقرة · آية ٢٥٥'), findsOneWidget);
    await tester.tap(find.text('البقرة · آية ٢٥٥'));
    await tester.pumpAndSettle();
    expect(_chosen, const ReaderDestination(page: 42, ayah: AyahRef(2, 255)));
  });

  testWidgets('a swiped bookmark goes, with a bin under it and a moment to '
      'undo', (tester) async {
    final container = await _pumpIndex(
      tester,
      bookmarks: [
        Bookmark(ref: const AyahRef(2, 255), createdAt: DateTime.utc(2026, 11)),
      ],
    );
    await _openTab(tester, 'العلامات');
    final row = find.text('البقرة · آية ٢٥٥');
    await tester.drag(row, const Offset(-200, 0));
    await tester.pump();
    expect(find.byIcon(Icons.delete_outline_rounded), findsOneWidget);
    await tester.drag(row, const Offset(-300, 0));
    await tester.pumpAndSettle();
    expect(row, findsNothing);
    expect(find.text('تمت إزالة العلامة'), findsOneWidget);
    await tester.tap(find.text('تراجع'));
    await tester.pumpAndSettle();
    expect(row, findsOneWidget);
    expect(
      container.read(bookmarksProvider).value!.single.createdAt,
      DateTime.utc(2026, 11),
    );
  });

  testWidgets('a screen reader can remove a bookmark without swiping', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await _pumpIndex(
      tester,
      bookmarks: [
        Bookmark(ref: const AyahRef(2, 255), createdAt: DateTime.utc(2026, 11)),
      ],
    );
    await _openTab(tester, 'العلامات');
    final node = tester.getSemantics(
      find
          .ancestor(
            of: find.text('البقرة · آية ٢٥٥'),
            matching: find.byWidgetPredicate(
              (widget) =>
                  widget is Semantics &&
                  widget.properties.customSemanticsActions != null,
            ),
          )
          .first,
    );
    final action = node.getSemanticsData().customSemanticsActionIds!.single;
    node.owner!.performAction(node.id, SemanticsAction.customAction, action);
    await tester.pumpAndSettle();
    expect(find.text('البقرة · آية ٢٥٥'), findsNothing);
    expect(find.text('تمت إزالة العلامة'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('with no bookmarks, the section says how to add one', (
    tester,
  ) async {
    await _pumpIndex(tester);
    await _openTab(tester, 'العلامات');
    expect(find.text('لا توجد علامات بعد'), findsOneWidget);
  });

  testWidgets('every surah says Meccan or Medinan, and the list narrows to '
      'either', (tester) async {
    await _pumpIndex(tester);
    expect(find.textContaining('مكية · '), findsWidgets);
    // The order of revelation is told only when the list is in that order.
    expect(find.textContaining('ترتيب النزول'), findsNothing);
    await tester.tap(find.text('مدنية ٢٨'));
    await tester.pumpAndSettle();
    expect(find.text('البقرة'), findsOneWidget);
    expect(find.text('الفاتحة'), findsNothing);
    await tester.tap(find.text('مكية ٨٦'));
    await tester.pumpAndSettle();
    expect(find.text('الفاتحة'), findsOneWidget);
    expect(find.text('البقرة'), findsNothing);
    await tester.tap(find.text('الكل'));
    await tester.pumpAndSettle();
    expect(find.text('البقرة'), findsOneWidget);
  });

  testWidgets('by revelation, the surah revealed first leads', (tester) async {
    await _pumpIndex(tester);
    await tester.ensureVisible(find.text('حسب النزول'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('حسب النزول'));
    await tester.pumpAndSettle();
    expect(find.text('العلق'), findsOneWidget);
    expect(find.textContaining('ترتيب النزول ١'), findsOneWidget);
    // In the Mushaf's order al-Muddaththir (74) would come first.
    expect(
      tester.getTopLeft(find.text('العلق')).dy,
      lessThan(tester.getTopLeft(find.text('المدثر')).dy),
    );
    // No juz headings: the juz do not follow each other in this order.
    expect(find.text('الجزء ٣٠'), findsNothing);
  });

  testWidgets(
    'the sheet of a surah tells its place in the revelation, and reads '
    'it',
    (tester) async {
      final container = await _pumpIndex(tester);
      final metadata = await container.read(quranMetadataProvider.future);
      final fatiha = metadata.surah(1);
      String nameAt(int order) => metadata.surahs
          .firstWhere((surah) => surah.revelationOrder == order)
          .arabicName;
      await tester.tap(find.byTooltip('عن سورة الفاتحة'));
      await tester.pumpAndSettle();
      expect(find.text('ترتيبها في النزول'), findsOneWidget);
      expect(
        find.text('سورة ${nameAt(fatiha.revelationOrder - 1)}'),
        findsOneWidget,
      );
      expect(
        find.text('سورة ${nameAt(fatiha.revelationOrder + 1)}'),
        findsOneWidget,
      );
      await tester.ensureVisible(find.text('اقرأ السورة'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('اقرأ السورة'));
      await tester.pumpAndSettle();
      expect(_chosen, const ReaderDestination(page: 1));
    },
  );

  testWidgets('each juz shows the words it begins with', (tester) async {
    final container = await _pumpIndex(tester);
    final text = await container.read(quranTextProvider.future);
    await _openTab(tester, 'الأجزاء');
    final words = text.mushaf(const AyahRef(2, 142)).split(' ');
    expect(find.text('${words.take(4).join(' ')} …'), findsOneWidget);
  });

  testWidgets('the surah rows fit a narrow screen at 2x text', (tester) async {
    await _pumpIndex(tester, width: 320, textScale: 2);
    expect(find.text('الفاتحة'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a surah with occasions of revelation opens them from its '
      'sheet', (tester) async {
    await _pumpIndex(
      tester,
      asbab: Asbab(
        version: 'v',
        texts: const ['نزلت في قوم.'],
        index: {
          const AyahRef(2, 6): [0],
          const AyahRef(2, 7): [0],
        },
      ),
    );
    await tester.tap(find.byTooltip('عن سورة البقرة'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('أسباب النزول'));
    await tester.pumpAndSettle();
    expect(find.text('لآيتين منها'), findsOneWidget);
    await tester.tap(find.text('أسباب النزول'));
    await tester.pumpAndSettle();
    // One passage, about both ayahs.
    expect(find.text('الآيات ٦–٧'), findsOneWidget);
    expect(
      find.textContaining('نزلت في قوم', findRichText: true),
      findsOneWidget,
    );
  });

  testWidgets('a surah with none shows no occasions', (tester) async {
    await _pumpIndex(
      tester,
      asbab: Asbab(version: 'v', texts: const [], index: const {}),
    );
    await tester.tap(find.byTooltip('عن سورة الفاتحة'));
    await tester.pumpAndSettle();
    expect(find.text('أسباب النزول'), findsNothing);
  });

  group('the search and filters make room', () {
    final field = find.byIcon(Icons.search);
    // The list's own scroll, under the pinned tabs.
    Future<void> drag(WidgetTester tester, double by) async {
      await tester.dragFrom(const Offset(195, 600), Offset(0, by));
      await tester.pumpAndSettle();
    }

    double top(WidgetTester tester) =>
        tester.getTopLeft(find.byType(ListView)).dy;

    testWidgets('read down they slide away, and come back scrolling up', (
      tester,
    ) async {
      await _pumpIndex(tester);
      final full = top(tester);
      await drag(tester, -500);
      expect(top(tester), lessThan(full - 80));
      // Nothing of them is left to be touched.
      expect(field.hitTestable(), findsNothing);
      expect(find.text('الكل').hitTestable(), findsNothing);
      expect(find.text('الأجزاء').hitTestable(), findsOneWidget);
      // Far from the top still.
      await drag(tester, 100);
      expect(top(tester), full);
      expect(field.hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a list too short to scroll without them keeps them', (
      tester,
    ) async {
      await _pumpIndex(tester, reduceMotion: true);
      final full = top(tester);
      await tester.enterText(find.byType(TextField), 'الف');
      await tester.pumpAndSettle();
      await drag(tester, -500);
      expect(top(tester), full);
    });

    testWidgets('another tab brings them back', (tester) async {
      await _pumpIndex(tester);
      final full = top(tester);
      await drag(tester, -500);
      await _openTab(tester, 'الأحزاب');
      // Without the filters, which are the surahs' own.
      expect(field.hitTestable(), findsOneWidget);
      expect(find.text('الكل'), findsNothing);
      await _openTab(tester, 'السور');
      expect(top(tester), full);
    });

    testWidgets('large text on a narrow phone keeps one row of filters', (
      tester,
    ) async {
      await _pumpIndex(tester, locale: 'en', width: 320, textScale: 2);
      expect(tester.takeException(), isNull);
    });
  });
}
