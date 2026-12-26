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
