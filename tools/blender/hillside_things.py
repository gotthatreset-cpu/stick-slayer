"""One function for every id in data/hillside.json, zone by zone.

x runs up-hill, z is up, and -y is towards the camera, in metres. The ground is
z = 0. Things that are buried are built about the middle instead, and roots
hang from z = 0. `rng` is seeded from the id, so a thing is the same on every
machine and nothing else changes when one is redone.
"""

import math

from mathutils import Vector  # type: ignore

import make_props as props
from hillside_shapes import *  # noqa: F401,F403


# --------------------------------------------------------------------- meadow

def oak(rng):
    rod((0, 0, -0.1), (0.05, 0, 1.6), 0.24, BARK, 0.15, sides=8)
    for x, z in ((-0.75, 2.5), (0.80, 2.4), (0.1, 2.9)):
        rod((0.04, 0, 1.4), (x, 0, z), 0.11, BARK, 0.05, sides=6)
    crown(rng, 0.0, 0, 3.15, 1.75, LEAF, 8)


def blossom(rng):
    rod((0, 0, -0.1), (-0.10, 0, 1.2), 0.16, "6a4a3c", 0.11, sides=8)
    for x, z in ((-0.75, 2.2), (0.65, 2.1), (0.0, 2.5)):
        rod((-0.1, 0, 1.1), (x, 0, z), 0.08, "6a4a3c", 0.04, sides=6)
    crown(rng, -0.05, 0, 2.65, 1.40, ("f2b6c6", "f7cdd6", "e79bb2", "fbe1e4"), 8)


def birches(rng):
    for x, y, tall, lean in ((-0.75, 0.2, 4.0, -0.2), (0.55, -0.1, 4.45, 0.25)):
        rod((x, y, -0.1), (x + lean, y, tall * 0.86), 0.10, "e9e4d8", 0.04, sides=8)
        for k in range(7):
            s = 0.10 + k * 0.09
            block((x + lean * s + rng.uniform(-0.04, 0.04), y - 0.09, tall * 0.86 * s),
                  (0.09, 0.03, 0.035), "3c352e")
        for k in range(13):
            s = 0.45 + k * 0.045
            lump(rng, (x + lean * s + rng.uniform(-0.55, 0.55) * (1.3 - s), y,
                       tall * s * 0.94), rng.uniform(0.30, 0.44),
                 ("8fb548", "a3c257", "7aa23e"), (1, 0.9, 0.85), 0.18)


def fence(rng):
    for x in (-1.35, -0.45, 0.45, 1.35):
        block((x, 0, 0.45), (0.14, 0.12, 1.15), rng.choice(("8a6a48", "7b5d3e")),
              rng.uniform(-0.06, 0.06))
    for z in (0.46, 0.80):
        for k in range(3):
            block((-0.9 + k * 0.9, -0.09, z + rng.uniform(-0.03, 0.03)),
                  (0.98, 0.05, 0.12), rng.choice(("a17f58", "94724d")),
                  rng.uniform(-0.05, 0.05))
    grass(rng, 26, 1.5, 0.2, 0.5, LEAF, y=0.2)
    for x in (-1.0, -0.1, 0.75, 1.15):
        rod((x, -0.15, 0), (x, -0.15, 0.62), 0.014, "4f7a34", sides=5)
        ball((x, -0.18, 0.64), 0.075, rng.choice(("e8c53c", "e9e4d8", "d65a3c")),
             (1, 0.6, 1), detail=1)


def windmill(rng):
    points, sides = [], 8
    for z, r in ((-0.2, 1.05), (3.6, 0.68)):
        points += [(math.cos(a) * r, math.sin(a) * r, z)
                   for a in (n * math.tau / sides for n in range(sides))]
    dapple(tube(points, sides, "e6dcc6"), ("e6dcc6", "d9cdb4", "efe7d6"), rng)
    rod((0, 0, 3.55), (0, 0, 4.45), 0.82, "a5523a", 0.05, sides=8)
    block((-0.05, -0.98, 0.55), (0.5, 0.1, 1.1), "6b4a2c")
    for z in (1.75, 2.75):
        block((0.05, -0.80 + (z - 1.7) * 0.05, z), (0.30, 0.1, 0.36), "3d4a55")
    hub = Vector((0, -1.0, 3.55))
    ball(hub, 0.14, "5b4632")
    for k in range(4):
        a = k * math.pi / 2 + 0.5
        way = Vector((math.cos(a), 0, math.sin(a)))
        side = Vector((-way.z, 0, way.x)) * 0.50
        rod(hub, hub + way * 2.5, 0.05, "6b4a2c", 0.03, sides=5)
        p, q = hub + way * 0.55, hub + way * 2.45
        sheet_of([tuple(p), tuple(q), tuple(q + side), tuple(p + side)],
                 [(0, 1, 2, 3)], "f3ead6")
        for s in (0.25, 0.5, 0.75):
            c = p.lerp(q, s) + Vector((0, -0.02, 0))
            rod(c, c + side, 0.018, "6b4a2c", sides=4)


def sunflowers(rng):
    for x, tall in ((-0.48, 0.95), (-0.08, 1.35), (0.40, 1.10)):
        rod((x, 0, -0.03), (x + 0.04, 0, tall), 0.030, "4f7a34", 0.022, sides=6)
        for s, way in ((0.35, 1), (0.55, -1)):
            at = Vector((x + 0.02, 0, tall * s))
            sheet_of([tuple(at), (at.x + way * 0.16, -0.06, at.z + 0.10),
                      (at.x + way * 0.30, 0, at.z + 0.02),
                      (at.x + way * 0.14, 0.04, at.z - 0.05)], [(0, 1, 2, 3)], "5f8f38")
        c = Vector((x + 0.04, -0.06, tall))
        for n in range(11):
            a = n * math.tau / 11
            ball(c + Vector((math.cos(a) * 0.165, 0, math.sin(a) * 0.165)), 0.062,
                 rng.choice(("f2be2c", "f6cf4a")), (1.0, 0.4, 1.0), detail=1)
        ball(c + Vector((0, -0.03, 0)), 0.115, "5b3a1e", (1, 0.5, 1))
    grass(rng, 14, 0.65, 0.15, 0.36, LEAF)


def wheat(rng):
    for k in range(17):
        x, y = -0.38 + k * 0.045, rng.uniform(-0.08, 0.08)
        top = Vector((x * 1.2 + rng.uniform(-0.03, 0.06), y, rng.uniform(0.55, 0.95)))
        rod((x, y, -0.03), top, 0.012, rng.choice(("b59a44", "9fa04a")), sides=4)
        rod(top, top + Vector((0.03, 0, 0.15)), 0.030, rng.choice(("e0bd5a", "d0a844")),
            0.008, sides=5)


def stump(rng):
    rod((0, 0, -0.05), (0, 0, 0.34), 0.30, "6b4a2c", 0.25, sides=10)
    rod((0, 0, 0.34), (0, 0, 0.36), 0.235, "d0aa74", sides=10)
    rod((0, 0, 0.36), (0, 0, 0.365), 0.14, "b98f58", sides=10)
    for a in (2.7, 3.9, 5.4, 0.4):
        rod((math.cos(a) * 0.2, math.sin(a) * 0.2, 0.08),
            (math.cos(a) * 0.50, math.sin(a) * 0.4, -0.04), 0.085, BARK, 0.03, sides=6)
    for x, z in ((0.25, 0.12), (0.30, 0.22)):
        ball((x, -0.18, z), 0.07, "d9a24a", (1.2, 0.8, 0.5), detail=1)
    grass(rng, 12, 0.5, 0.12, 0.28, LEAF)


def clover(rng):
    grass(rng, 10, 0.26, 0.10, 0.22, LEAF, thick=0.014)
    for k in range(7):
        x, z = -0.27 + k * 0.09, rng.uniform(0.10, 0.20)
        rod((x, -0.1, 0), (x, -0.1, z), 0.008, "4f7a34", sides=4)
        for a in (0.5, 2.6, 4.7):
            ball((x + math.cos(a) * 0.028, -0.12, z + math.sin(a) * 0.028), 0.030,
                 "6fa042", (1, 0.5, 1), detail=1)
    for x, z in ((-0.14, 0.27), (0.17, 0.24)):
        rod((x, -0.1, 0), (x, -0.1, z), 0.008, "4f7a34", sides=4)
        ball((x, -0.12, z), 0.040, "f0d9e6", detail=1)


def turf(rng):
    grass(rng, 26, 0.30, 0.12, 0.34, LEAF, thick=0.016)


def burrow(rng):
    """Somebody is asleep in there."""
    socket(rng, 2.0, 1.35, "2e2117")
    lump(rng, (0, 0.6, -0.42), 0.62, ("b99a5e", "a5864c"), (1.25, 0.6, 0.32), 0.16)
    fur, pale = "a98a68", "e8dccb"
    ball((-0.05, 0.1, -0.16), 0.34, fur, (1.35, 0.8, 0.85))
    ball((-0.44, -0.08, -0.20), 0.20, fur, (1.15, 0.9, 0.9))
    for y, colour in ((-0.10, pale), (0.06, fur)):
        ball((-0.26, y, -0.03), 0.13, colour, (1.6, 0.4, 0.42), 0.35)
    ball((0.40, -0.02, -0.16), 0.11, pale)
    ball((-0.62, -0.14, -0.23), 0.03, "8a5a52", detail=1)
    rod((-0.50, -0.25, -0.17), (-0.43, -0.25, -0.18), 0.012, "3a2a20", sides=4)


