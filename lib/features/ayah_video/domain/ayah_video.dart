import 'package:meta/meta.dart';

import '../../quran_index/domain/quran_metadata.dart';
import '../../quran_text/domain/ayah_range.dart';
import 'own_clip.dart';
import 'video_text.dart';
import 'video_filter.dart';
import 'video_shape.dart';
import 'video_sound.dart';
import 'video_view.dart';

/// What lies behind the ayahs of a video.
sealed class VideoScene {
  const VideoScene();

  /// Reads what [toJson] wrote; null when it is not that.
  static VideoScene? fromJson(Object? json) => switch (json) {
    {'background': final String id} => OfferedScene(
      id,
      view: VideoView.fromJson(json['view']),
    ),
    {
      'mushaf': {
        'paper': final int paper,
        'ink': final int ink,
        'accent': final int accent,
        'highlight': final int highlight,
        'frame': final String frame,
      },
    } =>
      MushafScene(
        paper: paper,
        ink: ink,
        accent: accent,
        highlight: highlight,
        frame: frame,
      ),
    {'own': final List<Object?> clips} => _own([
      for (final clip in clips) ?OwnClip.fromJson(clip),
    ]),
    _ => null,
  };

  static OwnScene? _own(List<OwnClip> clips) =>
      clips.isEmpty ? null : OwnScene(clips);

  /// The scene to keep with a saved video.
  Map<String, Object?> toJson();

  /// Which part is seen of what is shown at [clip], a place among the
  /// person's own.
  VideoView viewOf(int clip);

  /// This scene with [view] seen of what is shown at [clip].
  VideoScene viewed(int clip, VideoView view);

  /// This scene with nothing moved or enlarged.
  VideoScene get unmoved;
}

/// One of the app's backgrounds.
@immutable
class OfferedScene extends VideoScene {
  /// Creates the scene of the background with id [id].
  const OfferedScene(this.id, {this.view = const VideoView()});

  /// The background.
  final String id;

  /// Which part of it is seen.
  final VideoView view;

  @override
  VideoView viewOf(int clip) => view;

  @override
  OfferedScene get unmoved => OfferedScene(id);

  @override
  OfferedScene viewed(int clip, VideoView view) => OfferedScene(id, view: view);

  @override
  Map<String, Object?> toJson() => {
    'background': id,
    if (!view.isSet) 'view': view.toJson(),
  };

  @override
  bool operator ==(Object other) =>
      other is OfferedScene && other.id == id && other.view == view;

  @override
  int get hashCode => Object.hash(id, view);
}

/// The pages of the Mushaf themselves, as the reader shows them, the ayah
/// being recited highlighted. Its colours are those the app had when it was
/// chosen, kept so the same video is made again.
@immutable
class MushafScene extends VideoScene {
  /// Creates the scene in these colours, ARGB numbers.
  const MushafScene({
    required this.paper,
    required this.ink,
    required this.accent,
    required this.highlight,
    required this.frame,
  });

  /// The page, its script, its ayah marks, and the wash over the ayah heard.
  final int paper, ink, accent, highlight;

  /// The name of the surah frame chosen in the reader.
  final String frame;

  @override
  VideoView viewOf(int clip) => const VideoView();

  @override
  MushafScene viewed(int clip, VideoView view) => this;

  @override
  MushafScene get unmoved => this;

  @override
  Map<String, Object?> toJson() => {
    'mushaf': {
      'paper': paper,
      'ink': ink,
      'accent': accent,
      'highlight': highlight,
      'frame': frame,
    },
  };

  @override
  bool operator ==(Object other) =>
      other is MushafScene &&
      other.paper == paper &&
      other.ink == ink &&
      other.accent == accent &&
      other.highlight == highlight &&
      other.frame == frame;

  @override
  int get hashCode => Object.hash(paper, ink, accent, highlight, frame);
}

/// Pictures and films of the person's own, one after the other, and round
/// again until the recitation ends.
@immutable
class OwnScene extends VideoScene {
  /// Creates the scene of [clips], which has one at least.
  const OwnScene(this.clips);

  /// What is shown, in order.
  final List<OwnClip> clips;

