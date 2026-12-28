import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/features/quran_index/domain/quran_metadata.dart';
import 'package:mre_quran/features/quran_text/domain/ayah_range.dart';

import '../../helpers/ayah_video_app.dart';

void main() {
  testWidgets('it plays from the first ayah while the rest come', (
    tester,
  ) async {
    final gates = <int, Completer<void>>{};
    final app = await pumpAyahVideo(
      tester,
      range: const AyahRange(AyahRef(112, 1), AyahRef(112, 3)),
      arrives: (ayah) => (gates[ayah] ??= Completer<void>()).future,
    );
    final loading = find.byKey(const ValueKey('videoLoading'));
    final play = find.byKey(const ValueKey('videoPlay'));
    final share = find.byKey(const ValueKey('videoShare'));
    bool shareable() => tester.widget<FilledButton>(share).onPressed != null;
    // Nothing yet: the sign is over the video.
    await app.until(() => loading.evaluate().isNotEmpty);
    expect(play, findsNothing);

    gates[1]!.complete();
    await app.until(() => play.evaluate().isNotEmpty);
    expect(app.sound.parts, hasLength(1));
    expect(app.sound.more, isTrue);
    expect(shareable(), isFalse);
    expect(loading, findsNothing);
    // Heard to the end of what has come, it says it is waiting.
    await tester.tap(play);
    app.sound.positionMs = 100000;
    await app.until(() => loading.evaluate().isNotEmpty);
    expect(find.textContaining('٣٣'), findsOneWidget);

    final loads = app.sound.loads;
    gates[2]!.complete();
    gates[3]!.complete();
    await app.until(() => !app.sound.more);
    app.sound.positionMs = 100;
    await app.settle();
    // The same playing goes on, with the rest added to it.
    expect(app.sound.parts, hasLength(3));
    expect(app.sound.loads, loads);
    expect(app.sound.playing, isTrue);
    expect(shareable(), isTrue);
    expect(loading, findsNothing);
    await app.sound.pause();
    await app.settle();
  });

  testWidgets('play plays, and jumps either way by the step of the player', (
    tester,
  ) async {
    final app = await pumpAyahVideo(tester);
    final play = find.byKey(const ValueKey('videoPlay'));
    await app.until(() => play.evaluate().isNotEmpty);
    // Past the moment a player nobody listened to would be let go.
    await app.settle(20);
    await tester.tap(play);
    await app.settle(4);
    expect(app.sound.disposed, isFalse);
    expect(app.sound.playing, isTrue);
    expect(find.byIcon(Icons.pause_rounded), findsOneWidget);
    final total = app.sound.parts.fold(0, (a, p) => a + p.endMs - p.startMs);
    app.sound.positionMs = 1000;
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byKey(const ValueKey('videoForward')));
    expect(app.sound.positionMs, total < 11000 ? total : 11000);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byKey(const ValueKey('videoBack')));
    expect(app.sound.positionMs, total < 11000 ? 0 : 1000);
    await tester.tap(play);
    await app.settle(4);
    expect(app.sound.playing, isFalse);
  });
}
