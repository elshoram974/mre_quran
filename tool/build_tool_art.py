#!/usr/bin/env python3
"""Builds the pictures of the Tools tab, each drawn once here.

One drawing gives both the shipped picture (assets/tools/, shaded, compiled to
.vec so a phone parses no SVG) and its Dart
stand-in (lib/core/fallback_assets/tools/, shaded the same way), so a phone patched without
the asset shows the same picture. Run from the repository's root, then
`dart format lib`.
"""

import hashlib
import math
import pathlib
import re
import subprocess
import tempfile

# Drawn on a square of 64 units; the widget paints the disc behind.
COLOURS = {
    "ink": "2B2A36",
    "slate": "6B6F86",
    "white": "FFFFFF",
    "cream": "FFF3D6",
    "sand": "E9D3A3",
    "gold": "E09A1F",
    "goldLight": "F8C650",
    "teal": "167A63",
    "tealLight": "35B393",
    "coral": "D9533B",
    "coralLight": "F27E5B",
    "indigo": "3F4AA0",
    "indigoLight": "6E7BD1",
    "crimson": "9E2F45",
    "crimsonLight": "C4475C",
    "skin": "F2BC93",
    "skinDark": "C9845A",
    "wood": "8B5A2B",
    "woodLight": "BE8447",
    # The disc behind a picture, painted by the widget: one for each heading,
    # in the light theme and the dark.
    "discPrayer": "DFF0E8",
    "discPrayerDark": "8FBFAF",
    "discDhikr": "FBEDC6",
    "discDhikrDark": "C9B583",
    "discLearning": "E6E8F8",
    "discLearningDark": "A9AFD3",
}
# The first colour of a pair is the light one, at the top.
GOLD = ("goldLight", "gold")
TEAL = ("tealLight", "teal")
CORAL = ("coralLight", "coral")
INDIGO = ("indigoLight", "indigo")
CRIMSON = ("crimsonLight", "crimson")
SKIN = ("skin", "skinDark")
WOOD = ("woodLight", "wood")
PAPER = ("white", "cream")


def path(d, fill):
    return ("path", d, fill)


def stroke(d, colour, width):
    return ("stroke", d, colour, width)


def circle(x, y, r, fill):
    return ("circle", x, y, r, fill)


def rect(x, y, w, h, r, fill):
    return ("rect", x, y, w, h, r, fill)


def mirror(d):
    """The path [d] seen from the other side."""
    out, index = [], 0
    for token in d.split():
        if token.isalpha():
            out.append(token)
            index = 0
            continue
        value = float(token)
        out.append(f"{64 - value if index % 2 == 0 else value:g}")
        index += 1
    return " ".join(out)


def star(x, y, outer, inner, points=8):
    parts = []
    for i in range(points * 2):
        r = outer if i % 2 == 0 else inner
        a = -math.pi / 2 + i * math.pi / points
        parts.append(
            f"{'M' if i == 0 else 'L'} {x + r * math.cos(a):.1f} {y + r * math.sin(a):.1f}"
        )
    return " ".join(parts) + " Z"


def mosques():
    return [
        rect(5, 52, 50, 4, 2, TEAL),
        rect(9, 26, 7, 27, 1, PAPER),
        path("M 8 27 L 12.5 16 L 17 27 Z", GOLD),
        rect(7.5, 34, 10, 3, 1.5, GOLD),
        rect(16, 36, 30, 17, 1, PAPER),
        path("M 17 37 C 17 27 25 26 31 19 C 37 26 45 27 45 37 Z", TEAL),
        stroke("M 31 19 L 31 14", "gold", 2),
        circle(31, 13, 2.2, GOLD),
        path("M 26 53 L 26 46 C 26 41 36 41 36 46 L 36 53 Z", TEAL),
        circle(21, 44, 2.2, "teal"),
        circle(41, 44, 2.2, "teal"),
        path(
            "M 49 33 C 42 25 39 21 39 16 C 39 10 43 6 49 6 C 55 6 59 10 59 16 "
            "C 59 21 56 25 49 33 Z",
            CORAL,
        ),
        circle(49, 16, 4, "white"),
    ]


