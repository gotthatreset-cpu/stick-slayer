"""Model the pictures of the skill tree, the dock's tabs and the Bazaar's goods.

    blender --background --python tools/blender/make_tree_icons.py -- <outdir> [icon ...]
    python tools/blender/pack_sheet.py <outdir> assets/sprites/tree_icons.png 8

The same tiles, lamps and rules as make_ui_icons.py: one 128 px tile each, one
thing to a picture, bold enough to be told apart at twenty-five pixels on a
dark disc. The order of ICONS at the bottom is TreeIcons.ORDER in
scripts/ui/tree_icons.gd. The names of the first fifty-five are the `icon` keys
of tools/design/make_tree.py; a second of the same family is the first, more so.
"""

import math
import os
import sys

import bpy  # type: ignore  # provided by Blender, not pip
from mathutils import Vector  # type: ignore

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import grim  # noqa: E402
import make_icons as icons  # noqa: E402
import make_props as props  # noqa: E402
import make_scatter as base  # noqa: E402
import make_ui_icons as ui  # noqa: E402
from make_icons import (BLUE, GOLD, PURPLE, RED, SKIN, STEEL, TILE, WHITE,  # noqa: E402
                        bolt, lit, slab, star)
from make_props import PARTS, ball, block, rod, wheel  # noqa: E402
from make_ui_icons import GOLD_DEEP, gem, hoop  # noqa: E402

PLAIN = "fbf7ff"
LIGHT, DEEP, INK = "ffe08a", "8a5a14", "2a2046"
ORANGE, TEAL, CYAN, LIME = "ff8a3c", "35cdbf", "56d0fa", "8fe05a"
MANA, MANA_LIGHT = "5c8cff", "a9c6ff"
BONE, BLADE, BLADE_DARK = "f3ead8", "dfe7f2", "9fb0c8"


def turned(points, at, angle, size=1.0):
    """Points drawn standing up round (0, 0), turned and put somewhere."""
    c, s = math.cos(angle), math.sin(angle)
    return [(at[0] + (x * c - z * s) * size, at[1] + (x * s + z * c) * size) for x, z in points]


def blade(at, angle, size=1.0, y=0.0, steel=BLADE, guard=GOLD, grip="7a4a2a"):
    """A short broad sword, hilt at `at`, pointing `angle` degrees from up."""
    a = math.radians(angle)
    for half, colour in ((-1, steel), (1, BLADE_DARK)):
        shape = [(0, 0.14), (half * 0.115, 0.14), (half * 0.115, 0.70), (0, 0.90)]
        if half < 0:
            shape.reverse()
        slab(turned(shape, at, a, size), colour, 0.09, y)
    slab(turned([(-0.20, 0.06), (0.20, 0.06), (0.20, 0.15), (-0.20, 0.15)], at, a, size), guard,
         0.16, y)
    foot, top = turned([(0, -0.16), (0, 0.07)], at, a, size)
    rod((foot[0], y, foot[1]), (top[0], y, top[1]), 0.055 * size, grip)
    ball((foot[0], y, foot[1]), 0.075 * size, guard)


def skull(at, size=1.0, y=0.0, colour=BONE, eyes="c8342a", horns=False):
    x, z = at
    ball((x, y, z + 0.08 * size), 0.33 * size, colour, (1.05, 0.9, 0.95))
    block((x, y - 0.05, z - 0.22 * size), (0.34 * size, 0.34 * size, 0.20 * size), colour)
    for s in (-1, 1):
        ball((x + s * 0.135 * size, y - 0.27 * size, z + 0.04 * size), 0.095 * size, INK,
             (1, 0.6, 1.15))
        lit(ball((x + s * 0.135 * size, y - 0.33 * size, z + 0.03 * size), 0.042 * size, eyes),
            eyes, 1.4)
        block((x + s * 0.06 * size, y - 0.24 * size, z - 0.26 * size),
              (0.03 * size, 0.04, 0.13 * size), INK)
        if horns:
            root = Vector((x + s * 0.26 * size, y, z + 0.26 * size))
            mid = root + Vector((s * 0.12, 0, 0.08)) * size
            tip = mid + Vector((s * 0.01, 0, 0.18)) * size
            rod(root, mid, 0.10 * size, GOLD, 0.075 * size)
            rod(mid, tip, 0.078 * size, GOLD, 0.008)


def coin(at, size, y=0.0, mark=True, colour=GOLD):
    wheel((at[0], y, at[1]), size, 0.13, GOLD_DEEP, 0.4, 20)
    wheel((at[0], y - 0.05, at[1]), size * 0.80, 0.10, colour, 0.35, 20)
    if mark:
        star((at[0], at[1]), size * 0.50, LIGHT, y=y - 0.12, thick=0.06)


def drop(at, size, colour=MANA, y=0.0):
    points = [(0.0, 0.62)]
    for k in range(13):
        a = math.radians(35 - k * (250 / 12.0))
        points.append((math.cos(a) * 0.33, math.sin(a) * 0.33))
    gem([(at[0] + x * size, at[1] + z * size) for x, z in points],
        (at[0] - 0.06 * size, at[1] + 0.04 * size), colour, y=y - 0.10, thick=0.20)
    ball((at[0] - 0.14 * size, y - 0.30, at[1] - 0.02 * size), 0.055 * size, WHITE, (0.8, 0.4, 1.5))


def round_arrow(at, radius, colour, thick=0.06, y=0.0, start=60, end=340):
    points = []
    for k in range(17):
        a = math.radians(start + (end - start) * k / 16)
        points.append(Vector((at[0] + math.cos(a) * radius, y, at[1] + math.sin(a) * radius)))
    for a, b in zip(points, points[1:]):
        rod(a, b, thick, colour, sides=8)
    for p in points:
        ball(p, thick * 0.99, colour, detail=1)
    a = math.radians(start)
    tip = points[0]
    way = Vector((math.sin(a), 0, -math.cos(a)))
    rod(tip - way * 0.02, tip + way * 0.24, thick * 2.4, colour, 0.0, 10)


def fist(at, size, colour=SKIN, cuff=None, y=0.0, flip=1):
    """A fist straight at you: four knuckles over a thumb."""
    x0, z0 = at
    block((x0, y, z0), (0.60 * size, 0.40 * size, 0.46 * size), colour)
    for k in range(4):
        ball((x0 + (-0.225 + k * 0.15) * size, y - 0.18 * size, z0 + 0.13 * size), 0.105 * size,
             colour, (0.85, 1, 1.35))
    rod((x0 - flip * 0.27 * size, y - 0.24 * size, z0 - 0.15 * size),
        (x0 + flip * 0.10 * size, y - 0.28 * size, z0 - 0.10 * size), 0.085 * size, colour)
    ball((x0 + flip * 0.10 * size, y - 0.28 * size, z0 - 0.10 * size), 0.09 * size, colour)
    if cuff:
        block((x0, y, z0 - 0.33 * size), (0.48 * size, 0.36 * size, 0.20 * size), cuff)


def rays(at, inner, outer, count, colour, y=0.12, turn=0.0, wide=0.11):
    for k in range(count):
        a = turn + math.tau * k / count
        slab(turned([(-wide, inner), (wide, inner), (0, outer)], at, a), colour, 0.06, y + k * 0.006)


def finger(at, size=1.0, sleeve=BLUE):
    """One finger, tapping."""
    x, z = at

    def p(dx, dz, y=0.0):
        return (x + dx * size, y, z + dz * size)
    rod(p(0, 0.02), p(0, -0.34), 0.085 * size, SKIN, 0.10 * size, 10)
    ball(p(0, 0.02), 0.086 * size, SKIN)
    block(p(0.09, -0.44), (0.40 * size, 0.22 * size, 0.28 * size), SKIN)
    for k in range(3):
        ball(p(0.10 + k * 0.10, -0.31, -0.03), 0.075 * size, SKIN, (0.8, 1.2, 1.2))
    rod(p(-0.10, -0.50), p(-0.20, -0.28), 0.062 * size, SKIN, 0.05 * size)
    block(p(0.09, -0.60), (0.38 * size, 0.26 * size, 0.12 * size), sleeve)


def ripple(at, radius, colour, thick=0.035, start=15, end=165, y=0.05):
    hoop(at, radius, thick, colour, math.radians(start), math.radians(end), 14)


def horn(colour=GOLD, at=(0.0, 0.0), size=1.0):
    """A war horn, mouth to the upper right."""
    points = []
    for k in range(9):
        a = math.radians(200 + k * 17)
        points.append(Vector((at[0] + (-0.02 + math.cos(a) * 0.40) * size, 0,
                              at[1] + (0.62 + math.sin(a) * 0.42) * size)))
    for k, (a, b) in enumerate(zip(points, points[1:])):
        rod(a, b + (b - a) * 0.12, (0.045 + k * 0.016) * size, colour if k not in (2, 5) else WHITE,
            (0.045 + (k + 1) * 0.016) * size, 10)
    way = (points[-1] - points[-2]).normalized()
    end = points[-1]
    rod(end - way * 0.02, end + way * 0.13 * size, 0.175 * size, colour, 0.25 * size, 12)
    rod(end + way * 0.11 * size, end + way * 0.16 * size, 0.26 * size, GOLD_DEEP, 0.26 * size, 12)


