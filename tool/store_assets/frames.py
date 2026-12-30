"""The Apple devices of the App Store pictures: Apple's own product bezels.

They are read from ~/DeviceFrames/apple on the Mac that renders, never copied
into the repository (Apple's licence does not allow passing them on). Each
screen hole is exactly the Simulator's screenshot, so a capture goes in pixel
for pixel. Where to get them: ~/DeviceFrames/README.md."""
from hashlib import sha256
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter

CACHE = Path(__file__).resolve().parents[2] / "build/store_frames"
BEZELS = Path.home() / "DeviceFrames/apple"
DEVICES = {
    "iphone": "iphone/iPhone 18 Pro/iPhone 18 Pro - Black - Portrait.png",
    "duo_outer": "iphone-duo/iPhone Duo - Night Sky - Outer Closed Portrait.png",
    "duo_inner": "iphone-duo/iPhone Duo - Night Sky - Inner Open Landscape.png",
    "ipad": 'ipad-pro/iPad Pro (M5) 13" - Space Black - Portrait.png',
}


def device_of(frame, screen):
    """The device a capture of [screen] pixels belongs to."""
    if frame == "duo":
        return "duo_inner" if screen.width > screen.height else "duo_outer"
    return frame


def _screen_of(bezel):
    """The see-through glass of [bezel]: the clear area around its middle."""
    clear = bezel.getchannel("A").point(lambda alpha: 255 if alpha < 128 else 0)
    ImageDraw.floodfill(clear, (bezel.width // 2, bezel.height // 2), 128)
    return clear.point(lambda value: 255 if value == 128 else 0)


def _in_bezel(shot, bezel, name):
    glass = _screen_of(bezel)
    left, top, right, bottom = glass.getbbox()
    if (right - left, bottom - top) != shot.size:
        raise SystemExit(f"A {shot.width}x{shot.height} capture does not fill the screen of {name}")
    under = Image.new("RGBA", bezel.size, (0, 0, 0, 0))
    under.paste(shot, (left, top))
    # Grown by 2 px so no seam shows; the square corners stay out of sight.
    under.putalpha(ImageChops.multiply(under.getchannel("A"), glass.filter(ImageFilter.MaxFilter(5))))
    under.alpha_composite(bezel)
    return under.crop(under.getchannel("A").getbbox())


def framed(frame, path):
    """The capture at [path] in its device: a picture with nothing round it."""
    source = Path(path)
    with Image.open(source) as opened:
        shot = opened.convert("RGBA")
    device = device_of(frame, shot)
    art = BEZELS / DEVICES[device]
    if not art.exists():
        raise SystemExit(f"Apple's bezel is missing: {art} (see ~/DeviceFrames/README.md)")
    key = sha256(source.read_bytes() + art.read_bytes() + Path(__file__).read_bytes()).hexdigest()[:20]
    out = CACHE / device / f"{key}.png"
    if not out.exists():
        with Image.open(art) as opened:
            picture = _in_bezel(shot, opened.convert("RGBA"), art.name)
        out.parent.mkdir(parents=True, exist_ok=True)
        picture.save(out)
    return out
