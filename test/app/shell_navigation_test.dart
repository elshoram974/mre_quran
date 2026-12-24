import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/gestures.dart' show kDoubleTapTimeout;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/core/widgets/app_confirm_sheet.dart';
import 'package:mre_quran/features/mushaf/presentation/mushaf_cover.dart';
import 'package:mre_quran/features/mushaf/presentation/flip/book_flip.dart';
import 'package:mre_quran/app/shell/expanding_nav_rail.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:mre_quran/app/shell/expanding_nav_bar.dart';
import 'package:mre_quran/app/quran_app.dart';
import 'package:mre_quran/features/bookmarks/application/bookmarks_provider.dart';
import 'package:mre_quran/features/settings/presentation/settings_page.dart';
import 'package:mre_quran/features/mushaf/application/reading_position_provider.dart';
import 'package:mre_quran/features/quran_index/application/quran_metadata_provider.dart';
import 'package:mre_quran/features/quran_text/application/quran_text_providers.dart';
import 'package:mre_quran/features/settings/application/settings_provider.dart';
import 'package:mre_quran/features/startup/application/startup_providers.dart';

import '../helpers/fake_quran_metadata_source.dart';
import '../helpers/fake_quran_text_source.dart';
import '../helpers/memory_bookmarks_repository.dart';
import '../helpers/memory_last_tab_repository.dart';
import '../helpers/memory_reading_position_repository.dart';
import '../helpers/memory_settings_repository.dart';

