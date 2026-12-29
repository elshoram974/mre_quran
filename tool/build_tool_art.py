#!/usr/bin/env python3
"""Builds the app's pictures (Tools, adhkar groups, Listen), each drawn once here.

One drawing gives both the shipped picture (assets/, shaded, compiled to
.vec so a phone parses no SVG) and its Dart
stand-in (lib/core/fallback_assets/, shaded the same way), so a phone patched without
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
        stroke("M 18 51 L 13 58", "slate", 4.5),
        stroke("M 46 51 L 51 58", "slate", 4.5),
        path(bell, GOLD),
        path(mirror(bell), GOLD),
        stroke("M 32 15 L 32 10", "slate", 3.5),
        rect(26, 5, 12, 5, 2.5, "slate"),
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


def video():
    # A screen playing, under a clapper's striped arm.
    return [
        rect(6, 22, 52, 36, 7, INDIGO),
        rect(10, 26, 44, 28, 4, PAPER),
        path("M 26 31 L 43 40 L 26 49 Z", CORAL),
        path("M 6 20 L 55 6 L 57.5 14 L 8.5 28 Z", ("slate", "slate")),
        path("M 15 17.4 L 22 15.4 L 22.5 24 L 15.5 26 Z", PAPER),
        path("M 30 13.1 L 37 11.1 L 37.5 19.7 L 30.5 21.7 Z", PAPER),
        path("M 45 8.9 L 52 6.9 L 52.5 15.5 L 45.5 17.5 Z", PAPER),
        circle(9.5, 24, 2.4, GOLD),
        path(star(52, 53, 8, 3.2, 4), GOLD),
    ]


def mushaf():
    # A printed page with the ayah being recited lit, and a play badge.
    return [
        rect(10, 4, 40, 54, 7, TEAL),
        rect(14, 8, 32, 46, 4, PAPER),
        rect(17, 24, 26, 10, 3, GOLD),
        stroke("M 20 16 L 40 16", "sand", 2.4),
        stroke("M 20 29 L 40 29", "wood", 2.4),
        stroke("M 20 40 L 40 40", "sand", 2.4),
        stroke("M 20 47 L 32 47", "sand", 2.4),
        circle(48, 48, 11, CORAL),
        path("M 45 42.5 L 54 48 L 45 53.5 Z", PAPER),
    ]


def adhkar_sunrise():
    shapes = [circle(32, 40, 15, GOLD)]
    for angle in (180, 225, 270, 315, 360):
        a = math.radians(angle)
        shapes.append(
            stroke(
                f"M {32 + 20 * math.cos(a):.1f} {40 + 20 * math.sin(a):.1f} "
                f"L {32 + 27 * math.cos(a):.1f} {40 + 27 * math.sin(a):.1f}",
                "gold",
                3.5,
            )
        )
    return shapes + [
        rect(5, 41, 54, 7, 3.5, TEAL),
        rect(14, 51, 36, 5, 2.5, TEAL),
    ]


def adhkar_sunset():
    return [
        circle(32, 37, 17, CORAL),
        path("M 4 40 C 16 33 26 45 38 39 C 46 35 54 38 60 41 C 52 58 14 58 4 40 Z", INDIGO),
        stroke("M 18 48 C 26 45 34 50 46 46", "indigoLight", 2.4),
        path(star(52, 14, 5, 2, 4), GOLD),
        path(star(13, 18, 3.5, 1.4, 4), GOLD),
    ]


def moon_shape(dx, dy):
    values = [(30, 8), (14, 12), (10, 34), (22, 46), (33, 56), (50, 52), (55, 42), (39, 47), (23, 30), (30, 8)]
    p = [f"{x + dx:g} {y + dy:g}" for x, y in values]
    return f"M {p[0]} C {p[1]} {p[2]} {p[3]} C {p[4]} {p[5]} {p[6]} C {p[7]} {p[8]} {p[9]} Z"


def adhkar_sleep():
    return [
        path(moon_shape(-2, 2), INDIGO),
        path(star(46, 16, 8, 3.2, 4), GOLD),
        path(star(55, 31, 4.5, 1.8, 4), GOLD),
        path(star(36, 9, 3.5, 1.4, 4), GOLD),
    ]


def adhkar_wake():
    bell = "M 14 24 C 13 16 20 11 27 14 Z"
    return [
        path(bell, GOLD),
        path(mirror(bell), GOLD),
        circle(32, 35, 20, TEAL),
        circle(32, 35, 15, PAPER),
        stroke("M 32 25 L 32 35 L 39 39", "ink", 3.5),
        stroke("M 20 52 L 15 58", "slate", 4),
        stroke("M 44 52 L 49 58", "slate", 4),
        stroke("M 6 14 L 11 18", "gold", 3),
        stroke("M 58 14 L 53 18", "gold", 3),
    ]


def adhkar_prayer():
    return [
        rect(6, 52, 52, 4, 2, TEAL),
        rect(8, 24, 7, 29, 1, PAPER),
        rect(49, 24, 7, 29, 1, PAPER),
        path("M 7 25 L 11.5 13 L 16 25 Z", GOLD),
        path("M 48 25 L 52.5 13 L 57 25 Z", GOLD),
        rect(17, 36, 30, 17, 1, PAPER),
        path("M 18 37 C 18 26 27 26 32 18 C 37 26 46 26 46 37 Z", TEAL),
        stroke("M 32 18 L 32 12", "gold", 2),
        circle(32, 11, 2.2, GOLD),
        path("M 27 53 L 27 46 C 27 40 37 40 37 46 L 37 53 Z", TEAL),
    ]


def adhkar_home():
    return [
        rect(13, 28, 38, 28, 3, PAPER),
        rect(41, 11, 7, 14, 1.5, "wood"),
        path("M 4 32 L 32 7 L 60 32 L 55 37 L 32 17 L 9 37 Z", CORAL),
        path("M 26 56 L 26 43 C 26 36 38 36 38 43 L 38 56 Z", TEAL),
        rect(17, 36, 6, 8, 1.5, GOLD),
        rect(41, 36, 6, 8, 1.5, GOLD),
    ]


def adhkar_worry():
    heart = (
        "M 32 56 C 14 44 6 34 6 23 C 6 15 12 9 20 9 C 26 9 30 12 32 17 "
        "C 34 12 38 9 44 9 C 52 9 58 15 58 23 C 58 34 50 44 32 56 Z"
    )
    # A heart in a bandage wound once across it: one slanted band, so nothing
    # in it can be read as a cross.
    return [
        path(heart, CORAL),
        path("M 5 30 L 56 12 L 60 24 L 11 42 Z", PAPER),
        circle(27, 28.5, 1.8, "gold"),
        circle(33, 26.5, 1.8, "gold"),
        circle(39, 24.3, 1.8, "gold"),
    ]


def adhkar_ruqya():
    # The Mushaf, closed, and what is recited from it.
    return [
        rect(9, 8, 36, 48, 5, TEAL),
        rect(14, 46, 31, 7, 1.5, PAPER),
        circle(29, 27, 11, GOLD),
        path(star(29, 27, 8, 4.5), PAPER),
        stroke("M 50 23 C 54 28 54 36 50 41", "gold", 3.5),
        stroke("M 55 17 C 62 26 62 38 55 47", "gold", 3.5),
    ]


def adhkar_janaza():
    return [
        stroke("M 32 58 L 32 36", "teal", 3.5),
        path("M 32 50 C 24 50 17 46 14 39 C 23 37 30 42 32 50 Z", TEAL),
        path("M 32 50 C 40 50 47 46 50 39 C 41 37 34 42 32 50 Z", TEAL),
        circle(32, 11, 8, INDIGO),
        circle(43, 19, 8, INDIGO),
        circle(39, 31, 8, INDIGO),
        circle(25, 31, 8, INDIGO),
        circle(21, 19, 8, INDIGO),
        circle(32, 22, 7, GOLD),
    ]


def adhkar_weather():
    cloud = (
        "M 15 41 C 7 41 4 35 6 30 C 8 25 13 24 17 25 C 18 16 25 11 33 12 "
        "C 40 13 44 18 45 23 C 53 21 60 26 59 33 C 58 39 53 41 48 41 Z"
    )
    shapes = [circle(46, 18, 10, GOLD), path(cloud, INDIGO)]
    for x in (19, 32, 45):
        shapes.append(stroke(f"M {x} 47 L {x - 4} 56", "tealLight", 3.5))
    return shapes


def adhkar_social():
    return [
        path(
            "M 6 17 C 6 11 10 7 16 7 L 34 7 C 40 7 44 11 44 17 L 44 27 C 44 33 40 37 34 37 "
            "L 20 37 L 10 45 L 12 36 C 8 35 6 32 6 27 Z",
            TEAL,
        ),
        path(
            "M 24 33 C 24 28 28 25 33 25 L 49 25 C 55 25 58 29 58 34 L 58 44 C 58 49 55 52 52 53 "
            "L 54 61 L 44 54 L 33 54 C 28 54 24 50 24 45 Z",
            CORAL,
        ),
        circle(33, 40, 2.6, "white"),
        circle(41, 40, 2.6, "white"),
        circle(49, 40, 2.6, "white"),
    ]


def adhkar_travel():
    return [
        stroke("M 6 56 C 14 54 18 50 20 46", "sand", 3),
        path(
            "M 57 7 C 60 10 58 15 54 19 L 45 28 L 51 53 L 46 56 L 35 37 L 25 46 L 26 54 "
            "L 22 57 L 17 47 L 7 42 L 10 38 L 18 39 L 27 29 L 8 18 L 11 13 L 36 19 L 45 10 "
            "C 49 6 54 4 57 7 Z",
            INDIGO,
        ),
        circle(13, 9, 3, GOLD),
    ]


def adhkar_virtue():
    return [
        path(star(27, 34, 23, 9, 4), GOLD),
        path(star(49, 14, 11, 4.4, 4), CORAL),
        path(star(50, 50, 8, 3.2, 4), TEAL),
    ]


def adhkar_generic():
    page = "M 8 19 C 17 14 26 16 31 21 L 31 50 C 26 46 17 45 8 48 Z"
    shapes = [
        path(
            "M 4 21 C 16 14 26 17 32 22 C 38 17 48 14 60 21 L 60 53 "
            "C 48 48 38 50 32 56 C 26 50 16 48 4 53 Z",
            TEAL,
        ),
        path(page, PAPER),
        path(mirror(page), PAPER),
    ]
    for y in (27, 34, 41):
        line = f"M 13 {y - 1} C 18 {y - 2} 23 {y - 1} 26 {y + 1}"
        shapes.append(stroke(line, "sand", 2))
        shapes.append(stroke(mirror(line), "sand", 2))
    return shapes


def listen_car():
    return [
        rect(10, 44, 10, 13, 3, "ink"),
        rect(44, 44, 10, 13, 3, "ink"),
        path("M 13 30 L 18 15 C 19 12 21 11 24 11 L 40 11 C 43 11 45 12 46 15 L 51 30 Z", CORAL),
        path("M 19 28 L 23 17 L 41 17 L 45 28 Z", PAPER),
        rect(6, 28, 52, 21, 7, CORAL),
        circle(16, 38, 4.2, GOLD),
        circle(48, 38, 4.2, GOLD),
        rect(25, 39, 14, 4, 2, "cream"),
    ]


def listen_sleep():
    return [
        path(moon_shape(-6, -2), INDIGO),
        circle(43, 43, 15, GOLD),
        circle(43, 43, 11, PAPER),
        stroke("M 43 36 L 43 43 L 48 46", "ink", 3),
        path(star(47, 12, 6, 2.4, 4), GOLD),
    ]


def listen_begin():
    return [
        circle(32, 32, 25, TEAL),
        path("M 25 19 L 47 32 L 25 45 Z", PAPER),
        rect(15, 19, 5, 26, 2, PAPER),
    ]


def listen_mulk():
    crown = "M 10 45 L 8 19 L 22 31 L 32 12 L 42 31 L 56 19 L 54 45 Z"
    return [
        path(crown, GOLD),
        rect(10, 47, 44, 8, 3, GOLD),
        circle(8, 17, 3.5, CORAL),
        circle(32, 10, 3.5, CORAL),
        circle(56, 17, 3.5, CORAL),
        circle(32, 37, 4, TEAL),
        circle(20, 40, 2.6, CRIMSON),
        circle(44, 40, 2.6, CRIMSON),
    ]


def listen_kahf():
    return [
        path("M 2 55 L 20 22 C 24 15 28 17 31 21 L 36 13 C 39 9 42 10 45 15 L 62 55 Z", WOOD),
        path("M 20 55 L 20 46 C 20 30 44 30 44 46 L 44 55 Z", "ink"),
        circle(14, 12, 6, GOLD),
        rect(2, 53, 60, 5, 2.5, TEAL),
    ]


def listen_kursi():
    shield = (
        "M 32 5 C 40 11 48 13 56 13 C 56 36 48 51 32 60 C 16 51 8 36 8 13 "
        "C 16 13 24 11 32 5 Z"
    )
    return [
        path(shield, TEAL),
        stroke(shield, "gold", 3),
        path(star(32, 31, 14, 7, 8), GOLD),
        circle(32, 31, 4, "cream"),
    ]


# Each folder's pictures: where their assets go, and the drawings. A name is
# the function's, without the folder before it.
FOLDERS = {
    "tools": [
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
        video,
        mushaf,
    ],
    "adhkar": [
        adhkar_sunrise,
        adhkar_sunset,
        adhkar_sleep,
        adhkar_wake,
        adhkar_prayer,
        adhkar_home,
        adhkar_worry,
        adhkar_ruqya,
        adhkar_janaza,
        adhkar_weather,
        adhkar_social,
        adhkar_travel,
        adhkar_virtue,
        adhkar_generic,
    ],
    "listen": [
        listen_car,
        listen_sleep,
        listen_begin,
        listen_mulk,
        listen_kahf,
        listen_kursi,
    ],
}
ASSETS = {"tools": "tools", "adhkar": "adhkar_art", "listen": "listen_art"}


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


def dart(folder, name, shapes):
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
    prefix = "" if folder == "tools" else folder.title()
    return f"""// Generated by tool/build_tool_art.py: change the drawing there.
