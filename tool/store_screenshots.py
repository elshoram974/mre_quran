#!/usr/bin/env python3
"""Takes the store screenshots from a running simulator or emulator.

    tool/store_screenshots.py PRESET DEVICE_ID
    tool/store_screenshots.py appgallery

PRESET is play-phone, play-7, play-10, iphone (6.3"), ipad (13"), duo-outer or
duo-inner: the screens the stores require, no others. DEVICE_ID is what
`flutter devices` lists. The inner screen of an iPhone Duo is captured only with
the simulator unfolded in Device Hub, which has no command line for it. It runs
`integration_test/store_screenshots_test.dart`, which walks the app in Arabic
and in English, captures the device's screen at each screen it announces, and
keeps each capture as taken in build/store_raw/<device>/<language>/ (not in git). Then
`tool/store_assets/render.py` frames and captions them into the folders
fastlane uploads. Each Android preset needs the emulator of its own size.

`appgallery` makes AppGallery's icon from the 512 one and renders its pictures
again.
"""

import argparse
import pathlib
import re
import subprocess
import sys
import tempfile

ROOT = pathlib.Path(__file__).resolve().parent.parent
ICONS = ROOT / "app_assets/icon"
RAW = ROOT / "build/store_raw"
RENDER = ROOT / "tool/store_assets/render.py"

# Preset: each size on an emulator of its own, never a phone resized into a
# tablet: the emulator's device profile, its screen as `wm size` reports it, and
# the raw folder. The 10" one is held as it comes, on its side.
ANDROID = {
    "play-phone": ("Medium Phone", "1080x2400", "android_phone"),
    "play-7": ("Nexus 7", "1200x1920", "android_tablet7"),
    "play-10": ("Pixel Tablet", "2560x1600", "android_tablet10"),
}
# Preset: the raw folder, and the screen to capture on a device that has two.
IOS = {
    "iphone": ("iphone", None),
    "ipad": ("ipad13", None),
    "duo-outer": ("duo_outer", "1"),
    "duo-inner": ("duo_inner", "3"),
}
# What each preset's captures are made into (tool/store_assets/specs.py).
TARGETS = {
    "play-phone": ("play_phone", "play_feature", "huawei_phone"),
    "play-7": ("play_tablet7",),
    "play-10": ("play_tablet10",),
    "iphone": ("ios_iphone", "apple_header", "apple_search"),
    "ipad": ("ios_ipad13",),
    "duo-outer": ("ios_duo_outer",),
    "duo-inner": ("ios_duo_inner",),
}
# The App Store takes ten pictures of an iPhone Duo, both screens together, so
# each screen gets these five.
DUO_SHOTS = ("mushaf", "listening", "tafsir", "prayer_times", "adhkar")
LANGUAGE = {"ar": "ar", "en": "en-US"}


def run(*command):
    subprocess.run(command, check=True, stdout=subprocess.DEVNULL)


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
    name, size, _ = ANDROID[preset]
    for setting in ("size", "density"):
        run("adb", "-s", device, "shell", "wm", setting, "reset")
    screen = subprocess.run(
        ["adb", "-s", device, "shell", "wm", "size"],
        check=True, capture_output=True, text=True).stdout
    if size not in screen:
        sys.exit(f"{preset} is taken on a {name} emulator ({size}), not this one")
    run("adb", "-s", device, "shell", "settings", "put", "global",
        "sysui_demo_allowed", "1")
    android_demo(device, "-e", "command", "enter")
    android_demo(device, "-e", "command", "clock", "-e", "hhmm", "0941")
    android_demo(device, "-e", "command", "battery", "-e", "level", "100",
                 "-e", "plugged", "false")
    android_demo(device, "-e", "command", "network", "-e", "wifi", "show",
                 "-e", "level", "4", "-e", "fully", "true")
    android_demo(device, "-e", "command", "notifications", "-e", "visible",
                 "false")


def restore(preset, device):
    if preset in IOS:
        run("xcrun", "simctl", "status_bar", device, "clear")
        return
    android_demo(device, "-e", "command", "exit")


def simulator_screenshot(device, display, png):
    screen = [f"--display={display}"] if display else []
    run("xcrun", "simctl", "io", device, "screenshot", *screen, str(png))


def is_black(png):
    """Whether a picture is plain black, as a screen that is off reads."""
    with tempfile.TemporaryDirectory() as work:
        bmp = pathlib.Path(work) / "screen.bmp"
        run("sips", "-Z", "16", "-s", "format", "bmp", str(png),
            "--out", str(bmp))
        data = bmp.read_bytes()
    start = int.from_bytes(data[10:14], "little")
    step = int.from_bytes(data[28:30], "little") // 8
    return all(max(data[at:at + 3]) < 8
               for at in range(start, len(data) - 2, step))


def screen_is_off(device, display):
    """Whether the screen is off, as a folded Duo's inner one is."""
    with tempfile.TemporaryDirectory() as work:
        png = pathlib.Path(work) / "screen.png"
        simulator_screenshot(device, display, png)
        return is_black(png)


def capture(preset, device, target):
    with tempfile.TemporaryDirectory() as work:
        png = pathlib.Path(work) / "shot.png"
        if preset in IOS:
            simulator_screenshot(device, IOS[preset][1], png)
        else:
            png.write_bytes(subprocess.run(
                ["adb", "-s", device, "exec-out", "screencap", "-p"],
                check=True, capture_output=True).stdout)
        # A Duo folded or unfolded in the middle of the run turns its screen
        # off.
        if is_black(png):
            sys.exit(f"the screen went off before {target.name}")
        run("sips", "-s", "format", "jpeg", "-s", "formatOptions", "90",
            str(png), "--out", str(target))


def render(*targets):
    subprocess.run([sys.executable, str(RENDER), "--targets", *targets],
                   check=True)


def appgallery():
    """AppGallery's icon, and its pictures from the Android phone captures."""
    run("sips", "-z", "216", "216", str(ICONS / "icon-512.png"),
        "--out", str(ICONS / "icon-216.png"))
    render("huawei_phone")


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
    raw, display = (IOS[preset] if preset in IOS
                    else (ANDROID[preset][2], None))
    if display and screen_is_off(device, display):
        sys.exit("that screen is off: fold or unfold the simulator in Device Hub")

    for language in LANGUAGE.values():
        (RAW / raw / language).mkdir(parents=True, exist_ok=True)

    taken = {language: 0 for language in LANGUAGE}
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
            target = RAW / raw / LANGUAGE[language] / f"{name}.jpg"
            capture(preset, device, target)
            print(f"captured {target.relative_to(ROOT)}", flush=True)
        if test.wait() != 0 or 0 in taken.values():
            sys.exit(f"the run failed; captured {taken}")
    finally:
        restore(preset, device)
    render(*TARGETS[preset])


if __name__ == "__main__":
    main()
