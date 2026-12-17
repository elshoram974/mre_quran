import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/quran_index/domain/quran_metadata.dart';
import 'package:mre_quran/features/recitation/data/reciters_catalogue.dart';
import 'package:mre_quran/features/recitation/domain/recitation_item.dart';
import 'package:mre_quran/features/recitation/domain/reciter.dart';

int _count(int surah) => const {1: 7, 2: 4, 9: 3, 10: 3}[surah] ?? 2;

String _show(RecitationQueue q) => q.items
    .map((i) => '${i.surah}:${i.ayah}${i.hasBasmala ? 'b' : ''}')
    .join(' ');

void main() {
  final Reciter reciter = RecitersCatalogue.all.first;
  const Reciter noBasmala = Reciter(
    id: 'x',
    sheikhId: 'x',
    qiraaId: 'hafs',
    names: {'ar': 'x'},
    folder: 'X',
    kbps: 64,
  );

  test('forAyah is one item with its clip', () {
    final q = RecitationQueue.forAyah(reciter, const AyahRef(2, 3));
    expect(q.length, 1);
    expect(q.items.single.clip.fileName, '002003.mp3');
    expect(q.items.single.ayahRef, const AyahRef(2, 3));
  });

  test('forSurah opens ayah 1 with the basmala except for surahs 1 and 9', () {
    expect(
      _show(RecitationQueue.forSurah(reciter, 2, _count)),
      '2:1b 2:2 2:3 2:4',
    );
    expect(
      _show(RecitationQueue.forSurah(reciter, 1, _count)),
      '1:1 1:2 1:3 1:4 1:5 1:6 1:7',
    );
    expect(_show(RecitationQueue.forSurah(reciter, 9, _count)), '9:1 9:2 9:3');
  });

  test('a reciter with no basmala has none', () {
    expect(
      _show(RecitationQueue.forSurah(noBasmala, 2, _count)),
      '2:1 2:2 2:3 2:4',
    );
  });

  test('the basmala is part of the item, not another item', () {
    final queue = RecitationQueue.forSurah(reciter, 2, _count);
    expect(queue.length, 4);
    expect(queue.items.first.hasBasmala, isTrue);
    expect(queue.items.first.ayahRef, const AyahRef(2, 1));
  });

  test('fromAyah runs to the end of the surah', () {
    final q = RecitationQueue.fromAyah(
      reciter,
      const AyahRef(2, 3),
      _count,
      continueIntoNext: true,
      title: 'List',
    );
    expect(_show(q), '2:3 2:4');
    expect(q.continuesToNextSurah, isTrue);
    expect(q.title, 'List');
  });

  test('fromAyah starting at ayah 1 includes the basmala', () {
    expect(
      _show(RecitationQueue.fromAyah(reciter, const AyahRef(2, 1), _count)),
      '2:1b 2:2 2:3 2:4',
    );
  });

  test('forAyah has the basmala only when asked', () {
    expect(
      RecitationQueue.forAyah(
        reciter,
        const AyahRef(2, 1),
      ).items.single.hasBasmala,
      isFalse,
    );
    expect(
      RecitationQueue.forAyah(
        reciter,
        const AyahRef(2, 1),
        withBasmala: true,
      ).items.single.hasBasmala,
      isTrue,
    );
    expect(
      RecitationQueue.forAyah(
        reciter,
        const AyahRef(2, 5),
        withBasmala: true,
      ).items.single.hasBasmala,
      isFalse,
    );
  });

  test('forRange crosses surahs, each surah opening with its basmala', () {
    final q = RecitationQueue.forRange(
      reciter,
      const AyahRef(1, 6),
      const AyahRef(3, 1),
      _count,
    );
    expect(_show(q), '1:6 1:7 2:1b 2:2 2:3 2:4 3:1b');
  });

  test('forRange into surah 9 has no basmala', () {
    final q = RecitationQueue.forRange(
      reciter,
      const AyahRef(8, 2),
      const AyahRef(9, 1),
      _count,
    );
    expect(_show(q), '8:2 9:1');
  });

  test('extendedWith keeps title and continuation', () {
    final q = RecitationQueue.forSurah(
      reciter,
      10,
      _count,
      continueIntoNext: true,
      title: 'T',
    ).extendedWith(RecitationQueue.surahItems(reciter, 11, _count));
    expect(q.title, 'T');
    expect(q.continuesToNextSurah, isTrue);
    expect(_show(q), '10:1b 10:2 10:3 11:1b 11:2');
  });
}
