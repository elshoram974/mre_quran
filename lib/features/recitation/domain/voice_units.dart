import 'package:meta/meta.dart';

import '../../quran_index/domain/quran_metadata.dart';
import 'clip_map.dart';
import 'recitation_item.dart';

/// How a reciter who says each ayah of his own reading as one recording
/// (a surah recording with timings, D-180) divides a queue made of Hafs ayahs.
///
/// A queue holds Hafs ayahs: that is what the playlists, the saved place and
/// the downloads are numbered by. Such a reciter counts otherwise: one of his
/// ayahs may be two Hafs ayahs (played once), and one Hafs ayah may be two of
/// his (played as two parts, the reading's first and second). [unitsOf] turns
/// a Hafs queue into one item for each of his ayahs, named by the first Hafs
/// ayah it holds, and [hafsItemsOf] turns one back, so no word is played twice
/// and none is left out.
@immutable
class VoiceUnits {
  /// Creates the units of a reading from [own], which maps each ayah of the
  /// reading to the Hafs ayah(s) it is, and knows the Hafs ayahs the reading
  /// counts as two even where it does not list the second of them (see
  /// [ClipMap.new]).
  VoiceUnits(this._own)
    : isIdentity = _own == ClipMap.identity,
      _joinsHalves = false;

  VoiceUnits._whole()
    : _own = ClipMap.identity,
      isIdentity = true,
      _joinsHalves = true;

  /// The units of a reading that counts as Hafs: each Hafs ayah is one.
  static final VoiceUnits identity = VoiceUnits(ClipMap.identity);

  /// The units of a surah recording counted as Hafs: each Hafs ayah is one,
  /// and nothing says where to cut it, so its two halves are said as one.
  static final VoiceUnits whole = VoiceUnits._whole();

  final bool _joinsHalves;

  final ClipMap _own;

  /// Whether the reading counts as Hafs, so every item is its own unit.
  final bool isIdentity;

  /// The reading's ayahs that say [hafs]'s words, or only its [half]: none
  /// where the reading counts nothing there, two when it counts the ayah as
  /// two and no [half] is asked.
  List<AyahRef> ayahsOf(AyahRef hafs, {AyahHalf? half}) {
    final all = _own.editionAyahsOf(hafs);
    if (all.length < 2 || half == null) return all;
    return <AyahRef>[half == AyahHalf.first ? all.first : all.last];
  }

  /// The Hafs ayahs the reading's ayah [own] is.
  List<AyahRef> hafsOf(AyahRef own) => _own.hafsOf(own);

  /// The reading's ayah that [item] plays, or null where it counts none.
  AyahRef? ayahOf(RecitationItem item) =>
      ayahsOf(item.ayahRef, half: item.half).firstOrNull;

  /// One item for each ayah of the reading that [items] say, in order; a Hafs
  /// ayah the reading joins with the one before it adds none. Items of
  /// different playlist entries are never joined.
  List<RecitationItem> unitsOf(Iterable<RecitationItem> items) =>
      divide(items.toList()).items;

  /// [unitsOf] [items], and for each of them the place in the result of the
  /// unit it falls in (the place of what follows, for an ayah the reading
  /// counts none of).
  ({List<RecitationItem> items, List<int> indexOf}) divide(
    List<RecitationItem> items,
  ) {
    if (isIdentity && !_joinsHalves) {
      return (
        items: items,
        indexOf: <int>[for (var i = 0; i < items.length; i++) i],
      );
    }
    final out = <RecitationItem>[];
    final indexOf = <int>[];
    AyahRef? last;
    String? lastEntry;
    for (final item in items) {
      indexOf.add(out.length);
      var first = true;
      for (final own in ayahsOf(item.ayahRef, half: item.half)) {
        if (own == last && item.entryId == lastEntry) {
          if (first) indexOf.last = out.length - 1;
          first = false;
          continue;
        }
        first = false;
        last = own;
        lastEntry = item.entryId;
        out.add(_unit(item, own));
      }
    }
    return (items: out, indexOf: indexOf);
  }

  RecitationItem _unit(RecitationItem from, AyahRef own) {
    final rep = _own.hafsOf(own).first;
    final same = rep == from.ayahRef;
    return RecitationItem(
      reciter: from.reciter,
      surah: rep.surah,
      ayah: rep.ayah,
      hasBasmala: same && from.hasBasmala,
      basmalaWanted: same && from.basmalaWanted,
      entryId: from.entryId,
      half: _own.halfOf(own, rep),
    );
  }

  /// The Hafs items [item], one of this reading's units, says: each of its
  /// Hafs ayahs, with the part when the reading counts only half of it.
  List<RecitationItem> hafsItemsOf(RecitationItem item) {
    final own = ayahOf(item);
    if (own == null || isIdentity) return <RecitationItem>[item];
    return <RecitationItem>[
      for (final (i, hafs) in _own.hafsOf(own).indexed)
        RecitationItem(
          reciter: item.reciter,
          surah: hafs.surah,
          ayah: hafs.ayah,
          hasBasmala: i == 0 && item.hasBasmala,
          basmalaWanted: i == 0 && item.basmalaWanted,
          entryId: item.entryId,
          half: _own.halfOf(own, hafs),
        ),
    ];
  }
}
