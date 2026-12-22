import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mre_quran/app/router.dart';
import 'package:mre_quran/app/shell/expanding_nav_bar.dart';
import 'package:mre_quran/app/quran_app.dart';
import 'package:mre_quran/core/hints/hints.dart';
import 'package:mre_quran/core/search/search_query.dart';
import 'package:mre_quran/core/widgets/app_select_field.dart';
import 'package:mre_quran/features/quran_index/application/quran_metadata_provider.dart';
import 'package:mre_quran/features/quran_index/presentation/quran_index_page.dart';
import 'package:mre_quran/features/quran_text/application/quran_text_providers.dart';
import 'package:mre_quran/main.dart' as app;

/// Frame-timing scenarios, one report per phase. Run with:
/// `flutter drive --no-dds --profile
///  --driver=test_driver/perf_driver.dart
///  --target=integration_test/perf_test.dart -d DEVICE_ID`
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('tabs, sheets, and index stay smooth', (tester) async {
    debugProfileBuildsEnabled = true;
    debugProfilePaintsEnabled = true;
    final testErrorHandler = FlutterError.onError;
    await app.main();
    FlutterError.onError = testErrorHandler;
    // Wait for the bounded startup overlay before exercising controls.
    await tester.pump();
    final brand = find.image(const AssetImage('assets/brand/splash_brand.png'));
    for (var i = 0; i < 20 && brand.evaluate().isNotEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
    expect(brand, findsNothing);
    await ProviderScope.containerOf(tester.element(find.byType(QuranApp)))
        .read(hintsProvider.notifier)
        .take(AppHint.configureAdhan);
    await tester.pumpAndSettle();
    // The printed Mushaf's download is offered over the reader at no fixed
    // moment, and covers the tab bar: it is put off wherever it is met.
    Future<void> putOffDownload() async {
      final later = find.text('المتابعة دون تنزيل');
      if (later.evaluate().isNotEmpty) {
        await tester.tap(later);
        await tester.pumpAndSettle();
      }
    }

    await putOffDownload();
    WidgetController.hitTestWarningShouldBeFatal = true;
    addTearDown(() => WidgetController.hitTestWarningShouldBeFatal = false);

    Future<void> tapText(String text) async {
      await tester.tap(find.text(text).first);
      await tester.pumpAndSettle();
    }

    Future<void> tapTab(int index) async {
      int shown() =>
          tester.widget<ExpandingNavBar>(find.byType(ExpandingNavBar)).index;
      // The offer may come between the tap and the bar: one more try.
      for (var attempt = 0; attempt < 2; attempt++) {
        await putOffDownload();
        final tabs = find.descendant(
          of: find.byType(ExpandingNavBar),
          matching: find.byType(InkWell),
        );
        await tester.tapAt(
          tester.getCenter(tabs.at(index), warnIfMissed: false),
        );
        await tester.pumpAndSettle();
        if (shown() == index) break;
      }
      expect(shown(), index);
    }

    // The pages reached from the prayer times and the settings, opened by
    // their routes, as a tap on their tile does.
    GoRouter router() =>
        GoRouter.of(tester.element(find.byType(Scaffold).first));
    Future<void> openPage(AppRoute route, {bool scroll = false}) async {
      unawaited(router().push<void>(route.path));
      await tester.pumpAndSettle();
      if (scroll) {
        final list = find.byType(Scrollable).last;
        await tester.fling(list, const Offset(0, -1500), 3000);
        await tester.pumpAndSettle();
        await tester.fling(list, const Offset(0, 1500), 3000);
        await tester.pumpAndSettle();
      }
      router().pop();
      await tester.pumpAndSettle();
    }

    // Runs [action], then draws every frame the app asks for, as a phone
    // does, for 1.5 s: the route's transition and the keyboard included.
    Future<void> live(Future<void> Function() action) async {
      final policy = binding.framePolicy;
      binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
      await action();
      await Future<void>.delayed(const Duration(milliseconds: 1500));
      binding.framePolicy = policy;
      await tester.pumpAndSettle();
    }

    // The Quran search opened over the Mushaf, as its toolbar opens it, with
    // the real keyboard, left a moment, then closed outside the trace. With
    // [first] the search index is dropped before, as at the first opening of
    // a session, which builds it.
    Future<void> openQuranSearch({required bool first}) async {
      if (first) {
        ProviderScope.containerOf(tester.element(find.byType(QuranApp)))
          ..invalidate(ayahSearchIndexProvider)
          ..invalidate(indexSearcherProvider);
      }
      await live(() async {
        unawaited(router().push<void>(AppRoute.quranSearch.path));
      });
    }

    Future<void> closeQuranSearch() => live(() async => router().pop());

    final phases = <String, Future<void> Function()>{
      'adhan_page': () => openPage(AppRoute.adhan, scroll: true),
      'tuning_page': () => openPage(AppRoute.prayerTuning, scroll: true),
      'iqama_page': () => openPage(AppRoute.iqama),
      'reminders_page': () => openPage(AppRoute.reminders, scroll: true),
      'tabs': () async {
        for (final tab in [1, 2, 3, 0]) {
          await tapTab(tab);
        }
      },
      // The language chooser of the display settings, which opens in a sheet.
      'sheet': () async {
        unawaited(router().push<void>(AppRoute.settingsView.path));
        await tester.pumpAndSettle();
        await tester.tap(find.byType(AppSelectField<String>).first);
        await tester.pumpAndSettle();
        await tester.tapAt(const Offset(20, 120));
        await tester.pumpAndSettle();
        router().pop();
        await tester.pumpAndSettle();
      },
      'index_open': () async {
        if (find.byTooltip('الفهرس').hitTestable().evaluate().isEmpty) {
          await tester.tapAt(tester.getCenter(find.byType(Scaffold).first));
          await tester.pumpAndSettle();
        }
        await tester.tap(find.byTooltip('الفهرس').hitTestable().first);
        await tester.pumpAndSettle();
      },
      'index_scroll': () async {
        final list = find
            .descendant(
              of: find.byType(QuranIndexPage),
              matching: find.byType(Scrollable),
            )
            .last;
        await tester.fling(list, const Offset(0, -2500), 4000);
        await tester.pumpAndSettle();
        await tester.fling(list, const Offset(0, 2500), 4000);
        await tester.pumpAndSettle();
      },
      'index_search': () async {
        await tester.enterText(find.byType(TextField).first, 'بقره');
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField).first, '');
        await tester.pumpAndSettle();
        await tapText('الأجزاء');
      },
      'index_close': () async {
        await tester.tap(find.byIcon(Icons.close).last);
        await tester.pumpAndSettle();
      },
      'quran_search_first': () => openQuranSearch(first: true),
      'quran_search_open': () => openQuranSearch(first: false),
      // The Tools tab's search, typed a letter at a time as a person types,
      // then its results scrolled.
      'tools_search': () async {
        unawaited(router().push<void>(AppRoute.toolsSearch.path));
        await tester.pumpAndSettle();
        final field = find.byType(TextField).last;
        var typed = '';
        for (final letter in 'سبحان الله'.split('')) {
          typed += letter;
          await tester.enterText(field, typed);
          await tester.pump();
          await Future<void>.delayed(const Duration(milliseconds: 120));
        }
        // The search runs once typing pauses.
        await Future<void>.delayed(searchPause);
        await tester.pumpAndSettle();
        final list = find.byType(Scrollable).last;
        await tester.fling(list, const Offset(0, -2500), 4000);
        await tester.pumpAndSettle();
        router().pop();
        await tester.pumpAndSettle();
      },
    };

    // `--dart-define=PHASES=adhan_page,tuning_page` runs only those.
    const only = String.fromEnvironment('PHASES');
    if (only.isNotEmpty) {
      final names = only.split(',').toSet();
      phases.removeWhere((name, _) => !names.contains(name));
    }
    // Run after a phase, outside its trace: what puts the app back.
    final after = <String, Future<void> Function()>{
      'quran_search_first': closeQuranSearch,
      'quran_search_open': closeQuranSearch,
    };
    // First pass warms up shaders and caches; only the second is measured.
    for (final entry in phases.entries) {
      await entry.value();
      await after[entry.key]?.call();
    }
    for (final entry in phases.entries) {
      await binding.traceAction(entry.value, reportKey: entry.key);
      await after[entry.key]?.call();
    }
  });
}
