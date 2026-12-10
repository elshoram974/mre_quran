import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/maps/map_services.dart';
import '../data/osm_places.dart';
import '../data/place_name_source.dart';

/// Finds what a place is called, to show in place of its coordinates: with
/// OpenStreetMap's data, else the phone's own geocoder where it has one (a
/// phone without Google Play services has none: D-113, D-128).
final placeNameSourceProvider = Provider<PlaceNameSource>(
  (ref) => FallbackPlaceNameSource(
    OsmPlaceNameSource(),
    (ref.watch(googleMapsAvailableProvider).value ?? true)
        ? const PlatformPlaceNameSource()
        : null,
  ),
);
