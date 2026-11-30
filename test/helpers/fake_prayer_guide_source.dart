import 'dart:io';

import 'package:mre_quran/features/prayer_guide/data/prayer_guide_source.dart';
import 'package:mre_quran/features/prayer_guide/domain/prayer_guide.dart';

/// Serves the bundled prayer guide, checked, without an isolate, so widget
/// tests finish loading.
class FakePrayerGuideSource extends PrayerGuideSource {
  @override
  Future<PrayerGuide> load() async => PrayerGuideSource.decode(
    File(PrayerGuideSource.assetPath).readAsBytesSync(),
  );
}