def stones(rng):
    for x, z, size in ((-0.42, -0.12, 0.50), (0.42, 0.18, 0.40), (0.30, -0.52, 0.28),
                       (-0.25, 0.58, 0.22), (0.86, -0.25, 0.17)):
        lump(rng, (x, 0.2, z), size, ("8c857b", "7b746b", "9a9389"),
             (1.25, 0.6, 0.85), 0.14, 2, rng.uniform(-0.3, 0.3))


def snail_shell(_rng):
    spiral(0.50, ("c9ad86", "b59669", "d8c3a2"), 2.6, 0.17)


def roots(rng):
    roots_at(rng, 5, 2.0, 0.060, ("8a6a48", "7a5b3c"))


# --------------------------------------------------------------------- forest

def tall_fir(rng):
    conifer(rng, 0.0, 0, 6.2, 2.9, FIR, tiers=7)


def dead_pine(rng):
    grey = "7d7266"
    rod((0, 0, -0.1), (0.12, 0, 4.7), 0.17, grey, 0.03, sides=7)
    for k in range(11):
        z, side = 1.1 + k * 0.32, -1 if k % 2 else 1
        long = (1.25 - k * 0.08) * rng.uniform(0.6, 1.0)
        a = Vector((0.12 * z / 4.7, 0, z))
        b = a + Vector((side * long, rng.uniform(-0.2, 0.2), -long * 0.18))
        rod(a, b, 0.045, grey, 0.010, sides=5)
        c = a.lerp(b, 0.6)
        rod(c, c + Vector((side * 0.16, 0, -0.26)), 0.018, "8fa07a", 0.004, sides=4)
    lump(rng, (0.1, -0.1, 0.0), 0.36, MOSS, (1.4, 0.8, 0.6))


def maple(rng):
    rod((0, 0, -0.1), (0.08, 0, 1.4), 0.17, BARK, 0.11, sides=8)
    for x, z in ((-0.7, 2.3), (0.75, 2.2), (0.1, 2.6)):
        rod((0.06, 0, 1.2), (x, 0, z), 0.08, BARK, 0.04, sides=6)
    crown(rng, 0.0, 0, 2.8, 1.45, ("c8762c", "d99438", "b25a26", "e0ab48"), 8)


def giant_mushrooms(rng):
    toadstool(-0.35, 0, 1.75, 0.80, "b3392c")
    toadstool(0.55, 0.1, 1.15, 0.56, "c4552f")
    toadstool(0.95, -0.2, 0.55, 0.28, "b3392c")
    toadstool(-1.00, -0.2, 0.50, 0.26, "c4552f")
    grass(rng, 18, 1.1, 0.2, 0.45, MOSS)


def fallen_tree(rng):
    rod((-1.7, 0, 0.45), (1.65, 0, 1.05), 0.36, "5d4a35", 0.28, sides=10)
    rod((-1.75, 0, 0.44), (-1.70, 0, 0.45), 0.29, "b98f5c", sides=10)
    for x, long in ((0.2, 0.8), (1.0, 0.6)):
        rod((x, 0, 0.85), (x + 0.35, -0.1, 0.9 + long), 0.08, "5d4a35", 0.03, sides=6)
    for k in range(10):
        x = -1.4 + k * 0.31
        lump(rng, (x, -0.10, 1.00 + 0.18 * x), rng.uniform(0.15, 0.25), MOSS,
             (1.5, 1.2, 0.55), 0.14, 1)
    toadstool(-0.75, -0.32, 0.62, 0.13, "c4552f", False)
    toadstool(-0.50, -0.32, 0.70, 0.10, "c4552f", False)
    lump(rng, (1.4, 0.1, 0.1), 0.40, MOSS, (1.2, 0.8, 0.9))
    grass(rng, 26, 1.7, 0.2, 0.5, MOSS)


def mossy_stump(rng):
    rod((0, 0, -0.05), (0.02, 0, 0.42), 0.34, BARK, 0.27, sides=10)
    rod((0.02, 0, 0.42), (0.02, 0, 0.44), 0.25, "b98f5c", sides=10)
    for a in (2.6, 3.7, 4.9, 5.9):
        lump(rng, (math.cos(a) * 0.28, math.sin(a) * 0.28, 0.34), 0.11, MOSS,
             (1.2, 1, 0.8), 0.15, 1)
    toadstool(0.42, -0.1, 0.22, 0.12, "b3392c")
    toadstool(-0.45, -0.1, 0.16, 0.09, "b3392c", False)
    grass(rng, 12, 0.55, 0.10, 0.24, MOSS)


def big_fern(rng):
    fern_of(rng, 0.92, 9)


def small_fern(rng):
    fern_of(rng, 0.42, 7)


def toadstools(rng):
    for x, tall, r in ((-0.13, 0.13, 0.075), (0.02, 0.20, 0.10), (0.16, 0.10, 0.06)):
        toadstool(x, 0, tall, r, "b3392c", r > 0.07)
    grass(rng, 9, 0.2, 0.06, 0.14, MOSS, thick=0.012)


def chest(rng):
    socket(rng, 1.75, 1.25, "2a2018")
    iron = "c9a24a"
    block((0, 0.2, -0.20), (0.95, 0.5, 0.42), "8a5a30")
    for k in range(6):
        arc = [math.pi * k / 6, math.pi * (k + 1) / 6]
        sheet_of([(x, 0.2 - math.cos(t) * 0.25, 0.01 + math.sin(t) * 0.22)
                  for x in (-0.475, 0.475) for t in arc], [(0, 1, 3, 2)],
                 "9a6738" if k % 2 else "7d5029")
    for x in (-0.36, 0.0, 0.36):
        block((x, -0.06, -0.20), (0.07, 0.03, 0.44), iron)
        rod((x - 0.035, 0.2, 0.23), (x + 0.035, 0.2, 0.23), 0.03, iron, sides=6)
    block((0, -0.08, -0.02), (0.15, 0.05, 0.16), "e9c25a")
    for x, z in ((-0.62, -0.42), (0.55, -0.44), (0.68, -0.38), (0.44, -0.46)):
        rod((x, 0.0, z), (x, -0.02, z + 0.02), 0.055, "e9c25a", sides=8)


def old_bones(_rng):
    pale = "cfc3aa"
    rod((-0.2, 0.1, 0.22), (0.95, 0.1, 0.06), 0.045, pale, 0.03, sides=6)
    for k in range(6):
        x = -0.05 + k * 0.17
        high = 0.20 - 0.14 * (x + 0.2)
        last = Vector((x, 0.1, high))
        for s in range(1, 6):
            a = s / 5.0 * 2.2
            at = Vector((x + 0.03 * s, 0.1 - math.sin(a) * 0.12,
                         high - (0.62 - k * 0.05) * math.sin(a * 0.72) * 0.8))
            rod(last, at, 0.026, pale, 0.020, sides=5)
            last = at
    ball((-0.58, 0.05, 0.20), 0.21, pale, (1.1, 0.8, 0.9))
    ball((-0.84, 0.02, 0.10), 0.12, pale, (1.6, 0.8, 0.7), 0.3)
    ball((-0.62, -0.13, 0.22), 0.060, "3a2d22", detail=1)
    bone((-0.75, 0.1, -0.45), (-0.25, 0.1, -0.60), 0.040, pale)
    bone((0.25, 0.1, -0.68), (0.70, 0.1, -0.62), 0.034, pale)


def deep_roots(rng):
    roots_at(rng, 7, 2.8, 0.115, ("6f5238", "7d5f42", "5f4630"))


# --------------------------------------------------------------------- cliffs

def arch(rng):
    strata(bow(rng, 1.95, 3.45, 0.62, 0.40, 12, 13, 0.14), rng)
    lump(rng, (-2.30, -0.2, 0.1), 0.50, RED_ROCK[:3], (1.2, 0.8, 0.7))


def hoodoos(rng):
    for x, y, tall, wide in ((-1.15, 0.3, 3.5, 0.95), (0.15, 0.0, 4.35, 1.10),
                             (1.35, 0.2, 2.7, 0.90)):
        sides, points = 8, []
        for s, r in ((0.0, 1.0), (0.25, 0.80), (0.48, 0.55), (0.62, 0.66), (0.74, 0.46),
                     (0.80, 0.94), (0.92, 0.88), (1.0, 0.50)):
            for n in range(sides):
                a, q = n * math.tau / sides, wide * 0.5 * r * rng.uniform(0.88, 1.12)
                points.append((x + math.cos(a) * q, y + math.sin(a) * q,
                               -0.1 + (tall + 0.1) * s + rng.uniform(-0.05, 0.05)))
        strata(tube(points, sides, RED_ROCK[0], True), rng, every=0.46)


def slabs(rng):
    for x, y, tall, wide, lean in ((-0.95, 0.3, 2.3, 1.15, -0.25),
                                   (0.2, 0.0, 3.4, 1.35, 0.3), (1.20, 0.2, 1.7, 0.95, 0.30)):
        crag(rng, x, y, wide, tall, RED_ROCK, lean, 5, 0.50, 3)
    grass(rng, 9, 1.2, 0.2, 0.45, ("a59458", "8f8048"))


