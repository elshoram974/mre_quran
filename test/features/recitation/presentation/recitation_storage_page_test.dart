import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/features/recitation/presentation/recitation_listened_page.dart';
import 'package:mre_quran/features/recitation/presentation/recitation_storage_heard_surahs.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:mre_quran/core/network/network_status.dart';
import 'package:mre_quran/features/recitation/application/downloads_providers.dart';
import 'package:mre_quran/features/recitation/domain/audio_download.dart';
import 'package:mre_quran/features/quran_index/domain/quran_metadata.dart';
import 'package:mre_quran/features/recitation/domain/playlist.dart';
import 'package:mre_quran/features/recitation/domain/reciter.dart';
import 'package:mre_quran/features/recitation/domain/kept_parts.dart';
import 'package:mre_quran/features/recitation/data/surah_timings_source.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/features/recitation/application/recitation_controller.dart';
import 'package:mre_quran/features/recitation/application/recitation_providers.dart';
import 'package:mre_quran/features/recitation/application/recitation_storage_providers.dart';
import 'package:mre_quran/features/recitation/data/ayah_clip_url.dart';
import 'package:mre_quran/features/recitation/data/reciters_catalogue.dart';
import 'package:mre_quran/features/recitation/presentation/listen_page.dart';
import 'package:mre_quran/features/recitation/presentation/recitation_storage_page.dart';

import '../../../helpers/fake_audio_downloader.dart';
import '../../../helpers/fake_ayah_audio_store.dart';
import '../../../helpers/fake_heard_audio.dart';
import '../../../helpers/listen_page_app.dart';
import '../../../helpers/per_ayah_reciters.dart';

const int _mb = 1024 * 1024;

/// A store with alafasy (3 + 2 ayahs of surahs 1 and 2, and a basmala),
/// husary (4 of surah 1, the biggest) and a warsh reciter.
FakeAyahAudioStore _store() {
  final now = DateTime.now();
  return FakeAyahAudioStore()
    ..now = now
    ..bytesPerFile = _mb
    ..put('alafasy', 1, 3, used: now.subtract(const Duration(days: 3)))
    ..put('alafasy', 2, 2, used: now.subtract(const Duration(days: 40)))
    ..put('alafasy', 0, 1, used: now.subtract(const Duration(days: 3)))
    ..put('husary', 1, 4, used: now.subtract(const Duration(hours: 5)))
    ..put('warsh-dosary', 1, 1, used: now.subtract(const Duration(days: 2)));
}

/// The downloads, faked: [entries] are what was downloaded.
List<Override> _downloads([List<DownloadEntry> entries = const []]) => [
  downloadsRepositoryProvider.overrideWithValue(
    MemoryDownloadsRepository(entries),
  ),
  audioDownloaderProvider.overrideWithValue(FakeAudioDownloader()),
  networkKindProvider.overrideWithValue(() async => NetworkKind.wifi),
  recitationLettersProvider.overrideWith(
    (ref) =>
        (_) => 40,
  ),
];

/// Al-Fatiha in [reciter]'s voice, downloaded.
DownloadEntry _fatiha(String reciter) => DownloadEntry(
  id: 'fatiha',
  reciterId: reciter,
  from: const AyahRef(1, 1),
  to: const AyahRef(1, 7),
  createdAt: DateTime(2026),
  paused: true,
);

Future<ListenPageHarness> _pump(
  WidgetTester tester, {
  FakeAyahAudioStore? store,
  Locale locale = const Locale('ar'),
  ThemeData? theme,
  Size size = const Size(390, 844),
  double textScale = 1,
  Widget home = const RecitationStoragePage(),
  List<DownloadEntry> downloaded = const [],
  List<Playlist> playlists = const [],
  List<Override> overrides = const [],
}) async {
  final harness = await pumpListenPage(
    tester,
    store: store ?? _store(),
    locale: locale,
    theme: theme,
    size: size,
    textScale: textScale,
    home: home,
    playlists: playlists,
    overrides: [..._downloads(downloaded), ...overrides],
  );
  await settle(tester);
  return harness;
}

