import 'dart:convert';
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
    sha256: '1bf5ccd8c4683d137ef3907268643551a38fc57b11788fe1ec1f8b6b1e06bd00',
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

  group('two films under one name (D-298)', () {
    // The lists as the installed apps carry them: two names twice.
    List<VideoBackground> old() {
      final rows = jsonDecode(
        File('assets/ayah_video/backgrounds.json')
            .readAsStringSync()
            .replaceAll('"majesty_', '"'),
      ) as List<Object?>;
      return [
        for (final row in rows.cast<Map<String, Object?>>())
          // They said the app carries both films named cloud_sea.
          ?VideoBackground.fromJson({
            ...row,
            if (row['id'] == 'cloud_sea') 'shipped': true,
          }),
      ];
    }

    List<VideoBackground> current() => [
      for (final row in jsonDecode(
        File('assets/ayah_video/backgrounds.json').readAsStringSync(),
      ) as List<Object?>)
        ?VideoBackground.fromJson(row! as Map<String, Object?>),
    ];

    for (final (name, list) in [('installed', old), ('new', current)]) {
      test('the $name list names each film once, with its still', () {
        final all = list();
        expect({for (final b in all) b.id}, hasLength(all.length));
        for (final background in all) {
          expect(
            File('assets/ayah_video/stills/${background.id}.webp').existsSync(),
            isTrue,
            reason: background.id,
          );
          if (!background.shipped) continue;
          final loop = File('assets/ayah_video/loops/${background.id}.mp4');
          expect(
            sha256.convert(loop.readAsBytesSync()).toString(),
            background.sha256,
            reason: background.id,
          );
        }
        final renamed = all.firstWhere((b) => b.id == 'majesty_cloud_peaks');
        expect(renamed.section, VideoSection.majesty);
        expect(
          VideoBackground.posterPath(renamed.id),
          'backgrounds/majesty/cloud_peaks.jpg',
        );
        expect(VideoBackground.posterPath('cloud_peaks'), isNull);
      });
    }

    test('what was downloaded under the old name is still that film, and '
        'only that one', () async {
      final all = current();
      final majesty = all.firstWhere((b) => b.id == 'majesty_cloud_peaks');
      final folder = Directory('${home.path}/ayah_video_backgrounds')
        ..createSync();
      final kept = File(
        '${folder.path}/cloud_peaks-${majesty.sha256.substring(0, 12)}.mp4',
      )..writeAsBytesSync(Uint8List(majesty.bytes));
      final backgrounds = store((_, _) => fail('asked the network'));
      expect(await backgrounds.downloadedIds(all), {'majesty_cloud_peaks'});
      expect((await backgrounds.saved(majesty))!.path, kept.path);
    });

    test('the film kept under another\'s name is thrown away', () async {
      final all = current();
      final majesty = all.firstWhere((b) => b.id == 'majesty_cloud_sea');
      final sky = all.firstWhere((b) => b.id == 'cloud_sea');
      final folder = Directory('${home.path}/ayah_video_backgrounds')
        ..createSync();
      // What installed apps made: the carried loop, named as the majesty film.
      final wrong = File(
        '${folder.path}/cloud_sea-${majesty.sha256.substring(0, 12)}.mp4',
      )..writeAsBytesSync(Uint8List(sky.bytes));
      final backgrounds = store(
        (_, _) async => throw const SocketException(''),
      );
      expect(await backgrounds.saved(majesty), isNull);
      expect(await backgrounds.downloadedBytes(all), 0);
      expect(wrong.existsSync(), isFalse);
    });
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
