import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'google_maps_api.dart';
import 'map_services.dart';
import 'place_name.dart';
import 'place_name_sources.dart';

/// Finds what a place is called, to show in place of its coordinates: the one
/// lookup of every screen. Where the app draws Google's map, Google's
/// Geocoding API and OpenStreetMap are asked together and Google's name is
/// preferred, with the phone's own geocoder when neither answers. A phone
/// without Google Play services asks OpenStreetMap alone (D-113, D-225).
final placeNameSourceProvider = Provider<PlaceNameSource>((ref) {
  final google = ref.watch(googleMapsAvailableProvider).value ?? true;
  final openStreetMap = OsmPlaceNameSource();
  return google
      ? ParallelPlaceNameSource(
          GooglePlaceNameSource(ref.watch(googleMapsApiProvider)),
          openStreetMap,
          last: const PlatformPlaceNameSource(),
        )
      : openStreetMap;
});
