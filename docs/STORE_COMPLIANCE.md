# Store compliance: permissions and data

What the app asks for, when, and why. Check this list before each release.

## Permissions

| Permission | Platform | When it is asked | Why | Notes for review |
|---|---|---|---|---|
| Notifications (`POST_NOTIFICATIONS`, iOS alert and sound) | Android 13+, iOS | When the person turns on a reminder, or starts a download | Adhkar reminders and download progress | Never at launch |
| Foreground location (`ACCESS_COARSE_LOCATION`, `ACCESS_FINE_LOCATION`, iOS "when in use") | Android, iOS | When the person chooses device location or enables a reminder without a saved place | To work out prayer times on the device | The person can choose approximate or precise access where supported, or pick a place manually. Stored coordinates are rounded to four decimals; background location is removed. Google Maps receives the viewed map area when the map is used. The place is named, and searched places are looked up, with OpenStreetMap data (D-128, see below). |
| `RECEIVE_BOOT_COMPLETED` | Android | Not asked (normal permission) | Lets scheduled reminders survive a reboot, and keeps the background re-plan (a `JobScheduler` job that plans the prayers again with the saved place, never the location) through one | The adhan's and the notices' alarms are armed before the first unlock (direct boot); nothing else of the app runs then |
| Exact alarms (`SCHEDULE_EXACT_ALARM`) | Android 12+ | The person taps "Allow exact timing" on the prayer times page, or "Allow exact alarms" on the prayer alarms page (shown only while an alarm is on, gone once allowed, D-115); the system opens its own settings page | Alerts at the minute a prayer begins | **Google Play asks for a declaration** for this permission. Use: "notifies the person at the prayer times they chose". Without it the alerts still come as plain notifications, a few minutes late at worst, and the adhan does not play. With it each adhan is an alarm clock (`setAlarmClock`, D-054). To avoid the declaration, delete the one `SCHEDULE_EXACT_ALARM` line in `AndroidManifest.xml`; the "Allow exact timing" button then has nothing to open. `USE_EXACT_ALARM` is not used (it is for alarm and calendar apps) |
| Full-screen alarm (`USE_FULL_SCREEN_INTENT`) | Android 10+ | Not asked by the app; Android 14+ grants it only to apps Google Play lets use it, and the person may turn it off in the app's settings, where the prayer alarms page sends them with its "Allow" button (D-115) | The screen a prayer alarm the person set fills while it rings, over the lock screen (`PrayerAlarmActivity`, D-105) | **Google Play asks for a declaration** on Android 14+: the app's core use is "alarm" (the alarms the person sets before or after a prayer). Without it the alarm still rings, with a heads-up notice instead of the screen. |
| Vibration (`VIBRATE`) | Android | Not asked (normal permission) | Counting adhkar, finishing a step | The person can switch it off in Settings |
| Motion sensors (accelerometer, magnetometer; on iOS also Core Motion's device motion, for the calibrated magnetic field) | Android, iOS | Only while the Qibla page is open; no permission is asked | Shows which way the phone points and how it is tilted | Read on the device, never stored or sent. `sensors_plus` declares no permission on Android. On iOS `CMMotionManager` needs no authorisation, so no prompt appears; `NSMotionUsageDescription` is still in `ios/Runner/Info.plist` (Arabic · English), because `sensors_plus` also carries Core Motion's altimeter (its barometer), which iOS guards with that key and which ends the app if reached without it. The app never reads the barometer. The screen's rotation, read for the compass, needs no permission either |
| Media playback (foreground service `mediaPlayback`, `WAKE_LOCK`) | Android | Not asked (normal permissions) | Only while a recitation plays | Keeps the recitation playing with the screen off and shows the media notification with its play, pause and skip buttons | **Google Play asks for a foreground-service declaration** for `mediaPlayback`. Use: "plays the Quran recitation the person starts". The service (audio_service) stops when playback ends. The adhan and the prayer alarms use their own `mediaPlayback` services |
| Internet | Android | Normal permission | Downloading offline Mushaf packs, and the ayahs of a recitation when one is played or the person downloads it | |

The location plugin declares a foreground service the app never starts; `AndroidManifest.xml` removes it, so
the store sees no location foreground service.

## Google Play Data safety

- **Location:** review both approximate and precise location disclosures and Google Maps SDK data handling before release. Prayer calculations run locally and rounded coordinates are saved in app preferences, which may be included in operating-system backups. Loading a map sends the viewed map area to Google Maps. Opening «أقرب مسجد» sends the place, rounded to about 100 m, to OpenStreetMap's Overpass API, and a reported mosque is a public, anonymous OpenStreetMap note (D-112): declare approximate location as collected for app functionality, not linked to the person. Do not reuse the previous coarse-only declaration without review.
- **Place search and names (D-128):** the words typed in the map's search (from three letters, after a pause in
  typing, or on the search key) go to Photon (photon.komoot.io, run by komoot), with the middle of the map rounded
  to about 1 km when a place is on it, the app's language when it is English, the app's name in the request, and the
  IP address any server sees. A chosen or detected place, rounded to about 100 m, goes to OpenStreetMap's Nominatim
  to be named. The phone's own geocoder (Google's or Apple's) gets them only when these cannot answer. Nothing says
  who the person is; the app keeps answers in memory only. Declare approximate location as shared with third
  parties for app functionality, and review whether the typed words must be declared as "search history"
  (collected: not by the app; processed by komoot to answer).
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
- **Recitation (D-120):** playing an ayah that is not on the phone requests its MP3 from everyayah.com, which can see the phone's IP address and the reciter and ayah asked for. Nothing else is sent, there is no account or identifier, and nothing is sent for an ayah already kept. Downloads the person asks for (D-130) request the same files from the same host, in the background through the system downloader, with the app's user agent; they can be deleted in the app. The phone's connection type (Wi-Fi or mobile data) is read on the device to warn about data use and is not sent anywhere. Declare nothing new if the IP address alone is not collected by the app itself; mention the third party in the privacy policy.
- **No analytics, no ads, no accounts.**
- **Downloads** (`background_downloader`): its `UIDTJobService` (user-initiated data transfer) and the
  `FOREGROUND_SERVICE` permission come from the Mushaf pack downloads. Play may ask for a foreground-service
  declaration: "downloading the Mushaf packs the person asks for". This predates the adhkar work.

