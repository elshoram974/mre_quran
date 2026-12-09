import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/quran_index/domain/quran_metadata.dart';
import 'package:mre_quran/features/recitation/data/reciters_catalogue.dart';
import 'package:mre_quran/features/recitation/domain/last_played.dart';
import 'package:mre_quran/features/recitation/domain/recitation_item.dart';

void main() {
  final reciter = RecitersCatalogue.byId('alafasy')!;
  int count(int surah) => surah == 1 ? 7 : 10;

  test('a whole-surah queue is recorded as a surah', () {
    final queue = RecitationQueue.forSurah(
      reciter,
      2,
      count,
      continueIntoNext: true,
    );
    final record = LastPlayed.ofQueue(
      queue,
      queue.items[2],
      const Duration(seconds: 4),
    )!;
    expect(record.kind, LastPlayedKind.surah);
    expect(record.surah, 2);
    expect(record.ayah, 3);
    expect(record.endAyah, isNull);
    expect(record.positionMs, 4000);
    expect(record.reciterId, 'alafasy');
  });

  test('a single ayah is a range that ends where it began', () {
    final queue = RecitationQueue.forAyah(reciter, const AyahRef(2, 255));
    final record = LastPlayed.ofQueue(queue, queue.items.first, Duration.zero)!;
    expect(record.kind, LastPlayedKind.ayahRange);
    expect(record.ayah, 255);
    expect(record.endAyah, 255);
  });

  test('from an ayah to the end goes on into the next surah', () {
    final queue = RecitationQueue.fromAyah(
      reciter,
      const AyahRef(3, 4),
      count,
      continueIntoNext: true,
    );
    final record = LastPlayed.ofQueue(queue, queue.items[2], Duration.zero)!;
    expect(record.kind, LastPlayedKind.ayahRange);
    expect(record.endAyah, isNull);
    final rebuilt = record.queue(reciter, count, surahCount: 114)!;
    expect(rebuilt.items.first.ayah, 6);
    expect(rebuilt.continuesToNextSurah, isTrue);
  });

  test('resuming a surah starts at the recording that was heard', () {
    final queue = RecitationQueue.forSurah(
      reciter,
      3,
      count,
      continueIntoNext: true,
    );
    final record = LastPlayed.ofQueue(queue, queue.items[5], Duration.zero)!;
    final rebuilt = record.queue(reciter, count, surahCount: 114)!;
    expect(rebuilt.items[record.indexIn(rebuilt)].ayah, record.ayah);
    expect(rebuilt.length, queue.length);
  });

  test('the opening ayah, basmala included, is one item', () {
    final queue = RecitationQueue.forSurah(
      reciter,
      3,
      count,
      continueIntoNext: true,
    );
    final record = LastPlayed.ofQueue(queue, queue.items[0], Duration.zero)!;
    expect(queue.items[0].hasBasmala, isTrue);
    expect(record.ayah, 1);
    expect(record.ayahRef, const AyahRef(3, 1));
    expect(record.indexIn(queue), 0);
  });

  test('an old record of the basmala (ayah 0) resumes at ayah 1', () {
    final queue = RecitationQueue.forSurah(reciter, 3, count);
    const old = LastPlayed(
      reciterId: 'alafasy',
      kind: LastPlayedKind.surah,
      surah: 3,
      ayah: 0,
    );
    expect(old.indexIn(queue), 0);
  });

  test('a list that is not one run is kept as a run of the current surah', () {
    final scattered = RecitationQueue(<RecitationItem>[
      RecitationItem(reciter: reciter, surah: 2, ayah: 5),
      RecitationItem(reciter: reciter, surah: 7, ayah: 9),
      RecitationItem(reciter: reciter, surah: 3, ayah: 1),
    ], title: 'My list');
    final record = LastPlayed.ofQueue(
      scattered,
      scattered.items[1],
      const Duration(seconds: 4),
    )!;
    expect(record.title, isNull);
    expect(record.kind, LastPlayedKind.ayahRange);
    expect((record.surah, record.ayah, record.endAyah), (7, 9, null));
    expect(record.positionMs, 4000);
  });

  test('a run across surahs keeps its title', () {
    final run = RecitationQueue.forRange(
      reciter,
      const AyahRef(2, 3),
      const AyahRef(3, 2),
      count,
      title: 'Run',
    );
    expect(LastPlayed.ofQueue(run, run.items[0], Duration.zero)!.title, 'Run');
  });

  test('a surah outside 1-114 gives no queue', () {
    const record = LastPlayed(
      reciterId: 'alafasy',
      kind: LastPlayedKind.surah,
      surah: 200,
      ayah: 1,
    );
    expect(record.queue(reciter, count, surahCount: 114), isNull);
  });

  test('a playlist queue is recorded with its playlist and entry', () {
    final queue = RecitationQueue(
      <RecitationItem>[
        RecitationItem(reciter: reciter, surah: 2, ayah: 5, entryId: 'a'),
        RecitationItem(reciter: reciter, surah: 9, ayah: 7, entryId: 'b'),
      ],
      title: 'Wird',
      playlistId: 'p1',
    );
    final record = LastPlayed.ofQueue(
      queue,
      queue.items[1],
      const Duration(seconds: 2),
    )!;
    expect(record.playlistId, 'p1');
    expect(record.entryId, 'b');
    expect((record.surah, record.ayah), (9, 7));
    expect(record.title, 'Wird');
    final plain = record.withoutPlaylist();
    expect(plain.playlistId, isNull);
    expect(plain.entryId, isNull);
    expect(plain.title, isNull);
    expect((plain.surah, plain.ayah, plain.positionMs), (9, 7, 2000));
  });
}
