import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/core/widgets/app_action_strip.dart';
import 'package:mre_quran/core/widgets/app_icon_badge.dart';

void main() {
  Future<List<String>> pump(
    WidgetTester tester, {
    double width = 360,
    double textScale = 1,
    TextDirection direction = TextDirection.rtl,
    ThemeData? theme,
  }) async {
    final tapped = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: theme ?? AppTheme.light,
        home: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
          child: Directionality(
            textDirection: direction,
            child: Scaffold(
              body: Center(
                child: SizedBox(
                  width: width,
                  child: AppActionStrip(
                    actions: [
                      AppStripAction(
                        icon: Icons.copy_outlined,
                        label: 'نسخ الآية',
                        onTap: () => tapped.add('copy'),
                      ),
                      AppStripAction(
                        icon: Icons.share_outlined,
                        label: 'مشاركة',
                        onTap: () => tapped.add('share'),
                      ),
                      AppStripAction(
                        icon: Icons.bookmark_rounded,
                        label: 'إزالة العلامة',
                        selected: true,
                        onTap: () => tapped.add('bookmark'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return tapped;
  }

  testWidgets('each action runs on its own tap', (tester) async {
    final tapped = await pump(tester);
    await tester.tap(find.text('مشاركة'));
    await tester.tap(find.text('نسخ الآية'));
    expect(tapped, ['share', 'copy']);
  });

  testWidgets('a set toggle has the solid badge and is announced selected', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pump(tester);
    final badges = tester.widgetList<AppIconBadge>(find.byType(AppIconBadge));
    expect(badges.map((badge) => badge.emphasized), [false, false, true]);
    expect(
      tester.getSemantics(find.text('إزالة العلامة')),
      matchesSemantics(
        label: 'إزالة العلامة',
        isButton: true,
        hasSelectedState: true,
        isSelected: true,
        hasTapAction: true,
        hasFocusAction: true,
        isFocusable: true,
      ),
    );
    handle.dispose();
  });

  testWidgets('the first action is at the start in both directions', (
    tester,
  ) async {
    await pump(tester);
    expect(
      tester.getCenter(find.text('نسخ الآية')).dx,
      greaterThan(tester.getCenter(find.text('مشاركة')).dx),
    );
    await pump(tester, direction: TextDirection.ltr);
    expect(
      tester.getCenter(find.text('نسخ الآية')).dx,
      lessThan(tester.getCenter(find.text('مشاركة')).dx),
    );
  });

  for (final (name, width, scale, theme) in [
    ('compact', 280.0, 1.0, null),
    ('large text', 320.0, 2.0, null),
    ('dark', 360.0, 1.0, AppTheme.dark),
  ]) {
    testWidgets('actions of a row are equally tall and fit: $name', (
      tester,
    ) async {
      await pump(tester, width: width, textScale: scale, theme: theme);
      expect(tester.takeException(), isNull);
      final rows = <double, Set<double>>{};
      for (final well in tester.widgetList<InkWell>(find.byType(InkWell))) {
        final rect = tester.getRect(find.byWidget(well));
        rows.putIfAbsent(rect.top, () => {}).add(rect.height);
      }
      for (final heights in rows.values) {
        expect(heights, hasLength(1));
        expect(heights.single, greaterThanOrEqualTo(48));
      }
    });
  }

  testWidgets('badges stay on one line when one label wraps', (tester) async {
    await pump(tester, width: 320);
    final tops = tester
        .widgetList<AppIconBadge>(find.byType(AppIconBadge))
        .indexed
        .map((e) => tester.getTopLeft(find.byType(AppIconBadge).at(e.$1)).dy)
        .toSet();
    expect(tops, hasLength(1));
  });

  testWidgets('goes two to a row where a word would be cut in two', (
    tester,
  ) async {
    await pump(tester, width: 240, textScale: 2);
    final first = tester.getRect(find.text('نسخ الآية'));
    final third = tester.getRect(find.text('إزالة العلامة'));
    expect(third.top, greaterThan(first.bottom));
    expect(tester.takeException(), isNull);
  });
}
