#!/usr/bin/env python3
"""Takes the store screenshots from a running simulator or emulator.

    tool/store_screenshots.py PRESET DEVICE_ID

PRESET is play-phone, play-7, play-10, iphone (6.9") or ipad (13"). DEVICE_ID is
what `flutter devices` lists. It runs
`integration_test/store_screenshots_test.dart`, which walks the app in Arabic
and in English, captures the device's screen at each screen it announces, and
writes JPEGs (no transparency, which both stores require) where fastlane reads
them. An Android emulator is given the preset's screen size for the run.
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

# Preset: Android screen size and density, and the Play folder; for Apple, the
# file name's prefix, as both devices share a language's folder.
ANDROID = {
    "play-phone": ("1080x1920", "420", "phoneScreenshots"),
    "play-7": ("1080x1920", "288", "sevenInchScreenshots"),
    "play-10": ("1440x2560", "288", "tenInchScreenshots"),
}
IOS = {"iphone": "iphone_", "ipad": "ipad_"}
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


def capture(preset, device, target):
    with tempfile.TemporaryDirectory() as work:
        png = pathlib.Path(work) / "shot.png"
        if preset in IOS:
            run("xcrun", "simctl", "io", device, "screenshot", str(png))
        else:
            png.write_bytes(subprocess.run(
                ["adb", "-s", device, "exec-out", "screencap", "-p"],
                check=True, capture_output=True).stdout)
        run("sips", "-s", "format", "jpeg", "-s", "formatOptions", "90",
            str(png), "--out", str(target))


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("preset", choices=[*ANDROID, *IOS])
    parser.add_argument("device")
    arguments = parser.parse_args()
    preset, device = arguments.preset, arguments.device
    prefix = IOS.get(preset, "")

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
            taken[language] += 1
            target = (folder_of(preset, language)
                      / f"{prefix}{taken[language]:02d}_{name}.jpg")
            capture(preset, device, target)
            print(f"captured {target.relative_to(ROOT)}", flush=True)
        if test.wait() != 0 or 0 in taken.values():
            sys.exit(f"the run failed; captured {taken}")
    finally:
        restore(preset, device)


if __name__ == "__main__":
    main()
