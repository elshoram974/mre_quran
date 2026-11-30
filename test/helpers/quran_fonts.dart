import 'package:flutter/services.dart';

/// Loads the app's bundled Quran font, Amiri Quran, into the test engine, so
/// text set in it (the surah banner, the words around a Mushaf page) is
/// measured and drawn as on a phone; with [mushafScript], the King Fahd
/// Complex script too.
///
/// Call it from `setUpAll`.
Future<void> loadQuranFonts({bool mushafScript = false}) async {
  for (final (family, asset) in [
    ('AmiriQuran', 'assets/fonts/amiri_quran/AmiriQuran-Regular.ttf'),
    if (mushafScript)
      ('KfgqpcHafs', 'assets/fonts/kfgqpc_hafs/uthmanic_hafs_v20.ttf'),
  ]) {
    await (FontLoader(family)..addFont(rootBundle.load(asset))).load();
  }
}
