import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/maps/map_services.dart';
import '../data/osm_places.dart';
import '../data/place_name_source.dart';
import '../data/place_search_source.dart';

/// Whether the phone's own geocoder can be used: not on a phone without
/// Google Play services, whose Android has none (D-113).
bool _ownGeocoder(Ref ref) =>
    ref.watch(googleMapsAvailableProvider).value ?? true;

/// Searches place names without depending on a Google Places API key: with
/// the phone's own geocoder, else OpenStreetMap's.
final placeSearchSourceProvider = Provider<PlaceSearchSource>(
  (ref) => _ownGeocoder(ref)
      ? const PlatformPlaceSearchSource()
      : OsmPlaceSearchSource(),
);

/// Finds what a place is called, to show in place of its coordinates: with
/// the phone's own geocoder, else OpenStreetMap's.
final placeNameSourceProvider = Provider<PlaceNameSource>(
  (ref) => _ownGeocoder(ref)
      ? const PlatformPlaceNameSource()
      : OsmPlaceNameSource(),
);
