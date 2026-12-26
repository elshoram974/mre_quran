import 'dart:async';
import 'dart:io';

import '../../../core/diagnostics/app_logger.dart';
import '../data/audio_host_health.dart';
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
/// person saved it, else streamed. The player keeps the parts that were heard
/// and plays them again without the network (D-256); nothing is fetched ahead.
///
/// Where such a reciter also has a file for each ayah, those stand in (D-258):
/// when the surah's recording cannot be had, and when the phone is offline and
/// only they are saved.
class RecitationSourceResolver {
  /// Creates a resolver over [store]. [clipOf] says where an item lies in its
  /// surah's recording; [ayahItemOf] which ayah's own file says the same.
  RecitationSourceResolver(
    this._store, {
    this.clipOf,
    this.ayahItemOf,
    this.online,
    this.keptWhole,
    this.forgetKept,
    this.mirrorOf,
    this.keeps,
    AudioHostHealth? health,
  }) : _health = health ?? AudioHostHealth();

  /// Where [item] lies in its surah's recording, for a reciter whose
  /// recordings are one for each surah.
  final Future<SurahClip?> Function(RecitationItem item)? clipOf;

  /// For a reciter with surah recordings who also has a file for each ayah:
  /// the item whose file says just what the given one says, or null when none
  /// does.
  final Future<RecitationItem?> Function(RecitationItem item)? ayahItemOf;

  /// Whether the phone has a connection; taken to have one when not told.
  final Future<bool> Function()? online;

  /// Whether the player kept the whole recording at a given address as it was
  /// heard.
  final Future<bool> Function(Uri url)? keptWhole;

  /// Drops what the player kept of the recording at a given address.
  final Future<void> Function(Uri url)? forgetKept;

  /// The second address of a surah recording, or null when it has none.
  final Uri? Function(Uri url)? mirrorOf;

  /// Whether what is listened to is kept on the phone; taken to be when not
  /// told.
  final Future<bool> Function()? keeps;

  final AudioHostHealth _health;

  /// Surah recordings their host does not have, or that would not play.
  final Set<Uri> _refused = <Uri>{};

  /// Under this, what a surah's recording says before its first ayah is not a
  /// basmala.
  static const Duration _shortestOpening = Duration(milliseconds: 1500);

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
  Future<void> discard(RecitationItem item, {bool basmala = false}) async {
    var (surah, ayah) = storeKey(item, basmala: basmala);
    // Without the surah's recording saved, what played was the ayah's file.
    final own = await _ownFileOf(item);
    if (own != null &&
        await _store.fileOf(item.reciterId, surah, ayah) == null) {
      (surah, ayah) = _ayahKey(own, basmala: basmala);
    }
    await _store.delete(item.reciterId, surah, ayah);
    // What was kept of the surah as it was heard may be what is broken.
    if (item.reciter.isSurahRecording) {
      for (final uri in _addressesOf(item)) {
        await forgetKept?.call(uri);
      }
    }
  }

  static (int surah, int ayah) _ayahKey(
    RecitationItem item, {
    bool basmala = false,
  }) {
    final file = ayahFileOf(item, basmala: basmala);
    return (file.surah, file.ayah);
  }

  Future<File?> _savedAyah(RecitationItem item, {bool basmala = false}) {
    final (surah, ayah) = _ayahKey(item, basmala: basmala);
    return _store.fileOf(item.reciterId, surah, ayah);
  }

  /// Whether [own]'s ayah file is saved, its basmala too when [basmala].
  Future<bool> _ayahSaved(RecitationItem own, {required bool basmala}) async {
    if (await _savedAyah(own) == null) return false;
    return !basmala || await _savedAyah(own, basmala: true) != null;
  }

  Future<RecitationItem?> _ownFileOf(RecitationItem item) async =>
      item.reciter.isSurahRecording && item.reciter.hasAyahClips
      ? ayahItemOf?.call(item)
      : null;

  bool _down(Uri recording) =>
      _refused.contains(recording) || _health.isDown(recording);

  /// Every address of [item]'s surah recording, its own first.
  List<Uri> _addressesOf(RecitationItem item) {
    final uri = recitationItemUri(item);
    return [uri, ?mirrorOf?.call(uri)];
  }