def pinwheel(count, colour, dark, turn=0.0):
    """Blades going round: each a curved tooth, light on one side."""
    for k in range(count):
        a = turn + math.tau * k / count
        bend = 2.2 / count
        for share, shade, y in ((1.0, colour, 0.04), (0.45, dark, -0.03)):
            front, back = [], []
            for q in range(7):
                t = q / 6
                b = a + bend * t ** 1.4
                wide = math.tau / count * 0.66 * math.sin(math.pi * (0.16 + 0.84 * t)) * share
                front.append((math.cos(b) * (0.08 + 0.42 * t), 0.5 + math.sin(b) * (0.08 + 0.42 * t)))
                back.append((math.cos(b - wide) * (0.08 + 0.40 * t),
                             0.5 + math.sin(b - wide) * (0.08 + 0.40 * t)))
            slab(front + back[:-1][::-1], shade, 0.08, y)


def chevron(x, colour, size=1.0, thick=0.10):
    ui.stroke([(x - 0.11 * size, 0.5 + 0.28 * size), (x + 0.13 * size, 0.5),
               (x - 0.11 * size, 0.5 - 0.28 * size)], thick, colour)


def wing(at, size, colour=WHITE, y=-0.2, flip=1):
    for k in range(4):
        a = math.radians(158 - k * 24)
        long = (0.46 - k * 0.07) * size
        tip = (at[0] + flip * math.cos(a) * long, y, at[1] + math.sin(a) * long)
        rod((at[0], y, at[1]), tip, 0.085 * size, colour, 0.028 * size, 8)
        ball(tip, 0.045 * size, colour)
    ball((at[0], y, at[1]), 0.09 * size, colour)


def heart(size=34.0):
    points = []
    for k in range(20):
        t = math.tau * k / 20
        x = 16 * math.sin(t) ** 3
        z = 13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)
        points.append((x / size, z / size))
    return points


# ------------------------------------------------------------- small: blade

def dmg():
    blade((-0.27, 0.23), -45, 1.02)


def dmg2():
    blade((0.27, 0.20), 42, 1.02, 0.06)
    blade((-0.27, 0.20), -42, 1.02, -0.10, steel="ffd58a")


def boss():
    skull((0, 0.42), 1.15, horns=True)


def btime():
    for z in (0.08, 0.94):
        block((0, 0, z), (0.66, 0.30, 0.10), GOLD_DEEP)
    for tip in (0.14, 0.88):
        rod((0, 0, 0.51), (0, 0, tip), 0.04, "cfe8ff", 0.25, 12)
    rod((0, -0.06, 0.12), (0, -0.06, 0.36), 0.25, ORANGE, 0.06, 12)
    rod((0, -0.08, 0.56), (0, -0.08, 0.74), 0.04, ORANGE, 0.20, 12)
    for s in (-1, 1):
        rod((s * 0.28, -0.04, 0.12), (s * 0.28, -0.04, 0.90), 0.035, GOLD)


# -------------------------------------------------------------- small: fist

def click():
    finger((-0.06, 0.66))
    ripple((-0.06, 0.64), 0.28, ORANGE, 0.045)


def click2():
    finger((-0.06, 0.56), 0.90)
    ripple((-0.06, 0.54), 0.24, ORANGE, 0.045)
    ripple((-0.06, 0.54), 0.40, GOLD, 0.045)


# -------------------------------------------------------------- small: luck

def cc():
    """An eye that misses nothing."""
    points = []
    for k in range(9):
        x = -0.50 + k * 0.125
        points.append((x, 0.46 + (0.28 * math.cos(x * math.pi) ** 0.9 if abs(x) < 0.5 else 0.0)))
    lower = [(x, 0.92 - z) for x, z in reversed(points[1:-1])]
    slab(points + lower, WHITE, 0.16)
    wheel((0, -0.12, 0.46), 0.205, 0.10, "2fa7d8", sides=16)
    wheel((0, -0.17, 0.46), 0.105, 0.10, INK, sides=14)
    ball((-0.07, -0.25, 0.54), 0.045, WHITE)
    for x, z in ((-0.32, 0.78), (0.0, 0.88), (0.32, 0.78)):
        rod((x * 0.90, 0, z - 0.07), (x * 1.15, 0, z + 0.09), 0.05, GOLD, 0.035)


def cd():
    """A round saw: every tooth of it."""
    points = []
    for k in range(10):
        a = math.tau * k / 10
        points.append((math.cos(a) * 0.34, 0.5 + math.sin(a) * 0.34))
        points.append((math.cos(a + 0.12) * 0.49, 0.5 + math.sin(a + 0.12) * 0.49))
    slab(points, BLADE, 0.10)
    wheel((0, -0.08, 0.5), 0.22, 0.06, RED, sides=18)
    wheel((0, -0.12, 0.5), 0.075, 0.06, INK, sides=12)


def gold():
    coin((0, 0.50), 0.43)


def gold2():
    for k, (x, z) in enumerate(((-0.20, 0.10), (-0.17, 0.23), (-0.21, 0.36))):
        rod((x, 0.05, z - 0.055), (x, 0.05, z + 0.055), 0.27, GOLD if k % 2 else "ffd764", sides=14)
    coin((0.17, 0.58), 0.34, -0.3)


def chest():
    block((0, 0, 0.24), (0.86, 0.46, 0.40), "9a5f30")
    rod((-0.43, 0.02, 0.50), (0.43, 0.02, 0.50), 0.25, "b87840", sides=10)
    for x in (-0.33, 0.33):
        block((x, -0.02, 0.28), (0.11, 0.50, 0.46), GOLD)
        rod((x - 0.055, 0.02, 0.50), (x + 0.055, 0.02, 0.50), 0.27, GOLD, sides=10)
    block((0, -0.26, 0.43), (0.20, 0.08, 0.22), LIGHT)
    block((0, -0.31, 0.41), (0.06, 0.04, 0.10), INK)


def chestg():
    block((0, 0, 0.20), (0.86, 0.44, 0.34), "9a5f30")
    rod((-0.43, 0.26, 0.62), (0.43, 0.26, 0.62), 0.25, "7d4a24", sides=10)
    for x in (-0.33, 0.33):
        block((x, -0.02, 0.20), (0.11, 0.48, 0.36), GOLD)
    for x, z, r in ((-0.26, 0.42, 0.14), (0.0, 0.50, 0.17), (0.26, 0.42, 0.14),
                    (-0.12, 0.40, 0.14), (0.13, 0.40, 0.14)):
        ball((x, -0.06, z), r, GOLD)
    star((0.0, 0.82), 0.17, WHITE, y=-0.3, thick=0.08, points=4, inner=0.36)


def elite():
    """Somebody large."""
    ball((0, 0, 0.42), 0.40, PURPLE, (1.08, 0.9, 0.98))
    for s in (-1, 1):
        rod((s * 0.26, 0, 0.68), (s * 0.40, 0, 0.96), 0.10, BONE, 0.01)
        ball((s * 0.15, -0.32, 0.52), 0.115, WHITE)
        ball((s * 0.13, -0.42, 0.51), 0.052, INK)
        rod((s * 0.13, -0.38, 0.28), (s * 0.13, -0.40, 0.15), 0.05, WHITE, 0.0)
    rod((-0.20, -0.335, 0.28), (0.20, -0.335, 0.28), 0.045, INK)


# ------------------------------------------------------------- small: vigor

def en():
    """Full."""
    block((0, 0, 0.45), (0.50, 0.30, 0.74), LIME)
    for z in (0.06, 0.84):
        block((0, 0, z), (0.58, 0.36, 0.10), PLAIN)
    block((0, 0, 0.94), (0.22, 0.20, 0.10), PLAIN)
    bolt((0, 0.45), 0.60, WHITE, -0.22)


def enhit():
    rays((0, 0.5), 0.16, 0.50, 8, ORANGE, 0.10, 0.2, 0.14)
    bolt((0, 0.50), 0.98, LIME, -0.15)


def enreg():
    round_arrow((0, 0.50), 0.39, LIME, 0.065, 0.1)
    bolt((0, 0.50), 0.64, WHITE, -0.15)


def kill():
    skull((-0.08, 0.52), 1.12, eyes=LIME)
    bolt((0.29, 0.30), 0.62, LIME, -0.55)


# -------------------------------------------------------------- small: mind

def mana():
    drop((0, 0.37), 1.04)


def mreg():
    round_arrow((0, 0.50), 0.39, MANA_LIGHT, 0.065, 0.1)
    drop((0, 0.43), 0.62, MANA, -0.1)


