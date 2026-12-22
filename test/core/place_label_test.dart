import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mre_quran/core/maps/place_label.dart';
import 'package:mre_quran/core/maps/place_search.dart';
import 'package:mre_quran/features/prayer/data/osm_places.dart';

/// Nominatim's real answers (reverse, zoom 14, in each language), recorded on
/// 2026-12-21 for twelve places and trimmed to what a name is made of.
final Map<String, Object?> _nominatim = jsonDecode(
  File('test/fixtures/places/nominatim.json').readAsStringSync(),
) as Map<String, Object?>;

/// Photon's real answers for four searches, recorded the same day.
final Map<String, Object?> _photon = jsonDecode(
  File('test/fixtures/places/photon.json').readAsStringSync(),
) as Map<String, Object?>;

const _ar = Locale('ar');
const _en = Locale('en');

String? _named(String place, Locale locale) {
  final answers = _nominatim[place]! as Map<String, Object?>;
  return OsmPlaceNameSource.labelOf(
    jsonEncode(answers[locale.languageCode]),
    locale,
  );
}

void main() {
  group('a point named from OpenStreetMap, as the app composes it', () {
    // The same places the owner looked at: each gives the district, the city
    // or governorate and the country, once each, in the app's language.
    const expected = <String, (String, String)>{
      'nasr_city': ('Nasr City, Cairo, Egypt', 'مدينة نصر، القاهرة، مصر'),
      'maadi': (
        'Maadi al Khahiri, Cairo, Egypt',
        'معادي الخبيري، القاهرة، مصر',
      ),
      'alexandria': ('Shatby, Alexandria, Egypt', 'الشاطبى، الإسكندرية، مصر'),
      'giza': ('Kom al Akhdar, Giza, Egypt', 'كوم الأخضر، الجيزة، مصر'),
      'village': (
        'Belous Al Hawa, Gharbiyya Governorate, Egypt',
        'بلوس الهوى، محافظة الغربية، مصر',
      ),
      'zayed': ('October Hills, Aj Jiza, Egypt', 'أكتوبر هيلز، الجيزة، مصر'),
      'mecca': (
        'Ash Shishah, Makkah Al Mukarramah, Saudi Arabia',
        'الششة، محافظة مكة المكرمة، السعودية',
      ),
      'medina': (
        'Al Haram Al Sharif, Al Madinah Al Munawwarah, Saudi Arabia',
        'الحرم الشريف، محافظة المدينة المنورة، السعودية',
      ),
      'riyadh': (
        'Al Wuroud District, Riyadh, Saudi Arabia',
        'الورود، الرياض، السعودية',
      ),
      'istanbul': (
        'Cankurtaran Mahallesi, Istanbul, Turkey',
        'جانكورتاران، إسطنبول، تركيا',
      ),
      'london': (
        'Millbank, City of Westminster, United Kingdom',
        'ميلبانك، وستمنستر، المملكة المتحدة',
      ),
      'desert': ('New Valley, Egypt', 'الوادي الجديد، مصر'),
    };

    for (final MapEntry(:key, :value) in expected.entries) {
      test(key, () {
        expect(_named(key, _en), value.$1);
        expect(_named(key, _ar), value.$2);
      });
    }

    test('every recorded place is covered', () {
      expect(expected.keys.toSet(), _nominatim.keys.toSet());
    });
  });

  group('the parts', () {
    test('a district is not said twice, nor a governorate after its city', () {
      final label = PlaceLabel.name(
        const PlaceParts(
          district: 'Nasr City',
          city: 'Nasr City',
          region: 'Cairo Governorate',
          country: 'Egypt',
        ),
        _en,
      );
      expect(label, 'Nasr City, Cairo Governorate, Egypt');
      expect(
        PlaceLabel.name(
          const PlaceParts(
            city: 'Cairo',
            region: 'Cairo Governorate',
            country: 'Egypt',
          ),
          _en,
        ),
        'Cairo, Egypt',
      );
    });

    test('only the country is said where nothing finer is known', () {
      expect(PlaceLabel.name(const PlaceParts(country: 'مصر'), _ar), 'مصر');
      expect(PlaceLabel.name(const PlaceParts(), _ar), isNull);
    });

    test('the Arabic comma is used in Arabic and the plain one elsewhere', () {
      const parts = PlaceParts(city: 'Cairo', country: 'Egypt');
      expect(PlaceLabel.name(parts, _ar), 'Cairo، Egypt');
      expect(PlaceLabel.name(parts, _en), 'Cairo, Egypt');
    });

    test('a word in the other script is left out where one in the app\'s is '
        'known, and kept where every word is in the other', () {
      const mixed = PlaceParts(
        district: 'معادي الخبيري',
        city: 'Cairo',
        country: 'Egypt',
      );
      expect(PlaceLabel.name(mixed, _en), 'Cairo, Egypt');
      expect(PlaceLabel.name(mixed, _ar), 'معادي الخبيري، Egypt');
      const latinOnly = PlaceParts(city: 'London', country: 'United Kingdom');
      expect(PlaceLabel.name(latinOnly, _ar), 'London، United Kingdom');
    });

    test('a name already said is not said again around it', () {
      const parts = PlaceParts(
        district: 'مدينة نصر',
        city: 'القاهرة',
        region: 'القاهرة',
        country: 'مصر',
      );
      expect(
        PlaceLabel.label('مدينة نصر', parts, _ar),
        'مدينة نصر، القاهرة، مصر',
      );
    });

    test('the same name in other spellings is one', () {
      expect(PlaceLabel.key('محافظة القاهرة'), PlaceLabel.key('القاهره'));
      expect(
        PlaceLabel.key('City of Westminster'),
        PlaceLabel.key('westminster'),
      );
      expect(
        PlaceLabel.join(['شارع النصر', 'مدينة نصر', 'مدينة نصر']),
        'شارع النصر, مدينة نصر',
      );
    });

    test('a mosque\'s address has its street and number, then the area', () {
      expect(
        PlaceLabel.address(
          street: 'Road 9',
          number: '12',
          district: 'Maadi',
          city: 'Cairo',
        ),
        'Road 9 12, Maadi, Cairo',
      );
      expect(PlaceLabel.address(district: 'Maadi', city: 'Maadi'), 'Maadi');
      expect(PlaceLabel.address(), isNull);
    });
  });

  group('suggestions from Photon, as the app composes them', () {
    List<PlaceSuggestion> parse(String key, Locale locale) =>
        PhotonPlaceSource.parse(jsonEncode(_photon[key]), locale);

    test('a district gets its city and country', () {
      final first = parse('madinat_nasr_ar', _ar).first;
      expect(first.name, 'مدينة نصر');
      expect(first.detail, 'القاهرة، مصر');
      expect(first.label, 'مدينة نصر، القاهرة، مصر');
    });

    test('a building gets its district, then its city, not its street', () {
      final school = parse('madinat_nasr_ar', _ar).last;
      expect(
        school.label,
        'مدينة نصر الثانوية الصناعية، مدينة نصر، القاهرة، مصر',
      );
      final university = parse('azhar_university_ar', _ar).first;
      expect(university.label, 'جامعة الازهر، مدينة نصر، القاهرة، مصر');
    });

    test('words Photon has only in Arabic stay when none is in English', () {
      final places = parse('maadi_en', _en);
      final hotel = places.firstWhere(
        (p) => p.name == 'Hilton Cairo Nile Maadi',
      );
      // Photon has only Arabic names for the district and the city.
      expect(hotel.label, 'Hilton Cairo Nile Maadi, مصر القديمة, القاهرة, مصر');
    });

    test('a place that is all in the app\'s script reads as it is', () {
      final bridge = parse('london_bridge_en', _en).first;
      expect(
        bridge.label,
        'London Bridge, The Borough, London, United Kingdom',
      );
    });
  });
}
