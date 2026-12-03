import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../settings/application/settings_provider.dart';
import '../data/mosque_source.dart';
import '../domain/mosque.dart';

/// Provides the mosque source. Tests override it.
final mosqueSourceProvider = Provider<MosqueSource>((ref) => OsmMosqueSource());

/// How far around the person chose to look for mosques, in metres; 0 for
/// the search that widens by itself. Saved with the settings.
final mosqueRadiusProvider = Provider<int>(
  (ref) => ref.watch(
    settingsProvider.select((settings) => settings.value?.mosqueRadius ?? 0),
  ),
);

/// A search for mosques: around `(latitude, longitude)`, within [radius]
/// metres, or widening by itself when [radius] is 0.
typedef MosqueSearch = ({double latitude, double longitude, int radius});

/// The mosques of a [MosqueSearch], nearest first.
///
/// With no radius chosen, the search starts close and widens
/// ([NearbyMosques.radii]) until [NearbyMosques.enough] mosques are found or
/// the widest has been searched. With one chosen, every mosque within it is
/// listed; a search that gives as many as the source gives at once
/// ([MosqueSource.limit]) may have left nearer ones out, so the smaller
/// circles are searched too. The place is rounded to about 100 m first, so
/// the same street asks once.
final nearbyMosquesProvider = FutureProvider.autoDispose
    .family<NearbyMosques, MosqueSearch>((ref, search) async {
      final source = ref.watch(mosqueSourceProvider);
      final latitude = OsmMosqueSource.round(search.latitude);
      final longitude = OsmMosqueSource.round(search.longitude);
      // A list already found is kept while the page is away, so coming back
      // does not ask the server again.
      ref.keepAlive();
      final found = <Mosque>{};
      var radius = search.radius;
      bool near(Mosque mosque) =>
          mosque.metresFrom(latitude, longitude) <= radius;
      if (radius == 0) {
        for (radius in NearbyMosques.radii) {
          found.addAll(await source.around(latitude, longitude, radius));
          if (found.where(near).length >= NearbyMosques.enough) break;
        }
      } else {
        final wide = await source.around(latitude, longitude, radius);
        found.addAll(wide);
        if (wide.length >= source.limit) {
          for (final smaller in NearbyMosques.radii.where((r) => r < radius)) {
            found.addAll(await source.around(latitude, longitude, smaller));
          }
        }
      }
      // A search covers a square: the corners beyond the circle are left out.
      final within = found.where(near);
      return NearbyMosques(
        latitude: latitude,
        longitude: longitude,
        radius: radius,
        mosques: NearbyMosques.sorted(within, latitude, longitude),
      );
    });

/// The open notes about mosques within the radius of a search already made
/// (`NearbyMosques`, its radius resolved): what people reported that the
/// map's volunteers have not yet added, nearest first. Empty when they
/// cannot be had: they are only an extra.
final mosqueNotesProvider = FutureProvider.autoDispose
    .family<List<MapNote>, MosqueSearch>((ref, nearby) async {
      ref.keepAlive();
      try {
        final notes = await ref
            .watch(mosqueSourceProvider)
            .notes(nearby.latitude, nearby.longitude, nearby.radius);
        double away(MapNote note) => Geo.metresBetween(
          nearby.latitude,
          nearby.longitude,
          note.latitude,
          note.longitude,
        );
        return [
          for (final note in notes)
            if (note.aboutMosque && away(note) <= nearby.radius) note,
        ]..sort((a, b) => away(a).compareTo(away(b)));
      } on MosqueSourceException {
        return const [];
      }
    });

/// The photos of a mosque: the ones the map links to, then its Wikidata
/// item's, each once. The Wikidata item is asked only when the sheet shows
/// the mosque; when it cannot answer, its photo is left out.
final mosquePhotosProvider = FutureProvider.autoDispose
    .family<List<MosquePhoto>, Mosque>((ref, mosque) async {
      final photos = [...mosque.photos];
      final item = mosque.wikidata;
      if (item == null) return photos;
      try {
        final photo = await ref.watch(mosqueSourceProvider).wikidataPhoto(item);
        if (photo != null && !photos.any((p) => p.image == photo.image)) {
          photos.add(photo);
        }
      } on MosqueSourceException {
        // Only an extra.
      }
      return photos;
    });
