import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/config/app_config.dart';
import '../domain/video_filter.dart';
import '../domain/video_motion.dart';
import '../domain/video_schedule.dart';
import '../domain/video_shape.dart';
import '../domain/video_sound.dart';
import '../domain/video_timeline.dart';
import '../domain/video_view.dart';

/// A line of the ayahs as a picture, for the phone to lay over the
/// background: where its picture stands, when it goes, and its letters, five
/// numbers each (left, top, right and bottom in the picture, and when it
/// starts to come down).
typedef VideoLinePicture = ({
  String picture,
  double left,
  double top,
  double endMs,
  Float64List cells,
});

/// Something laid over the video for a while: a [picture], or else a solid
/// [colour]; [above] the words, or under them and over the background.
typedef VideoLayer = ({
  String? picture,
  int? colour,
  LayerTime time,
  bool above,
});

/// A picture, or a film from [startMs] to [endMs]; an [endMs] of 0 is all of
/// it. A picture stays from the one to the other.
typedef SceneClip = ({
  String path,
  bool isImage,
  int startMs,
  int endMs,
  VideoView view,
  double speed,
});

/// Where an open film is, and whether it is playing or over.
typedef VideoState = ({int ms, int totalMs, bool playing, bool ended});

/// All the phone needs to make a video.
typedef VideoJob = ({
  /// What is behind, one after the other and round again until the end.
  List<SceneClip> scenes,

  /// How they stand in the video.
  VideoFraming framing,

  /// The colour of the border, as an ARGB number; null when it has none.
  int? borderColour,

  /// The picture that stays over the background: the shade and the names.
  String still,
  List<VideoLinePicture> lines,

  /// The changes between clips and the texts written for a while.
  List<VideoLayer> layers,
  List<VoicePart> voices,

  /// The sounds of nature under the voices. Each goes round until the end.
  List<NatureSound> sounds,

  /// What the films' own sound is multiplied by; 0 for none.
  double filmGain,
  int totalMs,

  /// Where the film is written.
  String output,
});

/// A film playing in a `Texture`, as large as it is seen; the texture itself is
/// to be turned [turns] quarters of a circle to stand upright.
typedef VideoLoop = ({int texture, double width, double height, int turns});

/// Where a saved video went.
enum SavedPlace {
  /// The phone's Downloads folder.
  downloads,

  /// Where the phone's own code keeps videos, or where the person picked.
  phone,
}

/// The phone's Download folder, for an app installed before its own code saved
/// there and brought here by a patch: Android 11 and later lets it put a new
/// file there by its path, with no permission. Null on other systems.
/// path_provider names only the app's own folders, so it is found from the
/// outer one of those.
Future<Directory?> publicDownloads() async {
  if (defaultTargetPlatform != TargetPlatform.android) return null;
  try {
    final own = (await getExternalStorageDirectory())?.path;
    final at = own?.indexOf('/Android/') ?? -1;
    return at < 0 ? null : Directory('${own!.substring(0, at)}/Download');
  } on MissingPluginException {
    return null;
  } on PlatformException {
    return null;
  }
}

/// How the making of a video ended without one.
class VideoExportException implements Exception {
  /// Creates the exception. [cancelled] when the person stopped it.
  const VideoExportException(this.reason, {this.cancelled = false});

  /// Why, for the crash reports.
  final String reason;

  /// Whether the person stopped it.
  final bool cancelled;

  @override
  String toString() => 'VideoExportException: $reason';
}

/// Makes the films and plays the backgrounds. Tests replace it.
abstract interface class VideoExporter {
  /// Whether this build of the app can make videos.
  Future<bool> isSupported();

  /// Makes [job], telling [onProgress] from 0 to 1. Throws a
  /// [VideoExportException] when it could not.
  Future<void> export(
    VideoJob job, {
    void Function(double progress)? onProgress,
  });

  /// Stops the video being made.
  Future<void> cancel();

  /// Writes what [voices] say, one after another, as an MP4 sound at [output].
  /// Throws a [VideoExportException] when it could not.
  Future<void> exportAudio(List<VoicePart> voices, String output);

  /// Plays the film at [path] (a file, or an https address still on its
  /// way), from [startMs] to [endMs] (0: its end), for a `Texture`; the one
  /// playing before it stops. A background is silent and goes round; a video
  /// watched has its [sound] and ends.
  Future<VideoLoop> openLoop(
    String path, {
    int startMs = 0,
    int endMs = 0,
    bool sound = false,
    bool loop = true,
    double speed = 1,
  });

