# Store compliance: permissions and data

What the app asks for, when, and why. Check this list before each release.

## Permissions

| Permission | Platform | When it is asked | Why | Notes for review |
|---|---|---|---|---|
| Notifications (`POST_NOTIFICATIONS`, iOS alert and sound) | Android 13+, iOS | When the person turns on a reminder, or starts a download | Adhkar reminders and download progress | Never at launch |
| Foreground location (`ACCESS_COARSE_LOCATION`, `ACCESS_FINE_LOCATION`, iOS "when in use") | Android, iOS | When the person chooses device location or enables a reminder without a saved place | To work out prayer times on the device | The person can choose approximate or precise access where supported, or pick a place manually. Stored coordinates are rounded to four decimals, except the Qibla's own place, kept as the phone gave it because near the Kaaba a few metres turn the direction (D-234); background location is removed. Google Maps receives the viewed map area when the map is used, and the nearest mosques send an approximate place to its Places API where Google's maps are drawn (D-142). The place is named, and searched places are looked up, with OpenStreetMap data (D-128, see below). |
| `RECEIVE_BOOT_COMPLETED` | Android | Not asked (normal permission) | Lets scheduled reminders survive a reboot, and keeps the background re-plan (a `JobScheduler` job that plans the prayers again with the saved place, never the location) through one | The adhan's and the notices' alarms are armed before the first unlock (direct boot); nothing else of the app runs then |
| Exact alarms (`SCHEDULE_EXACT_ALARM`) | Android 12+ | The person taps "Allow exact timing" on the prayer times page, or "Allow exact alarms" on the prayer alarms page (shown only while an alarm is on, gone once allowed, D-115); the system opens its own settings page | Alerts at the minute a prayer begins | **Google Play asks for a declaration** for this permission. Use: "notifies the person at the prayer times they chose". Without it the alerts still come as plain notifications, a few minutes late at worst, and the adhan does not play. With it each adhan is an alarm clock (`setAlarmClock`, D-054). To avoid the declaration, delete the one `SCHEDULE_EXACT_ALARM` line in `AndroidManifest.xml`; the "Allow exact timing" button then has nothing to open. `USE_EXACT_ALARM` is not used (it is for alarm and calendar apps) |
| Full-screen alarm (`USE_FULL_SCREEN_INTENT`) | Android 10+ | Not asked by the app; Android 14+ grants it only to apps Google Play lets use it, and the person may turn it off in the app's settings, where the prayer alarms page sends them with its "Allow" button (D-115). On Xiaomi the app also reads its own «Show on Lock screen» switches and opens their page (D-294); nothing leaves the phone | The screen a prayer alarm the person set fills while it rings, over the lock screen (`PrayerAlarmActivity`, D-105) | **Google Play asks for a declaration** on Android 14+: the app's core use is "alarm" (the alarms the person sets before or after a prayer). Without it the alarm still rings, with a heads-up notice instead of the screen. |
| Sound settings (opened, not read as a permission) | Android | The person taps "Sound settings" on the zero-volume warning of the prayer alarms page or dialog (D-185) | A ringing alarm is silent with the alarm volume at zero | The app only reads the alarm stream's volume (`AudioManager`), which needs no permission |
| Vibration (`VIBRATE`) | Android | Not asked (normal permission) | Counting adhkar, finishing a step | The person can switch it off in Settings |
| Motion sensors (accelerometer, magnetometer; on iOS also Core Motion's device motion, for the calibrated magnetic field) | Android, iOS | Only while the Qibla page is open; no permission is asked | Shows which way the phone points and how it is tilted | Read on the device, never stored or sent. `sensors_plus` declares no permission on Android. On iOS `CMMotionManager` needs no authorisation, so no prompt appears; `NSMotionUsageDescription` is still in `ios/Runner/Info.plist` (Arabic · English), because `sensors_plus` also carries Core Motion's altimeter (its barometer), which iOS guards with that key and which ends the app if reached without it. The app never reads the barometer. The screen's rotation, read for the compass, needs no permission either |
| Media playback (foreground service `mediaPlayback`, `WAKE_LOCK`) | Android | Not asked (normal permissions) | Only while a recitation plays | Keeps the recitation playing with the screen off and shows the media notification with its play, pause and skip buttons | **Google Play asks for a foreground-service declaration** for `mediaPlayback`. Use: "plays the Quran recitation the person starts". The service (audio_service) stops when playback ends. The adhan and the prayer alarms use their own `mediaPlayback` services |
| Push messages (`com.google.android.c2dm.permission.RECEIVE`, `ACCESS_NETWORK_STATE`; iOS `aps-environment`) | Android with Google services, iOS | Nothing is asked. Messages come only once notifications are already allowed and «App news notifications» (Settings, Privacy) is on, its default | Announcements from the app (`docs/PUSH.md`) | Apple 4.5.4: never required, no sensitive data, no promotion or marketing (that needs an explicit opt-in), and the switch is the opt-out |
| Internet | Android | Normal permission | Downloading offline Mushaf packs, the ayahs of a recitation when one is played or the person downloads it, and a surah of a tafsir when it is read | |

Each feature that needs a permission says why in a dialog when it is turned on, or opened while on, without it,
with a button to the setting and a step-by-step guide per phone (D-185). No system prompt comes without the person's
tap.

The location plugin declares a foreground service the app never starts; `AndroidManifest.xml` removes it, so
the store sees no location foreground service.

## Google Play Data safety

- **Location:** review both approximate and precise location disclosures and Google Maps SDK data handling before release. Prayer calculations run locally and rounded coordinates are saved in app preferences, which may be included in operating-system backups. Loading a map sends the viewed map area to Google Maps (OpenStreetMap's tile servers without Google services), and the prayer times, Qibla and mosques pages show a small map of their place as they open (D-234). The Qibla and mosques pages also read the location as they open where it is already allowed, and each keeps its last place on the device. Opening «أقرب مسجد» sends the saved place (or where the phone is, once «use my current location» is pressed, or a place picked on the map for the search; kept for that page alone, D-234), rounded to about 100 m, to OpenStreetMap's Nominatim, Overpass and notes services, and a reported mosque is a public, anonymous OpenStreetMap note (D-112). Where Google's maps are drawn (never on a phone without Google services), the same rounded place, the search radius and the app's language also go to Google's Places API with the app's Maps key and identity (D-142), and opening a mosque of Google's sends its place ID the same way (Place Details, for toilets and parking): declare approximate location as collected for app functionality, not linked to the person, and shared with Google. Do not reuse the previous coarse-only declaration without review.
- **Place search and names (D-128, D-184):** where Google's maps are drawn (never on a phone without Google services),
  the words typed in the map's search (from three letters, after a pause in typing, or on the search key) go first to
  Google's Places API (Autocomplete) with the app's language, the middle of the map rounded to about 1 km when a place is
  on it, a random session token that is not tied to the person, and the app's Maps key and identity; the id of the place
  picked goes to Place Details for its point. Only when Google gives nothing for the words (not enabled, over its
  quota, slow, no result) do they go to Photon (photon.komoot.io, run by komoot). A chosen or detected place, rounded to
  about 100 m, is **always** sent to OpenStreetMap's Nominatim to be named (D-225), with the app's language, the app's
  name in the request and the IP address any server sees; where the app draws Google's map it is sent at the same time
  to Google's Geocoding API, with the same key and identity, and Google's name is preferred. The phone's own geocoder
  (Google's or Apple's) gets the place only when neither answers. Nothing says who the person is. What is kept: the saved place's name (the Geocoding API's
  address text may be kept for the person's own screens, Service Specific Terms 6.3.2), shown with «Google Maps» when it
  is Google's; the text of Google's suggestions is never kept. Declare approximate location as shared with third
  parties for app functionality, and review whether the typed words must be declared as "search history"
  (collected: not by the app; processed by Google or komoot to answer).
- **mre_fields (0.8):** the package brings Google's SMS User Consent library (`play-services-auth-api-phone`) for
  code fields, which the app does not have; it declares no permission and nothing runs without such a field.
- **Crash reports (Firebase Crashlytics, on by default, can be turned off in the settings):** declare
  "App info and performance → Crash logs" and "Diagnostics", and "Device or other IDs" (the Crashlytics
  installation ID). Collected: Yes. Shared: No (Google processes it as a service provider). Processed
  ephemerally: No. Required: No (the person can turn it off). Purpose: App functionality / Analytics of
  crashes only. Encrypted in transit: Yes. Deletion: reports expire after 90 days.
- **Remote Config (Firebase):** to read the update rules, the store links and the content switches, the app
  sends its Firebase installation ID, the app's version and the platform. Declare it under "Device or other
  IDs" (already declared for Crashlytics), purpose App functionality. Collected: Yes. Shared: No. Required: Yes
  (it cannot be turned off; nothing is read about the person). See `docs/REMOTE_CONFIG_PLAN.md`.
- **Shorebird (D-148):** at each launch a store build asks api.shorebird.dev for a fix, sending the app id, release
  and patch numbers, platform and processor, and a random per-install id (used to count installs). In Google Play's
  Data safety form declare it under *Device or other IDs* (app functionality, not shared, no account), and likewise
  under *Identifiers* in App Store privacy. The privacy policy does not name it (the owner, 2026-12-23).
- **Tafsir books (D-147):** opening a tab other than الميسر requests that surah's file from the app's GitHub Pages
  (`elshoram974.github.io`), which can see the IP address and which book and surah were asked for. No account,
  identifier or permission; nothing is requested for a surah already kept. The privacy policy names it.
- **Recitation by the surah (D-258):** the Hafs voices and Warsh Al-Jazaery are now played from `cdn.mp3quran.net` as below for D-180, with everyayah.com and its mirrors standing in. A file the app serves (and the tafsir) may also come from `raw.githubusercontent.com` when GitHub Pages does not give it. The bundled privacy policy says so; its hosted copy must match before the release. When `cdn.mp3quran.net` does not give a surah of the eight surah-only voices, its copy is read from a release of `mre_quran_global` on `github.com` (D-260).
- **Recitation (D-120):** playing an ayah that is not on the phone requests its MP3 from everyayah.com, which can see the phone's IP address and the reciter and ayah asked for. Nothing else is sent, there is no account or identifier, and nothing is sent for an ayah already kept. Downloads the person asks for (D-130) request the same files from the same host, in the background through the system downloader, with the app's user agent; they can be deleted in the app. The phone's connection type (Wi-Fi or mobile data) is read on the device to warn about data use and is not sent anywhere. Only when everyayah.com fails a request (Remote Config's `use_recitation_mirrors`, on by default since D-258) does the same request go to cdn.islamic.network or mirrors.quranicaudio.com (D-135); name them with it. Declare nothing new if the IP address alone is not collected by the app itself; mention the third party in the privacy policy.
- **A surah the app serves itself (D-188):** one surah of one of those voices (Az-Zumar, Al-Husary in Qalun) is requested from the app's GitHub Pages (`elshoram974.github.io`) instead, a copy of mp3quran.net's file, which changes its bit rate. Same data as the tafsir books' host; nothing else is sent.
- **Recitation of Qalun, Ad-Douri and Shu'ba (D-180):** playing one of these voices requests the MP3 of the whole surah (a range of it, for an ayah that does not begin the file) from `cdn.mp3quran.net`, which can see the phone's IP address and the reciter and surah asked for. Nothing else is sent, there is no account or identifier, and nothing is sent for a surah already kept. The app never keeps or downloads one in the background to play it: a surah (up to 168 MB) is requested in full only when the person asks for a download, in the background through the system downloader, and can be deleted in the app. mp3quran.net publishes no terms of use for its recordings (none found on the site, its API or its docs, 2026-12-21): the position is the one of everyayah.com above. The privacy policy's list of hosts must name `cdn.mp3quran.net` (hosted copy and `privacyPolicyVersion`, D-132) before the release.
- **Push messages (Firebase Cloud Messaging, D-221):** while announcements are on and notifications allowed, the
  app registers a messaging token with Google (through APNs on Apple) and joins topics that name the language. No
  token is sent to any server of ours, and FCM's delivery-metrics export stays off. Declare under *Device or other
  IDs* (already declared), purpose App functionality, and also *Developer communications*. Collected: Yes. Shared:
  No. Required: No. Switched off, or never allowed, nothing is sent; switching off leaves the topics and deletes
  the token. Android backups leave out the push service's files and the app's push record, so a restored phone has
  joined nothing. iOS cannot leave them out: a restored iPhone with notifications not allowed may reach the service
  once, to leave.
- **A reminder's sound (D-289):** words to be read out are given to the phone's own speech engine, which the
  person chooses in the phone's settings. The app prefers a voice kept on the phone; an engine with only an online
  Arabic voice may send the words to its maker. A picked sound file is copied on the phone and sent nowhere. No
  microphone, no storage permission.
- **No analytics, no ads, no accounts.**
- **Downloads** (`background_downloader`): its `UIDTJobService` (user-initiated data transfer) and the
  `FOREGROUND_SERVICE` permission come from the downloads the person asks for: the Mushaf packs, and any
  recitation, adhan voice or tafsir file above 5 MB (D-227). Play may ask for a foreground-service
  declaration: "downloading the Mushaf packs and audio the person asks for".

## Apple App Privacy

- **Location:** review both coarse and precise location and Google Maps SDK data handling in App Privacy before release; the nearest mosques send an approximate place to OpenStreetMap (D-112) and to Google's Places API (D-142), opening one of Google's mosques sends its place ID to Google, the map's search sends the typed words first to Google's Places API and, when Google gives nothing, to Photon (komoot) (D-128, D-184), and naming a place sends an approximate place to Nominatim and, at the same time, to Google's Geocoding API (D-225). The `NSLocationWhenInUseUsageDescription` text is in `ios/Runner/Info.plist`.
- **Motion:** the `NSMotionUsageDescription` text is in `ios/Runner/Info.plist`. Nothing from the sensors is collected, so nothing is declared for it.
- **Crash data (Crashlytics):** "Crash Data" and "Other Diagnostic Data", used for App Functionality, not
  linked to the person, not used for tracking.
- **Notifications:** local ones, and announcements pushed through APNs (FCM), see above. In App Privacy, review
  "Device ID" and add the purpose "Developer's Advertising or Marketing" only if a sender ever does that, which
  4.5.4 forbids without an opt-in. No `remote-notification` background mode: only visible alerts are sent.
  `UIBackgroundModes` holds `fetch` and `audio`: `fetch` for the background refresh
  that plans the alerts again (D-106), `audio` so a recitation the person starts keeps playing with the screen
  off and shows in Now Playing and on the lock screen, and so the whole adhan, which the person starts by tapping
  its notification (a notification plays 30 seconds at most, D-182), is not cut when the screen locks.
- **Remote Config (Firebase):** sends the Firebase installation ID to read the app's settings from afar. Not
  linked to the person, not used for tracking; review whether App Store Connect asks for "Device ID" under App
  Functionality.
- **Privacy manifest:** `ios/Runner/PrivacyInfo.xcprivacy` declares the collected data (coarse and precise
  location, search history, other user content, device ID, crash and diagnostic data; none linked, none for
  tracking) and the app's own required-reason APIs (user defaults `CA92.1` and `1C8F.1`, file timestamps
  `C617.1`); `ios/PrayerWidget/PrivacyInfo.xcprivacy` declares user defaults `1C8F.1`. Plugins ship their own.
  Keep them in step with the App Privacy answers.
