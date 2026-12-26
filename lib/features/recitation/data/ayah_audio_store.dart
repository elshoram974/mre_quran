import 'dart:async';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../domain/ayah_clip.dart';
import 'ayah_audio_fetcher.dart';
import 'heard_file.dart';

/// What one reciter has on the phone.
class StoredReciter {
  /// Creates the summary.
  const StoredReciter({
    required this.reciterId,
    required this.files,
    required this.bytes,
    required this.lastUsed,
  });

  /// The reciter.
  final String reciterId;

  /// How many ayah files are saved.
  final int files;

  /// Their total size.
  final int bytes;

  /// The most recent use of any of them.
  final DateTime lastUsed;
}

/// What one reciter has saved of one surah.
class StoredSurah {
  /// Creates the summary.
  const StoredSurah({
    required this.surah,
    required this.files,
    required this.bytes,
    required this.lastUsed,
  });

  /// The surah number, 1 to 114, or [AyahClip.basmalaSurah] (0) for the
  /// reciter's own basmala recording: show it as the basmala.
  final int surah;

  /// How many ayah files are saved.
  final int files;

  /// Their total size.
  final int bytes;

  /// The most recent use of any of them.
  final DateTime lastUsed;
}

/// The ayah recordings kept on the phone.
abstract interface class AyahAudioStore {
  /// The saved file of the ayah, or null when it is not saved.
  Future<File?> fileOf(String reciterId, int surah, int ayah);

  /// Downloads the ayah from [url] and keeps it; returns the saved file at
  /// once when it is already there. [onProgress] gets 0 to 1 when the size is
  /// known. Throws an [AyahAudioException] when it cannot.
  Future<File> save(
    String reciterId,
    int surah,
    int ayah,
    Uri url, {
    AyahAudioToken? token,
    void Function(double progress)? onProgress,
  });

  /// Asks for [url] and drops the answer at once: says whether the server
  /// would give it, without keeping or downloading anything. Completes when it
  /// would; throws an [AyahAudioException] saying why not.
  Future<void> probe(Uri url);

  /// Removes the saved file of the ayah, for example a broken one.
  Future<void> delete(String reciterId, int surah, int ayah);

  /// Stamps the ayah as used now, so [trim] keeps it longest.
  Future<void> markUsed(String reciterId, int surah, int ayah);

  /// The saved recordings of [reciterId], as (surah, ayah). One listing of the
  /// reciter's folder by file name.
  Future<Set<(int, int)>> savedFiles(String reciterId);

  /// Tells [changes] that files were saved by someone else (a download).
  void refresh();

  /// Removes these saved recordings of [reciterId].
  Future<void> deleteFiles(String reciterId, Iterable<(int, int)> files);

  /// How many ayahs of each surah are saved for [reciterId], by surah number
  /// (0 for the basmala recording). One listing of the reciter's folder by
  /// file name, without looking at any file.
  Future<Map<int, int>> savedCounts(String reciterId);

  /// What each reciter has saved, by reciter id.
  Future<List<StoredReciter>> reciters();

  /// What [reciterId] has saved, by surah number.
  Future<List<StoredSurah>> surahs(String reciterId);

  /// The size of everything saved.
  Future<int> totalBytes();

  /// Removes the saved ayahs of [surah] for [reciterId].
  Future<void> deleteSurah(String reciterId, int surah);

  /// Removes everything saved for [reciterId].
  Future<void> deleteReciter(String reciterId);

  /// Removes everything saved.
  Future<void> deleteAll();

  /// Removes the least recently used files until at most [maxBytes] remain,
  /// sparing the reciters in [keepReciters] and every file used or saved
  /// within [keepRecent] (what plays or was fetched ahead). Files [pinned] (the
  /// person's downloads) are never removed and do not count toward [maxBytes].
  /// Returns the bytes freed.
  Future<int> trim(
    int maxBytes, {
    Set<String> keepReciters = const {},
    Duration keepRecent = Duration.zero,
    bool Function(String reciterId, int surah, int ayah)? pinned,
  });

  /// Removes every file not used for [age], except the [pinned] ones. Returns
  /// the bytes freed.
  Future<int> trimOlderThan(
    Duration age, {
    bool Function(String reciterId, int surah, int ayah)? pinned,
  });

