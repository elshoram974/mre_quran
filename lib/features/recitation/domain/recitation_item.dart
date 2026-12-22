import 'package:meta/meta.dart';

import '../../quran_index/domain/quran_metadata.dart';

import 'ayah_clip.dart';
import 'reciter.dart';

/// Number of ayahs of a surah, in Hafs numbering (the numbering of the clips).
typedef HafsAyahCount = int Function(int surah);

/// Which part of a recorded ayah an item plays, where the reading being read
/// counts that Hafs ayah as two.
enum AyahHalf {
  /// The reading's first ayah of the two.
  first,

  /// The reading's second.
  second,
}

/// One ayah to play. At the start of a surah it opens with the basmala
/// ([hasBasmala]): the basmala is heard as part of ayah 1, the way it is
/// recited, so it is one item, not two.
@immutable
class RecitationItem {
  /// Creates an item for the ayah, with the basmala before it when
  /// [hasBasmala].
  const RecitationItem({
    required this.reciter,
    required this.surah,
    required this.ayah,
    this.hasBasmala = false,
    this.entryId,
    this.half,
    bool? basmalaWanted,
  }) : basmalaWanted = basmalaWanted ?? hasBasmala;

  /// Who recites.
  final Reciter reciter;

  /// Surah number, 1-114.
  final int surah;

  /// Ayah number in Hafs numbering.
  final int ayah;

  /// Whether the reciter's basmala recording plays first, before the ayah's.
  final bool hasBasmala;

  /// Whether the item opens its surah with the basmala when the reciter has a
  /// recording of it: what [hasBasmala] is worked out from when the reciter
  /// changes. Not part of equality, which is about what is played.
  final bool basmalaWanted;

  /// For an item of a playlist queue, the id of the playlist entry it
  /// belongs to; null for any other queue.
  final String? entryId;

  /// The part of the recording that is played; null for all of it.
  final AyahHalf? half;

  /// This item playing only [part] of its recording.
  RecitationItem only(AyahHalf? part) => RecitationItem(
    reciter: reciter,
    surah: surah,
    ayah: ayah,
    hasBasmala: hasBasmala,
    basmalaWanted: basmalaWanted,
    entryId: entryId,
    half: part,
  );

  /// The same item said by [other]: it opens with the basmala when the item
  /// is meant to and [other] has a recording of it.
  RecitationItem recitedBy(Reciter other) => RecitationItem(
    reciter: other,
    surah: surah,
    ayah: ayah,
    hasBasmala: basmalaWanted && other.basmalaFile != null,
    basmalaWanted: basmalaWanted,
    entryId: entryId,
    half: half,
  );

  /// The reciter's id.
  String get reciterId => reciter.id;

  /// The clip of the ayah.
  AyahClip get clip =>
      AyahClip(reciterId: reciter.id, surah: surah, ayah: ayah);

  /// The Hafs ayah.
  AyahRef get ayahRef => AyahRef(surah, ayah);

  @override
  bool operator ==(Object other) =>
      other is RecitationItem &&
      other.reciter == reciter &&
      other.surah == surah &&
      other.ayah == ayah &&
      other.hasBasmala == hasBasmala &&
      other.entryId == entryId &&
      other.half == half;

  @override
  int get hashCode =>
      Object.hash(reciter, surah, ayah, hasBasmala, entryId, half);

  @override
  String toString() =>
      'RecitationItem(${reciter.id} $surah:$ayah${hasBasmala ? '+basmala' : ''}'
      '${half == null ? '' : ' ${half!.name} half'})';
}

/// An ordered list of [RecitationItem]s with the name it is shown under.
@immutable
class RecitationQueue {
  /// Creates a queue of [items].
  const RecitationQueue(
    this.items, {
    this.title,
    this.continuesToNextSurah = false,
    this.playlistId,
    this.lesson = false,
  });

  /// The empty queue.
  static const RecitationQueue empty = RecitationQueue(<RecitationItem>[]);

  /// The recordings, in playing order.
  final List<RecitationItem> items;

  /// The playlist's name, shown as the album; null for none.
  final String? title;

  /// Whether, at the end, it goes on with the next surah (when the person
  /// allows it).
  final bool continuesToNextSurah;

  /// The id of the playlist this queue was made from, or null. The queue is a
  /// snapshot: editing the playlist does not change it.
  final String? playlistId;

  /// Whether it is a lesson (D-149): heard at normal speed, never kept as
  /// what was listened to last, and the Mushaf does not follow it.
  final bool lesson;

  /// Number of items.
  int get length => items.length;

  /// Whether there is nothing to play.
  bool get isEmpty => items.isEmpty;

