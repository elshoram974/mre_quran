import 'dart:io';

import 'package:mre_quran/features/prayer_guide/data/prayer_guide_source.dart';
import 'package:mre_quran/features/prayer_guide/domain/prayer_guide.dart';

/// Serves the bundled prayer guide, checked, without an isolate, so widget
/// tests finish loading.
class FakePrayerGuideSource extends PrayerGuideSource {
  /// Creates the source; with [hold], the guide is read only once it
  /// completes.
  FakePrayerGuideSource([this.hold]);

  /// When set, the guide is read only once it completes.
  final Future<void>? hold;

  @override
  Future<PrayerGuide> load() async {
    await hold;
    return PrayerGuideSource.decode(
      File(PrayerGuideSource.assetPath).readAsBytesSync(),
    );
  }
}