def juniper(rng):
    """Blown over, and growing anyway."""
    tips = []
    rod((-0.75, 0, -0.1), (-0.45, 0, 0.7), 0.17, PALE_BARK, 0.13, sides=7)
    rod((-0.45, 0, 0.7), (0.10, 0, 1.35), 0.13, PALE_BARK, 0.09, sides=7)
    branch(rng, (0.05, 0, 1.30), Vector((0.75, 0, 0.45)).normalized(), 0.45, 0.08,
           PALE_BARK, 2, 0.5, tips)
    branch(rng, (-0.3, 0, 0.9), Vector((-0.3, 0, 0.9)).normalized(), 0.5, 0.06,
           PALE_BARK, 1, 0.6, tips)
    for at in tips:
        lump(rng, at + Vector((-0.05, 0, 0.08)), rng.uniform(0.30, 0.42),
             ("5a6b3a", "6b7c45", "4b5c32"), (1.4, 0.9, 0.55), 0.2)


def rope_bridge(rng):
    """The end of one: the posts, the ropes and the planks that are left."""
    for x, tall in ((-1.55, 1.75), (1.55, 1.95)):
        for y in (-0.25, 0.3):
            rod((x, y, -0.1), (x + 0.05, y, tall), 0.085, "7b5d3e", 0.07, sides=7)
        rod((x, -0.3, tall * 0.62), (x, 0.35, tall * 0.62), 0.05, "6b4a2c", sides=6)
        for z in (tall * 0.9, tall * 0.60):
            wheel((x + 0.03, -0.25, z), 0.10, 0.10, props.ROPE, sides=8)
    for y in (-0.25, 0.3):
        rope([(-1.52, y, 1.55), (1.58, y, 1.72)], 0.026, sag=0.42)
        rope([(-1.52, y, 1.02), (1.58, y, 1.12)], 0.030, sag=0.34)
        rope([(1.6, y, 1.8), (1.98, y, 0.0)], 0.022)
    for k in range(11):
        if k in (4, 8):
            continue
        s = (k + 0.5) / 11
        block((-1.52 + 3.1 * s, 0.02, 1.05 + 0.10 * s - 1.36 * s * (1 - s)),
              (0.19, 0.72, 0.045), rng.choice(("a17f58", "8f6d48", "94724d")),
              rng.uniform(-0.15, 0.15))
    for k in range(1, 8):
        s = k / 8
        x = -1.52 + 3.1 * s
        rope([(x, -0.25, 1.55 + 0.17 * s - 1.68 * s * (1 - s)),
              (x, -0.25, 1.02 + 0.10 * s - 1.36 * s * (1 - s))], 0.014)


def cairn(rng):
    z = 0.0
    for k, size in enumerate((0.40, 0.33, 0.27, 0.20, 0.14, 0.09)):
        lump(rng, (rng.uniform(-0.05, 0.05), 0, z + size * 0.26), size,
             ("a08a74", "8d7762", "b39c84") if k % 2 else ("a9684a", "bf7f5a", "96573c"),
             (1.05, 0.8, 0.40), 0.08, 2, rng.uniform(-0.12, 0.12))
        z += size * 0.56
    for x in (-0.46, 0.47):
        lump(rng, (x, -0.1, 0.0), 0.10, ("a08a74", "8d7762"), (1.2, 1, 0.8), 0.15, 1)


def dry_bush(rng):
    for k in range(15):
        a = math.radians(rng.uniform(18, 162))
        tip = Vector((math.cos(a), rng.uniform(-0.2, 0.2), math.sin(a) * 0.9)) \
            * rng.uniform(0.40, 0.62)
        colour = rng.choice(("a5824c", "b8945a", "8f6f40"))
        rod((0, 0, 0), tip, 0.018, colour, 0.006, sides=5)
        for s in (0.45, 0.7):
            at = tip * s
            rod(at, at + Vector((rng.choice((-1, 1)) * 0.11, 0, 0.11)), 0.010, colour,
                0.003, sides=4)
        if k % 2:
            ball(tip, 0.045, rng.choice(("c99a4c", "b5603c")), (1, 0.8, 1), detail=1)


def ram_skull(_rng):
    pale = "e6dcc8"
    ball((0.0, 0, 0.30), 0.17, pale, (1.1, 0.8, 0.9))
    rod((0.06, -0.02, 0.28), (0.30, -0.06, 0.08), 0.12, pale, 0.065, sides=7)
    ball((0.06, -0.12, 0.31), 0.048, "3a2d22", detail=1)
    ball((0.30, -0.10, 0.08), 0.026, "3a2d22", detail=1)
    for y in (-0.10, 0.10):
        at = Vector((-0.05, y, 0.42))
        for k in range(8):
            a, r = 2.0 + k * 0.58, 0.062 * (1.0 - k / 9.0)
            to = at + Vector((math.cos(a) * 0.115, y * 0.22, math.sin(a) * 0.115))
            rod(at, to, r, "a58a62" if k % 2 else "8f7550", r * 0.88, sides=7)
            at = to


def dry_grass(rng):
    grass(rng, 20, 0.26, 0.12, 0.36, ("b79f5c", "a08a4a", "c9b270"), thick=0.014)


def pebbles(rng):
    pebbles_of(rng, ("a9684a", "b98a66", "8d6a52"))


def ammonite(rng):
    socket(rng, 1.75, 1.65, "7d4a35")
    spiral(0.58, ("e0c9a0", "cdb080", "a98655"), 3.0, 0.19, True)


def dinosaur(_rng):
    """The whole animal, lying the way it fell."""
    pale, spine = "e5d6b4", []
    for k in range(25):
        s = k / 24.0
        spine.append(Vector((-1.25 + 2.95 * s, 0.1,
                             0.42 * math.sin(s * 3.4 + 0.5) - 0.51 * s ** 2 + 0.1)))
    for k, (a, b) in enumerate(zip(spine, spine[1:])):
        r = 0.060 * (1.0 - (k / 24.0) ** 1.5) + 0.012
        rod(a, b, r, pale, sides=6)
        rod(a, a + Vector((0.02, 0, r * 2.3)), r * 0.5, pale, 0.005, sides=4)
    for k in range(5, 12):
        long, last = 0.62 * math.sin((k - 3) / 10.0 * math.pi), spine[k]
        for s in range(1, 5):
            t = s / 4.0
            to = spine[k] + Vector((0.12 * t + 0.10 * t * t, -0.05 * t,
                                    -long * math.sin(t * 1.5)))
            rod(last, to, 0.030, pale, 0.022, sides=5)
            last = to
    head = spine[0] + Vector((-0.12, -0.05, 0.02))
    ball(head, 0.20, pale, (1.25, 0.7, 0.85), -0.2)
    rod(head + Vector((-0.10, 0, 0.0)), head + Vector((-0.48, 0, -0.12)), 0.14, pale,
        0.065, sides=7)
    rod(head + Vector((0.02, 0, -0.15)), head + Vector((-0.42, 0, -0.28)), 0.055, pale,
        0.035, sides=6)
    ball(head + Vector((-0.02, -0.14, 0.05)), 0.055, "6d3f2c", detail=1)
    for k in range(5):
        tooth = head + Vector((-0.16 - k * 0.07, -0.06, -0.10 - k * 0.012))
        rod(tooth, tooth + Vector((0, 0, -0.09)), 0.018, "f3ead2", 0.002, sides=4)
    for at, joints, r in (
            (spine[12], ((-0.26, -0.50), (0.06, -0.92), (-0.22, -1.02)), 0.055),
            (spine[5] + Vector((0, 0, -0.25)), ((-0.28, -0.25), (-0.10, -0.49)), 0.034)):
        last = at
        for x, z in joints:
            to = at + Vector((x, 0, z))
            bone(last, to, r, pale)
            last, r = to, r * 0.76


def gold_vein(rng):
    vein(rng, GOLD, ("6f3c2c", "7d4632"), 0.15)


# ------------------------------------------------------------------- snowline

def snowy_pine(rng):
    conifer(rng, 0.0, 0, 5.2, 2.6, SNOWY_FIR, True, 6)
    snow_on(rng, 0.0, 0, 0.0, 1.5, 0.6, 0.22)


def snowy_pines(rng):
    conifer(rng, -0.75, 0.2, 3.5, 1.7, SNOWY_FIR, True, 5)
    conifer(rng, 0.70, 0.0, 4.2, 2.0, SNOWY_FIR, True, 5)
    snow_on(rng, 0.0, 0, 0.0, 2.6, 0.4, 0.22)


def bare_tree(rng):
    rod((0, 0, -0.1), (0.05, 0, 1.2), 0.15, "6b5a4c", 0.11, sides=7)
    for x, z in ((-0.6, 0.9), (0.15, 1.0), (0.75, 0.75)):
        branch(rng, (0.05, 0, 1.15), Vector((x, 0, z)).normalized(), 0.80, 0.075,
               "6b5a4c", 2, 0.5)
    for bough in list(props.PARTS[1:]):
        # A line of snow along the top of every one.
        at = bough.location
        ball((at.x, at.y - 0.02, at.z + 0.07), 0.085, SNOW, (1.8, 1.0, 0.65), detail=1)
    snow_on(rng, 0.0, 0, 0.0, 1.3, 0.6, 0.2)


