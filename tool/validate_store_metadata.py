#!/usr/bin/env python3
"""Checks the store listings in the repository against what the stores accept.

Run it after any change under `*/fastlane/metadata`, `app_assets/screens_mockup`,
`app_assets/icon` or the app's name (rules: docs/STORE_METADATA.md). CI runs it before every
release and listing upload, so that a refused text stops the run before
anything is built or sent.

Usage: tool/validate_store_metadata.py [--live]
  --live  also ask the App Store for the published version: the one in
          pubspec.yaml must be higher (needs the network).
"""
import json
import pathlib
import re
import sys
import time
import unicodedata
import urllib.request

ROOT = pathlib.Path(__file__).resolve().parent.parent
PLAY = ROOT / "android/fastlane/metadata/android"
IOS = ROOT / "ios/fastlane/metadata"
MOCKUPS = ROOT / "app_assets/screens_mockup"
APPGALLERY = MOCKUPS / "huawei/phone"
ICONS = ROOT / "app_assets/icon"
APP_STORE_ID = "6845454966"

PLAY_LANGUAGES = ("ar", "en-US")
IOS_LANGUAGES = ("ar-SA", "en-US")

# Characters, counted as Unicode code points. AppGallery takes the Play texts
# (android/fastlane/Fastfile), and its limits are no lower than Play's; its app
# name is the one under the icon (android/app/src/main/res/values*/strings.xml).
PLAY_LIMITS = {
    "title.txt": 30,
    "short_description.txt": 80,
    "full_description.txt": 4000,
    "changelogs/default.txt": 500,
}
IOS_LIMITS = {
    "name.txt": 30,
    "subtitle.txt": 30,
    "keywords.txt": 100,
    "promotional_text.txt": 170,
    "description.txt": 4000,
    "release_notes.txt": 4000,
}

# A store refuses a listing that names another platform or store.
NOT_ON_APPLE = (
    r"android", r"google play", r"play store", r"huawei", r"appgallery",
    r"أندرويد", r"اندرويد", r"هواوي", r"جوجل بلاي", r"متجر بلاي",
)
# The Play texts are AppGallery's too, so they name neither Apple nor a store.
NOT_ON_ANDROID = (
    r"iphone", r"ipad", r"\bios\b", r"app store", r"apple", r"google play",
    r"huawei", r"appgallery", r"آيفون", r"أيفون", r"آيباد", r"آبل",
    r"آب ستور", r"هواوي", r"جوجل بلاي",
)
# Price and ranking claims, not allowed where the app is named.
NOT_IN_A_NAME = (
    r"\bfree\b", r"\bbest\b", r"\btop\b", r"#\s?1", r"\bnew\b", r"\bsale\b",
    r"مجاني", r"مجانًا", r"مجانا", r"الأفضل", r"أفضل", r"رقم ١", r"رقم 1",
)
# The audience is 13 and over (docs/STORE_SUBMISSION.md): a listing that speaks
# of children brings the whole app under Google Play's Families policy.
NOT_FOR_CHILDREN = (r"\bkids?\b", r"\bchild", r"أطفال", r"اطفال", r"الصغار", r"للصغار", r"\bطفل")
# AI products are never named (they are not part of the app).
NOT_AN_AI = (r"chatgpt", r"openai", r"\bgpt\b", r"claude", r"anthropic")
# A listing holds no list of sources, no line about who the app is not
# affiliated with, and no invitation to report a mistake: the credits are in the
# app (the licences page), and the owner does not want them in a store.
NO_SOURCES_OR_NOTICES = (
    r"^(sources|المصادر)$", r"affiliated with", r"غير تابع",
    r"contact us from settings", r"فراسلنا",
)
NAME_FILES = {"title.txt", "short_description.txt", "name.txt", "subtitle.txt"}

# Portrait and landscape sizes App Store Connect takes, by the screen.
APPLE_SIZES = {
    "iPhone 6.3": {(1206, 2622), (1179, 2556)},
    "iPad 13": {(2064, 2752), (2048, 2732)},
    "iPhone Duo": {(1398, 2034), (2853, 2007)},
}
# What App Store Connect asks for before a submission: an iPhone with a medium
# Dynamic Island, and an iPad 13" (Apple's screenshot specifications).
REQUIRED_APPLE = ("iPhone 6.3", "iPad 13")

errors = []


def error(path, message):
    errors.append(f"{path.relative_to(ROOT)}: {message}")


