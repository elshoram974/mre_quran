import 'video_background.dart';

/// The file of a sound of nature, and what it is multiplied by.
typedef NatureSound = ({String path, double gain});

/// A sound of nature that may be heard under the recitation.
enum VideoSound {
  /// Thunder in the rain.
  thunder,

  /// Rain.
  rain,

  /// The sea.
  waves,

  /// Running water.
  river,

  /// Crickets at night.
  crickets,

  /// Birds at dawn. A chirp stands far over the rest of it.
  birds(.3),

  /// A gentle wind.
  breeze(.35),

  /// A wind that gusts.
  wind(.45),

  /// A strong wind.
  gale;

  const VideoSound([this.most = .5]);

  /// The most of its own loudness it is played at: at that its loudest moment
  /// is no louder than the quietest reciter (D-271).
  final double most;

  /// How long it takes to come in and to go, in milliseconds.
  static const double fadeMs = 1200;

  /// How loud a sound is when it is first chosen, from 0 to 1.
  static const double firstLevel = .5;

  /// The most of its own loudness the person's film is heard at. How loud a
  /// film was taken is not known: at a tenth, even one at full scale stays
  /// under the quietest reciter (D-272).
  static const double filmMost = .1;

  /// What a film's own sound at [level] is multiplied by, beside [levels].
  static double filmGainOf(double level, Map<VideoSound, double> levels) =>
      level * _share(levels, level) * filmMost;

  static double _share(Map<VideoSound, double> levels, double film) {
    final all = levels.values.fold<double>(film, (sum, level) => sum + level);
    return all > 1 ? 1 / all : 1;
  }

  /// What each of [levels] is multiplied by. Several together, a [film]'s own
  /// among them, are brought
  /// down until they are no louder than one may be alone, so the recitation
  /// stays over them however many there are.
  static Map<VideoSound, double> gainsOf(
    Map<VideoSound, double> levels, {
    double film = 0,
  }) {
    final share = _share(levels, film);
    return {
      for (final MapEntry(key: sound, value: level) in levels.entries)
        sound: level * share * sound.most,
    };
  }

  /// The sounds that belong to [background], the nearest first; none when
  /// what it shows is silent.
  static List<VideoSound> of(VideoBackground background) =>
      switch (background.id) {
        'lightning' ||
        'lightning_far' ||
        'lightning_dusk' => const [thunder, rain],
        'storm' => const [rain, thunder],
        'rain_light' => const [rain, birds],
        'lake_mirror' || 'lake_blue' || 'pond' => const [birds, river],
        _ => switch (background.section) {
          VideoSection.sea => const [waves, birds],
          VideoSection.water => const [river, birds],
          VideoSection.night => const [crickets],
          VideoSection.forest ||
          VideoSection.flowers ||
          VideoSection.fields => const [birds, river],
          VideoSection.majesty => const [wind, breeze],
          VideoSection.sky => const [breeze],
          VideoSection.mountains => const [wind, breeze],
          VideoSection.snow => const [gale, wind],
        },
      };
}
