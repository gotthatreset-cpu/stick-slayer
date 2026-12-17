"""What grows and lies about in the lands, made to be seen from above.

hillside_things.py and roadside_things.py have the larger things, modelled for a
camera that looked at them from the side. These were made for this one: full
from every side, and few triangles, because there are hundreds of them.

x along the road, z up, -y towards the near side. Metres, the ground at z = 0.
`make_land.py` exports them.
"""

import math

from mathutils import Vector  # type: ignore

import make_props as props
from hillside_shapes import *  # noqa: F401,F403
from roadside_things import DARK_IRON, GREY_STONE, lantern


def blades(rng, count, spread, low, high, colours, wide=0.045, out=0.55):
    """A tuft: each blade one folded leaf of two triangles."""
    for k in range(count):
        a = k * math.tau / count + rng.uniform(-0.4, 0.4)
        r, tall = rng.uniform(0.15, 1.0) * spread, rng.uniform(low, high)
        foot = Vector((math.cos(a) * r * 0.5, math.sin(a) * r * 0.5, -0.02))
        tip = foot + Vector((math.cos(a) * tall * out, math.sin(a) * tall * out, tall))
        mid = foot.lerp(tip, 0.5) + Vector((0, 0, tall * 0.12))
        side = Vector((-math.sin(a), math.cos(a), 0)) * wide
        sheet_of([tuple(foot - side), tuple(foot + side), tuple(mid + side * 0.9),
                  tuple(mid - side * 0.9), tuple(tip)], [(0, 1, 2, 3), (3, 2, 4)], rng.choice(colours))


def tuft_of(colours, count=7, low=0.20, high=0.40, spread=0.18, wide=0.045):
    return lambda rng: blades(rng, count, spread, low, high, colours, wide)


def flowers_of(petals, heart, leaves=LEAF, count=3, tall=0.30, size=0.095):
    """A few heads on thin stalks, over a little tuft."""
    def make(rng):
        blades(rng, 4, 0.16, 0.12, 0.22, leaves, 0.05)
        for k in range(count):
            a = k * math.tau / count + rng.uniform(-0.5, 0.5)
            r, high = rng.uniform(0.06, 0.22), tall * rng.uniform(0.7, 1.1)
            x, y = math.cos(a) * r, math.sin(a) * r
            rod((x * 0.5, y * 0.5, 0), (x, y, high), 0.012, leaves[0], sides=3)
            colour, n, pts = rng.choice(petals), 5, [(x, y, high + 0.02)]
            lean = Vector((-0.25, -0.35, 0))
            for q in range(n * 2):
                t = q * math.tau / (n * 2) + a
                far = size * (1.0 if q % 2 == 0 else 0.55)
                px, py = math.cos(t) * far, math.sin(t) * far
                pts.append((x + px, y + py, high + 0.035 - (px * lean.x + py * lean.y) * -1.0))
            sheet_of(pts, [(0, q + 1, (q + 1) % (n * 2) + 1) for q in range(n * 2)], colour)
            rod((x, y, high + 0.03), (x, y, high + 0.07), size * 0.34, heart, size * 0.18, sides=5)
    return make


def bush_of(colours, size=0.55, berries=None, snow=False):
    def make(rng):
        for k in range(5):
            a = k * math.tau / 5 + rng.uniform(-0.3, 0.3)
            r = 0.0 if k == 0 else size * 0.55
            lump(rng, (math.cos(a) * r, math.sin(a) * r, size * (0.62 if k == 0 else 0.36)),
                 size * (0.72 if k == 0 else rng.uniform(0.46, 0.60)), colours, (1, 1, 0.86), 0.16, 1)
        if berries:
            for _ in range(8):
                a, q = rng.uniform(0, math.tau), rng.uniform(0.2, 0.95)
                ball((math.cos(a) * size * 0.95 * q, math.sin(a) * size * 0.95 * q,
                      size * (1.28 - 0.75 * q)), size * 0.11, rng.choice(berries), detail=1)
        if snow:
            lump(rng, (0, 0, size * 1.10), size * 0.60, DRIFT, (1.1, 1.1, 0.42), 0.12, 1)
            lump(rng, (-size * 0.45, -size * 0.4, size * 0.72), size * 0.40, DRIFT, (1.1, 1.1, 0.4), 0.12, 1)
    return make


