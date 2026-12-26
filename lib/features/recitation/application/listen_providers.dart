import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/reciters_catalogue.dart';
import '../domain/ayah_clip.dart';
import '../../quran_index/application/quran_metadata_provider.dart';
import 'downloads_providers.dart';
import 'recitation_controller.dart';
import 'recitation_providers.dart';

/// How much of a surah a reciter has saved on the phone.
enum SurahSaved {
  /// No ayah of it.
  none,

  /// Some ayahs, not all.
  partial,

  /// Every ayah.
  full,
}

/// How many ayahs of each surah [reciterId] has saved, by surah number.
///
/// One listing of the reciter's folder serves every row of the Listen list.
/// It is read again when playback starts or stops and when the playing ayah
/// changes (a clip may have been saved).
final savedCountsProvider = FutureProvider.family<Map<int, int>, String>((
  ref,
  reciterId,
) {
  ref.watch(
    recitationControllerProvider.select(
      (state) => (state.isActive, state.item?.surah, state.index),
    ),
  );
  ref.watch(savedRevisionProvider);
  return ref.watch(ayahAudioStoreProvider).savedCounts(reciterId);
});

/// A surah of a reciter, the key of [savedSurahProvider].
typedef SavedSurahKey = ({String reciterId, int surah});

/// How much of [SavedSurahKey.surah] is saved for the reciter, from
/// [savedCountsProvider]: a row only rebuilds when its own answer changes.
final savedSurahProvider = Provider.family<SurahSaved, SavedSurahKey>((
  ref,
  key,
) {
  final total = ref
      .watch(quranMetadataProvider)
      .value
      ?.surahs[key.surah - 1]
      .ayahCount;
  final count = ref.watch(
    savedCountsProvider(key.reciterId).select((c) => c.value?[key.surah] ?? 0),
  );
  if (total == null || count == 0) return SurahSaved.none;
  // The recording of a whole surah is one file: saved is saved in full. A
  // reciter who also has a file for each ayah may have only those (D-258).
  final reciter = RecitersCatalogue.byId(key.reciterId);
  if (reciter != null &&
      reciter.isSurahRecording &&
      (!reciter.hasAyahClips ||
          ref.watch(
            savedFilesProvider(key.reciterId).select(
              (files) =>
                  files.value?.contains((
                    key.surah,
                    AyahClip.surahRecordingAyah,
                  )) ??
                  false,
            ),
          ))) {
    return SurahSaved.full;
  }
  return count >= total ? SurahSaved.full : SurahSaved.partial;
});