  /// The same queue (name, playlist, lesson) with [other] as its items.
  RecitationQueue withItems(List<RecitationItem> other) => RecitationQueue(
    other,
    title: title,
    continuesToNextSurah: continuesToNextSurah,
    playlistId: playlistId,
    lesson: lesson,
  );

  /// The queue with [more] after its items.
  RecitationQueue extendedWith(List<RecitationItem> more) => RecitationQueue(
    <RecitationItem>[...items, ...more],
    title: title,
    continuesToNextSurah: continuesToNextSurah,
    playlistId: playlistId,
    lesson: lesson,
  );

  /// Surahs that are said without a basmala of their own.
  static bool _hasNoBasmala(int surah) => surah == 1 || surah == 9;

  /// The item of [ayah] of [surah]. Ayah 1 opens with the basmala, except for
  /// surahs 1 and 9 and a reciter with no basmala recording.
  static RecitationItem _item(Reciter reciter, int surah, int ayah) {
    final opens = ayah == 1 && !_hasNoBasmala(surah);
    return RecitationItem(
      reciter: reciter,
      surah: surah,
      ayah: ayah,
      hasBasmala: opens && reciter.basmalaFile != null,
      basmalaWanted: opens,
    );
  }

  /// The items of the whole of [surah]; ayah 1 opens with the basmala.
  static List<RecitationItem> surahItems(
    Reciter reciter,
    int surah,
    HafsAyahCount ayahCount,
  ) => <RecitationItem>[
    for (var a = 1; a <= ayahCount(surah); a++) _item(reciter, surah, a),
  ];

  /// One ayah, with the basmala before it only when [withBasmala] (and the
  /// ayah is the first of a surah that has one).
  static RecitationQueue forAyah(
    Reciter reciter,
    AyahRef ayah, {
    bool withBasmala = false,
  }) => RecitationQueue(<RecitationItem>[
    withBasmala
        ? _item(reciter, ayah.surah, ayah.ayah)
        : RecitationItem(reciter: reciter, surah: ayah.surah, ayah: ayah.ayah),
  ]);

  /// [first] to the end of its surah; starting at ayah 1 it opens with the
  /// basmala. With [continueIntoNext] it goes on with the next surahs, if the
  /// person allows it.
  static RecitationQueue fromAyah(
    Reciter reciter,
    AyahRef first,
    HafsAyahCount ayahCount, {
    bool continueIntoNext = false,
    String? title,
  }) => RecitationQueue(
    <RecitationItem>[
      for (var a = first.ayah; a <= ayahCount(first.surah); a++)
        _item(reciter, first.surah, a),
    ],
    title: title,
    continuesToNextSurah: continueIntoNext,
  );

  /// The whole of [surah]; it goes on with the next one when
  /// [continueIntoNext] and the person allows it.
  static RecitationQueue forSurah(
    Reciter reciter,
    int surah,
    HafsAyahCount ayahCount, {
    bool continueIntoNext = false,
    String? title,
  }) => RecitationQueue(
    surahItems(reciter, surah, ayahCount),
    title: title,
    continuesToNextSurah: continueIntoNext,
  );

  /// Every ayah from [first] to [last] inclusive, across surahs. The first
  /// ayah of a surah opens with its basmala.
  static RecitationQueue forRange(
    Reciter reciter,
    AyahRef first,
    AyahRef last,
    HafsAyahCount ayahCount, {
    String? title,
    String? entryId,
  }) => RecitationQueue(
    spanItems(reciter, first, last, ayahCount, entryId: entryId),
    title: title,
  );

  /// The items from [first] to [last] inclusive, across surahs. Each surah
  /// segment that starts at ayah 1 opens with its basmala (under the usual
  /// rules). All of them belong to playlist entry [entryId].
  static List<RecitationItem> spanItems(
    Reciter reciter,
    AyahRef first,
    AyahRef last,
    HafsAyahCount ayahCount, {
    String? entryId,
  }) {
    final out = <RecitationItem>[];
    for (var s = first.surah; s <= last.surah; s++) {
      final from = s == first.surah ? first.ayah : 1;
      final to = s == last.surah ? last.ayah : ayahCount(s);
      for (var a = from; a <= to; a++) {
        final item = _item(reciter, s, a);
        out.add(
          entryId == null
              ? item
              : RecitationItem(
                  reciter: reciter,
                  surah: s,
                  ayah: a,
                  hasBasmala: item.hasBasmala,
                  basmalaWanted: item.basmalaWanted,
                  entryId: entryId,
                ),
        );
      }
    }
    return out;
  }
}
