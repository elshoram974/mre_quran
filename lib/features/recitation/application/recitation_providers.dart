import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/network/network_status.dart';
import '../../../core/remote_config/remote_values_provider.dart';
import '../../mushaf/application/svg_page_providers.dart';
import '../../quran_text/application/tafsir_provider.dart';
import '../data/audio_host_health.dart';
import '../data/ayah_audio_fetcher.dart';
import '../data/ayah_audio_store.dart';
import '../data/fallback_ayah_audio_fetcher.dart';
import '../data/recitation_prefs_repository.dart';
import '../data/reciters_catalogue.dart';
import '../domain/clip_map.dart';
import '../domain/qiraa.dart';
import '../domain/recitation_prefs.dart';
import '../domain/reciter.dart';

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

/// The ayah recordings kept on the phone. Tests override it.
final ayahAudioStoreProvider = Provider<AyahAudioStore>(
  (ref) => FileAyahAudioStore(fetcher: ref.watch(ayahAudioFetcherProvider)),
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
  return ClipMap(await ref.watch(hafsMapProvider(edition).future));
});
