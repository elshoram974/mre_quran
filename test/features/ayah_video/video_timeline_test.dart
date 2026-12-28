import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/ayah_video/domain/video_schedule.dart';
import 'package:mre_quran/features/ayah_video/domain/own_clip.dart';
import 'package:mre_quran/features/ayah_video/data/word_timing_checksums.dart';
import 'package:mre_quran/features/ayah_video/data/word_timing_table.dart';
import 'package:mre_quran/features/ayah_video/domain/ayah_words.dart';
import 'package:mre_quran/features/ayah_video/domain/video_screens.dart';
import 'package:mre_quran/features/ayah_video/domain/video_timeline.dart';
import 'package:mre_quran/features/ayah_video/domain/word_times.dart';
import 'package:mre_quran/features/quran_index/data/quran_metadata_parser.dart';
import 'package:mre_quran/features/quran_index/domain/quran_metadata.dart';

import '../../helpers/fake_quran_text_source.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ayahWords', () {
    test('a sign that stands alone goes with a word', () {
      expect(ayahWords('۞ وَقَالَ نَعَمۡ ۩', mark: 'ﰀ'), [
        '۞ وَقَالَ',
        'نَعَمۡ ۩\u00A0ﰀ',
      ]);
    });
  });

  test('every ayah timed has a time for each word as it is written', () async {
    final metadata = QuranMetadataParser.parse(
      File('assets/quran/quran-data.xml').readAsStringSync(),
    );
    final text = await FakeQuranTextSource().load([
      for (final surah in metadata.surahs) surah.ayahCount,
    ]);
    final words = [for (final ayah in text.mushaf) ayahWords(ayah)];
    var off = 0.0;
    var timed = 0;
    for (final reciter in wordTimingSha256.keys) {
      final table = (await readWordTimings(reciter))!;
      var known = 0;
      var i = 0;
      for (final surah in metadata.surahs) {
        for (var ayah = 1; ayah <= surah.ayahCount; ayah++, i++) {
          final times = table.ayah(surah.number, ayah);
          if (times == null) continue;
          known++;
          expect(times.starts.length, words[i].length);
          expect(times.end, greaterThan(times.starts.last));
          if (reciter != 'alafasy') continue;
          final guess = WordTimes.estimated(words[i], to: times.end + 400);
          for (final (w, start) in times.starts.indexed) {
            off += (guess.starts[w] - start).abs();
            timed++;
          }
        }
      }
      expect(known, greaterThan(6100), reason: reciter);
    }
    // How far a guess is from what was measured, on average.
    printOnFailure('${off / timed} ms');
    expect(off / timed, lessThan(1000));
  });

  group('VideoScreens', () {
    List<List<String>> laid(
      String text, {
      double width = 12,
      Set<int> ayahs = const {},
    }) {
      final words = text.split(' ');
      final screens = VideoScreens(
        words: words,
        widths: [for (final word in words) word.length.toDouble()],
        space: 1,
        width: width,
        ayahStarts: ayahs,
      ).screens;
      return [
        for (final screen in screens)
          [for (final l in screen) words.sublist(l.from, l.to).join(' ')],
      ];
    }

    test('a short ayah is one line', () {
      expect(laid('abc de'), [
        ['abc de'],
      ]);
    });

    test('lines are even, not full then short', () {
      expect(laid('aaaa bbbb cccc dddd', width: 15), [
        ['aaaa bbbb', 'cccc dddd'],
      ]);
    });

    test('never more than three lines, and every word once', () {
      final random = math.Random(7);
      for (var n = 1; n < 90; n++) {
        final words = [
          for (var i = 0; i < n; i++) 'x' * (1 + random.nextInt(9)),
        ];
        final screens = laid(words.join(' '));
        expect(screens.every((s) => s.length <= 3), isTrue);
        expect(screens.expand((s) => s).every((l) => l.length <= 12), isTrue);
        expect(screens.expand((s) => s).join(' '), words.join(' '));
      }
    });

    test('the screen changes at a stop', () {
      final screens = laid('aaaaaaaaaa bbbbbbbbbb\u06DA cccccccccc dddddddddd');
      expect(screens.first.last, endsWith('\u06DA'));
      expect(screens, hasLength(2));
    });

    test('a word wider than a line has it to itself', () {
      expect(laid('a ${'b' * 20} c'), [
        ['a', 'b' * 20, 'c'],
      ]);
    });
  });

  group('VideoTimeline', () {
    RecitedAyah ayah(int number, List<VoicePart> parts, WordTimes times) => (
      ref: AyahRef(1, number),
      words: [for (final (i, _) in times.starts.indexed) '$number.$i'],
      parts: parts,
      times: times,
    );
    final first = ayah(1, const [
      (path: 'a', startMs: 0, endMs: 5000),
    ], const WordTimes([200, 1000, 2000], 3000));
    final second = ayah(2, const [
      (path: 'b', startMs: 500, endMs: 1500),
      (path: 'c', startMs: 0, endMs: 2000),
    ], const WordTimes([100, 1200], 2900));

    test('one ayah after another, without the silence at the end', () {
      final line = VideoTimeline.of([first, second]);
      expect(line.starts, [200, 1000, 2000, 3800, 4900]);
      expect(line.totalMs, 6700);
      expect(line.ayahStarts, {0, 3});
      expect(line.parts, const [
        (path: 'a', startMs: 0, endMs: 3700),
        (path: 'b', startMs: 500, endMs: 1500),
        (path: 'c', startMs: 0, endMs: 2000),
      ]);
    });

    test('cut to some of the words', () {
      final line = VideoTimeline.of([first, second], firstWord: 1, lastWord: 0);
      expect(line.words, ['1.1', '1.2', '2.0']);
      expect(line.starts, [60, 1060, 2860]);
      expect(line.parts, const [
        (path: 'a', startMs: 940, endMs: 3700),
        (path: 'b', startMs: 500, endMs: 1500),
        (path: 'c', startMs: 0, endMs: 140),
      ]);
      expect(line.totalMs, 2760 + 1140);
    });
  });

  test('a film gone faster is over sooner, and keeps its speed', () {
    const film = OwnClip.film('b.mp4', lengthMs: 8000);
    final fast = film.sped(2);
    expect(fast.ms, 4000);
    expect(film.sped(0.5).ms, 16000);
    expect(OwnClip.fromJson(fast.toJson()), fast);
    expect(OwnClip.fromJson({...fast.toJson(), 'speed': 7})!.speed, 1);
    expect(const OwnClip.picture('a.jpg').sped(2).speed, 1);
  });

  test('a clip is cut in two where the line stands', () {
    const film = OwnClip.film('b.mp4', lengthMs: 8000, speed: 2);
    const picture = OwnClip.picture('a.jpg', ms: 5000);
    final cut = splitClipAt([picture, film], 7000, 30000)!;
    expect(cut.length, 3);
    expect((cut[1].startMs, cut[1].endMs), (0, 4000));
    expect((cut[2].startMs, cut[2].endMs), (4000, 8000));
    expect(cut[1].ms + cut[2].ms, film.ms);
    // Its second turn, two seconds into the picture.
    expect(splitClipAt([picture, film], 11000, 30000)!.length, 3);
    expect(splitClipAt([picture, film], 5200, 30000), isNull);
    final one = splitClipAt([picture], 9000, 30000)!;
    expect(one.map((c) => c.ms), [9000, 21000]);
    expect(splitClipAt(const [], 100, 30000), isNull);
  });
}
