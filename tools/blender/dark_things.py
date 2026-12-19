"""What the dead left by the road. Seen from above, few triangles, like land_things.py:
x along the road, z up, -y towards the near side. Metres, the ground at z = 0.

Bones are pale and fires burn; everything else is nearly black, for grim.py to finish.
"""

import math

from mathutils import Vector  # type: ignore

import make_props as props
from hillside_shapes import *  # noqa: F401,F403
from roadside_things import DARK_IRON, GREY_STONE

BONE = ("cfc3a8", "b8ab8e", "e2d8c0")
TOMB = ("6a6c78", "5a5c68", "7c7e8a")
RUNE = "ff3a1e"


def head(x, y, z, size, turn=0.0):
    """A skull, looking to the near side."""
    c, s = math.cos(turn), math.sin(turn)
    at = lambda a, b, h: (x + (a * c - b * s) * size, y + (a * s + b * c) * size, z + h * size)
    ball(at(0, 0, 0.1), size, BONE[0], (0.9, 1, 0.88), detail=1)
    block(at(0, -0.55, -0.62), (size * 0.95, size * 0.7, size * 0.5), BONE[1])
    for side in (-1, 1):
        block(at(side * 0.38, -0.86, 0.02), (size * 0.42, size * 0.25, size * 0.42), "141014")


def grave(rng, x=0.0, y=0.0, kind=0, size=1.0, lean=0.0):
    h, w, c = 0.80 * size, 0.46 * size, rng.choice(TOMB)
    if kind == 1:  # a cross
        block((x, y, h * 0.60), (0.15 * size, 0.14 * size, h * 1.3), c, lean)
        block((x + math.sin(lean) * 0.3, y, h * 0.88), (0.56 * size, 0.13 * size, 0.15 * size), c, lean)
    elif kind == 2:  # a spire
        rod((x, y, 0), (x + lean * 0.8, y, h * 1.7), 0.20 * size, c, 0.07 * size, sides=4)
        rod((x + lean * 0.8, y, h * 1.7), (x + lean * 0.9, y, h * 1.95), 0.09 * size, c, 0.0, sides=4)
    else:
        block((x, y, h * 0.45), (w, 0.15 * size, h * 0.9), c, lean)
        rod((x + math.sin(lean) * h * 0.45, y - 0.075 * size, h * 0.9), (x + math.sin(lean) * h * 0.45, y + 0.075 * size, h * 0.9),
            w * 0.5, c, sides=8)
        block((x + math.sin(lean) * 0.2, y - 0.085 * size, h * 0.70), (w * 0.5, 0.02, 0.05), "2c2c34", lean)
    lump(rng, (x, y - 0.35 * size, 0.0), 0.30 * size, ("3a3230", "463c38", "302a28"), (1.0, 1.5, 0.45), 0.15, 1)


def graves(rng):
    for x, y, kind, size, lean in ((-0.85, 0.15, 0, 1.0, 0.12), (0.0, -0.10, 1, 1.05, -0.10), (0.85, 0.20, 0, 0.85, -0.18)):
        grave(rng, x, y, kind, size, lean)


def lone_grave(rng):
    grave(rng, 0, 0, rng.choice((0, 1, 2)), 1.0, rng.uniform(-0.2, 0.2))


def coffin(rng):
    """Open, and nobody in it."""
    wood = ("4a3426", "5a4030", "3c2a20")
    out = ((-0.95, -0.22), (-0.45, -0.42), (0.95, -0.24), (0.95, 0.24), (-0.45, 0.42), (-0.95, 0.22))
    n = len(out)
    low, high = [(x, y, 0.02) for x, y in out], [(x * 1.06, y * 1.08, 0.36) for x, y in out]
    dapple(sheet_of(low + high, [(k, (k + 1) % n, (k + 1) % n + n, k + n) for k in range(n)]
                    + [((k + 1) % n, k, k + n, (k + 1) % n + n) for k in range(n)], wood[0]), wood, rng)
    sheet_of([(x * 0.98, y * 0.98, 0.16) for x, y in out], [tuple(range(n))], "120d10")
    lid = [(x * 1.06, y * 1.08) for x, y in out]
    top = [(x + 0.10, 0.62 + y * 0.35, 0.10 + (y + 0.45) * 0.80) for x, y in lid]
    sheet_of(top, [tuple(range(n)), tuple(reversed(range(n)))], wood[1])