def picture(path):
    """(width, height, has alpha) of a PNG or JPEG, else None."""
    data = path.read_bytes()
    if data[:8] == b"\x89PNG\r\n\x1a\n":
        width = int.from_bytes(data[16:20], "big")
        height = int.from_bytes(data[20:24], "big")
        return width, height, data[25] in (4, 6)
    if data[:2] != b"\xff\xd8":
        return None
    at = 2
    while at + 9 < len(data):
        marker = data[at + 1]
        if 0xC0 <= marker <= 0xCF and marker not in (0xC4, 0xC8, 0xCC):
            height = int.from_bytes(data[at + 5:at + 7], "big")
            width = int.from_bytes(data[at + 7:at + 9], "big")
            return width, height, False
        at += 2 + int.from_bytes(data[at + 2:at + 4], "big")
    return None


def pictures(folder):
    if not folder.is_dir():
        return []
    return sorted(p for p in folder.iterdir() if p.suffix.lower() in (".png", ".jpg", ".jpeg"))


def text(path, limit, language, banned):
    if not path.is_file():
        error(path, "missing")
        return
    value = path.read_text(encoding="utf-8").strip()
    if not value:
        error(path, "empty")
        return
    if len(value) > limit:
        error(path, f"{len(value)} characters, the limit is {limit}")
    arabic = bool(re.search("[ء-ي]", value))
    if language.startswith("ar") and not arabic and path.name != "keywords.txt":
        error(path, "holds no Arabic")
    if language.startswith("en") and arabic:
        error(path, "holds Arabic letters")
    lowered = value.lower()
    for pattern in banned:
        if re.search(pattern, lowered):
            error(path, f"names what this store refuses: {pattern}")
    for pattern in NOT_AN_AI:
        if re.search(pattern, lowered):
            error(path, f"names an AI product: {pattern}")
    for pattern in NOT_FOR_CHILDREN:
        if re.search(pattern, lowered):
            error(path, f"speaks of children: {pattern}")
    for pattern in NO_SOURCES_OR_NOTICES:
        if re.search(pattern, lowered, re.MULTILINE):
            error(path, f"holds a sources list or a notice the listing leaves out: {pattern}")
    if path.name in NAME_FILES:
        for pattern in NOT_IN_A_NAME:
            if re.search(pattern, lowered):
                error(path, f"price or ranking claim: {pattern}")
        if any(unicodedata.category(c) == "So" for c in value):
            error(path, "holds a symbol or an emoji")


def check_texts():
    for language in PLAY_LANGUAGES:
        for name, limit in PLAY_LIMITS.items():
            text(PLAY / language / name, limit, language, NOT_ON_ANDROID)
    for language in IOS_LANGUAGES:
        for name, limit in IOS_LIMITS.items():
            text(IOS / language / name, limit, language, NOT_ON_APPLE)
        for name in ("privacy_url.txt", "support_url.txt"):
            path = IOS / language / name
            if not path.is_file() or not path.read_text(encoding="utf-8").strip().startswith("https://"):
                error(path, "must hold an https address")
        keywords = IOS / language / "keywords.txt"
        if keywords.is_file():
            value = keywords.read_text(encoding="utf-8").strip()
            if re.search(r",\s|\s,|،", value):
                error(keywords, "separate keywords with a plain comma and no space")
            words = value.lower().split(",")
            if len(words) != len(set(words)):
                error(keywords, "repeats a keyword")


def check_play_pictures():
    for language in PLAY_LANGUAGES:
        for folder, least in (("phone", 2), ("tablet7", 0), ("tablet10", 0)):
            images = MOCKUPS / "android" / folder / language
            found = pictures(images)
            if not least <= len(found) <= 8:
                error(images, f"{len(found)} pictures, Play takes {least} to 8")
            for path in found:
                size = picture(path)
                if size is None:
                    error(path, "not a PNG or JPEG")
                    continue
                width, height, alpha = size
                if alpha:
                    error(path, "has an alpha channel, which Google Play refuses")
                short, long = sorted((width, height))
                if short < 320 or long > 3840 or long > 2 * short:
                    error(path, f"{width}x{height}: sides 320 to 3840, the long one at most twice the short")
                if path.stat().st_size > 8 * 1024 * 1024:
                    error(path, "over 8 MB")
    graphics = [(MOCKUPS / "android/feature" / language / "feature_graphic.png", (1024, 500), 15)
                for language in PLAY_LANGUAGES]
    for path, wanted, most in (*graphics, (ICONS / "icon-512.png", (512, 512), 1)):
        size = picture(path) if path.is_file() else None
        if size is None or size[:2] != wanted:
            error(path, f"must be a {wanted[0]}x{wanted[1]} picture")
        elif path.stat().st_size > most * 1024 * 1024:
            error(path, f"over {most} MB")
        elif path.name == "feature_graphic.png" and size[2]:
            error(path, "has an alpha channel, which Google Play refuses")


