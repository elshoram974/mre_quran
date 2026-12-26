import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/config/app_config.dart';
import '../../../core/downloads/checked_downloads.dart';
import '../../../core/downloads/system_downloader.dart';
import '../../../core/downloads/wanted_downloads.dart';
import '../domain/tafsir_book.dart';

/// Downloads a URL. Injected so tests run offline.
typedef TafsirFetch = Future<Uint8List> Function(Uri uri);

/// A surah of a tafsir that could not be had.
class TafsirDownloadException implements Exception {
  /// Creates the exception. [unreachable] says the server could not be
  /// reached: no internet, or a connection that dropped or timed out.
  const TafsirDownloadException(this.reason, {this.unreachable = false});

  /// Why.
  final String reason;

  /// Whether the server could not be reached.
  final bool unreachable;

  @override
  String toString() => 'TafsirDownloadException: $reason';
}

/// Keeps the classical tafsirs on the device.
///
/// A book's surah is downloaded the first time it is read, from
/// [AppConfig.mediaBase], checked against its SHA-256 in the catalogue and
/// kept as it came (gzip), so it is read offline after that. A file that
/// fails its checksum is never kept or shown. A whole book is handed to the
/// system, so it carries on when the app is closed.
class TafsirBookStore {
  /// Creates a store under [directory], downloading with [fetch].
  TafsirBookStore({
    Future<Directory> Function()? directory,
    TafsirFetch? fetch,
    this.downloads,
    this.wanted,
  }) : _directory = directory ?? getApplicationSupportDirectory,
       _fetch = fetch ?? download;

  final Future<Directory> Function() _directory;
  final TafsirFetch _fetch;
  final Map<String, Future<TafsirSurah>> _inFlight = {};

  /// What downloads a whole book.
  final CheckedDownloads? downloads;

  /// Where a book asked for is written down.
  final WantedDownloads? wanted;

  static const String _group = SystemDownloader.tafsirGroup;

  static String _key(TafsirBook book) => 'tafsir-${book.id}';

  /// How long the server may take to answer, and then between two parts of a
  /// file.
  static const Duration _patience = Duration(seconds: 20);

  /// Surah [surah] of [book]: from the device, else downloaded and kept.
  /// Calls for the same surah share one download.
  Future<TafsirSurah> surah(TafsirBook book, int surah) {
    final key = '${book.id}/$surah';
    return _inFlight[key] ??= _surah(book, surah).whenComplete(() {
      _inFlight.remove(key);
    });
  }

  /// The surahs of [book] kept on the device. A file is taken at its name,
  /// which carries its checksum; it is checked when it is read.
  Future<Set<int>> kept(TafsirBook book) async {
    final folder = await _folderOf(book);
    if (!await folder.exists()) return {};
    final names = {
      await for (final entry in folder.list()) entry.uri.pathSegments.last,
    };
    // One that arrived and was not yet checked is checked now.
    for (var surah = 1; surah <= book.files.length; surah++) {
      final name = _fileName(book, surah);
      if (names.contains('$name.arrived') &&
          await keepChecked(
            File('${folder.path}/$name'),
            book.files[surah - 1].sha256,
          )) {
        names.add(name);
      }
    }
    return {
      for (var surah = 1; surah <= book.files.length; surah++)
        if (names.contains(_fileName(book, surah))) surah,
    };
  }

  static String _path(TafsirBook book, int surah) =>
      'tafsir/${book.id}/${_fileName(book, surah)}';

  /// The surahs of [book] the system is still fetching.
  Future<Set<int>> fetching(TafsirBook book) async {
    final held = await downloads?.pending(_group) ?? const <String, String>{};
    return {
      for (var surah = 1; surah <= book.files.length; surah++)
        if (held.containsKey(_path(book, surah))) surah,
    };
  }

  /// Fetches [surahs] of [book], with a notification saying [notice], telling
  /// [onSaved] as each is kept. Those the system already holds are followed,
  /// not asked for again. Ends when every one has, with a
  /// [TafsirDownloadException] if one could not be had; or at once when
  /// [stopped] completes or the notification's Cancel is pressed, and what is
  /// left is then taken back.
  Future<void> downloadBook(
    TafsirBook book,
    List<int> surahs, {
    required DownloadNotice notice,
    required void Function(int surah) onSaved,
    required Future<void> stopped,
  }) async {
    Future<void> from(String base, List<int> surahs) => _downloadFrom(
      base,
      book,
      surahs,
      notice: notice,
      onSaved: onSaved,
      stopped: stopped,
    );
    try {
      await from(AppConfig.mediaBase, surahs);
    } on TafsirDownloadException {
      // What the media host would not give is asked of its other address.
      final here = await kept(book);
      final rest = [
        for (final surah in surahs)
          if (!here.contains(surah)) surah,
      ];
      if (rest.isNotEmpty) await from(AppConfig.mediaFallbackBase, rest);
    }
  }

  static Uri _address(String base, TafsirBook book, int surah) =>
      Uri.parse('${base}tafsir/${book.id}/$surah.json.gz');

