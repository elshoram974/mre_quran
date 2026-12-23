import '../../../core/search/search_folding.dart';
import 'mosque.dart';

/// Makes one list of the mosques Google Maps and OpenStreetMap give, with no
/// mosque twice (D-142): Google's entry and its place are kept, and what
/// OpenStreetMap says of the mosque (facilities, phone, photos) with it.
///
/// Two entries are one mosque when they are within [sameName] of each other
/// with the same name, or within [similarName] with one name holding the
/// other («عمر مكرم», «السيد عمر مكرم»). Where names cannot be compared (an
/// entry has none but «مسجد», or one is written in Arabic and the other not)
/// they are one only when one is Google's and they stand [onTop] of each
/// other. Different names are never merged. A match by name is preferred
/// to one by closeness alone, which is also not taken for an entry that already
/// has its OpenStreetMap one: a second unnamed neighbour stays apart.
abstract final class MosqueMerge {
  /// How far apart two entries with the same name may be, in metres.
  static const double sameName = 100;

  /// How far apart two entries with similar names may be, in metres.
  static const double similarName = 50;

  /// How close two entries that no name can tell apart must be, in metres.
  static const double onTop = 30;

  /// [sameName] in degrees of latitude, a little over: one is about 111 km.
  static const double _sameNameDegrees = sameName / 110000;

  /// [google] and [osm] as one list, Google's entries first.
  static List<Mosque> merge(Iterable<Mosque> google, Iterable<Mosque> osm) {
    final kept = <Mosque>[];
    for (final mosque in [...google, ...osm]) {
      var best = -1;
      var bestRank = 2;
      var bestMetres = double.infinity;
      for (var i = 0; i < kept.length; i++) {
        // A wide search in a city holds thousands: most are passed without
        // measuring.
        if ((kept[i].latitude - mosque.latitude).abs() > _sameNameDegrees) {
          continue;
        }
        final metres = kept[i].metresFrom(mosque.latitude, mosque.longitude);
        final rank = _rank(kept[i], mosque, metres);
        if (rank == null) continue;
        if (rank < bestRank || (rank == bestRank && metres < bestMetres)) {
          best = i;
          bestRank = rank;
          bestMetres = metres;
        }
      }
      if (best < 0) {
        kept.add(mosque);
      } else {
        kept[best] = _absorb(kept[best], mosque);
      }
    }
    return kept;
  }

  /// 0 when [a] and [b] are one by their names, 1 when only by closeness,
  /// null when they are two.
  static int? _rank(Mosque a, Mosque b, double metres) {
    if (metres > sameName) return null;
    var comparable = false;
    var similar = false;
    final others = _names(b);
    for (final x in _names(a)) {
      for (final y in others) {
        if (x.arabic != y.arabic) continue;
        comparable = true;
        if (x.bare == y.bare || x.whole == y.whole) return 0;
        similar |= x.words.containsAll(y.words) || y.words.containsAll(x.words);
      }
    }
    if (comparable) return similar && metres <= similarName ? 0 : null;
    final close =
        a.fromGoogle != b.fromGoogle && a.osmEntry == null && metres <= onTop;
    return close ? 1 : null;
  }

  /// [kept] with what [other], the same mosque, says beyond it.
  static Mosque _absorb(Mosque kept, Mosque other) {
    // A Google entry named only «مسجد» takes the other's name.
    final unnamed = _names(kept).isEmpty && _names(other).isNotEmpty;
    return Mosque(
      id: kept.id,
      latitude: kept.latitude,
      longitude: kept.longitude,
      names: unnamed ? other.names : {...other.names, ...kept.names},
      address: kept.address ?? other.address,
      facilities: {...other.facilities, ...kept.facilities},
      googleFacilities: {...other.googleFacilities, ...kept.googleFacilities},
      phone: kept.phone ?? other.phone,
      website: kept.website ?? other.website,
      openingHours: kept.openingHours ?? other.openingHours,
      capacity: kept.capacity ?? other.capacity,
      photos: kept.photos.isEmpty ? other.photos : kept.photos,
      wikidata: kept.wikidata ?? other.wikidata,
      placeId: kept.placeId,
      attributions: {...kept.attributions, ...other.attributions}.toList(),
      osmEntry:
          kept.osmEntry ??
          (kept.fromGoogle && !other.fromGoogle ? other : null),
    );
  }

  /// Words that only say it is a mosque, as `foldForSearch` writes them, and
  /// the Latin article.
  static const Set<String> _generic = {
    'مسجد',
    'المسجد',
    'جامع',
    'الجامع',
    'mosque',
    'masjid',
    'masjed',
    'the',
    'al',
    'el',
  };

  static final RegExp _arabic = RegExp('[ء-يٮ-ۓ]');

  /// The names of [mosque] as they are matched: the words that tell it from
  /// another, without the article ([bare], [words]) and with it ([whole]),
  /// joined, so «عبد الرحمن» meets «عبدالرحمن». A name that is only «مسجد»
  /// gives none.
  static List<({Set<String> words, String bare, String whole, bool arabic})>
  _names(Mosque mosque) => [
    for (final name in mosque.names.values.toSet())
      if (foldForSearch(name)
              .replaceAll('ء', '')
              .split(' ')
              .where((word) => word.isNotEmpty && !_generic.contains(word))
              .toList()
          case final words when words.isNotEmpty)
        (
          words: words.map(_withoutArticle).toSet(),
          bare: words.map(_withoutArticle).join(),
          whole: words.join(),
          arabic: _arabic.hasMatch(words.join()),
        ),
  ];

  static String _withoutArticle(String word) =>
      word.length > 3 && word.startsWith('ال') && word != 'الله'
      ? word.substring(2)
      : word;
}