## Apple App Privacy

- **Location:** review both coarse and precise location and Google Maps SDK data handling in App Privacy before release; the nearest mosques send an approximate place to OpenStreetMap (D-112), and the map's search and the place's name send the typed words and an approximate place to Photon (komoot) and Nominatim (D-128). The `NSLocationWhenInUseUsageDescription` text is in `ios/Runner/Info.plist`.
- **Motion:** the `NSMotionUsageDescription` text is in `ios/Runner/Info.plist`. Nothing from the sensors is collected, so nothing is declared for it.
- **Crash data (Crashlytics):** "Crash Data" and "Other Diagnostic Data", used for App Functionality, not
  linked to the person, not used for tracking.
- **Notifications:** local only. No push. `UIBackgroundModes` holds `fetch` and `audio`: `fetch` for the background refresh
  that plans the alerts again (D-106), `audio` so a recitation the person starts keeps playing with the screen
  off and shows in Now Playing and on the lock screen.
- **Remote Config (Firebase):** sends the Firebase installation ID to read the app's settings from afar. Not
  linked to the person, not used for tracking; review whether App Store Connect asks for "Device ID" under App
  Functionality.
- **Privacy manifest:** the plugins used ship their own `PrivacyInfo.xcprivacy`. Before the first App Store
  upload, add an app-level manifest in Xcode if the build report asks for one (this needs the Xcode project, so
  it is not done from the command line).

## Before a release

1. `aapt dump permissions` on the release APK must list only the rows above (plus plugin normal permissions).
2. Test the permission flows on a device: location refused, notifications refused, both allowed, then turned off.
3. Re-check this file after adding or updating any plugin that declares permissions.
