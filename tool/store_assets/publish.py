"""Puts rendered images in app_assets/screens_mockup, the one place every
store picture is kept; fastlane uploads from there. Used by render.py."""
import shutil

import page
import specs

MOCKUPS = page.REPO / "app_assets/screens_mockup"


def replace(images, folder):
    """Swaps the folder's images for the new ones."""
    folder.mkdir(parents=True, exist_ok=True)
    for old in folder.glob("[0-9]*"):
        if old.suffix in (".png", ".jpg", ".jpeg"):
            old.unlink()
    for image in images:
        shutil.copyfile(image, folder / image.name)


def publish(rendered, targets, locales):
    """Each image goes under its target and language."""
    for name in targets:
        for locale in locales:
            images = sorted((rendered / name / locale).iterdir())
            if name in specs.SHOTS:
                replace(images, MOCKUPS / specs.SHOTS[name].mockup / locale)
            else:
                art = specs.ART[name]
                out = MOCKUPS / art.mockup / locale / f"{art.name}.png"
                out.parent.mkdir(parents=True, exist_ok=True)
                shutil.copyfile(images[0], out)
    print("published to app_assets/screens_mockup")