  /// Emits whenever files were saved or removed, so the cap can be kept and a
  /// page showing the sizes can refresh.
  Stream<void> get changes;

  /// Removes `.part` files left by downloads that died more than an hour ago.
  Future<void> cleanPartials();
}

/// Keeps ayahs as `<reciter>/<SSSAAA>.mp3` under the app's support folder,
/// away from the backup. A file is written beside its place and moved in only
/// once it is whole, so a broken download never counts as saved. The file's
/// modified time is its last use.
class FileAyahAudioStore implements AyahAudioStore {
  /// Creates the store. Tests pass [directory], a fake [fetcher], a [clock]
  /// and a short [idleTimeout].
  FileAyahAudioStore({
    this.fetcher = const HttpAyahAudioFetcher(),
    Future<Directory> Function()? directory,
    DateTime Function()? clock,
    this.idleTimeout = const Duration(seconds: 20),
  }) : _directory = directory ?? _supportFolder,
       _clock = clock ?? DateTime.now;

  /// Where files come from.
  final AyahAudioFetcher fetcher;

  /// How long a download may go without a byte before it fails as network.
  final Duration idleTimeout;
  final Future<Directory> Function() _directory;
  final DateTime Function() _clock;

  /// How old a `.part` file must be to count as abandoned.
  static const Duration _partialAge = Duration(hours: 1);

  static final RegExp _reciterId = RegExp(r'^[A-Za-z0-9_-]+$');

  static Future<Directory> _supportFolder() async {
    final support = await getApplicationSupportDirectory();
    return Directory('${support.path}/recitation');
  }

  late final Future<Directory> _folder = _directory();

  final StreamController<void> _changes = StreamController<void>.broadcast();

  @override
  Stream<void> get changes => _changes.stream;

  void _changed() {
    if (!_changes.isClosed) _changes.add(null);
  }

  /// Downloads in progress, by target path, so askers share one.
  final Map<String, _SharedDownload> _inFlight = {};

  /// [reciterId] when it is safe as a folder name, else throws.
  static String _checked(String reciterId) {
    if (!_reciterId.hasMatch(reciterId)) {
      throw ArgumentError.value(reciterId, 'reciterId', 'not a valid id');
    }
    return reciterId;
  }

  Future<File> _file(String reciterId, int surah, int ayah) async {
    final id = _checked(reciterId);
    final name = AyahClip(reciterId: id, surah: surah, ayah: ayah).fileName;
    return File('${(await _folder).path}/$id/$name');
  }

  /// Where the recording is saved, whether or not it is there.
  Future<File> targetOf(String reciterId, int surah, int ayah) =>
      _file(reciterId, surah, ayah);

  @override
  Future<File?> fileOf(String reciterId, int surah, int ayah) async {
    final file = await _file(reciterId, surah, ayah);
    final stat = await file.stat();
    if (stat.type != FileSystemEntityType.file) return null;
    if (stat.size == 0) {
      await file.delete();
      return null;
    }
    return file;
  }

  /// Saves the ayah. Askers of the same file share one download, which runs
  /// with the first asker's [onProgress]. An asker's [token] ends that asker's
  /// wait; the download itself stops only when every asker has cancelled.
  @override
  Future<File> save(
    String reciterId,
    int surah,
    int ayah,
    Uri url, {
    AyahAudioToken? token,
    void Function(double progress)? onProgress,
  }) async {
    const cancelled = AyahAudioException(AyahAudioFailure.cancelled);
    if (token?.isCancelled ?? false) throw cancelled;
    final existing = await fileOf(reciterId, surah, ayah);
    if (existing != null) return existing;
    if (token?.isCancelled ?? false) throw cancelled;
    final target = await _file(reciterId, surah, ayah);
    var shared = _inFlight[target.path];
    if (shared == null) {
      final created = shared = _SharedDownload();
      _inFlight[target.path] = created;
      created.future = _download(target, url, created.token, onProgress);
      unawaited(
        created.future.then<void>((_) {}, onError: (Object _) {}).whenComplete(
          () {
            // A block, so the removed entry is not waited on.
            if (identical(_inFlight[target.path], created)) {
              _inFlight.remove(target.path);
            }
          },
        ),
      );
    }
    shared.askers++;
    if (token == null) return shared.future;
    final running = shared;
    var left = false;
    unawaited(
      token.whenCancelled.then((_) {
        if (left) return;
        left = true;
        if (--running.askers == 0) running.token.cancel();
      }),
    );
    return Future.any([
      running.future,
      token.whenCancelled.then<File>((_) => throw cancelled),
    ]);
  }

