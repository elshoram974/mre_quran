import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/features/recitation/presentation/recitation_storage_heard_surahs.dart';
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

Future<ListenPageHarness> _pump(
  WidgetTester tester, {
  FakeAyahAudioStore? store,
  Locale locale = const Locale('ar'),
  ThemeData? theme,
  Size size = const Size(390, 844),
  double textScale = 1,
}) => pumpListenPage(
  tester,
  store: store ?? _store(),
  locale: locale,
  theme: theme,
  size: size,
  textScale: textScale,
  home: const RecitationStoragePage(),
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
  testWidgets('shows the total, the readings and the reciters by size', (
    tester,
  ) async {
    await _pump(tester);
    // 3+2+1+4+1 = 11 files of 1 MB.
    expect(_text('١١ ميجا'), findsWidgets);
    expect(find.byKey(const ValueKey('recStorageSplit')), findsOneWidget);
    // Hafs 10 MB, Warsh 1 MB.
    expect(_text('حفص عن عاصم · ١٠ ميجا'), findsOneWidget);
    expect(_text('ورش عن نافع · ١ ميجا'), findsOneWidget);
    expect(_text('٤ آيات · ٤ ميجا'), findsOneWidget);
    expect(_text('٦ آيات · ٦ ميجا'), findsOneWidget);
    expect(_text('منذ ٥ ساعات'), findsOneWidget);
    expect(_text('منذ ٤٠ يومًا'), findsNothing, reason: 'a month at most');
    // Husary is smaller than alafasy only when alafasy has 6: it has 6.
    final alafasy = tester.getTopLeft(_text('مشاري راشد العفاسي'));
    final husary = tester.getTopLeft(_text('محمود خليل الحصري (مرتل)'));
    expect(alafasy.dy, lessThan(husary.dy), reason: 'biggest first');
  });

  testWidgets('English and the sizes in English units', (tester) async {
    await _pump(tester, locale: const Locale('en'));
    expect(_text('11 MB'), findsWidgets);
    expect(_text('Hafs from Asim · 10 MB'), findsOneWidget);
    expect(_text('Last listened: 5 hours ago'), findsOneWidget);
    await _reveal(tester, find.byKey(const ValueKey('recStorageCap')));
    expect(_text('Space limit'), findsWidgets);
  });

  testWidgets('empty: the invitation, no delete', (tester) async {
    await _pump(tester, store: FakeAyahAudioStore());
    expect(_text('لا توجد تلاوات محفوظة بعد'), findsOneWidget);
    expect(_text('تُحفظ الآية تلقائيًا عند سماعها'), findsOneWidget);
    expect(find.byKey(const ValueKey('recStorageDeleteAll')), findsNothing);
    expect(find.byKey(const ValueKey('recStorageCap')), findsOneWidget);
  });

  testWidgets('what was heard is shown with its size, and can be deleted', (
    tester,
  ) async {
    final heard = FakeHeardAudio()
      ..keep(
        surahRecordingUri(RecitersCatalogue.byId('qalon-hudhaify')!, 112),
        bytes: 7 * _mb,
      );
    await pumpListenPage(
      tester,
      store: FakeAyahAudioStore(),
      home: const RecitationStoragePage(),
      overrides: [heardAudioProvider.overrideWithValue(heard)],
    );
    await settle(tester);
    // In the total and in its part of it, then on its own row further down.
    expect(_text('٧ ميجا'), findsNWidgets(2));
    expect(_text('لا توجد تلاوات محفوظة بعد'), findsNothing);
    await _reveal(tester, find.byKey(const ValueKey('recStorageHeard')));
    expect(find.text('ما استمعت إليه'), findsOneWidget);
    // A press on the row deletes nothing.
    await tester.tap(find.byKey(const ValueKey('recStorageHeard')));
    await settle(tester);
    expect(heard.kept, isNotEmpty);
    await tester.tap(find.byTooltip('حذف ما حُفظ من الاستماع؟'));
    await settle(tester);
    await tester.tap(find.text('حذف').last);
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
    await pumpListenPage(
      tester,
      store: FakeAyahAudioStore(),
      home: const RecitationStoragePage(),
      overrides: [heardAudioProvider.overrideWithValue(heard)],
    );
    await settle(tester);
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

  testWidgets('what was heard stands under its reciter, the last heard open', (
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
    await pumpListenPage(
      tester,
      store: FakeAyahAudioStore(),
      size: const Size(400, 3000),
      home: const RecitationStoragePage(),
      overrides: [heardAudioProvider.overrideWithValue(heard)],
    );
    await settle(tester);
    Finder row(String id, int surah) =>
        find.byKey(ValueKey('recHeard-$id-$surah'));
    final hudhaify = find.byKey(const ValueKey('recHeardOf-qalon-hudhaify'));
    final dosary = find.byKey(const ValueKey('recHeardOf-warsh-dosary-surah'));
    expect(
      tester.getTopLeft(hudhaify).dy,
      lessThan(tester.getTopLeft(dosary).dy),
    );
    expect(row('qalon-hudhaify', 112), findsOneWidget);
    expect(row('warsh-dosary-surah', 18), findsNothing);
    await tester.tap(dosary);
    await settle(tester);
    // Both open, each in the order of the Mushaf.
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
      final harness = await pumpListenPage(
        tester,
        store: FakeAyahAudioStore(),
        home: const RecitationStoragePage(),
        locale: locale,
        playlists: playlists,
        overrides: [heardAudioProvider.overrideWithValue(heard)],
      );
      await settle(tester);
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
      final harness = await pumpListenPage(
        tester,
        store: FakeAyahAudioStore(),
        home: const RecitationStoragePage(),
        playlists: playlists,
        overrides: [heardAudioProvider.overrideWithValue(heard)],
      );
      await settle(tester);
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
      final harness = await pumpListenPage(
        tester,
        store: FakeAyahAudioStore(),
        home: const RecitationStoragePage(),
        overrides: [heardAudioProvider.overrideWithValue(heard)],
      );
      await settle(tester);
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
      final harness = await pumpListenPage(
        tester,
        store: FakeAyahAudioStore(),
        home: const RecitationStoragePage(),
        overrides: [heardAudioProvider.overrideWithValue(heard)],
      );
      await settle(tester);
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
    final harness = await pumpListenPage(
      tester,
      store: FakeAyahAudioStore(),
      home: const RecitationStoragePage(),
      overrides: [heardAudioProvider.overrideWithValue(heard)],
    );
    await settle(tester);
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
      find.byKey(
        ValueKey('recHeard-${rows.first.reciterId}-${rows.first.surah}'),
      ),
    );
    expect(built(), lessThan(20));
    await harness.container
        .read(recitationStorageActionsProvider)
        .deleteReciter(rows.first.reciterId);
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

  testWidgets('a reciter opens its surahs with the basmala apart', (
    tester,
  ) async {
    await _pump(tester);
    await tester.tap(_text('مشاري راشد العفاسي'));
    await settle(tester);
    expect(_text('البسملة'), findsOneWidget);
    expect(_text('تُحذف مع القارئ كله فقط'), findsOneWidget);
    expect(_text('٣ ميجا'), findsWidgets);
    // Two surahs have a delete, the basmala none.
    expect(find.byIcon(Icons.delete_outline), findsNWidgets(3));
  });

  group('a reciter whose recording is one for each surah', () {
    FakeAyahAudioStore recordings() {
      final now = DateTime.now();
      return FakeAyahAudioStore()
        ..now = now
        ..bytesPerFile = 40 * _mb
        ..saved.addAll([
          FakeAyahAudioStore.key('qalon-hudhaify', 112, 0),
          FakeAyahAudioStore.key('qalon-hudhaify', 113, 0),
        ]);
    }

    testWidgets('counts recordings of surahs, not ayahs', (tester) async {
      await _pump(tester, store: recordings());
      expect(_text('تسجيلا سورتين · ٨٠ ميجا'), findsOneWidget);
      expect(_text('ayah'), findsNothing);
    });

    testWidgets('English counts them the same way', (tester) async {
      await _pump(tester, store: recordings(), locale: const Locale('en'));
      expect(_text('2 surah recordings · 80 MB'), findsOneWidget);
    });

    testWidgets('a saved surah is added to a playlist, then named under it', (
      tester,
    ) async {
      final harness = await pumpListenPage(
        tester,
        store: recordings(),
        home: const RecitationStoragePage(),
        playlists: [
          Playlist(
            id: 'n',
            name: 'الليل',
            entries: const [],
            updatedAt: DateTime(2026),
          ),
        ],
      );
      await settle(tester);
      await _reveal(tester, _text('الحذيفي'));
      await tester.tap(_text('الحذيفي'));
      await settle(tester);
      expect(find.text('في «الليل»'), findsNothing);
      await tester.tap(find.byIcon(Icons.playlist_add_rounded).first);
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey('n')));
      await settle(tester);
      final entry = harness.playlists.value.single.entries.single;
      expect(entry.from, const AyahRef(112, 1));
      expect(entry.to, const AyahRef(112, 4));
      expect(entry.reciterId, 'qalon-hudhaify');
      await tester.tap(find.byKey(const ValueKey('playlist-add-done')));
      await settle(tester);
      expect(find.text('في «الليل»'), findsOneWidget);
      await tester.pump(const Duration(seconds: 10));
      await settle(tester);
    });

    testWidgets('each surah is said to be whole, and can be deleted', (
      tester,
    ) async {
      final store = recordings();
      await _pump(tester, store: store);
      await tester.tap(_text('الحذيفي'));
      await settle(tester);
      expect(_text('السورة كاملة، تسجيل واحد'), findsNWidgets(2));
      await tester.tap(find.byIcon(Icons.delete_outline).first);
      await settle(tester);
      expect(_text('سيتحرر ٤٠ ميجا'), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, 'حذف'));
      await settle(tester);
      expect(store.deletedSurahs, hasLength(1));
      expect(store.deletedSurahs.single, startsWith('qalon-hudhaify/11'));
    });

    for (final (name, theme, size, scale) in [
      ('dark', AppTheme.dark, const Size(390, 844), 1.0),
      ('large text', AppTheme.light, const Size(390, 844), 2.0),
      ('expanded', AppTheme.light, const Size(1200, 900), 1.0),
    ]) {
      testWidgets('lays out without overflow: $name', (tester) async {
        await _pump(
          tester,
          store: recordings(),
          theme: theme,
          size: size,
          textScale: scale,
        );
        await _reveal(tester, _text('الحذيفي'));
        await tester.tap(_text('الحذيفي'));
        await settle(tester);
        expect(tester.takeException(), isNull);
        expect(_text('السورة كاملة، تسجيل واحد'), findsWidgets);
      });
    }
  });

  testWidgets('deleting a surah asks first and says what it frees', (
    tester,
  ) async {
    final store = _store();
    await _pump(tester, store: store);
    await tester.tap(_text('مشاري راشد العفاسي'));
    await settle(tester);
    final first = find.byIcon(Icons.delete_outline).first;
    await tester.tap(first);
    await settle(tester);
    expect(_text('سيتحرر ٣ ميجا'), findsOneWidget);
    // Keeping is the big button.
    await tester.tap(find.widgetWithText(FilledButton, 'إلغاء'));
    await settle(tester);
    expect(store.deletedSurahs, isEmpty);
    await tester.tap(first);
    await settle(tester);
    await tester.tap(find.widgetWithText(TextButton, 'حذف'));
    await settle(tester);
    expect(store.deletedSurahs, ['alafasy/1']);
    // Surah 2 and the whole-reciter button are what is left to delete.
    expect(find.byIcon(Icons.delete_outline), findsNWidgets(2));
  });

  testWidgets('deleting a reciter takes the basmala too', (tester) async {
    final store = _store();
    await _pump(tester, store: store);
    await tester.tap(_text('مشاري راشد العفاسي'));
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('recStorageDeleteReciter')));
    await settle(tester);
    expect(_text('سيتحرر ٦ ميجا'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'حذف'));
    await settle(tester);
    expect(store.deletedReciters, ['alafasy']);
    expect(store.saved.where((k) => k.startsWith('alafasy/')), isEmpty);
    expect(_text('مشاري راشد العفاسي'), findsNothing);
    expect(_text('٥ ميجا'), findsWidgets);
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
    expect(store.deletedAll, 1);
    expect(_text('لا توجد تلاوات محفوظة بعد'), findsOneWidget);
  });

  testWidgets('the cap is chosen from the list and saved', (tester) async {
    final h = await _pump(tester);
    expect(
      h.container.read(recitationPrefsProvider).value?.storageCapBytes ??
          1024 * _mb,
      1024 * _mb,
    );
    await _reveal(tester, find.byKey(const ValueKey('recStorageCap')));
    await tester.tap(find.byKey(const ValueKey('recStorageCap')));
    await settle(tester);
    for (final label in ['١٠٠ ميجا', '٥٠٠ ميجا', '٥ جيجا', 'بلا حد']) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
    await tester.tap(find.text('٢ جيجا'));
    await settle(tester);
    expect(
      h.container.read(recitationPrefsProvider).value?.storageCapBytes,
      2 * 1024 * _mb,
    );
    await tester.tap(find.byKey(const ValueKey('recStorageCap')));
    await settle(tester);
    await tester.tap(find.text('بلا حد'));
    await settle(tester);
    expect(h.container.read(recitationPrefsProvider).value?.storageCapBytes, 0);
  });

  testWidgets('clean up removes what is old and says what it freed', (
    tester,
  ) async {
    final store = _store();
    await _pump(tester, store: store);
    final clean = find.byKey(const ValueKey('recStorageClean'));
    await _reveal(tester, clean);
    await tester.tap(clean);
    await settle(tester);
    // Alafasy's surah 2 was last played 40 days ago: 2 MB.
    expect(store.saved.where((k) => k.startsWith('alafasy/2/')), isEmpty);
    expect(_text('تحرّر ٢ ميجا'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.tap(clean);
    await settle(tester);
    await tester.pump(const Duration(seconds: 1));
    expect(_text('لا شيء قديم لحذفه'), findsOneWidget);
  });

  testWidgets('the reciter that plays now is tagged', (tester) async {
    final h = await _pump(tester);
    expect(_text('يشغل الآن'), findsNothing);
    await h.controller.playSurah(1);
    await settle(tester);
    expect(_text('يشغل الآن'), findsOneWidget);
    // Deleting it does not touch the player.
    await tester.tap(_text('مشاري راشد العفاسي'));
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('recStorageDeleteReciter')));
    await settle(tester);
    await tester.tap(find.widgetWithText(TextButton, 'حذف'));
    await settle(tester);
    expect(h.state.isActive, isTrue);
    expect(tester.takeException(), isNull);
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
      expect(_text('مشاري راشد العفاسي'), findsOneWidget);
      await _reveal(tester, _text('مشاري راشد العفاسي'));
      await tester.tap(_text('مشاري راشد العفاسي'));
      await settle(tester);
      expect(tester.takeException(), isNull);
      expect(_text('البسملة'), findsOneWidget);
    });
  }
}
