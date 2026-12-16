import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/features/mushaf/application/reader_immersive_provider.dart';
import 'package:mre_quran/features/mushaf/application/reading_position_provider.dart';
import 'package:mre_quran/features/mushaf/application/recitation_follow.dart';
import 'package:mre_quran/features/quran_index/domain/quran_metadata.dart';
import 'package:mre_quran/features/recitation/application/recitation_controller.dart';
import 'package:mre_quran/features/recitation/presentation/full_player_sheet.dart';
import 'package:mre_quran/features/recitation/presentation/mini_player.dart';

import '../../../helpers/memory_reading_position_repository.dart';
import '../../../helpers/playlists_app.dart';

void main() {
  for (final fromFullPlayer in [false, true]) {
    testWidgets('«تابِع في المصحف» on the ${fromFullPlayer ? 'full' : 'mini'} '
        'player opens the Mushaf on the ayah recited', (tester) async {
      final positions = MemoryReadingPositionRepository()..page = 1;
      final h = await pumpPlaylistsApp(
        tester,
        overrides: [
          readingPositionRepositoryProvider.overrideWithValue(positions),
        ],
        home: const Scaffold(
          body: Align(
            alignment: AlignmentDirectional.bottomCenter,
            child: MiniPlayer(),
          ),
        ),
      );
      final player = h.container.read(recitationControllerProvider.notifier);
      unawaited(player.playFromAyah(const AyahRef(2, 255)));
      await settlePlaylists(tester);
      // Bars put away and a page turned by hand earlier: both are undone.
      h.container.read(readerImmersiveProvider.notifier).hide();
      h.container.read(readerDetachedProvider.notifier).stop();

      if (fromFullPlayer) {
        await tester.tap(find.textContaining('آية'));
        await settlePlaylists(tester);
        await tester.tap(find.text('تابِع في المصحف'));
      } else {
        await tester.tap(find.byTooltip('تابِع في المصحف'));
      }
      await settlePlaylists(tester);

      expect(h.router.state.uri.path, '/reader');
      expect(find.byType(FullPlayerSheet), findsNothing);
      // Ayat al-Kursi is on page 42; the saved place stays where it was.
      expect(h.container.read(readingPositionProvider).value, 42);
      expect(positions.page, 1);
      expect(h.container.read(readerImmersiveProvider), isFalse);
      expect(h.container.read(readerDetachedProvider), isFalse);
      await h.container.read(recitationControllerProvider.notifier).stop();
      await settlePlaylists(tester);
    });
  }
}