- **Ayah videos (D-271):** made on the phone and kept in the app's own folder; nothing is uploaded. A picture or film of
  the person's own is taken through the system's picker, which needs no permission, and is copied only beside the video
  made with it. Only the chosen background is downloaded, from the app's own host. On iOS the app also carries
  `NSPhotoLibraryUsageDescription`, which Apple asks for because the picker's plugin references the photo library
  (ITMS-90683). What stays on the phone is not collected data, so no store form changes for it.
- **Saving a shared picture (iOS):** the share sheet's "Save Image" needs `NSPhotoLibraryAddUsageDescription`
  (`Info.plist` and both `InfoPlist.strings`). Android needs no permission: the receiving app reads the file
  from the cache through the share plugin's provider.

## Google Places (D-142)

Google Maps Platform terms that the mosques' list must keep to; check after any change to it:

- Places results are shown only where the app draws Google's map (never on a Huawei phone or another without Google
  services), and a place of Google's opens in Google Maps, never Apple Maps or another map app.
- «Google Maps», untranslated and on one line, stands in the one line of sources at the end of the list (also when
  only the place's name on that page is Google's), on a mosque's sheet and on the block of what Google says it has,
  and so does any other provider Google names in `attributions`. Each row shows which sources have the mosque with
  two plain Material Icons glyphs, the same ones that line names in words, each with a spoken label; no logo of
  Google's or OpenStreetMap's is drawn (D-226).
