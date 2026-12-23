import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/core/config/app_config.dart';
import 'package:mre_quran/core/maps/osm_http.dart';
import 'package:mre_quran/features/mosques/application/mosque_providers.dart';
import 'package:mre_quran/features/mosques/data/mosque_source.dart';
import 'package:mre_quran/features/mosques/domain/mosque.dart';
import 'package:mre_quran/features/tools/application/tools_feature_search.dart';
import 'package:mre_quran/features/tools/domain/tools_feature.dart';
import 'package:mre_quran/features/tools/domain/tools_search.dart';

import '../../helpers/mosque_fixtures.dart';

Map<String, Object?> _place(
  int id,
  String name,
  String category,
  String type, [
  String? religion,
]) => {
  'osm_type': 'node',
  'osm_id': id,
  'lat': '30',
  'lon': '31',
  'name': name,
  'category': category,
  'type': type,
  'extratags': {'religion': ?religion},
};

/// Nominatim answering by what is asked for; anything else is refused.
class _Http extends OsmHttp {
  _Http(this.answers);

  final Map<String, String> answers;

  final List<String> asked = [];

  @override
  Future<(int, String)> send(
    String method,
    Uri uri, {
    String? body,
    ContentType? type,
    Future<void>? abort,
  }) async {
    final amenity = uri.queryParameters['amenity']!;
    asked.add(amenity);
    final answer = answers[amenity];
    return answer == null ? (503, '') : (200, answer);
  }
}

