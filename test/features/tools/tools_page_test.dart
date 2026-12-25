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
    testWidgets('Arabic RTL on a phone: six tiles, three across, the first '
        'on the right, a row of one size', (tester) async {
      await pumpAdhkarApp(tester, size: const Size(390, 1400));
      expect(
        Directionality.of(tester.element(find.byType(ToolsPage))),
        TextDirection.rtl,
      );
      final tiles = [for (final finder in _gridTiles) tester.getRect(finder)];
      // Prayer guide, adhkar and duas; tasbih, lessons and forty hadith.
      expect(tiles.map((r) => r.top).toSet(), hasLength(2));
      for (var row = 0; row < 2; row++) {
        final three = tiles.sublist(row * 3, row * 3 + 3);
        for (final tile in three) {
          expect(tile.width, closeTo(three.first.width, 0.5));
          expect(tile.height, closeTo(three.first.height, 0.5));
        }
        expect(three.map((r) => r.top).toSet(), hasLength(1));
        expect(three[0].center.dx, greaterThan(three[1].center.dx));
        expect(three[1].center.dx, greaterThan(three[2].center.dx));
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
      await scrollToFind(tester, _tile(ToolsSection.duas));
      expect(
        tester.getCenter(_tile(ToolsSection.prayer)).dx,
        lessThan(tester.getCenter(_tile(ToolsSection.adhkar)).dx),
      );
      expect(
        tester.getCenter(_tile(ToolsSection.adhkar)).dx,
        lessThan(tester.getCenter(_tile(ToolsSection.duas)).dx),
      );
    });

    for (final (name, size, rows) in [
      ('compact: two rows of three', const Size(320, 640), 2),
      ('medium: one row of six', const Size(700, 900), 1),
      ('expanded: one row of six', const Size(1100, 800), 1),
    ]) {
      testWidgets(name, (tester) async {
        await pumpAdhkarApp(tester, size: size);
        expect(tester.takeException(), isNull);
        await scrollToFind(tester, _gridTiles.last);
        final tops = {
          for (final tile in _gridTiles) tester.getTopLeft(tile).dy,
        };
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
      // What is above them pushes the tiles down the tab.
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
      testWidgets('$name: the features lead, then what to read now, then the '
          'sections', (tester) async {
        await pumpAdhkarApp(tester, size: size);
        expect(tester.takeException(), isNull);
        final features = tester
            .getTopLeft(find.byKey(const ValueKey(ToolsFeature.mosques)))
            .dy;
        final now = tester.getTopLeft(find.byType(CollectionCard).first).dy;
        final sections = tester.getTopLeft(_tile(ToolsSection.prayer)).dy;
        expect(features, lessThan(now));
        expect(now, lessThan(sections));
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
    testWidgets('the lessons are in the grid and open their page', (
      tester,
    ) async {
      await pumpAdhkarApp(tester, size: const Size(390, 1400));
      await tester.tap(find.byKey(const ValueKey(ToolsFeature.teaching)));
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
        await pumpAdhkarApp(tester);
        final row = find.byKey(ValueKey(feature));
        await tapVisible(tester, row);
        await tester.pumpAndSettle();
        expect(find.text(feature.route.name), findsOneWidget, reason: title);
      });
    }

    testWidgets('are on the screen at once, with nothing to unfold', (
      tester,
    ) async {
      await pumpAdhkarApp(tester);
      for (final feature in ToolsFeature.shortcuts) {
        final tile = find.byKey(ValueKey(feature));
        expect(tile.hitTestable(), findsOneWidget, reason: feature.name);
        expect(tester.getBottomLeft(tile).dy, lessThan(500));
      }
    });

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
