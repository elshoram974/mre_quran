import 'dart:math' as math;

import 'package:meta/meta.dart';

import 'own_clip.dart';

/// One showing of a clip: which of them, and from when to when in the video.
typedef ClipSlot = ({int clip, int startMs, int endMs});

/// Nothing shorter is shown; the phone's code holds to the same.
const int _shortest = 100;

/// When each of [clips] is shown in a video of [totalMs]: in their order and
/// round again until it ends. A picture on its own stays all along.
List<ClipSlot> clipSlots(List<OwnClip> clips, int totalMs) {
  if (clips.length == 1 && clips.single.isImage) {
    return [(clip: 0, startMs: 0, endMs: totalMs)];
  }
  if (clips.every((clip) => clip.ms < _shortest)) return const [];
  final slots = <ClipSlot>[];
  var at = 0;
  for (var i = 0; totalMs - at >= _shortest; i++) {
    final index = i % clips.length;
    final length = math.min(clips[index].ms, totalMs - at);
    if (clips[index].ms < _shortest) continue;
    slots.add((clip: index, startMs: at, endMs: at + length));
    at += length;
  }
  return slots;
}

/// How a layer over the background goes.
enum VideoMove {
  /// It fades.
  fade,

  /// It slides off to the side.
  slide,

  /// It grows as it fades.
  zoom,
}

/// Something laid over the background for a while: the last of the clip
/// before as the next comes, a dip to black or white between them, or a text
/// written for that while. The phone's code (`AyahVideo.kt`, `AyahVideo.swift`)
/// moves it by the same numbers as [lookAt].
@immutable
class LayerTime {
  /// Creates the time of a layer.
  const LayerTime({
    required this.startMs,
    required this.endMs,
    this.inMs = 0,
    this.outMs = 0,
    this.move = VideoMove.fade,
  });

  /// When it comes.
  final int startMs;

  /// When it is gone.
  final int endMs;

  /// How long it takes to come.
  final int inMs;

  /// How long it takes to go.
  final int outMs;

  /// How it goes.
  final VideoMove move;

  /// How it is [ms] into the video: how much of it is seen ([alpha]), how far
  /// it has slid, of the video's width ([slide]), and how much larger it is
  /// ([scale]). Null while it is not there.
  ({double alpha, double slide, double scale})? lookAt(num ms) {
    if (ms < startMs || ms >= endMs) return null;
    final came = inMs == 0 ? 1.0 : math.min(1.0, (ms - startMs) / inMs);
    final left = outMs == 0 ? 0.0 : math.max(0.0, 1 - (endMs - ms) / outMs);
    final gone = left * left * (3 - 2 * left);
    return switch (move) {
      VideoMove.fade => (alpha: came * (1 - gone), slide: 0, scale: 1),
      VideoMove.slide => (alpha: came, slide: -gone, scale: 1),
      VideoMove.zoom => (
        alpha: came * (1 - gone),
        slide: 0,
        scale: 1 + .25 * gone,
      ),
    };
  }
}

/// How one clip gives way to the next.
enum VideoTransition {
  /// At once.
  cut,

  /// The last of one melts into the next.
  fade,

  /// Through black.
  black,

  /// Through white.
  white,

  /// The one before slides away.
  slide,

  /// The one before grows and melts away.
  zoom,
}

/// A change from one clip to the next: its time, and what lies over the
/// background for it, a solid colour for a dip and else the last of the
/// clip [from].
typedef ClipChange = ({LayerTime time, int from, VideoTransition kind});

/// How long a change takes where its clips are long enough for it.
const int transitionMs = 800;

/// The changes between [slots] of [clips]: each as the clip it leads into asks.
List<ClipChange> clipChanges(List<OwnClip> clips, List<ClipSlot> slots) {
  final changes = <ClipChange>[];
  for (var i = 1; i < slots.length; i++) {
    final before = slots[i - 1], next = slots[i];
    final kind = clips[next.clip].enter;
    if (kind == VideoTransition.cut) continue;
    // Never more than half of either, so two changes do not run together.
    final length = [
      transitionMs,
      (before.endMs - before.startMs) ~/ 2,
      (next.endMs - next.startMs) ~/ 2,
    ].reduce(math.min);
    final at = next.startMs;
    final dip = kind == VideoTransition.black || kind == VideoTransition.white;
    changes.add((
      from: before.clip,
      kind: kind,
      time: dip
          ? LayerTime(
              startMs: at - length ~/ 2,
              endMs: at + length ~/ 2,
              inMs: length ~/ 2,
              outMs: length ~/ 2,
            )
          : LayerTime(
              startMs: at,
              endMs: at + length,
              outMs: length,
              move: switch (kind) {
                VideoTransition.slide => VideoMove.slide,
                VideoTransition.zoom => VideoMove.zoom,
                _ => VideoMove.fade,
              },
            ),
    ));
  }
  return changes;
}

/// The clips with every picture staying as long as the others, so that
/// together they last the [totalMs] of the recitation once.
List<OwnClip> spreadClips(List<OwnClip> clips, int totalMs) {
  final pictures = clips.where((clip) => clip.isImage).length;
  if (pictures == 0) return clips;
  final films = clips
      .where((clip) => !clip.isImage)
      .fold(0, (sum, clip) => sum + clip.ms);
  final each = math.max(
    OwnClip.pictureRange.$1,
    ((totalMs - films) / pictures).ceil(),
  );
  return [for (final clip in clips) clip.isImage ? clip.staying(each) : clip];
}

/// [clips] with the one behind [ms] of the video cut in two there; null when
/// that would leave a piece too short, or there are as many as there may be.
/// A clip shown again is cut where it stands in its turn.
List<OwnClip>? splitClipAt(List<OwnClip> clips, int ms, int totalMs) {
  if (clips.isEmpty || clips.length >= OwnClip.most) return null;
  final slot = clips.length == 1 && clips.first.isImage
      // The only picture stays all along.
      ? (clip: 0, startMs: 0, endMs: totalMs)
      : clipSlots(
          clips,
          totalMs,
        ).where((slot) => ms >= slot.startMs && ms < slot.endMs).firstOrNull;
  if (slot == null) return null;
  final clip = clips[slot.clip];
  final at = ms - slot.startMs;
  final whole = clip.isImage && clips.length == 1 ? totalMs : clip.ms;
  final least = clip.isImage ? OwnClip.pictureRange.$1 : OwnClip.shortestMs;
  if (at < least || whole - at < least) return null;
  final (first, second) = clip.isImage
      ? (clip.staying(at), clip.staying(whole - at))
      : (
          clip.cut(clip.startMs, clip.startMs + (at * clip.speed).round()),
          clip.cut(clip.startMs + (at * clip.speed).round(), clip.endMs),
        );
  // Cut, not changed: the second goes straight on from the first.
  return [...clips]..replaceRange(slot.clip, slot.clip + 1, [
    first,
    second.entering(VideoTransition.cut),
  ]);
}
