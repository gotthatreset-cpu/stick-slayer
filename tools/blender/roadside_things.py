"""What people have left by the road: signs, lamps, walls, carts and ruins.

Four to a land, and at the bottom the things that are the same in every land:
milestones, a boss's banners, and what each kind of world adds.

The same rules as hillside_things.py: x along the road, z up, -y towards the
camera, metres, the ground at z = 0. Exported by make_models.py.
"""

import math

from mathutils import Vector  # type: ignore

import make_props as props
from hillside_shapes import *  # noqa: F401,F403
from hillside_things import HULL, METAL, flag_line

TIMBER = ("8a6a48", "7b5d3e", "94724d")
GREY_STONE = ("9d958a", "b0a89c", "8a8378", "a59c90")
DARK_IRON = "3d4250"


def board(x, y, z, long, tall, colour, way=1, turn=0.0):
    """A plank cut to a point at the end it shows the way to."""
    c, s = math.cos(turn), math.sin(turn)
    ring = [(-long * 0.42 * way, -tall / 2), (long * 0.36 * way, -tall / 2),
            (long * 0.56 * way, 0), (long * 0.36 * way, tall / 2), (-long * 0.42 * way, tall / 2)]
    front = [(x + a * c - b * s, y, z + a * s + b * c) for a, b in ring]
    back = [(a, b + 0.06, d) for a, b, d in front]
    n = len(ring)
    sheet_of(front + back, [tuple(range(n))] + [tuple(range(2 * n - 1, n - 1, -1))]
             + [(k, (k + 1) % n, n + (k + 1) % n, n + k) for k in range(n)], colour)
    # Cut into it where words would be. There are none: he cannot read either.
    for k in (-0.22, -0.05, 0.12):
        at = Vector((x + k * long * way * c, y - 0.012, z + k * long * way * s))
        block(at, (long * 0.11, 0.015, tall * 0.16), "4f3a26", turn)


def sign(rng, wood, boards, tall=1.75, snow=False):
    rod((0, 0, -0.05), (0.03, 0, tall), 0.065, wood[0], 0.055, sides=6)
    rod((0.03, 0, tall), (0.03, 0, tall + 0.10), 0.075, wood[1], 0.02, sides=6)
    for k, (way, colour) in enumerate(boards):
        z = tall - 0.22 - k * 0.36
        turn = rng.uniform(-0.09, 0.09)
        board(0.03 + way * 0.16, -0.10, z, 0.98, 0.27, colour, way, turn)
        if snow:
            snow_on(rng, 0.03 + way * 0.12, -0.09, z + 0.16, 0.80, 0.16, 0.10)


def lantern(x, y, z, light, glow, metal=DARK_IRON, size=1.0):
    """Its middle is at z."""
    s = size
    rod((x, y, z + 0.13 * s), (x, y, z + 0.27 * s), 0.17 * s, metal, 0.03 * s, sides=6)
    rod((x, y, z - 0.16 * s), (x, y, z - 0.12 * s), 0.13 * s, metal, sides=6)
    rod((x, y, z - 0.13 * s), (x, y, z + 0.14 * s), 0.10 * s, light, 0.115 * s, sides=6)
    lit(light, glow)
    for k in range(6):
        a = k * math.tau / 6
        rod((x + math.cos(a) * 0.115 * s, y + math.sin(a) * 0.115 * s, z - 0.13 * s),
            (x + math.cos(a) * 0.130 * s, y + math.sin(a) * 0.130 * s, z + 0.14 * s),
            0.012 * s, metal, sides=3)


def lamp_post(rng, wood, light, tall=1.95, glow=1.5, metal=DARK_IRON):
    """A post with an arm, and a lamp hanging from it."""
    rod((-0.30, 0, -0.05), (-0.26, 0, tall), 0.075, wood, 0.06, sides=6)
    rod((-0.36, 0, tall - 0.08), (0.34, 0, tall + 0.02), 0.045, wood, 0.035, sides=5)
    rod((-0.26, 0, tall - 0.50), (0.06, 0, tall - 0.06), 0.032, wood, sides=4)
    rod((0.26, 0, tall), (0.26, 0, tall - 0.16), 0.012, metal, sides=3)
    lantern(0.26, 0.0, tall - 0.42, light, glow, metal, 1.25)


def dry_wall(rng, long, high, colours, broken=True, y=0.0, size=0.24):
    """Stones laid on each other with nothing between them, and some gone."""
    z, course = 0.02, 0
    while z < high:
        x = -long / 2 + (course % 2) * size * 0.5
        while x < long / 2:
            wide = size * rng.uniform(0.75, 1.25)
            top = high * (1.0 - (0.75 * max(0.0, (x / long + 0.12)) ** 1.2 if broken else 0.0))
            if z < top + rng.uniform(-0.05, 0.05):
                lump(rng, (x, y + rng.uniform(-0.03, 0.03), z + size * 0.25), wide * 0.66, colours,
                     (1.15, 0.95, 0.62), 0.12, 1, rng.uniform(-0.12, 0.12))
            x += wide * 1.05
        z += size * 0.60
        course += 1


def post_rail(rng, wood, snow=False, posts=4, gone=True):
    xs = [(-1.35 + 2.7 * k / (posts - 1)) for k in range(posts)]
    for x in xs:
        rod((x, 0, -0.05), (x + rng.uniform(-0.05, 0.05), 0, rng.uniform(0.92, 1.02)), 0.075,
            rng.choice(wood), 0.06, sides=6)
        if snow:
            snow_on(rng, x, 0, 1.0, 0.24, 1.0, 0.12)
    for n, z in enumerate((0.42, 0.76)):
        for k in range(posts - 1):
            drop = gone and n == 1 and k == posts - 2
            rod((xs[k] - 0.1, -0.08, z + rng.uniform(-0.03, 0.03)),
                (xs[k + 1] + 0.1, -0.08, 0.06 if drop else z + rng.uniform(-0.03, 0.03)),
                0.045, rng.choice(wood), 0.038, sides=5)
            if snow and not drop:
                snow_on(rng, (xs[k] + xs[k + 1]) / 2, -0.08, z + 0.055, 0.75, 0.16, 0.07)


