import 'dart:math' as math;

import '../data/video_exporter.dart';
import '../domain/own_clip.dart';
import '../domain/video_schedule.dart';
import '../domain/video_timeline.dart';

/// A stretch of a video, sent as a video of its own.
typedef VideoPart = ({int fromMs, int toMs});

/// The lengths a video may be cut into, in seconds.
const List<int> videoPartSeconds = [15, 30, 60, 90];

/// [timeline] cut into parts no longer than [mostMs]: at the end of an ayah
/// where one falls late enough, else between two words, and only within a
/// word that is longer than a part.
List<VideoPart> videoParts(VideoTimeline timeline, int mostMs) {
  final total = timeline.totalMs;
  final ayahs = [for (final word in timeline.ayahStarts) timeline.starts[word]]
    ..sort();
  final parts = <VideoPart>[];
  var from = 0;
  while (total - from > mostMs) {
    // Not so early that the video is cut into crumbs.
    int? latest(List<int> starts) {
      int? found;
      for (final start in starts) {
        final at = start - _before;
        if (at > from + mostMs ~/ 3 && at <= from + mostMs) found = at;
      }
      return found;
    }

    final to = latest(ayahs) ?? latest(timeline.starts) ?? from + mostMs;
    parts.add((fromMs: from, toMs: to));
    from = to;
  }
  parts.add((fromMs: from, toMs: total));
  return parts;
}

/// A part ends just before the next word is heard.
const int _before = 40;

/// The job that makes [part] of the video [job] makes whole, written to
/// [output]. [clips] are the person's own, empty over one of the app's
/// backgrounds.
VideoJob videoPartOf(
  VideoJob job,
  VideoPart part, {
  required List<OwnClip> clips,
  required String output,
}) {
  final (:fromMs, :toMs) = part;
  final length = toMs - fromMs;
  var shown = 0.0;
  final lines = <VideoLinePicture>[];
  for (final line in job.lines) {
    // Each line is there from the end of the one before it.
    if (line.endMs > fromMs && shown < toMs) {
      lines.add((
        picture: line.picture,
        left: line.left,
        top: line.top,
        endMs: math.min(line.endMs - fromMs, length.toDouble()),
        cells: line.cells.sublist(0)
          ..setAll(0, [
            for (final (i, value) in line.cells.indexed)
              i % 5 == 4 ? value - fromMs : value,
          ]),
      ));
    }
    shown = line.endMs;
  }
  return (
    scenes: clips.isEmpty
        ? job.scenes
        : _scenes(job.scenes, clips, job.totalMs, part),
    framing: job.framing,
    borderColour: job.borderColour,
    still: job.still,
    lines: lines,
    layers: [
      for (final layer in job.layers)
        if (layer.time.endMs > fromMs && layer.time.startMs < toMs)
          (
            picture: layer.picture,
            colour: layer.colour,
            time: LayerTime(
              startMs: math.max(0, layer.time.startMs - fromMs),
              endMs: math.min(length, layer.time.endMs - fromMs),
              // What was there already does not come again, nor go early.
              inMs: layer.time.startMs < fromMs ? 0 : layer.time.inMs,
              outMs: layer.time.endMs > toMs ? 0 : layer.time.outMs,
              move: layer.time.move,
            ),
            above: layer.above,
          ),
    ],
    voices: VideoTimeline.cut(job.voices, fromMs, toMs).toList(),
    sounds: job.sounds,
    filmGain: job.filmGain,
    totalMs: length,
    output: output,
  );
}

/// What of the person's clips is behind during [part]: the clips go on from
/// one part to the next, and do not start again with each.
List<SceneClip> _scenes(
  List<SceneClip> scenes,
  List<OwnClip> clips,
  int totalMs,
  VideoPart part,
) => [
  for (final slot in clipSlots(clips, totalMs))
    if ((math.min(slot.endMs, part.toMs) - math.max(slot.startMs, part.fromMs))
            .toInt()
        case final length when length > 0)
      () {
        final scene = scenes[slot.clip];
        if (scene.isImage) {
          return (
            path: scene.path,
            isImage: true,
            startMs: 0,
            endMs: length,
            view: scene.view,
            speed: 1.0,
          );
        }
        final clip = clips[slot.clip];
        final start =
            clip.startMs +
            ((math.max(slot.startMs, part.fromMs) - slot.startMs) * clip.speed)
                .round();
        return (
          path: scene.path,
          isImage: false,
          startMs: start,
          endMs: start + (length * clip.speed).round(),
          view: scene.view,
          speed: clip.speed,
        );
      }(),
];
