import '../../quran_index/domain/quran_metadata.dart';
import '../domain/video_sound.dart';
import '../domain/ayah_video.dart';
import '../data/ayah_suggestions.dart';
import '../domain/ayah_suggestion.dart';
import '../domain/video_background.dart';

/// The suggestion that holds one of [ayahs] (Hafs), or null.
AyahSuggestion? suggestionFor(Iterable<AyahRef> ayahs) {
  for (final suggestion in ayahSuggestions) {
    if (ayahs.any(suggestion.holds)) return suggestion;
  }
  return null;
}

/// The suggestions that suit the background with id [background], the ones
/// it suits best first.
List<AyahSuggestion> suggestionsOf(String background) => [
  for (final suggestion in ayahSuggestions)
    if (suggestion.backgrounds.first == background) suggestion,
  for (final suggestion in ayahSuggestions)
    if (suggestion.backgrounds.skip(1).contains(background)) suggestion,
];

/// The backgrounds of [all] that suit [ayahs] (Hafs), whose text without
/// diacritics is [clean]: those chosen for them by hand, then the sections of
/// what they name. Empty when they name nothing that is shown.
List<VideoBackground> matchingBackgrounds(
  List<VideoBackground> all, {
  required List<AyahRef> ayahs,
  required String clean,
}) {
  final chosen = suggestionFor(ayahs)?.backgrounds ?? const <String>[];
  final sections = sectionsNamedIn(clean).take(2);
  return {
    for (final id in chosen) ...all.where((b) => b.id == id),
    for (final section in sections) ...all.where((b) => b.section == section),
  }.toList();
}

/// The background a new video opens with: the best of [matches] that is on
/// the phone ([here] or shipped), so it is ready with no network; else
/// clouds.
VideoBackground openingBackground(
  List<VideoBackground> all, {
  required List<VideoBackground> matches,
  required Set<String> here,
}) {
  bool ready(VideoBackground b) => b.shipped || here.contains(b.id);
  return matches.where(ready).firstOrNull ??
      all.where((b) => b.id == 'cloud_sea').firstOrNull ??
      all.firstWhere(ready);
}

/// The sounds that belong to [scene], the nearest first; none for a picture or
/// a film of the person's own.
List<VideoSound> soundsOfScene(
  VideoScene scene,
  List<VideoBackground> backgrounds,
) => switch (scene) {
  OfferedScene(:final id) => [
    for (final background in backgrounds)
      if (background.id == id) ...VideoSound.of(background),
  ],
  OwnScene() || MushafScene() => const [],
};

/// [design] over [scene]. A sound that belonged to the old scene gives way to
/// one of the new scene, as loud; what the person added of their own stays.
AyahVideoDesign overScene(
  AyahVideoDesign design,
  VideoScene scene,
  List<VideoBackground> backgrounds,
) {
  final before = soundsOfScene(design.scene, backgrounds);
  final after = soundsOfScene(scene, backgrounds);
  final leaving = [
    for (final sound in design.sounds.keys)
      if (before.contains(sound) && !after.contains(sound)) sound,
  ];
  // Over the Mushaf only the recitation is heard, unless the person adds to it.
  if (scene is MushafScene) {
    return design.copyWith(
      scene: scene,
      sounds: {
        for (final MapEntry(:key, :value) in design.sounds.entries)
          if (!leaving.contains(key)) key: value,
      },
    );
  }
  if (leaving.isEmpty || after.isEmpty) return design.copyWith(scene: scene);
  return design.copyWith(
    scene: scene,
    sounds: {
      after.first: design.sounds[leaving.first]!,
      for (final MapEntry(:key, :value) in design.sounds.entries)
        if (!leaving.contains(key)) key: value,
    },
  );
}