def cartwheel(x, y, z, r, rim, spoke):
    for k in range(12):
        p, q = k * math.tau / 12, (k + 1) * math.tau / 12
        rod((x + math.cos(p) * r, y, z + math.sin(p) * r),
            (x + math.cos(q) * r, y, z + math.sin(q) * r), 0.045, rim, sides=4)
    for k in range(3):
        p = k * math.pi / 3
        rod((x - math.cos(p) * r, y, z - math.sin(p) * r),
            (x + math.cos(p) * r, y, z + math.sin(p) * r), 0.026, spoke, sides=4)


# --------------------------------------------------------------------- meadow

def signpost(rng):
    sign(rng, TIMBER, ((1, "c79a5f"), (-1, "b5874e")))
    grass(rng, 10, 0.42, 0.12, 0.30, LEAF)


def stone_wall(rng):
    dry_wall(rng, 3.0, 0.72, GREY_STONE, size=0.30)
    for x, z in ((-1.1, 0.74), (-0.4, 0.76), (0.5, 0.46)):
        lump(rng, (x, -0.02, z), 0.17, MOSS, (1.6, 1, 0.45), 0.14, 1)


def hay_cart(rng):
    wood = ("94683f", "7d5632", "a87a4c")
    block((0.05, 0.05, 0.70), (1.75, 0.8, 0.09), wood[0])
    for y in (-0.36, 0.46):
        for z in (0.86, 1.02):
            block((0.05, y, z), (1.80, 0.05, 0.10), rng.choice(wood))
        for x in (-0.75, 0.05, 0.85):
            block((x, y - 0.02, 0.90), (0.07, 0.06, 0.50), wood[1])
    for _ in range(8):
        lump(rng, (rng.uniform(-0.60, 0.70), 0.05, 1.05 + rng.uniform(0.0, 0.32)),
             rng.uniform(0.30, 0.42), WHEAT, (1.35, 0.95, 0.75), 0.2, 1)
    for y in (-0.48, 0.56):
        cartwheel(0.10, y, 0.42, 0.42, "6b4a2c", wood[2])
        wheel((0.10, y, 0.42), 0.09, 0.14, wood[1], sides=6)
    for y in (-0.2, 0.3):
        rod((-0.80, y, 0.70), (-1.75, y, 0.05), 0.045, wood[1], sides=5)


def wishing_well(rng):
    for k in range(3):
        for n in range(9):
            a = (n + (k % 2) * 0.5) * math.tau / 9
            lump(rng, (math.cos(a) * 0.55, math.sin(a) * 0.55, 0.12 + k * 0.22), 0.19,
                 GREY_STONE, (1.15, 0.95, 0.66), 0.10, 1)
    rod((0, 0, 0.45), (0, 0, 0.50), 0.46, "3f6f8f", sides=9)
    for x in (-0.55, 0.55):
        rod((x, 0, 0.4), (x, 0, 1.55), 0.055, "7b5d3e", sides=5)
    rod((-0.55, 0, 1.28), (0.55, 0, 1.28), 0.045, "94724d", sides=6)
    rod((0.05, -0.03, 0.96), (0.05, -0.03, 1.28), 0.016, props.ROPE, sides=3)
    rod((0.05, -0.03, 0.74), (0.05, -0.03, 0.96), 0.105, "a17f58", 0.13, sides=7)
    for side in (-1, 1):
        for n in range(3):
            a, b = n / 3, (n + 1) / 3
            sheet_of([(-0.80, side * 0.62 * a, 2.0 - 0.56 * a), (0.80, side * 0.62 * a, 2.0 - 0.56 * a),
                      (0.80, side * 0.62 * b, 2.0 - 0.56 * b), (-0.80, side * 0.62 * b, 2.0 - 0.56 * b)],
                     [(0, 1, 2, 3)], ("b5563a", "a34a31", "c2623f")[n])


def garden(rng):
    """Three rows of somebody's dinner, with a low fence round it."""
    block((0, 0, 0.03), (2.6, 1.7, 0.10), "7a5638")
    for n, y in enumerate((-0.52, 0.0, 0.52)):
        block((0, y, 0.10), (2.4, 0.30, 0.10), "8f6845")
        for k in range(6):
            x = -1.0 + k * 0.40
            if n == 0:
                lump(rng, (x, y, 0.22), 0.15, ("7fae4c", "93c25a", "6d9a3d"), (1, 1, 0.8), 0.18, 1)
            elif n == 1:
                ball((x, y, 0.24), 0.14, "e0762a", (1.15, 1.1, 0.85), detail=1)
                rod((x, y, 0.32), (x + 0.02, y, 0.42), 0.025, "5f8f38", sides=4)
            else:
                for a in (-0.35, 0.0, 0.35):
                    rod((x, y, 0.12), (x + math.sin(a) * 0.22, y, 0.42), 0.030, "6fa042", 0.0, sides=3)
                ball((x, y, 0.16), 0.07, "d65a3c", detail=1)


# --------------------------------------------------------------------- forest

def lantern_post(rng):
    lamp_post(rng, "5d4a35", "ffd36a")
    for z in (0.12, 0.7):
        lump(rng, (-0.31, -0.05, z), 0.13, MOSS, (1.0, 1, 0.8), 0.15, 1)


def mossy_arch(rng):
    stone = ("7f8272", "8d9080", "6e7264", "989a88")
    for side in (-1, 1):
        high = 6 if side < 0 else 4
        for k in range(high):
            block((side * 0.95, 0, 0.17 + k * 0.33), (0.46 + rng.uniform(-0.04, 0.04), 0.5, 0.315),
                  rng.choice(stone), rng.uniform(-0.03, 0.03))
    for k in range(5):
        a = math.pi - k * 0.36 - 0.12
        block((math.cos(a) * 0.95, 0, 1.98 + math.sin(a) * 0.80), (0.34, 0.5, 0.44),
              rng.choice(stone), math.pi / 2 - a)
    for x, z, t in ((1.35, 0.16, 0.4), (0.45, 0.13, 0.15)):
        block((x, -0.3, z), (0.42, 0.4, 0.30), rng.choice(stone), t)
    for x, z in ((-0.95, 2.02), (0.95, 1.40), (-0.35, 2.80), (1.35, 0.36), (-1.0, 0.1)):
        lump(rng, (x, -0.02, z), 0.24, MOSS, (1.4, 1.2, 0.5), 0.16, 1)
    for k in range(6):
        x = -1.1 + 0.07 * k
        rod((x, -0.28, 1.9 - 0.05 * k), (x + rng.uniform(-0.05, 0.05), -0.30, rng.uniform(0.9, 1.5)),
            0.026, rng.choice(MOSS), 0.006, sides=3)