- What Google says of a mosque is shown apart from what OpenStreetMap says, each under its own name.
- Toilets and parking are billed as Place Details Enterprise + Atmosphere (1,000 free a month, then US$25 per 1,000,
  checked 2026-12-23): asked only when a mosque is opened. The daily quota is per method and project, so
  `GetPlaceRequest` is shared with the place search's picks (`docs/GOOGLE_MAPS_SETUP.md`).
- Nothing from Places is saved on the device: it is held in memory only (answers to reuse for an hour, the list shown
  while the app runs). Nothing from Places is sent to OpenStreetMap: a note is about OpenStreetMap's own entry, and a
  mosque only Google has offers none.
- The privacy policy names the Places API and links Google's Maps terms and privacy policy, which Google asks of an
  app's terms and policy.

## Privacy policy and consent (D-132)

- The policy is readable in the app (Settings, Privacy) and on the web; both stores need the web address in the
  listing.
- AppGallery installs, and Android phones without Google Play services, agree to it before anything starts. Check on
  a Huawei phone: first launch shows only the consent screen, and nothing but the policy page is requested before
  "agree".
- Crashlytics is off in the Android manifest and in `Info.plist`; the app turns it on at start-up. Check the release
  build sends no request to Crashlytics before consent.
- **Open:** Apple guideline 5.1.1(ii) asks for consent to collect usage data; crash reports are on by default with an
  opt-out. If review objects, `consentComesFirst` is the one place to widen.
