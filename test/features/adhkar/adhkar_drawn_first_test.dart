import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/app/router.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/core/theme/app_tokens.dart';
import 'package:mre_quran/core/widgets/app_shimmer.dart';
import 'package:mre_quran/features/adhkar/presentation/collection_card.dart';
import 'package:mre_quran/features/adhkar/presentation/group_card.dart';

import '../../helpers/adhkar_app.dart';
import '../../helpers/adhkar_fixtures.dart';

/// The pages of the adhkar are drawn at once while the bundled lists are
/// read: what needs nothing from them is in place, nothing is shimmered, and
/// the bar says the page is loading (`docs/UI_RULES.md`, section 5).
void main() {
  group('a section of the adhkar', () {
    for (final (name, locale, theme, scale, size, heading) in [
      ('Arabic', 'ar', null, 1.0, const Size(390, 844), 'الأقسام'),
      (
        'English, dark, large text',
        'en',
        AppTheme.dark,
        2.0,
        const Size(390, 1600),
        'Sections',
      ),
      ('expanded', 'ar', null, 1.0, const Size(1100, 800), 'الأقسام'),
    ]) {
      testWidgets('its search and heading are there at once, its groups '
          'when read: $name', (tester) async {
        final gate = Completer<void>();
        await pumpAdhkarApp(
          tester,
          at: AppRoute.toolsAdhkar.path,
          catalog: fixtureCatalogWithPrayer(),
          locale: locale,
          theme: theme,
          textScale: scale,
          size: size,
          hold: gate.future,
        );
        expect(find.byType(AppShimmer), findsNothing);
        expect(find.text(heading), findsOneWidget);
        expect(find.byType(GroupCard), findsNothing);
        final at = tester.getRect(find.text(heading));
        await tester.pump(AppTokens.loaderDelay);
        expect(find.byType(LinearProgressIndicator), findsOneWidget);
        expect(tester.takeException(), isNull);

        gate.complete();
        await tester.pumpAndSettle();
        expect(find.byType(LinearProgressIndicator), findsNothing);
        expect(find.byType(GroupCard), findsNWidgets(2));
        expect(tester.getRect(find.text(heading)), at);
        expect(tester.takeException(), isNull);
      });
    }
  });

  testWidgets('a group shows no placeholder, then its lists', (tester) async {
    final gate = Completer<void>();
    await pumpAdhkarApp(
      tester,
      at: AppRoute.adhkarGroupPath(kDaily.id),
      hold: gate.future,
    );
    expect(find.byType(AppShimmer), findsNothing);
    expect(find.byType(CollectionCard), findsNothing);
    await tester.pump(AppTokens.loaderDelay);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);

    gate.complete();
    await tester.pumpAndSettle();
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(find.text('الأذكار اليومية'), findsOneWidget);
    expect(find.byType(CollectionCard), findsNWidgets(2));
  });

  testWidgets('a list shows no placeholder, then its adhkar', (tester) async {
    final gate = Completer<void>();
    await pumpAdhkarApp(
      tester,
      at: AppRoute.adhkarSessionPath('morning'),
      hold: gate.future,
    );
    expect(find.byType(AppShimmer), findsNothing);
    await tester.pump(AppTokens.loaderDelay);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);

    gate.complete();
    await tester.pumpAndSettle();
    // The bar's line is gone; the list's own progress strip stays.
    expect(
      tester
          .widgetList<LinearProgressIndicator>(
            find.byType(LinearProgressIndicator),
          )
          .where((line) => line.value == null),
      isEmpty,
    );
    expect(find.text('أذكار الصباح'), findsWidgets);
    expect(find.textContaining('ذكر 1'), findsWidgets);
  });

  testWidgets('the tab shows no placeholder for what the adhkar offer now', (
    tester,
  ) async {
    final gate = Completer<void>();
    await pumpAdhkarApp(tester, hold: gate.future);
    await tester.pump(AppTokens.loaderDelay);
    expect(find.byType(AppShimmer), findsNothing);
    expect(find.byType(CollectionCard), findsNothing);

    gate.complete();
    await tester.pumpAndSettle();
    expect(find.byType(CollectionCard), findsWidgets);
  });
}
