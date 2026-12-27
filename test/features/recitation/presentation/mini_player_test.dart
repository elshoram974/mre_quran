import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/features/mushaf/presentation/reader_bar.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/core/theme/app_tokens.dart';
import 'package:mre_quran/features/quran_index/domain/quran_metadata.dart';
import 'package:mre_quran/features/recitation/application/recitation_controller.dart';
import 'package:mre_quran/features/recitation/data/ayah_audio_fetcher.dart';
import 'package:mre_quran/features/recitation/presentation/full_player_sheet.dart';
import 'package:mre_quran/features/recitation/presentation/mini_player.dart';

import '../../../helpers/recitation_bar_app.dart';

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 20));
  }
}

Future<RecitationBarHarness> _pump(
  WidgetTester tester, {
  Locale locale = const Locale('ar'),
  ThemeData? theme,
  Size size = const Size(390, 844),
  double textScale = 1,
  double width = 360,
}) => pumpRecitationBar(
  tester,
  locale: locale,
  theme: theme,
  size: size,
  textScale: textScale,
  body: (_) => Align(
    alignment: AlignmentDirectional.bottomCenter,
    child: SizedBox(width: width, child: const MiniPlayer()),
  ),
);

Future<void> _play(WidgetTester tester, RecitationBarHarness h) async {
  unawaited(h.controller.playFromAyah(const AyahRef(1, 1)));
  await _settle(tester);
}

Finder get _inMini => find.descendant(
  of: find.byType(MiniPlayer),
  matching: find.byType(IconButton),
);

