#!/usr/bin/env python3
"""Takes the store screenshots from a running simulator or emulator.

    tool/store_screenshots.py PRESET DEVICE_ID
    tool/store_screenshots.py appgallery

PRESET is play-phone, play-7, play-10, iphone (6.9"), iphone-63 (6.3"), ipad
(13"), duo-outer or duo-inner. DEVICE_ID is what `flutter devices` lists. The
inner screen of an iPhone Duo is captured only with the simulator unfolded in
Device Hub, which has no command line for it. It runs
`integration_test/store_screenshots_test.dart`, which walks the app in Arabic
and in English, captures the device's screen at each screen it announces, and
writes JPEGs (no transparency, which both stores require) where fastlane reads
them. An Android emulator is given the preset's screen size for the run.

AppGallery's pictures are made from Google Play's: its icon from the 512 one,
and its screenshots from the first five phone ones, at the 720x1280 its table
gives for phones. play-phone remakes them; `appgallery` alone does only that.
"""

import argparse
import pathlib
import re
import subprocess
import sys
import tempfile

ROOT = pathlib.Path(__file__).resolve().parent.parent
PLAY = ROOT / "android/fastlane/metadata/android"
APPLE = ROOT / "ios/fastlane/screenshots"
APPGALLERY = ROOT / "android/fastlane/metadata/huawei"
STORE = ROOT / "app_assets/store"

# Preset: Android screen size and density, and the Play folder.
ANDROID = {
    "play-phone": ("1080x1920", "420", "phoneScreenshots"),
    "play-7": ("1080x1920", "288", "sevenInchScreenshots"),
    "play-10": ("1440x2560", "288", "tenInchScreenshots"),
}
# For Apple, the file name's prefix, as all devices share a language's folder,
# and the screen to capture on a device that has two.
IOS = {
    "iphone": ("iphone_", None),
    "iphone-63": ("iphone63_", None),
    "ipad": ("ipad_", None),
    "duo-outer": ("duo_outer_", "1"),
    "duo-inner": ("duo_inner_", "3"),
}
# The App Store takes ten pictures of an iPhone Duo, both screens together, so
# each screen gets these five.
DUO_SHOTS = ("mushaf", "listening", "tafsir", "prayer_times", "adhkar")
PLAY_LANGUAGE = {"ar": "ar", "en": "en-US"}
APPLE_LANGUAGE = {"ar": "ar-SA", "en": "en-US"}


def run(*command):
    subprocess.run(command, check=True, stdout=subprocess.DEVNULL)


def folder_of(preset, language):
    if preset in ANDROID:
        return PLAY / PLAY_LANGUAGE[language] / "images" / ANDROID[preset][2]
    return APPLE / APPLE_LANGUAGE[language]


def android_demo(device, *extras):
    run("adb", "-s", device, "shell", "am", "broadcast", "-a",
        "com.android.systemui.demo", *extras)


def prepare(preset, device):
    """A full battery, 9:41 and no notices in the status bar."""
    if preset in IOS:
        run("xcrun", "simctl", "status_bar", device, "override",
            "--time", "9:41", "--batteryState", "charged", "--batteryLevel",
            "100", "--wifiBars", "3", "--cellularBars", "4")
        return
    size, density, _ = ANDROID[preset]
    run("adb", "-s", device, "shell", "wm", "size", size)
    run("adb", "-s", device, "shell", "wm", "density", density)
    run("adb", "-s", device, "shell", "settings", "put", "global",
        "sysui_demo_allowed", "1")
    android_demo(device, "-e", "command", "enter")
    android_demo(device, "-e", "command", "clock", "-e", "hhmm", "0941")
    android_demo(device, "-e", "command", "battery", "-e", "level", "100",
                 "-e", "plugged", "false")
    android_demo(device, "-e", "command", "network", "-e", "wifi", "show",
                 "-e", "level", "4")
    android_demo(device, "-e", "command", "notifications", "-e", "visible",
                 "false")


def restore(preset, device):
    if preset in IOS:
        run("xcrun", "simctl", "status_bar", device, "clear")
        return
    android_demo(device, "-e", "command", "exit")
    run("adb", "-s", device, "shell", "wm", "size", "reset")
    run("adb", "-s", device, "shell", "wm", "density", "reset")


