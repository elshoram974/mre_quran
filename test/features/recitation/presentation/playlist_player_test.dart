import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/core/theme/app_tokens.dart';
import 'package:mre_quran/features/quran_index/domain/quran_metadata.dart';
import 'package:mre_quran/features/recitation/application/playlists_providers.dart';
import 'package:mre_quran/features/recitation/application/recitation_controller.dart';
import 'package:mre_quran/features/recitation/domain/playlist.dart';
import 'package:mre_quran/features/recitation/presentation/full_player_sheet.dart';
import 'package:mre_quran/features/recitation/presentation/playlist_detail_page.dart';
import 'package:mre_quran/features/recitation/presentation/queue_seek_bar.dart';

import '../../../helpers/playlists_app.dart';

final _night = testPlaylist('a', 'قائمة الليل', [
  (const AyahRef(2, 255), const AyahRef(2, 256)),
  (const AyahRef(18, 1), const AyahRef(18, 110)),
  (const AyahRef(67, 1), const AyahRef(67, 30)),
]);
final _morning = testPlaylist('b', 'ورد الصباح', [
  (const AyahRef(67, 1), const AyahRef(67, 30)),
]);
const _page = '/listen/playlists/a';

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await settlePlaylists(tester);
}

/// Opens the full player over the page on screen.
Future<void> _openPlayer(WidgetTester tester) async {
  final scaffold = tester.element(find.byType(Scaffold).first);
  showFullPlayer(scaffold).ignore();
  await settlePlaylists(tester);
}

Finder _in(String key, Finder finder) =>
    find.descendant(of: find.byKey(ValueKey(key)), matching: finder);