def wood_pile(rng):
    for row in range(3):
        for k in range(5 - row):
            x, z = -0.70 + k * 0.34 + row * 0.17, 0.17 + row * 0.29
            rod((x, -0.42, z), (x, 0.42, z), 0.165, rng.choice(("6b5038", "5d4530", "775a40")),
                sides=7)
            rod((x, -0.44, z), (x, -0.42, z), 0.130, rng.choice(("d0aa74", "c39a62")), sides=7)
    for x in (-0.98, 0.98):
        rod((x, -0.1, -0.05), (x * 1.03, -0.1, 0.95), 0.05, "7b5d3e", sides=5)
    rod((0.95, -0.50, 0.0), (0.62, -0.50, 0.78), 0.028, "a17f58", sides=5)   # the axe
    sheet_of([(0.50, -0.53, 0.66), (0.74, -0.53, 0.78), (0.67, -0.53, 0.90), (0.40, -0.53, 0.88)],
             [(0, 1, 2, 3)], "a9b2bd")


def log_rail(rng):
    post_rail(rng, ("6b5440", "5b4735", "7a624b"))
    for x in (-1.35, 0.45):
        lump(rng, (x, -0.05, 0.10), 0.18, MOSS, (1.2, 1, 0.7), 0.15, 1)


# --------------------------------------------------------------------- cliffs

def rope_rail(rng):
    tops = []
    for x in (-1.35, -0.42, 0.48, 1.38):
        tall, lean = rng.uniform(0.92, 1.05), rng.uniform(-0.07, 0.07)
        rod((x, 0, -0.05), (x + lean, 0, tall), 0.070, rng.choice(("8b6f4c", "77603f")), 0.055,
            sides=6)
        wheel((x + lean * 0.8, 0, tall * 0.84), 0.085, 0.10, props.ROPE, sides=6)
        tops.append((x + lean * 0.8, -0.07, tall * 0.84))
    for a, b in zip(tops, tops[1:]):
        a, b = Vector(a), Vector(b)
        for high in (1.0, 0.55):
            last = Vector((a.x, a.y, a.z * high))
            for k in range(1, 5):
                s = k / 4
                at = a.lerp(b, s)
                at.z = at.z * high - 0.15 * 4 * s * (1 - s)
                rod(last, at, 0.028, props.ROPE, sides=4)
                last = at


def adobe_ruin(rng):
    clay = ("d9a274", "cf9565", "e3b184", "c48857")
    for k in range(6):
        for n in range(9):
            x, z = -1.35 + n * 0.32 + (k % 2) * 0.10, 0.14 + k * 0.28
            if 0.45 < z < 1.2 and -0.45 < x < 0.12:
                continue   # the window
            if z > 1.75 - 1.55 * max(0.0, (x + 0.2) / 1.6) ** 1.3 + rng.uniform(-0.1, 0.1):
                continue
            block((x, rng.uniform(-0.02, 0.02), z), (0.315, 0.42, 0.275), rng.choice(clay),
                  rng.uniform(-0.02, 0.02))
    block((-0.17, -0.02, 1.27), (0.95, 0.46, 0.11), "7b5d3e")
    for x in (-1.1, -0.7, 0.2):
        rod((x, -0.42, 1.52), (x, 0.35, 1.52), 0.055, "8b6f4c", sides=5)
    for x, t in ((1.15, 0.5), (1.45, 0.1)):
        block((x, -0.25, 0.12), (0.31, 0.3, 0.25), rng.choice(clay), t)


def old_wagon(rng):
    """Nobody is coming back for it."""
    wood = ("8f7450", "7d6342", "a3865e")
    block((0.0, 0.05, 0.62), (1.75, 0.8, 0.10), wood[0], 0.10)
    for y in (-0.36, 0.46):
        for z in (0.80, 0.96):
            block((0.0, y, z), (1.78, 0.05, 0.12), rng.choice(wood), 0.10)
    last = None
    for k in range(3):
        x, pts = -0.62 + k * 0.62, []
        for n in range(9):
            a = math.pi * n / 8
            pts.append(Vector((x + 0.10 * math.sin(a), 0.05 - math.cos(a) * 0.42,
                               0.95 - x * 0.10 + math.sin(a) * 0.72)))
        for p, q in zip(pts, pts[1:]):
            rod(p, q, 0.026, "6b4a2c", sides=3)
        if last and k == 1:
            for n in range(8):
                sheet_of([tuple(last[n]), tuple(last[n + 1]), tuple(pts[n + 1]), tuple(pts[n])],
                         [(0, 1, 2, 3)], "e6d7b4" if n % 2 else "d8c69d")
        last = pts
    for y in (-0.48, 0.56):
        cartwheel(-0.60, y, 0.42, 0.42, "6b4a2c", wood[2])
    # One of the others came off, and lies there.
    for k in range(10):
        p, q = k * math.tau / 10, (k + 1) * math.tau / 10
        rod((1.15 + math.cos(p) * 0.42, -0.55 + math.sin(p) * 0.42, 0.07),
            (1.15 + math.cos(q) * 0.42, -0.55 + math.sin(q) * 0.42, 0.07), 0.045, "6b4a2c", sides=4)
    lump(rng, (0.66, -0.1, 0.12), 0.26, RED_ROCK[:3], (1.3, 1, 0.8), 0.15, 1)


