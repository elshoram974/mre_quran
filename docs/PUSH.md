# Push notifications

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

Routes allowed: the app's top pages only, listed by the code that reads the message. No web addresses.

## Who gets it

Topics, so no token is stored anywhere: `all`, `lang_ar`, `lang_en`. A debug build joins only `debug`, so tests
never reach real people.

## In the app

`PushTransport` (Kotlin) is one service; `pushTransport(context)` picks the one this phone has. Dart talks to it over
the channel `net.mrecode.mre_quran/push`: `available` → bool, `subscribe(topic)` → bool, `unsubscribe(topic)` →
bool, `token` → string or null.

## Rules

No analytics. No permission asked at launch: a phone receives only once notifications are already allowed. The person
can switch these off.
