import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/app/router.dart';
import 'package:mre_quran/core/theme/app_theme.dart';
import 'package:mre_quran/core/theme/app_tokens.dart';
import 'package:mre_quran/core/widgets/app_tile_card.dart';
import 'package:mre_quran/features/mushaf/presentation/ayah_actions_sheet.dart';
import 'package:mre_quran/features/quran_text/application/quran_text_providers.dart';
import 'package:mre_quran/features/quran_text/domain/ayah_texts.dart';
import 'package:mre_quran/features/quran_text/domain/quran_text.dart';
import 'package:mre_quran/features/mushaf/domain/mushaf_edition.dart';
import 'package:mre_quran/features/quran_index/domain/quran_metadata.dart';
import 'package:mre_quran/features/recitation/application/playlists_providers.dart';
import 'package:mre_quran/features/recitation/application/recitation_controller.dart';
import 'package:mre_quran/features/recitation/data/reciters_catalogue.dart';
import 'package:mre_quran/features/recitation/domain/clip_map.dart';
import 'package:mre_quran/features/recitation/domain/playlist.dart';
import 'package:mre_quran/features/recitation/presentation/add_to_playlist_sheet.dart';
import 'package:mre_quran/features/recitation/presentation/playlists_section.dart';

import '../../../helpers/fake_quran_text_source.dart';
import '../../../helpers/memory_playlists_repository.dart';
import '../../../helpers/playlists_app.dart';

final _kursi = testPlaylist('a', 'قائمة الليل', [
  (const AyahRef(2, 255), const AyahRef(2, 255)),
  (const AyahRef(2, 255), const AyahRef(3, 3)),
  (const AyahRef(67, 1), const AyahRef(67, 30)),
]);

/// Scrolls the Listen page until [finder] is built, then taps it.
Future<void> _tapListed(WidgetTester tester, Finder finder) async {
  for (var i = 0; i < 12 && finder.evaluate().isEmpty; i++) {
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -300));
    await tester.pump();
  }
  await _tap(tester, finder.first);
}

String _typed(WidgetTester tester) =>
    tester.widget<EditableText>(find.byType(EditableText).last).controller.text;

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await settlePlaylists(tester);
}

/// A repository whose saves fail on demand.
class _FlakyRepository extends MemoryPlaylistsRepository {
  _FlakyRepository(super.initial);

  bool failing = false;

  @override
  Future<void> save(List<Playlist> playlists) async {
    if (failing) throw StateError('disk full');
    await super.save(playlists);
  }
}

