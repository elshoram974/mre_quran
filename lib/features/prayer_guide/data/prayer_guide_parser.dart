import 'dart:convert';

import '../domain/prayer_guide.dart';

/// Raised when the guide file breaks its schema.
class PrayerGuideDataException implements Exception {
  /// Creates the exception with a short [message].
  const PrayerGuideDataException(this.message);

  /// What is wrong.
  final String message;

  @override
  String toString() => 'PrayerGuideDataException: $message';
}

/// Reads `assets/prayer_guide/guide.ar.json`, which `tool/build_prayer_guide.py`
/// writes. Pure Dart, so it can run off the main isolate.
///
/// Every topic must carry evidence; ids must be unique; a Quran reference
/// must name a real surah; a hadith reference a known collection.
abstract final class PrayerGuideParser {
  /// Highest schema this build understands.
  static const int supportedSchema = 1;

  /// Parses the file's text.
  static PrayerGuide parse(String json) {
    final root = _map(jsonDecode(json), 'guide');
    if (root['schema'] != supportedSchema) {
      throw PrayerGuideDataException('Unsupported schema ${root['schema']}');
    }
    final sections = [
      for (final item in _list(root['sections'], 'sections'))
        _section(_map(item, 'section')),
    ];
    if (sections.isEmpty) {
      throw const PrayerGuideDataException('No sections');
    }
    final ids = [
      for (final section in sections) ...[
        section.id,
        for (final topic in section.topics) topic.id,
      ],
    ];
    if (ids.toSet().length != ids.length) {
      throw const PrayerGuideDataException('An id is used twice');
    }
    final guide = PrayerGuide(
      sections: sections,
      comparison: _comparison(_map(root['comparison'], 'comparison')),
    );
    for (final row in guide.comparison.rows) {
      if (guide.topicById(row.topicId) == null) {
        throw PrayerGuideDataException('No topic ${row.topicId}');
      }
    }
    return guide;
  }

  static GuideSection _section(Map<String, Object?> json) {
    final id = _string(json, 'id');
    final topics = [
      for (final item in _list(json['topics'], 'topics of $id'))
        _topic(_map(item, 'topic of $id')),
    ];
    if (topics.isEmpty) {
      throw PrayerGuideDataException('Section $id has no topics');
    }
    return GuideSection(
      id: id,
      icon: _enum(GuideIcon.values, json['icon'], 'icon of $id'),
      title: _string(json, 'title'),
      summary: _string(json, 'summary'),
      topics: topics,
    );
  }

  static GuideTopic _topic(Map<String, Object?> json) {
    final id = _string(json, 'id');
    final blocks = [
      for (final item in _list(json['blocks'], 'blocks of $id'))
        _block(_map(item, 'block of $id'), id),
    ];
    final evidence = [
      for (final item in _list(json['evidence'], 'evidence of $id'))
        _evidence(_map(item, 'evidence of $id'), id),
    ];
    if (blocks.isEmpty) {
      throw PrayerGuideDataException('Topic $id has no text');
    }
    if (evidence.isEmpty) {
      throw PrayerGuideDataException('Topic $id has no evidence');
    }
    return GuideTopic(
      id: id,
      title: _string(json, 'title'),
      summary: _string(json, 'summary'),
      blocks: blocks,
      evidence: evidence,
      adhkar: [
        if (json['adhkar'] != null)
          for (final link in _list(json['adhkar'], 'adhkar of $id'))
            if (link is String && link.isNotEmpty)
              link
            else
              throw PrayerGuideDataException('Topic $id has a bad adhkar id'),
      ],
    );
  }

  static GuideBlock _block(Map<String, Object?> json, String topic) =>
      switch (json['type']) {
        'paragraph' => GuideParagraph(_string(json, 'text')),
        'heading' => GuideHeading(_string(json, 'text')),
        'note' => GuideNote(_string(json, 'text')),
        'steps' => GuideSteps(_strings(json['items'], 'steps of $topic')),
        'bullets' => GuideBullets(_strings(json['items'], 'list of $topic')),
        'facts' => GuideFacts([
          for (final item in _list(json['items'], 'facts of $topic'))
            (
              label: _string(_map(item, 'fact of $topic'), 'label'),
              value: _string(_map(item, 'fact of $topic'), 'value'),
            ),
        ]),
        final type => throw PrayerGuideDataException(
          'Topic $topic has a block of unknown type $type',
        ),
      };

