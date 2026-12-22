import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/app/router.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/core/search/search_query.dart';
import 'package:mre_quran/core/widgets/app_search_button.dart';
import 'package:mre_quran/core/widgets/app_fold_header.dart';
import 'package:mre_quran/core/widgets/app_tag.dart';
import 'package:mre_quran/features/adhkar/presentation/adhkar_section_page.dart';
import 'package:mre_quran/features/adhkar/presentation/collection_card.dart';
import 'package:mre_quran/features/arbaeen/presentation/arbaeen_page.dart';
import 'package:mre_quran/features/prayer_guide/presentation/prayer_guide_page.dart';
import 'package:mre_quran/features/tasbih/presentation/tasbih_page.dart';
import 'package:mre_quran/features/teaching/presentation/teaching_page.dart';
import 'package:mre_quran/features/tools/domain/tools_feature.dart';
import 'package:mre_quran/features/tools/domain/tools_section.dart';
import 'package:mre_quran/features/tools/presentation/tools_feature_view.dart';
import 'package:mre_quran/features/tools/presentation/tools_page.dart';
import 'package:mre_quran/features/tools/presentation/tools_search_page.dart';

import '../../helpers/adhkar_app.dart';
import '../../helpers/adhkar_fixtures.dart';
import '../../helpers/memory_settings_repository.dart';

/// The tile of [section] on the tab.
Finder _tile(ToolsSection section) => find.byKey(ValueKey(section));

/// The tiles of the grid, in the order they are shown.
final List<Finder> _gridTiles = [
  for (final section in ToolsSection.pages) _tile(section),
  for (final feature in ToolsFeature.tiled) find.byKey(ValueKey(feature)),
];