Future<void> _pump(
  WidgetTester tester,
  Size size, {
  bool reduceMotion = false,
  FakeViewPadding? padding,
  bool english = false,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  if (padding != null) {
    // A side inset is both on a phone; the Mushaf reads the view's own.
    tester.view.padding = padding;
    tester.view.viewPadding = padding;
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.view.resetViewPadding);
  }
  final repository = MemorySettingsRepository();
  repository.settings = repository.settings.copyWith(
    reduceMotion: reduceMotion,
    localeCode: english ? 'en' : null,
  );
  final container = ProviderContainer(
    overrides: [
      settingsRepositoryProvider.overrideWithValue(repository),
      lastTabRepositoryProvider.overrideWithValue(MemoryLastTabRepository()),
      initialLocationProvider.overrideWithValue('/reader'),
      quranMetadataSourceProvider.overrideWithValue(FakeQuranMetadataSource()),
      readingPositionRepositoryProvider.overrideWithValue(
        MemoryReadingPositionRepository(),
      ),
      quranTextSourceProvider.overrideWithValue(FakeQuranTextSource()),
      bookmarksRepositoryProvider.overrideWithValue(
        MemoryBookmarksRepository(),
      ),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const QuranApp()),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('tab changes fade in and ignore taps on the outgoing tab', (
    tester,
  ) async {
    await _pump(tester, const Size(390, 844));
    await tester.tap(find.byIcon(Icons.settings_outlined).first);
    await tester.pump();
    final page = find.byType(SettingsPage);
    final opacity = find
        .ancestor(of: page, matching: find.byType(AnimatedOpacity))
        .first;
    final fade = find
        .descendant(of: opacity, matching: find.byType(FadeTransition))
        .first;
    expect(tester.widget<FadeTransition>(fade).opacity.value, 0);
    await tester.pump(const Duration(milliseconds: 100));
    expect(
      tester.widget<FadeTransition>(fade).opacity.value,
      inExclusiveRange(0.0, 1.0),
    );
    await tester.pumpAndSettle();
    expect(tester.widget<FadeTransition>(fade).opacity.value, 1);
    expect(find.text('العرض').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tab changes are immediate when motion is reduced', (
    tester,
  ) async {
    await _pump(tester, const Size(390, 844), reduceMotion: true);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.settings_outlined).first);
    await tester.pumpAndSettle();
    final page = find.byType(SettingsPage);
    final opacity = find
        .ancestor(of: page, matching: find.byType(AnimatedOpacity))
        .first;
    expect(tester.widget<AnimatedOpacity>(opacity).duration, Duration.zero);
    expect(find.text('العرض').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the floating bar tabs can be activated by assistive tech', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await _pump(tester, const Size(390, 844));
    for (final label in ['المصحف', 'الإعدادات']) {
      expect(
        tester.getSemantics(find.bySemanticsLabel(label)),
        isSemantics(isButton: true, hasTapAction: true),
      );
    }
    // Activating a tab through its semantics, not a pointer, switches to it.
    tester.semantics.tap(find.semantics.byLabel('الإعدادات'));
    await tester.pumpAndSettle();
    expect(find.text('العرض').hitTestable(), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('back on the closed Mushaf opens it, and asks nothing', (
    tester,
  ) async {
    await _pump(tester, const Size(390, 844));
    await tester.fling(find.byType(BookFlip), const Offset(-500, 0), 1500);
    await tester.pumpAndSettle();
    expect(find.byType(MushafCover), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(MushafCover), findsNothing);
    expect(find.byType(AppConfirmSheet), findsNothing);
  });

  testWidgets('the arrows turn the reader\'s page, and keys change tabs', (
    tester,
  ) async {
    await _pump(tester, const Size(390, 844));
    Future<void> command(LogicalKeyboardKey key) async {
      await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
      await tester.sendKeyEvent(key);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
      await tester.pumpAndSettle();
    }

    int? page() =>
        ProviderScope.containerOf(tester.element(find.byType(QuranApp)))
            .read(readingPositionProvider)
            .value;

    Future<void> onward() async {
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pumpAndSettle();
    }

    await onward();
    expect(page(), 2);
    // To another tab and back: the arrows are the reader's again.
    await command(LogicalKeyboardKey.digit5);
    expect(find.text('العرض').hitTestable(), findsOneWidget);
    await onward();
    expect(page(), 2);
    await command(LogicalKeyboardKey.digit1);
    await onward();
    expect(page(), 3);
    // Under the search they are its own, and the reader's once it is closed.
    await command(LogicalKeyboardKey.keyF);
    await onward();
    expect(page(), 3);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await onward();
    expect(page(), 4);
    // An Arabic layout types another letter from the same key.
    await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
    await tester.sendKeyEvent(
      LogicalKeyboardKey.keyA,
      physicalKey: PhysicalKeyboardKey.digit5,
    );
    await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
    await tester.pumpAndSettle();
    expect(find.text('العرض').hitTestable(), findsOneWidget);
  });

  testWidgets('a phone gets the floating bar', (tester) async {
    await _pump(tester, const Size(390, 844));
    expect(find.byType(ExpandingNavBar), findsOneWidget);
    expect(find.byType(ExpandingNavRail), findsNothing);
  });

  testWidgets('a portrait iPad keeps the bar, centred and not stretched', (
    tester,
  ) async {
    await _pump(tester, const Size(820, 1180));
    expect(find.byType(ExpandingNavRail), findsNothing);
    final bar = tester.getSize(find.byType(ExpandingNavBar));
    expect(bar.width, lessThanOrEqualTo(560));
    expect(tester.getCenter(find.byType(ExpandingNavBar)).dx, closeTo(410, 1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a wide window moves the tabs into a rail', (tester) async {
    await _pump(tester, const Size(1194, 834));
    expect(find.byType(ExpandingNavRail), findsOneWidget);
    expect(find.byType(ExpandingNavBar), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('on iOS an iPad gets a centred glass bar upright, a rail wide', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    // Reset even when an expectation fails, so later tests run as Android.
    addTearDown(() => debugDefaultTargetPlatformOverride = null);

    await _pump(tester, const Size(820, 1180));
    expect(find.byType(ExpandingNavBar), findsOneWidget);
    expect(find.byType(ExpandingNavRail), findsNothing);
    expect(
      find.descendant(
        of: find.byType(ExpandingNavBar),
        matching: find.byType(GlassContainer),
      ),
      findsOneWidget,
    );
    expect(
      tester.getSize(find.byType(ExpandingNavBar)).width,
      lessThanOrEqualTo(560),
    );
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox());
    await _pump(tester, const Size(1194, 834));
    expect(find.byType(ExpandingNavRail), findsOneWidget);
    expect(find.byType(ExpandingNavBar), findsNothing);
    // The rail itself is liquid glass: the glass segmented control stood
    // upright, its glass indicator under the chosen tab.
    expect(
      find.descendant(
        of: find.byType(ExpandingNavRail),
        matching: find.byType(GlassSegmentedControl),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    // On a large screen the chosen tab's name goes beside its icon, on glass
    // too.
    await tester.pumpWidget(const SizedBox());
    await _pump(tester, const Size(1366, 1024));
    expect(
      find.ancestor(
        of: find.byIcon(Icons.settings_outlined),
        matching: find.byType(GlassContainer),
      ),
      findsWidgets,
    );
    expect(tester.takeException(), isNull);
    debugDefaultTargetPlatformOverride = null;
  });

  for (final (width, beside) in [(1194.0, false), (1366.0, true)]) {
    testWidgets(
      'the rail names ${beside ? 'every tab beside' : 'only the chosen tab '
                'under'} its icon, at width $width',
      (tester) async {
        await _pump(tester, Size(width, 900));
        final rail = find.byType(ExpandingNavRail);
        expect(
          find.descendant(of: rail, matching: find.text('المصحف')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: rail, matching: find.text('الإعدادات')),
          beside ? findsOneWidget : findsNothing,
        );
        final icon = tester.getCenter(
          find.descendant(
            of: rail,
            matching: find.byIcon(Icons.auto_stories_rounded),
          ),
        );
        final label = tester.getCenter(
          find.descendant(of: rail, matching: find.text('المصحف')),
        );
        if (beside) {
          expect(label.dy, closeTo(icon.dy, 4));
        } else {
          expect(label.dy, greaterThan(icon.dy + 8));
          expect(label.dx, closeTo(icon.dx, 4));
        }
      },
    );
  }

  testWidgets('on a wide window the rail lies over the Mushaf and never moves '
      'it', (tester) async {
    await _pump(tester, const Size(1194, 834));
    final page = tester.getRect(find.byType(BookFlip).first);
    // The bars go away: the rail slides out, the page stays where it was.
    await tester.tapAt(page.center);
    await tester.pumpAndSettle();
    expect(tester.getRect(find.byType(BookFlip).first), page);
    expect(find.byType(ExpandingNavRail).hitTestable(), findsNothing);
    await tester.tapAt(page.center);
    await tester.pumpAndSettle();
    expect(tester.getRect(find.byType(BookFlip).first), page);
    expect(find.byType(ExpandingNavRail).hitTestable(), findsOneWidget);
  });

  for (final ios in [false, true]) {
    for (final english in [false, true]) {
      testWidgets('the rail never lies on the page\'s text '
          '(${ios ? 'iOS' : 'Android'}, ${english ? 'English' : 'Arabic'})', (
        tester,
      ) async {
        if (ios) {
          debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
          addTearDown(() => debugDefaultTargetPlatformOverride = null);
        }
        for (final size in [
          const Size(852, 393),
          const Size(1100, 820),
          const Size(1366, 1024),
        ]) {
          await tester.pumpWidget(const SizedBox());
          await _pump(tester, size, english: english);
          final rail = tester.getRect(find.byType(ExpandingNavRail));
          final page = tester.getRect(find.byType(BookFlip).first);
          expect(rail.overlaps(page), isFalse, reason: '$size');
        }
        expect(tester.takeException(), isNull);
        debugDefaultTargetPlatformOverride = null;
      });
    }
  }

  for (final ios in [false, true]) {
    testWidgets('the keyboard lies over the Mushaf without resizing it; other '
        'tabs make room (${ios ? 'iOS' : 'Android'})', (tester) async {
      if (ios) {
        debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
        addTearDown(() => debugDefaultTargetPlatformOverride = null);
      }
      await _pump(tester, const Size(390, 844));
      final page = tester.getRect(find.byType(BookFlip).first);
      // A keyboard over the reader, as from the search pushed over it.
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
      expect(tester.getRect(find.byType(BookFlip).first), page);

      tester.view.resetViewInsets();
      await tester.tap(find.byIcon(Icons.settings_outlined).first);
      await tester.pumpAndSettle();
      final settings = tester.getSize(find.byType(SettingsPage)).height;
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pumpAndSettle();
      expect(
        tester.getSize(find.byType(SettingsPage)).height,
        lessThan(settings),
      );
      expect(tester.takeException(), isNull);
      debugDefaultTargetPlatformOverride = null;
    });
  }

  testWidgets('on a phone the bar slides away with the reader\'s bars', (
    tester,
  ) async {
    await _pump(tester, const Size(390, 844));
    final bar = tester.getRect(find.byType(ExpandingNavBar));
    await tester.tapAt(const Offset(195, 400));
    // A single tap counts once a double tap can no longer come.
    await tester.pump(kDoubleTapTimeout + const Duration(milliseconds: 20));
    await tester.pump(const Duration(milliseconds: 100));
    // Midway it is still there, sliding down.
    final moving = tester.getRect(find.byType(ExpandingNavBar));
    expect(moving.top, greaterThan(bar.top));
    await tester.pumpAndSettle();
    expect(find.byType(ExpandingNavBar).hitTestable(), findsNothing);
  });

  testWidgets('a wide window gives the Mushaf the whole window, other pages '
      'a readable column', (tester) async {
    // An iPad in landscape: two pages side by side, each about 680 wide.
    await _pump(tester, const Size(1366, 1024));
    final pages = tester.getRect(find.byType(BookFlip).first);
    expect(pages.width, greaterThan(960));
    await tester.tap(find.byIcon(Icons.settings_outlined).first);
    await tester.pumpAndSettle();
    expect(
      tester.getSize(find.byType(SettingsPage)).width,
      lessThanOrEqualTo(960),
    );
    expect(tester.takeException(), isNull);
  });

  for (final rtl in [true, false]) {
    testWidgets('a phone on its side keeps the rail clear of its notch '
        '(${rtl ? 'Arabic' : 'English'})', (tester) async {
      // The notch at the start edge: the right in Arabic, the left in
      // English.
      await _pump(
        tester,
        const Size(852, 393),
        padding: rtl
            ? const FakeViewPadding(right: 59, bottom: 21)
            : const FakeViewPadding(left: 59, bottom: 21),
        english: !rtl,
      );
      final rail = tester.getRect(find.byType(ExpandingNavRail));
      if (rtl) {
        expect(rail.right, lessThanOrEqualTo(852 - 59 - 12));
      } else {
        expect(rail.left, greaterThanOrEqualTo(59 + 12));
      }
      // Another page starts after the rail, and is not pushed further by
      // the notch it already keeps clear of.
      await tester.tap(find.byIcon(Icons.settings_outlined).first);
      await tester.pumpAndSettle();
      final page = tester.getRect(find.byType(SettingsPage));
      if (rtl) {
        expect(page.right, closeTo(rail.left - 12, 1));
      } else {
        expect(page.left, closeTo(rail.right + 12, 1));
      }
      expect(tester.takeException(), isNull);
    });
  }

  // An unfolded iPhone Duo keeps a column down its right edge for the status
  // bar, whatever the language: in Arabic the rail stands inside it, in English
  // across the page from it. A notch is narrower and moves nothing.
  for (final english in [false, true]) {
    testWidgets(
      'the rail ${english ? 'stands across from' : 'stands inside'} the '
      'system\'s column, and the pages in the middle',
      (tester) async {
        const size = Size(951, 669);
        // The test font is square and makes the rail far wider than a phone's.
        tester.platformDispatcher.textScaleFactorTestValue = 0.5;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await _pump(
          tester,
          size,
          padding: const FakeViewPadding(right: 84),
          english: english,
        );
        final rail = tester.getRect(find.byType(ExpandingNavRail));
        final page = tester.getRect(find.byType(BookFlip).first);
        final column = size.width - 84;
        if (english) {
          expect(rail.right, lessThan(page.left));
        } else {
          expect(rail.center.dx, greaterThan(column));
          // Off the window's edge, as anywhere else.
          expect(size.width - rail.right, closeTo(RailLayout.margin, 0.5));
        }
        expect(rail.overlaps(page), isFalse);
        expect(page.center.dx, closeTo(size.width / 2, 1));
        expect(page.right, lessThanOrEqualTo(size.width - 84));

        // Another page keeps clear of both.
        await tester.tap(find.byIcon(Icons.settings_outlined).first);
        await tester.pumpAndSettle();
        // The page widget fills its room; what it shows is inside its padding.
        final words = find.descendant(
          of: find.byType(SettingsPage),
          matching: find.byType(Text),
        );
        expect(words, findsWidgets);
        for (var i = 0; i < words.evaluate().length; i++) {
          final word = tester.getRect(words.at(i));
          if (english) expect(word.left, greaterThanOrEqualTo(rail.right));
          expect(word.overlaps(rail), isFalse);
          expect(word.right, lessThanOrEqualTo(column));
        }
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('a camera cutout at the start edge leaves the rail there', (
    tester,
  ) async {
    await _pump(
      tester,
      const Size(951, 669),
      padding: const FakeViewPadding(right: 40),
    );
    final rail = tester.getRect(find.byType(ExpandingNavRail));
    final page = tester.getRect(find.byType(BookFlip).first);
    expect(rail.left, greaterThanOrEqualTo(page.right));
    expect(tester.takeException(), isNull);
  });

  group('at text scale 2.0', () {
    for (final (name, size, ios) in [
      ('the phone\'s bar', const Size(390, 844), false),
      ('the phone\'s glass bar', const Size(390, 844), true),
      ('the rail', const Size(1194, 834), false),
      ('the glass rail', const Size(1194, 834), true),
      ('the rail with names beside', const Size(1366, 1024), false),
      ('the glass rail with names beside', const Size(1366, 1024), true),
    ]) {
      testWidgets('$name keeps its labels inside it', (tester) async {
        if (ios) {
          debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
          addTearDown(() => debugDefaultTargetPlatformOverride = null);
        }
        tester.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await _pump(tester, size);
        // Each tab in turn, so every name is drawn once.
        for (final icon in [
          Icons.settings_outlined,
          Icons.access_time,
          Icons.auto_stories_outlined,
        ]) {
          final tab = find.byIcon(icon);
          if (tab.evaluate().isEmpty) continue;
          await tester.tap(tab.first);
          await tester.pumpAndSettle();
        }
        expect(tester.takeException(), isNull);
        final nav = size.width < 840
            ? find.byType(ExpandingNavBar)
            : find.byType(ExpandingNavRail);
        final box = tester.getRect(nav);
        final labels = find.descendant(of: nav, matching: find.byType(Text));
        expect(labels, findsWidgets);
        for (final label in labels.evaluate()) {
          // The size the bar and the rail are measured for: past it a name
          // would not fit them.
          expect(
            MediaQuery.textScalerOf(label).scale(10),
            closeTo(13, 0.01),
            reason: (label.widget as Text).data,
          );
          final rect = tester.getRect(find.byWidget(label.widget));
          expect(box.contains(rect.topLeft), isTrue);
          expect(box.contains(rect.bottomRight - const Offset(1, 1)), isTrue);
        }
        debugDefaultTargetPlatformOverride = null;
      });
    }
  });
}