def snowy_crag(rng):
    for x, y, tall, wide, lean in ((-0.7, 0.2, 1.9, 1.5, -0.1), (0.65, 0.0, 2.75, 1.6, 0.15)):
        crag(rng, x, y, wide, tall, ("737b88", "606875", "858d99"), lean, 6, 0.62, 3)
        lump(rng, (x + lean, y, tall + 0.02), wide * 0.48, DRIFT, (1.0, 0.85, 0.42), 0.08)
        icicle_row(rng, x + lean - wide * 0.34, x + lean + wide * 0.34, y - wide * 0.34,
                   tall - 0.06, 0.55)
    snow_on(rng, 0.0, -0.1, 0.0, 3.0, 0.4, 0.28)


def snowman(rng):
    for z, r in ((0.30, 0.38), (0.82, 0.28), (1.22, 0.20)):
        lump(rng, (0, 0, z), r, DRIFT, (1.02, 1, 0.94), 0.035, 3)
    for k in range(3):
        ball((0.10, -0.28, 0.70 + k * 0.11), 0.026, "2b2a2e", detail=1)
    for x in (0.02, 0.15):
        ball((x, -0.18, 1.28), 0.028, "2b2a2e", detail=1)
    rod((0.10, -0.17, 1.21), (0.36, -0.24, 1.18), 0.036, "e0762c", 0.004, sides=6)
    for side in (-1, 1):
        a = Vector((side * 0.24, 0, 0.88))
        b = a + Vector((side * 0.34, 0, 0.22))
        rod(a, b, 0.022, BARK, 0.014, sides=5)
        for n in (-0.10, 0.10):
            rod(b, b + Vector((side * 0.08, 0, 0.08 + n)), 0.012, BARK, 0.005, sides=4)
    for k in range(14):
        a = k * math.tau / 14
        ball((math.cos(a) * 0.20, math.sin(a) * 0.20, 1.05), 0.060, "c0392f",
             (1.1, 1.1, 0.8), detail=1)
    block((0.17, -0.18, 0.90), (0.09, 0.05, 0.28), "c0392f", -0.15)
    rod((0, 0, 1.38), (0, 0, 1.41), 0.22, "2f3542", sides=12)
    rod((0, 0, 1.40), (0, 0, 1.62), 0.145, "2f3542", 0.135, sides=12)
    rod((0, 0, 1.42), (0, 0, 1.465), 0.150, "c0392f", sides=12)


def sled(rng):
    red = "b8382c"
    for y in (-0.20, 0.20):
        rope([(-0.55, y, 0.07), (0.42, y, 0.07), (0.60, y, 0.22), (0.56, y, 0.34)],
             0.028, red)
        for x in (-0.38, 0.0, 0.34):
            rod((x, y, 0.07), (x, y, 0.27), 0.022, red, sides=5)
    for y in (-0.20, 0.0, 0.20):
        block((-0.03, y, 0.29), (1.10, 0.15, 0.035), "c39a62")
    lump(rng, (-0.10, 0, 0.45), 0.26, ("6d7f52", "5d6e45"), (1.25, 0.8, 0.65), 0.08)
    for x in (-0.24, 0.06):
        rod((x, -0.23, 0.32), (x, -0.16, 0.60), 0.016, props.ROPE, sides=5)
    snow_on(rng, -0.1, -0.05, 0.62, 0.45, 0.6, 0.07)
    snow_on(rng, 0.0, -0.1, 0.0, 1.3, 0.4, 0.10)


def big_drift(rng):
    for x, r, w in ((-0.40, 0.32, 1.35), (0.15, 0.46, 1.30), (0.58, 0.26, 1.2)):
        lump(rng, (x, 0, -0.03), r, DRIFT, (w, 0.8, 0.78), 0.05, 3)
    grass(rng, 5, 0.6, 0.45, 0.66, ("9c9272", "8a8064"), thick=0.014)


def snowy_bush(rng):
    for x, z, r in ((-0.25, 0.14, 0.24), (0.24, 0.16, 0.25), (0.0, 0.26, 0.28)):
        lump(rng, (x, 0, z), r, SNOWY_FIR, (1.1, 0.8, 0.9), 0.18)
        lump(rng, (x, -0.02, z + r * 0.55), r * 0.80, DRIFT, (1.1, 0.9, 0.55), 0.10)
    for _ in range(8):
        ball((rng.uniform(-0.36, 0.36), -0.23, rng.uniform(0.08, 0.30)), 0.028,
             "c23a35", detail=1)


def snow_tuft(rng):
    grass(rng, 12, 0.22, 0.16, 0.34, ("a49a78", "8f8666"), thick=0.013)
    lump(rng, (0, -0.05, 0.0), 0.20, DRIFT, (1.35, 0.8, 0.50), 0.06)


def snow_lumps(rng):
    for x, r in ((-0.17, 0.11), (0.02, 0.15), (0.20, 0.09)):
        lump(rng, (x, 0, 0.0), r, DRIFT, (1.3, 0.9, 0.85), 0.07)


def ice_pocket(rng):
    geode(rng, ("565e6c", "4a525f", "3b424e"), ICE, 0.12, 2.1)


def trilobite(rng):
    """Head, ribs, tail."""
    socket(rng, 1.35, 1.10, "4a515d")
    tones = ("c2bba8", "aca490")
    ball((-0.38, 0.1, 0), 0.30, tones[0], (0.85, 0.6, 1.12))
    for k in range(9):
        s = k / 8.0
        x, r = -0.18 + s * 0.66, 0.30 * (1.0 - 0.72 * s ** 1.4)
        ball((x, 0.08, 0), r, tones[k % 2], (0.22, 0.6, 1.0), detail=2)
        ball((x, -0.10, 0), r * 0.36, tones[(k + 1) % 2], (0.45, 0.6, 1.0), detail=1)
    for z in (-0.16, 0.16):
        ball((-0.44, -0.10, z), 0.055, "5d5a50", detail=1)
    ball((-0.42, -0.06, 0), 0.12, tones[1], (1.2, 0.8, 0.9))


def silver_vein(rng):
    vein(rng, ("dfe6ee", "f2f6fa", "b9c4d0"), ("4a515d", "545c69"), 0.12)


# -------------------------------------------------------------------- glacier

def ice_spires(rng):
    for x, y, tall, wide, lean in (
            (-1.45, 0.3, 2.2, 0.50, -0.45), (-0.70, 0.1, 3.7, 0.62, -0.30),
            (0.15, 0.0, 4.7, 0.78, 0.10), (0.95, 0.2, 3.1, 0.60, 0.45),
            (1.50, 0.4, 1.8, 0.42, 0.55)):
        spike((x, y, -0.2), (x + lean, y, tall), wide * 0.5, ICE, rng, 6, 0.10, 0.66)
    snow_on(rng, 0.0, -0.2, 0.0, 3.6, 0.35, 0.30)


def ice_blades(rng):
    for k in range(8):
        a = math.radians(28 + k * 17.5 + rng.uniform(-4, 4))
        long = rng.uniform(1.7, 3.0) * (0.55 + 0.45 * math.sin(a))
        spike((math.cos(a) * 0.1, rng.uniform(-0.2, 0.3), -0.1),
              (math.cos(a) * long * 0.85, rng.uniform(-0.2, 0.2), math.sin(a) * long),
              rng.uniform(0.15, 0.24), ICE, rng, 5, 0.10, 0.6)
    snow_on(rng, 0.0, -0.2, 0.0, 2.4, 0.4, 0.26)


def frozen_wave(rng):
    """A breaker that stopped."""
    back = [(-2.3, 0.0), (-1.5, 0.55), (-0.7, 1.45), (0.1, 2.55), (0.9, 3.15),
            (1.65, 2.95), (2.05, 2.35)]
    hollow = [(1.6, 0.0), (1.05, 0.35), (0.75, 1.0), (0.80, 1.70), (1.20, 2.15),
              (1.65, 2.10), (1.95, 1.75)]
    n, points = len(back), []
    for line in (back, hollow):
        for y in (-0.45, 0.55):
            points += [(x + rng.uniform(-0.05, 0.05), y, z + rng.uniform(-0.05, 0.05) - 0.05)
                       for x, z in line]
    # The near face between the two lines, then over the top and the hollow.
    faces = []
    for k in range(n - 1):
        for p, q in ((0, 2), (0, 1), (2, 3)):
            a, b = p * n + k, q * n + k
            faces += [(a, a + 1, b + 1), (a, b + 1, b)]
    dapple(sheet_of(points, faces, ICE[0]), ICE, rng)
    for k in range(7):
        x, z = 1.60 + rng.uniform(-0.10, 0.40), 2.3 - k * 0.04
        rod((x, -0.5, z), (x + 0.03, -0.5, z - rng.uniform(0.4, 0.9)), 0.06,
            rng.choice(ICE), 0.003, sides=5)
    for k in range(8):
        s = k / 7
        lump(rng, (0.2 + s * 1.65, 0, 2.75 + 0.45 * math.sin(s * 2.6)), 0.17,
             (SNOW, SNOW_SHADE), (1.3, 1.4, 0.8), 0.14, 1)
    snow_on(rng, -0.3, -0.5, 0.0, 4.0, 0.3, 0.24)