def desert_sign(rng):
    sign(rng, ("8b6f4c", "77603f"), ((1, "d9a45c"),), 1.45)
    lump(rng, (-0.05, -0.1, 0.04), 0.20, RED_ROCK[:3], (1.5, 1, 0.6), 0.15, 1)
    # A horned skull on top, as a hint.
    ball((0.03, -0.04, 1.62), 0.13, "e6dcc8", (1.0, 0.8, 1.05), detail=1)
    ball((0.03, -0.12, 1.50), 0.075, "d8ccb4", (1.0, 0.8, 1.2), detail=1)
    for side in (-1, 1):
        block((0.03 + side * 0.055, -0.15, 1.63), (0.055, 0.03, 0.06), "3a2d22")
        rod((0.03 + side * 0.10, -0.03, 1.68), (0.03 + side * 0.27, -0.03, 1.74), 0.035, "a58a62",
            0.026, sides=5)
        rod((0.03 + side * 0.27, -0.03, 1.74), (0.03 + side * 0.31, -0.03, 1.90), 0.026, "8f7550",
            0.004, sides=5)


# ------------------------------------------------------------------- snowline

def snowy_signpost(rng):
    sign(rng, ("6f5a46", "5d4a38"), ((1, "a97f55"), (-1, "96704a")), snow=True)
    snow_on(rng, 0.03, 0, 1.86, 0.26, 1, 0.14)
    snow_on(rng, 0, 0, 0.0, 0.95, 0.7, 0.24)


def snowy_lantern(rng):
    lamp_post(rng, "5d4a3c", "ffc95e")
    snow_on(rng, 0.0, 0, 2.03, 0.72, 0.28, 0.12)
    snow_on(rng, 0.26, 0, 1.85, 0.34, 1, 0.14)
    snow_on(rng, -0.28, 0, 0.0, 0.8, 0.8, 0.26)


def snowy_fence(rng):
    post_rail(rng, ("7b6450", "6a5543", "8a725c"), True)
    snow_on(rng, 0.0, 0, 0.0, 2.9, 0.22, 0.22)


def woodcutters_hut(rng):
    """Somebody is in: the window is lit."""
    logs = ("7a5c40", "6b4f36", "876849")
    for k in range(5):
        z = 0.14 + k * 0.24
        for y in (-0.55, 0.75):
            rod((-1.05, y, z), (1.05, y, z), 0.125, rng.choice(logs), sides=6)
        for x in (-0.95, 0.95):
            rod((x, -0.68, z), (x, 0.88, z), 0.12, rng.choice(logs), sides=6)
    for y in (-0.56, 0.76):
        sheet_of([(-1.0, y, 1.28), (1.0, y, 1.28), (0, y, 2.05)], [(0, 1, 2)], logs[0])
    for side in (-1, 1):
        sheet_of([(0, -0.82, 2.14), (0, 1.0, 2.14), (side * 1.34, 1.0, 1.12),
                  (side * 1.34, -0.82, 1.12)], [(0, 1, 2, 3)], "5d4a38")
        for k in range(4):
            for n in range(3):
                s = (k + 0.5) / 4
                lump(rng, (side * 1.28 * s, -0.50 + n * 0.60, 2.16 - 0.98 * s), 0.36, DRIFT,
                     (1.0, 1.05, 0.42), 0.10, 1)
    block((-0.36, -0.69, 0.46), (0.48, 0.05, 0.86), "4b3526")
    block((0.42, -0.69, 0.72), (0.46, 0.05, 0.40), "ffcf6b")
    lit("ffcf6b", 1.4)
    block((0.42, -0.72, 0.72), (0.05, 0.03, 0.40), "4b3526")
    block((0.42, -0.72, 0.72), (0.46, 0.03, 0.05), "4b3526")
    block((0.62, 0.45, 2.05), (0.30, 0.30, 0.72), "8f8a86")
    snow_on(rng, 0.62, 0.45, 2.42, 0.40, 1, 0.12)


# -------------------------------------------------------------------- glacier

def ice_wall(rng):
    for k in range(4):
        for n in range(7):
            x, z = -1.25 + n * 0.40 + (k % 2) * 0.16, 0.15 + k * 0.29
            if z > 1.25 - 1.0 * max(0.0, (x + 0.3) / 1.7):
                continue
            block((x, 0, z), (0.385, 0.44, 0.275), rng.choice(("cfeaf6", "b5dff0", "e2f3fa",
                                                              "9fd2e8")), rng.uniform(-0.03, 0.03))
    snow_on(rng, -0.75, 0, 1.22, 1.1, 0.4, 0.16)
    snow_on(rng, 0, 0, 0.0, 2.9, 0.30, 0.26)


def ice_lantern(rng):
    """A block of ice with a light frozen into it."""
    for k in range(3):
        block((0, 0, 0.10 + k * 0.17), (0.62 - k * 0.11, 0.62 - k * 0.11, 0.165),
              rng.choice(("cfeaf6", "b5dff0", "e2f3fa")), rng.uniform(-0.05, 0.05))
    spike((0, 0, 0.55), (0.02, 0, 1.30), 0.17, ("8ff0ff", "b6f7ff", "6adcf5"), rng, 6, 0.9, 0.66)
    for side in (-1, 1):
        spike((side * 0.20, 0.05, 0.42), (side * 0.34, 0.05, 0.95), 0.075, ICE, rng, 5, 0.25)
    snow_on(rng, 0, 0, 0.0, 1.15, 0.9, 0.22)


def frozen_boat(rng):
    """How it got up here is anybody's guess."""
    wood = ("8a5f3d", "7a5233", "9c6f49")
    for k in range(4):
        for side in (-1, 1):
            pts = []
            for n in range(7):
                s = n / 6
                x = -1.4 + 2.9 * s
                wide = 0.62 * math.sin(math.pi * min(s * 0.80 + 0.2, 1.0)) ** 0.8 * (0.6 + 0.12 * k)
                z = 0.02 + k * 0.25 + 0.55 * max(0, s - 0.55) ** 1.5 * 2 + 0.28 * s
                pts.append((x, side * wide, z))
            for p, q in zip(pts, pts[1:]):
                sheet_of([p, q, (q[0], q[1] * 1.10, q[2] + 0.26), (p[0], p[1] * 1.10, p[2] + 0.26)],
                         [(0, 1, 2, 3)], wood[k % 3] if k < 3 else "c2493a")
    sheet_of([(-1.35, -0.45, 0.45), (1.0, -0.40, 0.75), (1.0, 0.40, 0.75), (-1.35, 0.45, 0.45)],
             [(0, 1, 2, 3)], "a98058")
    rod((-0.2, 0, 0.5), (-0.45, 0, 2.55), 0.055, "8b6f4c", 0.035, sides=6)
    rod((-0.62, -0.02, 1.95), (0.42, -0.02, 2.12), 0.032, "8b6f4c", sides=5)
    sheet_of([(-0.60, -0.05, 1.93), (0.40, -0.05, 2.10), (0.16, -0.05, 1.50), (-0.12, -0.05, 1.62),
              (-0.42, -0.05, 1.25)], [(0, 1, 2, 3, 4)], "e6dcc6")
    for k in range(6):
        lump(rng, (-1.35 + k * 0.55, -0.55, 0.02), rng.uniform(0.28, 0.42),
             ("e6f2f9", "cae3f2", "f4fafd"), (1.3, 0.8, 0.62), 0.12, 1)