def simulator_screenshot(device, display, png):
    screen = [f"--display={display}"] if display else []
    run("xcrun", "simctl", "io", device, "screenshot", *screen, str(png))


def screen_is_off(device, display):
    """Whether the screen is plain black, as a folded Duo's inner one is."""
    with tempfile.TemporaryDirectory() as work:
        png = pathlib.Path(work) / "screen.png"
        bmp = pathlib.Path(work) / "screen.bmp"
        simulator_screenshot(device, display, png)
        run("sips", "-Z", "16", "-s", "format", "bmp", str(png),
            "--out", str(bmp))
        data = bmp.read_bytes()
    start = int.from_bytes(data[10:14], "little")
    step = int.from_bytes(data[28:30], "little") // 8
    return all(max(data[at:at + 3]) < 8
               for at in range(start, len(data) - 2, step))


def capture(preset, device, target):
    with tempfile.TemporaryDirectory() as work:
        png = pathlib.Path(work) / "shot.png"
        if preset in IOS:
            simulator_screenshot(device, IOS[preset][1], png)
        else:
            png.write_bytes(subprocess.run(
                ["adb", "-s", device, "exec-out", "screencap", "-p"],
                check=True, capture_output=True).stdout)
        run("sips", "-s", "format", "jpeg", "-s", "formatOptions", "90",
            str(png), "--out", str(target))


def appgallery():
    """AppGallery's icon and screenshots, from Google Play's."""
    run("sips", "-z", "216", "216", str(STORE / "icon-512.png"),
        "--out", str(STORE / "icon-216.png"))
    for language in PLAY_LANGUAGE.values():
        phone = PLAY / language / "images" / "phoneScreenshots"
        folder = APPGALLERY / language / "screenshots"
        folder.mkdir(parents=True, exist_ok=True)
        for old in folder.glob("*.jpg"):
            old.unlink()
        for source in sorted(phone.glob("[0-9]*.jpg"))[:5]:
            run("sips", "-z", "1280", "720", "-s", "format", "jpeg",
                "-s", "formatOptions", "90", str(source),
                "--out", str(folder / source.name))
            print(f"made {(folder / source.name).relative_to(ROOT)}", flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("preset", choices=[*ANDROID, *IOS, "appgallery"])
    parser.add_argument("device", nargs="?")
    arguments = parser.parse_args()
    preset, device = arguments.preset, arguments.device
    if preset == "appgallery":
        appgallery()
        return
    if not device:
        parser.error("DEVICE_ID is needed to take screenshots")
    prefix, display = IOS.get(preset, ("", None))
    if display and screen_is_off(device, display):
        sys.exit("that screen is off: fold or unfold the simulator in Device Hub")

    for language in PLAY_LANGUAGE:
        folder = folder_of(preset, language)
        folder.mkdir(parents=True, exist_ok=True)
        for old in folder.glob(f"{prefix}[0-9]*.jpg"):
            old.unlink()

    taken = {language: 0 for language in PLAY_LANGUAGE}
    prepare(preset, device)
    try:
        test = subprocess.Popen(
            ["flutter", "test", "integration_test/store_screenshots_test.dart",
             "-d", device],
            cwd=ROOT, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
            text=True)
        for line in test.stdout:
            sys.stdout.write(line)
            sys.stdout.flush()
            found = re.search(r"SHOT (ar|en) (\w+)", line)
            if not found:
                continue
            language, name = found.groups()
            if preset.startswith("duo-") and name not in DUO_SHOTS:
                continue
            taken[language] += 1
            target = (folder_of(preset, language)
                      / f"{prefix}{taken[language]:02d}_{name}.jpg")
            capture(preset, device, target)
            print(f"captured {target.relative_to(ROOT)}", flush=True)
        if test.wait() != 0 or 0 in taken.values():
            sys.exit(f"the run failed; captured {taken}")
    finally:
        restore(preset, device)
    if preset == "play-phone":
        appgallery()


if __name__ == "__main__":
    main()
