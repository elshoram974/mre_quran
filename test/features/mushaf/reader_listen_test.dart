import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/core/hints/hints.dart';
import 'package:mre_quran/core/l10n/l10n.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/features/bookmarks/application/bookmarks_provider.dart';
import 'package:mre_quran/features/mushaf/application/ayah_selection_provider.dart';
import 'package:mre_quran/features/mushaf/application/highlighted_ayah_provider.dart';
import 'package:mre_quran/features/mushaf/application/reader_immersive_provider.dart';
import 'package:mre_quran/features/mushaf/application/reading_position_provider.dart';
import 'package:mre_quran/features/mushaf/application/recitation_follow.dart';
import 'package:mre_quran/features/mushaf/application/svg_page_providers.dart';
import 'package:mre_quran/features/mushaf/presentation/ayah_actions_sheet.dart';
import 'package:mre_quran/features/mushaf/presentation/flip/book_flip.dart';
import 'package:mre_quran/features/mushaf/presentation/ayah_selection_bar.dart';
import 'package:mre_quran/features/mushaf/presentation/mushaf_page.dart';
import 'package:mre_quran/features/mushaf/presentation/mushaf_page_view.dart';
import 'package:mre_quran/features/mushaf/presentation/reader_bar.dart';
import 'package:mre_quran/features/quran_index/application/quran_metadata_provider.dart';
import 'package:mre_quran/features/quran_index/domain/quran_metadata.dart';
import 'package:mre_quran/features/quran_text/application/ayah_texts_provider.dart';
import 'package:mre_quran/features/quran_text/application/quran_text_providers.dart';
import 'package:mre_quran/features/quran_text/domain/ayah_texts.dart';
import 'package:mre_quran/features/quran_text/domain/quran_text.dart';
import 'package:mre_quran/features/recitation/application/playlist_memory_provider.dart';
import 'package:mre_quran/features/recitation/application/last_played_provider.dart';
import 'package:mre_quran/features/recitation/application/playlists_providers.dart';
import 'package:mre_quran/features/recitation/domain/playlist.dart';
import 'package:mre_quran/features/recitation/application/recitation_controller.dart';
import 'package:mre_quran/features/recitation/application/recitation_handler.dart';
import 'package:mre_quran/features/recitation/application/recitation_providers.dart';
import 'package:mre_quran/features/recitation/data/reciters_catalogue.dart';
import 'package:mre_quran/features/recitation/domain/clip_map.dart';
import 'package:mre_quran/features/recitation/domain/recitation_item.dart';
import 'package:mre_quran/features/recitation/presentation/recitation_bar.dart';
import 'package:mre_quran/features/settings/application/digits_provider.dart';
import 'package:mre_quran/features/settings/application/settings_provider.dart';
import 'package:mre_quran/features/settings/domain/app_settings.dart';
import 'package:mre_quran/l10n/generated/app_localizations.dart';

import '../../helpers/memory_playlist_memory_repository.dart';
import '../../helpers/fake_ayah_audio_store.dart';
import '../../helpers/fake_quran_metadata_source.dart';
import '../../helpers/fake_quran_text_source.dart';
import '../../helpers/fake_recitation_engine.dart';
import '../../helpers/memory_bookmarks_repository.dart';
import '../../helpers/memory_last_played_repository.dart';
import '../../helpers/memory_playlists_repository.dart';
import '../../helpers/memory_reading_position_repository.dart';
import '../../helpers/memory_recitation_prefs_repository.dart';
import '../../helpers/memory_settings_repository.dart';
import '../../helpers/no_hints_repository.dart';
import '../../helpers/quran_fonts.dart';
import '../../helpers/fake_istiadha_store.dart';

/// Every layer of the reader that sees a recitation, with the player faked.
class _Rig {
  _Rig(this.tester, this.container, this.engine, this.positions);

  final WidgetTester tester;
  final ProviderContainer container;
  final FakeRecitationEngine engine;
  final MemoryReadingPositionRepository positions;

  RecitationController get player =>
      container.read(recitationControllerProvider.notifier);

