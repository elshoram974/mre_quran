import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/network/network_status.dart';
import '../../../core/remote_config/remote_values_provider.dart';
import '../../mushaf/application/svg_page_providers.dart';
import '../../mushaf/domain/mushaf_edition.dart';
import '../../quran_text/application/ayah_texts_provider.dart';
import '../../quran_text/application/tafsir_provider.dart';
import '../data/duration_table.dart';
import '../data/audio_host_health.dart';
import '../data/ayah_audio_fetcher.dart';
import '../data/ayah_audio_store.dart';
import '../data/heard_audio.dart';
import '../data/istiadha_store.dart';
import '../data/fallback_ayah_audio_fetcher.dart';
import '../data/recitation_prefs_repository.dart';
import '../data/reciters_catalogue.dart';
import '../data/surah_timings_source.dart';
import '../domain/clip_map.dart';
import '../domain/qiraa.dart';
import '../domain/recitation_prefs.dart';
import '../domain/reciter.dart';
import '../domain/surah_timings.dart';
import '../domain/recitation_item.dart';
import '../domain/voice_units.dart';
import 'recitation_source_resolver.dart';

/// Which mirrors failed lately.
final audioHostHealthProvider = Provider<AudioHostHealth>(
  (ref) => AudioHostHealth(),
);

/// Fetches ayah recordings from the network, from a mirror only when Remote
/// Config allows it and the first host fails (D-135). Tests override it.
final ayahAudioFetcherProvider = Provider<AyahAudioFetcher>(
  (ref) => FallbackAyahAudioFetcher(
    const HttpAyahAudioFetcher(),
    ref.watch(audioHostHealthProvider),
    mirrorsOn: () => ref.read(remoteValuesProvider).recitationMirrors,
    online: () async =>
        await ref.read(networkKindProvider)() != NetworkKind.offline,
  ),
);

/// What the player keeps of what was heard (D-256). Tests override it.
final heardAudioProvider = Provider<HeardAudio>(
  (ref) => PlayerHeardAudio(
    choice: () async {
      final prefs = await ref.read(recitationPrefsProvider.future);
      return (capBytes: prefs.storageCapBytes, keep: prefs.keepHeard);
    },
  ),
);

/// The ayah recordings kept on the phone. Tests override it.
final ayahAudioStoreProvider = Provider<AyahAudioStore>(
  (ref) => FileAyahAudioStore(
    fetcher: ref.watch(ayahAudioFetcherProvider),
    onDeleteAll: ref.watch(heardAudioProvider).clear,
  ),
);

/// The isti'adha said between passages that do not follow one another. Tests
/// override it.
final istiadhaStoreProvider = Provider<IstiadhaStore>(
  (ref) => IstiadhaStore(fetcher: ref.watch(ayahAudioFetcherProvider)),
);

/// The saved recitation choices. Tests override it.
final recitationPrefsRepositoryProvider = Provider<RecitationPrefsRepository>(
  (ref) => LocalRecitationPrefsRepository(SharedPreferencesAsync()),
);

/// The recitation choices, loaded once and saved at each change.
final recitationPrefsProvider =
    AsyncNotifierProvider<RecitationPrefsNotifier, RecitationPrefs>(
      RecitationPrefsNotifier.new,
    );

/// Holds [RecitationPrefs] and keeps them on the device.
class RecitationPrefsNotifier extends AsyncNotifier<RecitationPrefs> {
  @override
  Future<RecitationPrefs> build() =>
      ref.read(recitationPrefsRepositoryProvider).load();

  /// Applies [edit] to the current choices and saves the result.
  Future<void> change(
    RecitationPrefs Function(RecitationPrefs current) edit,
  ) async {
    final next = edit(state.value ?? const RecitationPrefs());
    state = AsyncData(next);
    await ref.read(recitationPrefsRepositoryProvider).save(next);
  }

  /// Listens in [qiraa]; null goes back to following the Mushaf's reading.
  Future<void> setQiraa(Qiraa? qiraa) => change(
    (prefs) => prefs.copyWith(
      qiraaOverride: qiraa?.id,
      clearQiraaOverride: qiraa == null,
    ),
  );

  /// Stars [sheikhId] so the picker lists him first, or takes the star off.
  Future<void> toggleFavouriteSheikh(String sheikhId) => change(
    (prefs) => prefs.copyWith(
      favouriteSheikhs: prefs.favouriteSheikhs.contains(sheikhId)
          ? [
              for (final id in prefs.favouriteSheikhs)
                if (id != sheikhId) id,
            ]
          : [...prefs.favouriteSheikhs, sheikhId],
    ),
  );

  /// Remembers [reciter] as the last one of their reading.
  Future<void> setReciter(Reciter reciter) => change(
    (prefs) => prefs.copyWith(
      lastReciterByQiraa: {
        ...prefs.lastReciterByQiraa,
        reciter.qiraaId: reciter.id,
      },
    ),
  );
}

