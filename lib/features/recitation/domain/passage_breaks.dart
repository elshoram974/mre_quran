import 'recitation_item.dart';

/// Whether [after], heard right after [before], is not what comes after it in
/// the Mushaf, so that the two would pass for one recitation that there is not
/// (D-295). The same ayah again is a repetition, not a break.
bool isBreak(
  RecitationItem before,
  RecitationItem after,
  HafsAyahCount ayahCount,
) {
  if (before.surah == after.surah && before.ayah == after.ayah) {
    // The second half of an ayah after anything but its first is elsewhere.
    return before.half != after.half &&
        !(before.half == AyahHalf.first && after.half == AyahHalf.second);
  }
  // A half ayah goes on only into its other half.
  if (before.half == AyahHalf.first || after.half == AyahHalf.second) {
    return true;
  }
  if (before.surah == after.surah) return after.ayah != before.ayah + 1;
  return after.surah != before.surah + 1 ||
      after.ayah != 1 ||
      before.ayah != ayahCount(before.surah);
}

/// Whether there is a break anywhere in [items], as they are queued.
bool hasBreak(List<RecitationItem> items, HafsAyahCount ayahCount) {
  for (var i = 1; i < items.length; i++) {
    if (isBreak(items[i - 1], items[i], ayahCount)) return true;
  }
  return false;
}
