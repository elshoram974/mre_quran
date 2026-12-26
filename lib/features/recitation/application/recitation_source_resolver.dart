import 'dart:async';
import 'dart:io';

import '../../../core/diagnostics/app_logger.dart';
import '../data/ayah_audio_fetcher.dart';
import '../data/ayah_audio_store.dart';
import '../data/ayah_clip_url.dart';
import '../data/clip_cuts.dart';
import '../data/clip_skips.dart';
import '../domain/audio_download.dart';
import '../domain/clip_skip.dart';
import '../domain/recitation_item.dart';
import 'recitation_engine.dart';

/// Where an item lies in the recording of its surah: from [start] to [end],
/// null for the recording's end.
typedef SurahClip = ({Duration start, Duration? end});

/// Chooses where each item is played from, and keeps what is heard.
///
/// A saved file is always preferred. Otherwise the item streams, and the same
/// download is kept in the background so the next time it is local. The items
/// after the current one are saved ahead of time.
///
/// A reciter whose recordings are one for each surah (D-180) is the other way:
/// the recording is tens of megabytes, so it is played from the phone when the
/// person saved it, else streamed, and never kept or fetched ahead unasked.
class RecitationSourceResolver {
  /// Creates a resolver over [store]. [clipOf] says where an item lies in its
  /// surah's recording.
  RecitationSourceResolver(this._store, {this.clipOf, this.keepHeard});

  /// Gives the address that plays [url] while keeping what is heard of it as
  /// the recording named (D-252). Null where nothing is kept that way.
  final Future<Uri> Function(String reciterId, int surah, int ayah, Uri url)?
  keepHeard;

  /// Where [item] lies in its surah's recording, for a reciter whose
  /// recordings are one for each surah.
  final Future<SurahClip?> Function(RecitationItem item)? clipOf;

  /// How many items after the current one are saved ahead.
  static const int prefetchCount = 3;

  final AyahAudioStore _store;
  AyahAudioToken? _prefetchToken;

  /// The store's key of [item]'s ayah, or with [basmala] of the basmala that
  /// opens it ([audioFileOf]).
  static (int surah, int ayah) storeKey(
    RecitationItem item, {
    bool basmala = false,
  }) {
    final file = audioFileOf(item, basmala: basmala);
    return (file.surah, file.ayah);
  }

  /// Removes the saved file of [item] (or its basmala), for example when it
  /// will not play.
  Future<void> discard(RecitationItem item, {bool basmala = false}) {
    final (surah, ayah) = storeKey(item, basmala: basmala);
    return _store.delete(item.reciterId, surah, ayah);
  }

  /// The saved file of [item] (or its basmala), or null.
  Future<File?> savedFile(RecitationItem item, {bool basmala = false}) {
    final (surah, ayah) = storeKey(item, basmala: basmala);
    return _store.fileOf(item.reciterId, surah, ayah);
  }

  /// Whether everything [item] plays, its basmala too, is saved.
  Future<bool> isSaved(RecitationItem item) async {
    if (await savedFile(item) == null) return false;
    return !item.hasBasmala || await savedFile(item, basmala: true) != null;
  }

