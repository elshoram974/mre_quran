import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/core/network/network_status.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/features/quran_index/domain/quran_metadata.dart';
import 'package:mre_quran/features/recitation/application/downloads_providers.dart';
import 'package:mre_quran/features/recitation/application/recitation_controller.dart';
import 'package:mre_quran/features/recitation/application/recitation_providers.dart';
import 'package:mre_quran/features/recitation/data/reciters_catalogue.dart';
import 'package:mre_quran/features/recitation/domain/audio_download.dart';
import 'package:mre_quran/features/recitation/domain/playlist.dart';
import 'package:mre_quran/features/recitation/presentation/downloads_page.dart';

import '../../../helpers/fake_audio_downloader.dart';
import '../../../helpers/fake_ayah_audio_store.dart';
import '../../../helpers/fake_heard_audio.dart';
import '../../../helpers/playlists_app.dart';

void main() {
  final reciter = RecitersCatalogue.defaultOf('hafs');
  DownloadEntry entry(String id, AyahRef from, AyahRef to) => DownloadEntry(
    id: id,
    reciterId: reciter.id,
    from: from,
    to: to,
    createdAt: DateTime(2026),
    paused: id == 'p',
  );
  List<Override> faked({
    List<DownloadEntry> entries = const [],
    NetworkKind network = NetworkKind.wifi,
    FakeAudioDownloader? downloader,
    MemoryDownloadsRepository? repository,
  }) => [
    downloadsRepositoryProvider.overrideWithValue(
      repository ?? MemoryDownloadsRepository(entries),
    ),
    audioDownloaderProvider.overrideWithValue(
      downloader ?? FakeAudioDownloader(),
    ),
    networkKindProvider.overrideWithValue(() async => network),
    recitationLettersProvider.overrideWith(
      (ref) =>
          (_) => 40,
    ),
  ];
  final entries = [
    entry('p', const AyahRef(1, 1), const AyahRef(114, 6)),
    entry('s', const AyahRef(112, 1), const AyahRef(112, 4)),
  ];

  for (final (name, locale, size, scale, theme) in [
    ('Arabic', 'ar', const Size(390, 844), 1.0, null),
    ('English, large text', 'en', const Size(360, 740), 2.0, null),
    ('dark, expanded', 'ar', const Size(1280, 800), 1.0, AppTheme.dark),
  ]) {
    testWidgets('lists the downloads: $name', (tester) async {
      await pumpPlaylistsApp(
        tester,
        locale: Locale(locale),
        size: size,
        textScale: scale,
        theme: theme,
        home: const DownloadsPage(),
        overrides: faked(entries: entries),
      );
      final whole = find.text(
        locale == 'ar' ? 'المصحف كامل' : 'The whole Mushaf',
      );
      await tester.scrollUntilVisible(
        whole,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(whole, findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  for (final (name, locale, want) in [
    ('Arabic', 'ar', '٤٠ ميجا'),
    ('English', 'en', '40 MB'),
  ]) {
    testWidgets('a surah recording says what it keeps: $name', (tester) async {
      final store = FakeAyahAudioStore()
        ..bytesPerFile = 40 * 1024 * 1024
        ..saved.add(FakeAyahAudioStore.key('qalon-hudhaify', 112, 0));
      await pumpPlaylistsApp(
        tester,
        locale: Locale(locale),
        home: const DownloadsPage(),
        store: store,
        overrides: faked(
          entries: [
            DownloadEntry(
              id: 'q',
              reciterId: 'qalon-hudhaify',
              from: const AyahRef(112, 1),
              to: const AyahRef(112, 4),
              createdAt: DateTime(2026),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining(want), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  group('picked downloads', () {
    final two = [
      entry('s', const AyahRef(112, 1), const AyahRef(112, 4)),
      DownloadEntry(
        id: 'h',
        reciterId: 'husary',
        from: const AyahRef(113, 1),
        to: const AyahRef(113, 5),
        createdAt: DateTime(2026),
      ),
    ];

    Future<(PlaylistsHarness, MemoryDownloadsRepository, FakeAyahAudioStore)>
    pickAll(WidgetTester tester) async {
      final repo = MemoryDownloadsRepository(two);
      // Both are recordings of a whole surah.
      final store = FakeAyahAudioStore()
        ..saved.addAll([
          FakeAyahAudioStore.key(reciter.id, 112, 0),
          FakeAyahAudioStore.key('husary', 113, 0),
        ]);
      final harness = await pumpPlaylistsApp(
        tester,
        home: const DownloadsPage(),
        store: store,
        playlists: [Playlist(id: 'p', name: 'mine', updatedAt: DateTime(2026))],
        overrides: faked(repository: repo),
      );
      await settlePlaylists(tester);
      final select = find.byKey(const ValueKey('dl-select'));
      await tester.ensureVisible(select.first);
      await tester.tap(select.first);
      await settlePlaylists(tester);
      await tester.tap(find.byKey(const ValueKey('selection-all')));
      await settlePlaylists(tester);
      return (harness, repo, store);
    }

    testWidgets('are removed only once confirmed', (tester) async {
      final (_, repo, store) = await pickAll(tester);
      final delete = find.byKey(const ValueKey('dl-selection-delete'));
      await tester.tap(delete);
      await settlePlaylists(tester);
      await tester.tap(find.widgetWithText(FilledButton, 'إلغاء'));
      await settlePlaylists(tester);
      expect(repo.entries, hasLength(2));
      expect(store.saved, hasLength(2));
      await tester.tap(delete);
      await settlePlaylists(tester);
      await tester.tap(find.widgetWithText(TextButton, 'حذف'));
      await settlePlaylists(tester);
      await settlePlaylists(tester);
      expect(repo.entries, isEmpty);
      expect(store.saved, isEmpty);
    });

    testWidgets('go to a playlist, each with its own reciter', (tester) async {
      final (harness, _, _) = await pickAll(tester);
      await tester.tap(find.byKey(const ValueKey('dl-selection-add')));
      await settlePlaylists(tester);
      await tester.tap(find.text('mine'));
      await settlePlaylists(tester);
      expect(
        [
          for (final e in harness.repo.value.single.entries)
            '${e.from.surah} ${e.reciterId}',
        ],
        ['112 ${reciter.id}', '113 husary'],
      );
      await tester.pump(const Duration(seconds: 5));
    });
  });

  testWidgets('says so when there is nothing, and when offline', (
    tester,
  ) async {
    final downloader = FakeAudioDownloader();
    await pumpPlaylistsApp(
      tester,
      home: const DownloadsPage(),
      overrides: faked(network: NetworkKind.offline, downloader: downloader),
    );
    expect(find.text('لا يوجد تحميل بعد'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('dl-new')));
    await settlePlaylists(tester);
    await tester.tap(find.byKey(const ValueKey('dl-whole')));
    await settlePlaylists(tester);
    expect(find.textContaining('لا يوجد اتصال'), findsOneWidget);
    expect(downloader.batches, isEmpty);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('the whole Mushaf is confirmed before it starts', (tester) async {
    final downloader = FakeAudioDownloader();
    await pumpPlaylistsApp(
      tester,
      home: const DownloadsPage(),
      overrides: faked(downloader: downloader),
    );
    await tester.tap(find.byKey(const ValueKey('dl-new')));
    await settlePlaylists(tester);
    await tester.tap(find.byKey(const ValueKey('dl-whole')));
    await settlePlaylists(tester);
    expect(find.textContaining('تحميل نحو'), findsOneWidget);
    expect(downloader.batches, isEmpty);
    await tester.tap(find.text('تحميل').last);
    await settlePlaylists(tester);
    expect(downloader.batches, hasLength(1));
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('a download larger than the phone has room for is not begun', (
    tester,
  ) async {
    final downloader = FakeAudioDownloader();
    await pumpPlaylistsApp(
      tester,
      home: const DownloadsPage(),
      overrides: [
        ...faked(downloader: downloader),
        heardAudioProvider.overrideWithValue(
          FakeHeardAudio(free: 300 * 1024 * 1024),
        ),
      ],
    );
    await tester.tap(find.byKey(const ValueKey('dl-new')));
    await settlePlaylists(tester);
    await tester.tap(find.byKey(const ValueKey('dl-whole')));
    await settlePlaylists(tester);
    expect(find.textContaining('مساحة الهاتف لا تكفي'), findsOneWidget);
    expect(downloader.batches, isEmpty);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('a download stopped by a full phone says so', (tester) async {
    await pumpPlaylistsApp(
      tester,
      home: const DownloadsPage(),
      overrides: [
        ...faked(entries: [entries.last]),
        heardAudioProvider.overrideWithValue(FakeHeardAudio(free: 1024)),
      ],
    );
    await settlePlaylists(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(DownloadsPage)),
    );
    await container.read(downloadsProvider.notifier).resume('s');
    await settlePlaylists(tester);
    expect(find.textContaining('مساحة الهاتف امتلأت'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a surah names the playlist it is in, the Mushaf none', (
    tester,
  ) async {
    await pumpPlaylistsApp(
      tester,
      playlists: [
        testPlaylist('a', 'قائمة الليل', [
          (const AyahRef(112, 1), const AyahRef(112, 4)),
        ]),
      ],
      home: const DownloadsPage(),
      overrides: faked(entries: entries),
    );
    expect(find.text('المصحف كامل'), findsOneWidget);
    expect(find.text('في «قائمة الليل»'), findsOneWidget);
  });

  testWidgets('all that is coming is paused, and gone on with, at once', (
    tester,
  ) async {
    await pumpPlaylistsApp(
      tester,
      size: const Size(390, 1200),
      home: const DownloadsPage(),
      overrides: faked(entries: entries),
    );
    await settlePlaylists(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(DownloadsPage)),
    );
    Set<DownloadStatus> statuses() {
      final state = container.read(downloadsProvider).value!;
      return state.entries.map(state.statusOf).toSet();
    }

    await tester.tap(find.text('إيقاف الكل'));
    await settlePlaylists(tester);
    expect(statuses(), {DownloadStatus.paused});
    await tester.tap(find.text('استئناف الكل'));
    await settlePlaylists(tester);
    expect(statuses(), {DownloadStatus.downloading, DownloadStatus.waiting});
  });

  group('what is on the phone', () {
    DownloadEntry of(String id, String reciterId, AyahRef from, AyahRef to) =>
        DownloadEntry(
          id: id,
          reciterId: reciterId,
          from: from,
          to: to,
          createdAt: DateTime(2026),
        );

    /// Al-Ikhlas and An-Nas whole, two ayahs of Al-Fatiha, and another
    /// reciter's Al-Falaq, all saved; Al-Kawthar still to come.
    Future<void> open(
      WidgetTester tester, {
      Locale locale = const Locale('ar'),
      Size size = const Size(390, 1600),
      double textScale = 1,
      ThemeData? theme,
    }) async {
      final store = FakeAyahAudioStore();
      for (final (id, surah, last) in [
        (reciter.id, 112, 4),
        (reciter.id, 114, 6),
        (reciter.id, 1, 3),
        ('husary', 113, 5),
        ('husary', 1, 1),
      ]) {
        for (var a = 0; a <= last; a++) {
          store.saved.add(FakeAyahAudioStore.key(id, surah, a));
        }
      }
      await pumpPlaylistsApp(
        tester,
        locale: locale,
        size: size,
        textScale: textScale,
        theme: theme,
        store: store,
        playlists: [
          testPlaylist('a', 'قائمة الليل', [
            (const AyahRef(114, 1), const AyahRef(114, 6)),
          ]),
        ],
        home: const DownloadsPage(),
        overrides: faked(
          entries: [
            of('nas', reciter.id, const AyahRef(114, 1), const AyahRef(114, 6)),
            of('falaq', 'husary', const AyahRef(113, 1), const AyahRef(113, 5)),
            of(
              'coming',
              'husary',
              const AyahRef(108, 1),
              const AyahRef(108, 3),
            ),
            of('two', reciter.id, const AyahRef(1, 2), const AyahRef(1, 3)),
            of('ikh', reciter.id, const AyahRef(112, 1), const AyahRef(112, 4)),
          ],
        ),
      );
      await settlePlaylists(tester);
    }

    Finder row(String id) => find.byKey(ValueKey(id));
    double top(WidgetTester tester, String id) => tester.getTopLeft(row(id)).dy;

    testWidgets('comes after what is not finished, by reciter, in the order of '
        'the Mushaf', (tester) async {
      await open(tester);
      expect(find.text('لم يكتمل بعد'), findsOneWidget);
      final husary = 'dl-group-husary';
      final alafasy = 'dl-group-${reciter.id}';
      final order = [
        for (final id in [
          'coming',
          alafasy,
          'two',
          'ikh',
          'nas',
          husary,
          'falaq',
        ])
          top(tester, id),
      ];
      expect(order, [...order]..sort());
      expect(find.textContaining('٤ تلاوات'), findsOneWidget);
      expect(find.textContaining('٣ تلاوات'), findsOneWidget);
    });

    testWidgets('is narrowed to surahs, to ayahs, or shown by playlist', (
      tester,
    ) async {
      await open(tester);
      Future<void> show(String what) async {
        await tester.ensureVisible(row('dl-show-$what'));
        await tester.pump();
        await tester.tap(row('dl-show-$what'));
        await settlePlaylists(tester);
      }

      // No juz was downloaded, so none is offered.
      expect(row('dl-show-juz'), findsNothing);
      await show('ayahs');
      expect(row('two'), findsOneWidget);
      expect(row('ikh'), findsNothing);
      await show('surahs');
      expect(row('dl-delete-${reciter.id}'), findsNothing);
      expect(row('two'), findsNothing);
      expect(row('ikh'), findsOneWidget);
      expect(row('falaq'), findsOneWidget);
      await show('playlists');
      expect(row('dl-group-a'), findsOneWidget);
      expect(find.text('قائمة الليل'), findsOneWidget);
      expect(row('a/nas'), findsOneWidget);
      expect(row('ikh'), findsNothing);
      // What is still coming is never hidden by it.
      expect(row('coming'), findsOneWidget);
    });

    testWidgets('all of a reciter is deleted at once, after it is asked', (
      tester,
    ) async {
      await open(tester);
      // Only one of Al-Husary's: its own menu deletes it.
      expect(row('dl-delete-husary'), findsNothing);
      await tester.tap(row('dl-delete-${reciter.id}'));
      await settlePlaylists(tester);
      expect(row('ikh'), findsOneWidget);
      await tester.tap(find.text('حذف الكل').last);
      await settlePlaylists(tester);
      for (final id in ['ikh', 'nas', 'two', 'dl-group-${reciter.id}']) {
        expect(row(id), findsNothing);
      }
      expect(row('falaq'), findsOneWidget);
      expect(row('coming'), findsOneWidget);
    });

    testWidgets('a long group shows its first until all are asked for', (
      tester,
    ) async {
      final store = FakeAyahAudioStore();
      for (var s = 100; s <= 107; s++) {
        for (var a = 0; a <= 11; a++) {
          store.saved.add(FakeAyahAudioStore.key(reciter.id, s, a));
        }
      }
      await pumpPlaylistsApp(
        tester,
        size: const Size(390, 1600),
        store: store,
        home: const DownloadsPage(),
        overrides: faked(
          entries: [
            for (var s = 107; s >= 100; s--)
              of('s$s', reciter.id, AyahRef(s, 1), AyahRef(s, 3)),
          ],
        ),
      );
      await settlePlaylists(tester);
      expect(row('s103'), findsOneWidget);
      expect(row('s104'), findsNothing);
      await tester.tap(find.text('عرض الكل'));
      await settlePlaylists(tester);
      expect(row('s107'), findsOneWidget);
      await tester.tap(find.text('عرض أقل'));
      await settlePlaylists(tester);
      expect(row('s104'), findsNothing);
    });

    for (final (name, locale, size, scale, theme) in [
      ('English, large text', 'en', const Size(360, 740), 2.0, AppTheme.light),
      ('dark, medium', 'ar', const Size(700, 900), 1.0, AppTheme.dark),
      ('expanded', 'ar', const Size(1280, 800), 1.0, AppTheme.light),
    ]) {
      testWidgets('fits: $name', (tester) async {
        await open(
          tester,
          locale: Locale(locale),
          size: size,
          textScale: scale,
          theme: theme,
        );
        expect(tester.takeException(), isNull);
        await tester.drag(find.byType(ListView), const Offset(0, -900));
        await settlePlaylists(tester);
        expect(tester.takeException(), isNull);
      });
    }
  });
}
