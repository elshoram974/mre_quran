import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/prayer_guide/data/prayer_guide_parser.dart';
import 'package:mre_quran/features/prayer_guide/data/prayer_guide_source.dart';
import 'package:mre_quran/features/prayer_guide/domain/prayer_guide.dart';
import 'package:mre_quran/features/quran_index/data/quran_metadata_parser.dart';

Uint8List _assetBytes() => File(PrayerGuideSource.assetPath).readAsBytesSync();

/// The bundled guide's JSON with [edit] applied, as text.
String _edited(void Function(Map<String, dynamic> root) edit) {
  final root = jsonDecode(utf8.decode(_assetBytes())) as Map<String, dynamic>;
  edit(root);
  return jsonEncode(root);
}

Map<String, dynamic> _firstTopic(Map<String, dynamic> root) =>
    (((root['sections'] as List).first as Map<String, dynamic>)['topics']
                as List)
            .first
        as Map<String, dynamic>;

void main() {
  final guide = PrayerGuideSource.decode(_assetBytes());

  group('the bundled guide', () {
    test('matches its recorded checksum and parses', () {
      expect(guide.sections, hasLength(greaterThanOrEqualTo(6)));
      expect(guide.topics.length, greaterThanOrEqualTo(20));
    });

    test('a changed byte is refused', () {
      final bytes = Uint8List.fromList(_assetBytes());
      bytes[bytes.length - 2] ^= 0x01;
      expect(
        () => PrayerGuideSource.decode(bytes),
        throwsA(isA<PrayerGuideIntegrityException>()),
      );
    });

    test('covers what was asked for', () {
      for (final id in [
        'five_overview',
        'fajr',
        'dhuhr',
        'asr',
        'maghrib',
        'isha',
        'jumuah',
        'steps',
        'pillars',
        'rawatib',
        'witr',
        'shaf',
        'tarawih',
        'eid',
        'janazah',
        'duha',
        'istikhara',
        'sahw',
        'tilawa',
      ]) {
        expect(guide.topicById(id), isNotNull, reason: id);
      }
    });

    test('ids are unique', () {
      final ids = [
        for (final section in guide.sections) ...[
          section.id,
          for (final topic in section.topics) topic.id,
        ],
      ];
      expect(ids.toSet(), hasLength(ids.length));
    });

    test('the funeral prayer gives its method with its evidence', () {
      final topic = guide.topicById('janazah')!;
      final steps = topic.blocks.whereType<GuideSteps>().single.items;
      expect(steps, hasLength(6));
      expect(steps[1], contains('الفاتحة'));
      expect(steps[2], contains('على النبي'));
      expect(steps[3], contains('اللهم اغفر له وارحمه'));
      expect(steps[5], contains('يسلّم'));
      expect(topic.plainText, contains('ولا ركوع فيها ولا سجود'));
      final refs = [
        for (final e in topic.evidence.whereType<HadithEvidence>()) ...e.refs,
      ];
      expect(
        refs,
        containsAll(const [
          HadithRef(HadithBook.bukhari, 1333),
          HadithRef(HadithBook.bukhari, 1335),
          HadithRef(HadithBook.muslim, 963),
          HadithRef(HadithBook.ibnmajah, 1503),
        ]),
      );
    });

    test('every topic has text and evidence', () {
      for (final topic in guide.topics) {
        expect(topic.blocks, isNotEmpty, reason: topic.id);
        expect(topic.evidence, isNotEmpty, reason: topic.id);
        expect(topic.title.trim(), isNotEmpty);
        expect(topic.summary.trim(), isNotEmpty);
      }
    });

    test('every hadith names its collection and number, every ayah exists', () {
      final metadata = QuranMetadataParser.parse(
        File('assets/quran/quran-data.xml').readAsStringSync(),
      );
      for (final topic in guide.topics) {
        for (final evidence in topic.evidence) {
          expect(evidence.about.trim(), isNotEmpty, reason: topic.id);
          switch (evidence) {
            case QuranEvidence(:final surah, :final from, :final to):
              expect(surah, inInclusiveRange(1, 114));
              expect(
                to,
                lessThanOrEqualTo(metadata.surah(surah).ayahCount),
                reason: '${topic.id} $surah:$to',
              );
              expect(from, inInclusiveRange(1, to));
            case HadithEvidence(:final source, :final refs):
              expect(refs, isNotEmpty, reason: topic.id);
              expect(source, startsWith('أخرجه '), reason: topic.id);
              for (final ref in refs) {
                expect(source, contains('(${ref.number}'), reason: topic.id);
              }
          }
        }
      }
    });

    test('the confirmed Sunnahs follow Umm Habiba and Ibn Umar', () {
      final rawatib = guide.topicById('rawatib')!;
      final cited = {
        for (final evidence in rawatib.evidence.whereType<HadithEvidence>())
          ...evidence.refs,
      };
      expect(cited, contains(const HadithRef(HadithBook.muslim, 728)));
      expect(cited, contains(const HadithRef(HadithBook.bukhari, 1180)));
      expect(cited, contains(const HadithRef(HadithBook.muslim, 729)));
      final rows = {for (final row in guide.comparison.rows) row.prayer: row};
      expect(rows[GuidePrayer.fajr]!.before.single.counts, [2]);
      expect(rows[GuidePrayer.fajr]!.before.single.kind, SunnahKind.confirmed);
      expect(rows[GuidePrayer.dhuhr]!.before.first.counts, [4, 2]);
      expect(rows[GuidePrayer.dhuhr]!.after.first.counts, [2]);
      expect(rows[GuidePrayer.maghrib]!.after.single.counts, [2]);
      expect(rows[GuidePrayer.isha]!.after.single.counts, [2]);
      expect(rows[GuidePrayer.asr]!.before.single.kind, SunnahKind.optional);
    });

    test('the comparison has the five prayers and Jumuah, each a topic', () {
      expect(
        guide.comparison.rows.map((row) => row.prayer),
        GuidePrayer.values,
      );
      expect(guide.comparison.rows.map((row) => row.rakat), [2, 4, 4, 3, 4, 2]);
      for (final row in guide.comparison.rows) {
        expect(guide.topicById(row.topicId), isNotNull);
      }
    });

    test('adhkar links name lists the adhkar have', () {
      final ids = <String>{};
      for (final file in [
        'assets/adhkar/manifest.json',
        'assets/adhkar/hisn_manifest.json',
      ]) {
        final manifest =
            jsonDecode(File(file).readAsStringSync()) as Map<String, dynamic>;
        for (final collection in manifest['collections'] as List) {
          ids.add((collection as Map<String, dynamic>)['id'] as String);
        }
      }
      final links = [for (final topic in guide.topics) ...topic.adhkar];
      expect(links, contains('hisn_28'));
      for (final link in links) {
        expect(ids, contains(link));
      }
    });
  });

  group('the parser refuses', () {
    test('a topic without evidence', () {
      final json = _edited(
        (root) => _firstTopic(root)['evidence'] = <Object?>[],
      );
      expect(
        () => PrayerGuideParser.parse(json),
        throwsA(isA<PrayerGuideDataException>()),
      );
    });

    test('an id used twice', () {
      final json = _edited((root) {
        final topics =
            ((root['sections'] as List).first as Map<String, dynamic>)['topics']
                as List;
        (topics[1] as Map<String, dynamic>)['id'] =
            (topics[0] as Map<String, dynamic>)['id'];
      });
      expect(
        () => PrayerGuideParser.parse(json),
        throwsA(isA<PrayerGuideDataException>()),
      );
    });

    test('a surah that does not exist', () {
      final json = _edited((root) {
        final evidence = _firstTopic(root)['evidence'] as List;
        (evidence.first as Map<String, dynamic>)['surah'] = 115;
      });
      expect(
        () => PrayerGuideParser.parse(json),
        throwsA(isA<PrayerGuideDataException>()),
      );
    });

    test('a hadith with no reference', () {
      final json = _edited((root) {
        final evidence = _firstTopic(root)['evidence'] as List;
        final hadith = evidence.firstWhere(
          (item) => (item as Map<String, dynamic>)['type'] == 'hadith',
        );
        (hadith as Map<String, dynamic>)['refs'] = <Object?>[];
      });
      expect(
        () => PrayerGuideParser.parse(json),
        throwsA(isA<PrayerGuideDataException>()),
      );
    });

    test('a newer schema', () {
      final json = _edited((root) => root['schema'] = 2);
      expect(
        () => PrayerGuideParser.parse(json),
        throwsA(isA<PrayerGuideDataException>()),
      );
    });
  });
}
