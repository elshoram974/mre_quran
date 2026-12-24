"""Builds the HTML for one store image; every position is in canvas pixels."""
import html
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
ARABIC_FONT = (REPO / "assets/fonts/amiri_quran/AmiriQuran-Regular.ttf").as_uri()
LATIN_FONT = (REPO / "app_assets/brand/fonts/Marcellus-Regular.ttf").as_uri()
ICON = (REPO / "app_assets/icon/mushafi-icon-rounded-1024.png").as_uri()
RTL_LOCALES = ("ar",)

# (bezel as share of device width, outer corner share, camera cut-out).
# The Android corner is tight: the captures put the clock near the corner.
FRAMES = {
    "iphone": (0.032, 0.150, "island"),
    "duo": (0.022, 0.060, None),
    "ipad": (0.030, 0.055, None),
    "android": (0.026, 0.085, "hole"),
    "android_tablet": (0.028, 0.050, None),
}
# Side buttons as (on the right, top share, length share) of the device height.
BUTTONS = {
    "iphone": ((False, .18, .04), (False, .25, .075), (False, .34, .075), (True, .27, .115)),
    "duo": ((True, .16, .09), (True, .28, .09)),
    "ipad": ((True, .06, .05), (True, .12, .05)),
    "android": ((True, .20, .09), (True, .32, .055)),
    "android_tablet": ((True, .07, .08), (True, .17, .05)),
}
RIM = "#8a7440"
# Where the lowest device ends, as a share of the canvas height.
BOTTOM = .97

# The colours of the app's green Mushaf cover (lib/core/theme/app_palette.dart):
# leather, deep leather and gold foil, with the paper's cream for the titles.
CSS = """
@font-face {{ font-family: Arabic; src: url('{arabic}'); }}
@font-face {{ font-family: Latin; src: url('{latin}'); }}
* {{ margin: 0; padding: 0; box-sizing: border-box; font-synthesis: none; }}
html, body {{ background: #0A2E21; }}
/* Pinned left: Chrome's window is never narrower than 500px, so RTL would shift it. */
#canvas {{ position: absolute; left: 0; top: 0; overflow: hidden; width: {w}px; height: {h}px;
  background: radial-gradient(circle at 85% 5%, rgba(229,196,114,.20), transparent 45%),
              radial-gradient(circle at 5% 95%, rgba(229,196,114,.10), transparent 40%),
              linear-gradient(150deg, #14503A, #0A2E21);
  font-family: {family}; color: #F6F1E7; }}
.box {{ position: absolute; display: flex; flex-direction: column; justify-content: center; }}
.title {{ font-weight: 400; line-height: {leading}; text-wrap: balance; }}
.sub {{ line-height: {leading}; margin-top: {gap}em; color: #E5C472; text-wrap: balance; }}
.device {{ position: absolute; background: #0b0d10;
  box-shadow: 0 0 0 {rim}px {rim_color}, 0 {shadow}px {blur}px rgba(0,0,0,.45),
              inset 0 0 0 {rim}px rgba(255,255,255,.12); }}
.button {{ position: absolute; background: {rim_color}; border-radius: {rim}px; }}
.device img {{ position: absolute; display: block; }}
.island {{ position: absolute; background: #000; border-radius: 999px; }}
"""

# Shrinks a caption until it fits its box; a title that wraps by a word or two is
# first shrunk onto one line.
FIT = """
document.fonts.ready.then(() => {
  for (const title of document.querySelectorAll('.title')) {
    const size = parseFloat(title.style.fontSize);
    const lines = () => Math.round(title.offsetHeight / parseFloat(getComputedStyle(title).lineHeight));
    for (let i = 0; i < 5 && lines() > 1; i++) {
      title.style.fontSize = parseFloat(title.style.fontSize) * .95 + 'px';
    }
    if (lines() > 1) title.style.fontSize = size + 'px';
  }
  for (const box of document.querySelectorAll('.box')) {
    const parts = [...box.querySelectorAll('.fit')];
    for (let i = 0; i < 40 && (box.scrollHeight > box.clientHeight + 1
         || box.scrollWidth > box.clientWidth + 1); i++) {
      for (const p of parts) p.style.fontSize = parseFloat(p.style.fontSize) * .95 + 'px';
    }
  }
});
"""