import 'package:material_ui/material_ui.dart';

import '../art_colors.dart';
import '../fallback_art.dart';

/// Draws what `assets/{ASSETS[folder]}/{name}.vec` shows.
void paint{prefix}{name.title()}(Canvas canvas) {{
  {body}
}}
"""


def main():
    fallbacks = pathlib.Path("lib/core/fallback_assets")
    rows = []
    sources = tempfile.TemporaryDirectory()
    for folder, pictures in FOLDERS.items():
        assets = pathlib.Path("assets") / ASSETS[folder]
        assets.mkdir(parents=True, exist_ok=True)
        (fallbacks / folder).mkdir(parents=True, exist_ok=True)
        for picture in pictures:
            name = picture.__name__.removeprefix(f"{folder}_")
            shapes = picture()
            source = pathlib.Path(sources.name) / f"{folder}_{name}.svg"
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
            (fallbacks / folder / f"{name}.dart").write_text(dart(folder, name, shapes))
            rows.append(f"| `{ASSETS[folder]}/{name}.vec` | {hashlib.sha256(data).hexdigest()} |")
    colours = "\n".join(
        f"  /// {re.sub(r'([A-Z])', lambda m: ' ' + m[1].lower(), key).capitalize()}.\n"
        f"  static const Color {key} = Color(0xFF{value});\n"
        for key, value in COLOURS.items()
    )
    (fallbacks / "art_colors.dart").write_text(
        "// Generated by tool/build_tool_art.py: change the colours there.\n"
        "import 'package:material_ui/material_ui.dart';\n\n"
        "/// The colours the app's pictures are drawn in, the same in both themes:\n"
        "/// only the disc behind them changes (`AppArt`).\n"
        f"abstract final class ArtColors {{\n{colours}}}\n"
    )
    pathlib.Path("docs/ART_SOURCES.md").write_text(
        "# Pictures\n\n"
        "Drawn for this app in `tool/build_tool_art.py`, which writes them and their "
        "Dart stand-ins. No outside source; they are the app's own work, under its "
        "own terms, and need no attribution.\n\n"
        "| File (`assets/`) | SHA-256 |\n|---|---|\n" + "\n".join(rows) + "\n"
    )


if __name__ == "__main__":
    main()