def ice_arch(rng):
    dapple(bow(rng, 1.75, 2.75, 0.58, 0.40, 8, 11, 0.16), ICE, rng)
    icicle_row(rng, -0.95, 0.95, -0.2, 2.30, 1.1)
    for k in range(7):
        a = 0.55 + k * 0.34
        lump(rng, (math.cos(a) * 1.85, 0, math.sin(a) * 3.08 - 0.1), 0.26, DRIFT,
             (1.3, 1.1, 0.6), 0.10, 1)


def seracs(rng):
    for x, y, tall, wide, lean in ((-1.05, 0.3, 2.1, 1.05, -0.20),
                                   (0.05, 0.0, 3.2, 1.25, 0.25), (1.05, 0.2, 1.6, 1.0, 0.25)):
        crag(rng, x, y, wide, tall, ICE[:3], lean, 4, 0.72, 2)
        lump(rng, (x + lean, y, tall), wide * 0.46, DRIFT, (1.0, 0.85, 0.36), 0.08)
    snow_on(rng, 0.0, -0.2, 0.0, 3.0, 0.4, 0.26)


def wands(rng):
    """Bamboo with a bright rag on it, the way people mark a route over ice."""
    for x, tall, lean in ((-0.35, 1.15, -0.06), (0.30, 1.45, 0.10)):
        rod((x, 0, -0.05), (x + lean, 0, tall), 0.018, "d8c48a", 0.014, sides=5)
        flag(x + lean, 0, tall, 0.34, 0.20, "e8662c", rng, waves=5.0)
    snow_on(rng, 0.0, 0.0, 0.0, 1.2, 0.5, 0.14)


def wind_drift(rng):
    """Snow the wind has drawn out into a tail."""
    for x, r, w in ((-0.60, 0.16, 2.2), (-0.15, 0.30, 1.6), (0.35, 0.42, 1.15)):
        lump(rng, (x, 0, -0.04), r, (SNOW, "e6f1f9", SNOW_SHADE), (w, 0.8, 0.80), 0.05, 3)


def frosted_rock(rng):
    grey = ("7f95a6", "6b8193", "93a8b7")
    lump(rng, (-0.12, 0, 0.05), 0.36, grey, (1.25, 0.8, 0.85), 0.16)
    lump(rng, (0.36, 0, 0.0), 0.20, grey, (1.2, 0.8, 0.8), 0.16)
    lump(rng, (-0.14, -0.03, 0.27), 0.30, DRIFT, (1.15, 0.85, 0.42), 0.08)


def mammoth(rng):
    """Walked into a crevasse twenty thousand years ago."""
    sides = 15
    ring = [(0, 1.5, 0)]
    for n in range(sides):
        a, q = n * math.tau / sides, rng.uniform(0.90, 1.05)
        ring.append((math.cos(a) * 2.15 * q, 1.5, math.sin(a) * 1.75 * q))
    sheet_of(ring, [(0, (n + 1) % sides + 1, n + 1) for n in range(sides)], "8fd0e8")
    fur = ("5f5d6b", "6d6975", "524f5e")
    for x, y, z, r, shape in (
            (0.35, 0, 0.10, 0.82, (1.25, 0.8, 0.88)), (-0.20, 0, 0.50, 0.50, (1.0, 0.8, 0.9)),
            (-0.82, -0.1, 0.48, 0.46, (0.95, 0.8, 1.05)),
            (-0.78, -0.1, 0.90, 0.25, (1.0, 0.9, 0.9))):
        lump(rng, (x, y, z), r, fur, shape, 0.07)
    for x, y in ((-0.25, -0.2), (0.05, 0.25), (0.85, -0.2), (1.10, 0.25)):
        rod((x, y, -0.30), (x - 0.03, y, -1.15), 0.24, fur[1 if y < 0 else 2], 0.19, sides=8)
    trunk = [(-1.10, 0.40), (-1.35, 0.0), (-1.42, -0.40), (-1.32, -0.75), (-1.50, -0.92)]
    for k, (a, b) in enumerate(zip(trunk, trunk[1:])):
        rod((a[0], -0.15, a[1]), (b[0], -0.15, b[1]), 0.17 - k * 0.028, fur[0],
            0.145 - k * 0.028, sides=8)
    for y in (-0.38, 0.12):
        at = Vector((-1.05, y, 0.12))
        for k in range(7):
            a = 4.35 - k * 0.42
            to = at + Vector((math.cos(a) * 0.24, 0, math.sin(a) * 0.24))
            rod(at, to, 0.075 - k * 0.009, "f3ecd8", 0.066 - k * 0.009, sides=7)
            at = to
    lump(rng, (-0.55, -0.42, 0.45), 0.20, fur[2:], (0.8, 0.4, 1.2), 0.08)
    ball((-0.98, -0.45, 0.58), 0.04, "1f1d26", detail=1)
    rod((1.32, 0, 0.35), (1.50, 0, -0.30), 0.05, fur[0], 0.02, sides=5)


def frozen_fish(_rng):
    for x, z, size, colour in ((-0.20, 0.28, 0.24, "e39a4e"), (0.42, -0.05, 0.19, "d8e2e8"),
                               (-0.25, -0.42, 0.15, "e39a4e")):
        ball((x, 0, z), size, colour, (1.7, 0.5, 0.75))
        sheet_of([(x - size * 1.4, 0, z), (x - size * 2.3, 0, z + size * 0.7),
                  (x - size * 2.0, 0, z), (x - size * 2.3, 0, z - size * 0.7)],
                 [(0, 1, 2), (0, 2, 3)], colour)
        ball((x + size * 1.05, -size * 0.42, z + size * 0.12), size * 0.14, "1c2a36",
             detail=1)


def bubbles(rng):
    for _ in range(26):
        x, z = rng.gauss(0, 0.42), rng.gauss(0, 0.40)
        r = rng.choice((0.03, 0.04, 0.06, 0.09, 0.13))
        if abs(x) + r < 1.1 and abs(z) + r < 1.1:
            ball((x, rng.uniform(0, 0.3), z), r, rng.choice(("cdeefa", "e6f8fd", "a9dcf0")),
                 (1.1, 0.6, 0.9), detail=1)


def deep_crack(rng):
    """A crevasse seen from the side: it starts at the surface and closes."""
    for x, deep, wide in ((-0.2, 3.1, 0.34), (0.75, 1.9, 0.18)):
        left, right = [], []
        for k in range(9):
            s = k / 8.0
            x += rng.uniform(-0.16, 0.18)
            fat = wide * (1.0 - s) ** 0.8 * rng.uniform(0.75, 1.2) * 0.5 + 0.004
            left.append((x - fat, 0, 0.1 - deep * s))
            right.append((x + fat, 0, 0.1 - deep * s))
        faces = [(k, k + 1, 10 + k, 9 + k) for k in range(8)]
        sheet_of([(p[0] + 0.07, 0.1, p[2]) for p in left + right], faces, "a5dcef")
        sheet_of(left + right, faces, "1f5577")
        for a, way in ((left[2], -1), (right[4], 1)):
            sheet_of([a, (a[0] + way * 0.45, 0, a[2] - 0.40), (a[0], 0, a[2] - 0.10)],
                     [(0, 1, 2)], "24608a")


# ---------------------------------------------------------------------- storm

def split_tree(rng):
    """Struck down the middle, and the two halves have fallen apart."""
    rod((0, 0, -0.1), (0.0, 0, 1.5), 0.30, CHAR[0], 0.26, sides=8)
    for side, lean in ((-1, 0.85), (1, 0.65)):
        mid = Vector((side * 0.45, 0, 2.4))
        top = Vector((side * (0.45 + lean), 0, 3.7 if side > 0 else 3.2))
        rod((side * 0.10, 0, 1.35), mid, 0.17, CHAR[0], 0.12, sides=7)
        rod(mid, top, 0.12, CHAR[2], 0.04, sides=7)
        # The raw wood inside, which is what says it was split.
        sheet_of([(side * 0.02, -0.28, 1.30), (side * 0.12, -0.24, 1.75),
                  (mid.x - side * 0.10, -0.13, mid.z), (mid.x + side * 0.02, -0.13, mid.z),
                  (side * 0.22, -0.25, 1.50)], [(0, 1, 2, 3, 4)], "b98f5c")
        for s, long, up in ((0.35, 0.7, 0.35), (0.65, 0.55, 0.45), (0.95, 0.4, 0.5)):
            at = mid.lerp(top, s)
            rod(at, at + Vector((side * long, 0, up)), 0.045, CHAR[0], 0.008, sides=5)
            rod(at, at + Vector((-side * long * 0.45, 0, up * 0.9)), 0.035, CHAR[0],
                0.006, sides=5)
    for a in (0.2, 2.9):
        rod((0, 0, 0.15), (math.cos(a) * 0.75, -0.1, -0.05), 0.13, CHAR[0], 0.04, sides=6)
    crag(rng, 0.9, -0.1, 0.5, 0.35, SLATE, 0.1, 5, 0.4, 2)


