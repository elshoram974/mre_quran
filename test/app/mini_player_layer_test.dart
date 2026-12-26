import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/app/shell/mini_player_layer.dart';
import 'package:mre_quran/features/quran_index/domain/quran_metadata.dart';
import 'package:mre_quran/features/recitation/application/recitation_providers.dart';
import 'package:mre_quran/features/recitation/presentation/mini_player.dart';

import '../helpers/fake_heard_audio.dart';
import '../helpers/recitation_bar_app.dart';

void main() {
  testWidgets('the mini player hides while the keyboard is open', (
    tester,
  ) async {
    final h = await pumpRecitationBar(
      tester,
      body: (_) => const MiniPlayerLayer(enabled: true, child: SizedBox()),
    );
    unawaited(h.controller.playFromAyah(const AyahRef(1, 1)));
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 20));
    }
    expect(find.byType(MiniPlayer), findsOneWidget);

    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    addTearDown(tester.view.resetViewInsets);
    await tester.pump();
    expect(find.byType(MiniPlayer), findsNothing);

    tester.view.resetViewInsets();
    await tester.pump();
    // It slides back in.
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(MiniPlayer), findsOneWidget);
  });

  testWidgets('a phone with little room left says what is heard is not kept', (
    tester,
  ) async {
    final h = await pumpRecitationBar(
      tester,
      body: (_) => const MiniPlayerLayer(enabled: true, child: SizedBox()),
      overrides: [
        heardAudioProvider.overrideWithValue(FakeHeardAudio(free: 1024)),
      ],
    );
    unawaited(h.controller.playFromAyah(const AyahRef(1, 1)));
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.textContaining('مساحة الهاتف قليلة'), findsOneWidget);
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
  });
}
