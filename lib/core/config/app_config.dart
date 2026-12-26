/// The app's fixed facts in one place: its names, its version, and every
/// address outside the app it uses. Change them here only.
///
/// The names shown in the app's own language stay in the ARB files
/// (`appTitle`); these are the ones that never change with the language.
abstract final class AppConfig {
  /// The app's name in Latin letters, as the stores list it.
  static const String name = 'Mushafi';

  /// The maker's name, written under "made by" on the launch screen.
  static const String brand = 'MRECode';

  // The version is not kept here: it is `version` in pubspec.yaml alone,
  // read back from the platform by `appVersionProvider` (app_version.dart).

  /// Where everything the app downloads is served from: the `global` branch
  /// of `mre_quran_global` (the folder beside this repository), published
  /// with GitHub Pages. Every new media file goes there.
  static const String mediaBase =
      'https://elshoram974.github.io/mre_quran_global/';

  /// The same files as [mediaBase], served by GitHub from the branch itself,
  /// asked when GitHub Pages cannot give one (D-258).
  static const String mediaFallbackBase =
      'https://raw.githubusercontent.com/elshoram974/mre_quran_global/global/';

  /// Every address of the file at [url]: [url] itself, then, for one under
  /// [mediaBase], the same file under [mediaFallbackBase].
  static List<Uri> mediaCandidates(Uri url) {
    final address = url.toString();
    if (!address.startsWith(mediaBase)) return [url];
    return [
      url,
      Uri.parse('$mediaFallbackBase${address.substring(mediaBase.length)}'),
    ];
  }

  /// Where the recitation's ayah recordings come from: EveryAyah, one MP3
  /// per ayah under each reciter's folder. Not hosted in [mediaBase] by the
  /// owner's choice (D-120); change it here to point at a mirror.
  static const String recitationBase = 'https://everyayah.com/data/';

  /// Where the recitations that are one MP3 for each surah come from:
  /// mp3quran.net's CDN, `<folder>/SSS.mp3` under each reciter's folder. Not
  /// hosted in [mediaBase], for the reason of [recitationBase] (D-180).
  static const String surahRecordingBase = 'https://cdn.mp3quran.net/audio/';

  /// A second copy of the surah recordings that have no files for each ayah
  /// to stand in (D-260): releases of `mre_quran_global`, one a reciter,
  /// `recitations-<folder, "/" as "-">/SSS.mp3`, byte for byte.
  static const String recitationMirrorBase =
      'https://github.com/elshoram974/mre_quran_global/releases/download/';

  /// The surah recordings the app serves itself, `<folder>/SSS.mp3`: copies of
  /// those whose original cannot be sought correctly (D-188).
  static const String hostedRecordingBase = '${mediaBase}recitations/';

  /// The ayah files the app serves itself, `<folder>/SSSAAA.mp3`: those whose
  /// file on [recitationBase] is empty or holds the wrong words (D-230).
  static const String repairedClipBase = '${mediaBase}recitations/repairs/';

  /// QuranicAudio's copy of [recitationBase], asked when that one cannot
  /// give a recording (D-135).
  static const String quranicAudioBase =
      'https://mirrors.quranicaudio.com/everyayah/';

  /// Islamic Network's recitation CDN (alquran.cloud), the first one asked
  /// for the reciters it has (D-135).
  static const String islamicNetworkAudioBase =
      'https://cdn.islamic.network/quran/audio/';

  /// Quranpedia (الموسوعة القرآنية), whose data the classical tafsirs are
  /// built from; its licence asks a republisher to link to it.
  static final Uri quranpedia = Uri.https('quranpedia.net', '/');

  /// The privacy policy, in the same place. Both stores ask for it too.
  static const String privacyPolicy = '${mediaBase}privacy/';

  /// The version of the privacy policy the app carries
  /// (`assets/legal/privacy.html`, the hosted page's `policy-version`), and
  /// Remote Config's default for it (D-132).
  static const int privacyPolicyVersion = 4;

  /// Google's Places API (New) Nearby Search, asked for the mosques Google
  /// Maps knows where the app draws Google's map (D-142). It takes the app's
  /// Maps key, which each platform holds.
  static const String placesNearbySearch =
      'https://places.googleapis.com/v1/places:searchNearby';

  /// Google's Places API (New) Autocomplete, which suggests places as their
  /// name is typed, asked first where the app draws Google's map (D-184).
  static const String placesAutocomplete =
      'https://places.googleapis.com/v1/places:autocomplete';

  /// Google's Places API (New) Place Details, asked for the point of the
  /// suggestion that was picked; the place's id follows this address.
  static const String placesDetails =
      'https://places.googleapis.com/v1/places/';

  /// Google's Geocoding API (v4) reverse search, which names a point first
  /// where the app draws Google's map; `LATITUDE,LONGITUDE` follows this
  /// address (D-184).
  static const String googleReverseGeocode =
      'https://geocode.googleapis.com/v4/geocode/location/';

  /// The name Google asks to see beside its places: the same in every
  /// language.
  static const String googleMapsName = 'Google Maps';