def dead_tree(rng):
    rod((-0.3, 0, -0.1), (-0.05, 0, 1.3), 0.19, "544a4c", 0.14, sides=7)
    branch(rng, (-0.05, 0, 1.25), Vector((0.55, 0, 0.85)).normalized(), 0.90, 0.12,
           "544a4c", 3, 0.55)
    branch(rng, (-0.10, 0, 1.1), Vector((-0.55, 0, 0.8)).normalized(), 0.65, 0.07,
           "544a4c", 2, 0.6)


def bent_rod(rng):
    """It has done its job a few times."""
    crag(rng, 0, 0, 1.5, 0.55, SLATE, 0, 6, 0.6, 2)
    for x in (-0.45, 0.45):
        rod((x, -0.1, 0.2), (0.0, 0, 1.7), 0.045, "6b6f7c", sides=6)
    at = Vector((0, 0, 0.3))
    for k in range(9):
        a = 0.02 + max(k - 3, 0) * 0.15
        to = at + Vector((math.sin(a) * 0.46, 0, math.cos(a) * 0.46))
        rod(at, to, 0.052 - k * 0.0035, "8d95a3", 0.048 - k * 0.0035, sides=7)
        if k in (4, 6):
            wheel((to.x, 0, to.z), 0.13, 0.06, "b5673a", sides=10)
        at = to
    for a in (-0.5, 0.35, 1.15, 2.0):
        rod(at, at + Vector((math.sin(a) * 0.40, 0, math.cos(a) * 0.40)), 0.026, "c98a52",
            0.003, sides=5)
    ball(at, 0.085, "cfe4ff")
    lit("cfe4ff", 1.6)
    rope([(0.05, -0.2, 1.1), (0.75, -0.3, 0.1)], 0.02, "b5673a")


def torn_flag(rng):
    rod((-0.9, 0, -0.1), (-0.55, 0, 3.4), 0.055, "7c7068", 0.04, sides=7)
    ball((-0.54, 0, 3.45), 0.09, "9b8f72")
    flag(-0.56, 0, 3.30, 2.0, 0.95, "8e3430", rng, True)
    lump(rng, (-0.95, 0, 0.05), 0.35, SLATE, (1.3, 0.8, 0.7))
    lump(rng, (-0.55, -0.1, 0.0), 0.22, SLATE, (1.2, 0.8, 0.8))


def slate_spires(rng):
    for x, y, tall, wide, lean in (
            (-1.30, 0.3, 2.0, 0.75, 0.35), (-0.45, 0.1, 3.3, 0.95, 0.65),
            (0.45, 0.0, 4.2, 1.05, 0.85), (1.10, 0.3, 2.3, 0.80, 0.55)):
        crag(rng, x, y, wide, tall, SLATE, lean, 5, 0.12, 4)


def slate_shards(rng):
    for x, tall, lean in ((-0.36, 0.42, 0.10), (-0.05, 0.72, 0.22), (0.26, 0.50, 0.22)):
        crag(rng, x, 0, 0.30, tall, SLATE, lean, 5, 0.15, 2)


def charred_stump(rng):
    rod((0, 0, -0.05), (0.03, 0, 0.40), 0.25, CHAR[0], 0.20, sides=9)
    for n in range(6):
        a = n * math.tau / 6
        rod((math.cos(a) * 0.15, math.sin(a) * 0.15, 0.38),
            (math.cos(a) * 0.17, math.sin(a) * 0.17, 0.38 + rng.uniform(0.14, 0.42)),
            0.065, rng.choice(CHAR), 0.004, sides=5)
    ball((0.03, -0.16, 0.26), 0.05, "e8702a", (1.6, 0.6, 0.9), detail=1)
    lit("e8702a", 0.9)
    for a in (2.8, 5.9):
        rod((0, 0, 0.1), (math.cos(a) * 0.46, -0.05, -0.03), 0.09, CHAR[0], 0.03, sides=6)


def bent_scrub(rng):
    """Everything up here leans the way the wind goes."""
    for _ in range(15):
        x, y = rng.uniform(-0.50, 0.0), rng.uniform(-0.1, 0.1)
        long = rng.uniform(0.40, 0.66)
        mid = Vector((x + long * 0.32, y, long * 0.45))
        colour = rng.choice(("6f7263", "7f8070", "5c5f54"))
        rod((x, y, -0.02), mid, 0.018, colour, 0.013, sides=5)
        rod(mid, mid + Vector((long * 0.50, 0, long * 0.12)), 0.013, colour, 0.002, sides=4)


def small_shards(rng):
    for x, tall in ((-0.15, 0.17), (0.0, 0.27), (0.15, 0.15)):
        crag(rng, x, 0, 0.13, tall, SLATE, 0.06, 5, 0.15, 2, -0.03)


def dead_grass(rng):
    grass(rng, 18, 0.22, 0.14, 0.34, ("75776a", "868776", "62645a"), 0.45, 0.013)


def storm_glass(rng):
    """Where lightning has gone into the ground it leaves a root of glass."""
    def fork(at, way, long, r, depth):
        for _ in range(3):
            way += rng.uniform(-0.55, 0.55)
            to = at + Vector((math.sin(way) * long / 3, 0, -math.cos(way) * long / 3))
            rod(at, to, r, "9fd0ff", r * 0.82, sides=5)
            lit("9fd0ff" if depth else "cfe6ff", 0.8)
            at, r = to, r * 0.82
        if depth < 3:
            fork(at, way * 0.6 - 0.50, long * 0.72, r * 0.8, depth + 1)
            fork(at, way * 0.6 + 0.50, long * 0.60, r * 0.7, depth + 1)
    fork(Vector((0.0, 0, 0.1)), 0.05, 1.10, 0.060, 0)


def copper_vein(rng):
    vein(rng, ("c9743c", "4fa593", "dd8e4e", "3f8f80"), ("2d2e38", "383a46"), 0.12)


def spark_geode(rng):
    geode(rng, ("41434f", "373944", "24252d"), ("8fb8ff", "b7d2ff", "6f95ea"), 0.45, 1.75)


# --------------------------------------------------------------------- clouds

def column(rng, x, y, tall, r, whole=True):
    tones = PALE_STONE
    block((x, y, 0.06), (r * 3.0, r * 3.0, 0.30), tones[1])
    z = 0.2
    while z < tall - 0.05:
        h = min(0.62, tall - z)
        rod((x + rng.uniform(-0.015, 0.015), y, z), (x, y, z + h - 0.03), r,
            rng.choice(tones), r * 0.96, sides=10)
        rod((x, y, z + h - 0.03), (x, y, z + h), r * 0.90, "9d8f78", sides=10)
        z += h
    if whole:
        rod((x, y, tall), (x, y, tall + 0.22), r, tones[2], r * 1.5, sides=10)
        block((x, y, tall + 0.30), (r * 3.3, r * 3.0, 0.18), tones[0])


def pillars(rng):
    column(rng, -1.15, 0.1, 3.2, 0.29)
    column(rng, 0.20, 0.1, 3.2, 0.29)
    block((-0.48, 0.1, 3.75), (2.5, 0.85, 0.34), PALE_STONE[0])
    block((-0.48, 0.1, 3.98), (2.75, 0.95, 0.14), PALE_STONE[2])
    column(rng, 1.55, 0.0, 1.5, 0.29, False)
    grass(rng, 26, 1.9, 0.25, 0.55, WHEAT, 0.3)


def broken_pillar(rng):
    column(rng, -0.55, 0, 2.5, 0.30, False)
    crag(rng, -0.55, 0, 0.55, 2.9, PALE_STONE, 0.1, 6, 0.3, 2, 2.4)
    rod((0.20, -0.1, 0.30), (1.30, 0.1, 0.34), 0.30, PALE_STONE[1], sides=10)
    rod((0.15, -0.1, 0.30), (0.20, -0.1, 0.30), 0.25, "9d8f78", sides=10)
    for _ in range(4):
        lump(rng, (rng.uniform(-1.3, 1.4), -0.3, 0.03), rng.uniform(0.10, 0.18), PALE_STONE,
             (1.2, 1, 0.8), 0.15, 1)
    grass(rng, 18, 1.4, 0.2, 0.5, WHEAT, 0.3)


def shrine_gate(_rng):
    """Steps, two posts and a bell: somebody carried all this up here."""
    for k in range(3):
        block((0, 0, 0.08 + k * 0.20), (3.5 - k * 0.5, 1.6 - k * 0.3, 0.22), PALE_STONE[k])
    for x in (-1.05, 1.05):
        rod((x, 0, 0.5), (x * 0.96, 0, 3.6), 0.17, "a8442f", 0.14, sides=9)
        rod((x, 0, 0.5), (x, 0, 0.75), 0.23, PALE_STONE[1], sides=9)
    block((0, 0, 3.05), (2.7, 0.18, 0.20), "a8442f")
    points = []
    for y in (-0.42, 0.42):
        points += [(-1.95, y, 4.0), (-1.0, y, 3.66), (0, y, 3.60), (1.0, y, 3.66),
                   (1.95, y, 4.0), (1.85, y, 4.16), (1.0, y, 3.90), (0, y, 3.86),
                   (-1.0, y, 3.90), (-1.85, y, 4.16)]
    sheet_of(points, [(k, k + 1, 8 - k, 9 - k) for k in range(4)]
             + [(9 - k, 8 - k, 18 - k, 19 - k) for k in range(4)], "4c5a66")
    rod((0, 0, 2.95), (0, 0, 2.55), 0.02, "5b4632", sides=5)
    rod((0, 0, 1.95), (0, 0, 2.55), 0.30, GOLD[0], 0.16, sides=11)
    rod((0, 0, 1.92), (0, 0, 1.99), 0.33, GOLD[2], sides=11)