def round_tree(colours, bark=BARK, tall=3.6, wide=1.15, fruit=None):
    """A trunk that forks and a heap of leaves, lit from above."""
    def make(rng):
        rod((0, 0, -0.1), (0.06, 0, tall * 0.50), 0.17, bark, 0.10, sides=6)
        for a in (0.4, 2.5, 4.6):
            rod((math.cos(a) * 0.12, math.sin(a) * 0.12, 0.10),
                (math.cos(a) * 0.36, math.sin(a) * 0.36, -0.06), 0.08, bark, 0.03, sides=4)
        z = tall - wide * 0.80
        for a in (0.2, 2.4, 4.3):
            rod((0.05, 0, tall * 0.36), (math.cos(a) * wide * 0.6, math.sin(a) * wide * 0.6, z - 0.1),
                0.065, bark, 0.03, sides=4)
        lump(rng, (0, 0, z + wide * 0.22), wide * 0.80, colours, (1, 1, 0.82), 0.12, 2)
        for k in range(6):
            a = k * math.tau / 6 + rng.uniform(-0.2, 0.2)
            lump(rng, (math.cos(a) * wide * 0.66, math.sin(a) * wide * 0.66,
                       z - rng.uniform(0.0, 0.30) * wide), wide * rng.uniform(0.44, 0.56), colours,
                 (1, 1, 0.84), 0.14, 1)
        if fruit:
            for _ in range(11):
                a, q = rng.uniform(0, math.tau), rng.uniform(0.35, 1.0)
                ball((math.cos(a) * wide * q * 1.02, math.sin(a) * wide * q * 1.02,
                      z + wide * (1.0 - 1.02 * q ** 2) * 0.9), 0.085, rng.choice(fruit), detail=1)
    return make


def pine(colours, tall=4.2, wide=2.1, snow=False, tiers=4):
    return lambda rng: conifer(rng, 0, 0, tall, wide, colours, snow, tiers)


def rocks_of(colours, cap=None, size=0.42):
    """Two or three together, with moss or snow on top if there is any."""
    def make(rng):
        for x, y, r in ((0, 0, size), (size * 1.05, -size * 0.5, size * 0.60),
                        (-size * 0.85, -size * 0.7, size * 0.40)):
            lump(rng, (x, y, r * 0.30), r, colours, (1.15, 1.0, 0.80), 0.17, 1)
            if cap and r > size * 0.5:
                lump(rng, (x, y, r * 0.86), r * 0.62, cap, (1.15, 1.05, 0.40), 0.14, 1)
    return make


def pebble_of(colours):
    def make(rng):
        for k in range(4):
            a = k * 1.7 + rng.uniform(-0.4, 0.4)
            lump(rng, (math.cos(a) * 0.17, math.sin(a) * 0.17, 0.02), rng.uniform(0.05, 0.10),
                 colours, (1.2, 1, 0.7), 0.15, 1)
    return make


def mushrooms_of(cap, stem="efe6d2", spots="f7efe0"):
    def make(rng):
        for x, y, tall, r in ((0, 0, 0.30, 0.17), (0.22, -0.10, 0.18, 0.11), (-0.16, -0.17, 0.13, 0.08)):
            rod((x, y, -0.02), (x, y, tall), r * 0.36, stem, r * 0.26, sides=5)
            rod((x, y, tall - r * 0.12), (x, y, tall + r * 0.30), r, cap, r * 0.82, sides=7)
            rod((x, y, tall + r * 0.30), (x, y, tall + r * 0.70), r * 0.82, cap, r * 0.25, sides=7)
            if r > 0.1:
                for k in range(4):
                    a = k * math.tau / 4 + 0.4
                    ball((x + math.cos(a) * r * 0.60, y + math.sin(a) * r * 0.60, tall + r * 0.50),
                         r * 0.16, spots, (1, 1, 0.6), detail=1)
    return make


# ------------------------------------------------------------ little stories

