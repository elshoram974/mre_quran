import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/app/router.dart';
import 'package:mre_quran/core/features/app_feature.dart';
import 'package:mre_quran/core/widgets/app_search_button.dart';
import 'package:mre_quran/features/tools/application/tools_feature_search.dart';
import 'package:mre_quran/features/tools/domain/tools_feature.dart';
import 'package:mre_quran/features/tools/domain/tools_section.dart';
import 'package:mre_quran/features/tools/presentation/tools_page.dart';

import '../../helpers/adhkar_app.dart';

/// The features that have a tile in the grid, in the order of the grid.
const _tiled = [
  AppFeature.prayerGuide,
  AppFeature.adhkar,
  AppFeature.duas,
  AppFeature.tasbih,
  AppFeature.teaching,
  AppFeature.arbaeen,
];

/// Every feature but those of the grid, so the tab has nothing else to show.
Features _only(Iterable<AppFeature> on) => Features({
  ...on,
  // What a feature needs is on too: the lessons need Listen.
  for (final feature in on) ?feature.needs,
  // Not a part of the grid, and not searched: it only keeps the list from
  // being empty, which means everything is on.
  AppFeature.homeWidgets,
});

Iterable<Finder> _tilesOf(Iterable<AppFeature> on) => [
  for (final feature in on)
    find.byKey(switch (feature) {
      AppFeature.prayerGuide => const ValueKey(ToolsSection.prayer),
      AppFeature.adhkar => const ValueKey(ToolsSection.adhkar),
      AppFeature.duas => const ValueKey(ToolsSection.duas),
      AppFeature.tasbih => const ValueKey(ToolsFeature.tasbih),
      AppFeature.teaching => const ValueKey(ToolsFeature.teaching),
      _ => const ValueKey(ToolsFeature.arbaeen),
    }),
];

