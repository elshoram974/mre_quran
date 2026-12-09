import 'dart:async';
import 'dart:io';

import '../../../core/diagnostics/app_logger.dart';
import '../data/ayah_audio_fetcher.dart';
import '../data/ayah_audio_store.dart';
import '../data/ayah_clip_url.dart';
import '../domain/ayah_clip.dart';
import '../domain/recitation_item.dart';
import 'recitation_engine.dart';

/// Chooses where each item is played from, and keeps what is heard.
///
/// A saved file is always preferred. Otherwise the item streams, and the same
/// download is kept in the background so the next time it is local. The items
/// after the current one are saved ahead of time.
class RecitationSourceResolver {
  /// Creates a resolver over [store].
  RecitationSourceResolver(this._store);

  /// How many items after the current one are saved ahead.
  static const int prefetchCount = 3;

  final AyahAudioStore _store;
  AyahAudioToken? _prefetchToken;

  /// The store's key of [item]: its ayah, or for a basmala the recording of
  /// Al-Fatiha 1 when the reciter uses it (shared with that ayah), else the
  /// reserved basmala key ([AyahClip.basmalaSurah], [AyahClip.basmalaAyah]).
  static (int surah, int ayah) storeKey(RecitationItem item) {
    if (!item.isBasmala) return (item.surah, item.ayah);
    return item.reciter.basmalaFile == '001001.mp3'
        ? (1, 1)
        : (AyahClip.basmalaSurah, AyahClip.basmalaAyah);
  }

  /// Removes the saved file of [item], for example when it will not play.
  Future<void> discard(RecitationItem item) {
    final (surah, ayah) = storeKey(item);
    return _store.delete(item.reciterId, surah, ayah);
  }

  /// The saved file of [item], or null.
  Future<File?> savedFile(RecitationItem item) {
    final (surah, ayah) = storeKey(item);
    return _store.fileOf(item.reciterId, surah, ayah);
  }

  /// The source to play [item] from: its saved file, else its address (which
  /// is also saved in the background).
  Future<RecitationSource> resolve(RecitationItem item) async {
    final (surah, ayah) = storeKey(item);
    final file = await _store.fileOf(item.reciterId, surah, ayah);
    if (file != null) {
      unawaited(
        _store
            .markUsed(item.reciterId, surah, ayah)
            .catchError(
              (Object e, StackTrace s) => AppLogger.debug(
                'Recitation: markUsed failed (${e.runtimeType})',
              ),
            ),
      );
      return FileRecitationSource(file.path);
    }
    final uri = recitationItemUri(item);
    unawaited(_saveQuietly(item, uri));
    return NetworkRecitationSource(uri);
  }

  /// Saves [item] and returns its file, or throws an [AyahAudioException]:
  /// the reason a stream could not be played.
  Future<File> recover(RecitationItem item) {
    final (surah, ayah) = storeKey(item);
    return _store.save(item.reciterId, surah, ayah, recitationItemUri(item));
  }

  /// Saves the first [prefetchCount] of [upcoming] that are not saved yet,
  /// replacing the previous prefetch.
  void prefetch(List<RecitationItem> upcoming) {
    cancelPrefetch();
    final token = _prefetchToken = AyahAudioToken();
    for (final item in upcoming.take(prefetchCount)) {
      unawaited(_prefetchOne(item, token));
    }
  }

  Future<void> _prefetchOne(RecitationItem item, AyahAudioToken token) async {
    try {
      final (surah, ayah) = storeKey(item);
      if (await _store.fileOf(item.reciterId, surah, ayah) != null) return;
      if (token.isCancelled) return;
      await _store.save(
        item.reciterId,
        surah,
        ayah,
        recitationItemUri(item),
        token: token,
      );
    } on AyahAudioException catch (e) {
      AppLogger.debug('Recitation: prefetch failed (${e.failure.name})');
    } on Object catch (e, s) {
      AppLogger.recovered(e, s, 'Recitation prefetch failed');
    }
  }

  Future<void> _saveQuietly(RecitationItem item, Uri uri) async {
    final (surah, ayah) = storeKey(item);
    try {
      await _store.save(item.reciterId, surah, ayah, uri);
    } on AyahAudioException catch (e) {
      AppLogger.debug('Recitation: keeping a clip failed (${e.failure.name})');
    } on Object catch (e, s) {
      AppLogger.recovered(e, s, 'Recitation could not keep a clip');
    }
  }

  /// Stops the saving ahead, for example when the queue changes.
  void cancelPrefetch() {
    _prefetchToken?.cancel();
    _prefetchToken = null;
  }
}