def pennant_rope(rng):
    tops = []
    for x, tall in ((-1.40, 1.45), (0.0, 1.60), (1.40, 1.50)):
        rod((x, 0, -0.05), (x, 0, tall), 0.040, "c9a86a", 0.030, sides=5)
        snow_on(rng, x, 0, 0.0, 0.5, 0.8, 0.18)
        tops.append((x, 0.0, tall - 0.04))
    for a, b in zip(tops, tops[1:]):
        flag_line(rng, a, b, 0.20, 6, 0.20, 0.012)


# ---------------------------------------------------------------------- storm

def iron_fence(rng):
    for x in (-1.3, 0.0, 1.3):
        crag(rng, x, 0, 0.34, 1.05, SLATE, 0, 5, 0.75, 3)
        ball((x, 0, 1.12), 0.13, "6a6f80", detail=1)
    for a, b in ((-1.3, 0.0), (0.0, 1.3)):
        for z in (0.32, 0.80):
            rod((a, -0.05, z), (b, -0.05, z), 0.028, DARK_IRON, sides=4)
        for k in range(1, 5):
            x = a + (b - a) * k / 5
            lean = rng.uniform(-0.04, 0.04) + (0.22 if a == 0.0 and k in (2, 3) else 0.0)
            rod((x, -0.05, 0.12), (x + lean, -0.05, 0.98), 0.024, DARK_IRON, sides=4)
            rod((x + lean, -0.05, 0.98), (x + lean * 1.1, -0.05, 1.14), 0.042, "565d70", 0.0, sides=4)


def storm_lamp(rng):
    rod((0, 0, -0.05), (0.06, 0, 1.75), 0.060, DARK_IRON, 0.040, sides=6)
    rod((0, 0, -0.05), (0, 0, 0.22), 0.14, "4b5162", 0.08, sides=6)
    for a in range(4):
        t = a * math.pi / 6
        u = t + math.pi / 6
        rod((0.06 + 0.22 * (1 - math.cos(t)), 0, 1.75 + 0.22 * math.sin(t)),
            (0.06 + 0.22 * (1 - math.cos(u)), 0, 1.75 + 0.22 * math.sin(u)), 0.034, DARK_IRON,
            sides=5)
    rod((0.28, 0, 1.97), (0.40, 0, 1.80), 0.026, DARK_IRON, sides=4)
    lantern(0.42, 0, 1.52, "ffc04a", 1.7, DARK_IRON, 1.35)
    for x in (-0.2, 0.22):
        lump(rng, (x, -0.1, 0.02), 0.15, SLATE, (1.3, 1, 0.7), 0.16, 1)


def fallen_gate(rng):
    stone = ("6a7184", "5b6274", "7a8296", "666d80")
    for side, high in ((-1, 7), (1, 5)):
        for k in range(high):
            block((side * 1.0, 0, 0.16 + k * 0.31), (0.50 + rng.uniform(-0.05, 0.05), 0.5, 0.30),
                  rng.choice(stone), rng.uniform(-0.05, 0.05))
    block((-1.0, 0, 2.28), (0.66, 0.6, 0.16), stone[2])
    block((0.22, -0.2, 1.02), (2.0, 0.42, 0.30), stone[0], -0.88)
    for x, z in ((-0.35, 0.12), (1.5, 0.14), (0.5, 0.10)):
        lump(rng, (x, -0.35, z), 0.20, SLATE, (1.3, 1, 0.75), 0.18, 1)
    # Its gate still hangs from one hinge.
    for k in range(4):
        rod((-0.72 + k * 0.13, -0.15, 0.30 - k * 0.04), (-0.68 + k * 0.13, -0.15, 1.45 - k * 0.07),
            0.024, DARK_IRON, sides=4)
    for z in (0.5, 1.2):
        rod((-0.76, -0.15, z), (-0.28, -0.15, z - 0.12), 0.026, DARK_IRON, sides=4)


def warning_stone(rng):
    """Old, leaning, and a little alive."""
    crag(rng, 0, 0, 0.72, 1.55, ("5b6274", "6a7184", "4d5364"), 0.16, 6, 0.62, 3)
    for x, z, t in ((0.02, 1.08, 0.5), (0.10, 1.02, -0.7), (0.02, 0.80, 0.0), (0.10, 0.62, 0.8),
                    (0.0, 0.55, -0.5)):
        block((x, -0.33, z), (0.20, 0.10, 0.045), "8fd0ff", t)
        lit("8fd0ff", 1.1)
    for x in (-0.36, 0.40):
        lump(rng, (x, -0.1, 0.03), 0.18, SLATE, (1.3, 1, 0.7), 0.18, 1)


# --------------------------------------------------------------------- clouds

def balustrade(rng):
    pale = ("ece2cd", "dfd3ba", "f5eddc")
    block((0, 0, 0.07), (3.0, 0.40, 0.15), pale[1])
    block((0.0, 0, 0.86), (2.96, 0.36, 0.13), pale[2])
    for k in range(8):
        x = -1.20 + k * 0.343
        for a, b, p, q in ((0.14, 0.45, 0.060, 0.110), (0.45, 0.80, 0.110, 0.060)):
            rod((x, 0, a), (x, 0, b), p, rng.choice(pale), q, sides=6)
    for x in (-1.45, 1.45):
        block((x, 0, 0.52), (0.30, 0.42, 1.04), pale[0])
        ball((x, 0, 1.17), 0.16, GOLD[1], detail=1)


