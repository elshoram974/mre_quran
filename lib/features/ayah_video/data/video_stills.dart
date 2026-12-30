import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../../core/assets/app_assets.dart';
import '../../../core/config/app_config.dart';
import '../domain/video_background.dart';

/// The small picture of the background [id]: the app's own, or, where the
/// installed app is older than the picture, the one beside the film on the
/// media host (D-298). The two that can be missing are photographs, so there
/// is no drawing of them; offline the caller's error picture shows.
ImageProvider videoStill(String id) => _VideoStill(id);

/// The bytes of [videoStill], for a painter of its own.
Future<ui.ImmutableBuffer> videoStillBuffer(String id) async {
  try {
    return await ui.ImmutableBuffer.fromAsset(AppAssets.videoStill(id));
  } on Object {
    final path = VideoBackground.posterPath(id);
    if (path == null) rethrow;
    return ui.ImmutableBuffer.fromUint8List(await _poster(path));
  }
}

Future<Uint8List> _poster(String path) async {
  final url = Uri.parse('${AppConfig.mediaBase}$path');
  Object? failure;
  for (final address in AppConfig.mediaCandidates(url)) {
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 10);
    try {
      final response = await (await client.getUrl(address)).close();
      if (response.statusCode != HttpStatus.ok) {
        throw HttpException('${response.statusCode}', uri: address);
      }
      return await consolidateHttpClientResponseBytes(response);
    } on IOException catch (e) {
      failure = e;
    } finally {
      client.close();
    }
  }
  throw failure!;
}

@immutable
class _VideoStill extends ImageProvider<_VideoStill> {
  const _VideoStill(this.id);

  final String id;

  @override
  Future<_VideoStill> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture<_VideoStill>(this);

  @override
  ImageStreamCompleter loadImage(
    _VideoStill key,
    ImageDecoderCallback decode,
  ) =>
      MultiFrameImageStreamCompleter(
        codec: videoStillBuffer(id).then(decode),
        scale: 1,
      )..addEphemeralErrorListener((_, _) {
        // Asked again the next time, when the network may be back.
        PaintingBinding.instance.imageCache.evict(key);
      });

  @override
  bool operator ==(Object other) => other is _VideoStill && other.id == id;

  @override
  int get hashCode => id.hashCode;
}
