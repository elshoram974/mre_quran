import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/core/theme/app_tokens.dart';
import 'package:mre_quran/core/search/search_query.dart';
import 'package:mre_quran/core/widgets/app_search_button.dart';
import 'package:mre_quran/core/widgets/app_fold_header.dart';
import 'package:mre_quran/core/widgets/app_prompt.dart';
import 'package:mre_quran/core/widgets/app_tag.dart';
import 'package:go_router/go_router.dart';
import 'package:mre_quran/core/haptics/haptics.dart';
import 'package:mre_quran/core/sounds/count_sounds.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/features/prayer/domain/prayer_times.dart';
import 'package:mre_quran/features/quran_index/domain/quran_metadata.dart';
import 'package:mre_quran/features/quran_text/application/quran_text_providers.dart';
import 'package:mre_quran/features/adhkar/domain/adhkar_collection.dart';
import 'package:mre_quran/features/adhkar/domain/dhikr.dart';
import 'package:mre_quran/features/adhkar/domain/quran_passage.dart';
import 'package:mre_quran/features/adhkar/domain/weekly_reminder.dart';
import 'package:mre_quran/features/fasting/domain/sunnah_fasts.dart';
import 'package:mre_quran/features/adhkar/presentation/adhkar_group_page.dart';
import 'package:mre_quran/features/adhkar/presentation/adhkar_section_page.dart';
import 'package:mre_quran/app/router.dart';
import 'package:mre_quran/features/adhkar/presentation/collection_card.dart';
import 'package:mre_quran/features/adhkar/presentation/adhkar_session_page.dart';
import 'package:mre_quran/features/adhkar/presentation/dhikr_card.dart';
import 'package:mre_quran/features/settings/application/settings_provider.dart';
import 'package:mre_quran/features/settings/domain/app_settings.dart';
import 'package:mre_quran/features/adhkar/presentation/favorite_button.dart';
import 'package:mre_quran/features/adhkar/presentation/group_card.dart';
import 'package:mre_quran/features/tools/presentation/tools_search_page.dart';
import 'package:mre_quran/features/tools/presentation/tools_page.dart';

import '../../helpers/adhkar_app.dart';
import '../../helpers/memory_fasting_repository.dart';
import '../../helpers/adhkar_fixtures.dart';
import '../../helpers/recording_count_sounds.dart';

/// The Friday reminder, on from the start, as the app's file makes it.
const _kahfOn = WeeklyReminder(
  id: 'friday_kahf',
  weekday: DateTime.friday,
  minutes: 9 * 60,
  titles: {'ar': 'سورة الكهف', 'en': 'Surat Al-Kahf'},
  bodies: {'ar': 'اليوم الجمعة.', 'en': 'It is Friday.'},
  surah: 18,
  enabledByDefault: true,
);

/// Scrolls the reminders page until [finder] is built and on screen.
Future<void> _scrollTo(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    300,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
}

/// The switch of the reminder row named [title].
Finder _switchOf(String title) => find.descendant(
  of: find.ancestor(of: find.text(title), matching: find.byType(ListTile)),
  matching: find.byType(Switch),
);