def qibla():
    return [
        circle(32, 37, 23, GOLD),
        circle(32, 37, 18.5, PAPER),
        circle(18.5, 37, 1.4, "gold"),
        circle(45.5, 37, 1.4, "gold"),
        circle(32, 50.5, 1.4, "gold"),
        path("M 32 22 L 38.5 37 L 25.5 37 Z", CORAL),
        path("M 32 50 L 38.5 37 L 25.5 37 Z", ("slate", "slate")),
        circle(32, 37, 3, "ink"),
        rect(21, 3, 22, 18, 2.5, "ink"),
        rect(21, 7.5, 22, 3.5, 0, GOLD),
        rect(34, 13, 5, 8, 0.5, GOLD),
    ]


def alarms():
    bell = "M 8 24 C 6 14 16 6 25 11 Z"
    return [
        stroke("M 18 51 L 13 58", "ink", 4.5),
        stroke("M 46 51 L 51 58", "ink", 4.5),
        path(bell, GOLD),
        path(mirror(bell), GOLD),
        stroke("M 32 15 L 32 10", "ink", 3.5),
        rect(26, 5, 12, 5, 2.5, "ink"),
        circle(32, 36, 22, CORAL),
        circle(32, 36, 16.5, PAPER),
        stroke("M 32 25 L 32 36 L 40 41", "ink", 3.5),
        circle(32, 36, 2.8, "coral"),
    ]


def calendar():
    shapes = [
        rect(7, 12, 50, 46, 9, PAPER),
        path(
            "M 7 28 L 7 21 C 7 16 11 12 16 12 L 48 12 C 53 12 57 16 57 21 L 57 28 Z",
            TEAL,
        ),
        rect(17, 5, 6, 14, 3, GOLD),
        rect(41, 5, 6, 14, 3, GOLD),
    ]
    for row, y in enumerate((34, 45)):
        for column, x in enumerate((14, 28, 42)):
            today = row == 1 and column == 1
            shapes.append(rect(x, y, 8, 8, 2.5, CORAL if today else "sand"))
    return shapes


def prayer():
    shapes = [
        rect(14, 7, 36, 50, 4, CRIMSON),
        rect(18, 11, 28, 42, 3, "gold"),
        rect(20, 13, 24, 38, 2, CRIMSON),
        path("M 22 48 L 22 30 C 22 23 28 22 32 16 C 36 22 42 23 42 30 L 42 48 Z", PAPER),
        stroke("M 32 22 L 32 29", "gold", 1.5),
        path("M 28 36 C 28 28 36 28 36 36 L 33.5 40 L 30.5 40 Z", GOLD),
    ]
    for x in range(17, 49, 6):
        shapes.append(stroke(f"M {x} 3 L {x} 7", "gold", 2.2))
        shapes.append(stroke(f"M {x} 57 L {x} 61", "gold", 2.2))
    return shapes


def adhkar():
    shapes = [circle(24, 39, 13, GOLD)]
    for angle in (180, 217, 254, 291):
        a = math.radians(angle)
        shapes.append(
            stroke(
                f"M {24 + 17 * math.cos(a):.1f} {39 + 17 * math.sin(a):.1f} "
                f"L {24 + 22 * math.cos(a):.1f} {39 + 22 * math.sin(a):.1f}",
                "gold",
                3,
            )
        )
    return shapes + [
        path(
            "M 4 43 C 16 35 28 46 40 41 C 48 37 55 39 60 43 C 54 57 14 58 4 43 Z",
            TEAL,
        ),
        stroke("M 16 49 C 24 46 34 52 46 47", "tealLight", 2.2),
        path(
            "M 47 5 C 37 7 34 20 42 26 C 49 31 58 28 60 21 C 51 24 43 15 47 5 Z",
            INDIGO,
        ),
        path(star(55, 9, 4.5, 1.8, 4), GOLD),
    ]