/// The readings that have reciters, in the order they are listed.
final availableQiraatProvider = Provider<List<Qiraa>>((ref) => Qiraa.all);

/// The reading the person hears: the one they chose, else the Mushaf's own
/// when it has reciters, else Hafs. The Mushaf itself is never changed.
final listeningQiraaProvider = Provider<Qiraa>((ref) {
  final override = ref.watch(
    recitationPrefsProvider.select((prefs) => prefs.value?.qiraaOverride),
  );
  if (override != null) {
    for (final qiraa in Qiraa.all) {
      if (qiraa.id == override) return qiraa;
    }
  }
  final edition = ref.watch(printedEditionProvider);
  return Qiraa.forEdition(edition.id) ?? Qiraa.hafs;
});

/// The reciter of [qiraa]: the last one chosen for it, else the first listed.
final reciterOfQiraaProvider = Provider.family<Reciter, Qiraa>((ref, qiraa) {
  final lastId = ref.watch(
    recitationPrefsProvider.select(
      (prefs) => prefs.value?.lastReciterByQiraa[qiraa.id],
    ),
  );
  final last = lastId == null ? null : RecitersCatalogue.byId(lastId);
  return last != null && last.qiraaId == qiraa.id
      ? last
      : RecitersCatalogue.defaultOf(qiraa.id);
});

/// The reciter that plays now: the last one of the reading being heard.
final currentReciterProvider = Provider<Reciter>(
  (ref) => ref.watch(reciterOfQiraaProvider(ref.watch(listeningQiraaProvider))),
);

/// Turns the ayahs of the Mushaf's reading into the Hafs ayahs the
/// recordings are numbered by, and back.
final clipMapProvider = FutureProvider<ClipMap>((ref) async {
  final edition = ref.watch(printedEditionProvider);
  final map = await ref.watch(hafsMapProvider(edition).future);
  if (map.isEmpty) return ClipMap.identity;
  // The ayahs the map does not list are counted from the reading's own text.
  final texts = await ref.watch(editionTextsProvider(edition).future);
  return ClipMap(map, ayahCount: texts?.ayahCount);
});

/// Where each ayah begins in the recordings of [reciter], whose recordings are
/// one for each surah. Tests override it.
final surahTimingsProvider = FutureProvider.family<SurahTimings, Reciter>(
  (ref, reciter) => readSurahTimings(reciter),
);

/// The bundled lengths of [reciter]'s recordings, or null when the app ships
/// none for him (D-229). Tests override it.
final durationTableProvider = FutureProvider.family<DurationTable?, Reciter>(
  (ref, reciter) => readDurationTable(reciter),
);

/// How [reciter] divides a queue of Hafs ayahs: by the count of his own
/// reading when his recordings are one for each surah, else every Hafs ayah is
/// one (see [VoiceUnits]).
final voiceUnitsProvider = FutureProvider.family<VoiceUnits, Reciter>((
  ref,
  reciter,
) async {
  if (!reciter.isSurahRecording) return VoiceUnits.identity;
  final edition = MushafEditions.byId(Qiraa.byId(reciter.qiraaId).editionId);
  if (edition == null) return VoiceUnits.identity;
  final map = await ref.watch(hafsMapProvider(edition).future);
  if (map.isEmpty) return VoiceUnits.whole;
  final timings = await ref.watch(surahTimingsProvider(reciter).future);
  return VoiceUnits(ClipMap(map, ayahCount: timings.ayahCount));
});

/// For a reciter of surah recordings who also has a file for each ayah
/// (D-258): the item whose file says just what [item] says, or null when none
/// does, as where the reading joins or splits the ayah.
final ayahItemOfProvider =
    Provider<Future<RecitationItem?> Function(RecitationItem item)>(
      (ref) => (item) async {
        final units = await ref.read(voiceUnitsProvider(item.reciter).future);
        final hafs = units.hafsItemsOf(item);
        return hafs.length == 1 &&
                (units.isIdentity || hafs.single.half == null)
            ? hafs.single
            : null;
      },
    );

/// Where an item lies in the recording of its surah, for a reciter whose
/// recordings are one for each surah; null for another reciter's item, or one
/// the reciter's reading counts no ayah for.
final surahClipOfProvider =
    Provider<Future<SurahClip?> Function(RecitationItem item)>(
      (ref) => (item) async {
        if (!item.reciter.isSurahRecording) return null;
        final units = await ref.read(voiceUnitsProvider(item.reciter).future);
        final own = units.ayahOf(item);
        if (own == null) return null;
        final timings = await ref.read(
          surahTimingsProvider(item.reciter).future,
        );
        if (!timings.has(own.surah, own.ayah)) return null;
        return (
          start: timings.start(own.surah, own.ayah),
          end: timings.end(own.surah, own.ayah),
        );
      },
    );
