import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../domain/video_schedule.dart';
import '../domain/video_sound.dart';
import '../data/video_exporter.dart';
import '../domain/ayah_video.dart';
import '../domain/made_video.dart';
import '../domain/video_timeline.dart';
import 'ayah_video_providers.dart';

/// The pictures of what lies over a video's background, drawn by the screen.
abstract interface class VideoPictures {
  /// What stays for the whole video, as a PNG.
  Future<Uint8List> stillImage();

  /// Each line as a PNG, with its letters' places in it.
  Stream<
    ({Uint8List png, double left, double top, double endMs, Float64List cells})
  >
  lineImages();

  /// What is laid over the video for a while, and the pictures of it, each
  /// layer naming its own by its place among them.
  Future<
    ({
      List<Uint8List> pictures,
      List<({int? picture, int? colour, LayerTime time, bool above})> layers,
    })
  >
  layers();

  /// The colour of the border, as an ARGB number; null when it has none.
  int? get borderColour;

  /// A picture of the whole video at its rest, over its background,
  /// for the lists.
  Future<Uint8List> cover();
}

/// Where the parts of a video are put while it is made. Tests override it.
final videoWorkFolderProvider = Provider<Future<Directory> Function()>(
  (ref) => getTemporaryDirectory,
);

/// How far the making of a video has come, 0 to 1; null while none is made.
final videoMakerProvider = NotifierProvider.autoDispose<VideoMaker, double?>(
  VideoMaker.new,
);

/// Makes videos, one at a time, and keeps them.
class VideoMaker extends Notifier<double?> {
  @override
  double? build() {
    final exporter = ref.watch(videoExporterProvider);
    // Leaving the screen stops what it was making.
    ref.onDispose(() {
      if (_making) exporter.cancel().ignore();
    });
    return null;
  }

  bool _making = false;
  bool _stopped = false;

  /// Makes the video of [design] and keeps it. Null when the person stopped
  /// it; throws when it could not be made.
  Future<MadeVideo?> make({
    required AyahVideoDesign design,
    required VideoTimeline timeline,
    required VideoPictures pictures,
    required List<SceneClip> scenes,
    required List<NatureSound> sounds,
  }) async {
    if (_making) return null;
    _making = true;
    _stopped = false;
    state = 0;
    final exporter = ref.read(videoExporterProvider);
    final store = ref.read(madeVideosStoreProvider);
    final work = Directory(
      '${(await ref.read(videoWorkFolderProvider)()).path}/ayah_video_work',
    );
    try {
      if (await work.exists()) await work.delete(recursive: true);
      await work.create(recursive: true);
      final still = File('${work.path}/still.png');
      await still.writeAsBytes(await pictures.stillImage());
      final lines = <VideoLinePicture>[];
      await for (final line in pictures.lineImages()) {
        final file = File('${work.path}/line${lines.length}.png');
        await file.writeAsBytes(line.png);
        lines.add((
          picture: file.path,
          left: line.left,
          top: line.top,
          endMs: line.endMs,
          cells: line.cells,
        ));
      }
      final over = await pictures.layers();
      for (final (i, png) in over.pictures.indexed) {
        await File('${work.path}/layer$i.png').writeAsBytes(png);
      }
      final draft = await store.draftPath();
      if (_stopped || !ref.mounted) return null;
      await exporter.export(
        (
          scenes: scenes,
          framing: design.framing,
          borderColour: pictures.borderColour,
          still: still.path,
          lines: lines,
          layers: [
            for (final layer in over.layers)
              (
                picture: layer.picture == null
                    ? null
                    : '${work.path}/layer${layer.picture}.png',
                colour: layer.colour,
                time: layer.time,
                above: layer.above,
              ),
          ],
          voices: timeline.parts,
          sounds: sounds,
          filmGain: VideoSound.filmGainOf(design.filmSound, design.sounds),
          totalMs: timeline.totalMs,
          output: draft,
        ),
        onProgress: (progress) {
          if (ref.mounted && _making) state = progress;
        },
      );
      final made = await store.keep(
        draft,
        design: design,
        still: await pictures.cover(),
        length: Duration(milliseconds: timeline.totalMs),
        at: DateTime.now(),
      );
      if (ref.mounted) ref.invalidate(madeVideosProvider);
      return made;
    } on VideoExportException catch (error) {
      if (error.cancelled) return null;
      rethrow;
    } finally {
      _making = false;
      if (ref.mounted) state = null;
      if (await work.exists()) await work.delete(recursive: true);
    }
  }

  /// Stops the video being made.
  Future<void> cancel() async {
    _stopped = true;
    await ref.read(videoExporterProvider).cancel();
  }
}
