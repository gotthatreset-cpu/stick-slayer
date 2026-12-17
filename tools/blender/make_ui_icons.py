"""Model the interface's own small pictures: money, places, and what buttons do.

    blender --background --python tools/blender/make_ui_icons.py -- <outdir> [icon ...]
    python tools/blender/pack_sheet.py <outdir> assets/sprites/ui_icons.png 8

The same tiles, lamps and rules as make_icons.py, kept on a sheet of their own
because that one has exactly one tile to an upgrade. The order of ICONS at the
bottom is the order of UiIcons.ORDER in scripts/ui/ui_icons.gd.

What a button does is drawn in plain white, so that the game can tint it to
suit the button; everything else is in colour.
"""

import math
import os
import sys

import bpy  # type: ignore  # provided by Blender, not pip
from mathutils import Vector  # type: ignore

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_icons as icons  # noqa: E402
import make_scatter as base  # noqa: E402
from make_icons import (BLUE, GOLD, GREEN, IRON, PURPLE, RED, ROPE, STEEL, STONE, TILE,  # noqa: E402
                        WHITE, WOOD, bolt, drop, ring, rock, slab, star)
from make_props import PARTS, ball, block, paint, rod, sheet_of, wheel  # noqa: E402

PLAIN = "fbf7ff"
GOLD_DEEP = "d9952a"


def gem(points, middle, colour, y=-0.14, thick=0.10):
    """A flat shape with its middle pulled towards us, so every side of it
    catches the light differently. The same idea as a star."""
    count = len(points)
    front = [(x, y, z) for x, z in points] + [(middle[0], y - thick, middle[1])]
    back = [(x, y + 0.16, z) for x, z in points]
    faces = [(k, (k + 1) % count, count) for k in range(count)]
    faces += [(k, (k + 1) % count, count + 1 + (k + 1) % count, count + 1 + k)
              for k in range(count)]
    return sheet_of(front + back, faces, colour)


# --------------------------------------------------------- what he collects

def grit():
    """Gold under its old name; the same coin as gold()."""
    coin()


def stardust():
    star((0, 0.50), 0.50, "b98bff", thick=0.22, points=4, inner=0.36)
    star((0.33, 0.85), 0.16, "e6d4ff", y=-0.2, thick=0.10, points=4, inner=0.36)
    star((-0.35, 0.16), 0.13, "e6d4ff", y=-0.2, thick=0.10, points=4, inner=0.36)


def height():
    """The mountain, with snow on it and the flag at the top."""
    gem([(-0.50, 0.04), (0.02, 0.80), (0.50, 0.04)], (-0.06, 0.10), "8d7fb8", thick=0.30)
    gem([(-0.13, 0.58), (0.02, 0.80), (0.15, 0.57), (0.06, 0.63), (0.0, 0.55), (-0.06, 0.63)],
        (0.0, 0.66), WHITE, y=-0.30, thick=0.06)
    rod((0.02, -0.2, 0.76), (0.02, -0.2, 1.02), 0.028, WHITE)
    slab([(0.03, 1.02), (0.30, 0.94), (0.03, 0.86)], RED, 0.04, -0.2)


def best():
    """A cup."""
    rod((0, 0, 0.44), (0, 0, 0.92), 0.16, GOLD, 0.34, 12)
    rod((0, 0, 0.90), (0, 0, 0.96), 0.37, "ffd764", 0.37, 12)
    for s in (-1, 1):
        hoop((s * 0.32, 0.70), 0.15, 0.040, GOLD_DEEP, math.radians(90), math.radians(-90 if s > 0 else 270),
             10)
    rod((0, 0, 0.22), (0, 0, 0.46), 0.06, GOLD_DEEP, 0.10)
    rod((0, 0, 0.04), (0, 0, 0.22), 0.28, "6a4aa0", 0.20, 12)
    star((0, 0.70), 0.13, WHITE, y=-0.36, thick=0.05)


def stamina():
    """His heart, and a glint on it."""
    points = []
    for k in range(20):
        t = math.tau * k / 20
        x = 16 * math.sin(t) ** 3
        z = 13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)
        points.append((x / 34.0, 0.53 + z / 34.0))
    gem(points, (0.0, 0.56), "f0506a", thick=0.20)
    ball((-0.22, -0.28, 0.74), 0.055, WHITE, (1.3, 0.5, 0.8), 0.6)


# ------------------------------------------------------- what a button does

def bar(x, low, high, thick=0.105):
    rod((x, 0, low), (x, 0, high), thick, PLAIN, sides=10)
    ball((x, 0, low), thick, PLAIN)
    ball((x, 0, high), thick, PLAIN)


