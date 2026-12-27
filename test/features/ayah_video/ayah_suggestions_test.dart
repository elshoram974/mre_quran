import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/ayah_video/data/ayah_suggestions.dart';
import 'package:mre_quran/features/ayah_video/domain/ayah_suggestion.dart';
import 'package:mre_quran/features/ayah_video/domain/video_background.dart';
import 'package:mre_quran/features/ayah_video/domain/video_sound.dart';
import 'package:mre_quran/features/quran_index/data/quran_metadata_parser.dart';
import 'package:mre_quran/features/recitation/data/reciters_catalogue.dart';

/// The backgrounds the app offers.
List<VideoBackground> backgroundsOfTheApp() => [
  for (final row in jsonDecode(
    File('assets/ayah_video/backgrounds.json').readAsStringSync(),
  ) as List<Object?>)
    VideoBackground.fromJson(row! as Map<String, Object?>)!,
];

void main() {
  final backgrounds = backgroundsOfTheApp();

  test('every suggestion is of ayahs, backgrounds and a voice there are', () {
    final metadata = QuranMetadataParser.parse(
      File('assets/quran/quran-data.xml').readAsStringSync(),
    );
    final ids = {for (final background in backgrounds) background.id};
    for (final suggestion in ayahSuggestions) {
      final name = '${suggestion.surah}:${suggestion.first}';
      expect(
        suggestion.last,
        inInclusiveRange(
          suggestion.first,
          metadata.surah(suggestion.surah).ayahCount,
        ),
        reason: name,
      );
      expect(ids, containsAll(suggestion.backgrounds), reason: name);
      expect(
        RecitersCatalogue.byId(suggestion.reciterId)?.qiraaId,
        'hafs',
        reason: name,
      );
    }
  });

  test('what an ayah names tells its sections', () {
    expect(
      sectionsNamedIn('وهي تجري بهم في موج كالجبال').first,
      VideoSection.sea,
    );
    expect(sectionsNamedIn('هو الذي يريكم البرق').first, VideoSection.night);
    expect(sectionsNamedIn('قل هو الله أحد'), isEmpty);
  });

  test('every sound is in the app', () {
    for (final sound in VideoSound.values) {
      expect(
        File('assets/ayah_video/sounds/${sound.name}.m4a').existsSync(),
        isTrue,
      );
    }
    expect(
      VideoSound.of(backgrounds.firstWhere((b) => b.id == 'lightning')).first,
      VideoSound.thunder,
    );
  });
}
