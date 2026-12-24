"""Puts rendered images in app_assets and the folders fastlane uploads from.
Used by render.py."""
import shutil

import page
import specs

APPLE = page.REPO / "ios/fastlane/screenshots"
PLAY = page.REPO / "android/fastlane/metadata/android"
HUAWEI = page.REPO / "android/fastlane/metadata/huawei"
STORE = page.REPO / "app_assets/store"
MOCKUPS = page.REPO / "app_assets/screens_mockup"
APPLE_LOCALES = {"en-US": "en-US", "ar": "ar-SA"}


def destination(target, locale):
    if target.store == "apple":
        return APPLE / APPLE_LOCALES[locale]
    if target.store == "play":
        return PLAY / locale / "images" / target.folder
    return HUAWEI / locale / target.folder


def replace(images, folder, prefix):
    """Swaps the folder's `prefix` images for the new ones."""
    folder.mkdir(parents=True, exist_ok=True)
    for old in folder.glob(f"{prefix}[0-9]*"):
        if old.suffix in (".png", ".jpg", ".jpeg"):
            old.unlink()
    for image in images:
        shutil.copyfile(image, folder / f"{prefix}{image.name}")


def publish(rendered, targets, locales):
    """Every image is kept in app_assets/screens_mockup by target and language;
    what fastlane uploads is copied from there."""
    for name in targets:
        for locale in locales:
            images = sorted((rendered / name / locale).iterdir())
            if name in specs.SHOTS:
                target = specs.SHOTS[name]
                mockups = MOCKUPS / target.mockup / locale
                replace(images, mockups, "")
                replace(sorted(mockups.iterdir()), destination(target, locale), target.prefix)
            else:
                art = specs.ART[name]
                out = MOCKUPS / art.mockup / locale / f"{art.name}.png"
                out.parent.mkdir(parents=True, exist_ok=True)
                shutil.copyfile(images[0], out)
                if art.store == "play":
                    # The Android Fastfile takes the feature graphic from here.
                    shutil.copyfile(out, STORE / f"feature-graphic-{locale}.png")
    print("published to app_assets/screens_mockup and the store folders")
