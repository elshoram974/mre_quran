import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/core/config/app_config.dart';
import 'package:mre_quran/features/mosques/application/mosque_providers.dart';
import 'package:mre_quran/features/mosques/data/mosque_source.dart';
import 'package:mre_quran/features/mosques/domain/mosque.dart';
import 'package:mre_quran/features/tools/application/tools_feature_search.dart';
import 'package:mre_quran/features/tools/domain/tools_feature.dart';
import 'package:mre_quran/features/tools/domain/tools_search.dart';

import '../../helpers/mosque_fixtures.dart';

void main() {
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

    test('asks Nominatim for mosques in a box around the place', () {
      final uri = OsmMosqueSource.nominatimQuery(30.04449, 31.23571, 1000);
      expect(uri.host, 'nominatim.openstreetmap.org');
      expect(uri.queryParameters['amenity'], 'mosque');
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
      final text = OsmMosqueSource.noteText('  مسجد الرحمة ');
      expect(text, contains('religion=muslim'));
      expect(text, contains('مسجد الرحمة\n'));
      expect(text, contains(AppConfig.name));
    });
  });

  group('nearbyMosquesProvider', () {
    test('widens the search until enough are found', () async {
      final source = FakeMosqueSource()
        ..byRadius = {
          1000: [mosqueAt('node/1', 30.001, 31)],
          3000: [
            mosqueAt('node/1', 30.001, 31),
            mosqueAt('node/2', 30.03, 31),
            mosqueAt('node/3', 30.02, 31),
          ],
        };
      final container = ProviderContainer(
        overrides: [mosqueSourceProvider.overrideWithValue(source)],
      );
      addTearDown(container.dispose);
      final found = await container.read(
        nearbyMosquesProvider((30.00012, 31.00049)).future,
      );
      expect(source.asked, [(30.0, 31.0, 1000), (30.0, 31.0, 3000)]);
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
        nearbyMosquesProvider((30, 31)).future,
      );
      expect(
        source.asked.map(((double, double, int) a) => a.$3),
        NearbyMosques.radii,
      );
      expect(found.radius, NearbyMosques.radii.last);
      expect(found.mosques, isEmpty);
    });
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
}
