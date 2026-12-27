import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/ayah_video/data/background_store.dart';
import 'package:mre_quran/features/ayah_video/data/made_videos_store.dart';
import 'package:mre_quran/features/ayah_video/domain/ayah_video.dart';
import 'package:mre_quran/features/ayah_video/domain/own_clip.dart';
import 'package:mre_quran/features/ayah_video/domain/video_background.dart';
import 'package:mre_quran/features/quran_index/domain/quran_metadata.dart';
import 'package:mre_quran/features/quran_text/domain/ayah_range.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory home;
  setUp(() => home = Directory.systemTemp.createTempSync('ayah_video'));
  tearDown(() => home.deleteSync(recursive: true));

  final film = Uint8List.fromList([1, 2, 3, 4]);
  final far = VideoBackground(
    id: 'far',
    section: VideoSection.sea,
    path: 'backgrounds/sea/far.mp4',
    bytes: 4,
    sha256: sha256.convert(film).toString(),
    shipped: false,
  );
  const near = VideoBackground(
    id: 'clouds',
    section: VideoSection.sky,
    path: 'backgrounds/sky/clouds.mp4',
    bytes: 111820,
    sha256: '0123456789abcdef',
    shipped: true,
  );

  BackgroundStore store(BackgroundFetch fetch) =>
      BackgroundStore(directory: () async => home, fetch: fetch);

  test('a background is fetched once, and deleted', () async {
    var asked = 0;
    final backgrounds = store((_, progress) async {
      asked++;
      progress(2);
      return film;
    });
    expect(await backgrounds.saved(far), isNull);
    final told = <double>[];
    await backgrounds.get(far, onProgress: told.add);
    await backgrounds.get(far);
    expect(asked, 1);
    expect(told, [.5]);
    expect(await backgrounds.downloadedBytes([far, near]), 4);
    expect(await backgrounds.downloadedIds([far, near]), {'far'});
    await backgrounds.delete(far);
    expect(await backgrounds.saved(far), isNull);
  });

  test('the second address stands in, and a wrong file is not kept', () async {
    final asked = <String>[];
    final backgrounds = store((url, _) async {
      asked.add(url.host);
      if (asked.length == 1) throw const SocketException('down');
      return film;
    });
    await backgrounds.get(far);
    expect(asked, hasLength(2));

    final wrong = store((_, _) async => Uint8List(4));
    await backgrounds.delete(far);
    await expectLater(wrong.get(far), throwsA(isA<BackgroundUnavailable>()));
    expect(await wrong.saved(far), isNull);
  });

  test('one the app ships needs no network and is not counted', () async {
    final backgrounds = store((_, _) => fail('asked the network'));
    expect(await (await backgrounds.saved(near))!.length(), 111820);
    expect(await backgrounds.downloadedBytes([far, near]), 0);
  });

  group('made videos', () {
    late MadeVideosStore videos;
    setUp(() => videos = MadeVideosStore(directory: () async => home));

    const design = AyahVideoDesign(
      editionId: 'hafs',
      range: AyahRange(AyahRef(13, 12), AyahRef(13, 13)),
      reciterId: 'minshawi',
      scene: OfferedScene('lightning'),
      lastWord: 3,
      ownText: 'محمد',
    );

    Future<String> make(AyahVideoDesign design, DateTime at) async {
      final draft = await videos.draftPath();
      File(draft).writeAsBytesSync(List.filled(100, 1));
      final video = await videos.keep(
        draft,
        design: design,
        still: Uint8List(20),
        length: const Duration(seconds: 12),
        at: at,
      );
      return video.id;
    }

    test('kept with their design, the newest first, and deleted', () async {
      final first = await make(design, DateTime(2026, 12, 1));
      final second = await make(
        design.copyWith(reciterId: 'alafasy'),
        DateTime(2026, 12, 2),
      );
      var all = await videos.all();
      expect([for (final v in all) v.id], [second, first]);
      expect(all.last.design, design);
      expect(all.last.length, const Duration(seconds: 12));
      expect(all.last.bytes, greaterThan(120));
      expect(File(all.last.path).existsSync(), isTrue);
      await videos.delete(second);
      all = await videos.all();
      expect(all.single.id, first);
    });

    test('a video never finished is not one', () async {
      File(await videos.draftPath()).writeAsBytesSync([1]);
      expect(await videos.all(), isEmpty);
    });

    test('a picture of the person is kept with the video', () async {
      final own = File('${home.path}/mine.jpg')..writeAsBytesSync([9, 9]);
      final film = File('${home.path}/mine.mp4')..writeAsBytesSync([7]);
      await make(
        design.copyWith(
          scene: OwnScene([
            OwnClip.picture(own.path),
            OwnClip.film(film.path, lengthMs: 9000, startMs: 1000),
            OwnClip.film(film.path, lengthMs: 9000, endMs: 4000),
          ]),
        ),
        DateTime(2026, 12, 3),
      );
      own.deleteSync();
      final scene = (await videos.all()).single.design.scene as OwnScene;
      final [picture, first, second] = scene.clips;
      expect(File(picture.path).readAsBytesSync(), [9, 9]);
      expect(picture.isImage, isTrue);
      // The film cut twice is one file, each cut kept.
      expect(first.path, second.path);
      expect((first.startMs, first.endMs), (1000, 9000));
      expect((second.startMs, second.endMs), (0, 4000));
    });
  });
}
