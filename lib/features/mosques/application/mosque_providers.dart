import 'dart:async';
import 'dart:ui' show Locale;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/diagnostics/app_logger.dart';
import '../../../core/maps/google_maps_api.dart';
import '../../../core/maps/map_services.dart';
import '../../prayer/application/place_search_provider.dart';
import '../../prayer/application/prayer_provider.dart';
import '../../prayer/domain/prayer_times.dart';
import '../../settings/application/settings_provider.dart';
import '../data/google_mosque_source.dart';
import '../data/mosque_source.dart';
import '../domain/mosque.dart';
import '../domain/mosque_merge.dart';

/// Provides the mosque source. Tests override it.
final mosqueSourceProvider = Provider<MosqueSource>((ref) => OsmMosqueSource());

/// Provides Google Maps' mosques, asked only where the app draws Google's
/// map, through the door every Google service shares (a pause of Places for a
/// refusal is felt by the place search too). It keeps its answers while the
/// app runs. Tests override it.
final googleMosqueSourceProvider = Provider<GoogleMosqueSource>(
  (ref) => PlacesMosqueSource(ref.watch(googleMapsApiProvider)),
);

/// How far around the person chose to look for mosques, in metres; 0 for
/// the search that widens by itself. Saved with the settings.
final mosqueRadiusProvider = Provider<int>(
  (ref) => ref.watch(
    settingsProvider.select((settings) => settings.value?.mosqueRadius ?? 0),
  ),
);

/// The place the person asked the mosques to be looked for around, instead of
/// the prayer place: where they are now (D-192), or a place picked on the map
/// (D-196). It is never saved. Null until asked; gone with the page.
final mosqueHereProvider =
    NotifierProvider.autoDispose<MosqueHere, PrayerPlace?>(MosqueHere.new);

/// Holds [mosqueHereProvider].
class MosqueHere extends Notifier<PrayerPlace?> {
  @override
  PrayerPlace? build() => null;

  // A place is equal with or without its name, and the name is shown too.
  @override
  bool updateShouldNotify(PrayerPlace? previous, PrayerPlace? next) =>
      !identical(previous, next);

  /// Reads the phone's place, asking for the permission if it has to, then
  /// names it; false when it cannot be read. Call it from the person's tap.
  Future<bool> read() async {
    final place = await ref
        .read(prayerProvider.notifier)
        .previewDeviceLocation();
    if (place == null) return false;
    if (!ref.mounted) return true;
    state = place;
    unawaited(_name(place));
    return true;
  }

  /// Looks around [place], picked on the map, naming it if it has no name.
  void choose(PrayerPlace place) {
    state = place;
    if (place.name == null) unawaited(_name(place));
  }

  Future<void> _name(PrayerPlace place) async {
    final code = ref.read(settingsProvider).value?.localeCode ?? 'ar';
    final name = await ref
        .read(placeNameSourceProvider)
        .nameOf(place, Locale(code));
    // Still the place asked about.
    if (name == null || !ref.mounted || !identical(state, place)) return;
    state = place.withName(name.text, language: code, source: name.source);
  }
}

/// A search for mosques: around `(latitude, longitude)`, within [radius]
/// metres, or widening by itself when [radius] is 0.
typedef MosqueSearch = ({double latitude, double longitude, int radius});

/// The mosques of a [MosqueSearch], nearest first: OpenStreetMap's, and where
/// the app draws Google's map Google's too, each mosque once ([MosqueMerge]).
///
/// With no radius chosen, the search starts close and widens
/// ([NearbyMosques.radii]) until [NearbyMosques.enough] mosques are found or
/// the widest has been searched. With one chosen, every mosque within it is
/// listed; a search whose answer is full ([MosquesFound]) may have left
/// nearer ones out, so the smaller circles are searched too. The place is
/// rounded to about 100 m first, so the same street asks once.
///
/// Google is asked once, for the widest circle the search may reach: it
/// gives the nearest first. When it fails, for any reason, the list is
/// OpenStreetMap's alone; when OpenStreetMap fails and Google does not, it is
/// Google's alone.
final nearbyMosquesProvider = FutureProvider.autoDispose
    .family<NearbyMosques, MosqueSearch>((ref, search) async {
      final source = ref.watch(mosqueSourceProvider);
      final google = ref.watch(googleMosqueSourceProvider);
      final googleMap = ref.watch(googleMapsAvailableProvider.future);
      final language = ref.watch(
        settingsProvider.select(
          (settings) => settings.value?.localeCode ?? 'ar',
        ),
      );
      final latitude = OsmMosqueSource.round(search.latitude);
      final longitude = OsmMosqueSource.round(search.longitude);
      // A list already found is kept while the page is away, so coming back
      // does not ask the server again.
      ref.keepAlive();
      Future<List<Mosque>> askGoogle() async {
        try {
          if (!await googleMap) return const [];
          return await google.around(
            latitude,
            longitude,
            search.radius == 0 ? NearbyMosques.radii.last : search.radius,
            language: language,
          );
        } on GoogleUnavailable {
          // Google is off, over its quota, slow or has nothing: the list is
          // OpenStreetMap's. The pause of a service logs itself, once.
          return const [];
        } on Object catch (error) {
          // Only the kind of an unforeseen error: its words could hold the key.
          AppLogger.debug('Google mosque search failed: ${error.runtimeType}');
          return const [];
        }
      }

      final fromGoogle = askGoogle();
      var osmFailed = false;
      Future<MosquesFound> fromOsm(int radius) async {
        const MosquesFound none = (mosques: [], full: false);
        if (osmFailed) return none;
        try {
          return await source.around(latitude, longitude, radius);
        } on MosqueSourceException catch (error) {
          if ((await fromGoogle).isEmpty) rethrow;
          osmFailed = true;
          AppLogger.debug('OpenStreetMap mosque search failed: $error');
          return none;
        }
      }

      final osm = <Mosque>{};
      var radius = search.radius;
      bool near(Mosque mosque) =>
          mosque.metresFrom(latitude, longitude) <= radius;
      Future<Iterable<Mosque>> within() async =>
          MosqueMerge.merge(await fromGoogle, osm).where(near);
      if (radius == 0) {
        for (radius in NearbyMosques.radii) {
          osm.addAll((await fromOsm(radius)).mosques);
          if ((await within()).length >= NearbyMosques.enough) break;
        }
      } else {
        final wide = await fromOsm(radius);
        osm.addAll(wide.mosques);
        if (wide.full) {
          for (final smaller in NearbyMosques.radii.where((r) => r < radius)) {
            osm.addAll((await fromOsm(smaller)).mosques);
          }
        }
      }
      // A search of OpenStreetMap covers a square: the corners beyond the
      // circle are left out.
      return NearbyMosques(
        latitude: latitude,
        longitude: longitude,
        radius: radius,
        mosques: NearbyMosques.sorted(await within(), latitude, longitude),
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

/// What Google Maps says one of its mosques has, asked only when the person
/// opens it; empty when it cannot be had, or where Google's map is not drawn.
final mosqueGoogleDetailsProvider = FutureProvider.autoDispose
    .family<GoogleMosqueDetails, String>((ref, placeId) async {
      const GoogleMosqueDetails none = (facilities: {}, attributions: []);
      final source = ref.watch(googleMosqueSourceProvider);
      try {
        if (!await ref.watch(googleMapsAvailableProvider.future)) return none;
        return await source.details(placeId);
      } on GoogleUnavailable {
        return none;
      } on Object catch (error) {
        AppLogger.debug('Google mosque details failed: ${error.runtimeType}');
        return none;
      }
    });
