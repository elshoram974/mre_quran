import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/core/network/network_status.dart';
import 'package:mre_quran/features/quran_index/domain/quran_metadata.dart';
import 'package:mre_quran/features/recitation/application/downloads_providers.dart';
import 'package:mre_quran/features/recitation/application/recitation_controller.dart';

import '../../../helpers/fake_audio_downloader.dart';
import '../../../helpers/fake_ayah_audio_store.dart';
import '../../../helpers/playlists_app.dart';

void main() {
  for (final (name, id, start) in [
    ('an entry', 'entry', 'تحميل الفاتحة'),
    ('the whole list', 'list', 'حمّل القائمة'),
  ]) {
    testWidgets('$name downloads in place: progress, pause, resume, saved', (
      tester,
    ) async {
      final store = FakeAyahAudioStore();
      final downloader = FakeAudioDownloader(store);
      await pumpPlaylistsApp(
        tester,
        playlists: [
          testPlaylist('a', 'قائمة', const [(AyahRef(1, 1), AyahRef(1, 7))]),
        ],
        location: '/listen/playlists/a',
        store: store,
        overrides: [
          downloadsRepositoryProvider.overrideWithValue(
            MemoryDownloadsRepository(),
          ),
          audioDownloaderProvider.overrideWithValue(downloader),
          networkKindProvider.overrideWithValue(() async => NetworkKind.wifi),
          recitationLettersProvider.overrideWith(
            (ref) =>
                (_) => 40,
          ),
        ],
      );
      final button = id == 'entry' ? find.byTooltip(start) : find.text(start);
      await tester.tap(button);
      await settlePlaylists(tester);
      // The button itself says it began: no notice over the list.
      expect(find.byType(SnackBar), findsNothing);
      expect(downloader.batches, hasLength(1));
      final pause = find.byTooltip('إيقاف تحميل الفاتحة مؤقتًا');
      expect(pause, findsOneWidget);
      expect(find.textContaining('جارٍ التحميل…'), findsOneWidget);

      await tester.tap(
        id == 'entry' ? pause : find.textContaining('جارٍ التحم'),
      );
      await settlePlaylists(tester);
      expect(downloader.queued, isEmpty);
      await tester.tap(
        id == 'entry'
            ? find.byTooltip('استئناف تحميل الفاتحة')
            : find.text('حمّل القائمة'),
      );
      await settlePlaylists(tester);
      expect(downloader.queued, isNotEmpty);

      downloader.finish();
      await settlePlaylists(tester);
      expect(find.text('القائمة محمّلة'), findsOneWidget);
      expect(find.byIcon(Icons.offline_pin_rounded), findsNWidgets(2));
      await tester.pump(const Duration(seconds: 5));
    });
  }
}