Future<ListenPageHarness> _listened(
  WidgetTester tester, {
  FakeAyahAudioStore? store,
  FakeHeardAudio? heard,
  Locale locale = const Locale('ar'),
  ThemeData? theme,
  Size size = const Size(390, 844),
  double textScale = 1,
  List<DownloadEntry> downloaded = const [],
  List<Playlist> playlists = const [],
}) => _pump(
  tester,
  store: store ?? FakeAyahAudioStore(),
  locale: locale,
  theme: theme,
  size: size,
  textScale: textScale,
  home: const RecitationListenedPage(),
  downloaded: downloaded,
  playlists: playlists,
  overrides: [if (heard != null) heardAudioProvider.overrideWithValue(heard)],
);

Finder _text(String text) => find.textContaining(text);

/// Scrolls the page until [finder], which a lazy list builds only when near.
Future<void> _reveal(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    300,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.ensureVisible(finder);
  await tester.pump();
}

void main() {
  usePerAyahReciters();
  testWidgets('the total is split into what was downloaded and listened to', (
    tester,
  ) async {
    await _pump(tester, downloaded: [_fatiha('alafasy')]);
    // 11 files of 1 MB; the download holds alafasy's three of surah 1.
    expect(_text('١١ ميجا'), findsWidgets);
    expect(find.byKey(const ValueKey('recStorageSplit')), findsOneWidget);
    final downloads = find.byKey(const ValueKey('recStorageDownloads'));
    final listened = find.byKey(const ValueKey('recStorageListened'));
    Finder of(Finder card, String text) =>
        find.descendant(of: card, matching: _text(text));
    expect(of(downloads, '٣ ميجا'), findsOneWidget);
    expect(of(listened, '٨ ميجا'), findsOneWidget);
    // Nothing of the videos: no card for them.
    expect(find.byKey(const ValueKey('recStorageVideos')), findsNothing);
    // Each kind is on its own page, not down this one.
    expect(_text('مشاري راشد العفاسي'), findsNothing);
    expect(find.byKey(const ValueKey('recStorageCap')), findsNothing);
  });

  testWidgets('English and the sizes in English units', (tester) async {
    await _pump(tester, locale: const Locale('en'));
    expect(_text('11 MB'), findsWidgets);
    expect(_text('what you downloaded'), findsOneWidget);
  });

  testWidgets('empty: the invitation, no delete', (tester) async {
    await _pump(tester, store: FakeAyahAudioStore());
    expect(_text('لا توجد تلاوات محفوظة بعد'), findsOneWidget);
    expect(find.byKey(const ValueKey('recStorageDeleteAll')), findsNothing);
    // What is kept is still chosen from here.
    expect(find.byKey(const ValueKey('recStorageListened')), findsOneWidget);
  });

  testWidgets('listened: files no download holds, surah by surah', (
    tester,
  ) async {
    final store = _store();
    await _listened(
      tester,
      store: store,
      size: const Size(400, 3000),
      downloaded: [_fatiha('alafasy')],
    );
    Finder row(String id, int surah) =>
        find.byKey(ValueKey('recHeard-$id-$surah'));
    // The downloaded surah is not listed, and the basmala has no row.
    expect(row('alafasy', 1), findsNothing);
    expect(row('alafasy', 0), findsNothing);
    expect(row('alafasy', 2), findsOneWidget);
    expect(row('husary', 1), findsOneWidget);
    expect(
      find.descendant(of: row('husary', 1), matching: _text('٤ آيات')),
      findsOneWidget,
    );
  });

  testWidgets('listened: deleting a surah keeps what was downloaded of it', (
    tester,
  ) async {
    final store = _store()..put('husary', 2, 2);
    await _listened(
      tester,
      store: store,
      size: const Size(400, 3000),
      downloaded: [_fatiha('husary')],
    );
    final row = find.byKey(const ValueKey('recHeard-husary-2'));
    await tester.tap(
      find.descendant(of: row, matching: find.byIcon(Icons.more_vert)),
    );
    await settle(tester);
    await tester.tap(find.text('حذف').last);
    await settle(tester);
    await tester.tap(find.widgetWithText(TextButton, 'حذف'));
    await settle(tester);
    expect(store.saved.where((k) => k.startsWith('husary/2/')), isEmpty);
    expect(store.saved.where((k) => k.startsWith('husary/1/')), hasLength(4));
  });

  testWidgets('listened: picked surahs are deleted only once confirmed', (
    tester,
  ) async {
    final store = _store();
    final heard = FakeHeardAudio()
      ..keep(
        surahRecordingUri(RecitersCatalogue.byId('qalon-hudhaify')!, 112),
        bytes: _mb,
      );
    await _listened(
      tester,
      store: store,
      heard: heard,
      size: const Size(400, 3000),
      downloaded: [_fatiha('husary')],
    );
    final bar = find.byKey(const ValueKey('recHeard-selection-bar'));
    expect(bar, findsNothing);
    await tester.tap(find.byKey(const ValueKey('recHeard-select')));
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('selection-all')));
    await settle(tester);
    final delete = find.byKey(const ValueKey('recHeard-selection-delete'));
    final saved = {...store.saved};
    await tester.tap(delete);
    await settle(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'إلغاء'));
    await settle(tester);
    expect(store.saved, saved);
    expect(heard.kept, hasLength(1));
    await tester.tap(delete);
    await settle(tester);
    await tester.tap(find.widgetWithText(TextButton, 'حذف'));
    await settle(tester);
    await settle(tester);
    expect(heard.kept, isEmpty);
    // Husary's download stays; alafasy's basmala goes with their last ayahs.
    expect(store.saved, {
      for (var a = 1; a <= 4; a++) FakeAyahAudioStore.key('husary', 1, a),
    });
    expect(bar, findsNothing);
  });

  testWidgets('listened: picked surahs keep their reciters in a playlist', (
    tester,
  ) async {
    final harness = await _listened(
      tester,
      store: FakeAyahAudioStore()
        ..put('husary', 2, 3)
        ..put('alafasy', 1, 2),
      size: const Size(400, 3000),
      playlists: [Playlist(id: 'p', name: 'mine', updatedAt: DateTime(2026))],
    );
    // A long press starts the picking with its row.
    await tester.longPress(find.byKey(const ValueKey('recHeard-husary-2')));
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('recHeard-alafasy-1')));
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('recHeard-selection-add')));
    await settle(tester);
    await tester.tap(find.text('mine'));
    await settle(tester);
    expect(
      [
        for (final e in harness.playlists.value.single.entries)
          '${e.from.surah}:${e.from.ayah}-${e.to.ayah} ${e.reciterId}',
      ],
      ['1:1-2 alafasy', '2:1-3 husary'],
    );
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('listened: what plays now is left out of a bulk delete', (
    tester,
  ) async {
    final store = _store();
    final harness = await _listened(
      tester,
      store: store,
      size: const Size(400, 3000),
    );
    await harness.controller.playSurah(1);
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('recHeard-select')));
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('selection-all')));
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('recHeard-selection-delete')));
    await settle(tester);
    await tester.tap(find.widgetWithText(TextButton, 'حذف'));
    await settle(tester);
    await settle(tester);
    expect(store.saved.where((k) => k.startsWith('alafasy/')), isNotEmpty);
    expect(store.saved.where((k) => k.startsWith('husary/')), isEmpty);
    expect(_text('يعمل الآن'), findsOneWidget);
    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets('listened: back ends the picking before it leaves', (
    tester,
  ) async {
    await _listened(tester, store: _store());
    await _reveal(tester, find.byKey(const ValueKey('recHeard-select')));
    await tester.tap(find.byKey(const ValueKey('recHeard-select')));
    await settle(tester);
    expect(
      find.byKey(const ValueKey('recHeard-selection-bar')),
      findsOneWidget,
    );
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.byKey(const ValueKey('recHeard-selection-bar')), findsNothing);
    expect(find.byType(RecitationListenedPage), findsOneWidget);
  });

  testWidgets('what was heard is shown with its size, and can be deleted', (
    tester,
  ) async {
    final heard = FakeHeardAudio()
      ..keep(
        surahRecordingUri(RecitersCatalogue.byId('qalon-hudhaify')!, 112),
        bytes: 7 * _mb,
      );
    await _listened(tester, heard: heard);
    expect(_text('٧ ميجا'), findsOneWidget);
    expect(_text('لا توجد تلاوات محفوظة بعد'), findsNothing);
    // A press on the row deletes nothing.
    await tester.tap(find.byKey(const ValueKey('recStorageHeard')));
    await settle(tester);
    expect(heard.kept, isNotEmpty);
    await tester.tap(find.byTooltip('حذف ما حُفظ من الاستماع؟'));
    await settle(tester);
    await tester.tap(find.widgetWithText(TextButton, 'حذف'));
    await settle(tester);
    await settle(tester);
    expect(heard.kept, isEmpty);
    expect(find.byKey(const ValueKey('recStorageHeard')), findsNothing);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('each surah heard shows its parts and, on a tap, its ayahs', (
    tester,
  ) async {
    final url = surahRecordingUri(
      RecitersCatalogue.byId('qalon-hudhaify')!,
      112,
    );
    final heard = FakeHeardAudio()..keep(url, bytes: 4 * _mb);
    await _listened(tester, heard: heard);
    final row = find.byKey(const ValueKey('recHeard-qalon-hudhaify-112'));
    await _reveal(tester, row);
    expect(find.textContaining('السورة كاملة'), findsOneWidget);
    await tester.tap(
      find.descendant(of: row, matching: find.byIcon(Icons.info_outline)),
    );
    await settle(tester);
    expect(find.textContaining('من الآية ١ إلى الآية'), findsOneWidget);
    await tester.pump(const Duration(seconds: 10));
    await settle(tester);
  });

  testWidgets('what was heard stands under its reciter, the last heard first', (
    tester,
  ) async {
    final heard = FakeHeardAudio();
    for (final (id, surah, day) in [
      ('qalon-hudhaify', 114, 3),
      ('qalon-hudhaify', 112, 2),
      ('warsh-dosary-surah', 18, 1),
    ]) {
      heard.keep(
        surahRecordingUri(RecitersCatalogue.byId(id)!, surah),
        bytes: 4 * _mb,
        at: DateTime(2026, 1, day),
      );
    }
    await _listened(tester, heard: heard, size: const Size(400, 3000));
    Finder row(String id, int surah) =>
        find.byKey(ValueKey('recHeard-$id-$surah'));
    final hudhaify = find.byKey(const ValueKey('recHeardOf-qalon-hudhaify'));
    final dosary = find.byKey(const ValueKey('recHeardOf-warsh-dosary-surah'));
    expect(
      tester.getTopLeft(hudhaify).dy,
      lessThan(tester.getTopLeft(dosary).dy),
    );
    // Each in the order of the Mushaf.
    expect(row('warsh-dosary-surah', 18), findsOneWidget);
    expect(
      tester.getTopLeft(row('qalon-hudhaify', 112)).dy,
      lessThan(tester.getTopLeft(row('qalon-hudhaify', 114)).dy),
    );
  });

  group('a heard surah', () {
    const id = 'qalon-hudhaify';
    final row = find.byKey(const ValueKey('recHeard-$id-112'));

    Future<(FakeHeardAudio, ListenPageHarness)> open(
      WidgetTester tester, {
      Locale locale = const Locale('ar'),
      List<Playlist> playlists = const [],
    }) async {
      final heard = FakeHeardAudio()
        ..keep(
          surahRecordingUri(RecitersCatalogue.byId(id)!, 112),
          bytes: 4 * _mb,
        );
      final harness = await _listened(
        tester,
        heard: heard,
        locale: locale,
        playlists: playlists,
      );
      await _reveal(tester, row);
      return (heard, harness);
    }

    testWidgets('names the playlists it is in, and offers the others', (
      tester,
    ) async {
      Playlist list(String name, String reciter) => Playlist(
        id: name,
        name: name,
        entries: [
          PlaylistEntry(
            id: 'e-$name',
            from: const AyahRef(112, 1),
            to: const AyahRef(112, 4),
            reciterId: reciter,
          ),
        ],
        updatedAt: DateTime(2026),
      );
      final (_, harness) = await open(
        tester,
        playlists: [list('الليل', id), list('الصباح', 'husary')],
      );
      // The other list has the surah in another voice.
      expect(
        find.descendant(of: row, matching: find.text('في «الليل»')),
        findsOneWidget,
      );
      await tester.tap(
        find.descendant(of: row, matching: find.byIcon(Icons.more_vert)),
      );
      await settle(tester);
      await tester.tap(find.text('أضف إلى قائمة'));
      await settle(tester);
      expect(find.textContaining('فيها بالفعل'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('الصباح')));
      await settle(tester);
      expect(
        harness.playlists.value.firstWhere((p) => p.id == 'الصباح').entries,
        hasLength(2),
      );
      await tester.tap(find.byKey(const ValueKey('playlist-add-done')));
      await settle(tester);
      expect(
        find.descendant(of: row, matching: find.textContaining('«الصباح»')),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 10));
      await settle(tester);
    });

    testWidgets('a tap recites it by its own reciter and deletes nothing', (
      tester,
    ) async {
      final (heard, harness) = await open(tester);
      await tester.tap(row);
      await settle(tester);
      final state = harness.container.read(recitationControllerProvider);
      expect(state.queue.items.map((i) => i.reciterId).toSet(), {id});
      expect(state.queue.items.map((i) => i.surah).toSet(), {112});
      expect(heard.kept, hasLength(1));
      expect(find.byType(AlertDialog), findsNothing);
      await tester.pump(const Duration(seconds: 10));
      await settle(tester);
    });

    testWidgets('its menu adds it to a playlist or deletes it', (tester) async {
      final (heard, _) = await open(tester, locale: const Locale('en'));
      await tester.tap(
        find.descendant(of: row, matching: find.byIcon(Icons.more_vert)),
      );
      await settle(tester);
      expect(find.text('Add to a playlist'), findsOneWidget);
      // The page has a delete of its own further down: the menu's is meant.
      await tester.tap(
        find.descendant(
          of: find.byWidgetPredicate((w) => w is PopupMenuItem),
          matching: find.text('Delete'),
        ),
      );
      await settle(tester);
      expect(heard.kept, hasLength(1));
      await tester.tap(find.text('Delete').last);
      await settle(tester);
      expect(heard.kept, isEmpty);
      await tester.pump(const Duration(seconds: 10));
      await settle(tester);
    });
  });

  group('parts of a surah', () {
    // These are of the surah recordings, which this file otherwise takes away.
    setUp(() => RecitersCatalogue.debugReciters = null);
    tearDown(usePerAyahReciters);

    /// The bytes the player would hold of ayahs [first] to [last], counted as
    /// the reciter's own reading does.
    Future<ByteRange> bytesOf(Reciter reciter, int first, int last) async {
      final timings = await readSurahTimings(reciter);
      int at(Duration time) =>
          time.inMilliseconds *
          (reciter.recording!.kbps ?? reciter.kbps) *
          125 ~/
          1000;
      return (
        start: at(timings.start(2, first)),
        end: at(timings.end(2, last)!) + KeptParts.tagBytes,
      );
    }

    Future<ListenPageHarness> open(
      WidgetTester tester,
      String id,
      List<(int, int)> ayahs, {
      List<Playlist> playlists = const <Playlist>[],
    }) async {
      final reciter = RecitersCatalogue.byId(id)!;
      final ranges = await tester.runAsync(
        () async => [
          for (final (first, last) in ayahs)
            await bytesOf(reciter, first, last),
        ],
      );
      final heard = FakeHeardAudio()
        ..kept.add((
          url: surahRecordingUri(reciter, 2),
          bytes: _mb,
          complete: false,
          lastUsed: DateTime.now(),
          ranges: ranges!,
          length: null,
        ));
      final harness = await _listened(
        tester,
        heard: heard,
        playlists: playlists,
      );
      await _reveal(tester, find.byKey(ValueKey('recHeard-$id-2')));
      return harness;
    }

    Future<List<String>> runs(
      WidgetTester tester,
      ListenPageHarness harness,
    ) async {
      // What the page already lists; the runs are worked out as it settles.
      final heard = harness.container.read(heardSurahsProvider).value!;
      List<({AyahRef from, AyahRef to})>? found;
      unawaited(
        harness.container
            .read(recitationStorageActionsProvider)
            .runsOf(heard.single)
            .then((value) => found = value),
      );
      for (var i = 0; found == null && i < 20; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump(const Duration(milliseconds: 20));
      }
      return [for (final r in found!) '${r.from.ayah}-${r.to.ayah}'];
    }

    testWidgets('a press recites each part, and no other ayah', (tester) async {
      final harness = await open(tester, 'alafasy', [(5, 7), (20, 21)]);
      expect(await runs(tester, harness), ['5-7', '20-21']);
      await tester.tap(find.byKey(const ValueKey('recHeard-alafasy-2')));
      await settle(tester);
      final state = harness.container.read(recitationControllerProvider);
      expect([for (final i in state.queue.items) i.ayah], [5, 6, 7, 20, 21]);
      expect(state.queue.items.map((i) => i.reciterId).toSet(), {'alafasy'});
      await tester.pump(const Duration(seconds: 10));
      await settle(tester);
    });

    testWidgets('a part with no whole ayah is the ayah it is in', (
      tester,
    ) async {
      final reciter = RecitersCatalogue.byId('alafasy')!;
      final timings = await tester.runAsync(() => readSurahTimings(reciter));
      int at(Duration time) =>
          time.inMilliseconds *
          (reciter.recording!.kbps ?? reciter.kbps) *
          125 ~/
          1000;
      // A few seconds from the middle of the long ayah 2:282.
      final from = timings!.start(2, 282) + const Duration(seconds: 10);
      final heard = FakeHeardAudio()
        ..keep(
          surahRecordingUri(reciter, 2),
          complete: false,
          ranges: [
            (
              start: at(from),
              end: at(from + const Duration(seconds: 8)) + KeptParts.tagBytes,
            ),
          ],
        );
      final harness = await _listened(tester, heard: heard);
      await _reveal(tester, find.byKey(const ValueKey('recHeard-alafasy-2')));
      expect(await runs(tester, harness), ['282-282']);
    });

    testWidgets('two parts in one ayah say it once', (tester) async {
      final harness = await open(tester, 'alafasy', [(5, 7), (7, 9)]);
      expect(await runs(tester, harness), ['5-9']);
    });

    testWidgets('a reading that counts otherwise is turned into Hafs', (
      tester,
    ) async {
      // Warsh reads Alif-Lam-Mim with what follows it, as one ayah.
      final harness = await open(tester, 'warsh-jazaery', [(5, 8)]);
      expect(await runs(tester, harness), ['6-9']);
    });

    testWidgets('a playlist takes each part with its own reciter', (
      tester,
    ) async {
      final harness = await open(
        tester,
        'alafasy',
        [(5, 7), (20, 21)],
        playlists: [Playlist(id: 'p', name: 'mine', updatedAt: DateTime(2026))],
      );
      final row = find.byKey(const ValueKey('recHeard-alafasy-2'));
      await tester.tap(
        find.descendant(of: row, matching: find.byIcon(Icons.more_vert)),
      );
      await settle(tester);
      await tester.tap(find.text('أضف إلى قائمة'));
      await settle(tester);
      await tester.tap(find.text('mine'));
      await settle(tester);
      expect(
        [
          for (final e in harness.playlists.value.single.entries)
            '${e.from.ayah}-${e.to.ayah} ${e.reciterId}',
        ],
        ['5-7 alafasy', '20-21 alafasy'],
      );
    });
  });

  group('keeping what is heard', () {
    final keep = find.byKey(const ValueKey('recStorageKeep'));

    Future<ListenPageHarness> open(
      WidgetTester tester,
      FakeHeardAudio heard,
    ) async {
      final harness = await _listened(tester, heard: heard);
      await _reveal(tester, keep);
      return harness;
    }

    bool isOn(WidgetTester tester) => tester
        .widget<SwitchListTile>(
          find.descendant(of: keep, matching: find.byType(SwitchListTile)),
        )
        .value;

    Future<void> press(WidgetTester tester, Finder finder) async {
      await tester.tap(finder);
      await settle(tester);
    }

    testWidgets('is on, and turning it off asks first', (tester) async {
      final heard = FakeHeardAudio();
      final harness = await open(tester, heard);
      bool saved() =>
          harness.container.read(recitationPrefsProvider).value!.keepHeard;
      expect(isOn(tester), isTrue);

      await press(tester, keep);
      expect(find.text('إيقاف حفظ ما تستمع إليه؟'), findsOneWidget);
      await press(tester, find.text('إلغاء'));
      expect(isOn(tester), isTrue);
      expect(saved(), isTrue);

      await press(tester, keep);
      await press(tester, find.text('إيقاف الحفظ'));
      expect(isOn(tester), isFalse);
      expect(saved(), isFalse);

      // Turning it on again asks nothing.
      await press(tester, keep);
      expect(isOn(tester), isTrue);
      expect(saved(), isTrue);
    });

    testWidgets('the player hears of it, and keeps hearing after a new cap', (
      tester,
    ) async {
      final heard = FakeHeardAudio();
      final harness = await open(tester, heard);
      await press(tester, keep);
      await press(tester, find.text('إيقاف الحفظ'));
      expect(heard.keeps.last, isFalse);
      await harness.container
          .read(recitationPrefsProvider.notifier)
          .change((p) => p.copyWith(storageCapBytes: 500 * _mb));
      await settle(tester);
      expect(heard.caps.last, 500 * _mb);
      expect(heard.keeps.last, isFalse);
      await tester.pump(const Duration(seconds: 10));
    });
  });

  testWidgets('thousands kept: only the rows on screen are built', (
    tester,
  ) async {
    RecitersCatalogue.debugReciters = null;
    addTearDown(usePerAyahReciters);
    final heard = FakeHeardAudio();
    final reciters = [
      for (final reciter in RecitersCatalogue.all)
        if (reciter.isSurahRecording) reciter,
    ].take(8);
    for (final reciter in reciters) {
      for (var surah = 1; surah <= 114; surah++) {
        heard.keep(surahRecordingUri(reciter, surah), bytes: _mb);
      }
    }
    final harness = await _listened(tester, heard: heard);
    final rows = harness.container.read(heardSurahsProvider).value!;
    expect(rows.length, heard.kept.length);
    int built() => tester
        .widgetList(
          find.byType(RecitationStorageHeardSurah, skipOffstage: false),
        )
        .length;
    expect(built(), lessThan(20));
    await _reveal(
      tester,
      find.byKey(ValueKey('recHeard-${rows.first.reciterId}-1')),
    );
    expect(built(), lessThan(20));
    final listed = harness.container.read(listenedSurahsProvider).value!;
    unawaited(
      harness.container.read(recitationStorageActionsProvider).forgetListened([
        for (final row in listed)
          if (row.reciterId == rows.first.reciterId) row,
      ]),
    );
    await settle(tester);
    expect(heard.kept, hasLength(7 * 114));
  });

  testWidgets('a failure reads as an error with retry', (tester) async {
    final store = _store()..failListing = true;
    await _pump(tester, store: store);
    expect(_text('تعذّرت قراءة المحفوظ'), findsOneWidget);
    store.failListing = false;
    await tester.tap(find.text('إعادة المحاولة'));
    await settle(tester);
    expect(_text('١١ ميجا'), findsWidgets);
  });

  testWidgets('delete all asks first, then empties the page', (tester) async {
    final store = _store();
    await _pump(tester, store: store);
    final all = find.byKey(const ValueKey('recStorageDeleteAll'));
    await _reveal(tester, all);
    await tester.tap(all);
    await settle(tester);
    expect(_text('سيتحرر ١١ ميجا'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'إلغاء'));
    await settle(tester);
    expect(store.deletedAll, 0);
    await _reveal(tester, all);
    await tester.tap(all);
    await settle(tester);
    await tester.tap(find.widgetWithText(TextButton, 'حذف'));
    await settle(tester);
    await settle(tester);
    expect(store.deletedAll, 1);
    expect(_text('لا توجد تلاوات محفوظة بعد'), findsOneWidget);
  });

  testWidgets('the cap is chosen from the list and saved', (tester) async {
    final h = await _listened(tester, store: _store());
    int? cap() =>
        h.container.read(recitationPrefsProvider).value?.storageCapBytes;
    expect(cap() ?? 1024 * _mb, 1024 * _mb);
    final field = find.byKey(const ValueKey('recStorageCap'));
    await _reveal(tester, field);
    await tester.tap(field);
    await settle(tester);
    for (final label in ['١٠٠ ميجا', '٥٠٠ ميجا', '٥ جيجا', 'بلا حد']) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
    await tester.tap(find.text('٢ جيجا'));
    await settle(tester);
    expect(cap(), 2 * 1024 * _mb);
    await tester.tap(field);
    await settle(tester);
    await tester.tap(find.text('بلا حد'));
    await settle(tester);
    expect(cap(), 0);
  });

  testWidgets('a cap under what is kept asks first', (tester) async {
    final store = _store()..bytesPerFile = 100 * _mb;
    final h = await _listened(tester, store: store);
    int? cap() =>
        h.container.read(recitationPrefsProvider).value?.storageCapBytes;
    final before = cap();
    final field = find.byKey(const ValueKey('recStorageCap'));
    await _reveal(tester, field);
    await tester.tap(field);
    await settle(tester);
    await tester.tap(find.text('٥٠٠ ميجا'));
    await settle(tester);
    expect(find.text('تقليل الحد؟'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'إلغاء'));
    await settle(tester);
    expect(cap(), before);
  });

  testWidgets('clean up asks, removes what is old and says what it freed', (
    tester,
  ) async {
    final store = _store();
    await _listened(tester, store: store);
    final clean = find.byKey(const ValueKey('recStorageClean'));
    await _reveal(tester, clean);
    await tester.tap(clean);
    await settle(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'إلغاء'));
    await settle(tester);
    expect(store.saved.where((k) => k.startsWith('alafasy/2/')), hasLength(2));
    await tester.tap(clean);
    await settle(tester);
    await tester.tap(find.widgetWithText(TextButton, 'حذف'));
    await settle(tester);
    // Alafasy's surah 2 was last played 40 days ago: 2 MB.
    expect(store.saved.where((k) => k.startsWith('alafasy/2/')), isEmpty);
    expect(_text('تحرّر ٢ ميجا'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.tap(clean);
    await settle(tester);
    await tester.tap(find.widgetWithText(TextButton, 'حذف'));
    await settle(tester);
    await tester.pump(const Duration(seconds: 1));
    expect(_text('لا شيء قديم لحذفه'), findsOneWidget);
  });

  testWidgets('the Listen page says what is kept and starts the keeper', (
    tester,
  ) async {
    final h = await pumpListenPage(tester, store: _store());
    await tester.scrollUntilVisible(
      _text('ما تستمع إليه يُحفظ'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    expect(h.container.read(recitationStorageKeeperProvider).started, isTrue);
    expect(h.store.trims, isNotEmpty);
    expect(h.store.trims.first.$2, {'alafasy'});
    expect(find.byType(ListenPage), findsOneWidget);
  });

  for (final (name, theme, size, scale) in [
    ('dark', AppTheme.dark, const Size(390, 844), 1.0),
    ('large text', AppTheme.light, const Size(390, 844), 2.0),
    ('medium', AppTheme.light, const Size(700, 900), 1.0),
    ('expanded', AppTheme.light, const Size(1200, 900), 1.0),
  ]) {
    testWidgets('lays out without overflow: $name', (tester) async {
      await _pump(tester, theme: theme, size: size, textScale: scale);
      expect(tester.takeException(), isNull);
      expect(find.byKey(const ValueKey('recStorageSplit')), findsOneWidget);
    });
    testWidgets('listened, picking, lays out without overflow: $name', (
      tester,
    ) async {
      await _listened(
        tester,
        store: _store(),
        theme: theme,
        size: size,
        textScale: scale,
      );
      final select = find.byKey(const ValueKey('recHeard-select'));
      await _reveal(tester, select);
      await tester.tap(select);
      await settle(tester);
      expect(tester.takeException(), isNull);
      expect(
        find.byKey(const ValueKey('recHeard-selection-bar')),
        findsOneWidget,
      );
    });
  }
}