void main() {
  group('the sections grid', () {
    testWidgets('Arabic RTL on a phone: six tiles, two across, the first on '
        'the right, the two of a row of one size', (tester) async {
      await pumpAdhkarApp(tester);
      expect(
        Directionality.of(tester.element(find.byType(ToolsPage))),
        TextDirection.rtl,
      );
      final tiles = [for (final finder in _gridTiles) tester.getRect(finder)];
      // Prayer guide and adhkar, duas and tasbih, lessons and forty hadith.
      expect(tiles.map((r) => r.top).toSet(), hasLength(3));
      for (final tile in tiles) {
        expect(tile.width, tiles.first.width);
      }
      for (var row = 0; row < 3; row++) {
        // The two of a row are of one height, so no row ends in a gap.
        expect(tiles[row * 2].size, tiles[row * 2 + 1].size);
        expect(
          tiles[row * 2].center.dx,
          greaterThan(tiles[row * 2 + 1].center.dx),
        );
        expect(tiles[row * 2].top, tiles[row * 2 + 1].top);
      }
      for (final label in [
        'دليل الصلاة',
        'الأذكار',
        'الأدعية',
        'المسبحة',
        'تحفيظ الصغار',
        'الأربعون النووية',
      ]) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      expect(find.text('ابحث في الأذكار والأدعية والصلاة'), findsOneWidget);
    });

    testWidgets('English LTR: the first of a row on the left', (tester) async {
      await pumpAdhkarApp(tester, locale: 'en');
      expect(
        Directionality.of(tester.element(find.byType(ToolsPage))),
        TextDirection.ltr,
      );
      for (final label in [
        'Prayer guide',
        'Adhkar',
        'Duas',
        'Tasbih',
        'Forty Hadith of an-Nawawi',
      ]) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      // Left to right: the first of each row on the left.
      expect(
        tester.getCenter(_tile(ToolsSection.prayer)).dx,
        lessThan(tester.getCenter(_tile(ToolsSection.adhkar)).dx),
      );
      expect(
        tester.getCenter(_tile(ToolsSection.duas)).dx,
        lessThan(
          tester.getCenter(find.byKey(const ValueKey(ToolsFeature.tasbih))).dx,
        ),
      );
    });

    for (final (name, size, rows) in [
      ('compact: three rows of two', const Size(320, 640), 3),
      ('medium: two rows of three', const Size(700, 900), 2),
      ('expanded: two rows of three', const Size(1100, 800), 2),
    ]) {
      testWidgets(name, (tester) async {
        await pumpAdhkarApp(tester, size: size);
        expect(tester.takeException(), isNull);
        final tops = <double>{};
        for (final tile in _gridTiles) {
          await scrollToFind(tester, tile);
          tops.add(tester.getTopLeft(tile).dy);
        }
        expect(tops, hasLength(rows));
      });
    }

    testWidgets('large text and dark mode lay out without error', (
      tester,
    ) async {
      await pumpAdhkarApp(
        tester,
        size: const Size(320, 640),
        textScale: 2,
        theme: AppTheme.dark,
      );
      expect(tester.takeException(), isNull);
      // The suggestion above them pushes the tiles down the tab.
      for (final section in ToolsSection.pages) {
        await scrollToFind(tester, _tile(section));
        expect(_tile(section), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('iOS glass lays out without error', (tester) async {
      await pumpAdhkarApp(
        tester,
        theme: AppTheme.light.copyWith(platform: TargetPlatform.iOS),
      );
      expect(tester.takeException(), isNull);
      expect(_tile(ToolsSection.duas), findsOneWidget);
    });

    testWidgets('a screen reader hears each tile as a button by its name', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pumpAdhkarApp(tester);
      expect(
        tester.getSemantics(_tile(ToolsSection.duas)),
        isSemantics(label: 'الأدعية', isButton: true, hasTapAction: true),
      );
      semantics.dispose();
    });
  });

  group('the order of the tab', () {
    for (final (name, size) in [
      ('compact', const Size(320, 2400)),
      ('medium', const Size(700, 2400)),
      ('expanded', const Size(1100, 2400)),
    ]) {
      // Tall, so the whole tab is built and its order can be read.
      testWidgets('$name: what to read now leads, then the sections, then '
          'the features', (tester) async {
        await pumpAdhkarApp(
          tester,
          size: size,
          settings: MemorySettingsRepository(),
        );
        expect(tester.takeException(), isNull);
        final now = tester.getTopLeft(find.byType(CollectionCard).first).dy;
        final sections = tester.getTopLeft(_tile(ToolsSection.prayer)).dy;
        final features = tester
            .getTopLeft(find.byKey(const ValueKey('toolsFeaturesHeader')))
            .dy;
        expect(now, lessThan(sections));
        expect(sections, lessThan(features));
        expect(find.text('المقترح الآن'), findsOneWidget);
      });
    }
  });

  group('each tile opens its section', () {
    testWidgets('the prayer opens the prayer guide', (tester) async {
      await pumpAdhkarApp(tester);
      await tester.tap(_tile(ToolsSection.prayer));
      await tester.pumpAndSettle();
      expect(find.byType(PrayerGuidePage), findsOneWidget);
    });

    for (final (section, title) in [
      (ToolsSection.adhkar, 'الأذكار'),
      (ToolsSection.duas, 'الأدعية'),
    ]) {
      testWidgets('the ${section.name} open their own section', (tester) async {
        await pumpAdhkarApp(tester);
        await tapVisible(tester, _tile(section));
        await tester.pumpAndSettle();
        final page = tester.widget<AdhkarSectionPage>(
          find.byType(AdhkarSectionPage),
        );
        expect(page.section.name, section.name);
        // The bar names the section.
        expect(find.text(title), findsOneWidget);
      });
    }
  });

  group('the features', () {
    testWidgets('the lessons are in the grid, above the folded features', (
      tester,
    ) async {
      final settings = MemorySettingsRepository();
      await pumpAdhkarApp(
        tester,
        settings: settings,
        size: const Size(390, 1400),
      );
      final lessons = find.byKey(const ValueKey(ToolsFeature.teaching));
      final header = find.byKey(const ValueKey('toolsFeaturesHeader'));
      expect(
        tester.getBottomLeft(lessons).dy,
        lessThan(tester.getTopLeft(header).dy),
      );
      await tester.tap(header);
      await tester.pumpAndSettle();
      expect(lessons, findsOneWidget);
      await tester.tap(lessons);
      await tester.pumpAndSettle();
      expect(find.byType(TeachingPage), findsOneWidget);
    });

    testWidgets('the tasbih is in the grid and opens its page', (tester) async {
      await pumpAdhkarApp(tester, size: const Size(390, 1400));
      final tasbih = find.byKey(const ValueKey(ToolsFeature.tasbih));
      expect(tasbih, findsOneWidget);
      await tester.tap(tasbih);
      await tester.pumpAndSettle();
      expect(find.byType(TasbihPage), findsOneWidget);
    });

    testWidgets('the forty hadith are in the grid and open their page', (
      tester,
    ) async {
      await pumpAdhkarApp(tester, size: const Size(390, 1400));
      final hadith = find.byKey(const ValueKey(ToolsFeature.arbaeen));
      expect(hadith, findsOneWidget);
      await tester.tap(hadith);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(ArbaeenPage), findsOneWidget);
    });

    for (final (feature, title) in [
      (ToolsFeature.mosques, 'أقرب مسجد'),
      (ToolsFeature.qibla, 'القبلة'),
      (ToolsFeature.prayerAlarms, 'منبهات الصلاة'),
      (ToolsFeature.prayerCalendar, 'تقويم الصلاة'),
      (ToolsFeature.listen, 'الاستماع للقرآن'),
    ]) {
      testWidgets('$title is on the tab and opens its page', (tester) async {
        await pumpAdhkarApp(tester, settings: MemorySettingsRepository());
        final row = find.byKey(ValueKey(feature));
        await tapVisible(tester, row);
        await tester.pumpAndSettle();
        expect(find.text(feature.route.name), findsOneWidget, reason: title);
      });
    }

    testWidgets('sit under the sections, and fold away; the fold is saved', (
      tester,
    ) async {
      final settings = MemorySettingsRepository();
      // Tall, so the features under the lessons are built.
      const tall = Size(390, 1400);
      await pumpAdhkarApp(tester, settings: settings, size: tall);
      final mosques = find.byKey(const ValueKey(ToolsFeature.mosques));
      expect(
        tester.getTopLeft(mosques).dy,
        greaterThan(tester.getBottomLeft(_tile(ToolsSection.adhkar)).dy),
      );
      final header = find.byKey(const ValueKey('toolsFeaturesHeader'));
      expect(
        tester.getSemantics(header),
        matchesSemantics(
          label: 'المزايا',
          isButton: true,
          hasExpandedState: true,
          isExpanded: true,
          hasTapAction: true,
        ),
      );
      await tester.tap(header);
      await tester.pumpAndSettle();
      expect(mosques, findsNothing);
      expect(settings.settings.toolsFeaturesOpen, isFalse);
      // Opened again, the tab remembers.
      await pumpAdhkarApp(tester, settings: settings, size: tall);
      expect(mosques, findsNothing);
      await tester.tap(header);
      await tester.pumpAndSettle();
      expect(mosques, findsOneWidget);
      expect(settings.settings.toolsFeaturesOpen, isTrue);
    });

    for (final (locale, title, rtl) in [
      ('ar', 'المزايا', true),
      ('en', 'Features', false),
    ]) {
      testWidgets('the fold header is a card with its chevron at the end: '
          '$locale', (tester) async {
        await pumpAdhkarApp(
          tester,
          locale: locale,
          size: const Size(390, 1400),
        );
        final header = find.byKey(const ValueKey('toolsFeaturesHeader'));
        final card = find.descendant(
          of: header,
          matching: find.byType(Material),
        );
        expect(card, findsWidgets);
        final material = tester.widget<Material>(card.first);
        expect(material.clipBehavior, Clip.antiAlias);
        expect(material.shape, isA<RoundedRectangleBorder>());
        final chevron = find.descendant(
          of: header,
          matching: find.byIcon(Icons.expand_more),
        );
        final words = find.descendant(of: header, matching: find.text(title));
        final box = tester.getRect(header);
        if (rtl) {
          expect(tester.getCenter(chevron).dx, lessThan(box.left + 48));
          expect(
            tester.getCenter(chevron).dx,
            lessThan(tester.getCenter(words).dx),
          );
        } else {
          expect(tester.getCenter(chevron).dx, greaterThan(box.right - 48));
          expect(
            tester.getCenter(chevron).dx,
            greaterThan(tester.getCenter(words).dx),
          );
        }
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('the search finds them by the words people use', (
      tester,
    ) async {
      await pumpAdhkarApp(tester);
      await tester.tap(find.byType(AppSearchButton));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'جامع');
      await tester.pump(searchPause);
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppFoldHeader, 'المزايا'), findsOneWidget);
      await tester.tap(find.text('أقرب مسجد'));
      await tester.pumpAndSettle();
      expect(find.text(AppRoute.mosques.name), findsOneWidget);
    });

    testWidgets('lay out in English, in the dark, with large text', (
      tester,
    ) async {
      await pumpAdhkarApp(
        tester,
        locale: 'en',
        size: const Size(320, 640),
        textScale: 2,
        theme: AppTheme.dark,
        settings: MemorySettingsRepository(),
      );
      await tapVisible(
        tester,
        find.byKey(const ValueKey(ToolsFeature.mosques)),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text(AppRoute.mosques.name), findsOneWidget);
    });
  });

  testWidgets('Arabic RTL: the search waits for typing to pause, then groups '
      'the results under their sections; clearing shows the prompt at once', (
    tester,
  ) async {
    await pumpAdhkarApp(
      tester,
      catalog: fixtureCatalogWithDuas(),
      searchPrayerGuide: false,
    );
    await tester.tap(find.byType(AppSearchButton));
    await tester.pumpAndSettle();
    const prompt = 'اكتب اسمًا، أو كلمات من ذكر أو دعاء أو من شرح الصلاة.';
    final field = find.byType(TextField);
    await tester.enterText(field, 'ا');
    await tester.pump(searchPause ~/ 2);
    await tester.enterText(field, 'ال');
    await tester.pump(searchPause ~/ 2);
    // Still typing: nothing searched yet.
    expect(find.byType(AppFoldHeader), findsNothing);
    expect(find.text(prompt), findsOneWidget);
    await tester.pump(searchPause ~/ 2);
    await tester.pumpAndSettle();
    final adhkar = find.widgetWithText(AppFoldHeader, 'الأذكار');
    final duas = find.widgetWithText(AppFoldHeader, 'الأدعية');
    expect(Directionality.of(tester.element(adhkar)), TextDirection.rtl);
    // The adhkar first, as on the tab, each list under its own section.
    expect(tester.getTopLeft(adhkar).dy, lessThan(tester.getTopLeft(duas).dy));
    for (final title in ['أذكار الصباح', 'أذكار المساء']) {
      final top = tester.getTopLeft(find.text(title)).dy;
      expect(top, greaterThan(tester.getTopLeft(adhkar).dy), reason: title);
      expect(top, lessThan(tester.getTopLeft(duas).dy), reason: title);
    }
    expect(
      tester.getTopLeft(find.text('دعاء الركوب')).dy,
      greaterThan(tester.getTopLeft(duas).dy),
    );
    await tester.enterText(field, '');
    await tester.pump();
    expect(find.byType(AppFoldHeader), findsNothing);
    expect(find.text(prompt), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('each section of the search folds away and opens again', (
    tester,
  ) async {
    await pumpAdhkarApp(
      tester,
      catalog: fixtureCatalogWithDuas(),
      searchPrayerGuide: false,
    );
    await tester.tap(find.byType(AppSearchButton));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'ال');
    await tester.pump(searchPause);
    await tester.pumpAndSettle();
    final adhkar = find.widgetWithText(AppFoldHeader, 'الأذكار');
    expect(find.text('أذكار الصباح'), findsOneWidget);
    expect(
      tester.getSemantics(adhkar),
      matchesSemantics(
        label: 'الأذكار, ${tester.widget<AppFoldHeader>(adhkar).count}',
        isButton: true,
        hasExpandedState: true,
        isExpanded: true,
        hasTapAction: true,
      ),
    );
    await tester.tap(adhkar);
    await tester.pumpAndSettle();
    expect(find.text('أذكار الصباح'), findsNothing);
    // The other section is untouched.
    expect(find.text('دعاء الركوب'), findsOneWidget);
    await tester.tap(adhkar);
    await tester.pumpAndSettle();
    expect(find.text('أذكار الصباح'), findsOneWidget);
  });

  testWidgets('the search lays out in English, in the dark, with large text', (
    tester,
  ) async {
    await pumpAdhkarApp(
      tester,
      locale: 'en',
      size: const Size(320, 640),
      textScale: 2,
      theme: AppTheme.dark,
      catalog: fixtureCatalogWithDuas(),
    );
    await tester.tap(find.byType(AppSearchButton));
    await tester.pumpAndSettle();
    expect(find.byType(ToolsSearchPage), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'ing');
    await tester.pump(searchPause);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    // "Morning adhkar", "Evening adhkar", "Riding": English titles, each
    // labelled with its section.
    expect(find.widgetWithText(AppTag, 'Adhkar'), findsWidgets);
    await tester.dragUntilVisible(
      find.text('Riding'),
      find.byType(ListView),
      const Offset(0, -200),
    );
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppTag, 'Duas'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