def duas():
    # One open palm, its thumb outward; the other is its mirror.
    hand = [
        ("M 14 34 L 14 19 C 14 16 18.5 16 18.5 19 L 18.5 34 Z", SKIN),
        ("M 18.5 33 L 18.5 14 C 18.5 11 23 11 23 14 L 23 33 Z", SKIN),
        ("M 23 33 L 23 15.5 C 23 12.5 27.5 12.5 27.5 15.5 L 27.5 33 Z", SKIN),
        ("M 27 34 L 27 22 C 27 19 31 19 31 22 L 31 34 Z", SKIN),
        (
            "M 14 30 L 31 30 L 31 40 C 31 47 27 51 22 51 C 17 51 14 46 13 41 "
            "L 5 30 C 3 26 7 24 9 27 L 14 33 Z",
            SKIN,
        ),
    ]
    shapes = []
    for side in (lambda d: d, mirror):
        shapes += [path(side(d), fill) for d, fill in hand]
        for x in (18.5, 23, 27):
            shapes.append(stroke(side(f"M {x} 19 L {x} 31"), "skinDark", 1.1))
        shapes.append(stroke(side("M 17 39 C 20 36 26 36 28 40"), "skinDark", 1.2))
        shapes.append(path(side("M 14 50 L 30 50 L 30 60 L 11 60 Z"), TEAL))
        shapes.append(path(side("M 14 49 L 30 49 L 30 53 L 13.4 53 Z"), GOLD))
    shapes.append(path(star(32, 7, 6, 2.4, 4), GOLD))
    return shapes


def tasbih():
    shapes = [stroke("M 32 46 L 32 50", "gold", 3)]
    for i in range(14):
        a = math.pi / 2 + (i + 1) * 2 * math.pi / 15
        x, y = 32 + 20 * math.cos(a), 26 + 20 * math.sin(a)
        shapes.append(circle(round(x, 1), round(y, 1), 4.4, WOOD))
        shapes.append(circle(round(x - 1.3, 1), round(y - 1.4, 1), 1.1, "sand"))
    return shapes + [
        circle(32, 46, 5.2, GOLD),
        path("M 29 49 L 35 49 L 40 62 L 24 62 Z", TEAL),
        stroke("M 30 53 L 28 61", "tealLight", 1.3),
        stroke("M 34 53 L 36 61", "tealLight", 1.3),
        rect(28, 49, 8, 4, 1.5, GOLD),
    ]


def teaching():
    page = "M 8 25 C 17 20 26 22 31 27 L 31 52 C 26 48 17 47 8 50 Z"
    shapes = [
        path(
            "M 4 27 C 16 20 26 23 32 28 C 38 23 48 20 60 27 L 60 55 "
            "C 48 50 38 52 32 58 C 26 52 16 50 4 55 Z",
            TEAL,
        ),
        path(page, PAPER),
        path(mirror(page), PAPER),
    ]
    for y in (32, 38, 44):
        line = f"M 13 {y - 2} C 18 {y - 3} 23 {y - 2} 26 {y}"
        shapes.append(stroke(line, "sand", 2))
        shapes.append(stroke(mirror(line), "sand", 2))
    return shapes + [
        path(star(32, 12, 11, 5, 5), GOLD),
        path(star(13, 13, 4, 1.6, 4), CORAL),
        path(star(52, 15, 3.4, 1.4, 4), INDIGO),
    ]


def arbaeen():
    shapes = [rect(15, 12, 34, 40, 1, PAPER)]
    for y in (6, 50):
        shapes.append(rect(10, y, 44, 9, 4.5, GOLD))
        shapes.append(circle(10, y + 4.5, 3, "wood"))
        shapes.append(circle(54, y + 4.5, 3, "wood"))
    for y, x in ((23, 21), (30, 21), (37, 30), (44, 33)):
        shapes.append(stroke(f"M 43 {y} L {x} {y}", "wood", 2.6))
    return shapes + [
        path("M 18 42 L 16 53 L 20.5 50 L 23 54 L 25 43 Z", CRIMSON),
        circle(22, 41, 7.5, CORAL),
        path(star(22, 41, 4.6, 2.2), ("white", "white")),
    ]


