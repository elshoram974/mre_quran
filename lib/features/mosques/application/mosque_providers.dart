import 'dart:async';
import 'dart:ui' show Locale;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/diagnostics/app_logger.dart';
import '../../../core/maps/google_maps_api.dart';
import '../../../core/maps/map_services.dart';
import '../../prayer/application/prayer_provider.dart';
import '../../prayer/domain/prayer_times.dart';
import '../../settings/application/settings_provider.dart';
import '../data/google_mosque_source.dart';
import '../data/mosque_source.dart';
import '../domain/mosque.dart';
import '../domain/mosque_merge.dart';
import '../../../core/maps/place_name_provider.dart';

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
    final name = await ref.read(placeNameSourceProvider).nameOf((
      latitude: place.latitude,
      longitude: place.longitude,
    ), Locale(code));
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
/// The two are asked at the same time. Whichever answers first is listed at
/// once, marked not [NearbyMosques.complete], and the other is merged in when
/// it comes: the list is always made from both answers, so the order they
/// came in does not change what a mosque is.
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
final nearbyMosquesProvider = StreamProvider.autoDispose
    .family<NearbyMosques, MosqueSearch>((ref, search) {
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
      final results = StreamController<NearbyMosques>();
      var gone = false;
      ref.onDispose(() {
        gone = true;
        unawaited(results.close());
      });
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

      final osm = <Mosque>{};
      // Google's answer once it has come.
      List<Mosque>? fromGoogle;
      // The radius of the list last given, 0 before the first.
      var shown = 0;
      var done = false;

      List<Mosque> within(int radius) => [
        for (final mosque in MosqueMerge.merge(fromGoogle ?? const [], osm))
          if (mosque.metresFrom(latitude, longitude) <= radius) mosque,
      ];

      void give(int radius, {required bool complete}) {
        if (gone) return;
        shown = radius;
        results.add(
          NearbyMosques(
            latitude: latitude,
            longitude: longitude,
            radius: radius,
            complete: complete,
            // A search of OpenStreetMap covers a square: the corners beyond
            // the circle are left out.
            mosques: NearbyMosques.sorted(within(radius), latitude, longitude),
          ),
        );
      }

      // What there is so far, never narrower than what was already listed.
      void givePartial() {
        var radius = search.radius;
        if (radius == 0) {
          radius = NearbyMosques.radii.firstWhere(
            (r) => r >= shown && within(r).length >= NearbyMosques.enough,
            // Too few yet: what is listed keeps its circle.
            orElse: () => shown > 0 ? shown : NearbyMosques.radii.last,
          );
        }
        if (within(radius).isNotEmpty) give(radius, complete: false);
      }

      final googleAnswer = askGoogle().then((mosques) {
        fromGoogle = mosques;
        if (!done && mosques.isNotEmpty) givePartial();
        return mosques;
      });

      // Waits for Google, listing OpenStreetMap's so far meanwhile.
      Future<void> awaitGoogle(int radius) async {
        if (fromGoogle != null) return;
        if (within(radius).isNotEmpty) give(radius, complete: false);
        await googleAnswer;
      }

      var osmFailed = false;
      Future<MosquesFound> fromOsm(int radius) async {
        const MosquesFound none = (mosques: [], full: false);
        // A search no longer wanted asks nothing more.
        if (osmFailed || gone) return none;
        try {
          return await source.around(latitude, longitude, radius);
        } on MosqueSourceException catch (error) {
          // With nothing from either there is nothing to show but the error;
          // else the list is finished with what has come.
          if ((await googleAnswer).isEmpty && osm.isEmpty) rethrow;
          osmFailed = true;
          AppLogger.debug('OpenStreetMap mosque search failed: $error');
          return none;
        }
      }

      Future<void> run() async {
        var radius = search.radius;
        if (radius == 0) {
          for (final next in NearbyMosques.radii) {
            final found = await fromOsm(next);
            // Nothing more can be searched: the radius stays the last one that
            // was.
            if (osmFailed && (fromGoogle?.isEmpty ?? false)) break;
            radius = next;
            osm.addAll(found.mosques);
            if (within(radius).length >= NearbyMosques.enough) break;
            // Google may know enough here, which saves asking wider.
            await awaitGoogle(radius);
            if (within(radius).length >= NearbyMosques.enough) break;
          }
        } else {
          final wide = await fromOsm(radius);
          osm.addAll(wide.mosques);
          if (wide.full) {
            for (final smaller in NearbyMosques.radii.where(
              (r) => r < radius,
            )) {
              osm.addAll((await fromOsm(smaller)).mosques);
            }
          }
        }
        await awaitGoogle(radius);
        done = true;
        give(radius, complete: true);
      }

      unawaited(
        run()
            .catchError((Object error, StackTrace stack) {
              done = true;
              if (!gone) results.addError(error, stack);
            })
            .whenComplete(() {
              if (!gone) unawaited(results.close());
            }),
      );
      return results.stream;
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
