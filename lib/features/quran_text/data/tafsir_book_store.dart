import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/config/app_config.dart';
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
/// fails its checksum is never kept or shown.
class TafsirBookStore {
  /// Creates a store under [directory], downloading with [fetch].
  TafsirBookStore({Future<Directory> Function()? directory, TafsirFetch? fetch})
    : _directory = directory ?? getApplicationSupportDirectory,
      _fetch = fetch ?? download;

  final Future<Directory> Function() _directory;
  final TafsirFetch _fetch;
  final Map<String, Future<TafsirSurah>> _inFlight = {};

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

  Future<TafsirSurah> _surah(TafsirBook book, int surah) async {
    final expected = book.files[surah - 1].sha256;
    final folder = '${(await _directory()).path}/tafsir/${book.id}';
    // Named by its checksum too, so a rebuilt book is downloaded again.
    final kept = File('$folder/$surah-${expected.substring(0, 12)}.json.gz');
    if (await kept.exists()) {
      final read = await _read(await kept.readAsBytes(), expected);
      if (read != null) return read;
      await kept.delete();
    }
    final bytes = await _fetch(
      Uri.parse('${AppConfig.mediaBase}tafsir/${book.id}/$surah.json.gz'),
    );
    final read = await _read(bytes, expected);
    if (read == null) throw const TafsirDownloadException('checksum mismatch');
    await Directory(folder).create(recursive: true);
    final part = File('${kept.path}.part');
    await part.writeAsBytes(bytes, flush: true);
    await part.rename(kept.path);
    return read;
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
