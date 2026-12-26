import 'dart:isolate';

import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/recitation/data/ayah_clip_url.dart';
import 'package:mre_quran/features/recitation/data/duration_table.dart';
import 'package:mre_quran/features/recitation/data/heard_audio.dart';
import 'package:mre_quran/features/recitation/data/heard_surahs.dart';
import 'package:mre_quran/features/recitation/data/reciters_catalogue.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final reciters = [
    for (final reciter in RecitersCatalogue.all)
      if (reciter.isSurahRecording) reciter,
  ];

  HeardRecording kept(Uri url) => (
    url: url,
    bytes: 1 << 20,
    complete: false,
    lastUsed: DateTime(2026),
    ranges: [(start: 0, end: 1 << 20)],
    length: null,
  );

  Future<HeardJob> job(List<HeardRecording> recordings) => heardJob(
    recordings: recordings,
    reciters: reciters,
    durationsOf: readDurationTable,
  );

  test('every reciter heard, worked out in another isolate', () async {
    final asked = await job([
      for (final reciter in reciters)
        for (var surah = 1; surah <= 114; surah++)
          kept(surahRecordingUri(reciter, surah)),
    ]);
    final there = await Isolate.run(heardSurahsWork(asked));
    expect(there.failed, isEmpty);
    expect(there.surahs, hasLength(reciters.length * 114));
    expect(
      [for (final row in there.surahs) (row.reciterId, row.surah)],
      [
        for (final row in heardSurahsOf(asked).surahs)
          (row.reciterId, row.surah),
      ],
    );
  });

  test('a surah with its own bit rate is timed by it', () async {
    final husary = RecitersCatalogue.byId('qalon-husary')!;
    // 224 kbps for this surah, where the others are 128.
    final rate = husary.kbpsOf(39);
    expect(rate, isNot(husary.kbps));
    final minute = rate * 125 * 60;
    final out = heardSurahsOf(
      await job([
        (
          url: surahRecordingUri(husary, 39),
          bytes: minute,
          complete: false,
          lastUsed: DateTime(2026),
          ranges: [(start: 0, end: minute)],
          length: null,
        ),
      ]),
    );
    final part = out.surahs.single.parts.single;
    expect(part.to.inSeconds, closeTo(60, 2));
  });

  test(
    'a surah the app hosts is listed when it is all that was heard',
    () async {
      var hosted = 0;
      for (final reciter in reciters) {
        for (final surah in reciter.recording!.hosted.keys) {
          final out = heardSurahsOf(
            await job([kept(surahRecordingUri(reciter, surah))]),
          );
          expect(
            [for (final row in out.surahs) (row.reciterId, row.surah)],
            [(reciter.id, surah)],
            reason: '${reciter.id} $surah',
          );
          hosted++;
        }
      }
      expect(hosted, isPositive);
    },
  );

  test('a file kept from the second address is listed', () async {
    final mirrored = [
      for (final reciter in reciters)
        if (surahMirrorUri(surahRecordingUri(reciter, 1)) != null) reciter,
    ];
    expect(mirrored, isNotEmpty);
    final out = heardSurahsOf(
      await job([
        for (final reciter in mirrored)
          kept(surahMirrorUri(surahRecordingUri(reciter, 2))!),
      ]),
    );
    expect(
      {for (final row in out.surahs) row.reciterId},
      {for (final reciter in mirrored) reciter.id},
    );
  });
}
