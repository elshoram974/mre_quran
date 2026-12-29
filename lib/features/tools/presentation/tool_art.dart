import '../../../core/fallback_assets/tools/mosques.dart';
import '../../../core/fallback_assets/tools/qibla.dart';
import '../../../core/fallback_assets/tools/alarms.dart';
import '../../../core/fallback_assets/tools/calendar.dart';
import '../../../core/fallback_assets/tools/prayer.dart';
import '../../../core/fallback_assets/tools/adhkar.dart';
import '../../../core/fallback_assets/tools/duas.dart';
import '../../../core/fallback_assets/tools/tasbih.dart';
import '../../../core/fallback_assets/tools/teaching.dart';
import '../../../core/fallback_assets/tools/arbaeen.dart';
import '../../../core/fallback_assets/tools/occasions.dart';
import '../../../core/fallback_assets/tools/video.dart';
import '../../../core/fallback_assets/tools/mushaf.dart';
import '../../../core/fallback_assets/fallback_art.dart';

/// The picture on a Tools tile: a shipped picture, and its drawn stand-in.
enum ToolPicture {
  /// A mosque and a pin: the nearest mosques.
  mosques(paintMosques),

  /// A compass pointing at the Kaaba.
  qibla(paintQibla),

  /// An alarm clock.
  alarms(paintAlarms),

  /// A month's page.
  calendar(paintCalendar),

  /// A prayer rug with its niche.
  prayer(paintPrayer),

  /// A sun and a crescent: the morning and evening adhkar.
  adhkar(paintAdhkar),

  /// Two open hands.
  duas(paintDuas),

  /// A string of beads.
  tasbih(paintTasbih),

  /// An open book under a star.
  teaching(paintTeaching),

  /// A scroll.
  arbaeen(paintArbaeen),

  /// A lantern.
  occasions(paintOccasions),

  /// A clapperboard over a screen: making a video of the ayahs.
  video(paintVideo),

  /// A Mushaf page with an ayah lit, and a play badge.
  mushaf(paintMushaf);

  const ToolPicture(this.draw);

  /// Draws it where the asset is missing.
  final ArtDrawing draw;

  /// The shipped picture.
  String get asset => 'assets/tools/$name.vec';
}
