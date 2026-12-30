#!/usr/bin/env python3
"""Renders framed, captioned store images from raw screenshots. See README.md."""
import argparse
import json
import os
import re
import subprocess
import sys
import tempfile
import unicodedata
from dataclasses import dataclass
from pathlib import Path

from PIL import Image

import page
import publish
import specs

sys.path.insert(0, str(page.REPO / "tool"))
import validate_store_metadata as rules  # noqa: E402

# Elsewhere than on a Mac: the path of Chrome in the CHROME variable.
CHROME = os.environ.get("CHROME", "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome")
RAW = page.REPO / "build/store_raw"
# Headless Chrome's viewport is shorter than its window; render tall, then crop.
WINDOW_SLACK = 200
ASPECT_TOLERANCE = 0.02
# Headless Chrome now and then exits non-zero on a page it renders fine next time.
RENDER_ATTEMPTS = 3


@dataclass(frozen=True)
class Shot:
    uri: str
    aspect: float       # width / height
    path: Path          # of the capture itself


class Report:
    def __init__(self):
        self.errors, self.warnings, self.written = [], [], 0


def load_shot(path, canvas, report):
    with Image.open(path) as image:
        aspect = image.width / image.height
    if canvas and abs(aspect - canvas[0] / canvas[1]) > ASPECT_TOLERANCE:
        report.warnings.append(f"{path}: aspect {aspect:.3f} is not this device's screen")
    return Shot(path.resolve().as_uri(), aspect, path.resolve())


def banned_terms(text, store):
    """What the validator refuses in a listing is refused in a caption too."""
    patterns = rules.NOT_ON_APPLE if store == "apple" else rules.NOT_ON_ANDROID
    patterns += rules.NOT_IN_A_NAME + rules.NOT_FOR_CHILDREN + rules.NOT_AN_AI
    found = [p for p in patterns if re.search(p, text.lower())]
    if any(unicodedata.category(c) == "So" for c in text):
        found.append("a symbol or an emoji")
    return found


def screenshot(html_text, size, out):
    width, height = size
    with tempfile.TemporaryDirectory() as tmp:
        source, raw = Path(tmp, "page.html"), Path(tmp, "shot.png")
        source.write_text(html_text, encoding="utf-8")
        subprocess.run(
            [CHROME, "--headless", "--disable-gpu", "--hide-scrollbars", "--no-first-run",
             "--allow-file-access-from-files", "--force-device-scale-factor=1",
             f"--user-data-dir={tmp}/profile", f"--window-size={width},{height + WINDOW_SLACK}",
             "--virtual-time-budget=4000", f"--screenshot={raw}", source.as_uri()],
            check=True, capture_output=True, timeout=120)
        out.parent.mkdir(parents=True, exist_ok=True)
        with Image.open(raw) as image:
            # RGB: both stores reject an alpha channel.
            picture = image.crop((0, 0, width, height)).convert("RGB")
            if out.suffix == ".jpg":
                picture.save(out, quality=92, subsampling=0, optimize=True)
            else:
                picture.save(out, optimize=True)


def render(html_text, size, out, max_bytes, report):
    """Records a failure instead of stopping the batch."""
    for attempt in range(RENDER_ATTEMPTS):
        try:
            screenshot(html_text, size, out)
            break
        except (subprocess.SubprocessError, OSError) as failure:
            if attempt == RENDER_ATTEMPTS - 1:
                report.errors.append(f"{out}: render failed ({failure})")
                return
    report.written += 1
    if max_bytes and out.stat().st_size > max_bytes:
        report.errors.append(f"{out}: {out.stat().st_size} bytes exceeds the store limit")


def checked_caption(captions, locale, screen, store, report):
    entry = captions.get(locale, {}).get(screen)
    if not entry:
        report.errors.append(f"no caption for {locale}/{screen}")
        return None
    bad = banned_terms(" ".join(entry), store)
    if bad:
        report.errors.append(f"caption {locale}/{screen} has banned terms {bad}")
        return None
    return entry


def find_raw(device, locale, screen, report):
    path = RAW / device / locale / f"{screen}.jpg"
    if path.exists():
        return path
    report.errors.append(f"missing raw screenshot {path.relative_to(page.REPO)}")
    return None


def render_shots(name, entries, manifest, locales, out, report):
    target = specs.SHOTS[name]
    low, high = target.count
    if not low <= len(entries) <= high:
        report.errors.append(f"{name}: {len(entries)} images, the store takes {low}-{high}")
        return
    for locale in locales:
        for order, entry in enumerate(entries, start=1):
            # An entry is a screen, or a group of related screens sharing one image.
            screens = manifest["groups"].get(entry, [entry])
            text = checked_caption(manifest["captions"], locale, entry, target.store, report)
            paths = [find_raw(target.raw, locale, screen, report) for screen in screens]
            if text and all(paths):
                # A single Apple screen must be a capture of that very device.
                canvas = target.size if target.store == "apple" and len(paths) == 1 else None
                shots = [load_shot(path, canvas, report) for path in paths]
                render(page.screenshot_page(target, locale, shots, *text), target.size,
                       out / name / locale / f"{order:02d}_{entry}.jpg",
                       target.max_bytes, report)


def render_art(name, screens, manifest, locales, out, report):
    art = specs.ART[name]
    for locale in locales:
        text = checked_caption(manifest["art_captions"], locale, name, art.store, report)
        paths = [find_raw(art.raw, locale, screen, report) for screen in screens]
        if text and all(paths):
            shots = [load_shot(path, None, report) for path in paths]
            render(page.art_page(art, locale, shots, *text), art.size,
                   out / name / locale / f"{name}.png", 0, report)


def parse_args():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--targets", nargs="*", help="default: everything in the manifest")
    parser.add_argument("--preview", type=Path,
                        help="render here and leave the store folders alone")
    parser.add_argument("--locales", nargs="*", help="with --preview only")
    args = parser.parse_args()
    if args.locales and not args.preview:
        parser.error("--locales needs --preview: the stores get both languages")
    return args


def main():
    args = parse_args()
    manifest = json.loads(Path(__file__).with_name("manifest.json").read_text(encoding="utf-8"))
    report = Report()
    unknown = set(args.targets or []) - set(specs.SHOTS) - set(specs.ART)
    if unknown:
        report.errors.append(f"unknown targets: {sorted(unknown)}")
    targets = [name for name in [*specs.SHOTS, *specs.ART]
               if not args.targets or name in args.targets]
    with tempfile.TemporaryDirectory() as tmp:
        out = args.preview or Path(tmp)
        for name in targets:
            run, table = ((render_shots, manifest["screenshots"]) if name in specs.SHOTS
                          else (render_art, manifest["art"]))
            run(name, table[name], manifest, args.locales or manifest["locales"], out, report)
            print(f"rendered {name}", flush=True)
        for line in report.warnings:
            print("warning:", line)
        for line in report.errors:
            print("error:", line)
        print(f"{report.written} images rendered")
        if report.errors:
            return 1
        if not args.preview:
            publish.publish(out, targets, manifest["locales"])
    return 0


if __name__ == "__main__":
    sys.exit(main())