def skull_stake(rng):
    for x, y, high, lean in ((-0.28, 0.05, 1.25, -0.10), (0.02, -0.05, 1.60, 0.03), (0.32, 0.08, 1.10, 0.13)):
        rod((x, y, -0.05), (x + lean, y, high), 0.045, "4a3426", 0.032, sides=5)
        head(x + lean, y - 0.02, high + 0.10, 0.17, rng.uniform(-0.4, 0.4))
    for _ in range(3):
        lump(rng, (rng.uniform(-0.4, 0.4), rng.uniform(-0.2, 0.2), 0.02), 0.13, GREY_STONE, (1.3, 1, 0.7), 0.15, 1)


def gibbet(rng):
    """An iron cage on a post, with whoever was in it still in it."""
    rod((-0.55, 0, -0.05), (-0.50, 0, 2.75), 0.085, "3c2c24", 0.065, sides=6)
    rod((-0.62, 0, 2.62), (0.52, 0, 2.70), 0.060, "3c2c24", sides=5)
    rod((-0.50, 0, 2.05), (0.0, 0, 2.62), 0.045, "3c2c24", sides=4)
    rod((0.40, 0, 2.68), (0.40, 0, 2.25), 0.018, DARK_IRON, sides=4)
    for z, r in ((2.12, 0.12), (1.92, 0.27), (1.30, 0.29), (1.12, 0.20)):
        for k in range(8):
            a, b = k * math.tau / 8, (k + 1) * math.tau / 8
            rod((0.40 + math.cos(a) * r, math.sin(a) * r, z), (0.40 + math.cos(b) * r, math.sin(b) * r, z), 0.018, DARK_IRON, sides=3)
    for k in range(8):
        a = k * math.tau / 8
        for (z0, r0), (z1, r1) in (((2.12, 0.12), (1.92, 0.27)), ((1.92, 0.27), (1.30, 0.29)), ((1.30, 0.29), (1.12, 0.20))):
            rod((0.40 + math.cos(a) * r0, math.sin(a) * r0, z0), (0.40 + math.cos(a) * r1, math.sin(a) * r1, z1), 0.017, DARK_IRON, sides=3)
    head(0.40, 0.0, 1.74, 0.13)
    rod((0.40, 0.04, 1.60), (0.42, 0.06, 1.24), 0.035, BONE[1], sides=4)
    for z in (1.52, 1.44, 1.36):
        rod((0.30, -0.04, z), (0.52, -0.04, z), 0.016, BONE[0], sides=3)


def candles(rng):
    """Somebody still comes here."""
    for k in range(7):
        a = k * 2.4
        x, y, h = math.cos(a) * 0.09 * k ** 0.6, math.sin(a) * 0.09 * k ** 0.6, rng.uniform(0.10, 0.30)
        rod((x, y, 0), (x, y, h), 0.038, "c8b894", 0.032, sides=5)
        ball((x, y, h + 0.05), 0.030, "ffb03a", (0.8, 0.8, 1.7), detail=1)
        lit("ffb03a", 2.0)
    head(0.26, -0.10, 0.10, 0.11, 0.4)


def black_pool(rng):
    """Not water."""
    n, ring = 13, []
    for k in range(n):
        a = k * math.tau / n
        ring.append((math.cos(a) * 1.30 * rng.uniform(0.85, 1.1), math.sin(a) * 0.90 * rng.uniform(0.85, 1.1)))
    sheet_of([(0, 0, 0.045)] + [(x, y, 0.045) for x, y in ring], [(0, k + 1, (k + 1) % n + 1) for k in range(n)], "3a0a10")
    sheet_of([(0.1, 0.06, 0.05)] + [(x * 0.62 + 0.1, y * 0.62 + 0.06, 0.05) for x, y in ring],
             [(0, k + 1, (k + 1) % n + 1) for k in range(n)], "5c1018")
    for x, y in ring:
        lump(rng, (x * 1.04, y * 1.04, 0.04), rng.uniform(0.12, 0.20), ("3a363c", "48444c", "2c282e"), (1.2, 1, 0.7), 0.18, 1)
    # An arm that did not make it out.
    rod((-0.35, -0.05, 0.0), (-0.25, -0.08, 0.42), 0.035, BONE[1], sides=4)
    for k in range(4):
        rod((-0.25, -0.08, 0.42), (-0.32 + k * 0.06, -0.12, 0.58), 0.014, BONE[0], 0.006, sides=3)


def obelisk(rng):
    """Older than the road. Something in it is awake."""
    black = ("2a2630", "36303c", "221e28")
    for k, w in enumerate((1.25, 0.95)):
        block((0, 0, 0.08 + k * 0.16), (w, w, 0.16), black[k])
    rod((0, 0, 0.30), (0.05, 0, 2.55), 0.42, black[0], 0.24, sides=4)
    rod((0.05, 0, 2.55), (0.05, 0, 3.0), 0.24, black[1], 0.0, sides=4)
    for k, (dx, t) in enumerate(((0.0, 0.6), (0.03, -0.6), (0.0, 0.0), (0.03, 0.8), (0.0, -0.8))):
        block((0.02 + dx, -0.36 + k * 0.022, 0.72 + k * 0.34), (0.18, 0.06, 0.05), RUNE, t)
        lit(RUNE, 1.8)
    for x in (-0.6, 0.62):
        lump(rng, (x, -0.2, 0.03), 0.18, black, (1.3, 1, 0.7), 0.18, 1)