def cool():
    """Less to wait for."""
    wheel((0, 0, 0.43), 0.40, 0.14, GOLD, 0.35, 22)
    wheel((0, -0.08, 0.43), 0.31, 0.04, WHITE, sides=22)
    slab([(0, 0.43)] + [(math.sin(a) * 0.29, 0.43 + math.cos(a) * 0.29)
                       for a in (2.0, 1.6, 1.2, 0.8, 0.4, 0.0)], "8f9bff", 0.03, -0.12)
    rod((0, 0, 0.80), (0, 0, 0.94), 0.07, GOLD_DEEP)
    rod((-0.12, 0, 0.94), (0.12, 0, 0.94), 0.055, GOLD_DEEP)
    rod((0, -0.15, 0.43), (0, -0.15, 0.69), 0.032, INK)
    rod((0, -0.15, 0.43), (0.20, -0.15, 0.36), 0.032, RED)


def xp():
    """The hat they give you for it."""
    block((0, 0, 0.42), (0.46, 0.30, 0.26), "5a4bb0")
    gem([(-0.52, 0.64), (0.0, 0.86), (0.52, 0.64), (0.0, 0.42)], (0.0, 0.66), "8f7bff", y=-0.18,
        thick=0.05)
    rod((0.0, -0.28, 0.66), (0.34, -0.28, 0.56), 0.030, GOLD)
    rod((0.34, -0.28, 0.56), (0.34, -0.28, 0.28), 0.030, GOLD)
    rod((0.34, -0.28, 0.30), (0.34, -0.28, 0.12), 0.040, GOLD, 0.085)


# ------------------------------------------------------------- small: swift

def haste():
    for x, colour in ((-0.18, TEAL), (0.20, PLAIN)):
        chevron(x, colour, 1.15, 0.115)


def run():
    icons.boot(TEAL, INK, (0.08, -0.02), 1.0)
    wing((-0.10, 0.58), 0.90, WHITE, -0.30)


def cheap():
    """A label with a good piece cut off it."""
    turn = math.radians(-38)
    slab(turned([(-0.26, -0.42), (0.26, -0.42), (0.26, 0.26), (0.10, 0.44), (-0.10, 0.44),
                 (-0.26, 0.26)], (0, 0.50), turn), LIME, 0.12)
    hole = turned([(0, 0.30)], (0, 0.5), turn)[0]
    wheel((hole[0], -0.04, hole[1]), 0.075, 0.10, INK, sides=12)
    a, b = turned([(-0.13, -0.30), (0.13, 0.08)], (0, 0.5), turn)
    rod((a[0], -0.10, a[1]), (b[0], -0.10, b[1]), 0.040, INK)
    for at in turned([(-0.12, 0.02), (0.12, -0.24)], (0, 0.5), turn):
        ball((at[0], -0.10, at[1]), 0.080, INK, (1, 0.5, 1))


# --------------------------------------------------------------- big: blade

def hammer(head, dark, at=(0.0, 0.0), size=1.0):
    way = Vector((0.62, 0, 0.78)).normalized()
    side = Vector((-way.z, 0, way.x))
    foot = Vector((at[0] - 0.36 * size, 0, at[1] + 0.10))
    top = foot + way * 0.74 * size
    rod(foot, top, 0.055 * size, "8a5c34")
    ball(foot, 0.075 * size, GOLD)
    rod(top - side * 0.28 * size, top + side * 0.28 * size, 0.205 * size, head, sides=6)
    for s in (-1, 1):
        rod(top + side * s * 0.22 * size, top + side * s * 0.31 * size, 0.235 * size, dark, sides=6)


def titan():
    hammer("c48bff", "7a3fc0")


def titanp():
    rays((0.06, 0.60), 0.16, 0.46, 10, GOLD, 0.45, 0.2, 0.11)
    hammer("c48bff", "7a3fc0", (-0.04, 0.0), 0.86)


def warcry():
    horn(GOLD, (-0.05, 0.0), 0.95)


def cryp():
    """A drum, and the sticks for it."""
    rod((0, 0, 0.12), (0, 0, 0.52), 0.36, RED, 0.40, 14)
    for z, r in ((0.12, 0.38), (0.54, 0.42)):
        rod((0, 0, z - 0.04), (0, 0, z + 0.04), r, GOLD, r, 14)
    for k in range(5):
        x = -0.30 + k * 0.15
        rod((x, -0.40, 0.17), (x + (0.075 if k % 2 == 0 else -0.075), -0.42, 0.50), 0.022, BONE)
    for s in (-1, 1):
        rod((s * 0.08, -0.2, 0.66), (s * 0.38, -0.2, 0.96), 0.040, "c98a4a")
        ball((s * 0.08, -0.2, 0.68), 0.085, WHITE)


def cryt():
    horn(GOLD, (-0.14, -0.02), 0.78)
    for r, colour in ((0.27, ORANGE), (0.40, "ffb05a"), (0.53, LIGHT)):
        ripple((0.04, 0.44), r, colour, 0.045, 18, 72)


def gdmg():
    """An axe with two minds."""
    rod((0, 0, 0.05), (0, 0, 0.92), 0.052, "8a5c34")
    ball((0, 0, 0.03), 0.075, GOLD)
    for s in (-1, 1):
        edge = []
        for k in range(7):
            a = math.radians(-58 + k * (116 / 6.0))
            edge.append((s * (0.10 + math.cos(a) * 0.38), 0.64 + math.sin(a) * 0.37))
        shape = [(s * 0.04, 0.50)] + edge + [(s * 0.04, 0.78)]
        gem(shape if s > 0 else shape[::-1], (s * 0.20, 0.64), BLADE, y=-0.04, thick=0.10)
    rod((0, -0.04, 0.44), (0, -0.04, 0.84), 0.085, ORANGE)


# ---------------------------------------------------------------- big: luck

def fortune():
    rod((0.02, 0.05, 0.44), (0.22, 0.05, 0.02), 0.035, "4f9c3a", 0.045)
    for k in range(4):
        a = math.radians(45 + 90 * k)
        at = (math.cos(a) * 0.235, 0.56 + math.sin(a) * 0.235)
        gem(turned(heart(80.0), at, a - math.pi / 2), at, "7ddc58" if k % 2 else "5cc03c", thick=0.09)


def fort():
    """A horseshoe, the right way up."""
    def at(k, r):
        a = math.radians(-232 + k * (284 / 12.0))
        return (math.cos(a) * r, 0.46 + math.sin(a) * r)
    for k in range(12):
        slab([at(k, 0.43), at(k + 1, 0.43), at(k + 1, 0.22), at(k, 0.22)], "ffb52e", 0.16)
    for k, s in ((0, -1), (12, 1)):
        x, z = at(k, 0.325)
        block((x, 0, z), (0.30, 0.20, 0.11), GOLD_DEEP)
    for k in (2, 4, 6, 8, 10):
        x, z = at(k, 0.325)
        ball((x, -0.09, z), 0.042, DEEP)


def forp():
    """What he touches."""
    icons.hand(GOLD, 0.9, "a35ee8", (-0.03, 0.04), 1.0)
    for x, z, s in ((0.40, 0.84, 0.15), (-0.40, 0.70, 0.12), (0.42, 0.22, 0.11)):
        star((x, z), s, WHITE, y=-0.3, thick=0.07, points=4, inner=0.36)


def ggold():
    ui.legend()


def gcrit():
    """Nobody in particular."""
    slab([(-0.46, 0.04), (0.46, 0.04), (0.42, 0.40), (0.34, 0.74), (0.0, 1.0), (-0.34, 0.74),
          (-0.42, 0.40)], "8a63d8", 0.20)
    slab([(-0.26, 0.44), (-0.15, 0.10), (0.15, 0.10), (0.26, 0.44), (0.20, 0.70), (0.0, 0.86),
          (-0.20, 0.70)], "17102c", 0.05, -0.12)
    for s in (-1, 1):
        shape = [(s * 0.04, 0.48), (s * 0.18, 0.58), (s * 0.17, 0.47)]
        lit(slab(shape, RED, 0.04, -0.20), "ff5a4a", 2.4)
    blade((0.0, 0.06), 0, 0.40, -0.4)


# --------------------------------------------------------------- big: swift

def quickstep():
    icons.boot(TEAL, INK, (0.14, 0.02), 0.96)
    for z, long in ((0.72, 0.20), (0.46, 0.28), (0.20, 0.18)):
        rod((-0.20, -0.1, z), (-0.20 - long, -0.1, z), 0.050, WHITE, 0.015)


def quickt():
    """The wind at his back."""
    for z, start, long, r, colour in ((0.62, -0.46, 0.14, 0.155, WHITE), (0.28, -0.36, 0.06, 0.0, TEAL)):
        if r:
            ui.stroke([(start, z), (long, z)], 0.055, colour)
            points = hoop((long, z + r), r, 0.055, colour, math.radians(-90), math.radians(150), 12)
            ball(points[-1], 0.057, colour)
    ui.stroke([(-0.30, 0.45), (0.32, 0.45)], 0.055, TEAL)
    hoop((0.32, 0.33), 0.12, 0.055, TEAL, math.radians(90), math.radians(-140), 10)
    ui.stroke([(-0.44, 0.28), (0.04, 0.28)], 0.055, WHITE)