  /// Runs [action] while frames are drawn, so the player's awaits finish.
  Future<void> run(Future<void> Function() action) async {
    final done = action();
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    await done;
    await tester.pump(const Duration(milliseconds: 400));
  }

  /// The surah whose basmala each [MushafPageView] on screen highlights.
  List<int> get basmalaHighlighted => [
    for (final view in tester.widgetList<MushafPageView>(
      find.byType(MushafPageView),
    ))
      ?view.selectedBasmala,
  ];

  /// The ayah each [MushafPageView] on screen highlights.
  List<AyahRef> get highlighted => [
    for (final view in tester.widgetList<MushafPageView>(
      find.byType(MushafPageView),
    ))
      if (view.selected case final range? when range.isSingle) range.start,
  ];
}

Future<_Rig> _pump(
  WidgetTester tester, {
  int page = 1,
  String locale = 'ar',
  double width = 390,
  double height = 844,
  double textScale = 1,
  ThemeData? theme,
  ClipMap? map,
  ReaderPageLayout layout = ReaderPageLayout.single,
  MushafEdition edition = MushafEditions.hafs,
}) async {
  tester.view.physicalSize = Size(width, height);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final engine = FakeRecitationEngine();
  final positions = MemoryReadingPositionRepository()..page = page;
  final container = ProviderContainer(
    overrides: [
      hintsRepositoryProvider.overrideWithValue(NoHintsRepository()),
      quranMetadataSourceProvider.overrideWithValue(FakeQuranMetadataSource()),
      quranTextSourceProvider.overrideWithValue(FakeQuranTextSource()),
      bookmarksRepositoryProvider.overrideWithValue(
        MemoryBookmarksRepository(),
      ),
      readingPositionRepositoryProvider.overrideWithValue(positions),
      settingsRepositoryProvider.overrideWithValue(
        MemorySettingsRepository()
          ..settings = AppSettings(
            localeCode: locale,
            readerMode: ReaderMode.text,
            readerPageLayout: layout,
          ),
      ),
      istiadhaStoreProvider.overrideWithValue(FakeIstiadhaStore()),
      recitationEngineProvider.overrideWithValue(engine),
      ayahAudioStoreProvider.overrideWithValue(FakeAyahAudioStore()),
      recitationHandlerProvider.overrideWith(
        (ref) async => RecitationHandler(),
      ),
      recitationLabelsProvider.overrideWith(
        (ref) => RecitationLabels(
          languageCode: locale,
          surahName: (s) => 'S$s',
          formatNumber: (n) => formatDigits(n, arabic: locale == 'ar'),
        ),
      ),
      recitationPrefsRepositoryProvider.overrideWithValue(
        MemoryRecitationPrefsRepository(),
      ),
      playlistMemoryRepositoryProvider.overrideWithValue(
        MemoryPlaylistMemoryRepository(),
      ),
      lastPlayedRepositoryProvider.overrideWithValue(
        MemoryLastPlayedRepository(),
      ),
      recitationPlaylistsRepositoryProvider.overrideWithValue(
        MemoryPlaylistsRepository([
          Playlist(id: 'p1', name: 'قائمتي', updatedAt: DateTime(2026)),
        ]),
      ),
      printedEditionProvider.overrideWithValue(edition),
      clipMapProvider.overrideWith((ref) => map ?? ClipMap.identity),
    ],
  );
  addTearDown(container.dispose);
  if (!edition.matchesAppText) {
    // Another reading's text is read from its asset, off the test's clock.
    // The metadata is read on the test's clock, which the player awaits it on.
    container.listen(quranMetadataProvider, (_, _) {});
    await tester.pump();
    await tester.runAsync(() {
      container.listen(editionTextsProvider(edition), (_, _) {});
      return container.read(editionTextsProvider(edition).future);
    });
  }
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MediaQuery(
        data: MediaQueryData.fromView(tester.view)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: MaterialApp(
          theme: theme,
          locale: Locale(locale),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: appLocalizationsDelegates,
          home: const Scaffold(body: MushafPage()),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return _Rig(tester, container, engine, positions);
}

Future<void> _choose(_Rig rig, AyahRef ayah) async {
  final texts = await rig.tester.runAsync(
    () => rig.container.read(editionTextsProvider(MushafEditions.hafs).future),
  );
  rig.container
      .read(ayahSelectionProvider.notifier)
      .start(MushafEditions.hafs, texts!, ayah);
  await rig.tester.pump(const Duration(milliseconds: 600));
}

/// Drags the book by [dx] and lets the page settle.
Future<void> _turnByHand(WidgetTester tester, double dx) async {
  await tester.drag(find.byType(BookFlip), Offset(dx, 0));
  for (var i = 0; i < 20; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

int _pageOf(_Rig rig, AyahRef ayah) => rig.container
    .read(quranMetadataProvider)
    .requireValue
    .pageOf(ayah.surah, ayah.ayah);

void main() {
  setUpAll(() => loadQuranFonts(uiFont: true));

  testWidgets('choosing an ayah shows the recitation bar for it', (
    tester,
  ) async {
    final rig = await _pump(tester);
    expect(find.byType(RecitationBar), findsNothing);
    await _choose(rig, const AyahRef(1, 3));
    final bar = tester.widget<RecitationBar>(find.byType(RecitationBar));
    expect(bar.selected, const AyahRef(1, 3));
    // Beside the selection's own bar, not over it.
    final selection = tester.getRect(find.byType(AyahSelectionBar));
    final listen = tester.getRect(find.byType(RecitationBar));
    expect(selection.overlaps(listen), isFalse);
    rig.container.read(ayahSelectionProvider.notifier).clear();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(RecitationBar), findsNothing);
  });

  for (final (name, map, from, to) in <(String, ClipMap?, AyahRef, AyahRef)>[
    ('as chosen', null, const AyahRef(2, 5), const AyahRef(2, 10)),
    (
      'in Hafs numbering for an edition that counts differently',
      ClipMap({
        const AyahRef(2, 5): const [AyahRef(2, 6), AyahRef(2, 7)],
        const AyahRef(2, 10): const [AyahRef(2, 11), AyahRef(2, 12)],
      }),
      const AyahRef(2, 6),
      const AyahRef(2, 12),
    ),
  ]) {
    testWidgets('listening to a chosen range plays exactly it, $name', (
      tester,
    ) async {
      final rig = await _pump(tester, map: map);
      await _choose(rig, const AyahRef(2, 5));
      rig.container
          .read(ayahSelectionProvider.notifier)
          .extendTo(const AyahRef(2, 10), limit: 50);
      await tester.pump(const Duration(milliseconds: 600));
      // No «this ayah / to the end» to choose for a range.
      expect(find.byIcon(Icons.playlist_play_rounded), findsNothing);
      await tester.tap(
        find.descendant(
          of: find.byType(RecitationBar),
          matching: find.text('استمع'),
        ),
      );
      await rig.run(() async {});
      final queue = rig.container.read(recitationControllerProvider).queue;
      expect(queue.items.first.ayahRef, from);
      expect(queue.items.last.ayahRef, to);
      expect(queue.length, to.ayah - from.ayah + 1);
      expect(queue.continuesToNextSurah, isFalse);
      await rig.run(() => rig.player.stop());
    });
  }

  for (final (name, width, height, scale) in <(String, double, double, double)>[
    ('portrait', 390, 844, 1),
    ('small, large text', 320, 640, 2),
    ('on its side', 844, 390, 1),
  ]) {
    testWidgets('while something plays, a selection is one tap away and the '
        'player stays in reach: $name', (tester) async {
      final rig = await _pump(
        tester,
        width: width,
        height: height,
        textScale: scale,
      );
      await rig.run(() => rig.player.playAyah(const AyahRef(1, 2)));
      await _choose(rig, const AyahRef(1, 4));
      final bar = find.byType(RecitationBar);
      Finder inBar(Finder finder) => find.descendant(of: bar, matching: finder);
      expect(inBar(find.byTooltip('إيقاف')), findsOneWidget);
      await tester.tap(inBar(find.byTooltip('إيقاف مؤقت')));
      await rig.run(() async {});
      expect(rig.engine.isPlaying, isFalse);
      rig.container
          .read(ayahSelectionProvider.notifier)
          .extendTo(const AyahRef(1, 6), limit: 50);
      await tester.pump(const Duration(milliseconds: 600));
      await tester.tap(inBar(find.text('استمع')));
      await rig.run(() async {});
      final queue = rig.container.read(recitationControllerProvider).queue;
      expect(queue.items.first.ayahRef, const AyahRef(1, 4));
      expect(queue.items.last.ayahRef, const AyahRef(1, 6));
      expect(rig.engine.isPlaying, isTrue);
      expect(tester.takeException(), isNull);
      await rig.run(() => rig.player.stop());
    });
  }

  testWidgets('adding an ayah to a playlist from its actions plays nothing', (
    tester,
  ) async {
    final rig = await _pump(tester);
    final texts = await tester.runAsync(
      () =>
          rig.container.read(editionTextsProvider(MushafEditions.hafs).future),
    );
    unawaited(
      showAyahActions(
        tester.element(find.byType(MushafPage)),
        texts!,
        const AyahRef(1, 2),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('أضف إلى قائمة'));
    await rig.run(() async {});
    await tester.tap(find.text('قائمتي'));
    await rig.run(() async {});
    final lists = rig.container.read(playlistsProvider).requireValue;
    expect(lists.single.entries, hasLength(1));
    final state = rig.container.read(recitationControllerProvider);
    expect(state.status, RecitationStatus.idle);
    expect(rig.engine.isPlaying, isFalse);
  });

  testWidgets('a recitation keeps its controls once the choosing is over', (
    tester,
  ) async {
    final rig = await _pump(tester);
    await rig.run(() => rig.player.playAyah(const AyahRef(1, 2)));
    var bar = tester.widget<RecitationBar>(find.byType(RecitationBar));
    expect(bar.selected, isNull);
    // Above the page controls, which stay.
    expect(
      tester.getRect(find.byType(RecitationBar)).bottom,
      lessThanOrEqualTo(tester.getRect(find.byTooltip('العرض')).top),
    );
    // Put away with the bars.
    rig.container.read(readerImmersiveProvider.notifier).hide();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(RecitationBar), findsNothing);
    rig.container.read(readerImmersiveProvider.notifier).exit();
    await tester.pump(const Duration(milliseconds: 600));
    // Choosing an ayah hands the bar to the selection's.
    await _choose(rig, const AyahRef(1, 4));
    bar = tester.widget<RecitationBar>(find.byType(RecitationBar));
    expect(bar.selected, const AyahRef(1, 4));
    rig.container.read(ayahSelectionProvider.notifier).clear();
    await rig.run(() => rig.player.stop());
    expect(find.byType(RecitationBar), findsNothing);
  });

  testWidgets('the ayah recited is highlighted and the highlight follows', (
    tester,
  ) async {
    final rig = await _pump(tester);
    expect(rig.highlighted, isEmpty);
    await rig.run(() => rig.player.playFromAyah(const AyahRef(1, 2)));
    expect(rig.highlighted, [const AyahRef(1, 2)]);
    rig.engine.stepTo(1);
    await tester.pump();
    expect(rig.highlighted, [const AyahRef(1, 3)]);
    // The person's own choice wins over it while they are choosing.
    await _choose(rig, const AyahRef(1, 6));
    expect(rig.highlighted, [const AyahRef(1, 6)]);
    rig.container.read(ayahSelectionProvider.notifier).clear();
    await tester.pump();
    expect(rig.highlighted, [const AyahRef(1, 3)]);
    await rig.run(() => rig.player.stop());
    expect(rig.highlighted, isEmpty);
  });

  testWidgets('a paused recitation leaves the ayah arrived at highlighted', (
    tester,
  ) async {
    final rig = await _pump(tester);
    rig.container
        .read(highlightedAyahProvider.notifier)
        .show(const AyahRef(1, 5));
    await tester.pump();
    expect(rig.highlighted, [const AyahRef(1, 5)]);
    await rig.run(() => rig.player.playAyah(const AyahRef(1, 2)));
    expect(rig.highlighted, [const AyahRef(1, 2)]);
    await rig.run(() => rig.player.pause());
    expect(rig.highlighted, [const AyahRef(1, 5)]);
    await rig.run(() => rig.player.resume());
    expect(rig.highlighted, [const AyahRef(1, 2)]);
  });

  testWidgets('one ayah of two Hafs clips stays highlighted through both', (
    tester,
  ) async {
    const warsh = AyahRef(1, 2);
    final rig = await _pump(
      tester,
      map: ClipMap({
        warsh: const [AyahRef(1, 2), AyahRef(1, 3)],
      }),
    );
    await rig.run(() => rig.player.playAyah(warsh));
    expect(rig.container.read(recitationControllerProvider).queue.length, 2);
    expect(rig.highlighted, [warsh]);
    rig.engine.stepTo(1);
    await tester.pump();
    expect(rig.container.read(currentAyahProvider), warsh);
    expect(rig.highlighted, [warsh]);
  });

  testWidgets('the page turns to the ayah recited, only in view', (
    tester,
  ) async {
    final rig = await _pump(tester);
    const far = AyahRef(2, 200);
    final target = _pageOf(rig, far);
    expect(target, greaterThan(1));
    await rig.run(() => rig.player.playAyah(far));
    expect(rig.container.read(readingPositionProvider).value, target);
    expect(rig.highlighted, [far]);
    // The saved place is where the person was reading, not where it followed.
    expect(rig.positions.page, 1);
  });

  testWidgets('a turn by hand stops the following until Follow is tapped', (
    tester,
  ) async {
    final rig = await _pump(tester);
    const far = AyahRef(2, 200);
    final farPage = _pageOf(rig, far);
    await rig.run(() => rig.player.playAyah(far));
    expect(rig.container.read(readingPositionProvider).value, farPage);
    // The person turns a page with their hand.
    await _turnByHand(tester, 300);
    expect(rig.container.read(readerDetachedProvider), isTrue);
    final held = rig.container.read(readingPositionProvider).value;
    expect(held, isNot(farPage));
    // The saved place follows the person's own turn.
    expect(rig.positions.page, held);
    // The next ayah, on another page, does not take the book away.
    const next = AyahRef(3, 100);
    await rig.run(() => rig.player.playAyah(next));
    expect(rig.container.read(readingPositionProvider).value, held);
    // The chip is on the bars, which the turn put away.
    expect(find.text('تابِع التلاوة'), findsNothing);
    rig.container.read(readerImmersiveProvider.notifier).exit();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.tap(find.text('تابِع التلاوة'));
    await tester.pump(const Duration(milliseconds: 600));
    expect(
      rig.container.read(readingPositionProvider).value,
      _pageOf(rig, next),
    );
    expect(rig.container.read(readerDetachedProvider), isFalse);
    expect(find.text('تابِع التلاوة'), findsNothing);
    // Following again: an ayah on yet another page brings the book along.
    await rig.run(() => rig.player.playAyah(far));
    expect(rig.container.read(readingPositionProvider).value, farPage);
  });

  testWidgets('turning by hand onto the recited ayah follows again', (
    tester,
  ) async {
    final rig = await _pump(tester);
    await rig.run(() => rig.player.playAyah(const AyahRef(1, 2)));
    // Forward by hand, then back onto the page of the ayah.
    await _turnByHand(tester, 300);
    expect(rig.container.read(readerDetachedProvider), isTrue);
    await _turnByHand(tester, -300);
    expect(rig.container.read(readingPositionProvider).value, 1);
    expect(rig.container.read(readerDetachedProvider), isFalse);
  });

  testWidgets('following switched off stays off, even on the recited page, '
      'until it is switched on again', (tester) async {
    final rig = await _pump(tester);
    await rig.run(() => rig.player.playAyah(const AyahRef(1, 2)));
    final toggle = find.ancestor(
      of: find.byTooltip('تتبّع القارئ'),
      matching: find.byType(IconButton),
    );
    expect(tester.widget<IconButton>(toggle).isSelected, isTrue);
    await tester.tap(toggle);
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.widget<IconButton>(toggle).isSelected, isFalse);
    // The recited ayah is in view, then leaves it: the book stays.
    await rig.run(() => rig.player.playAyah(const AyahRef(1, 3)));
    await rig.run(() => rig.player.playAyah(const AyahRef(2, 200)));
    expect(rig.container.read(readingPositionProvider).value, 1);
    // On again: straight to the ayah recited, and along from there.
    await tester.tap(toggle);
    await tester.pump(const Duration(milliseconds: 600));
    expect(
      rig.container.read(readingPositionProvider).value,
      _pageOf(rig, const AyahRef(2, 200)),
    );
    expect(rig.highlighted, [const AyahRef(2, 200)]);
    await rig.run(() => rig.player.playAyah(const AyahRef(3, 100)));
    expect(
      rig.container.read(readingPositionProvider).value,
      _pageOf(rig, const AyahRef(3, 100)),
    );
  });

  testWidgets('a paused recitation shows the ayah it stopped on', (
    tester,
  ) async {
    final rig = await _pump(tester);
    await rig.run(() => rig.player.playAyah(const AyahRef(1, 2)));
    await rig.run(() => rig.player.pause());
    expect(rig.highlighted, [const AyahRef(1, 2)]);
    await rig.run(() => rig.player.stop());
    expect(rig.highlighted, isEmpty);
  });

  testWidgets('it does not turn while ayahs are being chosen', (tester) async {
    final rig = await _pump(tester);
    await _choose(rig, const AyahRef(1, 3));
    await rig.run(() => rig.player.playAyah(const AyahRef(2, 200)));
    expect(rig.container.read(readingPositionProvider).value, 1);
  });

  testWidgets('in a spread, the facing page counts as in view', (tester) async {
    final rig = await _pump(
      tester,
      width: 1200,
      height: 900,
      layout: ReaderPageLayout.spread,
    );
    final metadata = rig.container.read(quranMetadataProvider).requireValue;
    const far = AyahRef(2, 200);
    final farPage = _pageOf(rig, far);
    await rig.run(() => rig.player.playAyah(far));
    expect(rig.container.read(readingPositionProvider).value, farPage);
    // An ayah on the page facing it: the book stays.
    final facing = farPage.isOdd ? farPage + 1 : farPage - 1;
    await rig.run(
      () => rig.player.playAyah(metadata.ayahsOnPage(facing).first),
    );
    expect(rig.container.read(readingPositionProvider).value, farPage);
    // An ayah two spreads on: the book follows.
    final onward = farPage + 4;
    await rig.run(
      () => rig.player.playAyah(metadata.ayahsOnPage(onward).first),
    );
    expect(rig.container.read(readingPositionProvider).value, onward);
    expect(rig.positions.page, 1);
  });

  testWidgets('the bars of a failed recitation go with the reader\'s bars', (
    tester,
  ) async {
    final rig = await _pump(tester);
    rig.engine.failWhen = (_) => true;
    await rig.run(() => rig.player.playAyah(const AyahRef(1, 2)));
    await tester.pump(const Duration(seconds: 2));
    expect(
      rig.container.read(recitationControllerProvider).status,
      RecitationStatus.error,
    );
    expect(find.byType(RecitationBar), findsOneWidget);
    rig.container.read(readerImmersiveProvider.notifier).hide();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(RecitationBar), findsNothing);
    rig.container.read(readerImmersiveProvider.notifier).exit();
    rig.container.read(readerScrubberProvider.notifier).open();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(RecitationBar), findsNothing);
    rig.container.read(readerScrubberProvider.notifier).close();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(RecitationBar), findsOneWidget);
  });

  testWidgets('at 2.0 text on a short wide screen the page stays usable', (
    tester,
  ) async {
    final rig = await _pump(tester, width: 844, height: 390, textScale: 2);
    await _choose(rig, const AyahRef(1, 3));
    final bars = tester
        .getRect(find.byType(AyahSelectionBar))
        .expandToInclude(tester.getRect(find.byType(RecitationBar)));
    expect(
      1 - bars.height / 390,
      greaterThanOrEqualTo(0.4),
      reason: 'the bars are ${bars.height} high',
    );
    expect(tester.takeException(), isNull);
  });

  for (final (locale, scale) in [('ar', 1.0), ('en', 1.0), ('en', 2.0)]) {
    testWidgets('on a wide window the player is docked between the page '
        'pills, $locale, text $scale', (tester) async {
      final rig = await _pump(
        tester,
        width: 960,
        height: 820,
        locale: locale,
        textScale: scale,
      );
      await rig.run(() => rig.player.playAyah(const AyahRef(1, 2)));
      final bar = tester.getRect(find.byType(RecitationBar));
      final pill = tester.getRect(find.byType(ReaderPlacePill));
      expect(bar.height, lessThanOrEqualTo(ReaderPlacePill.extent));
      expect(bar.bottom, closeTo(pill.bottom, 1));
      expect(bar.overlaps(pill), isFalse);
      expect(
        bar.overlaps(tester.getRect(find.byIcon(Icons.tune_rounded))),
        isFalse,
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('on a phone the player stands above the page controls', (
    tester,
  ) async {
    final rig = await _pump(tester);
    await rig.run(() => rig.player.playAyah(const AyahRef(1, 2)));
    expect(
      tester.getRect(find.byType(RecitationBar)).bottom,
      lessThanOrEqualTo(tester.getRect(find.byType(ReaderPlacePill)).top),
    );
    expect(tester.takeException(), isNull);
  });

  group('the basmala of the surah being recited', () {
    final reciter = RecitersCatalogue.byId('alafasy')!;
    Future<void> playSurahTwo(_Rig rig) => rig.run(
      () => rig.player.playQueue(
        RecitationQueue(<RecitationItem>[
          RecitationItem(reciter: reciter, surah: 2, ayah: 1, hasBasmala: true),
          RecitationItem(reciter: reciter, surah: 2, ayah: 2),
        ]),
      ),
    );

    final cases = <(String, String, ThemeData?, MushafEdition)>[
      ('arabic', 'ar', null, MushafEditions.hafs),
      ('english', 'en', null, MushafEditions.hafs),
      ('dark', 'ar', AppTheme.dark, MushafEditions.hafs),
      ('Warsh', 'ar', null, MushafEditions.warsh),
    ];
    for (final (name, locale, theme, edition) in cases) {
      testWidgets('$name: lit while it plays, cleared when the ayah starts', (
        tester,
      ) async {
        final rig = await _pump(
          tester,
          page: 2,
          locale: locale,
          theme: theme,
          edition: edition,
        );
        expect(rig.basmalaHighlighted, isEmpty);
        await playSurahTwo(rig);
        expect(
          rig.container.read(recitationControllerProvider).basmalaPlaying,
          isTrue,
        );
        expect(rig.basmalaHighlighted, [2]);
        // Its first ayah is not drawn as well while the basmala is.
        expect(rig.highlighted, isEmpty);
        // The ayah part starts: the basmala goes out, the ayah comes in.
        rig.engine.stepTo(1);
        await tester.pump();
        expect(rig.basmalaHighlighted, isEmpty);
        expect(rig.highlighted, [const AyahRef(2, 1)]);
        await rig.run(() => rig.player.stop());
        expect(rig.basmalaHighlighted, isEmpty);
      });
    }

    testWidgets('a selection wins over it, and a pause clears it', (
      tester,
    ) async {
      final rig = await _pump(tester, page: 2);
      await playSurahTwo(rig);
      expect(rig.basmalaHighlighted, [2]);
      await _choose(rig, const AyahRef(2, 3));
      expect(rig.basmalaHighlighted, isEmpty);
      expect(rig.highlighted, [const AyahRef(2, 3)]);
      rig.container.read(ayahSelectionProvider.notifier).clear();
      await tester.pump();
      expect(rig.basmalaHighlighted, [2]);
      await rig.run(() => rig.player.pause());
      expect(rig.basmalaHighlighted, isEmpty);
    });

    testWidgets('the page turns to the surah\'s first page for it', (
      tester,
    ) async {
      final rig = await _pump(tester);
      await playSurahTwo(rig);
      expect(rig.container.read(readingPositionProvider).value, 2);
      expect(rig.basmalaHighlighted, [2]);
    });
  });

  testWidgets('the Listen action of the ayah sheet plays from the ayah', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final engine = FakeRecitationEngine();
    final container = ProviderContainer(
      overrides: [
        quranMetadataSourceProvider.overrideWithValue(
          FakeQuranMetadataSource(),
        ),
        quranTextSourceProvider.overrideWithValue(FakeQuranTextSource()),
        istiadhaStoreProvider.overrideWithValue(FakeIstiadhaStore()),
        recitationEngineProvider.overrideWithValue(engine),
        ayahAudioStoreProvider.overrideWithValue(FakeAyahAudioStore()),
        recitationHandlerProvider.overrideWith(
          (ref) async => RecitationHandler(),
        ),
        recitationLabelsProvider.overrideWith(
          (ref) => RecitationLabels(
            languageCode: 'ar',
            surahName: (s) => 'S$s',
            formatNumber: (n) => '$n',
          ),
        ),
        recitationPrefsRepositoryProvider.overrideWithValue(
          MemoryRecitationPrefsRepository(),
        ),
        lastPlayedRepositoryProvider.overrideWithValue(
          MemoryLastPlayedRepository(),
        ),
        printedEditionProvider.overrideWithValue(MushafEditions.hafs),
        clipMapProvider.overrideWith((ref) => ClipMap.identity),
      ],
    );
    addTearDown(container.dispose);
    // The reader holds the player while it is on screen.
    container
      ..listen(recitationControllerProvider, (_, _) {})
      ..listen(clipMapProvider, (_, _) {})
      ..listen(quranMetadataProvider, (_, _) {});
    final text = await tester.runAsync(
      () => container.read(quranTextProvider.future),
    ) as QuranText;
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.light,
          locale: const Locale('ar'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: appLocalizationsDelegates,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => showAyahActions(
                  context,
                  HafsAyahTexts(text, fontFamily: 'KfgqpcHafs'),
                  const AyahRef(2, 255),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('استمع'), findsOneWidget);
    await tester.tap(find.text('استمع'));
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    // The sheet closed and the recitation starts at that ayah.
    expect(find.text('استمع'), findsNothing);
    final state = container.read(recitationControllerProvider);
    expect(state.status, RecitationStatus.playing);
    expect(state.item?.ayahRef, const AyahRef(2, 255));
    expect(state.queue.length, greaterThan(1));
  });

  group('the reader with the bar', () {
    final cases = <(String, String, Size, double, bool)>[
      ('arabic compact', 'ar', const Size(390, 844), 1, false),
      ('english compact', 'en', const Size(390, 844), 1, false),
      ('dark', 'ar', const Size(390, 844), 1, true),
      ('large text', 'ar', const Size(390, 844), 2, false),
      ('medium', 'ar', const Size(700, 900), 1, false),
      ('expanded', 'en', const Size(1200, 900), 1, true),
    ];
    for (final (name, locale, size, scale, dark) in cases) {
      testWidgets('$name: choosing and playing lay out cleanly', (
        tester,
      ) async {
        final rig = await _pump(
          tester,
          locale: locale,
          width: size.width,
          height: size.height,
          textScale: scale,
          theme: dark ? AppTheme.dark : AppTheme.light,
        );
        await _choose(rig, const AyahRef(1, 3));
        expect(find.byType(RecitationBar), findsOneWidget);
        final screen = Offset.zero & size;
        expect(
          screen.contains(tester.getRect(find.byType(RecitationBar)).center),
          isTrue,
        );
        expect(tester.takeException(), isNull);
        await rig.run(() => rig.player.playFromAyah(const AyahRef(1, 3)));
        rig.container.read(ayahSelectionProvider.notifier).clear();
        await tester.pump(const Duration(milliseconds: 600));
        expect(find.byType(RecitationBar), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });
}