def crypt(rng):
    stone = ("4c4a56", "5a5864", "403e4a")
    block((0, 0, 0.10), (2.4, 2.0, 0.20), stone[2])
    block((0, 0.1, 1.00), (1.9, 1.5, 1.60), stone[0])
    for side in (-1, 1):
        sheet_of([(0, -0.95, 2.55), (0, 1.05, 2.55), (side * 1.20, 1.05, 1.75), (side * 1.20, -0.95, 1.75)], [(0, 1, 2, 3), (3, 2, 1, 0)],
                 "2c2a36" if side > 0 else "363442")
        rod((side * 0.72, -0.85, 0.2), (side * 0.72, -0.85, 1.75), 0.12, stone[1], sides=6)
    sheet_of([(-1.1, -0.90, 1.78), (1.1, -0.90, 1.78), (0, -0.90, 2.50)], [(0, 1, 2)], stone[1])
    block((0, -0.68, 0.85), (0.70, 0.08, 1.30), "0c0a10")
    ball((0, -0.75, 0.95), 0.07, RUNE, detail=1)
    lit(RUNE, 1.6)
    block((0, 0.1, 2.75), (0.10, 0.10, 0.55), stone[1])
    block((0, 0.1, 2.85), (0.36, 0.09, 0.09), stone[1])
    head(0, -0.93, 2.08, 0.16)


def ribs(rng):
    """Something enormous lay down here."""
    for k in range(6):
        x, h = -1.5 + k * 0.6, 1.25 - abs(k - 2.4) * 0.16
        for side in (-1, 1):
            pts = [(x, side * 0.12, 0.10), (x + 0.04, side * 0.75, 0.42 * h), (x + 0.02, side * 0.72, 0.95 * h), (x, side * 0.28, 1.30 * h)]
            for a, b, r0, r1 in zip(pts, pts[1:], (0.085, 0.075, 0.055), (0.075, 0.055, 0.012)):
                rod(a, b, r0, rng.choice(BONE), r1, sides=5)
    for k in range(8):
        ball((-1.8 + k * 0.48, 0, 0.10), 0.14, BONE[1], (1.1, 1, 0.8), detail=1)


def dead_hand(rng):
    """Up through the ground, and reaching."""
    rod((0, 0, -0.05), (0.03, 0, 0.28), 0.045, BONE[1], 0.04, sides=5)
    for k in range(4):
        a = -0.6 + k * 0.4
        mid = (0.03 + math.sin(a) * 0.10, -0.02, 0.40)
        rod((0.03, 0, 0.28), mid, 0.020, BONE[0], 0.016, sides=4)
        rod(mid, (0.03 + math.sin(a) * 0.17, -0.10, 0.50), 0.016, BONE[0], 0.006, sides=3)
    lump(rng, (0, 0, 0.0), 0.16, ("3a3230", "463c38"), (1.2, 1.1, 0.5), 0.2, 1)


def bones_small(rng):
    for k in range(2):
        a = rng.uniform(0, 3.1)
        x, y = rng.uniform(-0.12, 0.12), rng.uniform(-0.12, 0.12)
        rod((x - math.cos(a) * 0.14, y - math.sin(a) * 0.14, 0.03), (x + math.cos(a) * 0.14, y + math.sin(a) * 0.14, 0.04), 0.022,
            rng.choice(BONE), sides=3)
    if rng.random() < 0.5:
        head(0.1, 0.0, 0.08, 0.085, rng.uniform(-1, 1))


def red_lantern(rng):
    iron = DARK_IRON
    rod((0, 0, -0.05), (0.02, 0, 1.75), 0.055, iron, 0.040, sides=5)
    rod((0.02, 0, 1.75), (0.30, 0, 1.85), 0.030, iron, sides=4)
    rod((0.30, 0, 1.85), (0.30, 0, 1.68), 0.014, iron, sides=3)
    rod((0.30, 0, 1.40), (0.30, 0, 1.66), 0.11, "ff5a2a", 0.09, sides=6)
    lit("ff5a2a", 1.9)
    for z in (1.39, 1.67):
        rod((0.30, 0, z - 0.02), (0.30, 0, z + 0.02), 0.14, iron, sides=6)