  /// The address [item]'s surah recording is streamed from: one heard to its
  /// end, else its own unless that will not serve and the second one may.
  Future<Uri> _streamUri(RecitationItem item) async {
    final addresses = _addressesOf(item);
    if (addresses.length == 1) return addresses.first;
    for (final uri in addresses) {
      if (await keptWhole?.call(uri) ?? false) return uri;
    }
    return addresses.firstWhere(
      (uri) => !_down(uri),
      orElse: () => addresses.first,
    );
  }

  /// Whether the whole of [item]'s surah recording was heard, and so plays
  /// from the phone though it was never saved as a file.
  Future<bool> _heardWhole(RecitationItem item) async {
    if (!item.reciter.isSurahRecording) return false;
    for (final uri in _addressesOf(item)) {
      if (await keptWhole?.call(uri) ?? false) return true;
    }
    return false;
  }

  /// The saved file of [item] (or its basmala), or null.
  Future<File?> savedFile(RecitationItem item, {bool basmala = false}) {
    final (surah, ayah) = storeKey(item, basmala: basmala);
    return _store.fileOf(item.reciterId, surah, ayah);
  }

  /// Whether everything [item] plays, its basmala too, is saved.
  Future<bool> isSaved(RecitationItem item) async {
    if (await savedFile(item) != null &&
        (!item.hasBasmala || await savedFile(item, basmala: true) != null)) {
      return true;
    }
    final own = await _ownFileOf(item);
    if (own != null && await _ayahSaved(own, basmala: item.hasBasmala)) {
      return true;
    }
    if (!await _heardWhole(item)) return false;
    // A basmala its recording does not say is a file of its own.
    return !item.hasBasmala ||
        own == null ||
        ((await clipOf?.call(item))?.start ?? Duration.zero) >=
            _shortestOpening ||
        await _savedAyah(own, basmala: true) != null;
  }

  /// The source to play [item] (or the basmala that opens it) from: its saved
  /// file, else its address (which is also saved in the background).
  ///
  /// [following] is what is to be heard right after it, once each. Those that
  /// go on in the same surah's recording are loaded with it, so the recitation
  /// is heard as it was recorded, not in pieces (D-257).
  Future<RecitationSource> resolve(
    RecitationItem item, {
    bool basmala = false,
    Iterable<RecitationItem> following = const <RecitationItem>[],
  }) async {
    if (item.reciter.isSurahRecording) {
      return _resolveSurah(item, basmala: basmala, following: following);
    }
    return _resolveAyah(item, basmala: basmala);
  }

  /// The source of [item]'s own ayah file, or of its basmala.
  Future<RecitationSource> _resolveAyah(
    RecitationItem item, {
    required bool basmala,
  }) async {
    final (surah, ayah) = _ayahKey(item, basmala: basmala);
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
    final uri = ayahItemUri(item, basmala: basmala);
    unawaited(_saveQuietly(item, uri, basmala));
    return NetworkRecitationSource(
      uri,
      skips: skips,
      start: start,
      end: end,
      lead: lead,
    );
  }

  /// What stands for a basmala that [item]'s reciter was given after its ayah
  /// was saved: nothing to hear, rather than a saved ayah needing the network.
  /// The basmala is saved for the next time.
  Future<RecitationSource?> _savedWithoutBasmala(RecitationItem item) async {
    if (!item.reciter.basmalaAddedLater) return null;
    final ayah = await _savedAyah(item);
    if (ayah == null) return null;
    unawaited(_saveQuietly(item, ayahItemUri(item, basmala: true), true));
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
    final uri = ayahItemUri(before);
    if (saved) {
      unawaited(_saveQuietly(before, uri, false));
      return null;
    }
    return RecitationLead(
      NetworkRecitationSource(uri, start: lead.start),
      length: lead.length,
    );
  }