  Future<File> _download(
    File target,
    Uri url,
    AyahAudioToken token,
    void Function(double progress)? onProgress,
  ) async {
    const cancelled = AyahAudioException(AyahAudioFailure.cancelled);
    final partial = File('${target.path}.part');
    IOSink? sink;
    StreamSubscription<List<int>>? subscription;
    try {
      // Made before the answer is awaited: a folder with nothing in it is
      // tidied away, and the first download of a reciter would lose its own.
      await partial.create(recursive: true);
      if (token.isCancelled) throw cancelled;
      final opening = fetcher.open(url, token: token);
      final AyahAudioResponse response;
      try {
        response = await Future.any([
          opening.timeout(idleTimeout),
          token.whenCancelled.then<AyahAudioResponse>((_) => throw cancelled),
        ]);
      } on Object {
        // The answer may still arrive: close its connection when it does.
        unawaited(
          opening.then<void>(
            (opened) => opened.body.listen(null).cancel(),
            onError: (Object _) {},
          ),
        );
        rethrow;
      }
      final out = sink = partial.openWrite();
      var received = 0;
      final total = response.contentLength;
      final finished = Completer<void>();
      void end([Object? error]) {
        if (finished.isCompleted) return;
        if (error == null) {
          finished.complete();
        } else {
          finished.completeError(error);
        }
      }

      // A full disk or a vanished folder surfaces here, not at `add`.
      unawaited(out.done.then<void>((_) {}, onError: end));
      // A stream that stalls is given up after [idleTimeout], and a cancel
      // stops it at once.
      subscription = response.body
          .timeout(idleTimeout)
          .listen(
            (chunk) {
              try {
                out.add(chunk);
              } on Object catch (error) {
                end(error);
                return;
              }
              received += chunk.length;
              if (total != null && total > 0) {
                onProgress?.call((received / total).clamp(0, 1));
              }
            },
            onError: end,
            onDone: end,
            cancelOnError: true,
          );
      unawaited(token.whenCancelled.then((_) => end(cancelled)));
      if (token.isCancelled) end(cancelled);
      await finished.future;
      await out.close();
      if (received == 0 || (total != null && received != total)) {
        throw const AyahAudioException(AyahAudioFailure.integrity);
      }
      await partial.rename(target.path);
      _changed();
      return target;
    } on Object catch (error) {
      // Not waited for: a connection still opening must not hold the answer.
      if (subscription != null) unawaited(subscription.cancel());
      await sink?.close().catchError((Object _) {});
      try {
        if (await partial.exists()) await partial.delete();
      } on FileSystemException {
        // The folder is gone; so is the partial.
      }
      throw error is TimeoutException || error is FileSystemException
          ? const AyahAudioException(AyahAudioFailure.network)
          : error;
    }
  }

  @override
  Future<void> probe(Uri url) async {
    final token = AyahAudioToken();
    try {
      final response = await fetcher
          .open(url, token: token)
          .timeout(idleTimeout);
      await response.body.listen(null).cancel();
    } on TimeoutException {
      throw const AyahAudioException(AyahAudioFailure.network);
    } finally {
      token.cancel();
    }
  }

  @override
  Future<void> delete(String reciterId, int surah, int ayah) async {
    await _deleteRecording(await _file(reciterId, surah, ayah));
    await _removeEmptyFolders();
    _changed();
  }

  @override
  Future<void> markUsed(String reciterId, int surah, int ayah) async {
    final file = await _file(reciterId, surah, ayah);
    if (await file.exists()) await file.setLastModified(_clock());
  }

  @override
  Future<Set<(int, int)>> savedFiles(String reciterId) async {
    final folder = Directory('${(await _folder).path}/${_checked(reciterId)}');
    if (!await folder.exists()) return <(int, int)>{};
    final files = <(int, int)>{};
    await for (final entity in folder.list()) {
      if (entity is! File) continue;
      final clip = AyahClip.parseFileName(reciterId, _baseName(entity.path));
      if (clip != null) files.add((clip.surah, clip.ayah));
    }
    return files;
  }

