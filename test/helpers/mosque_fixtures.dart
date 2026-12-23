import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mre_quran/features/mosques/application/mosque_providers.dart';
import 'package:mre_quran/features/mosques/data/google_mosque_source.dart';
import 'package:mre_quran/features/mosques/data/mosque_source.dart';
import 'package:mre_quran/features/mosques/domain/mosque.dart';

/// The list of [search] once every source has answered.
Future<NearbyMosques> completeSearch(
  ProviderContainer container,
  MosqueSearch search,
) {
  final done = Completer<NearbyMosques>();
  container.listen(nearbyMosquesProvider(search), (_, next) {
    if (done.isCompleted) return;
    if (next.error case final error?) {
      done.completeError(error);
    } else if (next.value case final found? when found.complete) {
      done.complete(found);
    }
  }, fireImmediately: true);
  return done.future;
}

/// A mosque named [name] (else unnamed) at [latitude], [longitude].
Mosque mosqueAt(
  String id,
  double latitude,
  double longitude, {
  String? name,
  String? address,
}) => Mosque(
  id: id,
  latitude: latitude,
  longitude: longitude,
  names: {'': ?name},
  address: address,
);

/// Google's mosque [placeId] named [name] (else unnamed) at [latitude],
/// [longitude].
Mosque googleMosqueAt(
  String placeId,
  double latitude,
  double longitude, {
  String? name,
  String? address,
  List<PlaceAttribution> attributions = const [],
}) => Mosque(
  id: 'google/$placeId',
  placeId: placeId,
  latitude: latitude,
  longitude: longitude,
  names: {'': ?name},
  address: address,
  attributions: attributions,
);

/// Google's mosques as a test gives them.
class FakeGoogleMosqueSource implements GoogleMosqueSource {
  /// What every search gives.
  List<Mosque> mosques = [];

  /// When set, every search fails with it.
  Object? failure;

  /// When set, a search answers only once it completes.
  Future<void>? hold;

  /// The searches asked for: latitude, longitude, radius, language.
  final List<(double, double, int, String)> asked = [];

  @override
  Future<List<Mosque>> around(
    double latitude,
    double longitude,
    int radius, {
    required String language,
  }) async {
    asked.add((latitude, longitude, radius, language));
    await hold;
    if (failure case final failure?) throw failure;
    return mosques;
  }

  /// What the details of each place say; nothing for a place not in it.
  Map<String, GoogleMosqueDetails> byPlace = {};

  /// When set, every details request fails with it.
  Object? detailsFailure;

  /// The places whose details were asked for.
  final List<String> opened = [];

  @override
  Future<GoogleMosqueDetails> details(String placeId) async {
    opened.add(placeId);
    if (detailsFailure case final failure?) throw failure;
    const GoogleMosqueDetails none = (facilities: {}, attributions: []);
    return byPlace[placeId] ?? none;
  }
}

/// A mosque source that answers from [byRadius] and keeps what it was asked.
class FakeMosqueSource implements MosqueSource {
  /// The mosques found within each radius; none for a radius not in it.
  Map<int, List<Mosque>> byRadius = {};

  /// When set, every search fails with it.
  MosqueSourceException? failure;

  /// When set, a search answers only once it completes.
  Future<void>? hold;

  /// The radii whose search fails.
  Set<int> failingRadii = {};

  /// When set, every report fails with it.
  MosqueSourceException? reportFailure;

  /// The searches asked for: latitude, longitude, radius.
  final List<(double, double, int)> asked = [];

  /// The reports sent.
  final List<MosqueReport> reported = [];

  /// The open notes the map holds.
  List<MapNote> openNotes = [];

  /// The notes searches asked for: latitude, longitude, radius.
  final List<(double, double, int)> notesAsked = [];

  /// An answer of this many is a full one.
  int limit = 40;

  @override
  Future<MosquesFound> around(
    double latitude,
    double longitude,
    int radius,
  ) async {
    asked.add((latitude, longitude, radius));
    await hold;
    if (failure case final failure?) throw failure;
    if (failingRadii.contains(radius)) {
      throw const MosqueSourceException('down');
    }
    final found = byRadius[radius] ?? const <Mosque>[];
    return (mosques: found, full: found.length >= limit);
  }

  @override
  Future<List<MapNote>> notes(
    double latitude,
    double longitude,
    int radius,
  ) async {
    notesAsked.add((latitude, longitude, radius));
    return openNotes;
  }

  /// The photo each Wikidata item has; none for an item not in it.
  Map<String, MosquePhoto> wikidataPhotos = {};

  @override
  Future<MosquePhoto?> wikidataPhoto(String id) async => wikidataPhotos[id];

  @override
  Future<void> report(MosqueReport report) async {
    if (reportFailure case final failure?) throw failure;
    reported.add(report);
  }
}
