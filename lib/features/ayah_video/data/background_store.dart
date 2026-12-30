import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/assets/app_assets.dart';
import '../../../core/config/app_config.dart';
import '../domain/video_background.dart';

/// Gives the bytes at an address, telling [onProgress] how many have come.
/// Injected so tests run offline.
typedef BackgroundFetch = Future<Uint8List> Function(
  Uri url,
  void Function(int bytes) onProgress,
);

/// A background that could not be had.
class BackgroundUnavailable implements Exception {
  /// Creates the exception.
  const BackgroundUnavailable(this.id);

  /// The background.
  final String id;

  @override
  String toString() => 'BackgroundUnavailable($id)';
}

/// The films of the backgrounds that are on the phone. One the app does not
/// ship is fetched the first time it is chosen, from the app's own host, kept
/// once it passes its checksum, and there with no network after that.
class BackgroundStore {
  /// Creates a store under [directory], fetching with [fetch].
  BackgroundStore({
    Future<Directory> Function()? directory,
    BackgroundFetch? fetch,
    AssetBundle? bundle,
  }) : _directory = directory ?? getApplicationSupportDirectory,
       _fetch = fetch ?? _download,
       _bundle = bundle ?? rootBundle;

  final Future<Directory> Function() _directory;
  final BackgroundFetch _fetch;
  final AssetBundle _bundle;
  final Map<String, Future<File>> _inFlight = {};

  static const Duration _patience = Duration(seconds: 20);

  Future<Directory> _folder() async =>
      Directory('${(await _directory()).path}/ayah_video_backgrounds');

  // The name carries the checksum, so a film that is changed is a new file.
  // It is named as on the host: what was downloaded before an id changed
  // (D-298) is still found.
  static String _nameOf(VideoBackground background) {
    final file = background.path.split('/').last;
    final name = file.substring(0, file.lastIndexOf('.'));
    return '$name-${background.sha256.substring(0, 12)}.mp4';
  }

  // Another film was once kept under a film's name (D-298): the size tells.
  static Future<bool> _whole(File file, VideoBackground background) async =>
      await file.exists() && await file.length() == background.bytes;

  /// The film of [background] when it can be played with no network.
  Future<File?> saved(VideoBackground background) async {
    final file = File('${(await _folder()).path}/${_nameOf(background)}');
    if (await _whole(file, background)) return file;
    return background.shipped ? get(background) : null;
  }

  /// The film of [background], fetched when it is not on the phone, with
  /// [onProgress] told from 0 to 1. Throws a [BackgroundUnavailable] when it
  /// cannot be had. Calls for the same one share a download.
  Future<File> get(
    VideoBackground background, {
    void Function(double progress)? onProgress,
  }) => _inFlight[background.id] ??= _get(background, onProgress).whenComplete(
    () {
      // Not returned: whenComplete would wait for it, which is this download.
      _inFlight.remove(background.id);
    },
  );

  Future<File> _get(
    VideoBackground background,
    void Function(double progress)? onProgress,
  ) async {
    final folder = await _folder();
    final file = File('${folder.path}/${_nameOf(background)}');
    if (await _whole(file, background)) return file;
    final bytes = background.shipped
        ? await _shippedBytes(background)
        : await _fetchedBytes(background, onProgress);
    await folder.create(recursive: true);
    final part = File('${file.path}.part');
    await part.writeAsBytes(bytes, flush: true);
    return part.rename(file.path);
  }

  Future<Uint8List> _shippedBytes(VideoBackground background) async {
    final data = await _bundle.load(AppAssets.videoLoop(background.id));
    final bytes = data.buffer.asUint8List(
      data.offsetInBytes,
      data.lengthInBytes,
    );
    if (sha256.convert(bytes).toString() != background.sha256) {
      throw BackgroundUnavailable(background.id);
    }
    return bytes;
  }

  Future<Uint8List> _fetchedBytes(
    VideoBackground background,
    void Function(double progress)? onProgress,
  ) async {
    final url = Uri.parse('${AppConfig.mediaBase}${background.path}');
    for (final address in AppConfig.mediaCandidates(url)) {
      try {
        final bytes = await _fetch(
          address,
          (got) => onProgress?.call((got / background.bytes).clamp(0, 1)),
        );
        if (sha256.convert(bytes).toString() == background.sha256) return bytes;
      } on IOException {
        // The second address is tried.
      } on TimeoutException {
        // Likewise.
      }
    }
    throw BackgroundUnavailable(background.id);
  }

  /// The size of what was downloaded; what the app ships is not counted, as
  /// deleting it frees nothing for long.
  Future<int> downloadedBytes(List<VideoBackground> all) async {
    var bytes = 0;
    for (final file in await _downloaded(all)) {
      bytes += await file.length();
    }
    return bytes;
  }

  /// Which of [all] were downloaded, by id.
  Future<Set<String>> downloadedIds(List<VideoBackground> all) async {
    final names = {
      for (final file in await _downloaded(all)) file.uri.pathSegments.last,
    };
    return {
      for (final background in all)
        if (names.contains(_nameOf(background))) background.id,
    };
  }

  Future<List<File>> _downloaded(List<VideoBackground> all) async {
    final folder = await _folder();
    if (!await folder.exists()) return const [];
    final listed = {
      for (final background in all) _nameOf(background): background,
    };
    final found = <File>[];
    await for (final entry in folder.list()) {
      if (entry is! File) continue;
      final background = listed[entry.uri.pathSegments.last];
      if (background != null) {
        // A film under another's name takes room and can never be played.
        if (!await _whole(entry, background)) {
          await entry.delete();
          continue;
        }
        if (background.shipped) continue;
      }
      found.add(entry);
    }
    return found;
  }

  /// Takes [background]'s film off the phone.
  Future<void> delete(VideoBackground background) async {
    final file = File('${(await _folder()).path}/${_nameOf(background)}');
    if (await file.exists()) await file.delete();
  }

  static Future<Uint8List> _download(
    Uri url,
    void Function(int bytes) onProgress,
  ) async {
    final client = HttpClient()..connectionTimeout = _patience;
    try {
      final request = await client.getUrl(url);
      final response = await request.close().timeout(_patience);
      if (response.statusCode != HttpStatus.ok) {
        throw HttpException('HTTP ${response.statusCode}', uri: url);
      }
      final bytes = BytesBuilder(copy: false);
      await for (final part in response.timeout(_patience)) {
        bytes.add(part);
        onProgress(bytes.length);
      }
      return bytes.takeBytes();
    } finally {
      client.close(force: true);
    }
  }
}
