# Google Maps keys

The manual prayer-location picker and the mosques' maps use Google Maps on Android and iOS. Google's web services are
also asked, **first**, for what only they know best (D-142, D-184): the nearest mosques, the names of places, and the
suggestions of the place search. When Google gives nothing (not enabled, over its quota, slow, no answer for the words),
the same call is answered by OpenStreetMap, and the person never sees which one answered. Phones without Google Play
services never call Google. Keys stay local and must never be committed.

## Google Cloud

1. Enable billing for the Google Cloud project.
2. Enable these, and nothing else is needed:
   - **Maps SDK for Android** and **Maps SDK for iOS**;
   - **Places API (New)**: Nearby Search (mosques), Autocomplete and Place Details (the place search);
   - **Geocoding API**: naming a point (the app uses its v4 address, `geocode.googleapis.com`).
3. Make separate restricted keys for each platform: one key cannot be restricted to an Android app and an iOS app at
   once.
4. In each key's API restrictions, allow that platform's Maps SDK, **Places API (New)** and **Geocoding API**. A key
   that lacks one gets `403 ACCESS_DENIED` from it.

Restrict the Android key to package `net.mrecode.mre_quran` and the SHA-1 of each signing certificate the app is
installed with: debug, upload, Play App Signing, and AppGallery's if it signs the app. Restrict the iOS key to bundle
identifier `net.mrecode.mreQuran`.

**Not verified (the key was refused when this was written):** Google's own security page lists the Places (New) and
Geocoding web services under IP-address restrictions, and says Android and iOS application restrictions "may not be
fully supported" by older services. The app sends the identity headers (`X-Android-Package`, `X-Android-Cert`,
`X-Ios-Bundle-Identifier`) as D-142 did for Places; no real answer has been seen from any of these services yet. After enabling the APIs, run the app once and read the log: a `Google Geocoding paused for 30 min: HTTP 403 …`
line with the API enabled and in the key's list means the application restriction is refused for that API; the app then
keeps answering from OpenStreetMap, and the choices are a key restricted by API only for that service (copyable from the
app, so keep its quota low) or leaving Geocoding to OpenStreetMap.

## What the app asks, what it costs

Checked on 2026-12-22 at <https://developers.google.com/maps/billing-and-pricing/pricing> and
<https://developers.google.com/maps/billing-and-pricing/overview>. Each SKU has its own free monthly cap, counted across
every project on the billing account and reset at midnight US Pacific on the first of the month; beyond it, each 1,000
events cost the price below (the price falls with volume).

| What the app does | API and SKU | Free a month | Then per 1,000 | Quota per day that stays inside the free cap |
| --- | --- | --- | --- | --- |
| Draws the maps | Maps SDK for Android / iOS (no map ID) | unlimited | no charge | none needed |
| Lists the nearest mosques | Places API (New), Nearby Search **Pro** | 5,000 | US$32.00 | 160 |
| Suggests places as typed | Places API (New), Autocomplete **Requests** (billed for each request only when no place is picked in the session) | 10,000 | US$2.83 | 320 |
| The same, when a place is picked | Autocomplete **Session Usage** (the typed requests and the pick are one session) | unlimited | no charge | none needed |
| Gets the point of the place picked | Place Details **Essentials** (only `location` is asked: `displayName` would be Pro, US$17 per 1,000 after 5,000) | 10,000 | US$5.00 | 320 |
| Names a point | Geocoding (Essentials) | 10,000 | US$5.00 | 320 |

A month is at most 31 days, so each daily quota is the free cap divided by 31 and rounded down. Set them under
**APIs & Services → each API → Quotas & system limits**, on the rows for that API's requests per day (the existing
advice for Nearby Search was `SearchNearbyRequest`), and lower the per-minute rows too. When a quota is used up Google
answers 429 `RESOURCE_EXHAUSTED`; the app then asks OpenStreetMap instead, and leaves Google alone for 30 minutes before
trying again, so a quota that is hit costs the person nothing.

**Budget alerts do not stop spending; quotas do.** Add a budget alert in Billing (for example at US$1) so a surprise
shows up in an email, and keep the quotas above as the actual limit. A key sent from an app can be copied out of it, so
the quotas matter more than the restrictions.

What each call sends, and what the app asks for to keep the price down:

- **Nearby Search** (`PlacesMosqueSource`): the place rounded to about 100 m, the radius, the language; the lowest field
  mask (Pro). One request covers the widest circle and is kept in memory for an hour.
- **Autocomplete**: the typed words (from three letters, after a pause), the language, the middle of the map rounded to
  about 1 km, a random session token (renewed after a pick and after three minutes); only `placeId` and the structured
  text are asked for.
- **Place Details**: the picked place's id and the session token; only `location`.
- **Geocoding**: the place rounded to about 100 m and the language; only `results.addressComponents`.

The app's own circuit breaker (`GoogleMapsApi`) pauses **one API at a time**: 30 minutes after a 401, 403, 429 or an
invalid or missing key, and two minutes after three failures in a row of the kind that may pass (5xx, timeout, an answer
that is not understood). It logs one line when a pause starts (`Google Places paused for 30 min: HTTP 403
ACCESS_DENIED`), never the key or a place. Enabling Places and not Geocoding (or the reverse) works: the other keeps
asking.

## What may be kept

See D-184 for the quotations. In short: the saved place's name from the Geocoding API is kept on the phone (Service
Specific Terms 6.3.2) and shown with «Google Maps» beside it; the text of Places suggestions is shown and never kept
(`GoogleStorage.keepPlacesText`, one constant); an OpenStreetMap name is kept with no limit.

## The keys file

Both keys live in one file, `assets/config/google_maps.local.json`, which git ignores:

```json
{
  "androidApiKey": "your-android-restricted-key",
  "iosApiKey": "your-ios-restricted-key"
}
```

On a new machine, copy `app_assets/config/google_maps.local.json` there and paste the keys. Android reads its key
when it builds (`android/app/build.gradle.kts`); iOS reads the file, bundled with the app, as it starts
(`AppDelegate.swift`). A missing file or key still builds: Google's map cannot be drawn, and places are asked of
OpenStreetMap.

CI writes the file from its secrets with `tool/write_maps_config.sh`: `ANDROID_MAPS_API_KEY` and `IOS_MAPS_API_KEY`, under these
names everywhere (GitHub's secrets and Codemagic's `mushafi_keys` group, where only `IOS_MAPS_API_KEY` is used: the
iOS build never carries Android's key). A changed key goes there as well as in the file.