  /// How long they take before they start again.
  int get roundMs => clips.fold(0, (sum, clip) => sum + clip.ms);

  /// The place in [clips] of the one shown [ms] into the video.
  int indexAt(num ms) {
    if (clips.length == 1) return 0;
    var left = ms % roundMs;
    for (final (i, clip) in clips.indexed) {
      left -= clip.ms;
      if (left < 0) return i;
    }
    return clips.length - 1;
  }

  @override
  VideoView viewOf(int clip) => clips[clip.clamp(0, clips.length - 1)].view;

  @override
  OwnScene get unmoved =>
      OwnScene([for (final own in clips) own.viewed(const VideoView())]);

  @override
  OwnScene viewed(int clip, VideoView view) => OwnScene([
    for (final (i, own) in clips.indexed) i == clip ? own.viewed(view) : own,
  ]);

  @override
  Map<String, Object?> toJson() => {
    'own': [for (final clip in clips) clip.toJson()],
  };

  @override
  bool operator ==(Object other) =>
      other is OwnScene &&
      other.clips.length == clips.length &&
      other.clips.indexed.every((at) => at.$2 == clips[at.$1]);

  @override
  int get hashCode => Object.hashAll(clips);
}

/// The colour the ayahs are written in.
enum VideoInk {
  /// White.
  white,

  /// A warm gold.
  gold,

  /// A pale green.
  green,

  /// A pale blue.
  blue,
}

/// All that a person chose for a video of ayahs, so it can be made, and
/// opened again later to be changed.
@immutable
class AyahVideoDesign {
  /// Creates a design.
  const AyahVideoDesign({
    required this.editionId,
    required this.range,
    required this.reciterId,
    required this.scene,
    this.firstWord = 0,
    this.lastWord,
    this.showReciter = true,
    this.ownText = '',
    this.texts = const [],
    this.ink = VideoInk.white,
    this.textScale = 1,
    this.shade = 1,
    this.sounds = const {},
    this.shape = VideoShape.tall,
    this.border = VideoBorder.none,
    this.inner = VideoFrames.inner,
    this.corner = 0,
    this.edge = 0,
    this.borderColour = VideoFrames.colour,
    this.wordsPlace = 0,
    this.filter = VideoFilter.none,
    this.adjust = noAdjust,
    this.filmSound = 0,
  });

  /// Reads what [toJson] wrote; null when it is not that.
  static AyahVideoDesign? fromJson(Object? json) {
    if (json case {
      'edition': final String edition,
      'from': [final int s1, final int a1],
      'to': [final int s2, final int a2],
      'reciter': final String reciter,
      'scene': final Object scene,
      'firstWord': final int firstWord,
      'showReciter': final bool showReciter,
      'ownText': final String ownText,
    }) {
      final read = VideoScene.fromJson(scene);
      if (read == null) return null;
      return AyahVideoDesign(
        editionId: edition,
        range: AyahRange(AyahRef(s1, a1), AyahRef(s2, a2)),
        reciterId: reciter,
        scene: read,
        firstWord: firstWord,
        lastWord: json['lastWord'] as int?,
        showReciter: showReciter,
        ownText: ownText,
        texts: [
          if (json['texts'] case final List<Object?> texts)
            for (final text in texts) ?VideoText.fromJson(text),
        ],
        ink: VideoInk.values.asNameMap()[json['ink']] ?? VideoInk.white,
        textScale: (json['textScale'] as num?)?.toDouble() ?? 1,
        shade: (json['shade'] as num?)?.toDouble() ?? 1,
        shape: VideoShape.values.asNameMap()[json['shape']] ?? VideoShape.tall,
        border:
            VideoBorder.values.asNameMap()[json['border']] ?? VideoBorder.none,
        inner: (json['inner'] as num?)?.toDouble() ?? VideoFrames.inner,
        // A video made before this was kept had its frame rounded.
        corner: (json['corner'] as num?)?.toDouble() ?? .045,
        edge: (json['edge'] as num?)?.toDouble() ?? 0,
        borderColour: json['borderColour'] as int? ?? VideoFrames.colour,
        wordsPlace: (json['wordsPlace'] as num?)?.toDouble() ?? 0,
        filter:
            VideoFilter.values.asNameMap()[json['filter']] ?? VideoFilter.none,
        adjust: switch (json['adjust']) {
          [final num b, final num c, final num s] => (
            brightness: b.toDouble(),
            contrast: c.toDouble(),
            saturation: s.toDouble(),
          ),
          _ => noAdjust,
        },
        filmSound: (json['filmSound'] as num?)?.toDouble() ?? 0,
        sounds: {
          if (json['sounds'] case final Map<String, Object?> sounds)
            for (final sound in VideoSound.values)
              if (sounds[sound.name] case final num level)
                sound: level.toDouble(),
        },
      );
    }
    return null;
  }

