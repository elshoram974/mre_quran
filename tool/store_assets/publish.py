"""Puts rendered images in the folders fastlane uploads from. Used by render.py."""
import shutil

import page
import specs

APPLE = page.REPO / "ios/fastlane/screenshots"
PLAY = page.REPO / "android/fastlane/metadata/android"
HUAWEI = page.REPO / "android/fastlane/metadata/huawei"
STORE = page.REPO / "app_assets/store"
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
    for name in targets:
        for locale in locales:
            images = sorted((rendered / name / locale).iterdir())
            if name in specs.SHOTS:
                target = specs.SHOTS[name]
                replace(images, destination(target, locale), target.prefix)
            else:
                out = STORE / f"{specs.ART[name].name}-{locale}.png"
                out.parent.mkdir(parents=True, exist_ok=True)
                shutil.copyfile(images[0], out)
    print("published to the store folders")
