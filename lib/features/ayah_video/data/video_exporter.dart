import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/services.dart';

import '../domain/video_motion.dart';
import '../domain/video_sound.dart';
import '../domain/video_timeline.dart';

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

/// All the phone needs to make a video.
typedef VideoJob = ({
  /// The film or picture behind.
  String background,

  /// Whether it is a picture.
  bool isImage,

  /// The picture that stays over the background: the shade and the names.
  String still,
  List<VideoLinePicture> lines,
  List<VoicePart> voices,

  /// The sound of nature under the voices and what it is multiplied by; null
  /// for none. It goes round until the end.
  ({String path, double gain})? sound,
  int totalMs,

  /// Where the film is written.
  String output,
});

/// A background playing for the preview.
typedef VideoLoop = ({int texture, double width, double height});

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

  /// Plays the film at [path] round and round with no sound, for a
  /// `Texture`; the one playing before it stops.
  Future<VideoLoop> openLoop(String path);

  /// Stops the film of [openLoop].
  Future<void> closeLoop();
}

/// The phone's own video code (`AyahVideoChannel` in Kotlin and Swift).
class PlatformVideoExporter implements VideoExporter {
  /// Creates the exporter.
  PlatformVideoExporter() {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'progress') {
        _onProgress?.call((call.arguments as int) / 100);
      }
    });
  }

  static const MethodChannel _channel = MethodChannel(
    'net.mrecode.mre_quran/ayah_video',
  );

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
        'width': VideoMotion.width,
        'height': VideoMotion.height,
        'settleMs': VideoMotion.settleMs,
        'outMs': VideoMotion.outMs,
        'drop': VideoMotion.drop,
        'fadeMs': VideoMotion.fadeMs,
        'totalMs': job.totalMs,
        'background': job.background,
        'isImage': job.isImage,
        'still': job.still,
        'output': job.output,
        'sound': job.sound?.path,
        'soundGain': job.sound?.gain ?? 0.0,
        'soundFadeMs': VideoSound.fadeMs,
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
  Future<VideoLoop> openLoop(String path) async {
    try {
      final loop = (await _channel.invokeMapMethod<String, Object?>(
        'openLoop',
        path,
      ))!;
      return (
        texture: loop['texture']! as int,
        width: (loop['width']! as num).toDouble(),
        height: (loop['height']! as num).toDouble(),
      );
    } on PlatformException catch (error) {
      throw VideoExportException('${error.message}');
    }
  }

  @override
  Future<void> closeLoop() => _channel.invokeMethod<void>('closeLoop');
}