  @override
  void refresh() => _changed();

  @override
  Future<void> deleteFiles(String reciterId, Iterable<(int, int)> files) async {
    for (final (surah, ayah) in files) {
      await _deleteRecording(await _file(reciterId, surah, ayah));
    }
    await _removeEmptyFolders();
    _changed();
  }

  @override
  Future<Map<int, int>> savedCounts(String reciterId) async {
    final counts = <int, int>{};
    for (final (surah, _) in await savedFiles(reciterId)) {
      counts[surah] = (counts[surah] ?? 0) + 1;
    }
    return counts;
  }

  @override
  Future<List<StoredReciter>> reciters() async {
    final byReciter = <String, List<_Entry>>{};
    for (final entry in await _entries()) {
      (byReciter[entry.reciterId] ??= []).add(entry);
    }
    final ids = byReciter.keys.toList()..sort();
    return [
      for (final id in ids)
        StoredReciter(
          reciterId: id,
          files: byReciter[id]!.length,
          bytes: _bytes(byReciter[id]!),
          lastUsed: _latest(byReciter[id]!),
        ),
    ];
  }

  @override
  Future<List<StoredSurah>> surahs(String reciterId) async {
    final bySurah = <int, List<_Entry>>{};
    for (final entry in await _entries(reciterId: reciterId)) {
      (bySurah[entry.surah] ??= []).add(entry);
    }
    final numbers = bySurah.keys.toList()..sort();
    return [
      for (final number in numbers)
        StoredSurah(
          surah: number,
          files: bySurah[number]!.length,
          bytes: _bytes(bySurah[number]!),
          lastUsed: _latest(bySurah[number]!),
        ),
    ];
  }

  @override
  Future<int> totalBytes() async => _bytes(await _entries(heard: true));

  @override
  Future<void> deleteSurah(String reciterId, int surah) async {
    for (final entry in await _entries(reciterId: reciterId, heard: true)) {
      if (entry.surah == surah) await _deleteEntry(entry);
    }
    await _removeEmptyFolders();
    _changed();
  }

  @override
  Future<void> deleteReciter(String reciterId) async {
    final folder = Directory('${(await _folder).path}/${_checked(reciterId)}');
    if (await folder.exists()) await folder.delete(recursive: true);
    _changed();
  }

  @override
  Future<void> deleteAll() async {
    final root = await _folder;
    if (await root.exists()) await root.delete(recursive: true);
    _changed();
  }

  @override
  Future<int> trim(
    int maxBytes, {
    Set<String> keepReciters = const {},
    Duration keepRecent = Duration.zero,
    bool Function(String reciterId, int surah, int ayah)? pinned,
  }) async {
    final entries = [
      for (final entry in await _entries(heard: true))
        if (!(pinned?.call(entry.reciterId, entry.surah, entry.ayah) ?? false))
          entry,
    ];
    var total = _bytes(entries);
    var freed = 0;
    final newest = _clock().subtract(keepRecent);
    final candidates =
        entries
            .where(
              (entry) =>
                  !keepReciters.contains(entry.reciterId) &&
                  (keepRecent == Duration.zero ||
                      entry.modified.isBefore(newest)),
            )
            .toList()
          ..sort((a, b) => a.modified.compareTo(b.modified));
    for (final entry in candidates) {
      if (total <= maxBytes) break;
      await _deleteEntry(entry);
      total -= entry.bytes;
      freed += entry.bytes;
    }
    await _removeEmptyFolders();
    if (freed > 0) _changed();
    return freed;
  }

  @override
  Future<int> trimOlderThan(
    Duration age, {
    bool Function(String reciterId, int surah, int ayah)? pinned,
  }) async {
    final limit = _clock().subtract(age);
    var freed = 0;
    for (final entry in await _entries(heard: true)) {
      if (!entry.modified.isBefore(limit)) continue;
      if (pinned?.call(entry.reciterId, entry.surah, entry.ayah) ?? false) {
        continue;
      }
      await _deleteEntry(entry);
      freed += entry.bytes;
    }
    await _removeEmptyFolders();
    if (freed > 0) _changed();
    return freed;
  }