def check_appgallery():
    """The name under the icon, and the pictures `tool/store_assets/render.py` makes."""
    for values, language in (("values-ar", "ar"), ("values", "en-US")):
        path = ROOT / "android/app/src/main/res" / values / "strings.xml"
        found = re.search(r'<string name="app_name">([^<]+)</string>', path.read_text(encoding="utf-8"))
        if not found or not 1 <= len(found.group(1).strip()) <= 64:
            error(path, "AppGallery needs app_name, 1 to 64 characters")
        folder = APPGALLERY / language
        found = pictures(folder)
        if not 3 <= len(found) <= 5:
            error(folder, f"{len(found)} pictures, AppGallery takes 3 to 5")
        for path in found:
            size = picture(path)
            if size is None or size[:2] != (720, 1280):
                error(path, "must be a 720x1280 PNG or JPEG")
            elif path.stat().st_size > 2 * 1024 * 1024:
                error(path, "over 2 MB")
    icon = ICONS / "icon-216.png"
    if not icon.is_file() or icon.read_bytes()[:4] != b"\x89PNG" or picture(icon)[:2] != (216, 216):
        error(icon, "AppGallery's icon must be a 216x216 PNG")
    elif icon.stat().st_size > 500 * 1024:
        error(icon, "over 500 KB")


def check_apple_pictures():
    # The mockups are kept by device, under the app's own language names.
    for language in ("ar", "en-US"):
        counts = {screen: 0 for screen in APPLE_SIZES}
        devices = [MOCKUPS / "ios" / device / language for device in ("iphone", "ipad", "duo_inner", "duo_outer")]
        for path in (path for folder in devices for path in pictures(folder)):
            size = picture(path)
            if size is None:
                error(path, "not a PNG or JPEG")
                continue
            width, height, alpha = size
            if alpha:
                error(path, "has an alpha channel, which App Store Connect refuses")
            screen = next(
                (s for s, sizes in APPLE_SIZES.items()
                 if (width, height) in sizes or (height, width) in sizes),
                None,
            )
            if screen is None:
                error(path, f"{width}x{height} is no App Store screenshot size")
            else:
                counts[screen] += 1
        for screen, count in counts.items():
            if count > 10:
                error(MOCKUPS / "ios", f"{language}: {count} pictures for {screen}, at most 10")
            if count == 0 and screen in REQUIRED_APPLE:
                error(MOCKUPS / "ios", f"{language}: no picture for {screen}")


def check_version(live):
    pubspec = ROOT / "pubspec.yaml"
    found = re.search(r"^version:\s*(\d+)\.(\d+)\.(\d+)\+(\d+)\s*$", pubspec.read_text(encoding="utf-8"), re.M)
    if not found:
        error(pubspec, "version must read like 1.2.3+4")
        return
    if not live:
        return
    # The app is on sale, so an empty answer is a failed question, not a pass.
    for attempt in range(3):
        with urllib.request.urlopen(f"https://itunes.apple.com/lookup?id={APP_STORE_ID}", timeout=20) as reply:
            results = json.load(reply).get("results", [])
        if results:
            break
        time.sleep(5 * (attempt + 1))
    else:
        error(pubspec, "the App Store did not say which version it has: run the check again")
        return
    published = results[0]["version"]
    name = tuple(int(part) for part in found.groups()[:3])
    if name <= tuple(int(part) for part in published.split(".")):
        error(pubspec, f"{'.'.join(map(str, name))} is not above {published}, which the App Store has")


def main():
    check_texts()
    check_play_pictures()
    check_appgallery()
    check_apple_pictures()
    check_version("--live" in sys.argv[1:])
    if errors:
        print(f"{len(errors)} store listing problem(s):")
        for line in errors:
            print(f"  - {line}")
        return 1
    print("The store listings are within the stores' limits.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