  static GuideEvidence _evidence(Map<String, Object?> json, String topic) {
    final about = _string(json, 'about');
    switch (json['type']) {
      case 'quran':
        final surah = json['surah'];
        final from = json['from'];
        final to = json['to'];
        if (surah is! int ||
            from is! int ||
            to is! int ||
            surah < 1 ||
            surah > 114 ||
            from < 1 ||
            to < from) {
          throw PrayerGuideDataException('Topic $topic has a bad ayah range');
        }
        return QuranEvidence(surah: surah, from: from, to: to, about: about);
      case 'hadith':
        final refs = [
          for (final item in _list(json['refs'], 'refs of $topic'))
            _ref(_map(item, 'ref of $topic'), topic),
        ];
        if (refs.isEmpty) {
          throw PrayerGuideDataException('Topic $topic cites no hadith');
        }
        final text = json['text'];
        return HadithEvidence(
          source: _string(json, 'source'),
          refs: refs,
          about: about,
          text: text is String && text.trim().isNotEmpty ? text : null,
        );
      default:
        throw PrayerGuideDataException(
          'Topic $topic has evidence of unknown type',
        );
    }
  }

  static HadithRef _ref(Map<String, Object?> json, String topic) {
    final number = json['number'];
    if (number is! int || number < 1) {
      throw PrayerGuideDataException('Topic $topic has a bad hadith number');
    }
    return HadithRef(
      _enum(HadithBook.values, json['book'], 'book in $topic'),
      number,
    );
  }

  static PrayerComparison _comparison(Map<String, Object?> json) =>
      PrayerComparison(
        rows: [
          for (final item in _list(json['rows'], 'comparison rows'))
            _row(_map(item, 'comparison row')),
        ],
        notes: _strings(json['notes'], 'comparison notes'),
      );

  static ComparisonRow _row(Map<String, Object?> json) {
    final rakat = json['rakat'];
    if (rakat is! int || rakat < 1) {
      throw const PrayerGuideDataException('A comparison row has bad rak\'at');
    }
    return ComparisonRow(
      prayer: _enum(GuidePrayer.values, json['prayer'], 'prayer'),
      topicId: _string(json, 'topic'),
      rakat: rakat,
      recitation: _enum(
        PrayerRecitation.values,
        json['recitation'],
        'recitation',
      ),
      before: _sunnah(json['before']),
      after: _sunnah(json['after']),
    );
  }

  static List<SunnahCount> _sunnah(Object? value) => [
    for (final item in _list(value, 'sunnah'))
      SunnahCount(
        counts: [
          for (final count in _list(_map(item, 'sunnah')['counts'], 'counts'))
            if (count is int && count > 0)
              count
            else
              throw const PrayerGuideDataException('A bad sunnah count'),
        ],
        kind: _enum(SunnahKind.values, _map(item, 'sunnah')['kind'], 'kind'),
      ),
  ];

  static T _enum<T extends Enum>(List<T> values, Object? name, String what) {
    for (final value in values) {
      if (value.name == name) return value;
    }
    throw PrayerGuideDataException('Unknown $what: $name');
  }

  static Map<String, Object?> _map(Object? value, String what) {
    if (value is Map<String, Object?>) return value;
    throw PrayerGuideDataException('Expected an object for $what');
  }

  static List<Object?> _list(Object? value, String what) {
    if (value is List<Object?>) return value;
    throw PrayerGuideDataException('Expected a list for $what');
  }

  static List<String> _strings(Object? value, String what) {
    final items = [
      for (final item in _list(value, what))
        if (item is String && item.trim().isNotEmpty)
          item
        else
          throw PrayerGuideDataException('Empty item in $what'),
    ];
    if (items.isEmpty) throw PrayerGuideDataException('Nothing in $what');
    return items;
  }

  static String _string(Map<String, Object?> json, String key) {
    final value = json[key];
    if (value is String && value.trim().isNotEmpty) return value;
    throw PrayerGuideDataException('Missing "$key"');
  }
}