- The policy (ar, en) was rewritten to match the code: precise location, its purpose and what leaves at what
  rounding, Remote Config and the Firebase installation ID, the Google Maps SDK, Crashlytics, sharing, downloads,
  search, withdrawal and deletion, contact. It must be published (`mre_quran_global`) before release; while the
  version stays 1, installs that already cached a page keep it.
- Precise location stays by the owner's decision (prayer, end and fasting times). It is asked only after a press;
  a device-chosen place is read again, silently, at each start while the permission stands.
- Google Play (April 2026): an app that targets Android 17 (API 37) must ask for one-time precise location through
  the Android location button, and needs a declaration for lasting precise access. Every place-reading press in
  the app is already a labelled button (D-137); when the target becomes 37, move those presses to the system
  button, and review the silent re-read at start above against the declaration.
- Contact lines in the settings come from Remote Config (D-133) and are hidden when empty. Apple (1.5) wants an easy
  way to make contact: keep at least one set; the policy's own contact section is the fallback.

Policy version 5 (30 December 2026) adds what the video maker takes and keeps, where its backgrounds come from, and
the spoken reminder. Set Remote Config's `privacy_policy_version` to 5 when the release that carries it is live.

## Before the release that carries push (D-221)

Policy version 3 says it (published 23 December 2026). Set Remote Config's `privacy_policy_version` to 3 when the
release is live. It says:

