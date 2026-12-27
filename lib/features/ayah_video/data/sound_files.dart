import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/assets/app_assets.dart';
import '../domain/video_sound.dart';

/// Puts the sounds the app ships where the phone's own players can read them.
class SoundFiles {
  /// Creates it, writing under [directory].
  SoundFiles({Future<Directory> Function()? directory, AssetBundle? bundle})
    : _directory = directory ?? getTemporaryDirectory,
      _bundle = bundle ?? rootBundle;

  final Future<Directory> Function() _directory;
  final AssetBundle _bundle;

  /// The path of [sound].
  Future<String> pathOf(VideoSound sound) async {
    final data = await _bundle.load(AppAssets.videoSound(sound.name));
    final file = File(
      '${(await _directory()).path}/ayah_video_${sound.name}.m4a',
    );
    // An update of the app may bring another recording of the same name.
    if (await file.exists() && await file.length() == data.lengthInBytes) {
      return file.path;
    }
    final part = File('${file.path}.part');
    await part.writeAsBytes(
      data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
      flush: true,
    );
    return (await part.rename(file.path)).path;
  }
}
