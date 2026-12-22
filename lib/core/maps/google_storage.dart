/// Who gave a place's name: the credit shown with it follows (D-184).
enum PlaceSource {
  /// Google's Geocoding API or Places API.
  google,

  /// OpenStreetMap's Nominatim or Photon.
  openStreetMap,

  /// The phone's own geocoder.
  device,
}

/// What of Google's answers is kept on the phone, as Google Maps Platform's
/// terms allow (checked 2026-12-21; D-184 quotes them with their addresses).
///
/// - A place id may be kept for ever (Service Specific Terms A.3).
/// - What the **Geocoding API** gives, the formatted address and the
///   structured address values, may be kept for ever, only for the person's
///   own screens, never in place of asking again, and never shared between
///   people (6.3.2). A saved place's name is that, so it is kept; it shows
///   with «Google Maps» beside it (a name Google gave, shown with no Google
///   map).
/// - What the **Places API** gives (the names and addresses of suggestions)
///   may not be copied and saved; only the place id may, and its latitude and
///   longitude for up to 30 days (15.3). So a picked suggestion's text is shown
///   and never saved: the point is named again by the Geocoding API when it is
///   saved.
/// - The saved point is where the person put the pin and pressed save: the
///   person's own choice, to the four decimals kept. Google's `location` only
///   moves the map there. This is a reading of 15.3, not something the terms
///   say: a strict one would delete it after 30 days, which would leave the
///   prayer times with no place.
abstract final class GoogleStorage {
  /// Whether the text of Google's Places API may be kept with a saved place.
  /// Leave it false unless the owner accepts that the terms do not allow it.
  static const bool keepPlacesText = false;
}