CLOTH = ("3f78c0", "f2efe6", "c8402f", "4f9a55", "e9bb3c")


def flag_line(rng, a, b, sag, count, drop, cord):
    """A string of small flags from a to b, all blowing the same way."""
    a, b = Vector(a), Vector(b)

    def at(s):
        return a.lerp(b, s) - Vector((0, 0, sag * 4 * s * (1 - s)))
    for k in range(20):
        rod(at(k / 20), at((k + 1) / 20), cord, "d8ccb0", sides=4)
    for k in range(count):
        p, q = at((k + 0.60) / (count + 1)), at((k + 1.40) / (count + 1))
        blow = rng.uniform(0.10, 0.40) * drop
        sheet_of([tuple(p), tuple(q), (q.x + blow, q.y - 0.1, q.z - drop),
                  ((p.x + q.x) / 2 + blow, p.y - 0.2, (p.z + q.z) / 2 - drop * 0.92),
                  (p.x + blow, p.y - 0.1, p.z - drop)], [(0, 1, 2, 3, 4)], CLOTH[k % 5])


def prayer_flags(rng):
    ends = ((-2.2, 0.1, 2.9), (2.2, 0.0, 3.5))
    for x, y, z in ends:
        rod((x, y, -0.1), (x, y, z + 0.12), 0.055, "8b6b48", 0.04, sides=7)
        ball((x, y, z + 0.16), 0.08, GOLD[0])
    flag_line(rng, ends[0], ends[1], 1.0, 10, 0.46, 0.016)
    grass(rng, 16, 2.2, 0.2, 0.45, WHEAT, 0.3)


def golden_tree(rng):
    tips = []
    rod((-0.5, 0, -0.1), (-0.15, 0, 1.3), 0.19, "7a5f48", 0.14, sides=8)
    branch(rng, (-0.15, 0, 1.25), Vector((0.40, 0, 0.9)).normalized(), 0.75, 0.11,
           "7a5f48", 2, 0.5, tips)
    branch(rng, (-0.2, 0, 1.1), Vector((-0.6, 0, 0.8)).normalized(), 0.6, 0.08,
           "7a5f48", 1, 0.6, tips)
    for at in tips:
        lump(rng, at + Vector((0.05, 0, 0.1)), rng.uniform(0.46, 0.62),
             ("e2b23e", "efc95e", "cf9630", "f4da86"), (1.4, 0.9, 0.62), 0.16)


def isle(rng, x, z, wide, colours=("a8977c", "927f65", "bdae94")):
    """A clod of mountain that has come loose and stayed up."""
    sides, points = 8, []
    for s, r in ((0.0, 0.86), (0.16, 1.0), (0.45, 0.62), (0.75, 0.30), (1.0, 0.05)):
        for n in range(sides):
            a, q = n * math.tau / sides, wide * 0.5 * r * rng.uniform(0.84, 1.14)
            points.append((x + math.cos(a) * q, math.sin(a) * q * 0.7,
                           z - wide * 0.62 * s + rng.uniform(-0.03, 0.03) * wide))
    dapple(tube(points, sides, colours[0]), colours, rng)
    lump(rng, (x, 0, z), wide * 0.46, WHEAT[:3], (1.02, 0.7, 0.22), 0.08)


def floating_isle(rng):
    isle(rng, 0.0, 1.55, 1.9)
    rod((0.1, 0, 1.6), (0.18, 0, 2.05), 0.05, "7a5f48", 0.035, sides=6)
    lump(rng, (0.2, 0, 2.28), 0.34, ("e2b23e", "efc95e", "cf9630"), (1.2, 0.9, 0.8), 0.16)
    isle(rng, -0.95, 0.62, 0.42)


def floating_rocks(rng):
    isle(rng, -0.35, 1.55, 1.05)
    isle(rng, 0.55, 1.05, 0.72)
    isle(rng, 0.05, 0.50, 0.36)


def golden_grass(rng):
    grass(rng, 30, 0.42, 0.40, 0.90, WHEAT, 0.22, 0.018)
    for _ in range(9):
        x, z = rng.uniform(-0.35, 0.35), rng.uniform(0.75, 1.05)
        rod((x * 0.7, 0, 0), (x + 0.15, 0, z), 0.010, WHEAT[3], sides=4)
        rod((x + 0.15, 0, z), (x + 0.21, 0, z + 0.14), 0.030, WHEAT[2], 0.006, sides=5)


def stone_lantern(rng):
    tones = PALE_STONE
    block((0, 0, 0.05), (0.52, 0.5, 0.16), tones[1])
    rod((0, 0, 0.12), (0, 0, 0.56), 0.115, tones[0], 0.095, sides=8)
    block((0, 0, 0.61), (0.46, 0.44, 0.10), tones[2])
    block((0, 0, 0.78), (0.30, 0.28, 0.26), "ffcf72")
    lit("ffcf72", 0.9)
    for x in (-0.14, 0.14):
        block((x, -0.13, 0.78), (0.055, 0.05, 0.26), tones[1])
    rod((0, 0, 0.90), (0, 0, 1.10), 0.40, tones[0], 0.08, sides=4)
    ball((0, 0, 1.15), 0.07, tones[2])
    grass(rng, 8, 0.45, 0.12, 0.28, WHEAT, 0.3)


def golden_tuft(rng):
    grass(rng, 22, 0.24, 0.16, 0.42, WHEAT, 0.24, 0.014)


def carved_blocks(rng):
    """There was a temple here before the mountain was this tall."""
    socket(rng, 2.9, 2.0, "6d5d49")
    for x, z, w, tilt in ((-0.72, -0.42, 0.98, 0.03), (0.40, -0.46, 1.10, -0.02),
                          (-0.30, 0.18, 1.05, -0.04), (0.82, 0.16, 0.85, 0.16)):
        block((x, 0.3, z), (w, 0.4, 0.54), rng.choice(PALE_STONE), tilt)
    # A sun cut into the middle one, and a key pattern along the bottom.
    rays = [Vector((math.cos(a), 0, math.sin(a)))
            for a in (n * math.tau / 8 for n in range(8))]
    sun = Vector((-0.30, 0.08, 0.18))
    sheet_of([tuple(sun + way * 0.13) for way in rays], [tuple(range(8))], "8a7558")
    for way in rays:
        rod(sun + way * 0.18, sun + way * 0.25, 0.018, "8a7558", sides=4)
    for x in (-1.05, -0.75, -0.45, 0.12, 0.42, 0.72):
        block((x, 0.08, -0.36), (0.14, 0.04, 0.04), "8a7558")
        block((x + 0.06, 0.08, -0.44), (0.04, 0.04, 0.18), "8a7558")


def urn(rng):
    socket(rng, 1.35, 1.40, "6d5d49")
    sides, points = 14, []
    for r, z in ((0.14, -0.52), (0.30, -0.30), (0.38, 0.0), (0.30, 0.24), (0.14, 0.36),
                 (0.13, 0.46), (0.20, 0.54)):
        points += [(math.cos(n * math.tau / sides) * r, math.sin(n * math.tau / sides) * r,
                    z) for n in range(sides)]
    pot = paints(tube(points, sides, "b5603c"), ("b5603c", "2f3a4a", "e9c25a"))
    for k, polygon in enumerate(pot.data.polygons):
        # Two triangles to a square, so a check of squares and not of triangles.
        row, square = k // (sides * 2), k // 2 % 2
        polygon.material_index = {1: square, 2: square * 2}.get(row, 0)
    for side in (-1, 1):
        rope([(side * 0.14, 0, 0.42), (side * 0.34, 0, 0.46), (side * 0.40, 0, 0.30),
              (side * 0.32, 0, 0.18)], 0.035, "b5603c")


def marble_vein(rng):
    vein(rng, ("f6efe0", "ffe9b0", "e9c25a"), ("a5937a", "b8a78e"), 0.12)


# ---------------------------------------------------------------------- space

METAL, HULL = "b9b6ad", "e4e2dc"