void main() {
  group('A Nominatim search', () {
    String answer(int mosques, int churches) => jsonEncode([
      for (var i = 0; i < mosques; i++)
        _place(i, 'مسجد', 'amenity', 'place_of_worship', 'muslim'),
      for (var i = 0; i < churches; i++)
        _place(100 + i, 'كنيسة', 'amenity', 'place_of_worship', 'christian'),
    ]);

    test('asks once where the answer is mostly mosques', () async {
      final http = _Http({'place_of_worship': answer(30, 10)});
      final found = await OsmMosqueSource(http: http).around(30, 31, 1000);
      expect(http.asked, ['place_of_worship']);
      expect(found.mosques, hasLength(30));
      expect(found.full, isTrue);
    });

    test('asks by name too where other faiths fill the answer', () async {
      final http = _Http({
        'place_of_worship': answer(3, 37),
        'mosque': answer(9, 0),
      });
      final found = await OsmMosqueSource(http: http).around(51.5, 0, 1000);
      expect(http.asked, ['place_of_worship', 'mosque']);
      // The three of the first answer are among the nine: each once.
      expect(found.mosques, hasLength(9));
      expect(found.full, isTrue);
    });

    test('keeps the first answer when the second fails', () async {
      final http = _Http({'place_of_worship': answer(3, 37)});
      final found = await OsmMosqueSource(http: http).around(51.5, 0, 1000);
      expect(found.mosques, hasLength(3));
    });
  });

  group('Geo', () {
    test('measures along the earth', () {
      // Tahrir Square to the Giza Zoo: about 4.3 km.
      final metres = Geo.metresBetween(30.0444, 31.2357, 30.0131, 31.2089);
      expect(metres, closeTo(4300, 200));
      expect(Geo.metresBetween(30, 31, 30, 31), 0);
      // One degree of latitude is about 111 km anywhere.
      expect(Geo.metresBetween(0, 0, 1, 0), closeTo(111195, 10));
    });
  });

  group('Mosque', () {
    test('is named in the language asked, else its own name', () {
      const mosque = Mosque(
        id: 'node/1',
        latitude: 0,
        longitude: 0,
        names: {'ar': 'مسجد النور', 'en': 'Al-Nour Mosque', '': 'النور'},
      );
      expect(mosque.nameIn('ar'), 'مسجد النور');
      expect(mosque.nameIn('en'), 'Al-Nour Mosque');
      expect(mosque.nameIn('fr'), 'النور');
      const english = Mosque(
        id: 'node/2',
        latitude: 0,
        longitude: 0,
        names: {'en': 'Mosque'},
      );
      expect(english.nameIn('ar'), 'Mosque');
      const unnamed = Mosque(id: 'node/3', latitude: 0, longitude: 0);
      expect(unnamed.nameIn('ar'), isNull);
    });

    test('sorts nearest first, each once', () {
      const near = Mosque(id: 'node/1', latitude: 30.001, longitude: 31);
      const far = Mosque(id: 'way/2', latitude: 30.01, longitude: 31);
      final sorted = NearbyMosques.sorted([far, near, near], 30, 31);
      expect(sorted, [near, far]);
    });
  });

  group('OsmMosqueSource', () {
    test('reads nodes, and the centres of buildings', () {
      final mosques = OsmMosqueSource.parseOverpass(
        jsonEncode({
          'elements': [
            {
              'type': 'node',
              'id': 1,
              'lat': 30.05,
              'lon': 31.25,
              'tags': {
                'name': 'جامع الحسين',
                'name:en': 'Al-Hussein Mosque',
                'addr:street': 'شارع الأزهر',
                'addr:housenumber': '5',
                'addr:city': 'القاهرة',
              },
            },
            {
              'type': 'way',
              'id': 22,
              'center': {'lat': 30.06, 'lon': 31.26},
              'tags': {'amenity': 'place_of_worship'},
            },
            // No place: left out.
            {'type': 'relation', 'id': 3},
          ],
        }),
      );
      expect(mosques, hasLength(2));
      expect(mosques[0].id, 'node/1');
      expect(mosques[0].names, {'en': 'Al-Hussein Mosque', '': 'جامع الحسين'});
      expect(mosques[0].address, 'شارع الأزهر 5, القاهرة');
      expect(mosques[1].id, 'way/22');
      expect(mosques[1].latitude, 30.06);
      expect(mosques[1].names, isEmpty);
      expect(mosques[1].address, isNull);
    });

    test('reads a Nominatim answer, with names and address', () {
      final mosques = OsmMosqueSource.parseNominatim(
        jsonEncode([
          {
            'osm_type': 'way',
            'osm_id': 769798822,
            'lat': '30.0431859',
            'lon': '31.2340165',
            'name': 'مسجد عمر مكرم',
            'category': 'amenity',
            'type': 'place_of_worship',
            'extratags': {'religion': 'muslim'},
            'address': {
              'road': 'شارع عمر مكرم',
              'neighbourhood': 'قصر الدوباره',
              'city': 'القاهرة',
            },
            'namedetails': {
              'name': 'مسجد عمر مكرم',
              'name:en': 'Omar Makram mosque',
            },
          },
          // No point: left out.
          {'osm_type': 'node', 'osm_id': 2},
        ]),
      );
      expect(mosques.single.id, 'way/769798822');
      expect(mosques.single.latitude, 30.0431859);
      expect(mosques.single.nameIn('en'), 'Omar Makram mosque');
      expect(mosques.single.nameIn('ar'), 'مسجد عمر مكرم');
      expect(mosques.single.address, 'شارع عمر مكرم, قصر الدوباره, القاهرة');
      expect(() => OsmMosqueSource.parseNominatim('{}'), throwsFormatException);
    });

    test('lists no street and no other faith among the mosques', () {
      final mosques = OsmMosqueSource.parseNominatim(
        jsonEncode([
          _place(1, 'حارة الجامع الأحمر', 'highway', 'residential'),
          _place(2, 'شارع مسجد الرحمة', 'highway', 'secondary'),
          _place(3, 'كنيسة', 'amenity', 'place_of_worship', 'christian'),
          _place(4, 'Synagogue', 'amenity', 'place_of_worship'),
          _place(5, 'مسجد بلا دين', 'amenity', 'place_of_worship'),
          _place(6, 'الفتح', 'amenity', 'place_of_worship', 'muslim'),
          _place(7, 'الأقمر', 'building', 'mosque'),
          _place(8, 'East London Mosque', 'highway', 'bus_stop'),
        ]),
      );
      expect(mosques.map((m) => m.id), ['node/5', 'node/6', 'node/7']);
    });

    test('asks Nominatim for places of worship in a box around the place', () {
      final uri = OsmMosqueSource.nominatimQuery(30.04449, 31.23571, 1000);
      expect(uri.host, 'nominatim.openstreetmap.org');
      expect(uri.queryParameters['amenity'], 'place_of_worship');
      expect(uri.queryParameters['bounded'], '1');
      final box = uri.queryParameters['viewbox']!
          .split(',')
          .map(double.parse)
          .toList();
      // West, north, east, south of 30.044, 31.236, 1 km each way.
      expect(box[0], closeTo(31.2256, 0.0002));
      expect(box[1], closeTo(30.0530, 0.0002));
      expect(box[2], closeTo(31.2464, 0.0002));
      expect(box[3], closeTo(30.0350, 0.0002));
    });

    test('asks around a place rounded to about 100 m', () {
      final query = OsmMosqueSource.overpassQuery(30.04449, 31.23571, 1000);
      expect(query, contains('around:1000,30.044,31.236'));
      expect(query, contains('"religion"="muslim"'));
      expect(query, contains('out center tags'));
    });

    test('notes a missing mosque in words the mappers read', () {
      final text = const MosqueReport(
        latitude: 30,
        longitude: 31,
        name: '  مسجد الرحمة ',
        facilities: {MosqueFacility.wudu, MosqueFacility.toilets},
        comment: ' جنب المدرسة ',
      ).noteText(AppConfig.name);
      expect(
        text,
        'Missing mosque (amenity=place_of_worship, religion=muslim): '
        'مسجد الرحمة\n'
        'It has: ablution (wudu) facilities, toilets (toilets=yes).\n'
        'Comment: جنب المدرسة\n'
        'Reported from the ${AppConfig.name} app.',
      );
    });

    test('notes the details of a mosque the map has, with its page', () {
      final text = MosqueReport(
        latitude: 30,
        longitude: 31,
        name: 'مسجد النور',
        existing: mosqueAt('way/7', 30, 31),
        facilities: const {MosqueFacility.friday},
      ).noteText('App');
      expect(
        text,
        'Details for the mosque مسجد النور '
        '(https://www.openstreetmap.org/way/7)\n'
        "It has: Friday prayer (jumu'ah).\n"
        'Reported from the App app.',
      );
    });

    test('reads what a mosque has, and how to reach it, from its tags', () {
      final mosque = OsmMosqueSource.parseOverpass(
        jsonEncode({
          'elements': [
            {
              'type': 'node',
              'id': 9,
              'lat': 30,
              'lon': 31,
              'tags': {
                'name': 'مسجد',
                'toilets': 'yes',
                'wheelchair': 'no',
                'ablution': 'yes',
                'contact:phone': '+20 2 1234',
                'website': 'example.org',
                'opening_hours': 'Mo-Su 04:00-23:00',
                'capacity:persons': '300',
              },
            },
          ],
        }),
      ).single;
      expect(mosque.facilities, {
        MosqueFacility.wudu: true,
        MosqueFacility.toilets: true,
        MosqueFacility.wheelchair: false,
      });
      expect(mosque.phone, '+20 2 1234');
      expect(mosque.website, 'example.org');
      expect(mosque.openingHours, 'Mo-Su 04:00-23:00');
      expect(mosque.capacity, 300);
      expect(mosque.hasDetails, isTrue);
      expect(mosqueAt('node/1', 0, 0).hasDetails, isFalse);
    });

    test('reads the open notes, and knows which are about mosques', () {
      final notes = OsmMosqueSource.parseNotes(
        jsonEncode({
          'type': 'FeatureCollection',
          'features': [
            {
              'geometry': {
                'coordinates': [31.24, 30.04],
              },
              'properties': {
                'id': 42,
                'date_created': '2026-11-01 08:30:00 UTC',
                'comments': [
                  {
                    'text':
                        'Missing mosque (amenity=place_of_worship, '
                        'religion=muslim): مسجد الرحمة\nIt has: parking.',
                  },
                ],
              },
            },
            {
              'geometry': {
                'coordinates': [31.25, 30.05],
              },
              'properties': {
                'id': 43,
                'date_created': '2026-11-02 08:30:00 UTC',
                'comments': [
                  {'text': 'The road is closed'},
                ],
              },
            },
            // No words: left out.
            {
              'geometry': {
                'coordinates': [31, 30],
              },
              'properties': {'id': 44, 'comments': <Object>[]},
            },
          ],
        }),
      );
      expect(notes.map((note) => note.id), [42, 43]);
      expect(notes[0].latitude, 30.04);
      expect(notes[0].created, DateTime.utc(2026, 11, 1, 8, 30));
      expect(notes[0].aboutMosque, isTrue);
      expect(notes[0].headline, 'مسجد الرحمة');
      expect(notes[0].page.toString(), 'https://www.openstreetmap.org/note/42');
      expect(notes[1].aboutMosque, isFalse);
      expect(notes[1].headline, 'The road is closed');
    });
  });

  group('nearbyMosquesProvider', () {
    test('widens the search until enough are found', () async {
      final source = FakeMosqueSource()
        ..byRadius = {
          1000: [mosqueAt('node/1', 30.001, 31)],
          3000: [
            mosqueAt('node/1', 30.001, 31),
            mosqueAt('node/2', 30.025, 31),
            mosqueAt('node/3', 30.02, 31),
          ],
        };
      final container = ProviderContainer(
        overrides: [mosqueSourceProvider.overrideWithValue(source)],
      );
      addTearDown(container.dispose);
      final found = await container.read(
        nearbyMosquesProvider((
          latitude: 30.00012,
          longitude: 31.00049,
          radius: 0,
        )).future,
      );
      expect(source.asked, [
        (30.0, 31.0, 500),
        (30.0, 31.0, 1000),
        (30.0, 31.0, 3000),
      ]);
      expect(found.radius, 3000);
      expect(found.mosques.map((m) => m.id), ['node/1', 'node/3', 'node/2']);
    });

    test('stops at the widest search', () async {
      final source = FakeMosqueSource();
      final container = ProviderContainer(
        overrides: [mosqueSourceProvider.overrideWithValue(source)],
      );
      addTearDown(container.dispose);
      final found = await container.read(
        nearbyMosquesProvider((latitude: 30, longitude: 31, radius: 0)).future,
      );
      expect(
        source.asked.map(((double, double, int) a) => a.$3),
        NearbyMosques.radii,
      );
      expect(found.radius, NearbyMosques.radii.last);
      expect(found.mosques, isEmpty);
    });
  });

  group('a radius the person chose', () {
    ProviderContainer containerFor(FakeMosqueSource source) {
      final container = ProviderContainer(
        overrides: [mosqueSourceProvider.overrideWithValue(source)],
      );
      addTearDown(container.dispose);
      return container;
    }

    test('lists every mosque within it, and none beyond', () async {
      final source = FakeMosqueSource()
        ..byRadius = {
          5000: [
            mosqueAt('node/1', 30.001, 31),
            mosqueAt('node/2', 30.04, 31),
            // In the square searched, beyond the circle.
            mosqueAt('node/3', 30.04, 31.04),
          ],
        };
      final found = await containerFor(source).read(
        nearbyMosquesProvider((latitude: 30, longitude: 31, radius: 5000))
            .future,
      );
      expect(source.asked.map(((double, double, int) a) => a.$3), [5000]);
      expect(found.radius, 5000);
      expect(found.mosques.map((m) => m.id), ['node/1', 'node/2']);
    });

    test(
      'searches the smaller circles too when the wide one is full',
      () async {
        final source = FakeMosqueSource()
          ..limit = 2
          ..byRadius = {
            10000: [
              mosqueAt('node/8', 30.05, 31),
              mosqueAt('node/9', 30.06, 31),
            ],
            1000: [mosqueAt('node/1', 30.001, 31)],
            3000: [mosqueAt('node/2', 30.02, 31)],
          };
        final found = await containerFor(source).read(
          nearbyMosquesProvider((latitude: 30, longitude: 31, radius: 10000))
              .future,
        );
        expect(source.asked.map(((double, double, int) a) => a.$3), [
          10000,
          500,
          1000,
          3000,
        ]);
        expect(found.mosques.map((m) => m.id), [
          'node/1',
          'node/2',
          'node/8',
          'node/9',
        ]);
      },
    );

    test(
      'the notes are those about mosques within it, nearest first',
      () async {
        final source = FakeMosqueSource()
          ..openNotes = [
            MapNote(
              id: 1,
              latitude: 30.02,
              longitude: 31,
              text: 'Missing mosque: far',
              created: DateTime.utc(2026),
            ),
            MapNote(
              id: 2,
              latitude: 30.001,
              longitude: 31,
              text: 'مسجد هنا',
              created: DateTime.utc(2026),
            ),
            MapNote(
              id: 3,
              latitude: 30.001,
              longitude: 31,
              text: 'A pothole',
              created: DateTime.utc(2026),
            ),
            MapNote(
              id: 4,
              latitude: 30.5,
              longitude: 31,
              text: 'mosque beyond',
              created: DateTime.utc(2026),
            ),
          ];
        final notes = await containerFor(source).read(
          mosqueNotesProvider((latitude: 30, longitude: 31, radius: 3000))
              .future,
        );
        expect(notes.map((note) => note.id), [2, 1]);
      },
    );
  });

  group('the features in the Tools search', () {
    const source = FeaturesToolsSearchSource();
    Future<List<ToolsFeature>> find(
      String query, [
      String language = 'ar',
    ]) async => [
      for (final hit in await source.search(query, languageCode: language))
        (hit.target as OpenFeature).feature,
    ];

    test('finds each feature by its name and its keywords', () async {
      expect(await find('مسجد'), [ToolsFeature.mosques]);
      expect(await find('اقرب مسجد'), [ToolsFeature.mosques]);
      expect(await find('المساجد'), [ToolsFeature.mosques]);
      expect(await find('جامع'), [ToolsFeature.mosques]);
      expect(await find('mosque'), [ToolsFeature.mosques]);
      expect(await find('قبله'), [ToolsFeature.qibla]);
      expect(await find('منبه'), [ToolsFeature.prayerAlarms]);
      expect(await find('alarm', 'en'), [ToolsFeature.prayerAlarms]);
      expect(await find('xyz'), isEmpty);
      expect(await find('  '), isEmpty);
    });

    test('names the result in the app language', () async {
      final ar = await source.search('mosque', languageCode: 'ar');
      final en = await source.search('مسجد', languageCode: 'en');
      expect(ar.single.title, 'أقرب مسجد');
      expect(en.single.title, 'Nearest mosque');
    });
  });

  group('photos', () {
    test('tags link to Commons and Panoramax, each photo once', () {
      final photos = MosquePhoto.fromTags({
        'wikimedia_commons': 'File:Al Azhar.jpg;Category:Al-Azhar',
        'image':
            'https://commons.wikimedia.org/wiki/File:Al_Azhar.jpg;'
            'https://example.com/x.jpg',
        'panoramax': '11111111-2222-3333-4444-555555555555',
      });
      expect(photos, hasLength(2));
      expect(photos.first.source, PhotoSource.wikimediaCommons);
      expect(
        photos.first.image.toString(),
        'https://commons.wikimedia.org/wiki/Special:FilePath/Al_Azhar.jpg'
        '?width=960',
      );
      expect(
        photos.first.page.toString(),
        'https://commons.wikimedia.org/wiki/File:Al_Azhar.jpg',
      );
      expect(photos.last.source, PhotoSource.panoramax);
      expect(
        photos.last.image.toString(),
        'https://api.panoramax.xyz/api/pictures/'
        '11111111-2222-3333-4444-555555555555/sd.jpg',
      );
    });

    test('a link elsewhere is left out: nothing says its licence', () {
      expect(
        MosquePhoto.fromTags({'image': 'https://example.com/x.jpg'}),
        isEmpty,
      );
      expect(MosquePhoto.fromTags(const {}), isEmpty);
    });

    test('a Wikidata item gives its P18 file, or nothing', () {
      final item = jsonEncode({
        'entities': {
          'Q1': {
            'claims': {
              'P18': [
                {
                  'mainsnak': {
                    'datavalue': {'value': 'Blue Mosque.jpg'},
                  },
                },
              ],
            },
          },
        },
      });
      expect(
        OsmMosqueSource.parseWikidataPhoto(item)?.page.path,
        '/wiki/File:Blue_Mosque.jpg',
      );
      expect(
        OsmMosqueSource.parseWikidataPhoto(
          jsonEncode({
            'entities': {
              'Q1': {'claims': <String, Object?>{}},
            },
          }),
        ),
        isNull,
      );
    });

    test('the photos of a mosque add its Wikidata photo once', () async {
      final own = MosquePhoto.commons('A.jpg')!;
      final source = FakeMosqueSource()
        ..wikidataPhotos = {'Q1': MosquePhoto.commons('B.jpg')!};
      final container = ProviderContainer(
        overrides: [mosqueSourceProvider.overrideWithValue(source)],
      );
      addTearDown(container.dispose);
      final mosque = Mosque(
        id: 'node/1',
        latitude: 30,
        longitude: 31,
        names: const {},
        photos: [own],
        wikidata: 'Q1',
      );
      final photos = await container.read(mosquePhotosProvider(mosque).future);
      expect(photos.map((p) => p.page.path), [
        '/wiki/File:A.jpg',
        '/wiki/File:B.jpg',
      ]);
    });
  });

  test('reads water, women and an accessible toilet; unknown stays out', () {
    expect(
      MosqueFacility.fromTags(const {
        'drinking_water': 'yes',
        'female': 'no',
        'toilets:wheelchair': 'yes',
      }),
      {
        MosqueFacility.toilets: true,
        MosqueFacility.drinkingWater: true,
        MosqueFacility.womenArea: false,
      },
    );
    expect(
      MosqueFacility.fromTags(const {
        'toilets:wheelchair': 'no',
        'female': 'conditional',
      }),
      isEmpty,
    );
  });
}