  /// The name shown beside what comes from OpenStreetMap.
  static const String openStreetMapName = 'OpenStreetMap';

  /// OpenStreetMap's Nominatim search, where the nearest mosques are looked
  /// up first: free and public, with no key. See D-112.
  static const String nominatimSearch =
      'https://nominatim.openstreetmap.org/search';

  /// Photon (komoot), the search-as-you-type service over OpenStreetMap's
  /// data that suggests places as their name is typed. Free, with no key,
  /// under fair use. Nominatim forbids this use, so it is never asked for
  /// suggestions (D-128).
  static const String photonSearch = 'https://photon.komoot.io/api/';

  /// OpenStreetMap's Nominatim reverse search, which names a place, at the
  /// same time as Google's Geocoding API where that is asked (D-225).
  static const String nominatimReverse =
      'https://nominatim.openstreetmap.org/reverse';

  /// The OpenStreetMap Overpass servers the nearest mosques are looked up
  /// on when Nominatim cannot answer, tried in turn. See D-112.
  static const List<String> overpassServers = [
    'https://overpass-api.de/api/interpreter',
    'https://overpass.private.coffee/api/interpreter',
  ];

  /// OpenStreetMap's map tiles, drawn where Google's maps cannot be (a phone
  /// without Google Play services). Free, with the map credited and the app
  /// named in each request (D-113).
  static const String osmTiles =
      'https://tile.openstreetmap.org/{z}/{x}/{y}.png';

  /// The page that credits OpenStreetMap's map and data.
  static final Uri osmCopyright = Uri.https(
    'www.openstreetmap.org',
    '/copyright',
  );

  /// The app's Android package, which names it to OpenStreetMap's tile
  /// servers.
  static const String androidPackage = 'net.mrecode.mre_quran';

  /// OpenStreetMap's notes API, where a missing mosque is reported for the
  /// map's volunteers to add.
  static const String osmNotesApi =
      'https://api.openstreetmap.org/api/0.6/notes.json';

  /// OpenStreetMap's page for leaving a note at [latitude], [longitude] by
  /// hand: where a missing mosque is reported when the app cannot send it.
  static Uri osmNewNote(double latitude, double longitude) => Uri.https(
    'www.openstreetmap.org',
    '/note/new',
  ).replace(fragment: 'map=19/$latitude/$longitude');

  /// Opens Google Maps with the way to [latitude], [longitude], on foot or
  /// by car ([driving]); to Google's place [placeId] when it is one.
  static Uri directions(
    double latitude,
    double longitude, {
    required bool driving,
    String? placeId,
  }) => Uri.https('www.google.com', '/maps/dir/', {
    'api': '1',
    'destination': '$latitude,$longitude',
    'destination_place_id': ?placeId,
    'travelmode': driving ? 'driving' : 'walking',
  });

  /// Opens [latitude], [longitude], named [label], in the map app the
  /// person chooses on Android (Google Maps, Petal Maps, …).
  static Uri geo(double latitude, double longitude, String label) => Uri.parse(
    'geo:$latitude,$longitude?q=$latitude,$longitude'
    '(${Uri.encodeComponent(label)})',
  );

  /// Opens [latitude], [longitude], named [label], in Apple Maps.
  static Uri appleMaps(double latitude, double longitude, String label) =>
      Uri.https('maps.apple.com', '/', {
        'll': '$latitude,$longitude',
        'q': label,
      });

  /// Opens Google Maps at [latitude], [longitude]; on Google's place
  /// [placeId] when it is one.
  static Uri mapAt(double latitude, double longitude, {String? placeId}) =>
      Uri.https('www.google.com', '/maps/search/', {
        'api': '1',
        'query': '$latitude,$longitude',
        'query_place_id': ?placeId,
      });

  /// The app's page in Google Play; while the app is in closed testing it
  /// opens for testers only. Remote Config's `play_store_link` goes over it,
  /// and an empty address is left out of everything that shares the app.
  static const String googlePlayUrl =
      'https://play.google.com/store/apps/details?id=net.mrecode.mre_quran';

  /// The app's page in the App Store, with no country, so that it opens in
  /// the reader's own store (`app_store_link`).
  static const String appStoreUrl = 'https://apps.apple.com/app/id6845454966';

  /// The app's page in Huawei AppGallery (`app_gallery_link`).
  static const String appGalleryUrl =
      'https://appgallery.huawei.com/app/C120233613';

  /// The stores, each with the name people know it by (which never changes
  /// with the language) and its address; the ones with no address are
  /// dropped by [StoreLink.available].
  static const List<({String store, String url})> stores = [
    (store: 'Google Play', url: googlePlayUrl),
    (store: 'App Store', url: appStoreUrl),
    (store: 'AppGallery', url: appGalleryUrl),
  ];

  /// Opens a WhatsApp chat with [number] (`contact_whatsapp` in Remote
  /// Config).
  static Uri whatsApp(String number) => Uri.https('wa.me', '/$number');

  /// Starts an email to [email] (`contact_email`) about the app.
  static Uri mail(String email) =>
      Uri(scheme: 'mailto', path: email, queryParameters: {'subject': name});
}
