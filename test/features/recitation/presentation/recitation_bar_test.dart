import 'dart:async';

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/core/theme/app_tokens.dart';
import 'package:mre_quran/core/widgets/app_segmented_control.dart';
import 'package:mre_quran/features/quran_index/domain/quran_metadata.dart';
import 'package:mre_quran/features/recitation/application/recitation_controller.dart';
import 'package:mre_quran/features/recitation/application/recitation_providers.dart';
import 'package:mre_quran/features/recitation/data/ayah_audio_fetcher.dart';
import 'package:mre_quran/features/recitation/domain/recitation_prefs.dart';
import 'package:mre_quran/features/recitation/presentation/recitation_bar.dart';

import '../../../helpers/recitation_bar_app.dart';

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 20));
  }
}

/// Every control of the bar that takes a tap.
Iterable<Element> _controls(WidgetTester tester) => find
    .descendant(
      of: find.byType(RecitationBar),
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is IconButton ||
            widget is ButtonStyleButton ||
            widget is AppSegmentedControl,
      ),
    )
    .evaluate();

void _expectTargets(WidgetTester tester) {
  final controls = _controls(tester).toList();
  expect(controls, isNotEmpty);
  for (final element in controls) {
    final size = tester.getSize(find.byElementPredicate((e) => e == element));
    expect(size.height, greaterThanOrEqualTo(AppTokens.minTarget));
    if (element.widget is! AppSegmentedControl) {
      expect(size.width, greaterThanOrEqualTo(AppTokens.minTarget));
    }
  }
  final chip = find.descendant(
    of: find.byType(RecitationBar),
    matching: find.byType(InkWell),
  );
  expect(
    tester.getSize(chip.first).height,
    greaterThanOrEqualTo(AppTokens.minTarget),
  );
}

Future<void> _play(WidgetTester tester) async {
  await tester.tap(find.text('استمع'));
  await _settle(tester);
}