def sun_post(_rng):
    rod((0, 0, -0.05), (0, 0, 0.16), 0.24, "dfd3ba", 0.18, sides=8)
    rod((0, 0, 0.1), (0, 0, 1.35), 0.060, "ece2cd", 0.050, sides=6)
    at = Vector((0, -0.03, 1.62))
    wheel(at, 0.20, 0.09, GOLD[1], sides=12)
    for k in range(12):
        a = k * math.tau / 12
        way = Vector((math.cos(a), 0, math.sin(a)))
        rod(at + way * 0.23, at + way * (0.42 if k % 2 == 0 else 0.33), 0.045, GOLD[k % 3], 0.0,
            sides=4)
    wheel(at + Vector((0, -0.03, 0)), 0.10, 0.08, "fff0b8", sides=8)
    lit("fff0b8", 0.9)


def planter(rng):
    pale = "e6dcc8"
    for a, b, p, q in ((0.0, 0.10, 0.26, 0.26), (0.10, 0.24, 0.14, 0.12), (0.24, 0.58, 0.16, 0.42),
                       (0.58, 0.68, 0.46, 0.46)):
        rod((0, 0, a), (0, 0, b), p, pale, q, sides=8)
    rod((0, 0, 0.67), (0, 0, 0.70), 0.39, "7a5638", sides=8)
    for _ in range(14):
        a, r = rng.uniform(0, math.tau), rng.uniform(0.1, 0.46)
        tip = Vector((math.cos(a) * r, math.sin(a) * r, 0.76 + (0.5 - r) * 0.9))
        ball(tip, rng.uniform(0.09, 0.13), rng.choice(("f2be2c", "f7dc7a", "f4f0e0", "e8a23a",
             "8f9a4a")), detail=1)


def wind_chimes(_rng):
    for x in (-0.72, 0.72):
        rod((x * 1.08, 0, -0.05), (x, 0, 1.80), 0.055, "b5483a", 0.045, sides=6)
    rod((-0.98, 0, 1.78), (0.98, 0, 1.78), 0.060, "c2543f", sides=6)
    rod((-0.80, 0, 1.52), (0.80, 0, 1.52), 0.038, "b5483a", sides=5)
    for k in range(6):
        x, long = -0.50 + k * 0.20, 0.34 + 0.09 * (k % 3)
        rod((x, -0.02, 1.36), (x + 0.02, -0.02, 1.36 - long), 0.036, GOLD[k % 3], sides=6)
        rod((x, -0.02, 1.52), (x, -0.02, 1.36), 0.010, "6b4a2c", sides=3)


# ---------------------------------------------------------------------- space

def lamp_mast(rng):
    for a in (0.3, 2.4, 4.5):
        rod((math.cos(a) * 0.30, math.sin(a) * 0.3, 0), (0, 0, 0.35), 0.034, METAL, sides=4)
    rod((0, 0, 0.1), (0, 0, 1.72), 0.050, "c3c9d2", 0.038, sides=6)
    rod((0, 0, 1.70), (0.34, 0, 1.86), 0.038, "c3c9d2", sides=5)
    block((0.42, 0, 1.84), (0.40, 0.24, 0.12), HULL, -0.12)
    block((0.42, -0.03, 1.755), (0.32, 0.24, 0.06), "bff4ff", -0.12)
    lit("bff4ff", 2.0)
    block((0, -0.06, 0.78), (0.16, 0.10, 0.24), "c2683a")
    ball((0.0, 0, 1.80), 0.055, "ff6a4a", detail=1)
    lit("ff6a4a", 1.5)
    lump(rng, (-0.30, -0.1, 0.0), 0.13, MOON, (1.4, 1, 0.6), 0.15, 1)


def cargo(rng):
    for x, z, w, c in ((-0.42, 0.30, 0.78, "d9dde3"), (0.45, 0.26, 0.70, "c2683a"),
                       (-0.30, 0.83, 0.58, "3f78c0")):
        tall = 0.60 if z == 0.30 else 0.52 if z == 0.26 else 0.44
        block((x, 0, z), (w, 0.62, tall), c, rng.uniform(-0.02, 0.02))
        for e in (-1, 1):
            block((x + e * w * 0.40, 0, z), (0.07, 0.66, tall * 1.04), "4a5362")
        block((x, -0.32, z), (w * 0.26, 0.02, tall * 0.28), "ffd27a" if c != "c2683a" else HULL)
    lump(rng, (0.95, -0.1, 0.0), 0.15, MOON, (1.4, 1, 0.6), 0.15, 1)


def solar_panel(rng):
    rod((0, 0.1, -0.05), (0, 0.1, 0.80), 0.07, METAL, 0.05, sides=6)
    for k in range(4):
        for n in range(2):
            x, z, y = -0.78 + k * 0.52, 0.72 + n * 0.40, -0.16 + n * 0.22
            sheet_of([(x - 0.24, y, z - 0.18), (x + 0.24, y, z - 0.18),
                      (x + 0.24, y + 0.20, z + 0.18), (x - 0.24, y + 0.20, z + 0.18)],
                     [(0, 1, 2, 3)], rng.choice(("2c4f86", "35609c", "27467a")))
    for z, y in ((0.52, -0.18), (0.91, 0.03), (1.31, 0.28)):
        rod((-1.05, y, z), (1.05, y, z), 0.028, "d9dde3", sides=4)
    for x in (-1.04, -0.52, 0.0, 0.52, 1.04):
        rod((x, -0.19, 0.52), (x, 0.27, 1.31), 0.024, "d9dde3", sides=4)
    lump(rng, (0.1, -0.05, 0.0), 0.18, MOON, (1.6, 1, 0.5), 0.15, 1)


def moon_sign(rng):
    sign(rng, ("c3c9d2", "8f949c"), ((1, "ffd27a"), (-1, "e8662c")), 1.60)
    ball((0.03, 0, 1.78), 0.085, "7ff0e0", detail=1)
    lit("7ff0e0", 1.8)
    lump(rng, (0, 0, 0.0), 0.20, MOON, (1.5, 1, 0.5), 0.15, 1)


# ----------------------------------------------------------- the same everywhere