def ghaste():
    """Gone already: a whirl standing on its point."""
    for k, (z, r, shift) in enumerate(((0.88, 0.45, 0.0), (0.70, 0.37, 0.06), (0.53, 0.28, -0.03),
                                       (0.37, 0.19, 0.06), (0.22, 0.11, 0.0))):
        colour = (PLAIN, TEAL)[k % 2]
        rod((shift, 0, z - 0.06), (shift, 0, z + 0.06), r * 0.84, colour, r, 14)
    rod((0.02, 0, 0.0), (0.02, 0, 0.14), 0.01, TEAL, 0.07)


# --------------------------------------------------------------- big: vigor

def autopilot():
    block((0, 0, 0.44), (0.72, 0.40, 0.56), "b9c6e2")
    block((0, -0.19, 0.48), (0.58, 0.08, 0.28), INK)
    for s in (-1, 1):
        lit(wheel((s * 0.145, -0.25, 0.49), 0.085, 0.05, LIME, sides=12), "a6ff6a", 2.0)
        block((s * 0.41, 0, 0.46), (0.12, 0.24, 0.24), GOLD)
    rod((0, 0, 0.70), (0, 0, 0.88), 0.032, STEEL)
    ball((0, 0, 0.92), 0.085, RED)
    for k in range(4):
        block((-0.12 + k * 0.08, -0.21, 0.24), (0.045, 0.04, 0.07), INK)


def flurry():
    for k, angle in enumerate((36, -36, 0)):
        blade((0.0, 0.18), angle, 0.88, 0.12 - k * 0.11, guard=ORANGE)


def slash(x, z, colour, size=1.0, y=0.0):
    top, low = [], []
    for k in range(9):
        t = k / 8
        out = math.sin(t * math.pi)
        a, b = x + (-0.34 + 0.68 * t) * size, z + (0.34 - 0.68 * t) * size
        top.append((a + 0.06 * out * size, b + 0.06 * out * size))
        low.append((a - 0.05 * out * size, b - 0.05 * out * size))
    slab(top + low[1:-1][::-1], colour, 0.08, y)


def flurry3():
    for k, colour in enumerate((ORANGE, WHITE, ORANGE)):
        slash(-0.17 + k * 0.17, 0.33 + k * 0.17, colour, 0.95)


def flurry5():
    for k, colour in enumerate((RED, ORANGE, WHITE, ORANGE, RED)):
        slash(-0.28 + k * 0.14, 0.22 + k * 0.14, colour, 0.98 - 0.10 * abs(k - 2))


def gen():
    """A heart that runs on something else."""
    gem([(x, z + 0.53) for x, z in heart()], (0.0, 0.56), "63c83e", thick=0.20)
    bolt((0.0, 0.52), 0.76, WHITE, -0.46)


# ---------------------------------------------------------------- big: mind

def breath():
    """A cloud of it, going the right way."""
    for x, z, r in ((-0.28, 0.28, 0.20), (0.02, 0.24, 0.22), (0.30, 0.28, 0.18),
                    (-0.10, 0.42, 0.20), (0.14, 0.42, 0.18)):
        ball((x, 0, z), r, "dff3ff", (1, 0.8, 0.95))
    slab([(-0.11, 0.36), (0.11, 0.36), (0.11, 0.66), (0.28, 0.66), (0.0, 1.0), (-0.28, 0.66),
          (-0.11, 0.66)], LIME, 0.14, -0.34)


def breathe():
    icons.lungs("7cc6ff", "dff3ff")
    slab([(-0.08, 0.08), (0.08, 0.08), (0.08, 0.34), (0.21, 0.34), (0.0, 0.62), (-0.21, 0.34),
          (-0.08, 0.34)], LIME, 0.12, -0.40)


def rewind():
    for x, colour in ((0.24, MANA_LIGHT), (-0.17, PLAIN)):
        gem([(x + 0.22, 0.90), (x - 0.26, 0.52), (x + 0.22, 0.14)], (x + 0.04, 0.52), colour,
            y=-0.06 - (0.1 if x < 0 else 0), thick=0.16)


def critm():
    ball((0, 0, 0.62), 0.33, LIGHT, (1, 0.9, 1.05))
    rod((0, 0, 0.24), (0, 0, 0.38), 0.15, LIGHT, 0.23, 12)
    for k in range(3):
        rod((0, 0, 0.05 + k * 0.07), (0, 0, 0.11 + k * 0.07), 0.145, "8b96a8", 0.145, 12)
    bolt((0, 0.62), 0.46, "f08a1e", -0.46)


def gmind():
    ball((0, 0, 0.58), 0.38, "9a7bff")
    ball((-0.16, -0.30, 0.76), 0.06, WHITE, (1.4, 0.5, 0.8), 0.6)
    star((0.03, 0.56), 0.21, WHITE, y=-0.44, thick=0.07, points=4, inner=0.36)
    rod((0, 0, 0.04), (0, 0, 0.14), 0.33, GOLD_DEEP, 0.28, 12)
    rod((0, 0, 0.14), (0, 0, 0.26), 0.20, GOLD, 0.27, 12)


# ---------------------------------------------------------------- big: fist

def heavy():
    fist((0, 0.56), 1.20, "ef6450", "8b2a22")


def heavy4():
    fist((0.18, 0.68), 0.82, "b8432f", "6e1f18", 0.4, -1)
    fist((-0.13, 0.40), 0.92, "ff7a62", "8b2a22", -0.20)


def heavyp():
    fist((0, 0.46), 1.06, "b9c3d2", "5b6470")
    for k in range(4):
        x = (-0.225 + k * 0.15) * 1.06
        rod((x, -0.2, 0.74), (x, -0.24, 0.98), 0.080, GOLD, 0.0, 6)


def storm():
    pinwheel(3, "2f9fd0", "a9ecff")
    wheel((0, -0.10, 0.5), 0.10, 0.10, WHITE, sides=12)


def stormr():
    pinwheel(6, "2f9fd0", "a9ecff")
    wheel((0, -0.10, 0.5), 0.11, 0.10, GOLD, sides=12)


def stormc():
    """The quiet place in the middle."""
    for start in (0, 120, 240):
        points = []
        for k in range(14):
            t = k / 13
            a = math.radians(start + 170 * t)
            r = 0.23 + 0.24 * t
            points.append(Vector((math.cos(a) * r, 0, 0.5 + math.sin(a) * r)))
        for k, (a, b) in enumerate(zip(points, points[1:])):
            thick = 0.072 * (1 - k / 15) + 0.012
            rod(a, b, thick, CYAN, thick * 0.92, 8)
            ball(b, thick * 0.9, CYAN, detail=1)
    ball((0, -0.05, 0.5), 0.14, WHITE)
    ball((0, -0.16, 0.5), 0.07, INK)


def gclick():
    for at in ((-0.28, 0.74), (0.28, 0.74), (-0.28, 0.26), (0.28, 0.26)):
        fist(at, 0.56, "c8794a", None, 0.5)
    fist((0, 0.50), 0.80, "ffc79c", None, -0.3)


def mastery():
    """One point from every arm."""
    arms = ("ff8a3c", "f7b92a", "2fb8ae", "62bb4a", "8f9bff", "e8463a")
    for k, colour in enumerate(arms):
        a = -math.radians(60 * k)
        dark = "".join("%02x" % int(int(colour[i:i + 2], 16) * 0.78) for i in (0, 2, 4))
        for half, shade in ((-1, colour), (1, dark)):
            shape = turned([(0, 0.10), (half * 0.14, 0.20), (0, 0.50)], (0, 0.5), a)
            slab(shape, shade, 0.10, 0.02 + k * 0.006 + (0.003 if half > 0 else 0.0))
    star((0, 0.5), 0.25, WHITE, y=-0.12, thick=0.12, points=6, inner=0.58)


# ------------------------------------------------------------ the dock's tabs

def tab_gear():
    """A shield with a sword behind it."""
    blade((-0.32, 0.18), -44, 1.0, 0.3)
    shape = [(-0.22, 0.66), (0.06, 0.74), (0.34, 0.66), (0.34, 0.34), (0.06, 0.03), (-0.22, 0.34)]
    slab([(x * 1.22 + 0.04, z * 1.14 - 0.02) for x, z in shape], BLADE, 0.10, -0.16)
    gem([(x + 0.05, z + 0.025) for x, z in shape], (0.09, 0.44), "e8563f", y=-0.26, thick=0.12)


def tab_tree():
    """Stars, and what joins them."""
    spots = ((-0.36, 0.22), (-0.10, 0.58), (0.26, 0.34), (0.28, 0.84))
    for a, b in ((0, 1), (1, 2), (1, 3)):
        rod((spots[a][0], 0.05, spots[a][1]), (spots[b][0], 0.05, spots[b][1]), 0.040, "c9d6ff")
    for (x, z), colour, size in zip(spots, (ORANGE, WHITE, TEAL, GOLD), (0.15, 0.22, 0.16, 0.16)):
        ball((x, -0.05, z), size, colour)


