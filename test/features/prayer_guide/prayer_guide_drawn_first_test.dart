import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/app/router.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/core/theme/app_tokens.dart';
import 'package:mre_quran/core/widgets/app_shimmer.dart';
import 'package:mre_quran/features/prayer_guide/presentation/prayer_comparison_table.dart';

import '../../helpers/prayer_guide_app.dart';

/// The guide's pages are drawn at once while the bundled guide is read:
/// what needs nothing from it is in place, nothing is shimmered, and the bar
/// says the page is loading (`docs/UI_RULES.md`, section 5).
void main() {
  group('the prayer section', () {
    for (final (name, locale, theme, scale, size, search, table) in [
      (
        'Arabic',
        'ar',
        null,
        1.0,
        const Size(390, 844),
        'ابحث في دليل الصلاة',
        'الصلوات الخمس في جدول',
      ),
      (
        'English, dark, large text',
        'en',
        AppTheme.dark,
        2.0,
        const Size(390, 1600),
        'Search the prayer guide',
        'The five prayers at a glance',
      ),
      (
        'expanded',
        'ar',
        null,
        1.0,
        const Size(1100, 800),
        'ابحث في دليل الصلاة',
        'الصلوات الخمس في جدول',
      ),
    ]) {
      testWidgets('its search and table are there at once, its start and '
          'topics when '
          'read: $name', (tester) async {
        final gate = Completer<void>();
        await pumpPrayerGuide(
          tester,
          locale: locale,
          theme: theme,
          textScale: scale,
          size: size,
          hold: gate.future,
        );
        expect(find.byType(AppShimmer), findsNothing);
        expect(find.text(search), findsOneWidget);
        expect(find.text(table), findsOneWidget);
        expect(find.text('صلاة الفجر'), findsNothing);
        final at = tester.getRect(find.text(search));
        await tester.pump(AppTokens.loaderDelay);
        expect(find.byType(LinearProgressIndicator), findsOneWidget);
        expect(tester.takeException(), isNull);

        gate.complete();
        await tester.pumpAndSettle();
        expect(find.byType(LinearProgressIndicator), findsNothing);
        expect(find.text('صلاة الفجر'), findsOneWidget);
        expect(tester.getRect(find.text(search)), at);
        expect(tester.takeException(), isNull);
      });
    }
  });

  testWidgets('the table page shows its hint at once, the table when read', (
    tester,
  ) async {
    final gate = Completer<void>();
    await pumpPrayerGuide(
      tester,
      at: AppRoute.prayerGuideCompare.path,
      hold: gate.future,
    );
    expect(find.byType(AppShimmer), findsNothing);
    expect(find.text('اضغط على صلاة لقراءة تفاصيلها.'), findsOneWidget);
    expect(find.byType(PrayerComparisonTable), findsNothing);
    await tester.pump(AppTokens.loaderDelay);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);

    gate.complete();
    await tester.pumpAndSettle();
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(find.byType(PrayerComparisonTable), findsOneWidget);
  });

  testWidgets('a topic shows no placeholder, then its text', (tester) async {
    final gate = Completer<void>();
    await pumpPrayerGuide(
      tester,
      at: AppRoute.prayerGuideTopicPath('fajr'),
      hold: gate.future,
    );
    expect(find.byType(AppShimmer), findsNothing);
    await tester.pump(AppTokens.loaderDelay);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);

    gate.complete();
    await tester.pumpAndSettle();
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(find.text('صلاة الفجر'), findsWidgets);
  });
}