  Future<RecitationSource> _resolveSurah(
    RecitationItem item, {
    required bool basmala,
    required Iterable<RecitationItem> following,
  }) async {
    final (surah, ayah) = storeKey(item);
    final file = await _store.fileOf(item.reciterId, surah, ayah);
    final own = await _ownFileOf(item);
    // The connection is only asked about where the ayah's own file is saved
    // and could stand in. A surah heard to its end plays from the phone
    // whatever its host does.
    if (file == null &&
        own != null &&
        (_down(recitationItemUri(item)) ||
            (await _ayahSaved(own, basmala: item.hasBasmala) &&
                !(await online?.call() ?? true))) &&
        !await _heardWhole(item)) {
      return _resolveAyah(own, basmala: basmala);
    }
    final ayahClip = await clipOf?.call(item);
    if (ayahClip == null) {
      // The reciter counts no ayah there (the Basmala of Al-Fatiha).
      throw const AyahAudioException(AyahAudioFailure.notFound);
    }
    // What opens the surah is what its recording says before the first ayah.
    final SurahClip clip = basmala
        ? (start: Duration.zero, end: ayahClip.start)
        : ayahClip;
    // A recording that says no basmala: the reciter's own file of it does.
    if (basmala &&
        own != null &&
        ayahClip.start < _shortestOpening &&
        (item.reciter.basmalaFile != null || item.reciter.basmalaInFirstAyah)) {
      return _resolveAyah(own, basmala: true);
    }
    var goesOn = false;
    var to = clip.end;
    for (final next in following) {
      if (to == null ||
          next.reciter != item.reciter ||
          next.surah != item.surah) {
        break;
      }
      final its = await clipOf?.call(next);
      if (its == null || its.start != to) break;
      goesOn = true;
      to = its.end;
    }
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
        start: clip.start,
        end: clip.end,
        goesOn: goesOn,
        loadedTo: goesOn ? to : null,
      );
    }
    return NetworkRecitationSource(
      await _streamUri(item),
      start: clip.start,
      end: clip.end,
      goesOn: goesOn,
      loadedTo: goesOn ? to : null,
    );
  }

  /// Gets [item] ready to be played again after a stream of it failed: saves
  /// its ayah file, or throws an [AyahAudioException], the reason it could not
  /// be played. For a recording of a whole surah only the answer of the server
  /// is asked for, which is that reason (the recording is saved when the
  /// person asks for it, not to recover); when the server will not give it and
  /// the reciter's ayah files or a second address can stand in, returns true
  /// and throws nothing.
  Future<bool> recover(RecitationItem item, {bool basmala = false}) async {
    if (!item.reciter.isSurahRecording) {
      await _saveAyah(item, basmala);
      return false;
    }
    final own = await _ownFileOf(item);
    final uri = await _streamUri(item);
    if (own != null && _down(uri)) {
      await _saveAyah(own, basmala);
      return false;
    }
    try {
      await _store.probe(uri);
    } on AyahAudioException catch (e) {
      final another = _addressesOf(item).any((a) => a != uri && !_down(a));
      if (own == null && !another) rethrow;
      final status = e.status;
      if (status == 404) {
        _refused.add(uri);
      } else if ((status != null && status >= 500) ||
          (status == null &&
              e.failure == AyahAudioFailure.network &&
              (await online?.call() ?? true))) {
        _health.failed(uri);
      } else {
        rethrow;
      }
      return true;
    }
    return false;
  }

  /// Gives up on the recording [item] is played from, when its ayah file or a
  /// second address can take its place. Whether one can.
  Future<bool> standIn(RecitationItem item) async {
    final uri = await _streamUri(item);
    if (_down(uri)) return false;
    if (await _ownFileOf(item) == null &&
        !_addressesOf(item).any((a) => a != uri && !_down(a))) {
      return false;
    }
    _refused.add(uri);
    return true;
  }

  Future<void> _saveAyah(RecitationItem item, bool basmala) async {
    final (surah, ayah) = _ayahKey(item, basmala: basmala);
    final uri = ayahItemUri(item, basmala: basmala);
    // Nothing is kept: that it can be had is enough, to stream it again.
    if (keeps != null && !await keeps!()) return _store.probe(uri);
    try {
      await _store.save(item.reciterId, surah, ayah, uri);
    } on AyahAudioException catch (e) {
      if (e.failure != AyahAudioFailure.storage) rethrow;
      // No room to keep it: that it can be had is enough, to stream it again.
      await _store.probe(uri);
    }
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
        if (keeps != null && !await keeps!()) return;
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
    if (keeps != null && !await keeps!()) return;
    final (surah, ayah) = _ayahKey(item, basmala: basmala);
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