def stroke(points, thick=0.105, colour=PLAIN, y=0.0):
    for a, b in zip(points, points[1:]):
        rod((a[0], y, a[1]), (b[0], y, b[1]), thick, colour, sides=10)
    for p in points:
        # A hair off the rods' own plane: ends that coincide come out black.
        ball((p[0], y - 0.012, p[1]), thick, colour)


def hoop(at, radius, thick, colour, start=0.0, end=math.tau, steps=18):
    """A ring without the notches that short straight rods leave between them."""
    points = ring(at, radius, thick, colour, start, end, steps)
    for p in points:
        ball((p.x, -0.004, p.z), thick * 0.99, colour)
    return points


def pause():
    bar(-0.19, 0.24, 0.80, 0.125)
    bar(0.19, 0.24, 0.80, 0.125)


def play():
    gem([(-0.30, 0.10), (-0.34, 0.16), (-0.34, 0.88), (-0.30, 0.94), (0.40, 0.56), (0.40, 0.48)],
        (-0.10, 0.52), PLAIN, thick=0.12)


def close():
    stroke([(-0.28, 0.24), (0.28, 0.80)], 0.12)
    stroke([(-0.28, 0.80), (0.28, 0.24)], 0.12, y=-0.03)


def back():
    stroke([(0.14, 0.86), (-0.20, 0.52), (0.14, 0.18)], 0.12)


def settings():
    """A cog."""
    points = []
    for k in range(8):
        a = math.tau * k / 8
        for turn, r in ((-0.26, 0.33), (-0.17, 0.46), (0.17, 0.46), (0.26, 0.33)):
            points.append((math.cos(a + turn) * r, 0.52 + math.sin(a + turn) * r))
    slab(points, PLAIN, 0.20)
    wheel((0, -0.09, 0.52), 0.17, 0.10, "5a4a86", sides=16)


def saves():
    """Three books on a shelf would not read at this size. A ribboned page does."""
    slab([(-0.32, 0.04), (0.32, 0.04), (0.32, 0.80), (0.16, 0.98), (-0.32, 0.98)], PLAIN, 0.14)
    slab([(0.16, 0.98), (0.16, 0.80), (0.32, 0.80)], "b9a8e0", 0.05, -0.10)
    for z, long in ((0.64, 0.34), (0.46, 0.44), (0.28, 0.28)):
        block((-0.20 + long / 2, -0.09, z), (long, 0.04, 0.075), "8d7fb8")


def home():
    slab([(-0.48, 0.50), (0.0, 0.96), (0.48, 0.50), (0.36, 0.44), (0.0, 0.78), (-0.36, 0.44)], PLAIN, 0.22,
         -0.06)
    slab([(-0.31, 0.06), (0.31, 0.06), (0.31, 0.47), (0.0, 0.76), (-0.31, 0.47)], PLAIN, 0.12)
    block((0, -0.08, 0.21), (0.19, 0.06, 0.30), "5a4a86")


def leave():
    """The switch that turns things off."""
    hoop((0, 0.48), 0.34, 0.085, PLAIN, math.radians(125), math.radians(415), 18)
    bar(0, 0.56, 0.92, 0.085)


def upgrades():
    """Up, and then further up."""
    for z, size in ((0.22, 1.0), (0.54, 1.0)):
        stroke([(-0.32, z), (0.0, z + 0.30), (0.32, z)], 0.105)


def again():
    points = hoop((0, 0.48), 0.33, 0.095, PLAIN, math.radians(35), math.radians(325), 18)
    end = points[0]
    rod(end + Vector((-0.11, -0.02, 0.10)), end + Vector((0.12, -0.02, -0.16)), 0.21, PLAIN, 0.0, 10)


def shove():
    """An open hand, to push with."""
    icons.hand("f2b98e", 0.8, BLUE, (-0.03, 0.04), 1.04)


def erase():
    rod((0, 0, 0.06), (0, 0, 0.70), 0.25, PLAIN, 0.31, 10)
    rod((0, 0, 0.74), (0, 0, 0.82), 0.37, PLAIN, 0.34, 10)
    hoop((0, 0.82), 0.11, 0.04, PLAIN, 0.0, math.pi, 8)
    for x in (-0.12, 0.0, 0.12):
        rod((x, -0.32, 0.20), (x * 1.15, -0.34, 0.60), 0.028, "8d7fb8")


# ------------------------------------------------------ kinds of news, marks

