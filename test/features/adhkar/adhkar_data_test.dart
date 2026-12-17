import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/adhkar/data/adhkar_parser.dart';
import 'package:mre_quran/features/adhkar/data/adhkar_source.dart';
import 'package:mre_quran/features/adhkar/domain/adhkar_collection.dart';
import 'package:mre_quran/features/adhkar/domain/dhikr.dart';
import 'package:mre_quran/features/adhkar/domain/quran_passage.dart';
import 'package:mre_quran/features/adhkar/presentation/quick_access_row.dart';
import 'package:mre_quran/features/quran_index/data/quran_metadata_parser.dart';
import 'package:mre_quran/features/quran_index/data/quran_metadata_source.dart';

/// Serves asset bytes from disk, with optional replacements.
class _DiskBundle extends CachingAssetBundle {
  _DiskBundle([this.overrides = const {}]);

  final Map<String, Uint8List> overrides;

  @override
  Future<ByteData> load(String key) async {
    final bytes = overrides[key] ?? File(key).readAsBytesSync();
    return ByteData.sublistView(bytes);
  }
}

Map<String, Object?> _entry({
  int order = 1,
  int count = 1,
  Object? source = 'مصدر',
}) => {
  'order': order,
  'content': 'ذكر',
  'count': count,
  'count_description': 'مرة',
  'fadl': '',
  'source': source,
  'type': 0,
  'audio': '',
  'hadith_text': '',
  'explanation_of_hadith_vocabulary': '',
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('bundled data', () {
    test('deceased and forgiveness prayers load with their evidence', () async {
      final catalog = await AdhkarSource(bundle: _DiskBundle()).load();
      final collection = catalog.byId('deceased_believers_duas')!;
      expect(collection.group.id, 'janaza');
      expect(collection.title('ar'), 'أدعية للمتوفى والوالدين والمؤمنين');
      expect(
        collection.title('en'),
        'Prayers for the deceased, parents and believers',
      );
      expect(collection.entries, hasLength(4));
      expect(collection.entries[0].source, contains('مسلم (920)'));
      expect(collection.entries[0].text, contains('أَبِي سَلَمَةَ'));
      expect(collection.entries[1].source, contains('مسلم (974)'));
      expect(
        collection.entries[2].quran!.spans.single,
        const AyahSpan(surah: 14, from: 41, to: 41),
      );
      expect(
        collection.entries[3].quran!.spans.single,
        const AyahSpan(surah: 59, from: 10, to: 10),
      );
      expect(catalog.byId('hisn_55')!.entries, hasLength(3));
      final prophetic = catalog.byId('prophetic_duas')!;
      expect(
        prophetic.entries.any(
          (entry) =>
              (entry.source?.contains('مسلم (2719)') ?? false) &&
              entry.text.contains('خَطِيئَتِي'),
        ),
        isTrue,
      );
    });

    test('the dua for the deceased keeps the order of the sheet, each line '
        'with its evidence or marked as a general dua', () async {
      final catalog = await AdhkarSource(bundle: _DiskBundle()).load();
      final collection = catalog.byId('deceased_dua')!;
      expect(collection.group.id, 'janaza');
      expect(collection.title('ar'), 'دعاء للمتوفى');
      final entries = collection.entries;
      expect(entries, hasLength(16));
      expect(entries[0].source, contains('مسلم (963)'));
      expect(entries[0].text, startsWith('أَبْدِلْهُ دَارًا'));
      expect(entries[3].source, contains('مالك في الموطأ (536)'));
      expect(entries[12].source, contains('ابن ماجه (1499)'));
      expect(entries[14].source, contains('مالك في الموطأ (536)'));
      expect(entries[15].source, contains('أبو داود (3221)'));
      const general = 'دعاء عام، ليس من لفظ حديث.';
      for (final i in [1, 2, 4, 5, 6, 7, 8, 9, 10, 11, 13]) {
        expect(entries[i].source, startsWith(general), reason: '$i');
        expect(entries[i].hadithText, isNull, reason: '$i');
      }
      // The lines with no basis that the sheet had are not there.
      for (final entry in entries) {
        expect(entry.text, isNot(contains('نُقْسِمُ')));
        expect(entry.hasFeminine, isTrue, reason: entry.text);
      }
      expect(
        entries[12].textFor(DuaAddressee.woman),
        contains('فُلاَنَةَ بِنْتَ فُلاَنٍ'),
      );
      // The grave stays masculine: only the deceased's words change.
      expect(
        entries[8].textFor(DuaAddressee.woman),
        allOf(contains('قَبْرَهَا'), contains('تَجْعَلْهُ')),
      );
    });

    test(
      'ruqyah has its own group, the Quran first, then the sunnah',
      () async {
        final catalog = await AdhkarSource(bundle: _DiskBundle()).load();
        final ruqya = catalog.byId('ruqya')!;
        expect(ruqya.group.id, 'ruqya');
        expect(ruqya.group.section, AdhkarSection.duas);
        expect(ruqya.title('ar'), 'الرقية الشرعية');
        final spans = [
          for (final entry in ruqya.entries)
            if (entry.quran case final quran?) quran.spans.first,
        ];
        expect(spans.take(3), const [
          AyahSpan(surah: 1, from: 1, to: 7),
          AyahSpan(surah: 2, from: 255, to: 255),
          AyahSpan(surah: 2, from: 285, to: 286),
        ]);
        for (final source in [
          'مسلم (2185)',
          'البخاري (5745)',
          'مسلم (2202)',
          'البخاري (5675)',
        ]) {
          expect(
            ruqya.entries.any((entry) => entry.source!.contains(source)),
            isTrue,
            reason: source,
          );
        }
        expect(
          ruqya.entries.firstWhere((e) => e.source!.contains('2202')).repeat,
          7,
        );
      },
    );

    test('every dua with words for a woman differs from the words for a man, '
        'and the funeral prayer has them', () async {
      final catalog = await AdhkarSource(bundle: _DiskBundle()).load();
      final feminine = [
        for (final collection in catalog.collections)
          for (final entry in collection.entries)
            if (entry.hasFeminine) entry,
      ];
      expect(feminine.length, greaterThan(25));
      for (final entry in feminine) {
        expect(entry.feminineText, isNot(entry.text));
        expect(entry.quran, isNull);
      }
      final funeral = catalog.byId('hisn_55')!.entries.first;
      expect(
        funeral.textFor(DuaAddressee.woman),
        allOf(contains('وَاعْفُ عَنْهَا'), isNot(contains('عَنْهُ'))),
      );
    });

    test(
      'loads, verifies, and splits the shared file into collections',
      () async {
        final catalog = await AdhkarSource(bundle: _DiskBundle()).load();
        expect(catalog.collections.map((c) => c.id).take(5).toList(), [
          'morning',
          'evening',
          'sleep',
          'wake',
          'after_prayer',
        ]);
        // The Hisn chapters come from the included manifest.
        expect(catalog.byId('hisn_4'), isNotNull);
        expect(catalog.collections.length, greaterThan(40));
        expect(catalog.groups.map((g) => g.id), contains('travel'));
        expect(catalog.byId('after_prayer')!.group.id, 'prayer');
        expect(catalog.byId('after_prayer')!.sessionWindowMinutes, 30);
        final morning = catalog.byId('morning')!;
        final evening = catalog.byId('evening')!;
        expect(morning.group.id, 'daily');
        expect(morning.entries, isNotEmpty);
        expect(evening.entries, isNotEmpty);
        // Variant 1 is morning only, 2 is evening only, 0 is both.
        expect(morning.entries.every((e) => e.variant != 2), isTrue);
        expect(evening.entries.every((e) => e.variant != 1), isTrue);
        expect(
          morning.entries.where((e) => e.variant == 0).map((e) => e.order),
          evening.entries.where((e) => e.variant == 0).map((e) => e.order),
        );
      },
    );

    test('the popular lists are all in the bundled data', () async {
      final catalog = await AdhkarSource(bundle: _DiskBundle()).load();
      // Quick access, istikhara, a new garment, and the lists added from the
      // sunnah; a missing id would leave a dead chip or a gap.
      for (final id in [
        ...QuickAccessRow.ids,
        'hisn_15',
        'food_duas',
        'sky_duas',
        'kids_duas',
        'ride_duas',
        'karb_duas',
        'mosque_exit',
        'sneeze_duas',
        'tasbih',
      ]) {
        expect(catalog.byId(id), isNotNull, reason: id);
      }
      for (final id in ['quran', 'duas']) {
        expect(catalog.groupById(id), isNotNull, reason: id);
      }
    });

    test('the day\'s adhkar and the duas for a need are told apart by their '
        'group', () async {
      final catalog = await AdhkarSource(bundle: _DiskBundle()).load();
      List<String> ids(AdhkarSection section) =>
          catalog.groupsIn(section).map((group) => group.id).toList();
      expect(ids(AdhkarSection.adhkar), ['daily', 'prayer', 'home', 'virtue']);
      expect(ids(AdhkarSection.duas), [
        'quran',
        'duas',
        'ruqya',
        'worry',
        'janaza',
        'weather',
        'social',
        'travel',
      ]);
      // Every group is in one section and none is left out.
      expect(
        ids(AdhkarSection.adhkar).length + ids(AdhkarSection.duas).length,
        catalog.groups.length,
      );
    });

    test('a dhikr that needs a line of context carries one', () async {
      final catalog = await AdhkarSource(bundle: _DiskBundle()).load();
      final sneeze = catalog.byId('sneeze_duas')!.entries;
      expect(sneeze.map((entry) => entry.label), everyElement(isNotNull));
    });

    test('every dhikr has words, a repeat count, and its evidence', () async {
      final catalog = await AdhkarSource(bundle: _DiskBundle()).load();
      for (final collection in catalog.collections) {
        expect(collection.titles['ar'], isNotEmpty);
        for (final entry in collection.entries) {
          expect(
            entry.text.trim().isNotEmpty || entry.quran != null,
            isTrue,
            reason: '${entry.order}',
          );
          expect(entry.repeat, greaterThanOrEqualTo(1));
          // The adhkar must have evidence; a dua may have none.
          if (collection.group.section == AdhkarSection.adhkar) {
            expect(entry.hasEvidence, isTrue, reason: '${entry.order}');
            expect(entry.source!.trim(), isNotEmpty, reason: '${entry.order}');
          }
        }
      }
    });

    test('every Quran passage names ayahs that exist', () async {
      final catalog = await AdhkarSource(bundle: _DiskBundle()).load();
      final metadata = QuranMetadataParser.parse(
        File(QuranMetadataSource.assetPath).readAsStringSync(),
      );
      var passages = 0;
      for (final collection in catalog.collections) {
        for (final entry in collection.entries) {
          for (final span in entry.quran?.spans ?? const <AyahSpan>[]) {
            passages++;
            expect(
              span.to,
              lessThanOrEqualTo(metadata.surah(span.surah).ayahCount),
              reason: '${collection.id} ${entry.order}',
            );
          }
        }
      }
      expect(passages, greaterThan(0));
    });

    test('the Quran is recited in the lists of recitation and said as a '
        'supplication in the lists of duas', () async {
      final catalog = await AdhkarSource(bundle: _DiskBundle()).load();
      for (final id in ['sleep', 'wake', 'after_prayer', 'ruqya']) {
        final passages = [
          for (final entry in catalog.byId(id)!.entries)
            if (entry.quran != null) entry.quran!,
        ];
        expect(passages, isNotEmpty, reason: id);
        expect(passages.every((p) => p.recited), isTrue, reason: id);
      }
      for (final id in ['quran_duas', 'deceased_believers_duas']) {
        final passages = [
          for (final entry in catalog.byId(id)!.entries)
            if (entry.quran != null) entry.quran!,
        ];
        expect(passages, isNotEmpty, reason: id);
        expect(passages.any((p) => p.recited), isFalse, reason: id);
      }
    });

    test(
      'the after-prayer list marks what is said after one prayer only',
      () async {
        final catalog = await AdhkarSource(bundle: _DiskBundle()).load();
        final only = [
          for (final entry in catalog.byId('after_prayer')!.entries)
            if (entry.onlyAfter.isNotEmpty) entry,
        ];
        expect(only, hasLength(2));
        // The ten tahlils are after Maghrib (Tirmidhi 3534), the dua for
        // beneficial knowledge after the Fajr salam (Ibn Majah 925).
        expect(only.first.onlyAfter, {'maghrib'});
        expect(only.first.repeat, 10);
        expect(only.last.onlyAfter, {'fajr'});
        expect(only.last.repeat, 1);
      },
    );

    test('refuses a file changed by even one character', () async {
      final bytes = File('assets/adhkar/morning_evening.ar.json')
          .readAsBytesSync();
      final changed = Uint8List.fromList([...bytes, 0x20]);
      expect(
        AdhkarSource(
          bundle: _DiskBundle({
            'assets/adhkar/morning_evening.ar.json': changed,
          }),
        ).load(),
        throwsA(isA<AdhkarIntegrityException>()),
      );
    });
  });

  group('AdhkarParser', () {
    test(
      'reads the words for a woman and rejects ones that change nothing',
      () {
        final entry = {..._entry(), 'content_feminine': 'ذكرى'};
        expect(
          AdhkarParser.parseEntries(jsonEncode([entry])).single.feminineText,
          'ذكرى',
        );
        expect(
          () => AdhkarParser.parseEntries(
            jsonEncode([
              {..._entry(), 'content_feminine': 'ذكر'},
            ]),
          ),
          throwsA(isA<AdhkarDataException>()),
        );
      },
    );

    test('an adhkar entry needs evidence, a dua entry may have none', () {
      final entries = AdhkarParser.parseEntries(
        jsonEncode([_entry(source: ''), _entry(order: 2)]),
      );
      expect(entries.first.source, isNull);
      expect(entries.first.hasEvidence, isFalse);
      expect(entries.last.hasEvidence, isTrue);
      const spec = AdhkarCollectionSpec(
        id: 'a',
        titles: {'ar': 'س'},
        icon: AdhkarIcon.generic,
        file: 'a.json',
        sha256: 'x',
        variants: {0},
      );
      const adhkar = AdhkarGroup(id: 'g', titles: {'ar': 'س'});
      const duas = AdhkarGroup(
        id: 'd',
        titles: {'ar': 'س'},
        section: AdhkarSection.duas,
      );
      expect(
        () => spec.build(entries, adhkar),
        throwsA(isA<AdhkarDataException>()),
      );
      expect(spec.build([entries.last], adhkar).entries, hasLength(1));
      expect(spec.build(entries, duas).entries, hasLength(2));
    });

    test('rejects a repeat count below one and duplicate orders', () {
      expect(
        () => AdhkarParser.parseEntries(jsonEncode([_entry(count: 0)])),
        throwsA(isA<AdhkarDataException>()),
      );
      expect(
        () => AdhkarParser.parseEntries(jsonEncode([_entry(), _entry()])),
        throwsA(isA<AdhkarDataException>()),
      );
    });

    test('rejects a manifest with a bad schema, time, or title', () {
      Map<String, Object?> collection({
        Object? time = '05:30',
        Object? ar = 'س',
      }) => {
        'id': 'a',
        'title': {'ar': ar},
        'file': 'a.json',
        'sha256': 'x',
        'variants': [0],
        'reminderTime': time,
      };
      String manifest(Map<String, Object?> c, {int schema = 1}) => jsonEncode({
        'schema': schema,
        'collections': [c],
      });

      expect(
        AdhkarParser.parseManifest(manifest(collection())).specs,
        hasLength(1),
      );
      for (final bad in [
        manifest(collection(), schema: 2),
        manifest(collection(time: '5:30')),
        manifest(collection(time: '24:00')),
        manifest(collection(ar: null)),
      ]) {
        expect(
          () => AdhkarParser.parseManifest(bad),
          throwsA(isA<AdhkarDataException>()),
        );
      }
    });

    test('reads the group, its section and the prayer window, and rejects a '
        'bad window', () {
      Map<String, Object?> collection({Object? window, Object? group}) => {
        'id': 'a',
        'title': {'ar': 'س'},
        'file': 'a.json',
        'sha256': 'x',
        'variants': [0],
        'group': group,
        'sessionWindowMinutes': window,
      };
      String manifest(Map<String, Object?> c) => jsonEncode({
        'schema': 1,
        'collections': [c],
      });

      final spec = AdhkarParser.parseManifest(
        manifest(collection(window: 30, group: 'prayer')),
      ).specs.single;
      expect(spec.groupId, 'prayer');
      expect(spec.sessionWindowMinutes, 30);
      // A group says which section it is in; one that says nothing, or
      // something unknown, is with the adhkar.
      final groups = AdhkarParser.parseManifest(
        jsonEncode({
          'schema': 1,
          'groups': [
            for (final (id, section) in [
              ('a', 'duas'),
              ('b', 'adhkar'),
              ('c', null),
              ('d', 'other'),
            ])
              {
                'id': id,
                'title': {'ar': id},
                'section': ?section,
              },
          ],
          'collections': [collection()],
        }),
      ).groups;
      expect(groups.map((group) => group.section), [
        AdhkarSection.duas,
        AdhkarSection.adhkar,
        AdhkarSection.adhkar,
        AdhkarSection.adhkar,
      ]);
      for (final bad in [0, -5, '30']) {
        expect(
          () => AdhkarParser.parseManifest(manifest(collection(window: bad))),
          throwsA(isA<AdhkarDataException>()),
        );
      }
    });

    test(
      'reads which prayers a dhikr is said after, and rejects an unknown one',
      () {
        Map<String, Object?> entry(Object? when) => {
          ..._entry(order: 1),
          'when': when,
        };
        final parsed = AdhkarParser.parseEntries(
          jsonEncode([
            entry(['fajr', 'maghrib']),
          ]),
        );
        expect(parsed.single.onlyAfter, {'fajr', 'maghrib'});
        expect(
          AdhkarParser.parseEntries(jsonEncode([entry(null)])).single.onlyAfter,
          isEmpty,
        );
        for (final bad in [
          ['noon'],
          'fajr',
          [1],
        ]) {
          expect(
            () => AdhkarParser.parseEntries(jsonEncode([entry(bad)])),
            throwsA(isA<AdhkarDataException>()),
          );
        }
      },
    );

    test('reads a Quran passage and rejects a bad range', () {
      Map<String, Object?> entry(Object? quran, {String content = ''}) => {
        ..._entry(order: 1),
        'content': content,
        'quran': quran,
      };
      final parsed = AdhkarParser.parseEntries(
        jsonEncode([
          entry({
            'recited': true,
            'ranges': [
              {'surah': 2, 'from': 255, 'to': 255},
            ],
          }),
        ]),
      );
      expect(parsed.single.quran!.recited, isTrue);
      expect(parsed.single.quran!.spans.single.surah, 2);
      expect(parsed.single.text, isEmpty);
      for (final bad in [
        <String, Object?>{'recited': true, 'ranges': <Object?>[]},
        {
          'recited': true,
          'ranges': [
            {'surah': 0, 'from': 1, 'to': 1},
          ],
        },
        {
          'recited': true,
          'ranges': [
            {'surah': 2, 'from': 5, 'to': 4},
          ],
        },
        // It must say whether it is recited.
        {
          'ranges': [
            {'surah': 2, 'from': 255, 'to': 255},
          ],
        },
      ]) {
        expect(
          () => AdhkarParser.parseEntries(jsonEncode([entry(bad)])),
          throwsA(isA<AdhkarDataException>()),
        );
      }
      // Without a passage the words are required.
      expect(
        () => AdhkarParser.parseEntries(jsonEncode([entry(null)])),
        throwsA(isA<AdhkarDataException>()),
      );
    });

    test('an unknown icon name falls back to the generic icon', () {
      final specs = AdhkarParser.parseManifest(
        jsonEncode({
          'schema': 1,
          'collections': [
            {
              'id': 'a',
              'title': {'ar': 'س'},
              'icon': 'rocket',
              'file': 'a.json',
              'sha256': 'x',
              'variants': [0],
            },
          ],
        }),
      );
      expect(specs.specs.single.icon.name, 'generic');
      expect(specs.specs.single.reminderMinutes, isNull);
    });
  });
}