void main() {
  group('home', () {
    testWidgets('Arabic RTL leads with the list for the time of day', (
      tester,
    ) async {
      await pumpAdhkarApp(tester);
      expect(
        Directionality.of(tester.element(find.byType(ToolsPage))),
        TextDirection.rtl,
      );
      expect(find.text('المقترح الآن'), findsOneWidget);
      expect(find.text('أذكار الصباح'), findsOneWidget);
      expect(find.text('ابدأ'), findsOneWidget);
      // The tab leads to its sections; their groups are inside them.
      for (final section in ['دليل الصلاة', 'الأذكار', 'الأدعية']) {
        expect(find.text(section), findsOneWidget, reason: section);
      }
      expect(find.text('الأذكار اليومية'), findsNothing);
      // The morning list is the featured one at 09:00; the evening list is
      // one tap away as a quick-access chip and has no card of its own.
      expect(find.widgetWithText(ActionChip, 'أذكار المساء'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(CollectionCard),
          matching: find.text('أذكار المساء'),
        ),
        findsNothing,
      );
      // Friday's Al-Kahf is on from the start, and the tile counts it. It is
      // under the grid, so the page is scrolled to it.
      await scrollToFind(tester, find.text('١ مفعّل'));
      expect(find.text('١ مفعّل'), findsOneWidget);
    });

    testWidgets('groups are tiles, two across on a phone', (tester) async {
      await pumpAdhkarApp(
        tester,
        at: AppRoute.toolsAdhkar.path,
        catalog: fixtureCatalogWithPrayer(),
      );
      final tiles = find.byType(GroupCard);
      expect(tiles, findsNWidgets(2));
      expect(
        tester.getTopLeft(tiles.at(0)).dy,
        tester.getTopLeft(tiles.at(1)).dy,
        reason: 'two tiles share a row',
      );
      // Right to left: the first section is on the right.
      expect(
        tester.getCenter(tiles.at(0)).dx,
        greaterThan(tester.getCenter(tiles.at(1)).dx),
      );
    });

    testWidgets('a quick-access chip opens its list in one tap', (
      tester,
    ) async {
      await pumpAdhkarApp(tester, catalog: fixtureCatalogWithPrayer());
      await tapVisible(tester, find.widgetWithText(ActionChip, 'أذكار النوم'));
      await tester.pumpAndSettle();
      expect(find.textContaining('الخطوة ١ من'), findsOneWidget);
    });

    testWidgets('the quick-access chips grow with large text, uncut', (
      tester,
    ) async {
      // The test font's lines are shorter than the app's Arabic font's, so a
      // larger scale stands for 2x on a phone.
      await pumpAdhkarApp(
        tester,
        catalog: fixtureCatalogWithPrayer(),
        textScale: 3,
      );
      final chip = find.widgetWithText(ActionChip, 'أذكار النوم');
      await scrollToFind(tester, chip);
      final label = find.descendant(
        of: chip,
        matching: find.text('أذكار النوم'),
      );
      expect(tester.takeException(), isNull);
      expect(
        tester.getSize(chip).height,
        greaterThan(tester.getSize(label).height),
      );
      // The chip has all the height it needs: no fixed row height cuts it.
      final needed = tester
          .renderObject<RenderBox>(chip)
          .getMinIntrinsicHeight(double.infinity);
      expect(needed, greaterThan(AppTokens.minTarget));
      expect(tester.getSize(chip).height, greaterThanOrEqualTo(needed));
    });

    testWidgets('English LTR', (tester) async {
      await pumpAdhkarApp(tester, locale: 'en');
      expect(
        Directionality.of(tester.element(find.byType(ToolsPage))),
        TextDirection.ltr,
      );
      expect(find.text('Suggested now'), findsOneWidget);
      expect(find.text('Morning adhkar'), findsOneWidget);
      expect(find.text('Start'), findsOneWidget);
    });

    for (final (name, size) in [
      ('compact', const Size(320, 640)),
      ('medium', const Size(700, 900)),
      ('expanded', const Size(1100, 800)),
    ]) {
      testWidgets('lays out without error when $name', (tester) async {
        await pumpAdhkarApp(tester, size: size);
        expect(tester.takeException(), isNull);
        await scrollToFind(tester, find.text('الأدعية'));
        expect(find.text('الأدعية'), findsOneWidget);
        await tapVisible(tester, find.text('الأذكار'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('الأقسام'), findsOneWidget);
      });
    }

    testWidgets('survives dark mode and text scaled to 2', (tester) async {
      await pumpAdhkarApp(tester, theme: AppTheme.dark, textScale: 2);
      expect(tester.takeException(), isNull);
      await scrollToFind(tester, find.text('أذكار الصباح'));
      expect(find.text('أذكار الصباح'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('groups', () {
    testWidgets('the adhkar section lists each group under its own heading', (
      tester,
    ) async {
      await pumpAdhkarApp(tester, catalog: fixtureCatalogWithPrayer());
      await tapVisible(tester, find.text('الأذكار'));
      await tester.pumpAndSettle();
      expect(find.byType(AdhkarSectionPage), findsOneWidget);
      expect(find.text('الأقسام'), findsOneWidget);
      expect(find.text('الأذكار اليومية'), findsOneWidget);
      expect(find.text('الصلاة والمسجد'), findsOneWidget);
      // The next prayer, which the adhkar after the prayer wait for.
      expect(find.text('مواقيت الصلاة'), findsOneWidget);
      // Each group opens its own lists.
      await tapVisible(tester, find.text('الصلاة والمسجد'));
      await tester.pumpAndSettle();
      expect(find.text('أذكار بعد الصلاة'), findsOneWidget);
      expect(find.text('أذكار النوم'), findsNothing);
    });

    testWidgets('the duas section holds only the groups of duas', (
      tester,
    ) async {
      await pumpAdhkarApp(tester, catalog: fixtureCatalogWithDuas());
      await tapVisible(tester, find.text('الأدعية'));
      await tester.pumpAndSettle();
      expect(find.byType(AdhkarSectionPage), findsOneWidget);
      expect(find.text('السفر والحج'), findsOneWidget);
      expect(find.text('الأذكار اليومية'), findsNothing);
      expect(find.text('مواقيت الصلاة'), findsNothing);
      GoRouter.of(tester.element(find.byType(AdhkarSectionPage))).pop();
      await tester.pumpAndSettle();
      await tapVisible(tester, find.text('الأذكار'));
      await tester.pumpAndSettle();
      expect(find.text('الأذكار اليومية'), findsOneWidget);
      expect(find.text('السفر والحج'), findsNothing);
    });

    testWidgets('a list in progress leads the tab', (tester) async {
      await pumpAdhkarApp(
        tester,
        at: AppRoute.toolsAdhkar.path,
        catalog: fixtureCatalogWithPrayer(),
      );
      await tapVisible(tester, find.text('الصلاة والمسجد'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('أذكار بعد الصلاة'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('٠ من ٣'));
      await tester.pumpAndSettle();
      // Close the steps (tap outside the sheet), then leave the group page.
      await tester.tapAt(const Offset(195, 40));
      await tester.pumpAndSettle();
      GoRouter.of(tester.element(find.byType(AdhkarGroupPage))).pop();
      await tester.pumpAndSettle();
      GoRouter.of(tester.element(find.byType(AdhkarSectionPage))).pop();
      await tester.pumpAndSettle();
      expect(find.text('أكمل من حيث توقفت'), findsOneWidget);
      expect(find.text('المقترح الآن'), findsNothing);
      expect(find.text('تابع'), findsOneWidget);
    });

    testWidgets('a screen reader can tap the counter and hears each count', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pumpAdhkarApp(tester, catalog: fixtureCatalogWithPrayer());
      await tapVisible(tester, find.text('ابدأ'));
      await tester.pumpAndSettle();
      final counter = find.bySemanticsLabel(RegExp('اضغط للعدّ'));
      expect(
        tester.getSemantics(counter),
        isSemantics(isButton: true, hasTapAction: true, isLiveRegion: true),
      );
      expect(find.text('٠ من ١'), findsOneWidget);
      tester.semantics.tap(find.semantics.byLabel(RegExp('اضغط للعدّ')));
      await tester.pumpAndSettle();
      expect(find.text('٠ من ١'), findsNothing);
      expect(tester.takeException(), isNull);
      semantics.dispose();
    });

    testWidgets('finishing a list offers the next one', (tester) async {
      await pumpAdhkarApp(tester, catalog: fixtureCatalogWithPrayer());
      await tapVisible(tester, find.text('ابدأ'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('٠ من ١'));
      await tester.pumpAndSettle();
      for (var i = 0; i < 3; i++) {
        await tester.tap(find.textContaining(' من ٣'));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('التالي: أذكار المساء'));
      await tester.pumpAndSettle();
      expect(find.textContaining('الخطوة ١ من'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('text size', () {
    /// Two fingers spread [from] to [to] apart, around the middle of [target].
    Future<void> pinch(
      WidgetTester tester,
      Finder target,
      double from,
      double to,
    ) async {
      final centre = tester.getCenter(target);
      final a = await tester.startGesture(centre - Offset(from / 2, 0));
      final b = await tester.startGesture(centre + Offset(from / 2, 0));
      for (var step = 1; step <= 5; step++) {
        final span = from + (to - from) * step / 5;
        await a.moveTo(centre - Offset(span / 2, 0));
        await b.moveTo(centre + Offset(span / 2, 0));
        await tester.pump();
      }
      await a.up();
      await b.up();
      await tester.pumpAndSettle();
    }

    /// The words of the dhikr on screen: the Quran font at its reading size.
    Finder words() => find.descendant(
      of: find.byType(DhikrCard),
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is Text &&
            widget.style?.fontFamily == AppTokens.quranFontFamily &&
            (widget.style?.fontSize ?? 0) >= 24,
      ),
    );

    for (final entry in ['steps', 'list']) {
      testWidgets('two fingers resize the words as they move, in the $entry, '
          'and keep the size', (tester) async {
        await pumpAdhkarApp(tester, catalog: fixtureCatalogWithPrayer());
        await tapVisible(tester, find.text('ابدأ'));
        await tester.pumpAndSettle();
        if (entry == 'list') {
          await tester.tap(find.text('عرض كقائمة'));
          await tester.pumpAndSettle();
        }
        final container = ProviderScope.containerOf(
          tester.element(find.byType(DhikrCard).first),
        );
        final before = tester.widget<Text>(words().first).style!.fontSize!;
        expect(before, 24);
        await pinch(tester, find.byType(DhikrCard).first, 100, 140);
        final after = tester.widget<Text>(words().first).style!.fontSize!;
        expect(after, closeTo(24 * 1.4, 24 * 0.03));
        // Kept for the next time the adhkar are read.
        expect(
          container.read(settingsProvider).value!.adhkarFontScale,
          closeTo(1.4, 0.03),
        );
        // Only the words changed: the rest of the app's text is as it was.
        expect(
          MediaQuery.textScalerOf(tester.element(find.byType(DhikrCard).first))
              .scale(10),
          10,
        );
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('the evidence and the dhikr\'s own heading follow the size '
        'too, and pinching the evidence resizes them', (tester) async {
      await pumpAdhkarApp(
        tester,
        catalog: fixtureCatalogWithPrayer(),
        adhkarFontScale: 1.5,
      );
      await tapVisible(tester, find.text('ابدأ'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('الدليل').first);
      await tester.pumpAndSettle();
      double evidenceSize() => tester
          .widgetList<SelectableText>(find.byType(SelectableText))
          .first
          .style!
          .fontSize!;
      expect(evidenceSize(), closeTo(19 * 1.5, 0.01));
      final container = ProviderScope.containerOf(
        tester.element(find.byType(SelectableText).first),
      );
      await pinch(tester, find.byType(SelectableText).first, 100, 60);
      expect(evidenceSize(), lessThan(19 * 1.5));
      expect(
        container.read(settingsProvider).value!.adhkarFontScale,
        lessThan(1.5),
      );
    });

    testWidgets('the size kept is the size the words open at', (tester) async {
      await pumpAdhkarApp(
        tester,
        catalog: fixtureCatalogWithPrayer(),
        adhkarFontScale: 1.5,
      );
      await tapVisible(tester, find.text('ابدأ'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<Text>(words().first).style!.fontSize,
        closeTo(36, 0.01),
      );
    });
  });

  group('favourites', () {
    testWidgets('a starred list sits under "now" and is saved', (tester) async {
      final favorites = MemoryFavoritesRepository();
      await pumpAdhkarApp(
        tester,
        catalog: fixtureCatalogWithPrayer(),
        favorites: favorites,
      );
      expect(find.text('المفضلة'), findsNothing);
      // Open the adhkar, then the daily group, and star the sleep list.
      await tapVisible(tester, find.text('الأذكار'));
      await tester.pumpAndSettle();
      await tapVisible(tester, find.text('الأذكار اليومية'));
      await tester.pumpAndSettle();
      final sleepCard = find.ancestor(
        of: find.text('أذكار النوم'),
        matching: find.byType(CollectionCard),
      );
      await tester.tap(
        find.descendant(of: sleepCard, matching: find.byType(FavoriteButton)),
      );
      await tester.pumpAndSettle();
      expect(favorites.saved, ['sleep']);

      GoRouter.of(tester.element(find.byType(AdhkarGroupPage))).pop();
      await tester.pumpAndSettle();
      GoRouter.of(tester.element(find.byType(AdhkarSectionPage))).pop();
      await tester.pumpAndSettle();
      expect(find.text('المفضلة'), findsOneWidget);
      // What to say now leads, then its favourites, then the sections.
      final sectionsTop = tester.getTopLeft(find.text('الأدعية')).dy;
      final nowTop = tester.getTopLeft(find.text('المقترح الآن')).dy;
      final favoritesTop = tester.getTopLeft(find.text('المفضلة')).dy;
      expect(nowTop, lessThan(favoritesTop));
      expect(favoritesTop, lessThan(sectionsTop));
      expect(
        find.descendant(
          of: find.byType(CollectionCard),
          matching: find.text('أذكار النوم'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('one dhikr is starred where it is said, and found again', (
      tester,
    ) async {
      final favorites = MemoryFavoritesRepository();
      await pumpAdhkarApp(
        tester,
        catalog: fixtureCatalogWithPrayer(),
        favorites: favorites,
        at: AppRoute.adhkarSessionPath('after_prayer'),
      );
      Finder starOf(Finder card) =>
          find.descendant(of: card, matching: find.byType(FavoriteButton));
      await tapVisible(tester, starOf(find.byType(DhikrCard).first));
      await tester.pumpAndSettle();
      expect(favorites.saved, ['after_prayer:1']);
      // The list itself is starred apart from it.
      await tapVisible(tester, find.byType(FavoriteButton).first);
      await tester.pumpAndSettle();
      expect(favorites.saved, ['after_prayer:1', 'after_prayer']);

      final context = tester.element(find.byType(AdhkarSessionPage));
      GoRouter.of(context).go(AppRoute.tools.path);
      await tester.pumpAndSettle();
      await tapVisible(tester, find.byKey(const ValueKey('favoriteDhikrs')));
      await tester.pumpAndSettle();
      expect(find.text('أذكار بعد الصلاة'), findsOneWidget);
      await tapVisible(tester, starOf(find.byType(DhikrCard)));
      await tester.pumpAndSettle();
      expect(favorites.saved, ['after_prayer']);
      expect(find.text('لا مفضلة بعد'), findsOneWidget);
    });

    for (final (size, scale, locale) in [
      (const Size(360, 640), 2.0, 'ar'),
      (const Size(844, 390), 1.0, 'en'),
      (const Size(1280, 800), 1.3, 'ar'),
    ]) {
      testWidgets('the starred ones fit $size $scale $locale', (tester) async {
        await pumpAdhkarApp(
          tester,
          catalog: fixtureCatalogWithPrayer(),
          favorites: MemoryFavoritesRepository()
            // The last is of a list this version does not have.
            ..saved = ['after_prayer:1', 'sleep:1', 'gone:4'],
          at: AppRoute.adhkarFavorites.path,
          size: size,
          textScale: scale,
          locale: locale,
          theme: AppTheme.dark,
        );
        expect(tester.takeException(), isNull);
        expect(find.byType(DhikrCard), findsWidgets);
      });
    }

    testWidgets('the star on a starred list takes it out again', (
      tester,
    ) async {
      final favorites = MemoryFavoritesRepository()..saved = ['sleep'];
      await pumpAdhkarApp(
        tester,
        catalog: fixtureCatalogWithPrayer(),
        favorites: favorites,
      );
      expect(
        find.descendant(
          of: find.byType(CollectionCard),
          matching: find.text('أذكار النوم'),
        ),
        findsOneWidget,
      );
      final card = find.ancestor(
        of: find
            .descendant(
              of: find.byType(CollectionCard),
              matching: find.text('أذكار النوم'),
            )
            .first,
        matching: find.byType(CollectionCard),
      );
      final star = find.descendant(
        of: card,
        matching: find.byType(FavoriteButton),
      );
      await tester.ensureVisible(star);
      await tester.pumpAndSettle();
      await tester.tap(star);
      await tester.pumpAndSettle();
      expect(favorites.saved, isEmpty);
      expect(find.text('المفضلة'), findsNothing);
    });

    testWidgets('a list that is no longer in the data is ignored', (
      tester,
    ) async {
      await pumpAdhkarApp(
        tester,
        favorites: MemoryFavoritesRepository()..saved = ['gone'],
      );
      expect(tester.takeException(), isNull);
      expect(find.text('المفضلة'), findsNothing);
    });
  });

  group('search', () {
    testWidgets('a name found opens its list', (tester) async {
      await pumpAdhkarApp(tester, catalog: fixtureCatalogWithPrayer());
      await tester.tap(find.byType(InkWell).first);
      await tester.pumpAndSettle();
      expect(find.byType(ToolsSearchPage), findsOneWidget);
      expect(
        find.text('اكتب اسمًا، أو كلمات من ذكر أو دعاء أو من شرح الصلاة.'),
        findsOneWidget,
      );

      await tester.enterText(find.byType(TextField), 'النوم');

      await tester.pump(searchPause);
      await tester.pumpAndSettle();
      await tester.tap(find.text('أذكار النوم').first);
      await tester.pumpAndSettle();
      expect(find.byType(DhikrCard), findsOneWidget);
      expect(find.text('الخطوة ١ من ١'), findsOneWidget);
    });

    testWidgets('says so when nothing matches', (tester) async {
      await pumpAdhkarApp(tester);
      await tester.tap(find.byType(InkWell).first);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'ززززز');
      await tester.pump(searchPause);
      await tester.pumpAndSettle();
      expect(find.text('لا توجد نتائج'), findsOneWidget);
    });

    testWidgets('a match inside a list is found by its words', (tester) async {
      await pumpAdhkarApp(tester, catalog: fixtureCatalogWithQuran());
      await tester.tap(find.byType(InkWell).first);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'ذكر 2');
      await tester.pump(searchPause);
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('ذكر 2').last);
      await tester.pumpAndSettle();
      // The sheet opens on the dhikr the search found.
      expect(find.text('الخطوة ٢ من ٢'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the tab\'s search groups the results by section and labels '
        'each one with where it comes from', (tester) async {
      // Without the prayer guide, whose many topics would come first.
      await pumpAdhkarApp(
        tester,
        catalog: fixtureCatalogWithDuas(),
        searchPrayerGuide: false,
      );
      await tester.tap(find.byType(InkWell).first);
      await tester.pumpAndSettle();
      // In all three names.
      await tester.enterText(find.byType(TextField), 'ال');
      await tester.pump(searchPause);
      await tester.pumpAndSettle();
      final adhkar = find.widgetWithText(AppFoldHeader, 'الأذكار');
      final duas = find.widgetWithText(AppFoldHeader, 'الأدعية');
      expect(adhkar, findsOneWidget);
      expect(duas, findsOneWidget);
      // The adhkar first, as on the tab; each list under its own section.
      final adhkarTop = tester.getTopLeft(adhkar).dy;
      final duasTop = tester.getTopLeft(duas).dy;
      expect(adhkarTop, lessThan(duasTop));
      for (final list in ['أذكار الصباح', 'أذكار المساء']) {
        final top = tester.getTopLeft(find.text(list)).dy;
        expect(top, inInclusiveRange(adhkarTop, duasTop), reason: list);
      }
      expect(
        tester.getTopLeft(find.text('دعاء الركوب')).dy,
        greaterThan(duasTop),
      );
      // Each result says where it comes from.
      expect(find.widgetWithText(AppTag, 'الأذكار'), findsNWidgets(2));
      expect(find.widgetWithText(AppTag, 'الأدعية'), findsOneWidget);
    });

    for (final (section, mine, other) in [
      (AppRoute.toolsAdhkar, 'أذكار الصباح', 'دعاء الركوب'),
      (AppRoute.toolsDuas, 'دعاء الركوب', 'أذكار الصباح'),
    ]) {
      testWidgets('${section.segment}: its search finds only its own lists', (
        tester,
      ) async {
        await pumpAdhkarApp(
          tester,
          at: section.path,
          catalog: fixtureCatalogWithDuas(),
        );
        await tester.tap(find.byType(AppSearchButton));
        await tester.pumpAndSettle();
        expect(find.byType(ToolsSearchPage), findsOneWidget);
        await tester.enterText(find.byType(TextField), 'ال');
        await tester.pump(searchPause);
        await tester.pumpAndSettle();
        expect(find.text(mine), findsOneWidget);
        expect(find.text(other), findsNothing);
        // One section: nothing to tell apart.
        expect(find.byType(AppFoldHeader), findsNothing);
        expect(find.byType(AppTag), findsNothing);
      });
    }
  });

  group('reminders that are on from the start', () {
    testWidgets('the Friday reminder shows on; where notifications are off '
        'the page says so in red and asks only from its button', (
      tester,
    ) async {
      final scheduler = await pumpAdhkarApp(
        tester,
        allowNotifications: false,
        weeklyReminders: [_kahfOn],
      );
      await tapVisible(tester, find.text('التذكيرات'));
      await tester.pumpAndSettle();
      // Opening the page asks for nothing: it only says why, in a dialog.
      expect(scheduler.permissionRequests, 0);
      expect(find.byType(AppPrompt), findsOneWidget);
      await tester.tap(find.text('لاحقًا'));
      await tester.pumpAndSettle();
      final notice = find.textContaining('الإشعارات مغلقة');
      expect(notice, findsOneWidget);
      expect(
        tester.widget<Text>(notice).style?.color,
        AppTheme.light.colorScheme.error,
      );
      await tester.tap(find.text('السماح بالإشعارات'));
      await tester.pumpAndSettle();
      expect(scheduler.permissionRequests, 1);
      // Refused: from then on the button opens the settings.
      expect(find.text('فتح إعدادات التطبيق'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('when notifications are allowed there is nothing to warn '
        'about', (tester) async {
      await pumpAdhkarApp(tester, weeklyReminders: [_kahfOn]);
      await tapVisible(tester, find.text('التذكيرات'));
      await tester.pumpAndSettle();
      expect(find.text('سورة الكهف'), findsOneWidget);
      expect(find.textContaining('الإشعارات مغلقة'), findsNothing);
    });
  });

  group('sunnah fasts on the reminders page', () {
    testWidgets('each fast is on, says when it comes next, and can be turned '
        'off; the time is the evening before', (tester) async {
      final fasting = MemoryFastingRepository();
      final scheduler = await pumpAdhkarApp(tester, fasting: fasting);
      await tapVisible(tester, find.text('التذكيرات'));
      await tester.pumpAndSettle();
      await _scrollTo(tester, find.text('صيام السنة'));
      expect(find.textContaining('تقويم أم القرى'), findsOneWidget);
      for (final title in [
        'الاثنين والخميس',
        'الأيام البيض',
        'يوم عرفة',
        'تاسوعاء وعاشوراء',
        'ست من شوال',
      ]) {
        expect(find.text(title), findsOneWidget, reason: title);
      }
      // Each says when it comes next.
      expect(find.textContaining('القادم: '), findsNWidgets(5));
      // Thursday 8 October 2026, nine in the morning: Monday is next.
      expect(
        find.descendant(
          of: find.ancestor(
            of: find.text('الاثنين والخميس'),
            matching: find.byType(ListTile),
          ),
          matching: find.textContaining('القادم: الاثنين'),
        ),
        findsOneWidget,
      );
      expect(scheduler.once.keys.where(FastingPlan.owns), isNotEmpty);

      await tapVisible(tester, _switchOf('الاثنين والخميس'));
      await tester.pumpAndSettle();
      expect(
        fasting.settings.fasts,
        isNot(contains(SunnahFast.mondayThursday)),
      );
      await tapVisible(tester, find.text('الاثنين والخميس'));
      await tester.pumpAndSettle();
      await _scrollTo(tester, find.text('وقت التذكير').last);
      // Nine in the evening, in the app's digits.
      expect(find.textContaining('٩:٠٠'), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    for (final (name, size, scale, locale, theme) in [
      ('compact, large text', const Size(320, 640), 2.0, 'ar', null),
      ('English, dark', const Size(390, 844), 1.0, 'en', AppTheme.dark),
      ('expanded', const Size(1100, 800), 1.0, 'ar', null),
    ]) {
      testWidgets('the section fits: $name', (tester) async {
        await pumpAdhkarApp(
          tester,
          size: size,
          textScale: scale,
          locale: locale,
          theme: theme,
          fasting: MemoryFastingRepository(),
        );
        final entry = find.text(locale == 'ar' ? 'التذكيرات' : 'Reminders');
        await tester.scrollUntilVisible(
          entry,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tapVisible(tester, entry);
        await tester.pumpAndSettle();
        final title = find.text(
          locale == 'ar' ? 'ست من شوال' : 'Six days of Shawwal',
        );
        await _scrollTo(tester, title);
        expect(title, findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('after-prayer reminders on the reminders page', () {
    testWidgets('on: asks for notifications and location, then shows choices', (
      tester,
    ) async {
      final location = FakeLocationSource(
        requestResult: PrayerPlace(30.04, 31.24),
      );
      final scheduler = await pumpAdhkarApp(tester, location: location);
      await tapVisible(tester, find.text('التذكيرات'));
      await tester.pumpAndSettle();
      await _scrollTo(tester, find.text('بعد كل صلاة'));
      expect(find.text('بعد كل صلاة'), findsOneWidget);
      expect(find.text('التذكير بعد الصلاة'), findsNothing);

      // The switch for the reminder after each prayer, under the fasts.
      await _scrollTo(tester, find.text('ذكّرني بعد كل صلاة'));
      await tapVisible(tester, _switchOf('ذكّرني بعد كل صلاة'));
      await tester.pumpAndSettle();
      expect(location.requests, 1);
      expect(scheduler.once, isNotEmpty);
      expect(find.text('التذكير بعد الصلاة'), findsOneWidget);
      // The method and the time alerts live on the prayer times page.
      expect(find.text('طريقة الحساب'), findsNothing);
    });

    testWidgets('says why when location is refused', (tester) async {
      final scheduler = await pumpAdhkarApp(
        tester,
        location: FakeLocationSource(),
      );
      await tapVisible(tester, find.text('التذكيرات'));
      await tester.pumpAndSettle();
      // The switch for the reminder after each prayer, under the fasts.
      await _scrollTo(tester, find.text('ذكّرني بعد كل صلاة'));
      await tapVisible(tester, _switchOf('ذكّرني بعد كل صلاة'));
      await tester.pumpAndSettle();
      expect(scheduler.once, isEmpty);
      expect(find.textContaining('الموقع متوقف'), findsOneWidget);
      expect(find.text('طريقة الحساب'), findsNothing);
    });
  });

  group('Quran dhikr', () {
    testWidgets('shows the isti\'adha and the verified ayah, and cites it', (
      tester,
    ) async {
      await pumpAdhkarApp(tester, catalog: fixtureCatalogWithQuran());
      await tapVisible(tester, find.text('ابدأ'));
      await tester.pumpAndSettle();
      // The isti'adha on a line of its own, centred; the ayah under it,
      // stretched to the full line as in the Mushaf.
      final formula = tester.widget<Text>(find.text(Recitation.istiadha));
      expect(formula.textAlign, TextAlign.center);
      final quran = ProviderScope.containerOf(
        tester.element(find.byType(DhikrCard)),
      ).read(quranTextProvider).value!;
      final ayah = tester.widget<Text>(
        find.textContaining(quran.mushaf(const AyahRef(2, 255))),
      );
      expect(ayah.textAlign, TextAlign.justify);
      // As in the Mushaf: no quotation brackets, and the ayah ends in its
      // number in the accent colour.
      final spans = ayah.textSpan! as TextSpan;
      expect(spans.toPlainText(), isNot(contains('﴿')));
      final mark = spans.children!.last as TextSpan;
      expect(mark.text, endsWith(quran.mark(const AyahRef(2, 255))!));
      expect(
        mark.style?.color,
        Theme.of(tester.element(find.byType(DhikrCard))).colorScheme.primary,
      );
      // The Quran in the Quran's own font, not the font of the duas.
      expect(ayah.style?.fontFamily, AppTokens.mushafFontFamily);
      expect(formula.style?.fontFamily, AppTokens.mushafFontFamily);
      expect(
        tester.getTopLeft(find.text(Recitation.istiadha)).dy,
        lessThan(
          tester
              .getTopLeft(
                find.textContaining(quran.mushaf(const AyahRef(2, 255))),
              )
              .dy,
        ),
      );

      await tester.tap(find.text('الدليل').first);
      await tester.pumpAndSettle();
      expect(find.text('من القرآن'), findsOneWidget);
      expect(find.textContaining('٢٥٥'), findsWidgets);
      expect(find.text('رواه النسائي'), findsOneWidget);
    });

    testWidgets('a surah\'s name between its rules wraps on a narrow phone '
        'at the largest text sizes', (tester) async {
      await pumpAdhkarApp(
        tester,
        catalog: const AdhkarCatalog(
          [
            AdhkarCollection(
              id: 'quls',
              titles: {'ar': 'المعوذات', 'en': 'The Quls'},
              icon: AdhkarIcon.generic,
              group: kDaily,
              entries: [
                Dhikr(
                  order: 1,
                  text: '',
                  repeat: 3,
                  repeatLabel: 'ثلاث مرات',
                  source: 'رواه أبو داود',
                  variant: 0,
                  quran: QuranPassage(
                    recited: false,
                    spans: [
                      AyahSpan(surah: 112, from: 1, to: 4),
                      AyahSpan(surah: 113, from: 1, to: 5),
                      AyahSpan(surah: 114, from: 1, to: 6),
                    ],
                  ),
                ),
              ],
            ),
          ],
          groups: [kDaily],
        ),
        size: const Size(320, 640),
        textScale: 2,
        adhkarFontScale: AppSettings.maxReaderFontScale,
      );
      await tapVisible(tester, find.text('ابدأ'));
      await tester.pumpAndSettle();
      expect(find.text(Recitation.surahTitle('الإخلاص')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('iOS glass chrome lays out without error', (tester) async {
    await pumpAdhkarApp(
      tester,
      theme: AppTheme.light.copyWith(platform: TargetPlatform.iOS),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('أذكار الصباح'), findsOneWidget);
    await tapVisible(tester, find.text('ابدأ'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  group('vibration', () {
    final original = Haptics.backend;
    late RecordingHaptics recorder;
    final originalSounds = CountSounds.backend;
    late RecordingCountSounds sounds;

    setUp(() {
      recorder = RecordingHaptics();
      Haptics.backend = recorder;
      Haptics.enabled = true;
      sounds = RecordingCountSounds();
      CountSounds.backend = sounds;
      CountSounds.enabled = false;
    });

    tearDown(() {
      Haptics.backend = original;
      Haptics.enabled = true;
      CountSounds.backend = originalSounds;
      CountSounds.enabled = false;
    });

    testWidgets('its sounds follow the same moments once they are on', (
      tester,
    ) async {
      CountSounds.enabled = true;
      await pumpAdhkarApp(tester);
      await tapVisible(tester, find.text('ابدأ'));
      await tester.pumpAndSettle();
      for (final label in ['٠ من ١', '٠ من ٣', '١ من ٣', '٢ من ٣']) {
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
      }
      expect(sounds.calls, [
        CountSound.step,
        CountSound.tick,
        CountSound.tick,
        CountSound.done,
      ]);
    });

    testWidgets(
      'a tick for a repeat, a firm pulse when a dhikr is done, two at the end',
      (tester) async {
        await pumpAdhkarApp(tester);
        await tapVisible(tester, find.text('ابدأ'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('٠ من ١'));
        await tester.pumpAndSettle();
        expect(recorder.calls, ['step']);

        await tester.tap(find.text('٠ من ٣'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('١ من ٣'));
        await tester.pumpAndSettle();
        expect(recorder.calls, ['step', 'tick', 'tick']);

        await tester.tap(find.text('٢ من ٣'));
        await tester.pumpAndSettle();
        expect(recorder.calls, ['step', 'tick', 'tick', 'celebrate']);
      },
    );

    testWidgets('nothing when the person turned vibration off', (tester) async {
      Haptics.enabled = false;
      await pumpAdhkarApp(tester);
      await tapVisible(tester, find.text('ابدأ'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('٠ من ١'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('٠ من ٣'));
      await tester.pumpAndSettle();
      expect(recorder.calls, isEmpty);
      expect(sounds.calls, isEmpty, reason: 'off until turned on');
      // The count still went up.
      expect(find.text('١ من ٣'), findsOneWidget);
    });
  });

  group('list page', () {
    testWidgets('counts a dhikr, finishes the list, and can start over', (
      tester,
    ) async {
      await pumpAdhkarApp(tester);
      await openList(tester);
      await tester.pumpAndSettle();

      expect(find.text('ذكر 1'), findsOneWidget);
      expect(find.text('٠ من ٢'), findsOneWidget);
      expect(find.text('٠ من ١'), findsOneWidget);

      await tester.tap(find.text('٠ من ١'));
      await tester.pumpAndSettle();
      expect(find.text('١ من ٢'), findsOneWidget);
      expect(find.text('تم'), findsOneWidget);

      for (var i = 0; i < 3; i++) {
        await tester.tap(find.textContaining(' من ٣'));
        await tester.pumpAndSettle();
      }
      expect(find.text('تقبّل الله منك'), findsOneWidget);
      expect(find.text('أتممت أذكار الصباح لليوم.'), findsOneWidget);

      await tester.tap(find.text('ابدأ من جديد'));
      await tester.pumpAndSettle();
      expect(find.text('تقبّل الله منك'), findsNothing);
      expect(find.text('٠ من ٢'), findsOneWidget);
    });

    testWidgets('undo takes one repeat back', (tester) async {
      await pumpAdhkarApp(tester);
      await openList(tester);
      await tester.pumpAndSettle();
      await tester.tap(find.text('٠ من ٣'));
      await tester.pumpAndSettle();
      expect(find.text('١ من ٣'), findsOneWidget);
      await tester.tap(find.text('تراجع عن مرة'));
      await tester.pumpAndSettle();
      expect(find.text('٠ من ٣'), findsOneWidget);
    });

    testWidgets('a finished dhikr can still take one repeat back', (
      tester,
    ) async {
      await pumpAdhkarApp(tester);
      await openList(tester);
      await tester.pumpAndSettle();
      for (final label in ['٠ من ٣', '١ من ٣', '٢ من ٣']) {
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
      }
      expect(find.text('٢ من ٣'), findsNothing);
      // Both ways back are offered: one repeat, or the whole dhikr.
      expect(find.text('إعادة هذا الذكر'), findsOneWidget);
      await tester.tap(find.text('تراجع عن مرة'));
      await tester.pumpAndSettle();
      expect(find.text('٢ من ٣'), findsOneWidget);
    });

    testWidgets('the evidence sheet shows the source and the virtue', (
      tester,
    ) async {
      await pumpAdhkarApp(tester);
      await openList(tester);
      await tester.pumpAndSettle();
      await tester.tap(find.text('الدليل').first);
      await tester.pumpAndSettle();
      expect(find.text('المصدر 1'), findsOneWidget);
      expect(find.text('فضل'), findsOneWidget);
      expect(find.text('الفضل'), findsOneWidget);
    });

    testWidgets('a dua with no evidence shows no evidence button', (
      tester,
    ) async {
      await pumpAdhkarApp(
        tester,
        catalog: AdhkarCatalog(
          [
            AdhkarCollection(
              id: 'ride',
              titles: const {'ar': 'دعاء الركوب'},
              icon: AdhkarIcon.travel,
              group: kTravel,
              entries: [dhikr(1, evidence: false), dhikr(2)],
            ),
          ],
          groups: [kTravel],
        ),
      );
      await openList(tester, id: 'ride');
      expect(find.text('ذكر 1'), findsOneWidget);
      expect(find.text('ذكر 2'), findsOneWidget);
      // Only the dua that has evidence offers it.
      expect(find.text('الدليل'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('an unknown collection id shows the error state', (
      tester,
    ) async {
      await pumpAdhkarApp(tester);
      GoRouter.of(tester.element(find.byType(ToolsPage))).push('/adhkar/nope');
      await tester.pumpAndSettle();
      expect(find.text('تعذّر تحميل الأذكار. حاول مرة أخرى.'), findsOneWidget);
    });

    testWidgets('English session has no layout error at text scale 2', (
      tester,
    ) async {
      await pumpAdhkarApp(
        tester,
        locale: 'en',
        textScale: 2,
        size: const Size(320, 640),
      );
      await openList(tester);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Evidence'), findsWidgets);
    });
  });

  group('reminders', () {
    testWidgets('turning one on asks permission and schedules it', (
      tester,
    ) async {
      // No weekly reminder, so what is scheduled is this one alone.
      final scheduler = await pumpAdhkarApp(tester, weeklyReminders: const []);
      await tapVisible(tester, find.text('التذكيرات'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(Switch).first);
      await tester.pumpAndSettle();
      expect(scheduler.permissionRequests, 1);
      expect(scheduler.scheduled, hasLength(1));
      // Its notification has a button to these settings.
      expect(scheduler.scheduled.values.single.settingsLabel, 'الإعدادات');
      expect(find.text('وقت التذكير'), findsOneWidget);
    });

    testWidgets('says why when notifications are not allowed', (tester) async {
      final scheduler = await pumpAdhkarApp(
        tester,
        allowNotifications: false,
        weeklyReminders: const [],
      );
      await tapVisible(tester, find.text('التذكيرات'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(Switch).first);
      await tester.pumpAndSettle();
      // Said in a dialog too, with the way to allow them.
      expect(find.byType(AppPrompt), findsOneWidget);
      await tester.tap(find.text('لاحقًا'));
      await tester.pumpAndSettle();
      expect(scheduler.scheduled, isEmpty);
      expect(find.textContaining('الإشعارات مغلقة'), findsOneWidget);
      expect(find.text('وقت التذكير'), findsNothing);
    });
  });
}
