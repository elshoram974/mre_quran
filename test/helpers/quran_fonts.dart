import 'package:flutter/services.dart';

/// Loads the app's bundled Quran font, Amiri Quran, into the test engine, so
/// text set in it (the surah banner, the words around a Mushaf page) is
/// measured and drawn as on a phone; with [mushafScript], the King Fahd
/// Complex script too; with [readings], its scripts of the other readings.
///
/// With [uiFont], an Arabic font also stands in for the app's own font
/// (Roboto, in a test), so words set in it, such as the header and footer
/// around a Mushaf page, are measured near a phone's widths, not as the test
/// font's wide squares.
///
/// Call it from `setUpAll`.
Future<void> loadQuranFonts({
  bool mushafScript = false,
  bool uiFont = false,
  bool readings = false,
}) async {
  for (final (family, asset) in [
    ('AmiriQuran', 'assets/fonts/amiri_quran/AmiriQuran-Regular.ttf'),
    if (uiFont) ('Roboto', 'assets/fonts/amiri_quran/AmiriQuran-Regular.ttf'),
    if (mushafScript)
      ('KfgqpcHafs', 'assets/fonts/kfgqpc_hafs/uthmanic_hafs_v20.ttf'),
    if (readings) ...[
      ('KfgqpcWarsh', 'assets/fonts/kfgqpc_riwayat/uthmanic_warsh_v21.ttf'),
      ('KfgqpcQalon', 'assets/fonts/kfgqpc_riwayat/uthmanic_qaloun_v21.ttf'),
      ('KfgqpcDouri', 'assets/fonts/kfgqpc_riwayat/uthmanic_douri_v20.ttf'),
      ('KfgqpcShubah', 'assets/fonts/kfgqpc_riwayat/uthmanic_shuba_v20.ttf'),
    ],
  ]) {
    await (FontLoader(family)..addFont(rootBundle.load(asset))).load();
  }
}