  @override
  Future<void> cleanPartials() async {
    final root = await _folder;
    if (!await root.exists()) return;
    final limit = _clock().subtract(_partialAge);
    await for (final entity in root.list(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.mp3.part')) continue;
      if (_inFlight.containsKey(
        entity.path.substring(0, entity.path.length - '.part'.length),
      )) {
        continue;
      }
      // Renamed to its ayah since it was listed: `stat` says so, where
      // `lastModified` would throw.
      final stat = await entity.stat();
      if (stat.type != FileSystemEntityType.notFound &&
          stat.modified.isBefore(limit)) {
        await _delete(entity);
      }
    }
    await _removeEmptyFolders();
  }

  Future<void> _delete(File file) async {
    try {
      await file.delete();
    } on PathNotFoundException {
      // Not there, or another call removed it first.
    }
  }

  /// Removes a saved recording, and what was only heard of it.
  Future<void> _deleteRecording(File target) async {
    await _delete(target);
    await _delete(File('${target.path}${HeardFile.suffix}'));
    await _delete(File('${target.path}${HeardFile.noteSuffix}'));
  }

  Future<void> _deleteEntry(_Entry entry) async {
    final path = entry.file.path;
    await _deleteRecording(
      File(
        path.endsWith(HeardFile.suffix)
            ? path.substring(0, path.length - HeardFile.suffix.length)
            : path,
      ),
    );
  }

  Future<void> _removeEmptyFolders() async {
    final root = await _folder;
    if (!await root.exists()) return;
    await for (final entity in root.list()) {
      if (entity is! Directory) continue;
      try {
        if (!await entity.list().isEmpty) continue;
        await entity.delete();
      } on FileSystemException {
        // A download put its file there meanwhile.
      }
    }
  }

  static String _baseName(String path) =>
      path.substring(path.lastIndexOf(RegExp(r'[/\\]')) + 1);

  static int _bytes(List<_Entry> entries) =>
      entries.fold(0, (sum, entry) => sum + entry.bytes);

  static DateTime _latest(List<_Entry> entries) => entries
      .map((entry) => entry.modified)
      .reduce((a, b) => a.isAfter(b) ? a : b);

  /// Every saved ayah file, of [reciterId] when given, and with [heard] what
  /// is kept of recordings only heard in part (D-252), which takes room but is
  /// not a saved file. `.part` and unknown files are skipped.
  Future<List<_Entry>> _entries({String? reciterId, bool heard = false}) async {
    if (reciterId != null) _checked(reciterId);
    final root = await _folder;
    if (!await root.exists()) return const [];
    final entries = <_Entry>[];
    await for (final folder in root.list()) {
      if (folder is! Directory) continue;
      final id = _baseName(folder.path);
      if (reciterId != null && id != reciterId) continue;
      await for (final entity in folder.list()) {
        if (entity is! File) continue;
        var name = _baseName(entity.path);
        final part = heard && name.endsWith(HeardFile.suffix);
        if (part) {
          name = name.substring(0, name.length - HeardFile.suffix.length);
        }
        final clip = AyahClip.parseFileName(id, name);
        if (clip == null) continue;
        final stat = await entity.stat();
        if (stat.type == FileSystemEntityType.notFound) continue;
        // The file of a part is as long as the last byte heard, not as what is
        // in it.
        final bytes = part
            ? (await HeardFile.open(File('${folder.path}/$name'))).ranges.bytes
            : stat.size;
        entries.add(
          _Entry(
            reciterId: id,
            surah: clip.surah,
            ayah: clip.ayah,
            file: entity,
            bytes: bytes,
            modified: stat.modified,
          ),
        );
      }
    }
    return entries;
  }
}

/// One saved ayah file.
class _Entry {
  const _Entry({
    required this.reciterId,
    required this.surah,
    required this.ayah,
    required this.file,
    required this.bytes,
    required this.modified,
  });

  final String reciterId;
  final int surah;
  final int ayah;
  final File file;
  final int bytes;
  final DateTime modified;
}

/// One download that several askers wait on.
class _SharedDownload {
  /// Stops the download; cancelled once every asker has cancelled.
  final AyahAudioToken token = AyahAudioToken();

  /// How many askers still wait.
  int askers = 0;

  late final Future<File> future;
}