def camp():
    gem([(-0.46, 0.06), (0.0, 0.84), (0.46, 0.06)], (-0.02, 0.28), "f07b3c", thick=0.22)
    slab([(-0.14, 0.06), (0.0, 0.52), (0.14, 0.06)], "5a2c26", 0.04, -0.36)
    stroke([(-0.05, 0.96), (0.0, 0.84)], 0.03, ROPE)
    stroke([(0.05, 0.96), (0.0, 0.84)], 0.03, ROPE)
    block((0, 0, 0.03), (1.0, 0.3, 0.06), GREEN)


def lock():
    hoop((0, 0.60), 0.21, 0.065, STEEL, 0.0, math.pi, 12)
    for s in (-1, 1):
        rod((s * 0.21, 0, 0.44), (s * 0.21, 0, 0.60), 0.065, STEEL)
    slab([(-0.33, 0.12), (-0.27, 0.06), (0.27, 0.06), (0.33, 0.12), (0.33, 0.48), (0.27, 0.54),
          (-0.27, 0.54), (-0.33, 0.48)], "b7a9dc", 0.26)
    wheel((0, -0.15, 0.34), 0.075, 0.04, "41336e", sides=12)
    block((0, -0.15, 0.24), (0.06, 0.04, 0.14), "41336e")


def done():
    stroke([(-0.34, 0.50), (-0.10, 0.24), (0.36, 0.78)], 0.125)


def flag():
    """The top."""
    gem([(-0.42, 0.04), (-0.20, 0.30), (0.26, 0.30), (0.46, 0.04)], (0.0, 0.12), STONE, thick=0.14)
    rod((-0.08, -0.05, 0.22), (-0.08, -0.05, 1.0), 0.035, WHITE)
    slab([(-0.06, 0.98), (0.44, 0.90), (0.32, 0.76), (0.44, 0.60), (-0.06, 0.60)], RED, 0.06, -0.05)


def cache():
    """A chest, with light coming out of it."""
    block((0, 0, 0.22), (0.80, 0.46, 0.36), WOOD)
    rod((-0.40, 0.02, 0.46), (0.40, 0.02, 0.46), 0.23, "a06c3c", sides=10)
    for x in (-0.30, 0.30):
        block((x, -0.02, 0.26), (0.09, 0.50, 0.42), GOLD)
        rod((x - 0.045, 0.02, 0.46), (x + 0.045, 0.02, 0.46), 0.25, GOLD, sides=10)
    block((0, -0.25, 0.40), (0.15, 0.06, 0.18), "ffd764")
    star((0.0, 0.86), 0.16, "c9a5ff", thick=0.10, points=4, inner=0.36)


def event():
    """Something about the weather."""
    for x, z, r in ((-0.22, 0.52, 0.20), (0.04, 0.64, 0.27), (0.28, 0.50, 0.18)):
        ball((x, 0, z), r, WHITE)
    rod((-0.24, 0, 0.44), (0.28, 0, 0.44), 0.13, WHITE, sides=10)
    bolt((0.02, 0.20), 0.46, "ffcf3a", -0.2)


def sound():
    slab([(-0.44, 0.36), (-0.24, 0.36), (0.04, 0.12), (0.04, 0.92), (-0.24, 0.68), (-0.44, 0.68)], PLAIN, 0.2)
    hoop((0.04, 0.52), 0.20, 0.045, PLAIN, math.radians(-48), math.radians(48), 8)
    hoop((0.04, 0.52), 0.38, 0.045, PLAIN, math.radians(-48), math.radians(48), 10)


def screen():
    slab([(-0.48, 0.30), (0.48, 0.30), (0.48, 0.92), (-0.48, 0.92)], PLAIN, 0.12)
    slab([(-0.39, 0.38), (0.39, 0.38), (0.39, 0.84), (-0.39, 0.84)], BLUE, 0.05, -0.07)
    rod((0, 0, 0.12), (0, 0, 0.32), 0.07, PLAIN)
    block((0, 0, 0.10), (0.46, 0.2, 0.08), PLAIN)


def controls():
    """A pad to play with."""
    rod((-0.26, 0, 0.50), (0.26, 0, 0.50), 0.24, PLAIN, sides=12)
    for s in (-1, 1):
        rod((s * 0.27, 0, 0.50), (s * 0.36, 0, 0.24), 0.22, PLAIN, 0.12, 12)
        ball((s * 0.27, 0, 0.50), 0.24, PLAIN)
        ball((s * 0.36, 0, 0.24), 0.12, PLAIN)
    for size in ((0.24, 0.05, 0.075), (0.075, 0.05, 0.24)):
        block((-0.25, -0.25, 0.54), size, "5a4a86")
    for x, z, colour in ((0.18, 0.54, RED), (0.34, 0.54, GREEN), (0.26, 0.64, GOLD), (0.26, 0.44, BLUE)):
        ball((x, -0.24, z), 0.052, colour)


