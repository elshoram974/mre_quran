import 'package:mre_quran/features/mosques/data/google_mosque_source.dart';
import 'package:mre_quran/features/mosques/data/mosque_source.dart';
import 'package:mre_quran/features/mosques/domain/mosque.dart';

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
    if (failure case final failure?) throw failure;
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
