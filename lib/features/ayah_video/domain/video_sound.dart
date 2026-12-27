import 'video_background.dart';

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

  /// Birds at dawn.
  birds;

  /// The most of its own loudness a sound is played at, so the recitation is
  /// always the louder.
  static const double mostGain = .5;

  /// How long it takes to come in and to go, in milliseconds.
  static const double fadeMs = 1200;

  /// The sound that belongs to [background], or null when what it shows is
  /// silent.
  static VideoSound? of(VideoBackground background) => switch (background.id) {
    'lightning' || 'lightning_far' || 'lightning_dusk' => thunder,
    'storm' || 'rain_light' => rain,
    'lake_mirror' || 'lake_blue' || 'pond' => birds,
    _ => switch (background.section) {
      VideoSection.sea => waves,
      VideoSection.water => river,
      VideoSection.night => crickets,
      VideoSection.forest ||
      VideoSection.flowers ||
      VideoSection.fields => birds,
      VideoSection.sky || VideoSection.mountains || VideoSection.snow => null,
    },
  };
}
