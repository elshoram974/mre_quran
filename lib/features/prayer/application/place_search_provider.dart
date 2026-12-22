import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/maps/google_maps_api.dart';
import '../../../core/maps/map_services.dart';
import '../data/google_places.dart';
import '../data/osm_places.dart';
import '../data/place_name_source.dart';

/// Finds what a place is called, to show in place of its coordinates:
/// Google's Geocoding API first where the app draws Google's map, and
/// OpenStreetMap's data in the same call when Google gives nothing; then the
/// phone's own geocoder where it has one. A phone without Google Play
/// services asks OpenStreetMap alone (D-113, D-128, D-184).
final placeNameSourceProvider = Provider<PlaceNameSource>((ref) {
  final google = ref.watch(googleMapsAvailableProvider).value ?? true;
  final openStreetMap = FallbackPlaceNameSource(
    OsmPlaceNameSource(),
    google ? const PlatformPlaceNameSource() : null,
  );
  return google
      ? FallbackPlaceNameSource(
          GooglePlaceNameSource(ref.watch(googleMapsApiProvider)),
          openStreetMap,
        )
      : openStreetMap;
});
