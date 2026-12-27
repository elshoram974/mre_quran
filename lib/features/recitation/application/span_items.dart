import '../../quran_index/domain/quran_metadata.dart';
import '../domain/recitation_item.dart';
import '../domain/reciter.dart';

/// The span [from] to [to] (Hafs numbering) as items of [reciter]: both ends
/// are kept within the Quran and the surah's ayahs, and swapped when reversed.
/// Each item is marked as one of the playlist entry [entryId], when given.
List<RecitationItem> spanItems(
  QuranMetadata metadata,
  Reciter reciter,
  AyahRef from,
  AyahRef to, {
  String? entryId,
}) {
  AyahRef fit(AyahRef r) {
    final surah = r.surah.clamp(1, metadata.surahs.length);
    return AyahRef(
      surah,
      r.ayah.clamp(1, metadata.surahs[surah - 1].ayahCount),
    );
  }

  var low = fit(from);
  var high = fit(to);
  if (high.compareTo(low) < 0) (low, high) = (high, low);
  return RecitationQueue.spanItems(
    reciter,
    low,
    high,
    (s) => metadata.surahs[s - 1].ayahCount,
    entryId: entryId,
  );
}
