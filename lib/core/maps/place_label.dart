import 'package:flutter/widgets.dart';

/// What a service says of where a point is, in the levels every screen names
/// a place by. The one place a name or an address is put together is
/// [PlaceLabel] (D-184); each service's answer is read into this first.
@immutable
class PlaceParts {
  /// Creates the parts; any may be null.
  const PlaceParts({this.district, this.city, this.region, this.country});

  /// Reads a Nominatim `address`: the suburb or quarter, then the city (or
  /// town, village, county), then the state or province.
  factory PlaceParts.nominatim(Object? address) {
    if (address is! Map<String, Object?>) return const PlaceParts();
    String? of(String key) => _clean(address[key]);
    final city = of('city');
    return PlaceParts(
      district:
          of('suburb') ??
          of('city_district') ??
          of('borough') ??
          of('neighbourhood') ??
          of('quarter') ??
          of('hamlet') ??
          // Beside a city, a town or village is a district of it.
          (city == null ? null : of('town') ?? of('village')),
      city:
          city ??
          of('town') ??
          of('village') ??
          of('municipality') ??
          of('county') ??
          of('province'),
      region: of('state') ?? of('province') ?? of('region'),
      country: of('country'),
    );
  }

  /// Reads a Photon feature's `properties`. The street is left out: it names
  /// where a house is, not where the place is.
  factory PlaceParts.photon(Map<String, Object?> properties) {
    String? of(String key) => _clean(properties[key]);
    return PlaceParts(
      district: of('district') ?? of('locality'),
      city: of('city') ?? of('county'),
      region: of('state'),
      country: of('country'),
    );
  }

  /// Reads the `addressComponents` of a Google Geocoding answer (v4: each has
  /// `longText` and `types`). The first component of a type wins, so the
  /// nearest result's is used. A neighbourhood is the name people say («وسط
  /// البلد»); the sublocality over it may be an office's («غرب القاهرة»).
  factory PlaceParts.google(Iterable<Object?> components) {
    String? of(List<String> types) {
      for (final type in types) {
        for (final component in components) {
          if (component
              case {
                'longText': final String text,
                'types': final List<Object?> kinds,
              }
              when kinds.contains(type)) {
            final clean = _clean(text);
            if (clean != null) return clean;
          }
        }
      }
      return null;
    }

    return PlaceParts(
      district: of(const [
        'neighborhood',
        'sublocality_level_1',
        'sublocality',
        'sublocality_level_2',
      ]),
      city: of(const [
        'locality',
        'postal_town',
        'administrative_area_level_2',
        'administrative_area_level_3',
      ]),
      region: of(const ['administrative_area_level_1']),
      country: of(const ['country']),
    );
  }

  /// The suburb, quarter or district.
  final String? district;

  /// The city, town or village; the county or province where there is none.
  final String? city;

  /// The governorate, state or province.
  final String? region;

  /// The country.
  final String? country;

  static String? _clean(Object? value) {
    if (value is! String) return null;
    final text = value.replaceAll('\u00A0', ' ').trim();
    return text.isEmpty ? null : text;
  }
}

/// Puts names and addresses together, for every screen that shows or saves
/// one (D-184): the district, the city or the governorate, and the country; no
/// postal code, street or house number; nothing said twice; and no word in
/// another script than the app's where one in its own is known.
abstract final class PlaceLabel {
  /// "District, City, Country" for [parts], in [locale]'s separators: the
  /// two most local of the district, the city and the region, then the
  /// country. Just the country where nothing finer is known, and null where
  /// nothing is. A name [of] already said is left out of it.
  static String? name(PlaceParts parts, Locale locale, {String? of}) {
    final seen = <String>{if (of != null) key(of)};
    final local = <String>[];
    for (final level in [parts.district, parts.city, parts.region]) {
      if (level == null) continue;
      final k = key(level);
      if (k.isEmpty || !seen.add(k)) continue;
      local.add(level);
      if (local.length == 2) break;
    }
    // A word in the other script is left out where one in the app's is there.
    final fitting = local.where((text) => fits(text, locale)).toList();
    final country = parts.country;
    return join([
      ...fitting.isEmpty ? local : fitting,
      if (country != null && !seen.contains(key(country))) country,
    ], separator: separator(locale));
  }

  /// "Name, around" for a place called [name] with [parts] around it; just
  /// [name] where nothing is known around it.
  static String label(String name, PlaceParts parts, Locale locale) {
    final around = PlaceLabel.name(parts, locale, of: name);
    return around == null ? name : '$name${separator(locale)}$around';
  }

  /// A mosque's address: its street and number, then its district and city,
  /// each once.
  static String? address({
    String? street,
    String? number,
    String? district,
    String? city,
  }) => join([
    [street, number].nonNulls.join(' '),
    district,
    city,
  ]);

  /// [parts] that say something, each once (the same name in other words
  /// counts as once: «Cairo» and «Cairo Governorate»), joined by [separator];
  /// null when none does.
  static String? join(Iterable<String?> parts, {String separator = ', '}) {
    final seen = <String>{};
    final kept = <String>[];
    for (final part in parts) {
      final text = part?.trim();
      if (text == null || text.isEmpty || !seen.add(key(text))) continue;
      kept.add(text);
    }
    return kept.isEmpty ? null : kept.join(separator);
  }

  /// What separates the parts of a name in [locale]: the Arabic comma in
  /// Arabic.
  static String separator(Locale locale) =>
      locale.languageCode == 'ar' ? '، ' : ', ';

  /// Whether [text] is in the script [locale] reads: Arabic for Arabic, not
  /// Arabic for the others. A text with no letters fits any.
  static bool fits(String text, Locale locale) {
    final arabic = _arabic.hasMatch(text);
    if (locale.languageCode == 'ar') {
      return arabic || !_letter.hasMatch(text);
    }
    return !arabic;
  }

  /// What makes two names the same name: no case, no Arabic diacritics, one
  /// spelling of alef, ya and ta marbuta, and no word that only says what
  /// kind of area it is («governorate», «محافظة»).
  static String key(String text) {
    final plain = text
        .toLowerCase()
        .replaceAll(_marks, '')
        .replaceAll(RegExp('[أإآ]'), 'ا')
        .replaceAll('ى', 'ي')
        .replaceAll('ة', 'ه')
        .replaceAll(RegExp(r'[^\p{L}\p{N}\s]', unicode: true), ' ');
    return plain
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty && !_kinds.contains(word))
        .join(' ');
  }

  static final RegExp _arabic = RegExp(
    '[\u0600-\u06FF\u0750-\u077F\uFB50-\uFDFF\uFE70-\uFEFF]',
  );
  static final RegExp _letter = RegExp(r'\p{L}', unicode: true);
  static final RegExp _marks = RegExp('[\u064B-\u065F\u0670\u0640]');

  /// Words that name a kind of area, not an area.
  static const Set<String> _kinds = {
    'governorate',
    'province',
    'region',
    'district',
    'municipality',
    'city',
    'of',
    'محافظه',
    'منطقه',
    'مديريه',
    'ولايه',
    'اقليم',
    'قسم',
  };
}