def tab_skills():
    points = []
    for k in range(20):
        a = math.pi / 2 + math.tau * k / 20
        r = 0.49 if k % 2 == 0 else 0.36
        points.append((math.cos(a) * r, 0.5 + math.sin(a) * r))
    slab(points, "a56cf0", 0.14)
    bolt((0, 0.50), 0.80, LIGHT, -0.26)


def tab_worlds():
    ball((0, 0, 0.52), 0.38, "4fa8ee", detail=3)
    for x, z, r, sx, sz in ((-0.14, 0.68, 0.17, 1.2, 0.8), (0.17, 0.44, 0.16, 0.8, 1.2),
                            (-0.16, 0.34, 0.10, 1.1, 0.9)):
        ball((x, -0.26, z), r, "7ed957", (sx, 0.55, sz))
    points = [Vector((math.cos(a) * 0.50, math.sin(a) * 0.50, 0.50 + math.cos(a) * 0.14))
              for a in (math.tau * k / 26 for k in range(27))]
    for a, b in zip(points, points[1:]):
        rod(a, b, 0.036, GOLD, sides=6)


def tab_bazaar():
    """A stall, with a striped roof."""
    for s in (-1, 1):
        rod((s * 0.38, 0, 0.04), (s * 0.38, 0, 0.66), 0.04, "a06c3c")
    block((0, -0.02, 0.22), (0.84, 0.34, 0.26), "b87840")
    for k in range(5):
        x = -0.40 + k * 0.20
        colour = "f0506a" if k % 2 == 0 else WHITE
        slab([(x * 0.80 - 0.08, 0.94), (x * 0.80 + 0.08, 0.94), (x * 1.0 + 0.10, 0.62),
              (x * 1.0 - 0.10, 0.62)], colour, 0.12, -0.14)
        wheel((x * 1.0, -0.15 - 0.01 * (k % 2), 0.62), 0.098, 0.13, colour, sides=12)
    ball((-0.16, -0.10, 0.42), 0.11, "b98bff")
    ball((0.14, -0.10, 0.40), 0.10, GOLD)


def tab_looks():
    """The good hat."""
    rod((0, 0, 0.16), (0, 0, 0.24), 0.50, "6a4ad0", 0.50, 18)
    rod((0, 0, 0.22), (0, 0, 0.90), 0.27, "8a68f5", 0.33, 16)
    rod((0, -0.005, 0.25), (0, -0.005, 0.41), 0.295, GOLD, 0.305, 16)
    ball((0.30, -0.30, 0.66), 0.12, "ff6a8a", (0.75, 0.4, 2.3), 0.35)


def tab_deeds():
    for s in (-1, 1):
        slab([(s * 0.04, 0.46), (s * 0.30, 0.46), (s * 0.40, 1.0), (s * 0.12, 1.0)],
             "e8563f" if s < 0 else "4c9be8", 0.06, 0.05)
    wheel((0, 0, 0.36), 0.33, 0.14, GOLD_DEEP, sides=20)
    wheel((0, -0.06, 0.36), 0.265, 0.10, GOLD, sides=20)
    star((0, 0.36), 0.185, WHITE, y=-0.14, thick=0.07)


def tab_stats():
    for k, (tall, colour) in enumerate(((0.36, TEAL), (0.62, GOLD), (0.90, ORANGE))):
        block((-0.31 + k * 0.31, 0, 0.06 + tall / 2), (0.23, 0.24, tall), colour)
    block((0, -0.02, 0.05), (1.0, 0.28, 0.08), PLAIN)


# ----------------------------------------------------------------- the Bazaar

def bottle(colour, mark):
    ball((0, 0, 0.36), 0.35, colour, (1.02, 0.85, 0.95))
    rod((0, 0, 0.62), (0, 0, 0.80), 0.125, "e6f2ff", 0.125, 12)
    rod((0, 0, 0.78), (0, 0, 0.84), 0.165, "e6f2ff", 0.165, 12)
    rod((0, 0, 0.83), (0, 0, 0.97), 0.11, "a8743c", 0.13, 10)
    ball((-0.20, -0.26, 0.50), 0.05, WHITE, (0.8, 0.5, 1.5), 0.5)
    mark()


def gold_potion():
    bottle("ffb52e", lambda: star((0.02, 0.33), 0.22, WHITE, y=-0.40, thick=0.07))


def xp_potion():
    def book():
        for s in (-1, 1):
            slab([(0.02, 0.17), (0.02 + s * 0.22, 0.22), (0.02 + s * 0.22, 0.45), (0.02, 0.40)],
                 WHITE if s < 0 else "cfc4ff", 0.04, -0.40)
    bottle("7a6cff", book)


def forget():
    """Something warm, and then nothing much."""
    rod((-0.06, 0, 0.12), (-0.06, 0, 0.56), 0.27, "4fb8a8", 0.34, 14)
    rod((-0.06, 0, 0.54), (-0.06, 0, 0.60), 0.36, WHITE, 0.36, 14)
    hoop((0.30, 0.36), 0.14, 0.045, "4fb8a8", math.radians(-110), math.radians(110), 10)
    rod((-0.06, 0, 0.04), (-0.06, 0, 0.10), 0.42, WHITE, 0.44, 16)
    for x in (-0.20, 0.06):
        ui.stroke([(x, 0.70), (x + 0.07, 0.78), (x, 0.87), (x + 0.06, 0.96)], 0.038, "dcd2ff")


def crown():
    ui.legend()


def lock():
    ui.lock()


def stardust():
    ui.stardust()


def anvil():
    """Where things are made better: the Gear page's best buy."""
    slab([(-0.20, 0.06), (0.24, 0.06), (0.14, 0.18), (0.12, 0.36), (0.40, 0.46), (0.40, 0.62),
          (-0.24, 0.62), (-0.50, 0.56), (-0.30, 0.42), (-0.10, 0.36), (-0.10, 0.18)], "8b96b8", 0.26)
    rays((0.10, 0.74), 0.07, 0.28, 7, GOLD, -0.1, 0.0, 0.055)


# ------------------------------------------------- what a node of the tree lies in

def setting(sides, turn=0.0):
    """White, so that the game can give it the colour of its arm: a raised rim
    round a floor deep enough for a picture to stand out from."""
    def spot(k, r):
        a = turn + math.tau * k / sides
        return (math.cos(a) * r, 0.5 + math.sin(a) * r)
    for k in range(sides):
        for outer, inner, y, colour in ((0.50, 0.455, 0.02, "d9d9d9"), (0.455, 0.40, -0.02, "ffffff")):
            slab([spot(k, outer), spot(k + 1, outer), spot(k + 1, inner), spot(k, inner)], colour,
                 0.20, y)
    slab([spot(k, 0.41) for k in range(sides)], "6e6e6e", 0.10, 0.06)


def plate():
    setting(24)


def plate_big():
    setting(6, math.pi / 2)


# ------------------------------------------------------------------- the looks

def hat_bobble():
    rod((0, 0, 0.14), (0, 0, 0.30), 0.43, "f4f1ea", 0.43, 14)
    ball((0, 0, 0.34), 0.39, "e8563f", (1, 1, 1.0))
    ball((0, 0, 0.80), 0.15, "f4f1ea")


def hat_straw():
    rod((0, 0, 0.26), (0, 0, 0.32), 0.50, "e9c46a", 0.49, 18)
    rod((0, 0, 0.30), (0, 0, 0.66), 0.29, "f2d58a", 0.22, 14)
    rod((0, -0.005, 0.32), (0, -0.005, 0.42), 0.30, "d8503f", 0.285, 14)


def hat_miner():
    ball((0, 0, 0.36), 0.41, "ffc23d", (1, 1, 0.95))
    rod((0, 0, 0.26), (0, 0, 0.33), 0.50, "d9952a", 0.46, 18)
    wheel((0, -0.42, 0.50), 0.15, 0.12, "5b6470", sides=14)
    lit(wheel((0, -0.50, 0.50), 0.105, 0.06, "fff3c0", sides=14), "fff3c0", 1.4)


def hat_viking():
    ball((0, 0, 0.34), 0.35, "9fb0c8", (1, 1, 1.05))
    rod((0, 0, 0.20), (0, 0, 0.32), 0.375, GOLD, 0.375, 16)
    for s in (-1, 1):
        rod((s * 0.30, 0, 0.42), (s * 0.45, 0, 0.56), 0.10, BONE, 0.07)
        rod((s * 0.45, 0, 0.56), (s * 0.42, 0, 0.90), 0.07, BONE, 0.005)


def hat_top():
    rod((0, 0, 0.16), (0, 0, 0.23), 0.48, "3a3350", 0.48, 18)
    rod((0, 0, 0.22), (0, 0, 0.90), 0.29, "4a4268", 0.33, 16)
    rod((0, -0.005, 0.24), (0, -0.005, 0.38), 0.305, RED, 0.315, 16)


def hat_crown():
    ui.legend()


