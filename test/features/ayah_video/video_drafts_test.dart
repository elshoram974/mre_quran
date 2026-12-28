import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mre_quran/features/ayah_video/data/made_videos_store.dart';
import 'package:mre_quran/features/ayah_video/domain/ayah_video.dart';
import 'package:mre_quran/features/quran_index/domain/quran_metadata.dart';
import 'package:mre_quran/features/quran_text/domain/ayah_range.dart';

import '../../helpers/ayah_video_app.dart';

void main() {
  const design = AyahVideoDesign(
    editionId: 'hafs',
    range: AyahRange.single(AyahRef(1, 1)),
    reciterId: 'r',
    scene: OfferedScene('a'),
  );

  test('a draft is no made video, and the oldest give way', () async {
    final folder = Directory.systemTemp.createTempSync('drafts');
    addTearDown(() => folder.deleteSync(recursive: true));
    final store = MadeVideosStore(directory: () async => folder);
    for (var i = 0; i <= MadeVideosStore.mostDrafts; i++) {
      await store.saveDraft(
        'draft-$i',
        design: design,
        at: DateTime(2026, 1, 1 + i),
      );
    }
    final drafts = await store.drafts();
    expect(drafts, hasLength(MadeVideosStore.mostDrafts));
    expect(drafts.first.id, 'draft-${MadeVideosStore.mostDrafts}');
    expect(drafts.last.id, 'draft-1');
    expect(drafts.first.design, design);
    expect(await store.all(), isEmpty);
  });

  testWidgets('a change is kept as a draft without making a video', (
    tester,
  ) async {
    final folder = Directory.systemTemp.createTempSync('drafts');
    addTearDown(() => folder.deleteSync(recursive: true));
    final app = await pumpAyahVideo(tester, folder: folder);
    final store = MadeVideosStore(directory: () async => folder);
    Future<int> drafts() async => (await tester.runAsync(store.drafts))!.length;
    await app.until(
      () => find.byKey(const ValueKey('videoPlay')).evaluate().isNotEmpty,
    );
    expect(await drafts(), 0);
    await app.openAyahs();
    await tester.tap(find.widgetWithIcon(IconButton, Icons.add).first);
    await app.settle(4);
    await tester.pump(const Duration(seconds: 1));
    await app.settle(40);
    expect(await drafts(), 1);
    expect(find.byKey(const ValueKey('videoShare')), findsOneWidget);
  });
}