def beehives(rng):
    for x, y, s in ((-0.45, 0.05, 1.0), (0.42, -0.10, 0.86)):
        block((x, y, 0.16 * s), (0.62 * s, 0.55 * s, 0.07), "7b5d3e")
        for a in (-1, 1):
            for b in (-1, 1):
                block((x + a * 0.24 * s, y + b * 0.20 * s, 0.07 * s), (0.07, 0.07, 0.16 * s), "6b4a2c")
        z = 0.20 * s
        for k, (r, q) in enumerate(((0.27, 0.29), (0.29, 0.28), (0.28, 0.23), (0.23, 0.14), (0.14, 0.03))):
            rod((x, y, z), (x, y, z + 0.13 * s), r * s, ("e3b64f", "d3a23c")[k % 2], q * s, sides=8)
            z += 0.13 * s
        ball((x - 0.04, y - 0.27 * s, 0.32 * s), 0.07 * s, "4a3322", (1, 0.4, 1), detail=1)
    for x, y, z in ((-0.1, -0.35, 0.80), (0.18, -0.42, 0.62), (-0.70, -0.30, 0.66)):
        ball((x, y, z), 0.045, "ffcf3a", (1.4, 0.9, 0.9), detail=1)


def hollow_stump(rng):
    for k in range(9):
        a, b = k * math.tau / 9, (k + 1) * math.tau / 9
        high = 0.62 + rng.uniform(-0.12, 0.16)
        for p, q in ((0.46, 0.40),):
            sheet_of([(math.cos(a) * p * 1.12, math.sin(a) * p * 1.12, -0.05),
                      (math.cos(b) * p * 1.12, math.sin(b) * p * 1.12, -0.05),
                      (math.cos(b) * q, math.sin(b) * q, high), (math.cos(a) * q, math.sin(a) * q, high),
                      (math.cos(b) * q * 0.72, math.sin(b) * q * 0.72, high - 0.03),
                      (math.cos(a) * q * 0.72, math.sin(a) * q * 0.72, high - 0.03)],
                     [(0, 1, 2, 3), (3, 2, 4, 5)], ("6b4a2c", "5d4229", "785638")[k % 3])
    rod((0, 0, 0.0), (0, 0, 0.34), 0.40, "3a281b", sides=9)
    for a in (0.6, 2.2, 3.9, 5.4):
        rod((math.cos(a) * 0.40, math.sin(a) * 0.40, 0.14), (math.cos(a) * 0.85, math.sin(a) * 0.80, -0.06),
            0.11, BARK, 0.04, sides=5)
    toadstool(0.50, -0.30, 0.18, 0.12, "d6493a", False)
    toadstool(0.66, -0.12, 0.12, 0.08, "d6493a", False)
    lump(rng, (-0.25, -0.28, 0.60), 0.16, MOSS, (1.4, 1, 0.5), 0.15, 1)


def campfire(rng):
    for k in range(9):
        a = k * math.tau / 9
        lump(rng, (math.cos(a) * 0.42, math.sin(a) * 0.42, 0.06), 0.13, GREY_STONE, (1, 1, 0.8), 0.14, 1)
    for a in (0.3, 1.4, 2.5):
        rod((math.cos(a) * 0.34, math.sin(a) * 0.34, 0.05), (-math.cos(a) * 0.10, -math.sin(a) * 0.10, 0.30),
            0.060, "5d4229", sides=5)
    for x, y, h, w, c in ((0, 0, 0.62, 0.17, "ff8a2a"), (-0.10, 0.06, 0.40, 0.11, "e8541c"),
                          (0.10, 0.02, 0.44, 0.11, "ffb13d"), (0.0, -0.10, 0.32, 0.10, "ffe07a")):
        rod((x, y, 0.10), (x, y, 0.10 + h * 0.3), w * 0.7, c, w, sides=5)
        lit(c, 2.0)
        rod((x, y, 0.10 + h * 0.3), (x * 0.5, y * 0.5, 0.10 + h), w, c, 0.0, sides=5)
        lit(c, 2.0)
    for a, t in ((3.6, 0.5), (5.7, -0.5)):
        x, y = math.cos(a) * 1.05, math.sin(a) * 1.05
        d = Vector((-math.sin(a), math.cos(a), 0)) * 0.46
        rod((x - d.x, y - d.y, 0.16), (x + d.x, y + d.y, 0.16), 0.15, "7a5c40", sides=7)