  /// The source to play [item] (or the basmala that opens it) from: its saved
  /// file, else its address (which is also saved in the background).
  Future<RecitationSource> resolve(
    RecitationItem item, {
    bool basmala = false,
  }) async {
    if (item.reciter.isSurahRecording) return _resolveSurah(item);
    final (surah, ayah) = storeKey(item, basmala: basmala);
    // What is cut or stepped over belongs to the ayah's file, never to a
    // basmala.
    final skips = basmala
        ? const <ClipSkip>[]
        : ClipSkips.of(item.reciterId, surah, ayah);
    final (:start, :end) = basmala
        ? ClipCuts.ofBasmala(item)
        : ClipCuts.of(item);
    final file = await _store.fileOf(item.reciterId, surah, ayah);
    if (basmala && file == null) {
      final silent = await _savedWithoutBasmala(item);
      if (silent != null) return silent;
    }
    final lead = basmala ? null : await _leadOf(item, saved: file != null);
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
      return FileRecitationSource(
        file.path,
        skips: skips,
        start: start,
        end: end,
        lead: lead,
      );
    }
    final uri = recitationItemUri(item, basmala: basmala);
    unawaited(_saveQuietly(item, uri, basmala));
    return NetworkRecitationSource(
      uri,
      skips: skips,
      start: start,
      end: end,
      lead: lead,
    );
  }

  /// The address to play [uri] from so that what is heard of it is kept, or
  /// [uri] itself where nothing keeps it.
  Future<Uri> _keptAsHeard(Uri uri, (String, int, int) file) async {
    try {
      return await keepHeard?.call(file.$1, file.$2, file.$3, uri) ?? uri;
    } on Object catch (e, s) {
      AppLogger.recovered(e, s, 'Recitation could not keep what is heard');
      return uri;
    }
  }

  /// What stands for a basmala that [item]'s reciter was given after its ayah
  /// was saved: nothing to hear, rather than a saved ayah needing the network.
  /// The basmala is saved for the next time.
  Future<RecitationSource?> _savedWithoutBasmala(RecitationItem item) async {
    if (!item.reciter.basmalaAddedLater) return null;
    final ayah = await savedFile(item);
    if (ayah == null) return null;
    unawaited(_saveQuietly(item, recitationItemUri(item, basmala: true), true));
    return FileRecitationSource(
      ayah.path,
      end: const Duration(milliseconds: 1),
    );
  }

  /// The first sound of [item]'s words, from the end of the file before it
  /// ([ClipCuts.lead]). When the item itself is [saved] and that file is not,
  /// the item plays without it rather than need the network, and the file is
  /// saved for the next time.
  Future<RecitationLead?> _leadOf(
    RecitationItem item, {
    required bool saved,
  }) async {
    final lead = ClipCuts.lead(item);
    if (lead == null) return null;
    final before = RecitationItem(
      reciter: item.reciter,
      surah: item.surah,
      ayah: lead.ayah,
    );
    final file = await _store.fileOf(item.reciterId, item.surah, lead.ayah);
    if (file != null) {
      return RecitationLead(
        FileRecitationSource(file.path, start: lead.start),
        length: lead.length,
      );
    }
    final uri = recitationItemUri(before);
    if (saved) {
      unawaited(_saveQuietly(before, uri, false));
      return null;
    }
    return RecitationLead(
      NetworkRecitationSource(uri, start: lead.start),
      length: lead.length,
    );
  }

  Future<RecitationSource> _resolveSurah(RecitationItem item) async {
    final clip = await clipOf?.call(item);
    if (clip == null) {
      // The reciter counts no ayah there (the Basmala of Al-Fatiha).
      throw const AyahAudioException(AyahAudioFailure.notFound);
    }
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
      return FileRecitationSource(file.path, start: clip.start, end: clip.end);
    }
    final uri = recitationItemUri(item);
    return NetworkRecitationSource(
      await _keptAsHeard(uri, (item.reciterId, surah, ayah)),
      start: clip.start,
      end: clip.end,
    );
  }

  /// Saves [item] and returns its file, or throws an [AyahAudioException]:
  /// the reason a stream could not be played. For a recording of a whole
  /// surah only the answer of the server is asked for, which is that reason:
  /// the recording is saved when the person asks for it, not to recover.
  Future<void> recover(RecitationItem item, {bool basmala = false}) {
    if (item.reciter.isSurahRecording) {
      return _store.probe(recitationItemUri(item));
    }
    final (surah, ayah) = storeKey(item, basmala: basmala);
    return _store.save(
      item.reciterId,
      surah,
      ayah,
      recitationItemUri(item, basmala: basmala),
    );
  }

  /// Saves the first [prefetchCount] of [upcoming] that are not saved yet
  /// (a basmala included), replacing the previous prefetch.
  void prefetch(List<RecitationItem> upcoming) {
    cancelPrefetch();
    final token = _prefetchToken = AyahAudioToken();
    for (final item in upcoming.take(prefetchCount)) {
      if (item.reciter.isSurahRecording) continue;
      unawaited(_prefetchOne(item, token));
    }
  }

  Future<void> _prefetchOne(RecitationItem item, AyahAudioToken token) async {
    for (final basmala in <bool>[if (item.hasBasmala) true, false]) {
      try {
        final (surah, ayah) = storeKey(item, basmala: basmala);
        if (await _store.fileOf(item.reciterId, surah, ayah) != null) continue;
        if (token.isCancelled) return;
        await _store.save(
          item.reciterId,
          surah,
          ayah,
          recitationItemUri(item, basmala: basmala),
          token: token,
        );
      } on AyahAudioException catch (e) {
        AppLogger.debug('Recitation: prefetch failed (${e.failure.name})');
      } on Object catch (e, s) {
        AppLogger.recovered(e, s, 'Recitation prefetch failed');
      }
    }
  }

  Future<void> _saveQuietly(RecitationItem item, Uri uri, bool basmala) async {
    final (surah, ayah) = storeKey(item, basmala: basmala);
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