def occasions():
    glass = "M 20 24 L 44 24 L 50 37 L 42 50 L 22 50 L 14 37 Z"
    return [
        circle(32, 6, 4.2, GOLD),
        circle(32, 6, 1.8, "cream"),
        path("M 18 21 C 20 13 28 13 32 9 C 36 13 44 13 46 21 Z", TEAL),
        path(glass, GOLD),
        path("M 26 24 L 38 24 L 40 37 L 36 50 L 28 50 L 24 37 Z", PAPER),
        path("M 32 29 C 38 37 37 44 32 44 C 27 44 26 37 32 29 Z", CORAL),
        stroke(glass, "wood", 2),
        stroke("M 26 24 L 24 37 L 28 50", "wood", 1.6),
        stroke("M 38 24 L 40 37 L 36 50", "wood", 1.6),
        rect(16, 19, 32, 6, 3, TEAL),
        rect(19, 49, 26, 6, 3, TEAL),
        rect(25, 55, 14, 5, 2.5, GOLD),
    ]


PICTURES = [
    mosques,
    qibla,
    alarms,
    calendar,
    prayer,
    adhkar,
    duas,
    tasbih,
    teaching,
    arbaeen,
    occasions,
]


def svg(shapes):
    gradients, body = {}, []

    def paint(fill):
        if isinstance(fill, str):
            return f"#{COLOURS[fill]}"
        top, bottom = fill
        if top == bottom:
            return f"#{COLOURS[top]}"
        gradients[f"{top}-{bottom}"] = fill
        return f"url(#{top}-{bottom})"

    for shape in shapes:
        kind = shape[0]
        if kind == "path":
            body.append(f'<path d="{shape[1]}" fill="{paint(shape[2])}"/>')
        elif kind == "stroke":
            body.append(
                f'<path d="{shape[1]}" fill="none" stroke="#{COLOURS[shape[2]]}" '
                f'stroke-width="{shape[3]:g}" stroke-linecap="round" '
                'stroke-linejoin="round"/>'
            )
        elif kind == "circle":
            _, x, y, r, fill = shape
            body.append(f'<circle cx="{x:g}" cy="{y:g}" r="{r:g}" fill="{paint(fill)}"/>')
        else:
            _, x, y, w, h, r, fill = shape
            body.append(
                f'<rect x="{x:g}" y="{y:g}" width="{w:g}" height="{h:g}" '
                f'rx="{r:g}" fill="{paint(fill)}"/>'
            )
    defs = "".join(
        f'<linearGradient id="{name}" x1="0" y1="0" x2="0.35" y2="1">'
        f'<stop offset="0" stop-color="#{COLOURS[top]}"/>'
        f'<stop offset="1" stop-color="#{COLOURS[bottom]}"/></linearGradient>'
        for name, (top, bottom) in gradients.items()
    )
    return (
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64">'
        f"<defs>{defs}</defs>{''.join(body)}</svg>\n"
    )