def tent_of(cloth, shade):
    def make(rng):
        top, half, front, back = 1.25, 0.80, -0.75, 0.85
        for side in (-1, 1):
            sheet_of([(0, front - 0.08, top), (0, back, top), (side * half, back, 0), (side * half, front - 0.05, 0)],
                     [(0, 1, 2, 3)], cloth if side < 0 else shade)
            sheet_of([(0, front, top - 0.03), (side * half, front, 0), (side * 0.18, front - 0.12, 0)],
                     [(0, 1, 2)], cloth)
        sheet_of([(-half, back, 0), (half, back, 0), (0, back, top)], [(0, 1, 2)], shade)
        sheet_of([(-half * 0.9, front + 0.04, 0.01), (half * 0.9, front + 0.04, 0.01), (0, front + 0.04, top - 0.08)],
                 [(0, 1, 2)], "2a1d18")
        for y in (front - 0.10, back):
            rod((0, y, 0), (0, y, top + 0.16), 0.03, "7b5d3e", sides=4)
        for side in (-1, 1):
            rod((0, front - 0.1, top), (side * (half + 0.4), front - 0.55, 0.0), 0.012, props.ROPE, sides=3)
    return make


def scarecrow(rng):
    rod((0, 0, -0.05), (0, 0, 1.55), 0.045, "7b5d3e", sides=5)
    rod((-0.62, 0, 1.12), (0.62, 0, 1.12), 0.040, "7b5d3e", sides=5)
    block((0, 0, 0.95), (0.42, 0.26, 0.60), "4f78b8")
    for side in (-1, 1):
        block((side * 0.36, 0, 1.12), (0.36, 0.20, 0.20), "5f88c8")
        for k in range(3):
            rod((side * 0.52, 0, 1.12), (side * 0.74, (k - 1) * 0.07, 1.06 + k * 0.05), 0.018, WHEAT[0], sides=3)
    block((0.10, -0.135, 0.86), (0.14, 0.02, 0.14), "d65a3c")
    ball((0, 0, 1.46), 0.20, "e8cf94", detail=1)
    rod((0, 0, 1.56), (0, 0, 1.60), 0.36, "c99a3e", sides=9)
    rod((0, 0, 1.60), (0.05, 0, 1.92), 0.20, "c99a3e", 0.04, sides=7)


def shrine(rng):
    stone = GREY_STONE
    for k, w in enumerate((1.15, 0.90)):
        block((0, 0, 0.07 + k * 0.14), (w, w * 0.85, 0.14), stone[k])
    for x in (-0.28, 0.28):
        block((x, 0.0, 0.62), (0.13, 0.44, 0.68), stone[2])
    block((0, 0.20, 0.62), (0.50, 0.10, 0.68), stone[0])
    for side in (-1, 1):
        sheet_of([(0, -0.38, 1.36), (0, 0.38, 1.36), (side * 0.62, 0.38, 0.95), (side * 0.62, -0.38, 0.95)],
                 [(0, 1, 2, 3)], "a34a31" if side > 0 else "b5563a")
    sheet_of([(-0.5, -0.30, 0.96), (0.5, -0.30, 0.96), (0, -0.30, 1.30)], [(0, 1, 2)], stone[3])
    ball((0, -0.02, 0.50), 0.14, "ffd36a", (1, 1, 1.1), detail=1)
    lit("ffd36a", 1.6)
    for x, c in ((-0.42, "e87a6a"), (0.44, "f5cf45")):
        ball((x, -0.42, 0.20), 0.08, c, detail=1)


def skull_sign(rng):
    """Turn back, if you can read. A boss lives here."""
    rod((0, 0, -0.05), (0.04, 0, 1.15), 0.065, "5d4a3a", 0.055, sides=5)
    block((0.03, -0.08, 0.82), (0.92, 0.07, 0.46), "7b5d3e", 0.06)
    pale = "f0e6d0"
    ball((0.03, -0.14, 0.88), 0.135, pale, (1.05, 0.5, 0.95), detail=1)
    block((0.03, -0.17, 0.75), (0.15, 0.07, 0.09), pale)
    for side in (-1, 1):
        block((0.03 + side * 0.055, -0.215, 0.88), (0.055, 0.03, 0.065), "3a2d22", side * 0.3)
        for a in (1, -1):
            rod((0.03 + side * 0.10, -0.15, 0.80), (0.03 + side * 0.30, -0.15, 0.80 + a * 0.10), 0.022, pale, sides=4)
    for x in (-0.22, 0.25):
        lump(rng, (x, -0.1, 0.02), 0.15, GREY_STONE, (1.3, 1, 0.7), 0.15, 1)