def legend():
    """A crown."""
    slab([(-0.42, 0.20), (0.42, 0.20), (0.50, 0.78), (0.24, 0.52), (0.0, 0.92), (-0.24, 0.52),
          (-0.50, 0.78)], GOLD, 0.20)
    block((0, -0.02, 0.16), (0.88, 0.26, 0.14), GOLD_DEEP)
    for x, z, colour in ((-0.50, 0.80, RED), (0.0, 0.94, PURPLE), (0.50, 0.80, BLUE)):
        ball((x * 0.94, -0.02, z), 0.075, colour)
    ball((0, -0.14, 0.38), 0.09, RED, (1, 0.6, 1.2))


def away():
    """The moon: what was earned while he slept."""
    # Two circles: the edge of the moon, and the bite out of it between the
    # two points where they cross.
    big, small, off = 0.44, 0.36, Vector((0.20, 0.08))
    points = []
    way = math.atan2(off.y, off.x)
    gap = off.length
    along = (gap * gap + big * big - small * small) / (2 * gap)
    half = math.acos(along / big)
    for k in range(15):
        a = way + half + (math.tau - 2 * half) * k / 14
        points.append((math.cos(a) * big, 0.50 + math.sin(a) * big))
    inner = math.atan2(math.sin(half) * big, along - gap)
    for k in range(1, 12):
        a = way - inner - (math.tau - 2 * inner) * k / 12
        points.append((off.x + math.cos(a) * small, 0.50 + off.y + math.sin(a) * small))
    slab([(x - 0.04, z) for x, z in points], "ffe08a", 0.18)
    star((0.26, 0.60), 0.17, WHITE, thick=0.08)


def price():
    """The coin for where it has to lie on gold; the same as gold_dark()."""
    coin(0.07, "3d2207", 2.0)
    coin()


# --------------------------------------------------------- for the fight

def coin(grown=0.0, colour=None, y=0.0):
    """One fat coin, turned a little, with a sword-cut star on it."""
    wheel((0.0, y, 0.50), 0.44 + grown, 0.16, colour or GOLD_DEEP, 0.45, 16)
    if colour:
        return
    wheel((0.0, y - 0.07, 0.50), 0.40, 0.10, GOLD, 0.45, 16)
    wheel((0.0, y - 0.11, 0.50), 0.31, 0.06, "ffd764", 0.45, 16)
    star((0.0, 0.50), 0.22, "fff0b8", y=-0.17, thick=0.10)


def gold():
    coin()


def gold_dark():
    """The same with a dark edge, for where it has to lie on gold."""
    coin(0.07, "3d2207", 2.0)
    coin()


def skull():
    """What a boss is marked with."""
    ball((0.0, 0.0, 0.60), 0.38, WHITE, (1.06, 0.9, 0.94))
    block((0.0, -0.05, 0.21), (0.42, 0.44, 0.26), "f4f0fb")
    for s in (-1, 1):
        ball((s * 0.155, -0.30, 0.55), 0.125, "2a1b4a", (1.0, 0.6, 1.1))
        ball((s * 0.155, -0.37, 0.53), 0.040, "ff6a5a")
        block((s * 0.075, -0.275, 0.15), (0.026, 0.02, 0.11), "5a4a86")
    slab([(-0.045, 0.35), (0.045, 0.35), (0.0, 0.43)], "2a1b4a", 0.04, -0.37)


def tilted(points, turn, at=(0.0, 0.5)):
    c, s = math.cos(turn), math.sin(turn)
    return [(at[0] + x * c - z * s, at[1] + x * s + z * c) for x, z in points]


def damage():
    """A short sword, point up to the right."""
    t = math.radians(-45)
    left = tilted([(0.0, -0.18), (-0.095, -0.18), (-0.095, 0.46), (0.0, 0.64)], t)
    right = tilted([(0.0, -0.18), (0.0, 0.64), (0.095, 0.46), (0.095, -0.18)], t)
    slab(left, "ffffff", 0.07)
    slab(right, "aebad0", 0.07)
    slab(tilted([(-0.25, -0.25), (0.25, -0.25), (0.25, -0.15), (-0.25, -0.15)], t), GOLD, 0.16, -0.02)
    slab(tilted([(-0.055, -0.50), (0.055, -0.50), (0.055, -0.24), (-0.055, -0.24)], t), WOOD, 0.12)
    end = tilted([(0.0, -0.55)], t)[0]
    ball((end[0], -0.02, end[1]), 0.085, GOLD)