def device(shot, frame, x, y, width):
    """A screenshot in a drawn frame `width` px wide."""
    bezel_share, corner_share, cutout = FRAMES[frame]
    bezel = width * bezel_share
    screen_w = width - 2 * bezel
    screen_h = screen_w / shot.aspect
    corner = width * corner_share
    inner = max(corner - bezel, 0)
    height = screen_h + 2 * bezel
    parts = [_buttons(frame, x, y, width, height),
             f'<div class="device" style="left:{x}px;top:{y}px;width:{width}px;'
             f'height:{height}px;border-radius:{corner}px">',
             f'<img src="{shot.uri}" style="left:{bezel}px;top:{bezel}px;width:{screen_w}px;'
             f'height:{screen_h}px;border-radius:{inner}px">']
    if cutout:
        parts.append(_cutout(cutout, width, bezel, screen_w))
    return "".join(parts) + "</div>"


def _cutout(kind, width, bezel, screen_w):
    """The black camera shape at the top of the screen."""
    cut_w = screen_w * (0.31 if kind == "island" else 0.040)
    cut_h = cut_w * 0.29 if kind == "island" else cut_w
    top = bezel + screen_w * (0.028 if kind == "island" else 0.014)
    return (f'<div class="island" style="left:{(width - cut_w) / 2}px;'
            f'top:{top}px;width:{cut_w}px;height:{cut_h}px"></div>')


def _buttons(frame, x, y, width, height):
    """Drawn under the device, so only their outer edge shows."""
    thickness = width * .012
    return "".join(
        f'<div class="button" style="left:{x + width - thickness / 2 if right else x - thickness / 2}px;'
        f'top:{y + height * top}px;width:{thickness}px;height:{height * length}px"></div>'
        for right, top, length in BUTTONS.get(frame, ()))


def device_height(shot, frame, width):
    bezel = width * FRAMES[frame][0]
    return (width - 2 * bezel) / shot.aspect + 2 * bezel


def fitted(shot, frame, x, y, width, bottom):
    """`device`, narrowed about its centre so it ends by `bottom`."""
    narrowed = width * min(1.0, (bottom - y) / device_height(shot, frame, width))
    return device(shot, frame, x + (width - narrowed) / 2, y, narrowed)


def caption(box, title, subtitle, title_px, align, icon_px=0):
    x, y, w, h = box
    icon = ""
    if icon_px:
        icon = (f'<img src="{ICON}" style="width:{icon_px}px;height:{icon_px}px;'
                f'margin-bottom:{icon_px * .15}px;'
                f'align-self:{"center" if align == "center" else "flex-start"}">')
    sub = (f'<div class="sub fit" style="font-size:{title_px * .5}px">'
           f'{html.escape(subtitle)}</div>')
    return (f'<div class="box" style="left:{x}px;top:{y}px;width:{w}px;height:{h}px;text-align:{align}">'
            f'{icon}<div class="title fit" style="font-size:{title_px}px">{html.escape(title)}</div>{sub}</div>')


def document(size, locale, body):
    w, h = size
    rtl = locale.startswith(RTL_LOCALES)
    css = CSS.format(arabic=ARABIC_FONT, latin=LATIN_FONT, w=w, h=h,
                     family="Arabic" if rtl else "Latin", leading=1.65 if rtl else 1.3, gap=.3 if rtl else 0,
                     shadow=round(w * .012), blur=round(w * .025),
                     rim=max(2, round(min(w, h) * .0028)), rim_color=RIM)
    return (f'<!doctype html><html lang="{locale}" dir="{"rtl" if rtl else "ltr"}">'
            f'<meta charset="utf-8"><style>{css}</style>'
            f'<body><div id="canvas">{body}</div><script>{FIT}</script>')


def screenshot_page(target, locale, shots, title, subtitle):
    """One screen centred, or two or three related ones staggered."""
    w, h = target.size
    margin = w * .07
    # Amiri Quran sets small for its size.
    title_px = min(w, h) * (.092 if locale.startswith(RTL_LOCALES) else .08)
    text = caption((margin, h * .01, w - 2 * margin, h * .22), title, subtitle, title_px, "center")
    layout = {1: _single, 2: _pair, 3: _trio}[len(shots)]
    return document(target.size, locale, text + layout(target, locale, *shots))


def _single(target, locale, shot):
    w, h = target.size
    width = w * .86
    return fitted(shot, target.frame, (w - width) / 2, h * .235, width, h * BOTTOM)


def _pair(target, locale, first, second):
    """`first` sits higher on the reading-start side, `second` overlaps it lower down."""
    w, h = target.size
    width, margin = w * .58, w * .03
    start, end = margin, w - margin - width
    if locale.startswith(RTL_LOCALES):
        start, end = end, start
    return (fitted(first, target.frame, start, h * .245, width, h * BOTTOM)
            + fitted(second, target.frame, end, h * .39, width, h * BOTTOM))


