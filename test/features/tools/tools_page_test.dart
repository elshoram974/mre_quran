import 'package:mre_quran/features/tools/domain/tools_search.dart';
import 'package:mre_quran/features/tools/application/tools_feature_search.dart';
import 'package:mre_quran/features/ayah_video/application/ayah_video_providers.dart';
import 'package:mre_quran/core/features/app_feature.dart';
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
import '../../helpers/ayah_video_app.dart';
import '../../helpers/adhkar_fixtures.dart';
import '../../helpers/memory_settings_repository.dart';

/// The tile of [section] on the tab.
Finder _tile(ToolsSection section) => find.byKey(ValueKey(section));

/// The row of the adhkar, duas and tasbih, a whole row of one heading.
final List<Finder> _dhikrRow = [
  _tile(ToolsSection.adhkar),
  _tile(ToolsSection.duas),
  find.byKey(const ValueKey(ToolsFeature.tasbih)),
];

void main() {
  group('the grids', () {
    testWidgets('Arabic RTL on a phone: under three headings, three across, '
        'the first on the right, a row of one size', (tester) async {
      await pumpAdhkarApp(tester, size: const Size(390, 2000));
      expect(
        Directionality.of(tester.element(find.byType(ToolsPage))),
        TextDirection.rtl,
      );
      final three = [for (final finder in _dhikrRow) tester.getRect(finder)];
      for (final tile in three) {
        expect(tile.width, closeTo(three.first.width, 0.5));
        expect(tile.height, closeTo(three.first.height, 0.5));
      }
      expect(three.map((r) => r.top).toSet(), hasLength(1));
      expect(three[0].center.dx, greaterThan(three[1].center.dx));
      expect(three[1].center.dx, greaterThan(three[2].center.dx));
      for (final heading in ['الصلاة', 'الأذكار والدعاء', 'تعلّم ومناسبات']) {
        expect(find.text(heading), findsOneWidget, reason: heading);
      }
      expect(
        find.byKey(const ValueKey(ToolsFeature.listen)),
        findsNothing,
        reason: 'it has a tab of its own',
      );
      expect(find.text('ابحث في الأذكار والأدعية والصلاة'), findsOneWidget);
    });

    testWidgets('English LTR: the first of a row on the left', (tester) async {
      await pumpAdhkarApp(tester, locale: 'en', size: const Size(390, 2000));
      expect(find.text('Adhkar and duas'), findsOneWidget);
      final xs = [for (final f in _dhikrRow) tester.getCenter(f).dx];
      expect(xs[0], lessThan(xs[1]));
      expect(xs[1], lessThan(xs[2]));
    });

    for (final (name, size) in [
      ('compact', const Size(320, 640)),
      ('medium', const Size(700, 900)),
      ('expanded', const Size(1100, 800)),
    ]) {
      testWidgets('$name: a heading\'s three are one row', (tester) async {
        await pumpAdhkarApp(tester, size: size);
        expect(tester.takeException(), isNull);
        await scrollToFind(tester, _dhikrRow.last);
        final tops = {for (final t in _dhikrRow) tester.getTopLeft(t).dy};
        expect(tops, hasLength(1));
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
      testWidgets('$name: what to read now leads, then prayer, adhkar and '
          'learning', (tester) async {
        await pumpAdhkarApp(tester, size: size);
        expect(tester.takeException(), isNull);
        double top(Finder finder) => tester.getTopLeft(finder).dy;
        final now = top(find.byType(CollectionCard).first);
        final prayer = top(find.byKey(const ValueKey(ToolsFeature.mosques)));
        final dhikr = top(_tile(ToolsSection.adhkar));
        final learn = top(find.byKey(const ValueKey(ToolsFeature.teaching)));
        expect(top(find.byType(AppSearchButton)), lessThan(now));
        expect(now, lessThan(prayer));
        expect(prayer, lessThan(dhikr));
        expect(dhikr, lessThan(learn));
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
      await pumpAdhkarApp(tester, size: const Size(390, 2000));
      await tester.tap(find.byKey(const ValueKey(ToolsFeature.teaching)));
      await tester.pumpAndSettle();
      expect(find.byType(TeachingPage), findsOneWidget);
    });

    testWidgets('the tasbih is in the grid and opens its page', (tester) async {
      await pumpAdhkarApp(tester, size: const Size(390, 2000));
      final tasbih = find.byKey(const ValueKey(ToolsFeature.tasbih));
      expect(tasbih, findsOneWidget);
      await tester.tap(tasbih);
      await tester.pumpAndSettle();
      expect(find.byType(TasbihPage), findsOneWidget);
    });

    testWidgets('the forty hadith are in the grid and open their page', (
      tester,
    ) async {
      await pumpAdhkarApp(tester, size: const Size(390, 2000));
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
    ]) {
      testWidgets('$title is on the tab and opens its page', (tester) async {
        await pumpAdhkarApp(tester);
        final row = find.byKey(ValueKey(feature));
        await tapVisible(tester, row);
        await tester.pumpAndSettle();
        expect(find.text(feature.route.name), findsOneWidget, reason: title);
      });
    }

    for (final supported in [true, false]) {
      testWidgets('both ways to make a video are offered only where the phone '
          'can: $supported', (tester) async {
        await pumpAdhkarApp(
          tester,
          size: const Size(390, 2400),
          overrides: [
            videoExporterProvider.overrideWithValue(
              FakeVideoExporter(supported: supported),
            ),
          ],
        );
        await tester.pumpAndSettle();
        final found = supported ? findsOneWidget : findsNothing;
        for (final feature in [ToolsFeature.video, ToolsFeature.mushafVideo]) {
          expect(find.byKey(ValueKey(feature)), found, reason: feature.name);
        }
      });
    }

    test(
      'the search finds the Mushaf video, where videos can be made',
      () async {
        Future<List<ToolsFeature>> find(bool videos) async => [
          for (final hit in await FeaturesToolsSearchSource(
            Features.all,
            videos,
          ).search('فيديو المصحف', languageCode: 'ar'))
            (hit.target as OpenFeature).feature,
        ];
        expect(await find(true), [ToolsFeature.mushafVideo]);
        expect(await find(false), isEmpty);
      },
    );

    testWidgets('the nearest mosque and the Qibla are on the first screen', (
      tester,
    ) async {
      await pumpAdhkarApp(tester, size: const Size(390, 844));
      for (final feature in [ToolsFeature.mosques, ToolsFeature.qibla]) {
        final tile = find.byKey(ValueKey(feature));
        expect(tile.hitTestable(), findsOneWidget, reason: feature.name);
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
