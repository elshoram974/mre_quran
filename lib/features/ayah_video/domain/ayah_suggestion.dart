import 'package:meta/meta.dart';

import '../../quran_index/domain/quran_metadata.dart';
import 'video_background.dart';

/// Ayahs that suit a background, and a voice that suits them.
@immutable
class AyahSuggestion {
  /// Creates a suggestion of [surah]:[first] to [last] (Hafs numbering).
  const AyahSuggestion(
    this.surah,
    this.first,
    this.last, {
    required this.backgrounds,
    required this.reciterId,
  });

  /// The surah.
  final int surah;

  /// Its first ayah.
  final int first;

  /// Its last ayah.
  final int last;

  /// The backgrounds that suit them, the best first.
  final List<String> backgrounds;

  /// The voice.
  final String reciterId;

  /// Whether [ayah] is one of them.
  bool holds(AyahRef ayah) =>
      ayah.surah == surah && ayah.ayah >= first && ayah.ayah <= last;
}

/// The sections of the backgrounds that suit an ayah by what it names, the
/// most named first; empty when it names none of what is shown. [clean] is
/// its text without diacritics.
List<VideoSection> sectionsNamedIn(String clean) {
  final scores = <VideoSection, double>{};
  for (final word in clean.split(RegExp(r'\s+'))) {
    final bare = word.replaceFirst(_joined, '');
    for (final MapEntry(key: section, value: names) in _names.entries) {
      final score = names[bare] ?? names[word];
      if (score != null) scores[section] = (scores[section] ?? 0) + score;
    }
  }
  return scores.keys.toList()..sort((a, b) => scores[b]!.compareTo(scores[a]!));
}

/// What joins the start of a word: and, so, by, as, to, the.
final RegExp _joined = RegExp('^[وف]?(?:[بك]?ال|لل)?');

/// What an ayah may name of each section, and how surely it means it: the
/// sky and the earth are named with much else.
const Map<VideoSection, Map<String, double>> _names = {
  VideoSection.sea: {
    'بحر': 3, 'بحرين': 3, 'بحران': 3, 'بحار': 3, 'موج': 4, 'يم': 3, //
    'فلك': 2, 'سفينة': 2, 'أبحر': 3,
  },
  VideoSection.night: {
    'ليل': 2, 'ليلة': 2, 'ليلا': 2, 'برق': 5, 'برقه': 5, 'رعد': 5, //
    'صواعق': 5, 'نجم': 4, 'نجوم': 4, 'كواكب': 4, 'قمر': 3, 'مصابيح': 4, //
    'بمصابيح': 4, 'طارق': 4, 'بروج': 3, 'بروجا': 3, 'فجر': 2,
  },
  VideoSection.sky: {
    'سماء': 1, 'سماوات': .6, 'سحاب': 4, 'سحابا': 4, 'رياح': 3, 'ريح': 2, //
    'شمس': 2, 'طير': 2, 'غمام': 3, 'سموات': .6,
  },
  VideoSection.mountains: {
    'جبال': 4,
    'جبل': 4,
    'رواسي': 4,
    'طور': 3,
    'راسيات': 3,
  },
  VideoSection.water: {
    'ماء': 2, 'ماؤكم': 4, 'أنهار': 2, 'نهر': 2, 'عيون': 2, 'عيونا': 3, //
    'غيث': 3, 'ينابيع': 4, 'كوثر': 4,
  },
  VideoSection.forest: {
    'شجر': 3, 'شجرة': 2, 'جنات': 1, 'جنة': 1, 'جنتان': 3, 'ظلال': 2, //
    'أشجار': 3,
  },
  VideoSection.flowers: {
    'حدائق': 3, 'بهجة': 3, 'بهيج': 3, 'وردة': 3, 'ريحان': 2, 'روضات': 3, //
    'روضة': 3,
  },
  VideoSection.fields: {
    'أرض': .4,
    'زرع': 3,
    'زرعا': 3,
    'حب': 2,
    'حبا': 2,
    'نبات': 3,
    'نباته': 3,
  },
  VideoSection.snow: {'برد': 3},
};
