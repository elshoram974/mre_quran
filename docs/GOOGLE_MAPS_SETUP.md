# Google Maps keys

The manual prayer-location picker and the mosques' maps use Google Maps on
Android and iOS, and «أقرب مسجد» also asks Google's Places API (D-142). Keys
stay local and must never be committed.

## Google Cloud

1. Enable billing for the Google Cloud project.
2. Enable Maps SDK for Android, Maps SDK for iOS and **Places API (New)**.
3. Make separate restricted keys for each platform: one key cannot be
   restricted to an Android app and an iOS app at once.
4. In each key's API restrictions, allow that platform's Maps SDK and
   Places API (New).

Restrict the Android key to package `net.mrecode.mre_quran` and the SHA-1 of
each signing certificate the app is installed with: debug, upload, Play App
Signing, and AppGallery's if it signs the app. Restrict the iOS key to bundle
identifier `net.mrecode.mreQuran`.

## Places API (nearest mosques)

The app reads the same Maps key from the platform and calls Nearby Search over
HTTPS, with `X-Ios-Bundle-Identifier`, or `X-Android-Package` and
`X-Android-Cert`, so a restricted key works. Without the API, the key or
billing, the list is OpenStreetMap's alone and the reason is only logged
(`Google mosque search failed: … HTTP 403 …`).

- **Price:** each request is a Nearby Search Pro event, the lowest SKU Nearby
  Search has: 5,000 a month free, then US$32 per 1,000 (up to 100,000; checked
  2026-12-16). The mobile Maps SDKs are not billed.
- **Cap it:** set a daily quota on Places API (New) `SearchNearbyRequest` and a
  budget alert. A key sent from an app can be copied out of it.

## Android

Add the key to the already-local `android/local.properties` file:

```properties
MAPS_API_KEY=your-android-restricted-key
```

## iOS

Copy `ios/Flutter/GoogleMaps.xcconfig.example` to
`ios/Flutter/GoogleMaps.xcconfig`, then set the iOS key:

```xcconfig
GOOGLE_MAPS_API_KEY=your-ios-restricted-key
```

Both local files are ignored by Git. A missing key never appears in source
control, but the map cannot render until the matching platform key is added.
