# Push notifications

What the owner sets up in each console: [PUSH_SETUP.md](PUSH_SETUP.md) (Arabic).

The app receives; a separate sender app, built later, sends. Two services carry the same message: Firebase Cloud
Messaging (FCM) where Google services are, Huawei Push Kit (HMS) where they are not, and APNs through FCM on Apple.
A phone uses one, never both.

## The message

A **data** message on Android, so the app draws the notification itself and a tap opens it with the launch star
(D-218). Every value is a string.

| Key | Required | What it is |
|---|---|---|
| `id` | yes | Names the message; the same id replaces the earlier notice and is not shown twice |
| `title_ar`, `body_ar` | yes | Arabic, also used for any language without its own |
| `title_en`, `body_en` | no | English |
| `route` | no | Where a tap goes, one of the app routes allowed below; anything else opens the app where it was |
| `expires` | no | ISO-8601 UTC; after it the message is dropped |

Apple needs an ordinary alert beside the data (`aps.alert`), with the same `id` and `route`.

Routes allowed: the app's top pages only, `/reader`, `/listen`, `/tools`, `/prayer-times` and `/settings`
(`_pushRoutes` in `reminder_opener.dart`). No web addresses.

## Sending

- Android: data only, no `notification` block (the system would draw that one itself), `android.priority: high` so it
  arrives in Doze, and only for a message that is shown (FCM lowers the priority of those that show nothing). Set
  `android.ttl` no longer than `expires`. A phone whose app was force-stopped gets nothing until it is opened.
- Apple: `aps.alert` with `sound`, `apns-priority: 10`, `apns-push-type: alert`, `apns-collapse-id` = `id`,
  `apns-expiration` from `expires`, and `route` beside `aps`. The alert has one language, so send to `lang_ar` and
  `lang_en` separately, each with its own alert; the data still carries both.
- Never a promotion or advertising: the switch is on by default, and Apple 4.5.4 asks for an explicit opt-in for
  those.

## Before the sender app: the consoles

A notice written in the Firebase console (Messaging, to a topic) reaches Android and iPhone without the contract: one
language, no route, and the system draws it while the app is closed. On Android with the app open,
`PushMessagingService` draws it from its title and body. Huawei phones are sent to from AppGallery Connect.

## Who gets it

Topics, so no token is stored anywhere: `all`, `lang_ar`, `lang_en`. A debug build joins only `debug`, so tests
never reach real people.

## In the app

`PushTransport` (Kotlin) is one service; `pushTransport(context)` picks the one this phone has. Dart talks to it over
the channel `net.mrecode.mre_quran/push`: `available` → bool, `subscribe(topic)` → bool, `unsubscribe(topic)` →
bool, `token` → string or null, `configure({language, channelName, enabled})` (what `PushNotice` needs with the app
closed) and `stop` → bool (no more tokens; true when every topic went with the token).

On Apple, `ApplePushPlatform` uses `firebase_messaging`; the same channel name carries only a tap's route (`takeTap`,
`tapped`). What a phone has joined is kept by `PushReconciler`, which says nothing to the service for a phone that
never joined and may not.

## Rules

No analytics. No permission asked at launch: a phone receives only once notifications are already allowed. The person
can switch these off.
