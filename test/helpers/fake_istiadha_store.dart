import 'package:mre_quran/features/recitation/data/ayah_audio_fetcher.dart';
import 'package:mre_quran/features/recitation/data/istiadha_clips.dart';
import 'package:mre_quran/features/recitation/data/istiadha_store.dart';
import 'package:mre_quran/features/recitation/domain/reciter.dart';

/// The isti'adha with no phone behind it: every one is where [pathOf] says.
class FakeIstiadhaStore implements IstiadhaStore {
  /// Whether no file can be had at all.
  bool missing = false;

  /// The folders asked to be fetched ahead.
  final Set<String> prefetched = <String>{};

  /// Where the isti'adha of [reciter] is.
  static String pathOf(Reciter reciter) =>
      '/istiadha/${IstiadhaClips.of(reciter).folder}.mp3';

  @override
  Future<String?> fileFor(Reciter reciter) async =>
      missing ? null : pathOf(reciter);

  @override
  Future<void> prefetch(Iterable<Reciter> reciters) async =>
      prefetched.addAll([for (final r in reciters) IstiadhaClips.of(r).folder]);

  @override
  AyahAudioFetcher get fetcher => throw UnimplementedError();

  @override
  Duration get timeout => Duration.zero;
}