def level():
    """A star to grow by: experience is blue-green everywhere."""
    star((0, 0.50), 0.50, "5fe0c0", thick=0.22, points=5, inner=0.52)


def energy():
    """Amber: it comes from swinging."""
    bolt((0.0, 0.50), 1.0, "ffae2e", -0.1)


def mana():
    """Blue: it comes from waiting."""
    drop((0.0, 0.34), 0.31, "4aa8ff")
    ball((-0.12, -0.34, 0.40), 0.065, WHITE, (0.8, 0.5, 1.4), 0.4)


def next():
    stroke([(-0.14, 0.86), (0.20, 0.52), (-0.14, 0.18)], 0.12)


def ahead():
    """On and on."""
    for x in (-0.22, 0.16):
        stroke([(x - 0.13, 0.82), (x + 0.16, 0.52), (x - 0.13, 0.22)], 0.105)


def clock():
    wheel((0, 0.02, 0.46), 0.42, 0.16, RED, sides=18)
    wheel((0, -0.06, 0.46), 0.33, 0.06, WHITE, sides=18)
    rod((0, -0.13, 0.46), (0, -0.13, 0.69), 0.035, "41336e")
    rod((0, -0.13, 0.46), (0.15, -0.13, 0.40), 0.035, "41336e")
    for s in (-1, 1):
        ball((s * 0.25, 0.0, 0.86), 0.105, RED)


def tap():
    """A finger, pressing."""
    skin = "f2b98e"
    rod((-0.10, 0, 0.36), (-0.10, 0, 0.80), 0.095, skin, 0.085, 10)
    ball((-0.10, 0, 0.80), 0.087, skin)
    for k, high in enumerate((0.46, 0.43, 0.38)):
        rod((0.075 + k * 0.145, 0, 0.26), (0.075 + k * 0.145, 0, high), 0.082, skin, 0.078, 10)
        ball((0.075 + k * 0.145, 0, high), 0.079, skin)
    block((0.11, 0.0, 0.24), (0.50, 0.15, 0.24), skin)
    rod((-0.12, 0, 0.18), (-0.34, 0, 0.42), 0.075, skin, 0.065, 10)
    ball((-0.34, 0, 0.42), 0.066, skin)
    rod((0.11, 0, 0.0), (0.11, 0, 0.13), 0.24, BLUE, 0.24, 12)
    for a in (40, 90, 140):
        d = Vector((math.cos(math.radians(a)), 0, math.sin(math.radians(a))))
        o = Vector((-0.10, 0, 0.80))
        rod(o + d * 0.15, o + d * 0.25, 0.028, "ffd764")


def dock():
    """A page at the side of the screen."""
    slab([(-0.48, 0.16), (0.48, 0.16), (0.48, 0.88), (-0.48, 0.88)], PLAIN, 0.10)
    slab([(-0.40, 0.24), (0.06, 0.24), (0.06, 0.80), (-0.40, 0.80)], "5a4a86", 0.05, -0.06)


ICONS = (
    grit, stardust, height, best, stamina, pause, play, close,
    back, settings, saves, home, leave, upgrades, again, shove,
    erase, camp, lock, done, flag, cache, event, sound,
    screen, controls, legend, away, price,
    gold, gold_dark, skull, damage, level, energy, mana, ahead,
    next, clock, tap, dock,
)


def main() -> int:
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    if not args:
        print(__doc__)
        return 2
    outdir, only = args[0], args[1:]
    base.clear_scene()
    base.build_camera_and_lights(1.10, 1.10)
    icons.light_for_icons()
    base.configure_render(outdir, (TILE, TILE))
    bpy.context.scene.cycles.samples = 32
    bpy.context.scene.view_settings.view_transform = "Standard"
    bpy.context.scene.camera.location.z -= 0.03
    for index, job in enumerate(ICONS):
        if only and job.__name__ not in only:
            continue
        job()
        bpy.context.scene.render.filepath = os.path.join(outdir, "icon_%02d.png" % index)
        bpy.ops.render.render(write_still=True)
        base._delete(list(PARTS))
        PARTS.clear()
    print("RENDERED %d icons: %s" % (len(ICONS), " ".join(i.__name__ for i in ICONS)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