  /// The most letters of the person's own text.
  static const int ownTextLimit = 40;

  /// The Mushaf whose reading the ayahs are written in.
  final String editionId;

  /// The ayahs, in that reading's count.
  final AyahRange range;

  /// Who recites them.
  final String reciterId;

  /// What is behind them.
  final VideoScene scene;

  /// The word of the first ayah the video starts from.
  final int firstWord;

  /// The word of the last ayah the video stops after; null for its end.
  final int? lastWord;

  /// Whether the reciter's name is written.
  final bool showReciter;

  /// A line of the person's own, such as their name; empty for none.
  final String ownText;

  /// What the person wrote on the video itself, each where they put it.
  final List<VideoText> texts;

  /// The colour of the ayahs.
  final VideoInk ink;

  /// The size of the ayahs, 1 as the app sets it.
  final double textScale;

  /// How far the background is darkened under the words: 0 not at all, 1 as
  /// the app sets it, 2 twice that.
  final double shade;

  /// The sounds of nature under the recitation, none at first, and how loud
  /// each is, from 0 to 1, which is still under the recitation.
  final Map<VideoSound, double> sounds;

  /// What the person turned of the background's colours.
  final VideoAdjust adjust;

  /// How loud the person's own films are heard under the recitation, from 0,
  /// which is what it starts at, to 1.
  final double filmSound;

  /// The proportions of the video.
  final VideoShape shape;

  /// What is around the picture or film behind the ayahs.
  final VideoBorder border;

  /// How much of the room it takes inside a [border].
  final double inner;

  /// How round the corners inside a [border] are, of the video's shorter side.
  final double corner;

  /// How round the corners of the video itself are cut when it has no border,
  /// of its shorter side; 0, square, unless the person asks. A video file has
  /// no transparency, so what is cut off is black.
  final double edge;

  /// The colour of a [VideoBorder.custom] border, as an ARGB number.
  final int borderColour;

  /// Where the ayahs stand: 0 as the app sets them, -1 at the top, 1 right
  /// above what is written under them.
  final double wordsPlace;

  /// The filter over the colours of what is behind.
  final VideoFilter filter;

  /// [framing] as the video is drawn.
  VideoFraming get seenFraming => scene is MushafScene
      // A page of the Mushaf is neither framed nor tinted.
      ? (
          shape: shape,
          border: VideoBorder.none,
          inner: framing.inner,
          corner: 0,
          colour: framing.colour,
          filter: VideoFilter.none,
          adjust: noAdjust,
        )
      : framing;

  /// How what is behind the ayahs stands in the video.
  VideoFraming get framing => (
    shape: shape,
    border: border,
    inner: inner,
    colour: borderColour,
    corner: border == VideoBorder.none ? edge : corner,
    filter: filter,
    adjust: adjust,
  );

  /// The smallest and the largest [textScale].
  static const (double, double) textScales = (.75, 1.25);

  /// Whether it looks as the app sets a video, whatever is in it.
  bool get looksAsSet => this == asSet();

  /// This design looking as the app sets a video.
  AyahVideoDesign asSet() => copyWith(
    scene: scene.unmoved,
    ink: VideoInk.white,
    textScale: 1,
    shade: 1,
    shape: VideoShape.tall,
    border: VideoBorder.none,
    inner: VideoFrames.inner,
    corner: 0,
    edge: 0,
    borderColour: VideoFrames.colour,
    wordsPlace: 0,
    filter: VideoFilter.none,
    adjust: noAdjust,
  );