def _trio(target, locale, front, start_side, end_side):
    """`front` sits low in the middle, over the two raised on either side."""
    w, h = target.size
    side, margin = w * .46, w * .02
    start, end = margin, w - margin - side
    if locale.startswith(RTL_LOCALES):
        start, end = end, start
    width = w * .54
    return (fitted(start_side, target.frame, start, h * .25, side, h * BOTTOM)
            + fitted(end_side, target.frame, end, h * .25, side, h * BOTTOM)
            + fitted(front, target.frame, (w - width) / 2, h * .41, width, h * BOTTOM))


def art_page(art, locale, shots, title, subtitle):
    """A safe area in the middle gets the headline between devices; a full one,
    text beside devices."""
    centred = art.safe[2] / art.size[0] < 0.7
    layout = _hero if centred else _banner
    return document(art.size, locale, layout(art, locale, shots, title, subtitle))


def _star(cx, cy, size, stroke):
    """The icon's eight-point star, faint, behind the headline."""
    return "".join(
        f'<div style="position:absolute;left:{cx - size / 2}px;top:{cy - size / 2}px;width:{size}px;'
        f'height:{size}px;border:{stroke}px solid rgba(229,196,114,.13);border-radius:{size * .03}px;'
        f'transform:rotate({angle}deg)"></div>'
        for angle in (0, 45))


# (inner edge's distance from the safe area, width, centre from the canvas's
# middle) of each device of one side, as shares of the canvas width, width and
# height; the last is drawn in front.
HEADER_SIDE = ((.118, .148, .03), (.012, .170, -.01))
SEARCH_SIDE = ((.044, .140, -.23), (.044, .140, .23), (.012, .175, 0))


def _hero(art, locale, shots, title, subtitle):
    """Icon, name and line in the safe area, whole devices on both sides of it.

    Nothing that must be read leaves the safe area: the devices are the
    auxiliary art Apple may crop on a narrow screen. `shots` alternate sides,
    starting with the reading-start one."""
    canvas_w, canvas_h = art.size
    x, y, w, h = art.safe
    rtl = locale.startswith(RTL_LOCALES)
    short = canvas_h / canvas_w < 0.5
    side = HEADER_SIDE if short else SEARCH_SIDE
    parts = [_star(canvas_w / 2, y + h / 2, canvas_h * .78, canvas_w * .004)]
    # One side's shots, reading-start first; its front device takes its first.
    for start, own in ((True, shots[0::2]), (False, shots[1::2])):
        on_left = start != rtl
        ordered = own[1:] + own[:1]
        for (gap, share, drop), shot in zip(side, ordered):
            width = canvas_w * share
            left = (x - canvas_w * gap - width if on_left
                    else x + w + canvas_w * gap)
            top = (canvas_h - device_height(shot, art.frame, width)) / 2 + canvas_h * drop
            parts.append(device(shot, art.frame, left, top, width))
    # The header holds the app's name alone, the search art a longer line.
    icon = h * .28
    title_px = min(w * (.125 if short else .092), h * .33)
    sub_px = min(w * .044, h * .11)
    gap_px = h * .03
    parts.append(
        f'<div class="box" style="left:{x + w * .04}px;top:{y}px;width:{w * .92}px;height:{h}px;'
        f'text-align:center">'
        f'<img src="{ICON}" style="width:{icon}px;height:{icon}px;align-self:center;'
        f'margin-bottom:{gap_px}px;filter:drop-shadow(0 {gap_px * .6}px {gap_px}px rgba(0,0,0,.35))">'
        f'<div class="title fit" style="font-size:{title_px}px;line-height:{1.5 if rtl else 1.2}">'
        f'{html.escape(title)}</div>'
        f'<div class="sub fit" style="font-size:{sub_px}px">{html.escape(subtitle)}</div></div>')
    return "".join(parts)


def _banner(art, locale, shots, title, subtitle):
    """Headline on the reading-start side, two devices filling the other."""
    canvas_w, canvas_h = art.size
    x, y, w, h = art.safe
    rtl = locale.startswith(RTL_LOCALES)
    text_w, width = w * .52, w * .20
    text_x = x + w - text_w if rtl else x
    parts = [caption((text_x, y, text_w, h), title, subtitle, h * .15, "start", icon_px=h * .24)]
    for shot, left, top in zip(shots, (w * .56, w * .78), (h * .06, h * .24)):
        left = canvas_w - x - left - width if rtl else x + left
        parts.append(device(shot, art.frame, left, top, width))
    return "".join(parts)