def hat_wizard():
    rod((0, 0, 0.14), (0, 0, 0.21), 0.49, "4a3bb0", 0.47, 18)
    rod((0, 0, 0.20), (0.04, 0, 0.66), 0.30, "6a5af0", 0.14, 12)
    rod((0.035, 0, 0.64), (0.22, 0, 0.94), 0.145, "6a5af0", 0.01, 12)
    rod((0, -0.005, 0.21), (0.005, -0.005, 0.31), 0.31, GOLD, 0.285, 14)
    star((0.0, 0.48), 0.10, LIGHT, y=-0.32, thick=0.04)


def hat_halo():
    points = [Vector((math.cos(a) * 0.42, math.sin(a) * 0.42, 0.50 + math.sin(a) * 0.15))
              for a in (math.tau * k / 24 for k in range(25))]
    for a, b in zip(points, points[1:]):
        lit(rod(a, b, 0.062, "ffe27a", sides=8), "ffdc6a", 0.7)
        lit(ball(b, 0.0615, "ffe27a", detail=1), "ffdc6a", 0.7)


def look_outfit():
    """His tunic, white: the game dyes it."""
    from gear_shapes import lathe, put
    white, grey, dark = "ffffff", "b9b9b9", "7c7c7c"
    parts = [lathe([(-0.40, 0.20, 0.350), (-0.30, 0.19, 0.335), (0.0, 0.14, 0.215), (0.20, 0.16, 0.262),
                    (0.36, 0.15, 0.272), (0.43, 0.09, 0.150)], white, 12),
             lathe([(-0.455, 0.205, 0.356), (-0.385, 0.205, 0.354)], grey, 12),
             lathe([(0.395, 0.135, 0.185), (0.475, 0.110, 0.150)], grey, 10),
             lathe([(-0.035, 0.155, 0.236), (0.045, 0.155, 0.236)], dark, 12)]
    for s_ in (-1, 1):
        parts.append(put(lathe([(-0.30, 0.135, 0.135), (-0.05, 0.120, 0.120), (0.06, 0.07, 0.07)], white, 9),
                         (0, s_ * 0.245, 0.315), (s_ * 0.78, 0, 0)))
        parts.append(put(lathe([(-0.325, 0.143, 0.143), (-0.265, 0.143, 0.143)], grey, 9),
                         (0, s_ * 0.245, 0.315), (s_ * 0.78, 0, 0)))
    for part in parts:      # it was made to look along +x; the camera stands at -y
        put(part, (0, 0, 0.47), (0, 0, -math.pi / 2 + 0.22))


def look_cape():
    gem([(-0.16, 0.92), (-0.30, 0.50), (-0.44, 0.08), (-0.16, 0.14), (0.0, 0.04), (0.16, 0.14),
         (0.44, 0.08), (0.30, 0.50), (0.16, 0.92)], (0.0, 0.46), PLAIN, thick=0.14)


def look_glove():
    icons.hand(PLAIN, 0.9, "c9c4d8", (-0.03, 0.04), 1.04)


def look_trail():
    for x, z, r in ((0.26, 0.60, 0.21), (-0.06, 0.42, 0.17), (-0.30, 0.26, 0.12), (0.12, 0.26, 0.11),
                    (-0.42, 0.46, 0.06), (0.0, 0.74, 0.08)):
        ball((x, 0, z), r, PLAIN)


# --- ascension: what he carries over, and who it is given to ------------------

def flame(at, size, out, mid, core, y=0.0):
    """Three tongues, one in front of the other."""
    shape = [(0, 0.78), (0.10, 0.48), (0.30, 0.30), (0.36, 0.02), (0.24, -0.28), (0, -0.40),
             (-0.24, -0.28), (-0.36, 0.0), (-0.26, 0.24), (-0.16, 0.14), (-0.10, 0.44)]
    shape.reverse()
    for k, (colour, s, drop_) in enumerate(((out, 1.0, 0.0), (mid, 0.68, -0.09), (core, 0.38, -0.16))):
        lit(slab(turned(shape, (at[0], at[1] + drop_ * size), 0, size * s), colour, 0.16 - k * 0.03, y - k * 0.10),
            colour, 0.5)


def ember():
    flame((0.0, -0.08), 0.98, "ff5a2a", "ffa02e", "fff0a0")


def sun():
    rays((0, 0), 0.40, 0.78, 10, "ff9d2e", wide=0.13)
    ball((0, -0.05, 0), 0.44, GOLD)
    ball((-0.13, -0.40, 0.14), 0.09, LIGHT, (1.3, 0.4, 0.8))


def rush():
    for k, (x, s) in enumerate(((-0.52, 0.55), (-0.24, 0.75))):
        flame((x, -0.12), s, "ff5a2a", "ffa02e", "fff0a0", 0.15 - k * 0.1)
    block((0.22, -0.25, -0.02), (0.30, 0.30, 0.62), TEAL)
    block((0.36, -0.28, -0.36), (0.60, 0.34, 0.24), TEAL)
    block((0.34, -0.28, -0.51), (0.68, 0.38, 0.10), "7a4a2a")
    block((0.22, -0.27, 0.27), (0.38, 0.36, 0.12), WHITE)


def eyes(x, z, r=0.085, y=-0.42, iris=INK, white=WHITE):
    """A black hole, and a coal in it."""
    fire = {"9cf06a": "b8ff5a"}.get(white, "ff4a1e")
    for s in (-1, 1):
        ball((s * x, y + 0.05, z), r * 1.55, "0c080c", (1.1, 0.5, 0.95))
        lit(ball((s * x, y - 0.02, z), r * 0.62, fire, (1, 0.5, 0.8)), fire, 1.6)
        slab([(s * (x + r * 1.7), z + r * 1.5), (s * (x - r * 1.7), z + r * 0.2), (s * (x - r * 1.5), z + r * 1.1), (s * (x + r * 1.2), z + r * 2.1)][::s],
             "0c080c", 0.05, y - 0.06)


def g_bear():
    for s in (-1, 1):
        ball((s * 0.42, 0.05, 0.42), 0.19, "8a5230")
        ball((s * 0.42, -0.08, 0.41), 0.11, "e0a878", (1, 0.6, 1))
    ball((0, 0, 0), 0.56, "9c6038", (1.08, 0.8, 0.96))
    ball((0, -0.36, -0.20), 0.26, "e0b088", (1.1, 0.8, 0.85))
    ball((0, -0.56, -0.10), 0.10, INK, (1.3, 0.8, 0.9))
    eyes(0.22, 0.12)


def g_owl():
    ball((0, 0.05, -0.05), 0.56, "8a6fd0", (1.0, 0.75, 1.1))
    for s in (-1, 1):
        rod((s * 0.30, 0, 0.40), (s * 0.46, 0, 0.74), 0.13, "8a6fd0", 0.01)
        ball((s * 0.22, -0.34, 0.12), 0.25, "f3ead8", (1, 0.4, 1))
        ball((s * 0.22, -0.43, 0.12), 0.17, "0c080c", (1, 0.4, 1))
        lit(ball((s * 0.22, -0.50, 0.12), 0.075, "ffb03a", (1, 0.5, 1)), "ffb03a", 1.6)
    rod((0, -0.42, 0.02), (0, -0.62, -0.16), 0.10, ORANGE, 0.01)
    for k in range(3):
        ball((-0.18 + 0.18 * k, -0.36, -0.34), 0.09, "c9b8f0", (1, 0.5, 1))


def g_magpie():
    ball((-0.04, 0, 0.06), 0.46, "2c3458", (1, 0.85, 1))
    ball((-0.02, -0.20, -0.28), 0.36, WHITE, (1.05, 0.7, 0.8))
    rod((0.20, -0.36, 0.02), (0.66, -0.44, -0.08), 0.13, "e8a030", 0.01)
    for s in (-1, 1):
        ball((s * 0.18 - 0.02, -0.38, 0.18), 0.10, "0c080c", (1, 0.5, 1))
        lit(ball((s * 0.18, -0.44, 0.18), 0.045, "ff4a1e"), "ff4a1e", 1.6)
    coin((0.46, -0.36), 0.22, -0.50)
    rod((-0.30, 0.1, 0.30), (-0.62, 0.1, 0.60), 0.12, "3e6fc0", 0.02)


def g_ram():
    for s in (-1, 1):
        last = None
        for k in range(12):
            a = math.radians(100 - k * 34)
            r = 0.34 - k * 0.018
            p = Vector((s * (0.48 + math.cos(a) * r), -0.10 - k * 0.018, 0.12 + math.sin(a) * r))
            if last is not None:
                rod(last, p, 0.125 - k * 0.006, "e8c88a", 0.120 - k * 0.006)
            last = p
    for k in range(5):
        ball((-0.28 + k * 0.14, -0.05, 0.42 - abs(k - 2) * 0.04), 0.17, WHITE)
    ball((0, -0.08, -0.02), 0.38, "d9cdbf", (0.92, 0.85, 1.25))
    ball((0, -0.38, -0.36), 0.17, "bfae9c", (1.1, 0.8, 0.8))
    eyes(0.18, 0.08, 0.07, -0.40)


