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
  }) => [
    downloadsRepositoryProvider.overrideWithValue(
      MemoryDownloadsRepository(entries),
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
      expect(
        find.text(locale == 'ar' ? 'المصحف كامل' : 'The whole Mushaf'),
        findsOneWidget,
      );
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
}