  /// Whether this phone's app can show a film faster or slower: false in one
  /// installed before it could, which a patch cannot teach it.
  Future<bool> hasSpeeds();

  /// Stops the film of [openLoop]; only the one of [texture] when given, so
  /// that a screen never stops another's.
  Future<void> closeLoop([int? texture]);

  /// How the open film is playing; null when none is.
  Future<VideoState?> videoState();

  /// Plays or pauses the open film; played when over, it starts again.
  Future<void> playVideo(bool playing);

  /// Moves the open film to [ms].
  Future<void> seekVideo(int ms);

  /// Saves the video at [path] as [name] where the phone's other apps find
  /// it, in Downloads where the phone allows, and says where; null when the
  /// person chose not to. Fails with a [VideoExportException].
  Future<SavedPlace?> saveToPhone(String path, String name);

  /// How long the film at [path] is, in milliseconds; null when the phone
  /// cannot play it.
  Future<int?> filmLength(String path);

  /// The film at [path] as it is at [ms], a JPEG no longer than [side] on its
  /// longer side, small unless asked; null when the phone cannot give one.
  Future<Uint8List?> filmFrame(String path, int ms, {int? side});
}

/// The phone's own video code (`AyahVideoChannel` in Kotlin and Swift).
class PlatformVideoExporter implements VideoExporter {
  /// Creates the exporter; [downloads] is the folder written into by a phone
  /// whose own code cannot save there.
  PlatformVideoExporter({this._downloads = publicDownloads}) {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'progress') {
        _onProgress?.call((call.arguments as int) / 100);
      }
    });
  }

  static const MethodChannel _channel = MethodChannel(
    'net.mrecode.mre_quran/ayah_video',
  );

  final Future<Directory?> Function() _downloads;

  void Function(double progress)? _onProgress;

  @override
  Future<bool> isSupported() async {
    try {
      return await _channel.invokeMethod<bool>('isSupported') ?? false;
    } on MissingPluginException {
      // An app installed before there were videos, brought here by a patch.
      return false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<void> export(
    VideoJob job, {
    void Function(double progress)? onProgress,
  }) async {
    _onProgress = onProgress;
    try {
      await _channel.invokeMethod<void>('export', {
        'width': job.framing.shape.width,
        'height': job.framing.shape.height,
        // 'none', 'whole', or else a frame, whose colour is null when glass.
        // Cut corners are a black frame that takes all the room.
        'border': job.framing.cut
            ? VideoBorder.black.name
            : job.framing.border.name,
        'borderColour': job.borderColour,
        'inner': job.framing.cut ? 1.0 : job.framing.inner,
        // Null when the colours are left as they are.
        'filter': switch (videoColourMatrix(
          job.framing.filter,
          job.framing.adjust,
        )) {
          final List<double> matrix => Float64List.fromList(matrix),
          null => null,
        },
        'corner': job.framing.corner,
        'blur': VideoFrames.blur,
        'dim': VideoFrames.dim,
        'settleMs': VideoMotion.settleMs,
        'outMs': VideoMotion.outMs,
        'drop': VideoMotion.drop,
        'fadeMs': VideoMotion.fadeMs,
        'totalMs': job.totalMs,
        'scenes': [
          for (final scene in job.scenes)
            {
              'path': scene.path,
              'isImage': scene.isImage,
              'startMs': scene.startMs,
              'endMs': scene.endMs,
              'speed': scene.speed,
              'zoom': scene.view.zoom,
              'x': scene.view.x,
              'y': scene.view.y,
            },
        ],
        'still': job.still,
        'layers': [
          for (final layer in job.layers)
            {
              'picture': layer.picture,
              'colour': layer.colour,
              'startMs': layer.time.startMs,
              'endMs': layer.time.endMs,
              'inMs': layer.time.inMs,
              'outMs': layer.time.outMs,
              'move': layer.time.move.name,
              'above': layer.above,
            },
        ],
        'output': job.output,
        'sounds': [
          for (final sound in job.sounds)
            {'path': sound.path, 'gain': sound.gain},
        ],
        'soundFadeMs': VideoSound.fadeMs,
        'filmGain': job.filmGain,
        'lines': [
          for (final line in job.lines)
            {
              'picture': line.picture,
              'left': line.left,
              'top': line.top,
              'endMs': line.endMs,
              'cells': line.cells,
            },
        ],
        'voices': [
          for (final voice in job.voices)
            {
              'path': voice.path,
              'startMs': voice.startMs,
              'endMs': voice.endMs,
            },
        ],
      });
    } on PlatformException catch (error) {
      throw VideoExportException(
        '${error.message} ${error.details ?? ''}'.trim(),
        cancelled: error.code == 'cancelled',
      );
    } finally {
      _onProgress = null;
    }
  }

  @override
  Future<void> cancel() => _channel.invokeMethod<void>('cancel');

  @override
  Future<void> exportAudio(List<VoicePart> voices, String output) async {
    try {
      await _channel.invokeMethod<void>('exportAudio', {
        'voices': [
          for (final voice in voices)
            {
              'path': voice.path,
              'startMs': voice.startMs,
              'endMs': voice.endMs,
            },
        ],
        'output': output,
      });
    } on PlatformException catch (error) {
      throw VideoExportException(
        '${error.message}',
        cancelled: error.code == 'cancelled',
      );
    }
  }

  @override
  Future<VideoLoop> openLoop(
    String path, {
    int startMs = 0,
    int endMs = 0,
    bool sound = false,
    bool loop = true,
    double speed = 1,
  }) async {
    try {
      final opened = (await _channel.invokeMapMethod<String, Object?>(
        'openLoop',
        {
          'path': path,
          'startMs': startMs,
          'endMs': endMs,
          'sound': sound,
          'loop': loop,
          'speed': speed,
        },
      ))!;
      return (
        texture: opened['texture']! as int,
        turns: opened['turns'] as int? ?? 0,
        width: (opened['width']! as num).toDouble(),
        height: (opened['height']! as num).toDouble(),
      );
    } on PlatformException catch (error) {
      throw VideoExportException('${error.message}');
    }
  }

  @override
  Future<void> closeLoop([int? texture]) =>
      _channel.invokeMethod<void>('closeLoop', texture);

  @override
  Future<VideoState?> videoState() async {
    final state = await _channel.invokeMapMethod<String, Object?>('videoState');
    return state == null
        ? null
        : (
            ms: state['ms']! as int,
            totalMs: state['total']! as int,
            playing: state['playing']! as bool,
            ended: state['ended']! as bool,
          );
  }

  @override
  Future<void> playVideo(bool playing) =>
      _channel.invokeMethod<void>('playVideo', playing);

  @override
  Future<void> seekVideo(int ms) =>
      _channel.invokeMethod<void>('seekVideo', ms);

  @override
  Future<SavedPlace?> saveToPhone(String path, String name) async {
    final video = {
      'path': path,
      'name': name,
      // The app's own folder there.
      'folder': AppConfig.name,
    };
    try {
      try {
        final place = await _channel.invokeMethod<String>(
          'saveToDownloads',
          video,
        );
        return SavedPlace.values.asNameMap()[place];
      } on MissingPluginException {
        // An iPhone, or an Android install from before its code saved into
        // Downloads.
        if (await _download(path, name)) return SavedPlace.downloads;
        final saved = await _channel.invokeMethod<bool>('saveToPhone', video);
        return saved ?? false ? SavedPlace.phone : null;
      }
    } on PlatformException catch (error) {
      throw VideoExportException('${error.message}');
    }
  }

  /// Copies the video into Downloads; false where the phone refuses it
  /// (Android 10 and older), with nothing left there.
  Future<bool> _download(String path, String name) async {
    final downloads = await _downloads();
    if (downloads == null) return false;
    final file = File('${downloads.path}/${AppConfig.name}/$name');
    try {
      await file.parent.create(recursive: true);
      await File(path).copy(file.path);
      return true;
    } on FileSystemException {
      try {
        await file.delete();
      } on FileSystemException {
        // Nothing was made.
      }
      return false;
    }
  }

  @override
  Future<bool> hasSpeeds() async {
    try {
      return await _channel.invokeMethod<bool>('hasSpeeds') ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<int?> filmLength(String path) =>
      _channel.invokeMethod<int>('filmLength', path);

  @override
  Future<Uint8List?> filmFrame(String path, int ms, {int? side}) =>
      _channel.invokeMethod<Uint8List>('filmFrame', {
        'path': path,
        'ms': ms,
        'side': side,
      });
}