def milestone(rng):
    """Its number is painted on by the game, on the flat face."""
    stone = ("cfc8bc", "c2baad", "dad4ca", "b7aea1")
    ring = [(-0.36, 0.0), (0.36, 0.0), (0.36, 0.62)]
    ring += [(math.cos(a) * 0.36, 0.62 + math.sin(a) * 0.34)
             for a in (k * math.pi / 8 for k in range(1, 8))]
    ring += [(-0.36, 0.62)]
    n = len(ring)
    points = [(x * 0.94, -0.22, z * 0.98) for x, z in ring] \
        + [(x * 1.06, -0.12, z * 1.02) for x, z in ring] + [(x * 1.06, 0.2, z * 1.02) for x, z in ring]
    faces = [tuple(range(n))]
    for band in range(2):
        faces += [(band * n + k, band * n + (k + 1) % n, (band + 1) * n + (k + 1) % n,
                   (band + 1) * n + k) for k in range(n)]
    obj = dapple(sheet_of(points, faces, stone[0]), stone, rng)
    obj.data.polygons[0].material_index = 2
    for x, y, size in ((-0.42, -0.14, 0.13), (0.40, -0.1, 0.15), (0.16, -0.3, 0.10)):
        lump(rng, (x, y, 0.0), size, GREY_STONE, (1.4, 1, 0.7), 0.15, 1)


def boss_banner(rng):
    """A long cloth on a spear, with teeth on it. Whoever lives here bites."""
    rod((0, 0.05, -0.05), (0, 0.05, 3.0), 0.060, "4a3a4c", 0.045, sides=6)
    rod((0, 0.05, 3.0), (0, 0.05, 3.30), 0.10, "c9ced8", 0.0, sides=4)
    rod((-0.52, 0.0, 2.82), (0.52, 0.0, 2.82), 0.040, "4a3a4c", sides=5)
    for side in (-1, 1):
        ball((side * 0.54, 0, 2.82), 0.075, GOLD[1], detail=1)
    red = ("b3263a", "c42f43", "a11f33")
    rows, cols, pts = 7, 4, []
    for r in range(rows + 1):
        for c in range(cols + 1):
            s, t = r / rows, c / cols - 0.5
            z = 2.78 - 1.72 * s - (0.22 * (1 - abs(t) * 2) if r == rows else 0.0) \
                + (0.16 if r == rows and c in (1, 3) else 0.0)
            pts.append((t * 0.88 + 0.03 * math.sin(s * 5), -0.02 - 0.06 * math.sin(s * 7 + t * 4), z))
    faces = [(r * 5 + c, r * 5 + c + 1, r * 5 + c + 6, r * 5 + c + 5)
             for r in range(rows) for c in range(cols)]
    dapple(sheet_of(pts, faces, red[0]), red, rng)
    pale = "f3e6cf"
    # A grinning mouth under two slanting eyes.
    for side in (-1, 1):
        sheet_of([(side * 0.06, -0.13, 2.30), (side * 0.30, -0.13, 2.46), (side * 0.27, -0.13, 2.26),
                  (side * 0.13, -0.13, 2.20)], [(0, 1, 2, 3)], pale)
    for k in range(6):
        x = -0.275 + k * 0.11
        high = 2.06 + 0.09 * abs(k - 2.5) / 2.5
        sheet_of([(x - 0.052, -0.13, high), (x + 0.052, -0.13, high), (x, -0.13, high - 0.17)],
                 [(0, 1, 2)], pale)
    lump(rng, (0, 0, 0.0), 0.22, ("6f6878", "7f7788", "5e5867"), (1.5, 1.2, 0.7), 0.16, 1)


def brazier(rng):
    """The flame is drawn by the game. The coals are here."""
    iron = ("4a4456", "57506a", "3d384a")
    for a in (0.5, 2.6, 4.7):
        rod((math.cos(a) * 0.34, math.sin(a) * 0.34, 0.0), (math.cos(a) * 0.10, 0, 0.72), 0.045,
            iron[0], sides=5)
    rod((0, 0, 0.62), (0, 0, 0.94), 0.15, iron[1], 0.34, sides=8)
    rod((0, 0, 0.94), (0, 0, 1.00), 0.36, iron[2], sides=8)
    for k in range(8):
        a = k * math.tau / 8
        rod((math.cos(a) * 0.34, math.sin(a) * 0.34, 0.98),
            (math.cos(a) * 0.42, math.sin(a) * 0.42, 1.15), 0.040, iron[1], 0.0, sides=4)
    for _ in range(7):
        lump(rng, (rng.uniform(-0.2, 0.2), rng.uniform(-0.2, 0.2), 1.0), 0.11,
             ("ff8a2a", "ffb13d", "d94f1c"), (1, 1, 0.8), 0.2, 1)
        lit("ff8a2a", 1.3)


def war_stakes(rng):
    for k in range(5):
        x, lean = -0.55 + k * 0.27, (k - 2) * 0.10 + rng.uniform(-0.04, 0.04)
        y = rng.uniform(-0.05, 0.05)
        rod((x, y, -0.05), (x + lean, y - 0.1, 0.80), 0.068,
            rng.choice(("6b4f3c", "5a4232", "7a5c46")), 0.055, sides=5)
        rod((x + lean, y - 0.1, 0.80), (x + lean * 1.25, y - 0.14, 1.04), 0.057, "d8c8a8", 0.0, sides=5)
    for a, b in ((0.36, 0.40), (0.42, 0.34)):
        rod((-0.62, -0.10, a), (0.68, -0.10, b), 0.03, props.ROPE, sides=4)


# --- what the kinds of world add: autumn, lantern nights, candy dusk, embers

def leaf_pile(rng):
    reds = ("d9762c", "e89a38", "b8481f", "f0b848", "a33a1c")
    lump(rng, (0, 0, 0.0), 0.50, reds, (1.15, 1.0, 0.62), 0.14)
    for _ in range(30):
        a, r = rng.uniform(0, math.tau), rng.uniform(0.5, 0.85)
        x, y, z = math.cos(a) * r, math.sin(a) * r * 0.9, 0.03
        s, t = rng.uniform(0.07, 0.11), rng.uniform(0, math.tau)
        c, d = math.cos(t) * s, math.sin(t) * s
        sheet_of([(x + c, y + d, z), (x - d * 0.6, y + c * 0.6, z + 0.03), (x - c, y - d, z),
                  (x + d * 0.6, y - c * 0.6, z + 0.02)], [(0, 1, 2, 3)], rng.choice(reds))