  Future<void> _downloadFrom(
    String base,
    TafsirBook book,
    List<int> surahs, {
    required DownloadNotice notice,
    required void Function(int surah) onSaved,
    required Future<void> stopped,
  }) async {
    final system = downloads!;
    final asked = {for (final surah in surahs) _path(book, surah): surah};
    final left = <String, String>{};
    final early = <FileEvent>[];
    final ended = Completer<FileEnd?>();
    var handed = false;
    void end([FileEnd? failure]) {
      if (!ended.isCompleted) ended.complete(failure);
    }

    // One surah that cannot be had does not take the others with it.
    FileEnd? missed;
    void take(FileEvent event) {
      if (left[event.path] != event.id) return;
      // Cancel on the notification stops the whole book.
      if (event.end == FileEnd.cancelled) return end();
      left.remove(event.path);
      if (event.end == FileEnd.saved) {
        onSaved(asked[event.path]!);
      } else {
        missed ??= event.end;
      }
      if (left.isEmpty) end(missed);
    }

    final events = system.events(_group).listen((event) {
      if (event.end == null || !asked.containsKey(event.path)) return;
      handed ? take(event) : early.add(event);
    });
    unawaited(stopped.then((_) => end()));
    try {
      final held = await system.pending(_group);
      for (final path in asked.keys) {
        if (held[path] case final id?) left[path] = id;
      }
      CheckedFile file(String base, String path, int surah) => (
        url: _address(base, book, surah),
        path: path,
        sha256: book.files[surah - 1].sha256,
      );
      final missing = [
        for (final MapEntry(key: path, value: surah) in asked.entries)
          if (!left.containsKey(path)) file(base, path, surah),
      ];
      // The checksum is of the file itself.
      const headers = {HttpHeaders.acceptEncodingHeader: 'identity'};
      if (missing.isNotEmpty && !ended.isCompleted) {
        left.addAll(
          await system.start(_group, missing, notice, headers: headers),
        );
      }
      if (!ended.isCompleted) {
        await wanted?.keep(
          Wanted(
            key: _key(book),
            group: _group,
            // Asked again with the app closed, the two addresses take turns.
            files: [
              for (final MapEntry(key: path, value: surah) in asked.entries)
                [
                  file(AppConfig.mediaBase, path, surah),
                  file(AppConfig.mediaFallbackBase, path, surah),
                ],
            ],
            notice: notice,
            headers: headers,
            ids: [...left.values],
          ),
        );
      }
      handed = true;
      early.forEach(take);
      if (left.isEmpty) end(missed);
      final failure = await ended.future;
      // Kept written down only while the server cannot be had.
      if (failure != FileEnd.unreachable && failure != FileEnd.busy) {
        await wanted?.forget(_key(book));
      }
      if (failure != null) {
        throw TafsirDownloadException(
          failure.name,
          unreachable: failure == FileEnd.unreachable,
        );
      }
    } finally {
      unawaited(events.cancel());
      if (left.isNotEmpty) await system.cancel(left.values);
    }
  }

  /// Deletes every surah of [book] from the device.
  Future<void> delete(TafsirBook book) async {
    await wanted?.forget(_key(book));
    final folder = await _folderOf(book);
    if (await folder.exists()) await folder.delete(recursive: true);
  }

  Future<Directory> _folderOf(TafsirBook book) async =>
      Directory('${(await _directory()).path}/tafsir/${book.id}');

  // Named by its checksum too, so a rebuilt book is downloaded again.
  static String _fileName(TafsirBook book, int surah) =>
      '$surah-${book.files[surah - 1].sha256.substring(0, 12)}.json.gz';

  Future<TafsirSurah> _surah(TafsirBook book, int surah) async {
    final expected = book.files[surah - 1].sha256;
    final folder = await _folderOf(book);
    final kept = File('${folder.path}/${_fileName(book, surah)}');
    if (await kept.exists()) {
      final read = await _read(await kept.readAsBytes(), expected);
      if (read != null) return read;
      await kept.delete();
    }
    final (bytes, read) = await _fetchChecked(
      _address(AppConfig.mediaBase, book, surah),
      expected,
    );
    await folder.create(recursive: true);
    final part = File('${kept.path}.part');
    await part.writeAsBytes(bytes, flush: true);
    await part.rename(kept.path);
    return read;
  }

  /// The file at [url], as it came and as read, from the first of its
  /// addresses that gives the one with [expected] as its SHA-256.
  Future<(Uint8List, TafsirSurah)> _fetchChecked(
    Uri url,
    String expected,
  ) async {
    TafsirDownloadException? failure;
    for (final address in AppConfig.mediaCandidates(url)) {
      try {
        final bytes = await _fetch(address);
        final read = await _read(bytes, expected);
        if (read != null) return (bytes, read);
        failure ??= const TafsirDownloadException('checksum mismatch');
      } on TafsirDownloadException catch (error) {
        failure ??= error;
      }
    }
    throw failure!;
  }

  /// The surah in [bytes], off the main isolate; null when their SHA-256 is
  /// not [expected]. Static, so the isolate is never sent the store.
  static Future<TafsirSurah?> _read(Uint8List bytes, String expected) =>
      Isolate.run(() {
        if (sha256.convert(bytes).toString() != expected) return null;
        return TafsirSurah.fromJson(
          jsonDecode(utf8.decode(gzip.decode(bytes))) as Map<String, Object?>,
        );
      });

  /// Downloads [uri] as the server holds it.
  static Future<Uint8List> download(Uri uri) async {
    final client = HttpClient()
      // The checksum is of the file itself, not of what a transfer encoding
      // would be undone to.
      ..autoUncompress = false
      ..connectionTimeout = _patience;
    try {
      final request = await client.getUrl(uri);
      request.headers.set(HttpHeaders.acceptEncodingHeader, 'identity');
      final response = await request.close().timeout(_patience);
      if (response.statusCode != HttpStatus.ok) {
        throw TafsirDownloadException('HTTP ${response.statusCode}');
      }
      final bytes = BytesBuilder(copy: false);
      await for (final chunk in response.timeout(_patience)) {
        bytes.add(chunk);
      }
      return bytes.takeBytes();
    } on TafsirDownloadException {
      rethrow;
    } on Exception catch (error) {
      throw TafsirDownloadException('${error.runtimeType}', unreachable: true);
    } finally {
      client.close(force: true);
    }
  }
}