def grave_stones(rng):
    for x, y, h, t in ((-0.42, 0.1, 0.62, 0.10), (0.40, -0.10, 0.50, -0.14)):
        block((x, y, h * 0.5), (0.40, 0.13, h), "7a8296", t)
        rod((x + math.sin(t) * h * 0.5, y - 0.065, h), (x + math.sin(t) * h * 0.5, y + 0.065, h), 0.20, "7a8296", sides=8)
        block((x + math.sin(t) * 0.1, y - 0.075, h * 0.72), (0.22, 0.02, 0.05), "565d70", t)


def lily_pond(rng):
    """Water let into the grass, with a rim of stones."""
    n, ring = 13, []
    for k in range(n):
        a = k * math.tau / n
        ring.append((math.cos(a) * 1.25 * rng.uniform(0.9, 1.1), math.sin(a) * 0.85 * rng.uniform(0.9, 1.1)))
    sheet_of([(0, 0, 0.045)] + [(x, y, 0.045) for x, y in ring],
             [(0, k + 1, (k + 1) % n + 1) for k in range(n)], "4fb3d9")
    inner = [(x * 0.62 + 0.1, y * 0.62 + 0.06) for x, y in ring]
    sheet_of([(0.1, 0.06, 0.05)] + [(x, y, 0.05) for x, y in inner],
             [(0, k + 1, (k + 1) % n + 1) for k in range(n)], "6fcdea")
    for x, y in ring:
        lump(rng, (x * 1.03, y * 1.03, 0.04), rng.uniform(0.13, 0.20), GREY_STONE, (1.2, 1, 0.7), 0.15, 1)
    for x, y, r in ((-0.45, -0.1, 0.17), (0.35, 0.25, 0.14), (0.15, -0.35, 0.12)):
        rod((x, y, 0.055), (x, y, 0.065), r, "5fa042", sides=7)
        if r > 0.15:
            ball((x, y, 0.12), 0.08, "ffb3d1", (1, 1, 0.8), detail=1)


def reeds(rng):
    blades(rng, 6, 0.25, 0.5, 0.85, ("6d8f40", "5f7f36", "84a24c"), 0.03, 0.2)
    for k in range(4):
        a = k * 1.6
        x, y, z = math.cos(a) * 0.14, math.sin(a) * 0.14, 0.75 + 0.08 * k
        rod((x, y, 0), (x, y, z), 0.014, "6d8f40", sides=3)
        rod((x, y, z - 0.16), (x, y, z + 0.02), 0.042, "7a4d2c", sides=5)


def bone_pile(_rng):
    pale = "e6dcc8"
    for a, b in (((-0.4, -0.1, 0.06), (0.25, 0.15, 0.10)), ((-0.2, 0.25, 0.06), (0.35, -0.15, 0.14)),
                 ((0.0, -0.3, 0.05), (0.5, 0.1, 0.06))):
        rod(a, b, 0.045, pale, sides=5)
        for at in (a, b):
            ball(at, 0.075, pale, detail=1)
    ball((-0.1, -0.05, 0.28), 0.20, pale, (1, 0.95, 0.9), detail=1)
    for side in (-1, 1):
        block((-0.1 + side * 0.075, -0.23, 0.30), (0.08, 0.06, 0.09), "3a2d22")


def crystal_cluster(colours, glow=0.5, tall=1.0):
    def make(rng):
        for k in range(6):
            a = k * math.tau / 6 + rng.uniform(-0.2, 0.2)
            r = 0.0 if k == 0 else 0.26
            h = tall * (1.0 if k == 0 else rng.uniform(0.40, 0.68))
            lean = 0.0 if k == 0 else 0.35
            spike((math.cos(a) * r, math.sin(a) * r, -0.05),
                  (math.cos(a) * (r + h * lean), math.sin(a) * (r + h * lean), h), tall * 0.13, colours, rng, 5, glow)
    return make


