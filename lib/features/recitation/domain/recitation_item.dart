import 'package:meta/meta.dart';

import '../../quran_index/domain/quran_metadata.dart';

import 'ayah_clip.dart';
import 'reciter.dart';

/// Number of ayahs of a surah, in Hafs numbering (the numbering of the clips).
typedef HafsAyahCount = int Function(int surah);

/// One recording to play: an ayah clip, or the basmala said at a surah start.
@immutable
class RecitationItem {
  /// Creates an ayah item.
  const RecitationItem({
    required this.reciter,
    required this.surah,
    required this.ayah,
  }) : isBasmala = false;

  /// Creates the basmala that opens [surah] ([Reciter.basmalaFile]).
  const RecitationItem.basmala({required this.reciter, required this.surah})
    : ayah = 0,
      isBasmala = true;

  /// Who recites.
  final Reciter reciter;

  /// Surah number, 1-114.
  final int surah;

  /// Ayah number in Hafs numbering; 0 for a basmala item.
  final int ayah;

  /// Whether this is the basmala said before the surah, not one of its ayahs.
  final bool isBasmala;

  /// The reciter's id.
  String get reciterId => reciter.id;

  /// The clip of an ayah item; null for a basmala item.
  AyahClip? get clip => isBasmala
      ? null
      : AyahClip(reciterId: reciter.id, surah: surah, ayah: ayah);

  /// The Hafs ayah, or null for a basmala item.
  AyahRef? get ayahRef => isBasmala ? null : AyahRef(surah, ayah);

  @override
  bool operator ==(Object other) =>
      other is RecitationItem &&
      other.reciter == reciter &&
      other.surah == surah &&
      other.ayah == ayah &&
      other.isBasmala == isBasmala;

  @override
  int get hashCode => Object.hash(reciter, surah, ayah, isBasmala);

  @override
  String toString() =>
      'RecitationItem(${reciter.id} $surah:${isBasmala ? 'basmala' : ayah})';
}

/// An ordered list of [RecitationItem]s with the name it is shown under.
@immutable
class RecitationQueue {
  /// Creates a queue of [items].
  const RecitationQueue(
    this.items, {
    this.title,
    this.continuesToNextSurah = false,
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

  /// Number of items.
  int get length => items.length;

  /// Whether there is nothing to play.
  bool get isEmpty => items.isEmpty;

  /// The queue with [more] after its items.
  RecitationQueue extendedWith(List<RecitationItem> more) => RecitationQueue(
    <RecitationItem>[...items, ...more],
    title: title,
    continuesToNextSurah: continuesToNextSurah,
  );

  /// Surahs that are said without a basmala of their own.
  static bool _hasNoBasmala(int surah) => surah == 1 || surah == 9;

  /// The items of the whole of [surah]: its basmala first (not for surahs 1
  /// and 9, nor when the reciter has no basmala recording), then every ayah.
  static List<RecitationItem> surahItems(
    Reciter reciter,
    int surah,
    HafsAyahCount ayahCount,
  ) => <RecitationItem>[
    if (!_hasNoBasmala(surah) && reciter.basmalaFile != null)
      RecitationItem.basmala(reciter: reciter, surah: surah),
    for (var a = 1; a <= ayahCount(surah); a++)
      RecitationItem(reciter: reciter, surah: surah, ayah: a),
  ];

  /// One ayah.
  static RecitationQueue forAyah(Reciter reciter, AyahRef ayah) =>
      RecitationQueue(<RecitationItem>[
        RecitationItem(reciter: reciter, surah: ayah.surah, ayah: ayah.ayah),
      ]);

  /// [first] to the end of its surah. With [continueIntoNext] it goes on
  /// with the next surahs, if the person allows it.
  static RecitationQueue fromAyah(
    Reciter reciter,
    AyahRef first,
    HafsAyahCount ayahCount, {
    bool continueIntoNext = false,
    String? title,
  }) => RecitationQueue(
    <RecitationItem>[
      for (var a = first.ayah; a <= ayahCount(first.surah); a++)
        RecitationItem(reciter: reciter, surah: first.surah, ayah: a),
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

  /// Every ayah from [first] to [last] inclusive, across surahs. A surah
  /// entered after the first one starts with its basmala.
  static RecitationQueue forRange(
    Reciter reciter,
    AyahRef first,
    AyahRef last,
    HafsAyahCount ayahCount, {
    String? title,
  }) {
    final out = <RecitationItem>[];
    for (var s = first.surah; s <= last.surah; s++) {
      final from = s == first.surah ? first.ayah : 1;
      final to = s == last.surah ? last.ayah : ayahCount(s);
      if (s != first.surah &&
          !_hasNoBasmala(s) &&
          reciter.basmalaFile != null) {
        out.add(RecitationItem.basmala(reciter: reciter, surah: s));
      }
      for (var a = from; a <= to; a++) {
        out.add(RecitationItem(reciter: reciter, surah: s, ayah: a));
      }
    }
    return RecitationQueue(out, title: title);
  }
}
