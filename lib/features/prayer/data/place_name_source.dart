import 'package:flutter/widgets.dart';
import 'package:geocoding/geocoding.dart';

import '../../../core/diagnostics/app_logger.dart';
import '../../../core/maps/google_storage.dart';
import '../../../core/maps/place_label.dart';
import '../domain/prayer_times.dart';

/// What a place is called, and who said so.
@immutable
class PlaceName {
  /// Creates the name.
  const PlaceName(this.text, this.source);

  /// The name, such as "Nasr City, Cairo, Egypt".
  final String text;

  /// Who gave it: «Google Maps» is shown beside a name Google gave.
  final PlaceSource source;
}

/// Finds what a place is called, from its coordinates.
abstract interface class PlaceNameSource {
  /// The name of [place] in [locale], such as "Nasr City, Cairo, Egypt", or
  /// null when it cannot be found (offline, or no geocoder on the phone).
  Future<PlaceName?> nameOf(PrayerPlace place, Locale locale);
}

/// Asks [primary] first, and [fallback] only when it has no answer (it failed,
/// or knows no name there).
class FallbackPlaceNameSource implements PlaceNameSource {
  /// Creates the pair; no [fallback] on a phone without a geocoder.
  const FallbackPlaceNameSource(this.primary, [this.fallback]);

  /// Asked first.
  final PlaceNameSource primary;

  /// Asked when [primary] gives nothing.
  final PlaceNameSource? fallback;

  @override
  Future<PlaceName?> nameOf(PrayerPlace place, Locale locale) async =>
      await primary.nameOf(place, locale) ??
      await fallback?.nameOf(place, locale);
}

/// Android and iOS implementation backed by their native geocoding service.
class PlatformPlaceNameSource implements PlaceNameSource {
  /// Creates a platform-backed source.
  const PlatformPlaceNameSource();

  @override
  Future<PlaceName?> nameOf(PrayerPlace place, Locale locale) async {
    try {
      final marks = await Geocoding()
          .placemarkFromCoordinates(
            place.latitude,
            place.longitude,
            locale: locale,
          )
          .timeout(const Duration(seconds: 8));
      for (final mark in marks) {
        final label = labelOf(mark, locale);
        if (label != null) return PlaceName(label, PlaceSource.device);
      }
      return null;
    } on Object catch (error) {
      AppLogger.debug('Place name failed: ${error.runtimeType}');
      return null;
    }
  }

  /// "District, City, Country" from [mark], as every screen names a place
  /// ([PlaceLabel]). Null when it names none of them.
  static String? labelOf(Placemark mark, Locale locale) => PlaceLabel.name(
    PlaceParts(
      district: _clean(mark.subLocality),
      city: _clean(mark.locality) ?? _clean(mark.subAdministrativeArea),
      region: _clean(mark.administrativeArea),
      country: _clean(mark.country),
    ),
    locale,
  );

  static String? _clean(String? value) {
    final text = value?.trim();
    return text == null || text.isEmpty ? null : text;
  }
}