void main() {
  testWidgets('idle: nothing is drawn', (tester) async {
    await _pump(tester);
    expect(tester.getSize(find.byType(MiniPlayer)).height, 0);
    expect(_inMini, findsNothing);
  });

  testWidgets('playing: title, reciter, pause and next', (tester) async {
    final h = await _pump(tester);
    await _play(tester, h);
    expect(h.state.status, RecitationStatus.playing);
    expect(find.textContaining('آية ١ من ٧'), findsOneWidget);
    expect(find.textContaining('مشاري راشد العفاسي'), findsOneWidget);
    expect(find.byTooltip('إيقاف مؤقت'), findsOneWidget);
    expect(find.byTooltip('الآية التالية'), findsOneWidget);
    expect(
      tester.getSize(find.byType(MiniPlayer)).height,
      greaterThanOrEqualTo(AppTokens.miniPlayerHeight),
    );
  });

  testWidgets('English LTR', (tester) async {
    final h = await _pump(tester, locale: const Locale('en'));
    await _play(tester, h);
    expect(find.textContaining('Ayah 1'), findsOneWidget);
    expect(find.textContaining('Surah'), findsOneWidget);
    expect(find.textContaining('Mishary Alafasy'), findsOneWidget);
  });

  testWidgets('pause and play go to the controller', (tester) async {
    final h = await _pump(tester);
    await _play(tester, h);
    await tester.tap(find.byTooltip('إيقاف مؤقت'));
    await _settle(tester);
    expect(h.state.status, RecitationStatus.paused);
    expect(h.engine.isPlaying, isFalse);
    await tester.tap(find.byTooltip('تشغيل'));
    await _settle(tester);
    expect(h.state.status, RecitationStatus.playing);
  });

  for (final (locale, tooltip, icon) in <(Locale, String, IconData)>[
    (const Locale('ar'), 'الآية التالية', Icons.skip_previous_rounded),
    (const Locale('en'), 'Next ayah', Icons.skip_next_rounded),
  ]) {
    testWidgets('next points the way reading goes in ${locale.languageCode}', (
      tester,
    ) async {
      final h = await _pump(tester, locale: locale);
      await _play(tester, h);
      final shown = tester.widget<Icon>(
        find.descendant(
          of: find.byTooltip(tooltip),
          matching: find.byType(Icon),
        ),
      );
      expect(shown.icon, icon);
    });
  }

  testWidgets('next goes to the next ayah', (tester) async {
    final h = await _pump(tester);
    await _play(tester, h);
    await tester.tap(find.byTooltip('الآية التالية'));
    await _settle(tester);
    expect(h.state.index, 1);
    expect(find.textContaining('آية ٢ من ٧'), findsOneWidget);
  });

  testWidgets('a narrow bar gives «next» up to the words, not the Mushaf', (
    tester,
  ) async {
    final h = await _pump(tester, width: 280);
    await _play(tester, h);
    expect(find.byTooltip('تابِع في المصحف'), findsOneWidget);
    expect(find.byTooltip('الآية التالية'), findsNothing);
    expect(find.byTooltip('إيقاف'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('loading shows a spinner and a disabled button', (tester) async {
    final h = await _pump(tester);
    h.engine.loadGate = Completer<void>();
    unawaited(h.controller.playFromAyah(const AyahRef(1, 1)));
    await _settle(tester);
    expect(h.state.status, RecitationStatus.loading);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    final button = tester.widget<IconButton>(
      find.widgetWithIcon(IconButton, Icons.skip_previous_rounded).first,
    );
    expect(button.onPressed, isNotNull);
    h.engine.loadGate!.complete();
    await _settle(tester);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('the play button keeps the accent while loading', (tester) async {
    final h = await _pump(tester, theme: AppTheme.dark);
    h.engine.loadGate = Completer<void>();
    unawaited(h.controller.playFromAyah(const AyahRef(1, 1)));
    await _settle(tester);
    final scheme = AppTheme.dark.colorScheme;
    final button = tester.widget<IconButton>(
      find.ancestor(
        of: find.byType(CircularProgressIndicator),
        matching: find.byType(IconButton),
      ),
    );
    expect(button.onPressed, isNull);
    final disabled = <WidgetState>{WidgetState.disabled};
    expect(button.style!.backgroundColor!.resolve(disabled), scheme.primary);
    expect(button.style!.foregroundColor!.resolve(disabled), scheme.onPrimary);
    final spinner = tester.widget<CircularProgressIndicator>(
      find.byType(CircularProgressIndicator),
    );
    expect(spinner.color, scheme.onPrimary);
    h.engine.loadGate!.complete();
    await _settle(tester);
  });

  testWidgets('progress line follows the whole queue', (tester) async {
    final h = await _pump(tester);
    await _play(tester, h);
    // The player measures the ayah as long as its times in the surah say.
    h.engine.length(h.state.timeline.lengthOf(h.state.index));
    h.engine.tick(const Duration(seconds: 5));
    await _settle(tester);
    final line = tester.widget<LinearProgressIndicator>(
      find.descendant(
        of: find.byType(MiniPlayer),
        matching: find.byType(LinearProgressIndicator),
      ),
    );
    expect(h.state.queuePosition, const Duration(seconds: 5));
    expect(
      line.value,
      closeTo(
        h.state.queuePosition.inMilliseconds /
            h.state.queueDuration!.inMilliseconds,
        0.001,
      ),
    );
    expect(line.value, lessThan(0.5));
  });

  testWidgets('tapping the words opens the full player', (tester) async {
    final h = await _pump(tester);
    await _play(tester, h);
    await tester.tap(find.textContaining('آية ١ من ٧'));
    await _settle(tester);
    expect(find.byType(FullPlayerSheet), findsOneWidget);
  });

  testWidgets('a press off the words opens it too, and its effect fills the '
      'whole bar', (tester) async {
    final h = await _pump(tester);
    await _play(tester, h);
    final bar = tester.getRect(find.byType(ReaderFloatingSurface));
    // The one ink well around the bar, as large as the bar itself.
    final press = find
        .ancestor(of: find.byType(AnimatedSize), matching: find.byType(InkWell))
        .first;
    expect(tester.getRect(press), bar);
    await tester.tapAt(Offset(bar.center.dx, bar.top + 3));
    await _settle(tester);
    expect(find.byType(FullPlayerSheet), findsOneWidget);
  });

  testWidgets('error: a plain message and a retry that plays again', (
    tester,
  ) async {
    final h = await _pump(tester);
    h.store.failure = AyahAudioFailure.network;
    h.engine.failWhen = (_) => true;
    await _play(tester, h);
    expect(h.state.status, RecitationStatus.error);
    expect(find.text('لا يوجد اتصال، هذه الآية غير محفوظة'), findsOneWidget);
    expect(find.text('إعادة المحاولة'), findsOneWidget);
    expect(find.byTooltip('الآية التالية'), findsNothing);

    h.store.failure = null;
    h.engine.failWhen = null;
    await tester.tap(find.text('إعادة المحاولة'));
    await _settle(tester);
    expect(h.state.status, RecitationStatus.playing);
    expect(find.text('إعادة المحاولة'), findsNothing);
  });

  testWidgets('paused shows the play button', (tester) async {
    final h = await _pump(tester);
    await _play(tester, h);
    await h.controller.pause();
    await _settle(tester);
    expect(find.byTooltip('تشغيل'), findsOneWidget);
  });

  testWidgets('the close button stops and hides it', (tester) async {
    final h = await _pump(tester);
    await _play(tester, h);
    await h.controller.pause();
    await _settle(tester);
    await tester.tap(find.byTooltip('إيقاف'));
    await _settle(tester);
    expect(h.state.status, RecitationStatus.idle);
    expect(tester.getSize(find.byType(MiniPlayer)).height, 0);
  });

  testWidgets('stopping hides it again', (tester) async {
    final h = await _pump(tester);
    await _play(tester, h);
    await h.controller.stop();
    await _settle(tester);
    expect(tester.getSize(find.byType(MiniPlayer)).height, 0);
  });

  for (final (name, size) in <(String, Size)>[
    ('compact', const Size(360, 700)),
    ('medium', const Size(700, 900)),
    ('expanded', const Size(1200, 800)),
  ]) {
    for (final (mode, theme, scale) in <(String, ThemeData, double)>[
      ('light', AppTheme.light, 1.0),
      ('dark 2.0 text', AppTheme.dark, 2.0),
    ]) {
      testWidgets('$name, $mode: 48 dp targets, no overflow', (tester) async {
        final h = await _pump(
          tester,
          size: size,
          theme: theme,
          textScale: scale,
        );
        await _play(tester, h);
        final controls = _inMini.evaluate().toList();
        expect(controls, hasLength(4));
        for (final element in controls) {
          final box = tester.getSize(
            find.byElementPredicate((e) => e == element),
          );
          expect(box.width, greaterThanOrEqualTo(AppTokens.minTarget));
          expect(box.height, greaterThanOrEqualTo(AppTokens.minTarget));
        }
        final body = tester.getSize(
          find
              .descendant(
                of: find.byType(MiniPlayer),
                matching: find.byType(InkWell),
              )
              .last,
        );
        expect(body.height, greaterThanOrEqualTo(AppTokens.minTarget));
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('error at 2.0 text does not overflow', (tester) async {
    final h = await _pump(tester, textScale: 2, size: const Size(360, 700));
    h.store.failure = AyahAudioFailure.network;
    h.engine.failWhen = (_) => true;
    await _play(tester, h);
    expect(find.text('إعادة المحاولة'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('semantics: the body is a button that opens the player', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final h = await _pump(tester);
    await _play(tester, h);
    expect(find.bySemanticsLabel(RegExp('سورة الفاتحة')), findsWidgets);
    expect(
      find.byWidgetPredicate(
        (w) => w is Semantics && w.properties.hint == 'افتح المشغّل',
      ),
      findsOneWidget,
    );
    expect(
      tester
          .getSemantics(find.byTooltip('الآية التالية'))
          .getSemanticsData()
          .flagsCollection
          .isButton,
      isTrue,
    );
    handle.dispose();
  });
}