def g_cat():
    for s in (-1, 1):
        rod((s * 0.32, 0.0, 0.28), (s * 0.46, -0.02, 0.74), 0.20, "3a3550", 0.01, 6)
        rod((s * 0.33, -0.10, 0.30), (s * 0.43, -0.10, 0.60), 0.11, "e08aa8", 0.01, 6)
    ball((0, 0, 0), 0.52, "4a4468", (1.12, 0.8, 0.95))
    eyes(0.24, 0.08, 0.12, -0.40, "123020", "9cf06a")
    ball((0, -0.46, -0.14), 0.06, "e08aa8", (1.3, 0.7, 0.8))
    for s in (-1, 1):
        for k in range(2):
            rod((s * 0.16, -0.44, -0.18 - k * 0.07), (s * 0.62, -0.38, -0.14 - k * 0.14), 0.016, WHITE)


def g_hare():
    for s in (-1, 1):
        rod((s * 0.16, 0.02, 0.24), (s * 0.27, 0.06, 0.86), 0.14, "e6d2b4", 0.10)
        ball((s * 0.27, 0.06, 0.86), 0.10, "e6d2b4")
        rod((s * 0.17, -0.10, 0.28), (s * 0.265, -0.06, 0.80), 0.075, "f09ab0", 0.05)
    ball((0, 0, -0.10), 0.46, "e6d2b4", (1.05, 0.85, 1.0))
    for s in (-1, 1):
        ball((s * 0.12, -0.38, -0.27), 0.15, WHITE, (1, 0.7, 0.85))
    ball((0, -0.50, -0.18), 0.055, "e0607a")
    block((0, -0.46, -0.40), (0.12, 0.06, 0.13), WHITE)
    eyes(0.21, 0.02, 0.085)


def g_tortoise():
    ball((-0.12, 0.05, 0.05), 0.52, "4f8f4a", (1.15, 0.8, 0.85))
    for x, z in ((-0.12, 0.16), (-0.48, 0.02), (0.22, 0.04), (-0.12, -0.22)):
        wheel((x, -0.36 + abs(x + 0.12) * 0.3, z), 0.145, 0.10, "a8d070", 0.4, 6)
    for x in (-0.46, 0.20):
        block((x, -0.10, -0.44), (0.20, 0.24, 0.22), "9cc070")
    ball((0.56, -0.22, 0.10), 0.22, "b8d888", (1.1, 0.9, 0.95))
    lit(ball((0.64, -0.42, 0.16), 0.055, "ff4a1e"), "ff4a1e", 1.6)
    rod((0.30, -0.12, -0.12), (0.52, -0.20, 0.04), 0.12, "b8d888")


def g_mouse():
    for s in (-1, 1):
        ball((s * 0.42, 0.06, 0.36), 0.28, "9aa3b8", (1, 0.45, 1))
        ball((s * 0.42, -0.06, 0.35), 0.19, "f0a8b8", (1, 0.4, 1))
    ball((0, -0.02, -0.10), 0.42, "aab4c8", (1.0, 0.9, 0.95))
    ball((0, -0.42, -0.24), 0.17, "c8d0e0", (1, 0.9, 0.8))
    ball((0, -0.58, -0.20), 0.07, "e0607a")
    eyes(0.18, 0.0, 0.08)
    coin((0.40, -0.48), 0.20, -0.45)


def g_fox():
    for s in (-1, 1):
        rod((s * 0.34, 0.0, 0.24), (s * 0.50, 0.0, 0.74), 0.21, "e8702a", 0.01, 6)
        rod((s * 0.35, -0.10, 0.28), (s * 0.47, -0.10, 0.60), 0.10, "3a2430", 0.01, 6)
    ball((0, 0, 0.04), 0.50, "f0802e", (1.12, 0.8, 0.9))
    for s in (-1, 1):
        ball((s * 0.27, -0.26, -0.14), 0.24, WHITE, (1, 0.7, 0.8))
    rod((0, -0.28, -0.08), (0, -0.66, -0.22), 0.20, "f0802e", 0.06)
    ball((0, -0.68, -0.22), 0.075, INK)
    eyes(0.23, 0.12, 0.075, -0.40, INK, None)


def g_ant():
    for x, r, z in ((-0.46, 0.27, -0.06), (-0.06, 0.18, -0.06), (0.36, 0.27, 0.06)):
        ball((x, 0, z), r, "c0402a", (1.1, 0.85, 0.9))
    for k in range(3):
        x = -0.20 + k * 0.15
        rod((x, -0.12, -0.10), (x - 0.10 + 0.08 * k, -0.30, -0.30), 0.04, "7a2418")
        rod((x - 0.10 + 0.08 * k, -0.30, -0.30), (x - 0.16 + 0.12 * k, -0.32, -0.54), 0.035, "7a2418")
    for s in (0, 1):
        rod((0.42, -0.10 - s * 0.1, 0.26), (0.56 + s * 0.08, -0.14, 0.60), 0.032, "7a2418")
        ball((0.56 + s * 0.08, -0.14, 0.60), 0.055, "7a2418")
    lit(ball((0.47, -0.31, 0.10), 0.06, "ffd03a"), "ffd03a", 1.6)
    block((-0.24, -0.05, 0.27), (0.48, 0.40, 0.30), LIME)


def g_whale():
    ball((-0.10, 0, -0.10), 0.56, "3f7fd0", (1.12, 0.8, 0.78))
    ball((-0.12, -0.16, -0.30), 0.44, "cfe6ff", (1.12, 0.75, 0.50))
    rod((0.36, 0, 0.0), (0.64, 0, 0.30), 0.17, "3f7fd0", 0.08)
    for s in (-1, 1):
        ball((0.66 + s * 0.12, 0, 0.42), 0.17, "3f7fd0", (1.1, 0.4, 0.6))
    lit(ball((-0.42, -0.38, -0.02), 0.06, "8af0ff"), "8af0ff", 1.6)
    for x, h in ((-0.16, 0.0), (-0.32, -0.04), (0.0, -0.04)):
        rod((-0.16, -0.05, 0.36), (x, -0.05, 0.62 + h), 0.045, CYAN)
        ball((x, -0.05, 0.66 + h), 0.08, CYAN)


def g_moth():
    for s in (-1, 1):
        ball((s * 0.36, 0.05, 0.20), 0.35, "f0d8a0", (1, 0.22, 0.85))
        ball((s * 0.30, 0.02, -0.28), 0.25, "d8a860", (1, 0.22, 0.9))
        ball((s * 0.40, -0.06, 0.22), 0.14, "7a4ac0", (1, 0.3, 1))
        ball((s * 0.40, -0.11, 0.22), 0.06, GOLD, (1, 0.4, 1))
        rod((s * 0.05, -0.08, 0.36), (s * 0.24, -0.10, 0.70), 0.03, "8a6040", 0.015)
    ball((0, -0.10, -0.04), 0.14, "8a6040", (1, 0.9, 2.6))
    ball((0, -0.14, 0.34), 0.15, "f3ead8")
    for s in (-1, 1):
        lit(ball((s * 0.075, -0.27, 0.36), 0.05, "ff4a1e"), "ff4a1e", 1.6)


def e_flame():
    for s in (-1, 1):
        rod((s * 0.50, 0, -0.62), (-s * 0.42, 0, -0.42), 0.10, "7a4a2a")
    flame((0.0, 0.06), 0.95, "4a7cff", "56d0fa", "f0fbff")


def e_mountain():
    for at, w, h, colour, y in ((-0.32, 0.42, 0.74, "7a72a8", 0.15), (0.30, 0.46, 0.92, "958cc8", 0.0)):
        slab([(at - w, -0.52), (at + w, -0.52), (at, -0.52 + h * 1.15)], colour, 0.24, y)
        slab([(at - w * 0.36, -0.52 + h * 0.74), (at + w * 0.36, -0.52 + h * 0.74), (at, -0.51 + h * 1.15)],
             WHITE, 0.26, y - 0.03)
    for s in (-1, 1):
        lit(ball((0.30 + s * 0.12, -0.20, -0.10), 0.055, GOLD), GOLD, 1.5)


def e_moon():
    outer = [(math.cos(math.radians(a)) * 0.60, math.sin(math.radians(a)) * 0.60) for a in range(50, 311, 13)]
    inner = [(0.20 + math.cos(math.radians(a)) * 0.45, math.sin(math.radians(a)) * 0.47) for a in range(292, 67, -13)]
    slab(outer + inner, "cfd8ff", 0.22, 0.0)
    star((0.36, 0.18), 0.20, LIGHT, y=-0.1, thick=0.08)
    star((0.22, -0.24), 0.13, LIGHT, y=-0.1, thick=0.08)


def e_weaver():
    spots = [(math.cos(math.tau * k / 6 + 0.52) * 0.56, math.sin(math.tau * k / 6 + 0.52) * 0.56) for k in range(6)]
    for k, p in enumerate(spots):
        for q in (spots[(k + 1) % 6], (0, 0)):
            rod((p[0], 0.05, p[1]), (q[0], 0.05, q[1]), 0.035, "d8c8ff")
    for k, p in enumerate(spots):
        ball((p[0], -0.02, p[1]), 0.115, (GOLD, CYAN, LIME)[k % 3])
    star((0, 0), 0.28, WHITE, y=-0.14, thick=0.10)


