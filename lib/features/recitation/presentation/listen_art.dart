import '../../../core/fallback_assets/listen/car.dart';
import '../../../core/fallback_assets/listen/sleep.dart';
import '../../../core/fallback_assets/listen/begin.dart';
import '../../../core/fallback_assets/listen/mulk.dart';
import '../../../core/fallback_assets/listen/kahf.dart';
import '../../../core/fallback_assets/listen/kursi.dart';
import '../../../core/fallback_assets/fallback_art.dart';

/// The picture of a tile of the Listen tab.
enum ListenPicture {
  /// The car mode.
  car(paintListenCar),

  /// The sleep timer.
  sleep(paintListenSleep),

  /// From the beginning.
  begin(paintListenBegin),

  /// Surah al-Mulk.
  mulk(paintListenMulk),

  /// Surah al-Kahf.
  kahf(paintListenKahf),

  /// Ayat al-Kursi.
  kursi(paintListenKursi);

  const ListenPicture(this.draw);

  /// Draws it where the asset is missing.
  final ArtDrawing draw;

  /// The shipped picture.
  String get asset => 'assets/listen_art/$name.vec';
}
