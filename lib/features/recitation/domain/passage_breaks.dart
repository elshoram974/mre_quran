import '../../quran_index/domain/quran_metadata.dart';
import 'recitation_item.dart';
import 'reciter.dart';
import 'voice_units.dart';

/// How [reciter] divides the Hafs ayahs a queue is numbered by.
typedef UnitsOf = VoiceUnits Function(Reciter reciter);

VoiceUnits _asHafs(Reciter reciter) => VoiceUnits.identity;

/// Whether [after], heard right after [before], is not what comes after it in
/// the Mushaf, so that the two would pass for one recitation that there is not
/// (D-295). The same ayah again is a repetition, not a break.
///
/// An item is named by one Hafs ayah, and for a reading that counts otherwise
/// may say several ([unitsOf]): what is compared is the last said by [before]
/// with the first said by [after].
bool isBreak(
  RecitationItem before,
  RecitationItem after,
  HafsAyahCount ayahCount, {
  UnitsOf unitsOf = _asHafs,
}) {
  if (before.surah == after.surah &&
      before.ayah == after.ayah &&
      before.half == after.half) {
    return false;
  }
  final ending = unitsOf(before.reciter);
  final starting = unitsOf(after.reciter);
  final from = ending.hafsItemsOf(before).last;
  final to = starting.hafsItemsOf(after).first;
  if (from.surah == to.surah && from.ayah == to.ayah) {
    // The second half of an ayah after anything but its first is elsewhere.
    return from.half != to.half &&
        !(from.half == AyahHalf.first && to.half == AyahHalf.second);
  }
  // A half ayah goes on only into its other half.
  if (from.half == AyahHalf.first || to.half == AyahHalf.second) return true;
  // A reading may count nothing for a Hafs ayah: passing over it is no break.
  bool nothing(VoiceUnits units, int surah, int first, int end) {
    for (var ayah = first; ayah < end; ayah++) {
      if (units.ayahsOf(AyahRef(surah, ayah)).isNotEmpty) return false;
    }
    return true;
  }

  if (from.surah == to.surah) {
    return to.ayah < from.ayah ||
        !nothing(starting, to.surah, from.ayah + 1, to.ayah);
  }
  return to.surah != from.surah + 1 ||
      !nothing(ending, from.surah, from.ayah + 1, ayahCount(from.surah) + 1) ||
      !nothing(starting, to.surah, 1, to.ayah);
}

/// Whether there is a break anywhere in [items], as they are queued.
bool hasBreak(
  List<RecitationItem> items,
  HafsAyahCount ayahCount, {
  UnitsOf unitsOf = _asHafs,
}) {
  for (var i = 1; i < items.length; i++) {
    if (isBreak(items[i - 1], items[i], ayahCount, unitsOf: unitsOf)) {
      return true;
    }
  }
  return false;
}