def dart(name, shapes):
    def shade(fill):
        # The two colours of a gradient, or None for a solid fill.
        if isinstance(fill, str) or fill[0] == fill[1]:
            return None
        return f"ArtColors.{fill[0]}, ArtColors.{fill[1]}"

    def solid(fill):
        return f"ArtColors.{fill if isinstance(fill, str) else fill[0]}"

    def paint(fill, left, top, right, bottom):
        colours = shade(fill)
        if colours is None:
            return f"artFill({solid(fill)})"
        bounds = f"const Rect.fromLTRB({left:g}, {top:g}, {right:g}, {bottom:g})"
        return f"artShade({bounds}, {colours})"

    def commands(d):
        tokens = d.split()
        out, i = ["Path()"], 0
        calls = {"M": ("moveTo", 2), "L": ("lineTo", 2), "C": ("cubicTo", 6)}
        while i < len(tokens):
            op = tokens[i]
            i += 1
            if op == "Z":
                out.append("..close()")
                continue
            method, count = calls[op]
            out.append(f"..{method}({', '.join(tokens[i:i + count])})")
            i += count
        return "".join(out)

    lines = []
    for shape in shapes:
        kind = shape[0]
        if kind == "path":
            outline, colours = commands(shape[1]), shade(shape[2])
            if colours is None:
                lines.append(f"canvas.drawPath({outline}, artFill({solid(shape[2])}));")
            else:
                lines.append(f"artShadedPath(canvas, {outline}, {colours});")
        elif kind == "stroke":
            lines.append(
                f"canvas.drawPath({commands(shape[1])}, "
                f"artLine(ArtColors.{shape[2]}, {shape[3]:g}));"
            )
        elif kind == "circle":
            _, x, y, r, fill = shape
            lines.append(
                f"canvas.drawCircle(const Offset({x:g}, {y:g}), {r:g}, "
                f"{paint(fill, x - r, y - r, x + r, y + r)});"
            )
        else:
            _, x, y, w, h, r, fill = shape
            lines.append(
                f"canvas.drawRRect(RRect.fromLTRBR({x:g}, {y:g}, {x + w:g}, {y + h:g}, "
                f"const Radius.circular({r:g})), {paint(fill, x, y, x + w, y + h)});"
            )
    body = "\n  ".join(lines)
    return f"""// Generated by tool/build_tool_art.py: change the drawing there.
import 'package:material_ui/material_ui.dart';

import '../art_colors.dart';
import '../fallback_art.dart';

/// Draws what `assets/tools/{name}.vec` shows.
void paint{name.title()}(Canvas canvas) {{
  {body}
}}
"""


def main():
    assets = pathlib.Path("assets/tools")
    fallbacks = pathlib.Path("lib/core/fallback_assets")
    assets.mkdir(parents=True, exist_ok=True)
    (fallbacks / "tools").mkdir(parents=True, exist_ok=True)
    rows = []
    sources = tempfile.TemporaryDirectory()
    for picture in PICTURES:
        name, shapes = picture.__name__, picture()
        source = pathlib.Path(sources.name) / f"{name}.svg"
        source.write_text(svg(shapes))
        compiled = assets / f"{name}.vec"
        subprocess.run(
            [
                "dart",
                "run",
                "vector_graphics_compiler",
                "-i",
                str(source),
                "-o",
                str(compiled),
                # They need a native library and save nothing on shapes this simple.
                "--no-optimize-masks",
                "--no-optimize-clips",
                "--no-optimize-overdraw",
            ],
            check=True,
        )
        data = compiled.read_bytes()
        (fallbacks / "tools" / f"{name}.dart").write_text(dart(name, shapes))
        rows.append(f"| `{name}.vec` | {hashlib.sha256(data).hexdigest()} |")
    colours = "\n".join(
        f"  /// {re.sub(r'([A-Z])', lambda m: ' ' + m[1].lower(), key).capitalize()}.\n"
        f"  static const Color {key} = Color(0xFF{value});\n"
        for key, value in COLOURS.items()
    )
    (fallbacks / "art_colors.dart").write_text(
        "// Generated by tool/build_tool_art.py: change the colours there.\n"
        "import 'package:material_ui/material_ui.dart';\n\n"
        "/// The colours the app's pictures are drawn in, the same in both themes:\n"
        "/// only the disc behind them changes.\n"
        f"abstract final class ArtColors {{\n{colours}}}\n"
    )
    pathlib.Path("docs/ART_SOURCES.md").write_text(
        "# Pictures\n\n"
        "Drawn for this app in `tool/build_tool_art.py`, which writes them and their "
        "Dart stand-ins. No outside source; they are the app's own work, under its "
        "own terms, and need no attribution.\n\n"
        "| File (`assets/tools/`) | SHA-256 |\n|---|---|\n" + "\n".join(rows) + "\n"
    )


if __name__ == "__main__":
    main()