def cactus(rng):
    green = ("6f9a52", "7dab5c", "5f8845")
    for a, b, r in (((0, 0, -0.05), (0, 0, 1.35), 0.17), ((0.12, 0, 0.62), (0.42, 0, 0.66), 0.10),
                    ((0.42, 0, 0.60), (0.44, 0, 1.05), 0.10), ((-0.12, 0, 0.42), (-0.36, 0, 0.46), 0.09),
                    ((-0.36, 0, 0.40), (-0.38, 0, 0.78), 0.09)):
        dapple(rod(a, b, r, green[0], r * 0.85, sides=7), green, rng)
        ball(b, r * 0.88, green[1], detail=1)
    ball((0.02, -0.05, 1.50), 0.085, "f06a9a", (1, 1, 0.8), detail=1)


def fossil(_rng):
    """Half a very old animal, still in the sand."""
    pale = "ead9b6"
    for k in range(6):
        x, r = -0.75 + k * 0.28, 0.46 - 0.05 * abs(k - 2)
        last = None
        for n in range(6):
            a = math.pi * n / 5
            at = Vector((x, math.cos(a) * r * 0.8, math.sin(a) * r))
            if last is not None:
                rod(last, at, 0.040, pale, 0.034, sides=4)
            last = at
    rod((-0.95, 0, 0.44), (0.85, 0, 0.34), 0.055, pale, 0.04, sides=5)
    ball((-1.22, -0.05, 0.28), 0.26, pale, (1.25, 0.8, 0.85), detail=1)
    for y in (-0.18, 0.12):
        block((-1.32, y - 0.06, 0.34), (0.11, 0.06, 0.10), "4a3826")


def ice_fishing(rng):
    rod((0, 0, 0.01), (0, 0, 0.035), 0.46, "2f7fa8", sides=10)
    for k in range(10):
        a = k * math.tau / 10
        lump(rng, (math.cos(a) * 0.52, math.sin(a) * 0.52, 0.03), 0.12, DRIFT, (1.2, 1, 0.7), 0.12, 1)
    block((0.95, 0.05, 0.22), (0.46, 0.40, 0.40), "a97f55")
    rod((0.78, 0, 0.45), (-0.05, 0, 1.00), 0.024, "7b5d3e", 0.012, sides=4)
    rod((-0.05, 0, 1.00), (-0.05, 0, 0.04), 0.007, "e6eef5", sides=3)
    for k, y in enumerate((-0.45, -0.65)):
        ball((0.75, y, 0.07), 0.12, ("f29a4a", "9fc6dc")[k], (1.7, 0.6, 0.6), detail=1)
        rod((0.92, y, 0.07), (1.08, y, 0.07), 0.02, ("f29a4a", "9fc6dc")[k], 0.10, sides=4)


def penguin_snowman(rng):
    for z, r in ((0.32, 0.42), (0.86, 0.30), (1.24, 0.21)):
        ball((0, 0, z), r, SNOW, detail=2)
    rod((0, -0.18, 1.24), (0, -0.46, 1.20), 0.045, "ef8a2e", 0.0, sides=5)
    for x in (-0.08, 0.08):
        ball((x, -0.18, 1.32), 0.032, "2c2a33", detail=1)
    rod((0, 0, 1.05), (0, 0, 1.13), 0.23, "c43a35", sides=9)
    for z in (0.78, 0.92):
        ball((0, -0.28, z), 0.035, "2c2a33", detail=1)
    for side in (-1, 1):
        rod((side * 0.24, 0, 0.94), (side * 0.68, -0.05, 1.22), 0.026, "5d4229", 0.012, sides=4)
    rod((0, 0, 1.40), (0, 0, 1.43), 0.27, "3a3550", sides=9)
    rod((0, 0, 1.43), (0.02, 0, 1.68), 0.18, "3a3550", sides=9)


def cloud_puff(rng):
    white = ("ffffff", "fdf3ea", "f4e6ee")
    for x, y, r in ((0, 0, 0.42), (0.42, 0.05, 0.30), (-0.40, -0.05, 0.28), (0.10, -0.30, 0.26)):
        lump(rng, (x, y, r * 0.55), r, white, (1.1, 1, 0.75), 0.07, 2)