void main() {
  group('the play button of a playlist', () {
    testWidgets('on its page it plays, pauses and goes on', (tester) async {
      final h = await pumpPlaylistsApp(
        tester,
        playlists: [_night],
        location: _page,
      );
      expect(_in('playlist-play', find.text('تشغيل')), findsOneWidget);
      expect(find.byKey(const ValueKey('playlist-from-start')), findsNothing);

      await _tap(tester, find.byKey(const ValueKey('playlist-play')));
      expect(h.state.status, RecitationStatus.playing);
      expect(_in('playlist-play', find.text('إيقاف مؤقت')), findsOneWidget);
      expect(
        _in('playlist-play', find.byIcon(Icons.pause_rounded)),
        findsOneWidget,
      );

      await _tap(tester, find.byKey(const ValueKey('playlist-play')));
      expect(h.state.status, RecitationStatus.paused);
      expect(_in('playlist-play', find.text('تابع')), findsOneWidget);
    });

    testWidgets('in a list of playlists it is the one that is heard', (
      tester,
    ) async {
      final h = await pumpPlaylistsApp(
        tester,
        playlists: [_night, _morning],
        location: '/listen/playlists',
      );
      await _tap(tester, find.byTooltip('شغّل قائمة الليل'));
      expect(h.state.queue.playlistId, 'a');
      expect(find.byTooltip('شغّل قائمة الليل'), findsNothing);
      expect(find.byTooltip('شغّل ورد الصباح'), findsOneWidget);
      await _tap(tester, find.byTooltip('أوقف قائمة الليل مؤقتًا'));
      expect(h.state.status, RecitationStatus.paused);
      expect(find.byTooltip('شغّل قائمة الليل'), findsOneWidget);
    });

    testWidgets('a tap on the passage heard pauses it, not starts it over', (
      tester,
    ) async {
      final h = await pumpPlaylistsApp(
        tester,
        playlists: [_night],
        location: _page,
      );
      await _tap(tester, find.text('الكهف'));
      expect(h.state.item!.ayahRef, const AyahRef(18, 1));
      final loads = h.engine.setCalls.length;
      await _tap(tester, find.text('الكهف'));
      expect(h.state.status, RecitationStatus.paused);
      expect(find.textContaining('متوقف مؤقتًا'), findsOneWidget);
      await _tap(tester, find.text('الكهف'));
      expect(h.state.status, RecitationStatus.playing);
      expect(h.engine.setCalls, hasLength(loads));
    });
  });

  testWidgets('where it was left is said, gone on from, or started over', (
    tester,
  ) async {
    final h = await pumpPlaylistsApp(
      tester,
      playlists: [_night],
      location: _page,
    );
    await h.controller.playPlaylist('a', startEntry: 1);
    await settlePlaylists(tester);
    // Past the basmala and the first ayah.
    await h.controller.next();
    await h.controller.next();
    await h.controller.stop();
    await settlePlaylists(tester);
    expect(find.text('وقفت عند الكهف · الآية ٢'), findsOneWidget);
    await _tap(tester, _in('playlist-play', find.text('تابع')));
    expect(h.state.item!.ayahRef, const AyahRef(18, 2));
    await _tap(tester, find.text('من البداية'));
    expect(h.state.item!.ayahRef, const AyahRef(2, 255));
  });

  testWidgets('∞ chosen while it plays is heard, and kept for it', (
    tester,
  ) async {
    final h = await pumpPlaylistsApp(
      tester,
      playlists: [_night],
      location: _page,
    );
    await _tap(tester, find.byKey(const ValueKey('playlist-play')));
    await _tap(tester, find.text('∞'));
    expect(h.state.repeatQueue, RecitationState.repeatForever);
    await h.controller.stop();
    h.router.go('/listen/playlists');
    await settlePlaylists(tester);
    await _tap(tester, find.byTooltip('شغّل قائمة الليل'));
    expect(h.state.repeatQueue, RecitationState.repeatForever);
  });

  testWidgets('the players say the isti’adha between passages', (tester) async {
    final h = await pumpPlaylistsApp(
      tester,
      playlists: [_night],
      location: _page,
    );
    await h.controller.playPlaylist('a');
    await settlePlaylists(tester);
    h.engine
      ..stepTo(1)
      ..stepTo(2);
    await settlePlaylists(tester);
    expect(h.state.istiadhaPlaying, isTrue);
    await _openPlayer(tester);
    expect(find.textContaining('الاستعاذة'), findsWidgets);
    h.engine.stepTo(3);
    await settlePlaylists(tester);
    expect(find.textContaining('الاستعاذة'), findsNothing);
  });

  group('the full player on a playlist', () {
    testWidgets('its bar is of the surah heard, and stays inside it', (
      tester,
    ) async {
      final h = await pumpPlaylistsApp(tester, playlists: [_night]);
      await h.controller.playPlaylist('a');
      await settlePlaylists(tester);
      h.engine.length(const Duration(seconds: 20));
      h.engine.tick(const Duration(seconds: 5));
      await _openPlayer(tester);
      final bar = find.descendant(
        of: find.byType(FullPlayerSheet),
        matching: find.byType(QueueSeekBar),
      );
      Slider slider() => tester.widget<Slider>(
        find.descendant(of: bar, matching: find.byType(Slider)),
      );
      // Two ayahs, of a list of many.
      final surah = h.state.sectionDuration!;
      expect(
        surah,
        h.state.timeline.lengthOf(0) + h.state.timeline.lengthOf(1),
      );
      expect(slider().max, surah.inMilliseconds);
      expect(slider().value, h.state.sectionPosition.inMilliseconds);
      expect(h.state.queueDuration!, greaterThan(surah * 10));

      await tester.drag(
        find.descendant(of: bar, matching: find.byType(Slider)),
        const Offset(-1000, 0),
      );
      await settlePlaylists(tester);
      expect(h.state.item!.ayahRef, const AyahRef(2, 256));

      // On to the next surah, whose bar starts at its own beginning.
      await h.controller.next();
      await settlePlaylists(tester);
      expect(h.state.item!.surah, 18);
      expect(h.state.sectionPosition, Duration.zero);
      expect(slider().value, 0);
    });

    testWidgets('names the playlist, its passages and opens it', (
      tester,
    ) async {
      final h = await pumpPlaylistsApp(tester, playlists: [_night]);
      await h.controller.playPlaylist('a', startEntry: 1);
      await settlePlaylists(tester);
      await _openPlayer(tester);
      final card = find.byKey(const ValueKey('player-playlist'));
      expect(
        find.descendant(of: card, matching: find.text('قائمة الليل')),
        findsOneWidget,
      );
      expect(find.textContaining('المقطع ٢ من ٣'), findsOneWidget);
      // Passages, not ayahs; the one heard is not started over by a tap.
      final rows = find.byKey(const ValueKey('player-entry-a-e2'));
      expect(rows, findsOneWidget);
      expect(find.text('سورة الكهف · آية ٢'), findsNothing);
      // From the one heard on: those before it are on the playlist's page.
      expect(find.byKey(const ValueKey('player-entry-a-e0')), findsNothing);
      await _tap(tester, rows);
      expect(h.state.item!.ayahRef, const AyahRef(67, 1));
      expect(find.textContaining('المقطع ٣ من ٣'), findsOneWidget);

      // Renamed meanwhile, it says the new name.
      await h.container
          .read(playlistsProvider.notifier)
          .rename('a', 'قبل النوم');
      await settlePlaylists(tester);
      expect(
        find.descendant(of: card, matching: find.text('قبل النوم')),
        findsOneWidget,
      );
      await _tap(tester, card);
      expect(find.byType(FullPlayerSheet), findsNothing);
      expect(find.byType(PlaylistDetailPage), findsOneWidget);

      // From its own page it opens no second one.
      await _openPlayer(tester);
      await _tap(tester, card);
      h.router.pop();
      await settlePlaylists(tester);
      expect(find.byType(PlaylistDetailPage), findsNothing);
    });

    testWidgets('deleted meanwhile, it plays on and opens nothing', (
      tester,
    ) async {
      final h = await pumpPlaylistsApp(tester, playlists: [_night]);
      await h.controller.playPlaylist('a');
      await h.container.read(playlistsProvider.notifier).delete('a');
      await settlePlaylists(tester);
      await _openPlayer(tester);
      final card = find.byKey(const ValueKey('player-playlist'));
      expect(card, findsOneWidget);
      await _tap(tester, card);
      expect(find.byType(FullPlayerSheet), findsOneWidget);
      expect(find.byType(PlaylistDetailPage), findsNothing);
    });

    testWidgets('its repeat is changed from there', (tester) async {
      final h = await pumpPlaylistsApp(tester, playlists: [_night]);
      await h.controller.playPlaylist('a');
      await settlePlaylists(tester);
      await _openPlayer(tester);
      await _tap(tester, find.text('تكرار القائمة: مرة'));
      await _tap(tester, find.text('∞'));
      expect(h.state.repeatQueue, RecitationState.repeatForever);
      expect(find.text('تكرار القائمة: ∞'), findsOneWidget);
    });

    for (final (name, size, scale, dark, locale) in [
      ('compact', const Size(360, 740), 1.0, false, const Locale('ar')),
      ('medium', const Size(700, 900), 1.0, true, const Locale('ar')),
      ('expanded', const Size(1200, 900), 1.0, false, const Locale('en')),
      ('2.0 text', const Size(390, 844), 2.0, false, const Locale('ar')),
      ('2.0 english dark', const Size(390, 844), 2.0, true, const Locale('en')),
    ]) {
      testWidgets('$name: it and the page fit while it plays', (tester) async {
        final h = await pumpPlaylistsApp(
          tester,
          playlists: [_night],
          location: _page,
          size: size,
          textScale: scale,
          locale: locale,
          theme: dark ? AppTheme.dark : AppTheme.light,
        );
        await h.controller.playPlaylist('a', startEntry: 1);
        await settlePlaylists(tester);
        expect(tester.takeException(), isNull);
        await _openPlayer(tester);
        expect(tester.takeException(), isNull);
        await tester.drag(
          find.descendant(
            of: find.byType(FullPlayerSheet),
            matching: find.byType(CustomScrollView),
          ),
          const Offset(0, -300),
        );
        await settlePlaylists(tester);
        expect(tester.takeException(), isNull);
        final repeat = find.byKey(const ValueKey('player-playlist-repeat'));
        expect(
          tester.getSize(repeat).height,
          greaterThanOrEqualTo(AppTokens.minTarget),
        );
      });
    }
  });

  testWidgets('a passage is copied to another playlist, in its voice', (
    tester,
  ) async {
    final h = await pumpPlaylistsApp(
      tester,
      playlists: [
        Playlist(
          id: 'a',
          name: 'قائمة الليل',
          entries: [
            PlaylistEntry(
              id: 'e',
              from: const AyahRef(18, 1),
              to: const AyahRef(18, 110),
              reciterId: 'husary',
            ),
          ],
          updatedAt: DateTime(2026),
        ),
        _morning,
      ],
      location: _page,
    );
    await _tap(tester, find.byTooltip('المزيد عن الكهف'));
    await _tap(tester, find.text('انسخ إلى قائمة أخرى'));
    // Not to the one it is in.
    expect(find.byKey(const ValueKey('a')), findsNothing);
    await _tap(tester, find.byKey(const ValueKey('b')));
    final added = h.repo.value.firstWhere((p) => p.id == 'b').entries.last;
    expect(added.from, const AyahRef(18, 1));
    expect(added.to, const AyahRef(18, 110));
    expect(added.reciterId, 'husary');
    expect(h.repo.value.first.entries, hasLength(1));
  });
}