def gourds(rng):
    for x, y, r, colours in ((-0.22, 0.0, 0.27, ("e0762a", "c9631f")),
                             (0.26, -0.05, 0.21, ("ee9a3a", "dd8730")),
                             (0.02, -0.34, 0.14, ("d3a14a", "bd8c3a"))):
        for k in range(8):
            a = k * math.tau / 8
            ball((x + math.cos(a) * r * 0.42, y + math.sin(a) * r * 0.42, r * 0.72), r * 0.66,
                 colours[k % 2], (1, 1, 1.12), detail=1)
        rod((x, y, r * 1.30), (x + 0.05, y, r * 1.75), 0.035, "6f7a3a", 0.025, sides=4)


def paper_lantern(x, z, r, colour, trim="4a2c3a"):
    rings = []
    for k in range(6):
        a = math.pi * (k + 0.6) / 6.2
        rings.append((math.sin(a) * r, z + math.cos(a) * r * 1.05))
    for (p, a), (q, b) in zip(rings, rings[1:]):
        rod((x, 0, b), (x, 0, a), q, colour, p, sides=9)
        lit(colour, 1.35)
    for k, s in ((rings[0], 1), (rings[-1], -1)):
        rod((x, 0, k[1]), (x, 0, k[1] + s * 0.05), k[0] * 0.95, trim, sides=8)
    rod((x, 0, z - r * 1.6), (x, 0, z - r * 1.0), 0.030, "d9433f", 0.016, sides=4)


def lantern_pole(rng):
    """Two of them, one each side, for the nights."""
    rod((0, 0.05, -0.05), (0, 0.05, 2.35), 0.060, "4a3242", 0.048, sides=6)
    rod((-0.56, 0.05, 2.22), (0.56, 0.05, 2.22), 0.040, "5a3c4e", sides=5)
    for side, colour in ((-1, "ff8f4a"), (1, "ffc45a")):
        rod((side * 0.50, 0.0, 2.02), (side * 0.50, 0.03, 2.22), 0.014, "4a3242", sides=3)
        paper_lantern(side * 0.50, 1.76, 0.25, colour)
    lump(rng, (0, 0, 0.0), 0.18, ("6f6878", "7f7788", "5e5867"), (1.5, 1.2, 0.6), 0.16, 1)


def ground_lantern(_rng):
    for k, w in enumerate((0.46, 0.38)):
        block((0, 0, 0.05 + k * 0.08), (w, w, 0.08), ("6f6878", "7f7788")[k])
    lantern(0, 0, 0.44, "ffcf6b", 1.5, "4a4456", 1.5)
    ball((0, 0, 0.87), 0.06, GOLD[1], detail=1)


def candy_tree(rng):
    """Sugar, by the look of it. He has not tried."""
    rod((0, 0, -0.05), (0.06, 0, 1.35), 0.13, "c98aa8", 0.09, sides=6)
    for x, z in ((-0.5, 1.8), (0.55, 1.75)):
        rod((0.04, 0, 1.1), (x, 0, z), 0.06, "c98aa8", 0.03, sides=5)
    crown(rng, 0.0, 0, 2.05, 1.0, ("ff9ccb", "ffb6d9", "f585bb", "ffd0e6"), 7)
    for _ in range(12):
        a, r = rng.uniform(0, math.tau), rng.uniform(0.3, 0.85)
        ball((math.cos(a) * r, math.sin(a) * r, 2.05 + 0.75 * math.sqrt(1 - (r * 0.95) ** 2)), 0.08,
             rng.choice(("fff3b0", "a8f0e0", "ffffff")), detail=1)


def candy_bloom(rng):
    for x, tall, r, c, d in ((-0.26, 0.52, 0.17, "ff8fc4", "ffffff"),
                             (0.10, 0.80, 0.21, "9fe8e0", "ffffff"),
                             (0.40, 0.44, 0.14, "ffd56a", "ff8fc4")):
        rod((x, 0, -0.03), (x, 0, tall), 0.024, "f4eef6", sides=4)
        at = Vector((x, -0.05, tall + r * 0.7))
        for k in range(10):
            a, b = k * math.tau / 10, (k + 1) * math.tau / 10
            sheet_of([tuple(at)] + [(at.x + math.cos(q) * r, at.y, at.z + math.sin(q) * r)
                                    for q in (a, b)], [(0, 1, 2)], c if k % 2 else d)
        rod((x, 0.04, tall + r * 0.7), (x, -0.045, tall + r * 0.7), r * 0.98, c, sides=10)
    grass(rng, 9, 0.5, 0.08, 0.22, ("f2a7cf", "e88bbd", "ffc4e0"))


def ember_rock(rng):
    black = ("3a3036", "463a40", "2e262b")
    for x, y, r in ((-0.22, 0.0, 0.26), (0.22, -0.05, 0.20), (0.02, 0.1, 0.32)):
        lump(rng, (x, y, r * 0.35), r, black, (1.25, 1.0, 0.85), 0.2, 1)
    for _ in range(9):
        x, z = rng.uniform(-0.38, 0.38), rng.uniform(0.05, 0.30)
        block((x, -0.26, z * (1 - abs(x))), (rng.uniform(0.10, 0.22), 0.06, 0.045), "ff7a2a",
              rng.uniform(-1.2, 1.2))
        lit("ff7a2a", 1.8)


def burnt_tree(rng):
    tips = []
    rod((0, 0, -0.1), (0.05, 0, 0.95), 0.17, "2f282c", 0.12, sides=6)
    for way, size in ((Vector((-0.4, 0, 0.9)), 0.085), (Vector((0.5, 0, 0.8)), 0.080)):
        branch(rng, (0.05, 0, 0.85), way.normalized(), 0.62, size, "2f282c", 2, 0.7, tips)
    for at in tips:
        ball(at, 0.055, "ff8a3a", detail=1)
        lit("ff8a3a", 1.8)
    for z in (0.25, 0.45, 0.66):
        block((rng.uniform(-0.05, 0.08), -0.15, z), (0.06, 0.06, 0.17), "ff7a2a",
              rng.uniform(-0.3, 0.3))
        lit("ff7a2a", 1.5)