def lander(rng):
    gold, dark = GOLD[0], "3b4048"
    for side in (-1, 1):
        for y in (-0.5, 0.5):
            x = side * 1.70
            rod((side * 0.75, y * 0.6, 1.35), (x, y, 0.05), 0.055, METAL, sides=6)
            rod((side * 0.75, y * 0.6, 0.85), (side * 1.42, y * 0.9, 0.42), 0.035, METAL,
                sides=6)
            rod((x, y, 0.0), (x, y, 0.07), 0.24, "8f8c85", sides=9)
    dapple(rod((0, 0, 0.80), (0, 0, 1.65), 1.05, gold, sides=8), GOLD, rng)
    rod((0, 0, 0.42), (0, 0, 0.82), 0.42, dark, 0.24, sides=10)
    dapple(rod((0, 0, 1.65), (0, 0, 2.65), 0.95, HULL, 0.62, sides=8),
           (HULL, "d3d0c8", "f0eee8"), rng)
    for x in (-0.36, 0.36):
        wheel((x, -0.80, 2.12), 0.19, 0.12, "29323f", sides=10)
        wheel((x, -0.86, 2.12), 0.13, 0.06, "6fb1d6", 0.2, sides=10)
    block((0, -1.0, 1.25), (0.55, 0.1, 0.62), dark)
    for k in range(5):
        block((0, -1.15, 0.12 + k * 0.17), (0.40, 0.04, 0.04), METAL)
    for x in (-0.2, 0.2):
        rod((x, -1.12, 0.0), (x, -1.02, 0.95), 0.022, METAL, sides=5)
    rod((0.15, 0, 2.6), (0.15, 0, 3.35), 0.03, METAL, sides=5)
    wheel((0.15, 0, 3.35), 0.10, 0.10, "c2382b", sides=9)
    rod((-0.35, 0, 2.6), (-0.55, 0, 3.0), 0.035, METAL, sides=5)
    dome((-0.62, -0.1, 3.05), 0.34, Vector((-0.6, -0.5, 0.6)), HULL)


def dish(_rng):
    grey = "8f949c"
    for x, y in ((-0.75, -0.3), (0.75, -0.3), (0.0, 0.6)):
        rod((x, y, -0.05), (0, 0, 1.45), 0.07, grey, 0.05, sides=7)
    rod((-0.42, -0.15, 0.62), (0.42, -0.15, 0.62), 0.04, grey, sides=6)
    wheel((0, 0, 1.55), 0.24, 0.40, "c2683a", sides=10)
    at, way = dome((0.20, 0, 1.75), 1.45, Vector((-0.75, -0.50, 0.80)), HULL)
    focus = at + way * 1.25
    u = way.cross(Vector((0, 0.3, 1))).normalized()
    v = way.cross(u)
    for n in range(3):
        a = n * math.tau / 3 + 0.4
        rod(at + (u * math.cos(a) + v * math.sin(a)) * 1.30 + way * 0.50, focus, 0.022,
            grey, sides=5)
    ball(focus, 0.12, "ff6a4a")
    lit("ff6a4a", 1.4)
    block((0.85, -0.35, 0.20), (0.55, 0.4, 0.45), "c2683a")


def crater(rng):
    """Only the raised rim shows over the hill, and what grew in it."""
    n, points = 18, []
    for ring, (r, z) in enumerate(((2.30, -0.1), (1.75, 0.62), (1.45, 0.50), (0.9, -0.1))):
        for k in range(n):
            a, q = k * math.tau / n, r * rng.uniform(0.94, 1.06)
            jag = rng.uniform(-0.12, 0.14) if 0 < ring < 3 else 0.0
            points.append((math.cos(a) * q, math.sin(a) * q * 0.45,
                           z + jag + 0.22 * (math.sin(a) > 0.2)))
    dapple(tube(points, n, MOON[0]), MOON, rng)
    for x, y, r in ((-1.9, -0.6, 0.20), (1.95, -0.5, 0.26), (1.4, -0.9, 0.12)):
        lump(rng, (x, y, 0.05), r, MOON, (1.2, 1, 0.8), 0.18, 1)
    spike((0.15, 0.1, -0.1), (0.40, 0.1, 1.45), 0.20, TEAL, rng, 6, 0.45)
    spike((-0.20, 0.1, -0.1), (-0.55, 0.1, 1.10), 0.15, TEAL, rng, 6, 0.45)


def tall_crystals(rng):
    for x, y, tall, r, lean in (
            (-1.00, 0.2, 1.7, 0.20, -0.45), (-0.45, 0.0, 2.8, 0.28, -0.25),
            (0.20, 0.1, 3.7, 0.34, 0.15), (0.80, 0.0, 2.2, 0.25, 0.40),
            (1.20, 0.2, 1.2, 0.17, 0.45)):
        spike((x, y, -0.15), (x + lean, y, tall), r, TEAL, rng, 6, 0.40)
    for x in (-0.9, 0.0, 0.9):
        lump(rng, (x, -0.25, 0.0), 0.34, MOON, (1.5, 0.8, 0.6), 0.16)


def space_flag(rng):
    rod((-0.75, 0, -0.1), (-0.70, 0, 2.35), 0.040, "d8d8d4", 0.034, sides=7)
    rod((-0.70, 0, 2.28), (0.55, 0, 2.28), 0.022, "d8d8d4", sides=6)
    sheet_of([(-0.69, 0, 2.27), (0.0, -0.06, 2.27), (0.55, 0, 2.27), (0.55, 0.0, 1.52),
              (0.0, -0.06, 1.50), (-0.69, 0, 1.52)], [(0, 1, 4, 5), (1, 2, 3, 4)], "2f6fb8")
    sheet_of([(-0.08 + math.cos(a) * 0.22, -0.12, 1.89 + math.sin(a) * 0.22)
              for a in (n * math.tau / 12 for n in range(12))], [tuple(range(12))], "f3efe2")
    sheet_of([(-0.20, -0.14, 1.80), (-0.08, -0.14, 2.02), (0.04, -0.14, 1.80)],
             [(0, 1, 2)], "e8662c")
    lump(rng, (-0.75, 0, 0.0), 0.28, MOON, (1.4, 0.9, 0.6))


def rover(_rng):
    for y in (0.40, -0.40):
        for x in (-0.85, 0.0, 0.85):
            wheel((x, y, 0.27), 0.27, 0.18, "3a3e46", sides=11)
            wheel((x, y - 0.10, 0.27), 0.13, 0.04, "9aa0a8", sides=9)
        for x in (-0.85, 0.85):
            rod((x, y * 0.85, 0.30), (0.0, y * 0.85, 0.62), 0.04, METAL, sides=6)
    block((0, 0, 0.78), (1.70, 0.75, 0.28), HULL)
    for k in range(3):
        block((-0.62 + k * 0.48, -0.02, 0.99), (0.44, 0.82, 0.04), "2c4f86", -0.05)
    rod((0.72, 0, 0.9), (0.74, 0, 1.62), 0.035, METAL, sides=6)
    block((0.78, -0.05, 1.70), (0.34, 0.24, 0.18), HULL)
    wheel((0.86, -0.20, 1.70), 0.065, 0.05, "29323f", sides=9)
    rod((-0.55, 0, 0.95), (-0.55, 0, 1.28), 0.025, METAL, sides=5)
    dome((-0.55, 0, 1.28), 0.34, Vector((-0.5, -0.6, 0.7)), HULL)


def crystals(rng):
    for x, tall, r, lean in ((-0.28, 0.40, 0.070, -0.16), (-0.04, 0.78, 0.095, 0.02),
                             (0.22, 0.52, 0.080, 0.16)):
        spike((x, 0, -0.05), (x + lean, 0, tall), r, TEAL, rng, 6, 0.45)
    for x in (-0.3, 0.1, 0.35):
        lump(rng, (x, -0.1, 0.0), 0.13, MOON, (1.4, 0.9, 0.6), 0.15, 1)


def moon_rocks(rng):
    for x, r in ((-0.38, 0.17), (0.02, 0.26), (0.42, 0.14)):
        lump(rng, (x, 0, r * 0.2), r, MOON, (1.35, 0.8, 0.70), 0.20)


def beacon(_rng):
    for x, y in ((-0.24, -0.1), (0.24, -0.1), (0.0, 0.2)):
        rod((x, y, -0.03), (0, 0, 0.50), 0.022, METAL, sides=5)
    rod((0, 0, 0.45), (0, 0, 0.92), 0.030, "d8d8d4", sides=6)
    rod((0, 0, 0.40), (0, 0, 0.58), 0.11, "c2683a", sides=9)
    ball((0, 0, 0.98), 0.085, "ff6a4a")
    lit("ff6a4a", 1.6)


def tiny_crystals(rng):
    for x, tall, lean in ((-0.10, 0.17, -0.05), (0.02, 0.30, 0.02), (0.13, 0.15, 0.06)):
        spike((x, 0, -0.03), (x + lean, 0, tall), 0.034, TEAL, rng, 5, 0.45)


def moon_pebbles(rng):
    pebbles_of(rng, MOON)


def teal_geode(rng):
    geode(rng, ("6b625f", "5a5250", "332e33"), TEAL, 0.50, 2.2)


def amber_geode(rng):
    geode(rng, ("6b625f", "5a5250", "332e33"), AMBER, 0.45, 1.85)


def star_iron(rng):
    """A thing that fell here, still warm in the cracks."""
    socket(rng, 1.95, 1.70, "2f2a2d")
    obj = lump(rng, (0, 0.2, 0), 0.62, ("5a4a48", "46393a", "6d5a55"), (1.15, 0.6, 0.95),
               0.18)
    centres = [(p.center.x, p.center.z) for p in list(obj.data.polygons)[::9]]
    for x, z in centres:
        ball((x * 1.15, -0.28, z * 0.95), 0.045, "ff7a3a", (1.7, 0.5, 0.7),
             rng.uniform(-0.8, 0.8), 1)
        lit("ff7a3a", 1.3)