void main() {
  group('idle', () {
    testWidgets('nothing selected, nothing shows', (tester) async {
      await pumpRecitationBar(tester, selected: null);
      expect(find.byType(FilledButton), findsNothing);
      expect(find.byType(IconButton), findsNothing);
    });

    testWidgets('Arabic: reciter, mode switch and one listen button', (
      tester,
    ) async {
      await pumpRecitationBar(tester);
      expect(find.text('استمع'), findsOneWidget);
      expect(find.text('آية فقط'), findsOneWidget);
      expect(find.text('كمّل للآخر'), findsOneWidget);
      expect(find.text('مشاري راشد العفاسي'), findsOneWidget);
      expect(find.byType(IconButton), findsNothing);
    });

    testWidgets('English LTR', (tester) async {
      await pumpRecitationBar(tester, locale: const Locale('en'));
      expect(find.text('Listen'), findsOneWidget);
      expect(find.text('This ayah'), findsOneWidget);
      expect(find.text('To the end'), findsOneWidget);
      expect(find.text('Mishary Alafasy'), findsOneWidget);
      expect(
        Directionality.of(tester.element(find.text('Listen'))),
        TextDirection.ltr,
      );
    });

    testWidgets('Arabic is right to left: the reciter sits at the start', (
      tester,
    ) async {
      await pumpRecitationBar(tester);
      final chip = tester.getTopLeft(find.text('مشاري راشد العفاسي')).dx;
      final listen = tester.getTopLeft(find.text('استمع')).dx;
      expect(chip, greaterThan(listen));
    });

    testWidgets('listening to the end plays from the ayah to the surah end', (
      tester,
    ) async {
      final h = await pumpRecitationBar(tester);
      await _play(tester);
      expect(h.state.queue.items.first.surah, 2);
      expect(h.state.queue.items.first.ayah, 255);
      // Al-Baqarah has 286 ayahs: 255 to 286.
      expect(h.state.queue.length, 32);
    });

    testWidgets('"this ayah only" plays one ayah and is remembered', (
      tester,
    ) async {
      final h = await pumpRecitationBar(tester);
      await tester.tap(find.text('آية فقط'));
      await _settle(tester);
      expect(h.prefs.prefs.continueToEnd, isFalse);
      await _play(tester);
      expect(h.state.queue.length, 1);
      expect(h.state.item!.ayah, 255);
    });

    testWidgets('the saved choice is shown on opening', (tester) async {
      final h = await pumpRecitationBar(
        tester,
        prefs: const RecitationPrefs(continueToEnd: false),
      );
      await _settle(tester);
      await _play(tester);
      expect(h.state.queue.length, 1);
    });

    for (final (name, size) in <(String, Size)>[
      ('compact', const Size(360, 700)),
      ('medium', const Size(700, 900)),
      ('expanded', const Size(1200, 800)),
    ]) {
      testWidgets('$name width: targets of 48 dp, no overflow', (tester) async {
        await pumpRecitationBar(tester, size: size);
        _expectTargets(tester);
        expect(tester.takeException(), isNull);
        final bar = tester.getSize(find.byType(RecitationBar));
        expect(bar.width, lessThanOrEqualTo(560));
      });
    }

    testWidgets('a listen that is already starting cannot be tapped twice', (
      tester,
    ) async {
      final h = await pumpRecitationBar(tester);
      await tester.tap(find.text('استمع'));
      await tester.pump();
      // At once the offer is gone, replaced by the loading player.
      expect(find.text('استمع'), findsNothing);
      expect(h.state.status, isNot(RecitationStatus.idle));
    });

    testWidgets('dark theme', (tester) async {
      await pumpRecitationBar(tester, theme: AppTheme.dark);
      expect(find.text('استمع'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('large text (2.0) wraps instead of overflowing', (
      tester,
    ) async {
      await pumpRecitationBar(tester, textScale: 2);
      expect(tester.takeException(), isNull);
      expect(find.text('استمع'), findsOneWidget);
      _expectTargets(tester);
    });

    testWidgets('semantics: every control is named', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpRecitationBar(tester, locale: const Locale('en'));
      expect(find.bySemanticsLabel('Reciter: Mishary Alafasy'), findsOneWidget);
      expect(find.bySemanticsLabel('Listen'), findsWidgets);
      expect(find.bySemanticsLabel('This ayah'), findsOneWidget);
      expect(find.bySemanticsLabel('To the end'), findsOneWidget);
      handle.dispose();
    });
  });

  group('dense', () {
    testWidgets('Arabic: one short row with a mode button, still plays', (
      tester,
    ) async {
      final h = await pumpRecitationBar(tester, dense: true);
      expect(find.text('استمع'), findsOneWidget);
      expect(find.byType(AppSegmentedControl<bool>), findsNothing);
      expect(find.byTooltip('كمّل للآخر'), findsOneWidget);
      _expectTargets(tester);
      // One row: the bar is not taller than the player's first row.
      expect(tester.getSize(find.byType(RecitationBar)).height, lessThan(90));
      await tester.tap(find.byTooltip('كمّل للآخر'));
      await _settle(tester);
      expect(h.prefs.prefs.continueToEnd, isFalse);
      expect(find.byTooltip('آية فقط'), findsOneWidget);
      await tester.tap(find.text('استمع'));
      await _settle(tester);
      expect(h.state.queue.length, 1);
    });

    testWidgets('English', (tester) async {
      await pumpRecitationBar(tester, dense: true, locale: const Locale('en'));
      expect(find.text('Listen'), findsOneWidget);
      expect(find.byTooltip('To the end'), findsOneWidget);
      expect(find.text('Mishary Alafasy'), findsOneWidget);
    });

    testWidgets('large text (2.0) at a compact width: no overflow', (
      tester,
    ) async {
      await pumpRecitationBar(tester, dense: true, textScale: 2);
      expect(tester.takeException(), isNull);
      _expectTargets(tester);
    });

    testWidgets('dark, compact width', (tester) async {
      await pumpRecitationBar(
        tester,
        dense: true,
        theme: AppTheme.dark,
        size: const Size(320, 600),
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('player', () {
    testWidgets('loading: a spinner in place of play, stop stays', (
      tester,
    ) async {
      final h = await pumpRecitationBar(tester, locale: const Locale('en'));
      h.engine.loadGate = Completer<void>();
      await tester.tap(find.text('Listen'));
      await tester.pump();
      await tester.pump();
      expect(h.state.status, RecitationStatus.loading);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.byTooltip('Loading'), findsOneWidget);
      expect(find.byTooltip('Stop'), findsOneWidget);
      expect(find.text('Listen'), findsNothing);
    });

    testWidgets('playing: transport, progress, repeat, speed, stop', (
      tester,
    ) async {
      final h = await pumpRecitationBar(tester, locale: const Locale('en'));
      await tester.tap(find.text('Listen'));
      await _settle(tester);
      expect(h.state.status, RecitationStatus.playing);
      expect(find.byTooltip('Pause'), findsOneWidget);
      expect(find.byTooltip('Previous ayah'), findsOneWidget);
      expect(find.byTooltip('Next ayah'), findsOneWidget);
      expect(find.byTooltip('Stop'), findsOneWidget);
      expect(find.byTooltip('Repeat each ayah'), findsOneWidget);
      expect(find.byTooltip('Playback speed'), findsOneWidget);
      expect(find.text('×1'), findsNWidgets(2));
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      _expectTargets(tester);

      h.engine
        // The player measures the ayah as long as its times in the surah say.
        ..length(h.state.timeline.lengthOf(h.state.index))
        ..tick(const Duration(seconds: 5));
      await tester.pump();
      expect(
        tester
            .widget<LinearProgressIndicator>(
              find.byType(LinearProgressIndicator),
            )
            .value,
        // The line is the whole queue's, not the clip's.
        closeTo(
          h.state.queuePosition.inMilliseconds /
              h.state.queueDuration!.inMilliseconds,
          0.001,
        ),
      );
      expect(h.state.queuePosition, const Duration(seconds: 5));
    });

    testWidgets('pause then play', (tester) async {
      final h = await pumpRecitationBar(tester, locale: const Locale('en'));
      await tester.tap(find.text('Listen'));
      await _settle(tester);
      await tester.tap(find.byTooltip('Pause'));
      await _settle(tester);
      expect(h.state.status, RecitationStatus.paused);
      expect(find.byTooltip('Play'), findsOneWidget);
      await tester.tap(find.byTooltip('Play'));
      await _settle(tester);
      expect(h.state.status, RecitationStatus.playing);
    });

    testWidgets('repeat cycles 1, 2, 3, 5, endless and back', (tester) async {
      final h = await pumpRecitationBar(tester, locale: const Locale('en'));
      await tester.tap(find.text('Listen'));
      await _settle(tester);
      final seen = <int>[];
      for (var i = 0; i < 5; i++) {
        await tester.tap(find.byTooltip('Repeat each ayah'));
        await _settle(tester);
        seen.add(h.container.read(recitationPrefsProvider).value!.repeat);
      }
      expect(seen, [2, 3, 5, RecitationPrefs.maxRepeat, 1]);
      for (var i = 0; i < 4; i++) {
        await tester.tap(find.byTooltip('Repeat each ayah'));
        await _settle(tester);
      }
      expect(find.text('∞'), findsOneWidget);
    });

    testWidgets('speed cycles 1, 1.25, 1.5, 0.75', (tester) async {
      final h = await pumpRecitationBar(tester, locale: const Locale('en'));
      await tester.tap(find.text('Listen'));
      await _settle(tester);
      final seen = <double>[];
      for (var i = 0; i < 4; i++) {
        await tester.tap(find.byTooltip('Playback speed'));
        await _settle(tester);
        seen.add(h.engine.speed);
      }
      expect(seen, [1.25, 1.5, 0.75, 1]);
    });

    testWidgets('next, previous and stop', (tester) async {
      final h = await pumpRecitationBar(tester, locale: const Locale('en'));
      await tester.tap(find.text('Listen'));
      await _settle(tester);
      await tester.tap(find.byTooltip('Next ayah'));
      await _settle(tester);
      expect(h.state.index, 1);
      await tester.tap(find.byTooltip('Previous ayah'));
      await _settle(tester);
      expect(h.state.index, 0);
      await tester.tap(find.byTooltip('Stop'));
      await _settle(tester);
      expect(h.state.status, RecitationStatus.idle);
      // Back to the offer to listen, the ayah being still selected.
      expect(find.text('Listen'), findsOneWidget);
    });

    testWidgets('offline: a plain message and a retry, never silent', (
      tester,
    ) async {
      final h = await pumpRecitationBar(tester);
      h.store.failure = AyahAudioFailure.network;
      h.engine.failWhen = (_) => true;
      await tester.tap(find.text('استمع'));
      await _settle(tester);
      expect(h.state.status, RecitationStatus.error);
      expect(h.state.error, RecitationErrorKind.offline);
      expect(find.text('لا يوجد اتصال، هذه الآية غير محفوظة'), findsOneWidget);
      expect(find.text('إعادة المحاولة'), findsOneWidget);
      _expectTargets(tester);

      // Back online: retry plays.
      h.store.failure = null;
      h.engine.failWhen = null;
      await tester.tap(find.text('إعادة المحاولة'));
      await _settle(tester);
      expect(h.state.status, RecitationStatus.playing);
      expect(find.text('إعادة المحاولة'), findsNothing);
    });

    for (final (name, size) in <(String, Size)>[
      ('compact', const Size(360, 700)),
      ('medium', const Size(700, 900)),
      ('expanded', const Size(1200, 800)),
    ]) {
      testWidgets('$name width while playing and in error', (tester) async {
        final h = await pumpRecitationBar(tester, size: size, textScale: 1);
        await tester.tap(find.text('استمع'));
        await _settle(tester);
        _expectTargets(tester);
        expect(tester.takeException(), isNull);
        h.engine.fail(StateError('x'), index: 0);
        await _settle(tester);
        expect(tester.takeException(), isNull);
        expect(
          tester.getSize(find.byType(RecitationBar)).width,
          lessThanOrEqualTo(560),
        );
      });
    }

    testWidgets('large text while playing and failing', (tester) async {
      final h = await pumpRecitationBar(tester, textScale: 2);
      h.store.failure = AyahAudioFailure.network;
      h.engine.failWhen = (_) => true;
      await tester.tap(find.text('استمع'));
      await _settle(tester);
      expect(tester.takeException(), isNull);
      h.store.failure = null;
      h.engine.failWhen = null;
      await tester.tap(find.text('إعادة المحاولة'));
      await _settle(tester);
      expect(tester.takeException(), isNull);
      _expectTargets(tester);
    });

    testWidgets('dark theme while playing', (tester) async {
      await pumpRecitationBar(tester, theme: AppTheme.dark);
      await tester.tap(find.text('استمع'));
      await _settle(tester);
      expect(tester.takeException(), isNull);
    });

    testWidgets('semantics while playing: every control is named', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpRecitationBar(tester, locale: const Locale('en'));
      await tester.tap(find.text('Listen'));
      await _settle(tester);
      // Icon buttons are named by their tooltip, the rest by their label.
      for (final tip in ['Pause', 'Previous ayah', 'Next ayah', 'Stop']) {
        final node = tester.getSemantics(find.byTooltip(tip));
        expect(node.tooltip, tip);
        expect(
          node,
          matchesSemantics(
            hasTapAction: true,
            isButton: true,
            isEnabled: true,
            hasEnabledState: true,
            isFocusable: true,
            tooltip: tip,
            hasFocusAction: true,
          ),
          reason: tip,
        );
      }
      for (final label in [
        'Reciter: Mishary Alafasy',
        'Repeat each ayah: ×1',
        'Speed: ×1',
        'Progress of this ayah',
      ]) {
        expect(find.bySemanticsLabel(label), findsOneWidget, reason: label);
      }
      handle.dispose();
    });
  });

  group('the reciter\'s name', () {
    for (final locale in ['ar', 'en']) {
      for (final width in [320.0, 360.0, 390.0, 600.0, 840.0, 1100.0, 1400.0]) {
        for (final scale in [1.0, 2.0]) {
          testWidgets('stays on one line: $locale, $width wide, text $scale', (
            tester,
          ) async {
            await pumpRecitationBar(
              tester,
              locale: Locale(locale),
              size: Size(width, 800),
              textScale: scale,
              body: (context) => const Align(
                alignment: AlignmentDirectional.bottomCenter,
                child: RecitationBar(selected: AyahRef(2, 255)),
              ),
            );
            await tester.tap(find.text(locale == 'ar' ? 'استمع' : 'Listen'));
            await _settle(tester);
            final name = find.text(
              locale == 'ar' ? 'مشاري راشد العفاسي' : 'Mishary Alafasy',
            );
            final paragraph = tester.renderObject<RenderParagraph>(
              find.descendant(of: name, matching: find.byType(RichText)),
            );
            final lines = paragraph
                .getBoxesForSelection(
                  TextSelection(
                    baseOffset: 0,
                    extentOffset: paragraph.text.toPlainText().length,
                  ),
                )
                .map((box) => box.top.round())
                .toSet();
            expect(lines, hasLength(1));
            expect(find.byIcon(Icons.repeat_rounded), findsOneWidget);
            expect(find.byIcon(Icons.speed_rounded), findsOneWidget);
            expect(tester.takeException(), isNull);
          });
        }
      }
    }
  });

  test('the repeat and speed steps stay inside what the player accepts', () {
    expect(
      RecitationBar.repeatSteps.every(
        (s) => s >= RecitationPrefs.minRepeat && s <= RecitationPrefs.maxRepeat,
      ),
      isTrue,
    );
    expect(
      RecitationBar.speedSteps.every(
        (s) => s >= RecitationPrefs.minSpeed && s <= RecitationPrefs.maxSpeed,
      ),
      isTrue,
    );
  });
}
