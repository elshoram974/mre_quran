import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/features/mosques/domain/mosque.dart';
import 'package:mre_quran/features/mosques/domain/mosque_merge.dart';

import '../../helpers/mosque_fixtures.dart';

/// [metres] north of the test's place, in degrees of latitude.
double _north(double metres) => 30 + metres / 111195;

/// Google's mosque named [google] beside OpenStreetMap's named [osm],
/// [metres] apart, merged.
List<Mosque> _pair(String? google, String? osm, {double metres = 20}) =>
    MosqueMerge.merge(
      [googleMosqueAt('a', 30, 31, name: google)],
      [mosqueAt('node/1', _north(metres), 31, name: osm)],
    );

void main() {
  group('MosqueMerge', () {
    test('keeps Google\'s place, and what the map says of the mosque', () {
      final osm = Mosque(
        id: 'way/7',
        latitude: _north(70),
        longitude: 31,
        names: const {'': 'مسجد النور', 'en': 'Al-Nour Mosque'},
        address: 'شارع النيل',
        facilities: const {MosqueFacility.wudu: true},
        phone: '0221234',
      );
      final merged = MosqueMerge.merge(
        [googleMosqueAt('a', 30, 31, name: 'جامع النُّور')],
        [osm],
      ).single;
      expect(merged.id, 'google/a');
      expect((merged.latitude, merged.longitude), (30, 31));
      expect(merged.fromGoogle, isTrue);
      expect(merged.nameIn('ar'), 'جامع النُّور');
      expect(merged.nameIn('en'), 'Al-Nour Mosque');
      expect(merged.address, 'شارع النيل');
      expect(merged.facilities, {MosqueFacility.wudu: true});
      expect(merged.phone, '0221234');
      // A report is about the map's entry, with nothing of Google's in it.
      expect(merged.mapEntry, same(osm));
    });

    test('knows one name written two ways', () {
      for (final (google, osm) in [
        ('مسجد الرحمة', 'مسجد الرحمه'),
        ('مسجد الإيمان', 'الايمان'),
        ('مَسْجِد التَّقْوَى', 'جامع التقوي'),
        ('مسجد الشهداء', 'مسجد الشهدا'),
        ('مسجد عبد الرحمن', 'مسجد عبدالرحمن'),
        ('مسجد نور', 'مسجد النور'),
        ('Al-Nour Mosque', 'El Nour Masjid'),
      ]) {
        expect(_pair(google, osm, metres: 90), hasLength(1), reason: google);
      }
    });

    test('a match by name is preferred to one that is only close', () {
      final merged = MosqueMerge.merge(
        [
          googleMosqueAt('latin', _north(10), 31, name: 'Al-Huda Mosque'),
          googleMosqueAt('arabic', _north(20), 31, name: 'مسجد النور'),
        ],
        [mosqueAt('node/1', 30, 31, name: 'مسجد النور')],
      );
      expect(merged.map((m) => m.onOpenStreetMap), [false, true]);
    });

    test('takes one unnamed neighbour by closeness, not two', () {
      final merged = MosqueMerge.merge(
        [googleMosqueAt('a', 30, 31, name: 'مسجد النور')],
        [
          mosqueAt('node/1', _north(10), 31),
          mosqueAt('node/2', _north(25), 31),
        ],
      );
      expect(merged.map((m) => m.id), ['google/a', 'node/2']);
    });

    test('never merges clearly different names, however close', () {
      for (final (google, osm) in [
        ('مسجد النور', 'مسجد النصر'),
        ('مسجد عمر', 'مسجد عمرو'),
        ('Al-Nour Mosque', 'Al-Fath Mosque'),
      ]) {
        expect(_pair(google, osm, metres: 5), hasLength(2), reason: google);
      }
    });

    test('leaves the same name apart beyond a short walk', () {
      expect(_pair('مسجد النور', 'مسجد النور', metres: 130), hasLength(2));
    });

    test('takes a longer form of the name only when very close', () {
      const short = 'مسجد عمر مكرم';
      const long = 'مسجد السيد عمر مكرم';
      expect(_pair(long, short, metres: 40), hasLength(1));
      expect(_pair(long, short, metres: 70), hasLength(2));
    });

    test('takes an unnamed mosque only when on top of Google\'s', () {
      expect(_pair('مسجد النور', null), hasLength(1));
      expect(_pair('مسجد النور', 'مسجد'), hasLength(1));
      expect(_pair('مسجد النور', null, metres: 45), hasLength(2));
      // Names in two scripts cannot be compared either.
      expect(_pair('Al-Nour Mosque', 'مسجد النور'), hasLength(1));
      expect(_pair('Al-Nour Mosque', 'مسجد النور', metres: 60), hasLength(2));
    });

    test('takes the map\'s name over «مسجد» alone', () {
      final merged = _pair('مسجد', 'مسجد الهدى').single;
      expect(merged.fromGoogle, isTrue);
      expect(merged.nameIn('ar'), 'مسجد الهدى');
    });

    test('lists a mosque Google holds twice once', () {
      final merged = MosqueMerge.merge([
        googleMosqueAt('a', 30, 31, name: 'مسجد النور'),
        googleMosqueAt('b', _north(30), 31, name: 'مسجد النور'),
      ], const []);
      expect(merged.single.id, 'google/a');
      expect(merged.single.mapEntry, isNull);
    });

    test('without Google, two unnamed entries stay two', () {
      final merged = MosqueMerge.merge(const [], [
        mosqueAt('node/1', 30, 31),
        mosqueAt('node/2', _north(5), 31),
      ]);
      expect(merged, hasLength(2));
      expect(merged.first.mapEntry, merged.first);
    });
  });
}