  /// This design with some of it changed. New ayahs are taken whole.
  AyahVideoDesign copyWith({
    AyahRange? range,
    String? reciterId,
    VideoScene? scene,
    int? firstWord,
    int? Function()? lastWord,
    bool? showReciter,
    String? ownText,
    List<VideoText>? texts,
    VideoInk? ink,
    double? textScale,
    double? shade,
    Map<VideoSound, double>? sounds,
    VideoShape? shape,
    VideoBorder? border,
    double? inner,
    double? corner,
    double? edge,
    int? borderColour,
    double? wordsPlace,
    VideoFilter? filter,
    VideoAdjust? adjust,
    double? filmSound,
    String? editionId,
  }) {
    final other =
        range != null && range != this.range ||
        editionId != null && editionId != this.editionId;
    return AyahVideoDesign(
      editionId: editionId ?? this.editionId,
      range: range ?? this.range,
      reciterId: reciterId ?? this.reciterId,
      scene: scene ?? this.scene,
      firstWord: firstWord ?? (other ? 0 : this.firstWord),
      lastWord: lastWord != null ? lastWord() : (other ? null : this.lastWord),
      showReciter: showReciter ?? this.showReciter,
      ownText: ownText ?? this.ownText,
      texts: texts ?? this.texts,
      ink: ink ?? this.ink,
      textScale: textScale ?? this.textScale,
      shade: shade ?? this.shade,
      sounds: sounds ?? this.sounds,
      shape: shape ?? this.shape,
      border: border ?? this.border,
      inner: inner ?? this.inner,
      corner: corner ?? this.corner,
      edge: edge ?? this.edge,
      borderColour: borderColour ?? this.borderColour,
      wordsPlace: wordsPlace ?? this.wordsPlace,
      filter: filter ?? this.filter,
      adjust: adjust ?? this.adjust,
      filmSound: filmSound ?? this.filmSound,
    );
  }

  /// The design to keep with a saved video.
  Map<String, Object?> toJson() => {
    'edition': editionId,
    'from': [range.start.surah, range.start.ayah],
    'to': [range.end.surah, range.end.ayah],
    'reciter': reciterId,
    'scene': scene.toJson(),
    'firstWord': firstWord,
    'lastWord': lastWord,
    'showReciter': showReciter,
    'ownText': ownText,
    'texts': [for (final text in texts) text.toJson()],
    'ink': ink.name,
    'textScale': textScale,
    'shade': shade,
    'shape': shape.name,
    'border': border.name,
    'inner': inner,
    'corner': corner,
    'edge': edge,
    'borderColour': borderColour,
    'wordsPlace': wordsPlace,
    'filter': filter.name,
    'adjust': [adjust.brightness, adjust.contrast, adjust.saturation],
    'filmSound': filmSound,
    'sounds': {
      for (final MapEntry(key: sound, value: level) in sounds.entries)
        sound.name: level,
    },
  };

  @override
  bool operator ==(Object other) =>
      other is AyahVideoDesign &&
      other.editionId == editionId &&
      other.range == range &&
      other.reciterId == reciterId &&
      other.scene == scene &&
      other.firstWord == firstWord &&
      other.lastWord == lastWord &&
      other.showReciter == showReciter &&
      other.ownText == ownText &&
      other.texts.length == texts.length &&
      texts.indexed.every((text) => other.texts[text.$1] == text.$2) &&
      other.ink == ink &&
      other.textScale == textScale &&
      other.shade == shade &&
      other.framing == framing &&
      other.wordsPlace == wordsPlace &&
      other.filmSound == filmSound &&
      other.sounds.length == sounds.length &&
      sounds.entries.every((sound) => other.sounds[sound.key] == sound.value);

  @override
  int get hashCode => Object.hash(
    editionId,
    range,
    reciterId,
    scene,
    firstWord,
    lastWord,
    showReciter,
    ownText,
    Object.hashAll(texts),
    ink,
    textScale,
    shade,
    framing,
    wordsPlace,
    filmSound,
    Object.hashAllUnordered([
      for (final MapEntry(key: sound, value: level) in sounds.entries)
        (sound, level),
    ]),
  );
}