- The app can receive announcements through Google's Firebase Cloud Messaging (Apple's push service on iPhone; Huawei
  Push Kit on phones without Google services).
- Only while notifications are allowed and «App news notifications» is on, which it is by default. Then a random push token
  is registered with that service and the phone joins a general topic and one for the app's language. We keep no list
  of tokens or people, and nothing says who the person is.
- Who processes it: Google, Apple or Huawei, as the service that delivers, which sees the token, the topics and the IP
  address.
- How to stop: the switch in Settings, Privacy (the topics are left and the token deleted), or the phone's
  notification setting.
- Messages are information about the app and occasions, never advertising.
- The «Notifications» section's "local, through no server" now holds for reminders and alarms only.

## Huawei Push Kit (D-222)

The SDK (`com.huawei.hms:push`) is in the one Android build both stores get. The app calls it only on a phone without
Firebase Cloud Messaging, in a build that was given `huaweiAppId`. Two of the SDK's content providers
(`AGConnectInitializeProvider`, `aaid.InitProvider`) still start with the app on every phone; automatic token
registration is off (no `push_kit_auto_init_enabled`). When used, Huawei processes an app instance id (AAID), the push
token, the topic names, app id, package and versions, device type and model, system version, country code, message
events, and statistics on the success of the SDK's calls, which it keeps 5 years ([Huawei's
list](https://developer.huawei.com/consumer/en/doc/HMSCore-Guides/personal-data-0000001050166427)).
Before the first release that carries the id: name Push Kit, its provider and these data in the privacy policy and
AppGallery's privacy form; in Google Play's Data safety form check *Device or other IDs* still covers it. The manifest
gains no permission the person sees: only the app's own signature permissions for Push Kit's receivers and provider.
The SDK's `HmsMsgService` is exported without a permission; its handler takes messages only from HMS Core's package.
The app never asks HMS Core to install or update itself (Google Play forbids an app fetching an APK).

## Before a release

1. `aapt dump permissions` on the release APK must list only the rows above (plus plugin normal permissions).
2. Test the permission flows on a device: location refused, notifications refused, both allowed, then turned off.
3. Re-check this file after adding or updating any plugin that declares permissions.
