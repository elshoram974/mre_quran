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

  /// The mosques reported: latitude, longitude, name.
  final List<(double, double, String)> reported = [];

  @override
  Future<List<Mosque>> around(
    double latitude,
    double longitude,
    int radius,
  ) async {
    asked.add((latitude, longitude, radius));
    if (failure case final failure?) throw failure;
    return byRadius[radius] ?? const [];
  }

  @override
  Future<void> report(double latitude, double longitude, String name) async {
    if (reportFailure case final failure?) throw failure;
    reported.add((latitude, longitude, name));
  }
}
