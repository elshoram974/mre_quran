import '../../../core/fallback_assets/adhkar/sunrise.dart';
import '../../../core/fallback_assets/adhkar/sunset.dart';
import '../../../core/fallback_assets/adhkar/sleep.dart';
import '../../../core/fallback_assets/adhkar/wake.dart';
import '../../../core/fallback_assets/adhkar/prayer.dart';
import '../../../core/fallback_assets/adhkar/home.dart';
import '../../../core/fallback_assets/adhkar/worry.dart';
import '../../../core/fallback_assets/adhkar/janaza.dart';
import '../../../core/fallback_assets/adhkar/ruqya.dart';
import '../../../core/fallback_assets/adhkar/weather.dart';
import '../../../core/fallback_assets/adhkar/social.dart';
import '../../../core/fallback_assets/adhkar/travel.dart';
import '../../../core/fallback_assets/adhkar/virtue.dart';
import '../../../core/fallback_assets/adhkar/generic.dart';
import '../../../core/fallback_assets/fallback_art.dart';
import '../domain/adhkar_collection.dart';

/// The picture of a group of adhkar or duas: named as its [AdhkarIcon] is,
/// but for a group with a picture of its own.
enum AdhkarPicture {
  /// Morning.
  sunrise(paintAdhkarSunrise),

  /// Evening.
  sunset(paintAdhkarSunset),

  /// Sleep.
  sleep(paintAdhkarSleep),

  /// Waking.
  wake(paintAdhkarWake),

  /// Around the prayer.
  prayer(paintAdhkarPrayer),

  /// Home, clothing, and food.
  home(paintAdhkarHome),

  /// Worry, hardship, and illness.
  worry(paintAdhkarWorry),

  /// Ruqyah, which shares its icon with worry and illness.
  ruqya(paintAdhkarRuqya),

  /// The funeral.
  janaza(paintAdhkarJanaza),

  /// Weather.
  weather(paintAdhkarWeather),

  /// People.
  social(paintAdhkarSocial),

  /// Travel.
  travel(paintAdhkarTravel),

  /// Forgiveness and praise.
  virtue(paintAdhkarVirtue),

  /// Anything else.
  generic(paintAdhkarGeneric);

  const AdhkarPicture(this.draw);

  /// The picture of [group]. Told by the group's id where it has one of its
  /// own: the catalogue is an asset, which a patch cannot change.
  factory AdhkarPicture.of(AdhkarGroup group) =>
      values.asNameMap()[group.id == ruqya.name ? group.id : group.icon.name]!;

  /// Draws it where the asset is missing.
  final ArtDrawing draw;

  /// The shipped picture.
  String get asset => 'assets/adhkar_art/$name.vec';
}