void main() {
  group('the Listen section', () {
    testWidgets('empty: one line and the create button', (tester) async {
      await pumpPlaylistsApp(tester);
      expect(find.text('قوائمي'), findsOneWidget);
      expect(find.text('اصنع قائمة بما تحب سماعه'), findsOneWidget);
      expect(find.text('عرض الكل'), findsNothing);
    });

    testWidgets('create takes two taps: the button, then «إنشاء»', (
      tester,
    ) async {
      final h = await pumpPlaylistsApp(tester);
      await _tap(tester, find.byKey(const ValueKey('playlist-create')));
      // The name is already there, selected.
      expect(_typed(tester), 'قائمة 1');
      await _tap(tester, find.widgetWithText(FilledButton, 'إنشاء'));
      expect(h.repo.value.single.name, 'قائمة 1');
      // The surahs are asked for at once; leaving them opens the empty list.
      expect(find.text('أضف سورًا'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await settlePlaylists(tester);
      expect(find.text('لا مقاطع بعد'), findsOneWidget);
    });

    testWidgets('a new list takes the ticked surahs whole', (tester) async {
      final h = await pumpPlaylistsApp(tester, size: const Size(390, 2000));
      await _tap(tester, find.byKey(const ValueKey('playlist-create')));
      await _tap(tester, find.widgetWithText(FilledButton, 'إنشاء'));
      await _tap(tester, find.byKey(const ValueKey('pick-surah-1')));
      await _tap(tester, find.byKey(const ValueKey('pick-surah-2')));
      expect(find.text('أضف المختار (٢)'), findsOneWidget);
      await _tap(tester, find.byKey(const ValueKey('pick-surahs-confirm')));
      final added = h.repo.value.single.entries;
      expect(added.map((e) => e.to), [
        const AyahRef(1, 7),
        const AyahRef(2, 286),
      ]);
      expect(added.every((e) => e.reciterId != null), isTrue);
      expect(find.byKey(const ValueKey('playlist-play')), findsOneWidget);
    });

    testWidgets('lists the playlists with a count and plays one at once', (
      tester,
    ) async {
      final h = await pumpPlaylistsApp(tester, playlists: [_kursi]);
      expect(find.text('قائمة الليل'), findsOneWidget);
      expect(find.text('٣ مقاطع'), findsOneWidget);
      await tester.tap(find.byTooltip('شغّل قائمة الليل'));
      await settlePlaylists(tester);
      expect(h.state.queue.playlistId, 'a');
      expect(h.state.item!.surah, 2);
      expect(h.state.status, RecitationStatus.playing);
    });

    testWidgets('«عرض الكل» only past four, and opens the page', (
      tester,
    ) async {
      final h = await pumpPlaylistsApp(
        tester,
        playlists: [
          for (var i = 0; i < 5; i++)
            testPlaylist('p$i', 'ق$i', const [], at: DateTime(2026, 1, i + 1)),
        ],
      );
      expect(find.byType(PlaylistsSection), findsOneWidget);
      expect(find.text('ق4'), findsOneWidget);
      expect(find.text('ق0'), findsNothing);
      await _tap(tester, find.text('عرض الكل'));
      expect(h.router.state.uri.path, AppRoute.listenPlaylists.path);
      expect(find.text('ق0'), findsOneWidget);
    });
  });

  group('adding', () {
    testWidgets('from a surah row: tick a list, untick takes it back', (
      tester,
    ) async {
      final h = await pumpPlaylistsApp(tester, playlists: [_kursi]);
      await _tapListed(tester, find.byTooltip('تشغيل مقطع…'));
      await _tap(tester, find.byKey(const ValueKey('span-add')));
      await _tap(tester, find.byKey(const ValueKey('a')));
      final added = h.repo.value.single.entries.last;
      expect(h.repo.value.single.entries, hasLength(4));
      expect(added.from, const AyahRef(1, 1));
      expect(added.to, const AyahRef(1, 7));
      expect(added.reciterId, isNotNull);
      expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);
      // The sheet stays open; unticking removes only what it added.
      await _tap(tester, find.byKey(const ValueKey('a')));
      expect(h.repo.value.single.entries, hasLength(3));
      expect(find.byIcon(Icons.check_circle_rounded), findsNothing);
    });

    testWidgets('the ⋯ of a surah row opens the passage sheet in one tap', (
      tester,
    ) async {
      await pumpPlaylistsApp(tester);
      await _tapListed(tester, find.byTooltip('تشغيل مقطع…'));
      expect(find.text('أضف إلى قائمة'), findsOneWidget);
    });

    testWidgets('several lists in one go, then «تم» closes the sheet', (
      tester,
    ) async {
      late BuildContext context;
      final h = await pumpPlaylistsApp(
        tester,
        playlists: [
          _kursi,
          testPlaylist('b', 'قائمة ب', const [], at: DateTime(2026, 2, 1)),
        ],
        home: Scaffold(
          body: Builder(
            builder: (c) {
              context = c;
              return const SizedBox();
            },
          ),
        ),
      );
      showAddToPlaylistSheet(
        context,
        from: const AyahRef(2, 255),
        to: const AyahRef(2, 255),
      );
      await settlePlaylists(tester);
      await _tap(tester, find.byKey(const ValueKey('a')));
      await _tap(tester, find.byKey(const ValueKey('b')));
      expect(find.byType(SnackBar), findsNothing);
      expect(find.byIcon(Icons.check_circle_rounded), findsNWidgets(2));
      expect(h.repo.value.first.entries, hasLength(4));
      expect(h.repo.value.last.entries, hasLength(1));
      await _tap(tester, find.byKey(const ValueKey('playlist-add-done')));
      expect(find.byKey(const ValueKey('a')), findsNothing);
    });

    testWidgets('the reciter chosen in the sheet is the one stored', (
      tester,
    ) async {
      late BuildContext context;
      final h = await pumpPlaylistsApp(
        tester,
        playlists: [_kursi],
        home: Scaffold(
          body: Builder(
            builder: (c) {
              context = c;
              return const SizedBox();
            },
          ),
        ),
      );
      showAddToPlaylistSheet(
        context,
        from: const AyahRef(2, 255),
        to: const AyahRef(2, 255),
      );
      await settlePlaylists(tester);
      await _tap(tester, find.byKey(const ValueKey('playlist-reciter-chip')));
      // The sheikh, then how he recites.
      final voice = RecitersCatalogue.byId('husary-mujawwad')!;
      await tester.enterText(find.byType(TextField).last, 'الحصري');
      await settlePlaylists(tester);
      await _tap(tester, find.byKey(ValueKey('sheikh-${voice.sheikhId}')));
      await _tap(tester, find.byKey(ValueKey('style-${voice.id}')));
      final chosen = voice.id;
      await _tap(tester, find.byKey(const ValueKey('a')));
      expect(h.repo.value.single.entries.last.reciterId, chosen);
    });

    testWidgets('a new list from the sheet: two taps, then it holds it', (
      tester,
    ) async {
      final h = await pumpPlaylistsApp(tester);
      await _tapListed(tester, find.byTooltip('تشغيل مقطع…'));
      await _tap(tester, find.byKey(const ValueKey('span-add')));
      await _tap(tester, find.byKey(const ValueKey('playlist-add-new')));
      await _tap(tester, find.widgetWithText(FilledButton, 'إنشاء'));
      final list = h.repo.value.single;
      expect(list.name, 'قائمة 1');
      expect(list.entries.single.to, const AyahRef(1, 7));
      expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);
    });

    testWidgets('showAddToPlaylistSheet saves the span it is given', (
      tester,
    ) async {
      late BuildContext context;
      final h = await pumpPlaylistsApp(
        tester,
        playlists: [_kursi],
        home: Scaffold(
          body: Builder(
            builder: (c) {
              context = c;
              return const SizedBox();
            },
          ),
        ),
      );
      showAddToPlaylistSheet(
        context,
        from: const AyahRef(2, 255),
        to: const AyahRef(3, 3),
      );
      await settlePlaylists(tester);
      await _tap(tester, find.byKey(const ValueKey('a')));
      expect(h.repo.value.single.entries.last.to, const AyahRef(3, 3));
    });
  });

  group('picking several surahs', () {
    testWidgets('«تحديد» starts with none picked, and stays until left', (
      tester,
    ) async {
      await pumpPlaylistsApp(
        tester,
        playlists: [_kursi],
        size: const Size(390, 2000),
      );
      await _tapListed(tester, find.byKey(const ValueKey('listen-select')));
      expect(find.text('٠ محدد'), findsOneWidget);
      final add = find.byKey(const ValueKey('listen-selection-add'));
      expect(tester.widget<ButtonStyleButton>(add).onPressed, isNull);
      await _tap(tester, find.text('الفاتحة'));
      expect(tester.widget<ButtonStyleButton>(add).onPressed, isNotNull);
      // Unpicking the last one does not leave picking.
      await _tap(tester, find.text('الفاتحة'));
      expect(find.text('٠ محدد'), findsOneWidget);
      // Back up to the surahs' heading.
      await tester.drag(find.byType(Scrollable).first, const Offset(0, 4000));
      await settlePlaylists(tester);
      await _tapListed(tester, find.byKey(const ValueKey('listen-select')));
      expect(find.byKey(const ValueKey('listen-selection-bar')), findsNothing);
    });

    testWidgets('a long press starts picking; a tap still plays otherwise', (
      tester,
    ) async {
      final h = await pumpPlaylistsApp(tester, playlists: [_kursi]);
      await _tapListed(tester, find.text('الفاتحة'));
      expect(h.state.item!.surah, 1);
      await h.controller.stop();
      await settlePlaylists(tester);
      await tester.longPress(find.text('الفاتحة'));
      await settlePlaylists(tester);
      expect(find.text('١ محدد'), findsOneWidget);
      // While picking a tap picks, and plays nothing.
      await _tap(tester, find.text('البقرة'));
      expect(find.text('٢ محدد'), findsOneWidget);
      expect(h.state.item, isNull);
      // The passage ⋯ gives way to the check boxes.
      expect(find.byTooltip('تشغيل مقطع…'), findsNothing);
      await _tap(tester, find.byKey(const ValueKey('listen-selection-cancel')));
      expect(find.byKey(const ValueKey('listen-selection-bar')), findsNothing);
      expect(h.repo.value.single.entries, hasLength(3));
    });

    testWidgets('the back button leaves picking', (tester) async {
      await pumpPlaylistsApp(
        tester,
        playlists: [_kursi],
        size: const Size(390, 2000),
      );
      await tester.longPress(find.text('الفاتحة'));
      await settlePlaylists(tester);
      await tester.binding.handlePopRoute();
      await settlePlaylists(tester);
      expect(find.byKey(const ValueKey('listen-selection-bar')), findsNothing);
      expect(find.text('الفاتحة'), findsOneWidget);
    });

    testWidgets('adds the picked surahs whole, in surah order', (tester) async {
      final h = await pumpPlaylistsApp(
        tester,
        playlists: [_kursi],
        size: const Size(390, 2000),
      );
      await tester.longPress(find.text('البقرة'));
      await settlePlaylists(tester);
      await tester.tap(find.text('الفاتحة'));
      await settlePlaylists(tester);
      await _tap(tester, find.byKey(const ValueKey('listen-selection-add')));
      await _tap(tester, find.byKey(const ValueKey('a')));
      final added = h.repo.value.single.entries.sublist(3);
      expect(added.map((e) => e.from), [
        const AyahRef(1, 1),
        const AyahRef(2, 1),
      ]);
      expect(added.map((e) => e.to), [
        const AyahRef(1, 7),
        const AyahRef(2, 286),
      ]);
      await _tap(tester, find.byKey(const ValueKey('playlist-add-done')));
      expect(find.byKey(const ValueKey('listen-selection-bar')), findsNothing);
    });
  });

  group('adding what is playing', () {
    testWidgets('the card «+» offers the surah, the ayah and the passage', (
      tester,
    ) async {
      final h = await pumpPlaylistsApp(tester, playlists: [_kursi]);
      expect(find.text('أضف لقائمة'), findsNothing);
      await h.controller.playSpan(
        from: const AyahRef(2, 2),
        to: const AyahRef(2, 4),
      );
      await settlePlaylists(tester);
      await _tap(tester, find.text('أضف لقائمة'));
      expect(find.text('السورة الحالية'), findsOneWidget);
      expect(find.text('الآية الحالية'), findsOneWidget);
      await _tap(tester, find.textContaining('المقطع الجاري'));
      await _tap(tester, find.byKey(const ValueKey('a')));
      final added = h.repo.value.single.entries.last;
      expect(added.from, const AyahRef(2, 2));
      expect(added.to, const AyahRef(2, 4));
      expect(added.reciterId, h.state.item!.reciter.id);
    });

    testWidgets('a whole surah playing offers no passage', (tester) async {
      final h = await pumpPlaylistsApp(tester);
      await h.controller.playSurah(112);
      await settlePlaylists(tester);
      await _tap(tester, find.text('أضف لقائمة'));
      expect(find.textContaining('المقطع الجاري'), findsNothing);
      expect(find.text('السورة الحالية'), findsOneWidget);
    });
  });

  testWidgets('every snack bar with an action goes away by itself', (
    tester,
  ) async {
    final h = await pumpPlaylistsApp(
      tester,
      playlists: [_kursi],
      location: '/listen/playlists/a',
    );
    await _tap(tester, find.byTooltip('المزيد عن الملك'));
    await _tap(tester, find.text('إزالة').last);
    expect(find.text('تراجع'), findsOneWidget);
    expect(tester.widget<SnackBar>(find.byType(SnackBar)).persist, isFalse);
    await tester.pump(const Duration(seconds: 4));
    await settlePlaylists(tester);
    expect(find.byType(SnackBar), findsNothing);
    expect(h.repo.value.single.entries, hasLength(2));
  });

  group('the page of a playlist', () {
    testWidgets('rows: range, reciter and a menu; play and shuffle call the '
        'controller', (tester) async {
      final h = await pumpPlaylistsApp(
        tester,
        playlists: [_kursi],
        location: '/listen/playlists/a',
      );
      expect(find.text('البقرة ٢٥٥'), findsOneWidget);
      expect(find.text('البقرة ٢٥٥ ← آل عمران ٣'), findsOneWidget);
      expect(find.text('الملك'), findsOneWidget);
      expect(find.text('مشاري راشد العفاسي'), findsNWidgets(3));
      await _tap(tester, find.byKey(const ValueKey('playlist-play')));
      expect(h.state.queue.playlistId, 'a');
      expect(h.state.item!.entryId, 'a-e0');
      await _tap(tester, find.byKey(const ValueKey('playlist-shuffle')));
      expect(h.state.queue.playlistId, 'a');
      expect(h.state.item!.entryId, isNotNull);
    });

    testWidgets(
      'shuffle is a switch: on, off, and not offered for one passage',
      (tester) async {
        final two = testPlaylist('a', 'قائمة', [
          (const AyahRef(2, 255), const AyahRef(2, 255)),
          (const AyahRef(67, 1), const AyahRef(67, 2)),
        ]);
        final h = await pumpPlaylistsApp(
          tester,
          playlists: [two],
          location: '/listen/playlists/a',
        );
        final button = find.byKey(const ValueKey('playlist-shuffle'));
        Finder shown(IconData icon) =>
            find.descendant(of: button, matching: find.byIcon(icon));
        expect(shown(Icons.shuffle_rounded), findsOneWidget);
        expect(
          tester.getSemantics(button),
          isSemantics(hasToggledState: true, isToggled: false),
        );

        // On: it stays chosen, and nothing starts by itself.
        await _tap(tester, button);
        expect(shown(Icons.check_rounded), findsOneWidget);
        expect(
          tester.getSemantics(button),
          isSemantics(hasToggledState: true, isToggled: true),
        );
        expect(h.state.queue.isEmpty, isTrue);

        // Two passages shuffled can only come out the other way round.
        await _tap(tester, find.byKey(const ValueKey('playlist-play')));
        expect(h.state.item!.entryId, 'a-e1');

        // Off again while it plays: the same recording goes on.
        final loads = h.engine.setCalls.length;
        await _tap(tester, button);
        expect(shown(Icons.shuffle_rounded), findsOneWidget);
        expect(h.state.item!.entryId, 'a-e1');
        expect(h.state.queue.items.first.entryId, 'a-e0');
        expect(h.engine.setCalls, hasLength(loads));

        await h.container
            .read(playlistsProvider.notifier)
            .removeEntry('a', 'a-e1');
        await settlePlaylists(tester);
        expect(button, findsNothing);
        expect(find.byKey(const ValueKey('playlist-play')), findsOneWidget);
      },
    );

    testWidgets('a tap on a row plays from that entry', (tester) async {
      final h = await pumpPlaylistsApp(
        tester,
        playlists: [_kursi],
        location: '/listen/playlists/a',
      );
      await _tap(tester, find.text('الملك'));
      expect(h.state.item!.entryId, 'a-e2');
      expect(h.state.item!.surah, 67);
    });

    testWidgets('the playing entry is marked, even when started elsewhere', (
      tester,
    ) async {
      final h = await pumpPlaylistsApp(
        tester,
        playlists: [_kursi],
        location: '/listen/playlists/a',
      );
      expect(find.textContaining('يُشغَّل الآن'), findsNothing);
      await h.controller.playPlaylist('a', startEntry: 1);
      await settlePlaylists(tester);
      expect(find.textContaining('يُشغَّل الآن'), findsOneWidget);
      final tile = find.ancestor(
        of: find.textContaining('يُشغَّل الآن'),
        matching: find.byType(AppTileCard),
      );
      expect(
        find.descendant(
          of: tile,
          matching: find.text('البقرة ٢٥٥ ← آل عمران ٣'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('rename by the title', (tester) async {
      final h = await pumpPlaylistsApp(
        tester,
        playlists: [_kursi],
        location: '/listen/playlists/a',
      );
      await _tap(tester, find.byKey(const ValueKey('playlist-title')));
      await tester.enterText(find.byType(TextField).last, 'قائمة الفجر');
      await tester.pump();
      await _tap(tester, find.widgetWithText(FilledButton, 'حفظ'));
      expect(h.repo.value.single.name, 'قائمة الفجر');
      expect(find.text('قائمة الفجر'), findsWidgets);
    });

    testWidgets('delete asks first, then goes back', (tester) async {
      final h = await pumpPlaylistsApp(tester, playlists: [_kursi]);
      await _tap(tester, find.byKey(const ValueKey('playlist-tile-a')));
      await _tap(tester, find.byTooltip('المزيد عن قائمة الليل').first);
      await _tap(tester, find.text('حذف').last);
      expect(find.text('حذف «قائمة الليل»؟'), findsOneWidget);
      // No: nothing is deleted.
      await _tap(tester, find.widgetWithText(FilledButton, 'إلغاء'));
      expect(h.repo.value, hasLength(1));
      await _tap(tester, find.byTooltip('المزيد عن قائمة الليل').first);
      await _tap(tester, find.text('حذف').last);
      await _tap(tester, find.widgetWithText(TextButton, 'حذف'));
      expect(h.repo.value, isEmpty);
      expect(h.router.state.uri.path, '/');
      expect(find.text('لم تعد هذه القائمة موجودة'), findsNothing);
    });

    testWidgets('delete from a deep link lands on the Listen tab', (
      tester,
    ) async {
      final h = await pumpPlaylistsApp(
        tester,
        playlists: [_kursi],
        location: '/listen/playlists/a',
      );
      await _tap(tester, find.byTooltip('المزيد عن قائمة الليل'));
      await _tap(tester, find.text('حذف').last);
      await _tap(tester, find.widgetWithText(TextButton, 'حذف'));
      expect(h.repo.value, isEmpty);
      expect(h.router.state.uri.path, '/listen');
      expect(find.text('لم تعد هذه القائمة موجودة'), findsNothing);
    });

    testWidgets('remove an entry, and undo puts it back in its place', (
      tester,
    ) async {
      final h = await pumpPlaylistsApp(
        tester,
        playlists: [_kursi],
        location: '/listen/playlists/a',
      );
      await _tap(tester, find.byTooltip('المزيد عن البقرة ٢٥٥ ← آل عمران ٣'));
      await _tap(tester, find.text('إزالة').last);
      expect(h.repo.value.single.entries, hasLength(2));
      await tester.tap(find.text('تراجع'));
      await settlePlaylists(tester);
      final ids = h.repo.value.single.entries;
      expect(ids.map((e) => e.id).toList(), ['a-e0', 'a-e1', 'a-e2']);
      // One change for the removal and one for the undo.
      expect(h.repo.saves, hasLength(2));
    });

    testWidgets('change the reciter of an entry', (tester) async {
      final h = await pumpPlaylistsApp(
        tester,
        playlists: [_kursi],
        location: '/listen/playlists/a',
      );
      await _tap(tester, find.byTooltip('المزيد عن الملك'));
      await _tap(tester, find.text('تغيير القارئ').last);
      await _tap(tester, find.byKey(const ValueKey('sheikh-muaiqly')));
      expect(h.repo.value.single.entries.last.reciterId, 'muaiqly');
      expect(find.text('مشاري راشد العفاسي'), findsNWidgets(2));
    });

    testWidgets('reorder by dragging the handle', (tester) async {
      final h = await pumpPlaylistsApp(
        tester,
        playlists: [_kursi],
        location: '/listen/playlists/a',
      );
      final handle = find.byIcon(Icons.drag_handle_rounded).first;
      final gesture = await tester.startGesture(tester.getCenter(handle));
      await tester.pump(const Duration(milliseconds: 100));
      for (var i = 0; i < 7; i++) {
        await gesture.moveBy(const Offset(0, 20));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await gesture.up();
      await settlePlaylists(tester);
      expect(h.repo.value.single.entries.map((e) => e.id).toList(), [
        'a-e1',
        'a-e0',
        'a-e2',
      ]);
    });

    testWidgets('reorder by the move actions of a screen reader', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final h = await pumpPlaylistsApp(
        tester,
        playlists: [_kursi],
        location: '/listen/playlists/a',
      );
      final id = CustomSemanticsAction.getIdentifier(
        const CustomSemanticsAction(label: 'انقل لأسفل'),
      );
      // The first row's node: the one that offers the action and names it.
      SemanticsNode? node;
      void walk(SemanticsNode n) {
        final data = n.getSemanticsData();
        final actions = data.customSemanticsActionIds ?? const <int>[];
        if (node == null &&
            actions.contains(id) &&
            data.label.contains('البقرة ٢٥٥') &&
            !data.label.contains('آل عمران')) {
          node = n;
        }
        n.visitChildren((c) {
          walk(c);
          return true;
        });
      }

      var root = tester.getSemantics(find.byType(Scaffold).first);
      while (root.parent != null) {
        root = root.parent!;
      }
      walk(root);
      expect(node, isNotNull);
      node!.owner!.performAction(node!.id, SemanticsAction.customAction, id);
      await settlePlaylists(tester);
      expect(h.repo.value.single.entries.map((e) => e.id).toList(), [
        'a-e1',
        'a-e0',
        'a-e2',
      ]);
      handle.dispose();
    });

    testWidgets('an empty list: the empty state and the add button', (
      tester,
    ) async {
      await pumpPlaylistsApp(
        tester,
        playlists: [testPlaylist('e', 'فارغة', const [])],
        location: '/listen/playlists/e',
      );
      expect(find.text('لا مقاطع بعد'), findsOneWidget);
      expect(find.byKey(const ValueKey('playlist-play')), findsNothing);
      expect(
        find.byKey(const ValueKey('playlist-add-passage')),
        findsOneWidget,
      );
    });

    testWidgets('add a passage through the passage sheet', (tester) async {
      final h = await pumpPlaylistsApp(
        tester,
        playlists: [testPlaylist('e', 'فارغة', const [])],
        location: '/listen/playlists/e',
      );
      await _tap(tester, find.byKey(const ValueKey('playlist-add-passage')));
      await _tap(tester, find.byKey(const ValueKey('span-add')));
      expect(h.repo.value.single.entries.single.from, const AyahRef(1, 1));
      expect(find.text('أُضيف ✓ (١)'), findsOneWidget);
      await _tap(tester, find.byKey(const ValueKey('span-done')));
      expect(find.byKey(const ValueKey('playlist-play')), findsOneWidget);
    });

    testWidgets('an unknown list says so', (tester) async {
      await pumpPlaylistsApp(tester, location: '/listen/playlists/zzz');
      expect(find.text('لم تعد هذه القائمة موجودة'), findsOneWidget);
    });
  });

  group('failures are said, never thrown', () {
    testWidgets('a repository that fails says so on create and on move', (
      tester,
    ) async {
      final repo = _FlakyRepository([_kursi]);
      await pumpPlaylistsApp(
        tester,
        repository: repo,
        location: '/listen/playlists/a',
      );
      repo.failing = true;
      final handle = find.byIcon(Icons.drag_handle_rounded).first;
      final gesture = await tester.startGesture(tester.getCenter(handle));
      await tester.pump(const Duration(milliseconds: 100));
      for (var i = 0; i < 7; i++) {
        await gesture.moveBy(const Offset(0, 20));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await gesture.up();
      await settlePlaylists(tester);
      expect(find.text('تعذّر حفظ التغيير'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a repository that fails says so when adding', (tester) async {
      final repo = _FlakyRepository([_kursi]);
      await pumpPlaylistsApp(tester, repository: repo);
      repo.failing = true;
      await _tapListed(tester, find.byTooltip('تشغيل مقطع…'));
      await _tap(tester, find.byKey(const ValueKey('span-add')));
      await _tap(tester, find.byKey(const ValueKey('a')));
      expect(find.text('تعذّر حفظ التغيير'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a full list says «ممتلئة» when adding, and when creating', (
      tester,
    ) async {
      final full = testPlaylist('f', 'ممتلئة', [
        for (var i = 0; i < 500; i++)
          (const AyahRef(1, 1), const AyahRef(1, 2)),
      ]);
      await pumpPlaylistsApp(tester, playlists: [full]);
      await _tapListed(tester, find.byTooltip('تشغيل مقطع…'));
      await _tap(tester, find.byKey(const ValueKey('span-add')));
      await _tap(tester, find.byKey(const ValueKey('f')));
      expect(find.text('هذه القائمة ممتلئة'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a full set of playlists says so when creating', (
      tester,
    ) async {
      final many = [
        for (var i = 0; i < 100; i++) testPlaylist('p$i', 'ق$i', const []),
      ];
      await pumpPlaylistsApp(tester, playlists: many);
      await _tap(tester, find.byKey(const ValueKey('playlist-create')));
      await _tap(tester, find.widgetWithText(FilledButton, 'إنشاء'));
      expect(find.text('هذه القائمة ممتلئة'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('the playlists page', () {
    testWidgets('empty state and list with menus', (tester) async {
      await pumpPlaylistsApp(tester, location: '/listen/playlists');
      expect(find.text('اصنع قائمة بما تحب سماعه'), findsOneWidget);
    });

    testWidgets('rename from the menu', (tester) async {
      final h = await pumpPlaylistsApp(
        tester,
        playlists: [_kursi],
        location: '/listen/playlists',
      );
      await _tap(tester, find.byTooltip('المزيد عن قائمة الليل'));
      await _tap(tester, find.text('تغيير الاسم').last);
      await tester.enterText(find.byType(TextField).last, 'جديدة');
      await tester.pump();
      await _tap(tester, find.widgetWithText(FilledButton, 'حفظ'));
      expect(h.repo.value.single.name, 'جديدة');
    });
  });

  group('layouts', () {
    for (final (name, size, scale, dark, locale) in [
      ('compact', const Size(390, 844), 1.0, false, const Locale('ar')),
      ('medium', const Size(700, 900), 1.0, false, const Locale('ar')),
      ('expanded', const Size(1200, 900), 1.0, false, const Locale('ar')),
      ('2.0 text', const Size(390, 844), 2.0, false, const Locale('ar')),
      ('english dark', const Size(390, 844), 1.0, true, const Locale('en')),
    ]) {
      for (final location in [
        '/',
        '/listen/playlists',
        '/listen/playlists/a',
      ]) {
        testWidgets('$name $location fits and targets are 48 dp', (
          tester,
        ) async {
          await pumpPlaylistsApp(
            tester,
            playlists: [_kursi],
            location: location,
            size: size,
            textScale: scale,
            locale: locale,
            theme: dark ? AppTheme.dark : AppTheme.light,
          );
          expect(tester.takeException(), isNull);
          for (final element
              in find
                  .byWidgetPredicate(
                    (w) => w is IconButton || w is ButtonStyleButton,
                  )
                  .evaluate()) {
            final box = element.renderObject! as RenderBox;
            expect(box.size.height, greaterThanOrEqualTo(AppTokens.minTarget));
            expect(box.size.width, greaterThanOrEqualTo(AppTokens.minTarget));
          }
          await tester.fling(
            find.byType(Scrollable).first,
            const Offset(0, -1500),
            3000,
          );
          await settlePlaylists(tester);
          expect(tester.takeException(), isNull);
        });
      }
    }

    testWidgets('english: words and arrow', (tester) async {
      await pumpPlaylistsApp(
        tester,
        playlists: [_kursi],
        location: '/listen/playlists/a',
        locale: const Locale('en'),
        size: const Size(390, 1600),
      );
      expect(find.text('Playlist'), findsNothing);
      expect(find.text('Play'), findsOneWidget);
      expect(find.text('Shuffle'), findsOneWidget);
      expect(find.textContaining('→'), findsOneWidget);
      expect(find.text('Mishary Alafasy'), findsNWidgets(3));
    });
  });

  group('from the reader', () {
    testWidgets('an edition ayah is saved as its Hafs ayahs (Warsh)', (
      tester,
    ) async {
      // Warsh's 2:5 is Hafs's 2:5 and 2:6.
      final map = ClipMap({
        const AyahRef(2, 5): [const AyahRef(2, 5), const AyahRef(2, 6)],
      });
      late BuildContext context;
      final h = await pumpPlaylistsApp(
        tester,
        playlists: [_kursi],
        edition: MushafEditions.warsh,
        clipMap: map,
        overrides: [
          quranTextSourceProvider.overrideWithValue(FakeQuranTextSource()),
        ],
        home: Scaffold(
          body: Builder(
            builder: (c) {
              context = c;
              return const SizedBox();
            },
          ),
        ),
      );
      final text = await tester.runAsync(
        () => h.container.read(quranTextProvider.future),
      ) as QuranText;
      showAyahActions(
        context,
        HafsAyahTexts(text, fontFamily: 'KfgqpcHafs'),
        const AyahRef(2, 5),
      );
      await settlePlaylists(tester);
      await _tap(tester, find.text('أضف إلى قائمة'));
      await _tap(tester, find.byKey(const ValueKey('a')));
      final added = h.repo.value.single.entries.last;
      expect(added.from, const AyahRef(2, 5));
      expect(added.to, const AyahRef(2, 6));
    });
  });
}
