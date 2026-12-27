import 'package:meta/meta.dart';

import '../../quran_index/domain/quran_metadata.dart';
import '../../quran_text/domain/ayah_range.dart';
import 'video_sound.dart';

/// What lies behind the ayahs of a video.
sealed class VideoScene {
  const VideoScene();

  /// Reads what [toJson] wrote; null when it is not that.
  static VideoScene? fromJson(Object? json) => switch (json) {
    {'background': final String id} => OfferedScene(id),
    {'own': final String path, 'image': final bool isImage} => OwnScene(
      path,
      isImage: isImage,
    ),
    _ => null,
  };

  /// The scene to keep with a saved video.
  Map<String, Object?> toJson();
}

/// One of the app's backgrounds.
@immutable
class OfferedScene extends VideoScene {
  /// Creates the scene of the background with id [id].
  const OfferedScene(this.id);

  /// The background.
  final String id;

  @override
  Map<String, Object?> toJson() => {'background': id};

  @override
  bool operator ==(Object other) => other is OfferedScene && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

/// A picture or a film of the person's own.
@immutable
class OwnScene extends VideoScene {
  /// Creates the scene of the file at [path].
  const OwnScene(this.path, {required this.isImage});

  /// The file. For a saved video, its name in the video's own folder.
  final String path;

  /// Whether it is a picture that stands still.
  final bool isImage;

  @override
  Map<String, Object?> toJson() => {'own': path, 'image': isImage};

  @override
  bool operator ==(Object other) =>
      other is OwnScene && other.path == path && other.isImage == isImage;

  @override
  int get hashCode => Object.hash(path, isImage);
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
    this.showApp = true,
    this.ownText = '',
    this.ink = VideoInk.white,
    this.textScale = 1,
    this.shade = 1,
    this.sounds = const {},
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
      'showApp': final bool showApp,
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
        showApp: showApp,
        ownText: ownText,
        ink: VideoInk.values.asNameMap()[json['ink']] ?? VideoInk.white,
        textScale: (json['textScale'] as num?)?.toDouble() ?? 1,
        shade: (json['shade'] as num?)?.toDouble() ?? 1,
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

  /// Whether the app's name is written.
  final bool showApp;

  /// A line of the person's own, such as their name; empty for none.
  final String ownText;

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

  /// The smallest and the largest [textScale].
  static const (double, double) textScales = (.75, 1.25);

  /// This design with some of it changed. New ayahs are taken whole.
  AyahVideoDesign copyWith({
    AyahRange? range,
    String? reciterId,
    VideoScene? scene,
    int? firstWord,
    int? Function()? lastWord,
    bool? showReciter,
    bool? showApp,
    String? ownText,
    VideoInk? ink,
    double? textScale,
    double? shade,
    Map<VideoSound, double>? sounds,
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
      showApp: showApp ?? this.showApp,
      ownText: ownText ?? this.ownText,
      ink: ink ?? this.ink,
      textScale: textScale ?? this.textScale,
      shade: shade ?? this.shade,
      sounds: sounds ?? this.sounds,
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
    'showApp': showApp,
    'ownText': ownText,
    'ink': ink.name,
    'textScale': textScale,
    'shade': shade,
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
      other.showApp == showApp &&
      other.ownText == ownText &&
      other.ink == ink &&
      other.textScale == textScale &&
      other.shade == shade &&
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
    showApp,
    ownText,
    ink,
    textScale,
    shade,
    Object.hashAllUnordered([
      for (final MapEntry(key: sound, value: level) in sounds.entries)
        (sound, level),
    ]),
  );
}