def e_tide():
    for k, (z, colour) in enumerate(((0.18, "2348c4"), (-0.08, "3f7fe0"), (-0.34, CYAN))):
        last = None
        for j in range(15):
            x = -0.64 + j * 1.28 / 14
            p = Vector((x, -k * 0.12, z + math.sin(j * 0.95 + k * 1.3) * 0.08))
            if last is not None:
                rod(last, p, 0.13, colour)
            last = p
    coin((0.14, 0.46), 0.26, 0.1)


def e_road():
    slab([(-0.52, -0.62), (0.52, -0.62), (0.13, 0.40), (-0.13, 0.40)], "c9b48a", 0.12, 0.0)
    for k in range(4):
        w = 0.09 - k * 0.017
        z = -0.52 + k * 0.24
        slab([(-w, z), (w, z), (w * 0.8, z + 0.12), (-w * 0.8, z + 0.12)], WHITE, 0.14, -0.03)
    star((0.0, 0.58), 0.26, GOLD, y=-0.05, thick=0.12)


# --- the clan ------------------------------------------------------------------

def bones(at, size, y=0.0, colour=BONE):
    """Two of them, crossed."""
    for a in (42, -42):
        ends = turned([(0, -0.62), (0, 0.62)], at, math.radians(a), size)
        rod((ends[0][0], y, ends[0][1]), (ends[1][0], y, ends[1][1]), 0.085 * size, colour)
        for k in (-1, 1):
            for s in (-1, 1):
                p = turned([(s * 0.09, k * 0.66)], at, math.radians(a), size)[0]
                ball((p[0], y, p[1]), 0.12 * size, colour)


def tab_clan():
    rod((-0.50, 0.05, -0.78), (-0.50, 0.05, 0.80), 0.055, "7a4a2a")
    ball((-0.50, 0.05, 0.84), 0.10, GOLD)
    rod((-0.56, 0.0, 0.66), (0.60, 0.0, 0.66), 0.045, "7a4a2a")
    slab([(-0.42, -0.44), (-0.14, -0.26), (0.08, -0.52), (0.30, -0.26), (0.56, -0.44), (0.56, 0.62), (-0.42, 0.62)], RED, 0.10, 0.0)
    skull((0.07, 0.22), 0.72, -0.16)


def mark():
    wheel((0, 0, 0), 0.62, 0.16, "6a4a3a", 0.4, 20)
    wheel((0, -0.06, 0), 0.50, 0.12, "a06a48", 0.35, 20)
    skull((0, 0.03), 0.92, -0.14)


def bone():
    bones((0, 0), 1.0)


def t_reaver():
    for s in (-1, 1):
        rod((s * 0.46, 0.05 * s, -0.62), (-s * 0.34, 0.05 * s, 0.44), 0.055, "7a4a2a")
        at = (-s * 0.36, 0.46)
        shape = [(-0.06, -0.20), (0.34, -0.34), (0.44, 0.0), (0.34, 0.34), (-0.06, 0.20)]
        shape = [(at[0] - s * x, at[1] + z * 0.9) for x, z in shape]
        slab(shape if s < 0 else shape[::-1], BLADE if s < 0 else BLADE_DARK, 0.11, 0.05 * s - 0.05)


def t_digger():
    rod((0.38, 0, 0.66), (-0.12, 0, -0.10), 0.06, "7a4a2a")
    rod((0.22, 0, 0.78), (0.54, 0, 0.56), 0.055, "7a4a2a")
    slab(turned([(-0.24, 0.24), (-0.27, -0.12), (0.0, -0.50), (0.27, -0.12), (0.24, 0.24)], (-0.24, -0.28), math.radians(-34)), STEEL, 0.10, -0.05)
    for x, z, r in ((0.30, -0.56, 0.20), (0.54, -0.60, 0.13), (0.08, -0.64, 0.12)):
        ball((x, 0.05, z), r, "6b5138", (1.2, 0.8, 0.8))


def t_tracker():
    ball((0, 0, -0.16), 0.34, "7f9a5a", (1.12, 0.5, 0.92))
    for x, z, r in ((-0.44, 0.18, 0.145), (-0.17, 0.42, 0.155), (0.17, 0.42, 0.155), (0.44, 0.18, 0.145)):
        ball((x, 0, z), r, "7f9a5a", (0.95, 0.5, 1.2))
        rod((x, -0.05, z + 0.12), (x * 1.12, -0.05, z + 0.38), 0.05, BONE, 0.006)


def t_hexer():
    rod((0, 0, -0.76), (0, 0, -0.02), 0.20, "d8cdb4", 0.17, 12)
    for x, z in ((-0.16, -0.24), (0.14, -0.36), (0.02, -0.18)):
        rod((x, -0.08, z), (x, -0.08, z - 0.20), 0.055, "efe6d0", 0.035)
    flame((0.0, 0.36), 0.62, "5a3ad0", "9a7aff", "f0e8ff")
    for s in (-1, 1):
        ball((s * 0.46, 0.05, -0.60), 0.15, "d8cdb4", (1, 1, 1.4))
        flame((s * 0.46, -0.20), 0.26, "5a3ad0", "9a7aff", "f0e8ff")


def god():
    wheel((0, 0.05, 0), 0.72, 0.16, "4a4046", 0.4, 10)
    wheel((0, -0.05, 0), 0.56, 0.12, "0c080c", 0.35, 18)
    for s in (-1, 1):
        lit(slab([(s * 0.10, -0.02), (s * 0.40, 0.10), (s * 0.34, 0.24), (s * 0.10, 0.10)][::s], "ff4a1e", 0.05, -0.14), "ff4a1e", 1.5)
    for k in range(5):
        x = -0.26 + k * 0.13
        slab([(x - 0.055, -0.20), (x, -0.38), (x + 0.055, -0.20)], BONE, 0.05, -0.15)


def war():
    blade((-0.40, -0.44), -42, 1.18, 0.05)
    blade((0.40, -0.44), 42, 1.18, -0.10)
    ball((0, -0.24, 0.02), 0.12, RED)


ICONS = (
    dmg, dmg2, boss, btime, click, click2, cc, cd,
    gold, gold2, chest, chestg, elite, en, enhit, enreg,
    kill, mana, mreg, cool, xp, haste, run, cheap,
    titan, warcry, heavy, storm, fortune, autopilot, breath, rewind,
    quickstep, flurry3, flurry5, heavy4, heavyp, stormr, stormc, titanp,
    cryp, cryt, fort, forp, breathe, quickt, critm, gcrit,
    gdmg, gclick, ggold, gen, gmind, ghaste, mastery, flurry,
    tab_gear, tab_tree, tab_skills, tab_worlds, tab_bazaar, tab_looks, tab_deeds, tab_stats,
    gold_potion, xp_potion, forget, crown, lock, stardust, anvil,
    plate, plate_big,
    hat_bobble, hat_straw, hat_miner, hat_viking, hat_top, hat_crown, hat_wizard, hat_halo,
    look_outfit, look_cape, look_glove, look_trail,
    ember, sun, rush,
    g_bear, g_owl, g_magpie, g_ram, g_cat, g_hare, g_tortoise, g_mouse, g_fox, g_ant, g_whale, g_moth,
    e_flame, e_mountain, e_moon, e_weaver, e_tide, e_road,
    tab_clan, mark, bone, t_reaver, t_digger, t_tracker, t_hexer, god, war,
)


def main() -> int:
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    if not args:
        print(__doc__)
        return 2
    outdir, only = args[0], args[1:]
    base.clear_scene()
    base.build_camera_and_lights(1.12, 1.12)
    icons.light_for_icons()
    base.configure_render(outdir, (TILE, TILE))
    bpy.context.scene.cycles.samples = 32
    bpy.context.scene.view_settings.view_transform = "Standard"
    bpy.context.scene.camera.location.z -= 0.05
    for index, job in enumerate(ICONS):
        if only and job.__name__ not in only:
            continue
        props.MOOD = (lambda c: grim.text(c, tint="4a4048", share=0.40, sat=0.62, dark=0.70)) if job.__name__[:2] == "g_" else None
        job()
        if index >= ICONS.index(ember):
            # These are modelled round nothing, and as large as was handy.
            hub = bpy.data.objects.new("hub", None)
            bpy.context.scene.collection.objects.link(hub)
            for part in PARTS:
                part.parent = hub
            size = 0.60 if job in (g_ram, g_hare, g_whale) else 0.68
            hub.scale, hub.location = (size, size, size), (0, 0, 0.5 if job is not g_hare else 0.46)
            PARTS.append(hub)
        bpy.context.scene.render.filepath = os.path.join(outdir, "icon_%03d.png" % index)
        bpy.ops.render.render(write_still=True)
        base._delete(list(PARTS))
        PARTS.clear()
    print("RENDERED %d icons: %s" % (len(ICONS), " ".join(i.__name__ for i in ICONS)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
