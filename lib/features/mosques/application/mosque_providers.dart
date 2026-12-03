import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/mosque_source.dart';
import '../domain/mosque.dart';

/// Provides the mosque source. Tests override it.
final mosqueSourceProvider = Provider<MosqueSource>((ref) => OsmMosqueSource());

/// The mosques nearest a place given as `(latitude, longitude)`, nearest
/// first.
///
/// The search starts close and widens ([NearbyMosques.radii]) until
/// [NearbyMosques.enough] mosques are found or the widest has been searched.
/// The place is rounded to about 100 m first, so the same street asks once.
final nearbyMosquesProvider = FutureProvider.autoDispose
    .family<NearbyMosques, (double, double)>((ref, place) async {
      final source = ref.watch(mosqueSourceProvider);
      final latitude = OsmMosqueSource.round(place.$1);
      final longitude = OsmMosqueSource.round(place.$2);
      // A list already found is kept while the page is away, so coming back
      // does not ask the server again.
      ref.keepAlive();
      var found = const <Mosque>[];
      var radius = NearbyMosques.radii.first;
      for (radius in NearbyMosques.radii) {
        found = await source.around(latitude, longitude, radius);
        if (found.length >= NearbyMosques.enough) break;
      }
      return NearbyMosques(
        latitude: latitude,
        longitude: longitude,
        radius: radius,
        mosques: NearbyMosques.sorted(found, latitude, longitude),
      );
    });