def harp_stone(rng):
    """A ring of pale stone with light in the middle of it."""
    n, r = 14, 0.74
    for k in range(n):
        if k in (2, 3):
            continue
        a = k * math.tau / n - math.pi / 2
        block((math.cos(a) * r, 0, 0.86 + math.sin(a) * r), (0.24, 0.26, 0.36),
              ("ece2cd", "dfd3ba", "f5eddc")[k % 3], -a)
    for x in (-0.42, 0.42):
        block((x, 0, 0.12), (0.36, 0.46, 0.30), "d6c9ae")
    ball((0, 0, 0.86), 0.16, "ffe9a0", detail=1)
    lit("ffe9a0", 2.0)


def moon_flag(_rng):
    rod((0, 0, -0.05), (0, 0, 1.65), 0.032, "d9dde3", sides=5)
    sheet_of([(0.03, 0, 1.60), (0.85, -0.06, 1.58), (0.83, 0.02, 1.08), (0.03, 0, 1.10)], [(0, 1, 2, 3)], "a875ff")
    sheet_of([(0.30, -0.045, 1.24), (0.44, -0.055, 1.48), (0.58, -0.045, 1.24)], [(0, 1, 2)], "ffd24a")


def crater(rng):
    n = 11
    rings = ((0.55, 0.02), (0.86, 0.20), (1.25, -0.03))
    pts = [(0, 0, 0.015)]
    for r, z in rings:
        pts += [(math.cos(k * math.tau / n) * r * rng.uniform(0.94, 1.06),
                 math.sin(k * math.tau / n) * r * rng.uniform(0.94, 1.06), z) for k in range(n)]
    tones = ("5a5266", "6b6278", "c0b6c8", "ada2b6")
    sheet_of([pts[0]] + pts[1:n + 1], [(0, k + 1, (k + 1) % n + 1) for k in range(n)], tones[0])
    for band in range(2):
        at = 1 + band * n
        dapple(sheet_of(pts[at:at + 2 * n], [(k, (k + 1) % n, n + (k + 1) % n, n + k) for k in range(n)],
                        tones[1]), (tones[1], tones[0]) if band == 0 else (tones[2], tones[3]), rng)


def glow_fern(rng):
    blades(rng, 8, 0.22, 0.30, 0.55, ("3fbfae", "2f9f95", "62dccb"), 0.05)
    for k in range(4):
        a = k * 1.57 + 0.4
        ball((math.cos(a) * 0.26, math.sin(a) * 0.26, 0.46 + 0.05 * (k % 2)), 0.05, "b6fff0", detail=1)
        lit("b6fff0", 2.0)


# -------------------------------------------------------------- down below

def sky_isle(grass, rock, tree=None):
    """Another island, far under this one."""
    def make(rng):
        n, rings = 12, ((1.0, 0.0), (1.06, -0.35), (0.72, -1.3), (0.40, -2.2), (0.12, -3.1))
        pts = []
        for r, z in rings:
            for k in range(n):
                q = r * rng.uniform(0.88, 1.12)
                pts.append((math.cos(k * math.tau / n) * 3.2 * q, math.sin(k * math.tau / n) * 2.5 * q,
                            z * rng.uniform(0.9, 1.1)))
        dapple(sheet_of([(0, 0, 0.25)] + pts[:n], [(0, k + 1, (k + 1) % n + 1) for k in range(n)], grass[0]), grass, rng)
        dapple(sheet_of(pts, [(b * n + k, b * n + (k + 1) % n, (b + 1) * n + (k + 1) % n, (b + 1) * n + k)
                              for b in range(4) for k in range(n)], rock[0]), rock, rng)
        if tree:
            for x, y, s in ((-1.2, 0.6, 1.0), (0.9, 0.9, 0.8), (1.4, -0.4, 0.6), (-0.2, -0.9, 0.55)):
                rod((x, y, 0), (x, y, 0.9 * s), 0.10 * s, BARK, sides=4)
                lump(rng, (x, y, 1.35 * s), 0.80 * s, tree, (1, 1, 0.9), 0.14, 1)
    return make


def far_cloud(rng):
    """Flat underneath and heaped on top."""
    white = ("ffffff",)
    for x, y, r in ((0, 0, 1.9), (2.0, 0.3, 1.45), (-2.1, 0.2, 1.35), (3.5, 0.0, 0.85),
                    (-3.4, -0.1, 0.80), (0.9, -1.0, 1.20), (-1.0, -1.0, 1.05)):
        lump(rng, (x, y, 0), r, white, (1.15, 0.9, 0.55), 0.06, 2)