void main() {
  group('every feature of the Tools tab has a switch', () {
    test('each is behind a feature that Remote Config can turn off', () {
      for (final feature in ToolsFeature.values) {
        final on = Features({
          for (final other in AppFeature.values)
            if (other != feature.appFeature) other,
        });
        expect(on.has(feature.appFeature), isFalse, reason: feature.name);
      }
      for (final section in ToolsSection.pages) {
        expect(section.allowedBy(Features.all), isTrue);
      }
      expect(AppFeature.byId('tasbih'), AppFeature.tasbih);
    });

    test('its page is guarded: with the switch off the route is not allowed, '
        'on it is', () {
      expect(isLocationAllowed(Features.all, AppRoute.tasbih.path), isTrue);
      final off = Features({
        for (final feature in AppFeature.values)
          if (feature != AppFeature.tasbih) feature,
      });
      expect(isLocationAllowed(off, AppRoute.tasbih.path), isFalse);
      expect(isLocationAllowed(off, AppRoute.arbaeen.path), isTrue);
    });

    test('the tab is there when only the tasbih, the lessons or the forty '
        'hadith are on, and gone when none of its features is', () {
      for (final feature in [
        AppFeature.tasbih,
        AppFeature.teaching,
        AppFeature.arbaeen,
      ]) {
        // Whatever the feature needs is on too: the lessons need Listen.
        final on = Features({feature, ?feature.needs});
        expect(isTabAllowed(on, AppRoute.tools), isTrue, reason: feature.id);
      }
      expect(
        isTabAllowed(const Features({AppFeature.homeWidgets}), AppRoute.tools),
        isFalse,
      );
    });
  });

  group('the search lists only the features that are on', () {
    Future<List<String>> search(Features features, String query) async {
      final hits = await FeaturesToolsSearchSource(features)
          .search(query, languageCode: 'en');
      return [for (final hit in hits) hit.title];
    }

    test('the tasbih is found by its words in either language', () async {
      for (final query in ['tasbih', 'counter', 'مسبحة', 'عداد']) {
        expect(await search(Features.all, query), ['Tasbih'], reason: query);
      }
    });

    test(
      'switched off, it is not found, nor is anything else that is off',
      () async {
        final off = Features({
          for (final feature in AppFeature.values)
            if (feature != AppFeature.tasbih && feature != AppFeature.qibla)
              feature,
        });
        expect(await search(off, 'tasbih'), isEmpty);
        expect(await search(off, 'مسبحة'), isEmpty);
        expect(await search(off, 'qibla'), isEmpty);
        expect(await search(off, 'mosque'), ['Nearest mosque']);
      },
    );

    test('a feature that needs another is not found without it', () async {
      final off = Features({
        for (final feature in AppFeature.values)
          if (feature != AppFeature.prayerTimes) feature,
      });
      expect(await search(off, 'calendar'), isEmpty);
    });
  });

  group('the tab, as features go off and come on', () {
    testWidgets('with the tasbih off its tile is gone and the rest fill the '
        'rows', (tester) async {
      final on = _tiled.where((f) => f != AppFeature.tasbih).toList();
      await pumpAdhkarApp(tester, features: _only(on));
      expect(find.byKey(const ValueKey(ToolsFeature.tasbih)), findsNothing);
      expect(find.text('المسبحة'), findsNothing);
      for (final tile in _tilesOf(on)) {
        expect(tile, findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    });

    for (final (name, tasbihOn) in [('off', false), ('on', true)]) {
      testWidgets('the tab search, with the tasbih $name', (tester) async {
        await pumpAdhkarApp(
          tester,
          features: tasbihOn
              ? Features.all
              : _only(_tiled.where((f) => f != AppFeature.tasbih)),
        );
        await tester.tap(find.byType(AppSearchButton));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), 'مسبحة');
        await tester.pump(const Duration(seconds: 1));
        await tester.pumpAndSettle();
        final results = find.descendant(
          of: find.byType(Scaffold).last,
          matching: find.text('المسبحة'),
        );
        expect(results, tasbihOn ? findsWidgets : findsNothing);
        expect(tester.takeException(), isNull);
      });
    }

    for (final (name, size) in [
      ('compact', const Size(320, 700)),
      ('medium', const Size(700, 900)),
      ('expanded', const Size(1100, 800)),
    ]) {
      for (final locale in ['ar', 'en']) {
        testWidgets('$name, $locale: from none to six tiles, however many are '
            'on the rows are full and nothing overflows', (tester) async {
          for (var count = 0; count <= _tiled.length; count++) {
            final on = _tiled.take(count).toList();
            await pumpAdhkarApp(
              tester,
              size: size,
              locale: locale,
              features: _only(on),
              textScale: count.isEven ? 1 : 2,
            );
            expect(tester.takeException(), isNull, reason: '$count tiles');
            final rects = <Rect>[];
            for (final tile in _tilesOf(on)) {
              await scrollToFind(tester, tile);
              rects.add(tester.getRect(tile));
            }
            if (rects.isEmpty) continue;
            // Each row runs the whole width of the column: no hole at its end.
            final rows = <double, List<Rect>>{};
            for (final rect in rects) {
              rows.putIfAbsent(rect.top, () => []).add(rect);
            }
            final left = rects
                .map((r) => r.left)
                .reduce((a, b) => a < b ? a : b);
            final right = rects
                .map((r) => r.right)
                .reduce((a, b) => a > b ? a : b);
            for (final row in rows.values) {
              expect(
                row.map((r) => r.left).reduce((a, b) => a < b ? a : b),
                closeTo(left, 0.5),
                reason: '$count tiles, row of ${row.length}',
              );
              expect(
                row.map((r) => r.right).reduce((a, b) => a > b ? a : b),
                closeTo(right, 0.5),
                reason: '$count tiles, row of ${row.length}',
              );
            }
          }
        });
      }
    }

    testWidgets('with every tile off there is no grid and no gap, and the '
        'search is still there', (tester) async {
      await pumpAdhkarApp(tester, features: _only(const []));
      expect(find.byType(ToolsPage), findsOneWidget);
      expect(find.byType(AppSearchButton), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
