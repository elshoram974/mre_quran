import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/ayah_video/application/video_voice.dart';
import 'package:mre_quran/features/ayah_video/data/word_timing_table.dart';
import 'package:mre_quran/features/quran_index/domain/quran_metadata.dart';
import 'package:mre_quran/features/recitation/data/ayah_audio_fetcher.dart';
import 'package:mre_quran/features/recitation/data/duration_table.dart';
import 'package:mre_quran/features/recitation/data/reciters_catalogue.dart';
import 'package:mre_quran/features/recitation/domain/clip_map.dart';
import 'package:mre_quran/features/recitation/domain/recitation_item.dart';
import 'package:mre_quran/features/recitation/domain/voice_units.dart';

import '../../helpers/fake_ayah_audio_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FakeAyahAudioStore store;
  setUp(() => store = FakeAyahAudioStore());

  Future<VideoVoice> voice(
    String id, {
    RecitationItem? Function(RecitationItem item)? own,
    int measured = 4000,
  }) async {
    final reciter = RecitersCatalogue.byId(id)!;
    return VideoVoice(
      reciter: reciter,
      store: store,
      map: ClipMap.identity,
      units: VoiceUnits.identity,
      clipOf: (_) async => (
        start: const Duration(seconds: 10),
        end: const Duration(seconds: 14),
      ),
      ayahItemOf: (item) async => own == null ? item : own(item),
      lengths: await readDurationTable(reciter),
      timings: await readWordTimings(id),
      measure: (_) async => Duration(milliseconds: measured),
    );
  }

  List<String> words(int count) => [for (var i = 0; i < count; i++) 'كلمة'];

  test('a timed ayah: its own file whole, and the measured words', () async {
    final said = await (await voice('minshawi'))
        .recite(const AyahRef(13, 12), words(9));
    expect(store.saves, ['minshawi/13/12']);
    expect(said.parts.single.path, '/saved/minshawi/13/12.mp3');
    expect(said.parts.single.startMs, 0);
    expect(said.parts.single.endMs, closeTo(11580, 30));
    expect(said.times.starts.first, 600);
    expect(said.times.starts, hasLength(9));
  });

  test('words that do not match the timing are timed by a guess', () async {
    final said = await (await voice('minshawi'))
        .recite(const AyahRef(13, 12), words(8));
    expect(said.times.starts, hasLength(8));
    expect(said.times.end, lessThan(said.parts.single.endMs));
  });

  test('a stretch of another ayah is left out', () async {
    final said = await (await voice('minshawi-teacher'))
        .recite(const AyahRef(2, 255), words(50));
    expect(said.parts, hasLength(2));
    expect(said.parts[0].endMs, 9600);
    expect(said.parts[1].startMs, 15400);
  });

  test('a surah saved whole is cut to the ayah', () async {
    final id = RecitersCatalogue.all
        .firstWhere((r) => r.isSurahRecording && r.hasAyahClips)
        .id;
    store.saved.add('$id/2/0');
    final said = await (await voice(id)).recite(const AyahRef(2, 5), words(4));
    expect(store.saves, isEmpty);
    expect(said.parts, [
      (path: '/saved/$id/2/0.mp3', startMs: 10000, endMs: 14000),
    ]);
  });

  test('a surah not saved is not fetched for one ayah', () async {
    final id = RecitersCatalogue.all
        .firstWhere((r) => r.isSurahRecording && r.hasAyahClips)
        .id;
    final said = await (await voice(id)).recite(const AyahRef(2, 5), words(4));
    expect(store.saves, ['$id/2/5']);
    expect(said.parts.single.path, '/saved/$id/2/5.mp3');
  });

  test('a reciter with whole surahs only: the surah is fetched', () async {
    final id = RecitersCatalogue.all
        .firstWhere((r) => r.isSurahRecording && !r.hasAyahClips)
        .id;
    final said = await (await voice(id)).recite(const AyahRef(2, 5), words(4));
    expect(store.saves, ['$id/2/0']);
    expect(said.parts.single.startMs, 10000);
  });

  test('a recording that cannot be had says so', () async {
    store.failure = AyahAudioFailure.network;
    expect(
      (await voice('minshawi')).recite(const AyahRef(1, 2), words(4)),
      throwsA(isA<AyahAudioException>()),
    );
  });
}
