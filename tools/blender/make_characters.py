"""Model who he becomes on each of the five paths.

    blender --background --python tools/blender/make_characters.py -- [path ...]

Writes assets/models/paths/<path>.glb, and werewolf_beast.glb for the shape he
changes to. Each has the same pieces as hero/body.glb, one for each bone, standing
round that bone's joint; `weapon` and `cape` if he has them; and a `left_...` piece
where his left side is not his right side turned over. hero_body.gd dresses him.

Nobody here is out of a film: the stitched one was put together by a clockmaker,
the night guest is an old gentleman with ash in his hair, the gravecaller tends a
churchyard, and the last visitor wears a cracked china mask.

He is seen small, from above and behind his right shoulder: backs, crowns and
shoulders first. Colours are as they come out: nothing here goes through grim.py,
and none may be a plain grey, which the game would dye.
"""

import math
import os
import sys

import bpy  # type: ignore  # provided by Blender, not pip
from mathutils import Matrix, Vector  # type: ignore

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_gear as gear  # noqa: E402
import make_props as props  # noqa: E402
import make_scatter as base  # noqa: E402
from gear_shapes import *  # noqa: E402,F401,F403
from make_gear import BOTH, F, R, T, cloth, dome, h, hoop, lock, on_cloth, shoe  # noqa: E402

props.MOOD = lambda colour: colour


def eyes(colour, x=0.90, z=-0.10, y=0.37, size=0.115, socket="1a1418", glow=1.0, other=None):
    for s in BOTH:
        ball(h(x - 0.07, z, s * y), 0.225 * R, socket, (0.42, 0.95, 0.80), detail=2)
        c = other if other and s > 0 else colour
        shine(ball(h(x + 0.035, z, s * (y - 0.02)), size * R, c, (0.5, 1.0, 0.85), detail=1), c, glow)


def skull(skin, jaw=0.70, shade=None):
    ball((0, 0, 0), R, skin, (0.98, 0.98, 1.0), detail=3)
    ball(h(0.30, -0.44), jaw * R, shade or skin, (1.0, 0.98, 0.74), detail=2)


def neck(skin, wide=1.0):
    rod((0, 0, T * 0.92), (0.012, 0, T + NECK - R * 0.6), BONE_R * wide, skin, BONE_R * 0.95 * wide, 8)


def stitches(points, colour="2b1d1c", every=0.045, wide=0.009, long=0.030, out=None):
    """A seam: a thread along `points`, with short ones across it."""
    points = [Vector(p) for p in points]
    for a, b in zip(points, points[1:]):
        rod(a, b, wide, colour, sides=4)
        way = (b - a).normalized()
        face = Vector(out) if out else ((a + b) / 2 - Vector((0, 0, ((a + b) / 2).z))).normalized()
        side = way.cross(face).normalized()
        for k in range(max(int((b - a).length / every), 1)):
            at = a + way * every * (k + 0.5)
            rod(at - side * long, at + side * long, wide * 0.9, colour, sides=4)


def claws(colour, long=0.13, wide=0.026, count=4, spread=0.050, size=1.0, curl=0.35, glow=0.0, root=-0.055):
    """Fingers with nails on them, pointing down out of a hand at the origin."""
    for k in range(count):
        y = (k - (count - 1) / 2) * spread
        start = Vector((0.035, y, root)) * size
        mid = start + Vector((0.022, y * 0.12, -long * 0.55)) * size
        end = mid + Vector((long * curl, y * 0.05, -long * 0.60)) * size
        for a, b, w, e in ((start, mid, wide, wide * 0.78), (mid, end, wide * 0.78, 0.002)):
            obj = rod(a, b, w * size, colour, e * size, 5)
            if glow:
                shine(obj, colour, glow)


# ----------------------------------------------------------- the stitched one
# Bits of four men and a clock. Slow, huge, and very careful with small things.

CLAY, ASH, UMBER, ROSE = "a39a94", "c2b8a4", "7d6152", "b28478"
THREAD, APRON, APRON_LOW, BRASS, COIL = "2e2020", "6b4528", "4a2f1e", "b5813a", "c86f34"
SPARK, SPARK_LOW, LEAD = "6fe6ff", "2c93b8", "565b68"


def f_head():
    skull(CLAY, 0.86, ASH)
    ball(h(0.05, 0.36, -0.40), 0.66 * R, UMBER, detail=2)                       # a piece from somebody else
    rod(h(0.72, 0.17, -0.70), h(0.80, 0.17, 0.70), 0.12 * R, CLAY, sides=6)     # one heavy brow
    eyes("ffc04a", 0.90, -0.06, 0.38, 0.10, other=SPARK)
    ball(h(1.00, -0.26), 0.15 * R, ROSE, (0.9, 0.9, 0.8), detail=1)
    rod(h(0.93, -0.62, -0.32), h(0.96, -0.58, 0.30), 0.030 * R, THREAD, sides=4)
    stitches([h(0.98, 0.30, 0.10), h(0.72, 0.78, -0.02), h(0.20, 1.03, -0.06), h(-0.40, 0.95, -0.04), h(-0.86, 0.55, 0.0)],
             THREAD, 0.05, 0.010, 0.034)
    stitches([h(0.80, -0.30, -0.62), h(0.62, 0.10, -0.80), h(0.30, 0.30, -0.98), h(-0.30, 0.34, -0.98)], THREAD, 0.05, 0.009, 0.030)
    for s in BOTH:
        ball(h(-0.04, -0.12, s * 1.02), 0.25 * R, (CLAY, UMBER)[s < 0], (0.75, 0.55, 1.1), detail=1)
    for y, wide in ((-0.52, 0.26), (-0.16, 0.30), (0.22, 0.30), (0.56, 0.26)):   # what hair he was given
        lock(((-0.30, 0.90, y), (-0.72, 0.70, y * 1.1), (-0.98, 0.30, y * 1.2), (-1.08, -0.16, y * 1.25),
              (-1.22, -0.56, y * 1.3)), wide, "3a2f33")
    lock(((-0.10, 1.00, 0.42), (-0.58, 0.90, 0.60), (-0.96, 0.52, 0.72), (-1.12, 0.10, 0.80), (-1.34, -0.24, 0.86)), 0.24, "d8d0bd")


def f_hips():
    ball((0, 0, 0.0), 0.150, "4a4038", (1.05, 1.25, 0.95))
    lathe([(-0.05, 0.166, 0.200), (0.03, 0.166, 0.200)], "2e2622", 11)
    slab([(0.135, 0.06), (0.180, 0.06), (0.205, -0.26), (0.165, -0.26)], APRON, 0.27)      # the apron hangs on
    slab([(0.172, -0.23), (0.212, -0.23), (0.214, -0.27), (0.170, -0.27)], APRON_LOW, 0.29)


def f_chest():
    neck(CLAY, 1.5)
    lathe([(-T * 0.10, 0.158, 0.190), (T * 0.20, 0.166, 0.200), (T * 0.52, 0.200, 0.262, 0.012),
           (T * 0.80, 0.214, 0.310, 0.010), (T * 0.98, 0.180, 0.286), (T * 1.12, 0.110, 0.170)], CLAY, 12)
    ball((-0.02, -0.20, T * 0.92), 0.150, UMBER, (1.0, 1.1, 0.75), detail=2)
    ball((-0.02, 0.20, T * 0.92), 0.150, ASH, (1.0, 1.1, 0.75), detail=2)
    # The apron, its straps, and a glass heart in an iron ring.
    slab([(0.150, -0.05), (0.196, -0.05), (0.238, T * 0.66), (0.196, T * 0.66)], APRON, 0.30)
    slab([(0.196, T * 0.60), (0.242, T * 0.60), (0.244, T * 0.68), (0.196, T * 0.68)], APRON_LOW, 0.31)
    for s in BOTH:
        rod((0.215, s * 0.13, T * 0.64), (0.11, s * 0.17, T * 1.08), 0.026, APRON_LOW, sides=5)
        rod((0.11, s * 0.17, T * 1.08), (-0.20, s * 0.10, T * 0.74), 0.026, APRON_LOW, sides=5)
    for k in range(10):
        a, b = k * math.tau / 10, (k + 1) * math.tau / 10
        rod((0.236, math.cos(a) * 0.080, T * 0.42 + math.sin(a) * 0.080),
            (0.236, math.cos(b) * 0.080, T * 0.42 + math.sin(b) * 0.080), 0.021, LEAD, sides=5)
    gem((0.220, 0, T * 0.42), 0.070, SPARK, 0.95, (0.6, 1, 1))
    stitches([(-0.17, -0.12, T * 0.20), (-0.205, -0.02, T * 0.50), (-0.19, 0.10, T * 0.80), (-0.12, 0.16, T * 1.03)], THREAD, 0.05)
    # On his back: a winding drum, two glass columns with the storm in them, and a
    # key that turns. It is most of what is seen of him.
    put(lathe([(-0.13, 0.095, 0.095), (0.13, 0.095, 0.095)], LEAD, 10), (-0.255, 0, T * 0.62), (math.pi / 2, 0, 0))
    for y in (-0.10, -0.035, 0.03, 0.095):
        put(lathe([(-0.018, 0.112, 0.112), (0.018, 0.112, 0.112)], COIL, 10), (-0.255, y, T * 0.62), (math.pi / 2, 0, 0))
    for s in BOTH:
        at = Vector((-0.235, s * 0.185, T * 0.66))
        tip = at + Vector((-0.10, s * 0.075, 0.40))
        rod(at, at.lerp(tip, 0.22), 0.062, BRASS, sides=8)
        shine(rod(at.lerp(tip, 0.20), at.lerp(tip, 0.80), 0.043, SPARK, sides=7), SPARK, 0.80)
        for t in (0.36, 0.52, 0.68):
            rod(at.lerp(tip, t - 0.02), at.lerp(tip, t + 0.02), 0.056, COIL, sides=8)
        rod(at.lerp(tip, 0.78), at.lerp(tip, 0.90), 0.056, BRASS, 0.040, 8)
        gem(tip, 0.062, SPARK, 0.95)
        rod((-0.255, s * 0.12, T * 0.62), at, 0.030, BRASS, sides=6)
    rod((-0.34, 0, T * 0.62), (-0.44, 0, T * 0.62), 0.024, BRASS, sides=6)
    for s in BOTH:
        ball((-0.45, s * 0.052, T * 0.62), 0.050, BRASS, (0.45, 1.0, 1.0), detail=1)


def f_upper(skin, patch):
    ball((0, 0, 0.0), 0.128, skin, (1.05, 1.0, 1.0))
    rod((0, 0, 0), (0, 0, -UPPER_ARM), 0.120, skin, 0.100, 9)
    ball((0.03, -0.045, -0.10), 0.092, patch, (0.9, 0.9, 1.25), detail=1)
    stitches([(math.cos(a) * 0.121, math.sin(a) * 0.121, -0.035) for a in (0.4, -0.6, -1.6, -2.6, -3.6)], THREAD, 0.05)


def f_fore(skin, patch):
    ball((0, 0, 0), 0.104, skin)
    rod((0, 0, 0), (0, 0, -FOREARM * 0.62), 0.100, skin, 0.126, 9)
    rod((0, 0, -FOREARM * 0.60), (0, 0, -FOREARM), 0.126, skin, 0.112, 9)
    for z, c in ((0.62, LEAD), (0.90, LEAD)):
        lathe([(-FOREARM * z - 0.022, 0.138, 0.138), (-FOREARM * z + 0.022, 0.138, 0.138)], c, 9)
    shine(rod((-0.03, -0.128, -FOREARM * 0.62), (-0.03, -0.120, -FOREARM * 0.90), 0.026, SPARK, sides=5), SPARK, 0.85)
    stitches([(math.cos(a) * 0.105, math.sin(a) * 0.105, -0.05) for a in (0.2, -0.9, -2.0, -3.1)], THREAD, 0.05)


def f_hand(skin):
    ball((0, 0, 0), F * 1.36, skin, (1.0, 0.95, 1.0))
    for k in range(4):
        ball((F * (-0.62 + k * 0.42), -0.075, -F * 0.92), F * 0.40, skin, (0.95, 1.1, 1.0), detail=1)
        ball((F * (-0.62 + k * 0.42), -0.125, -F * 0.80), F * 0.26, LEAD, (0.9, 0.8, 1.0), detail=1)
    ball((0.115, 0.075, -0.01), 0.060, skin, (1.0, 0.9, 1.3), detail=1)
    lathe([(0.075, 0.130, 0.130), (0.120, 0.126, 0.126)], "d6ccb0", 9)          # a bandage


def f_thigh():
    ball((0, 0, 0), 0.128, "4a4038")
    rod((0, 0, 0), (0, 0, -THIGH), 0.128, "4a4038", 0.112, 9)
    block((0.095, -0.05, -0.20), (0.07, 0.10, 0.11), "6a5a42", 0.15)


def f_shin():
    ball((0, 0, 0), 0.114, "4a4038")
    lathe([(-SHIN * 0.60, 0.126, 0.126), (0, 0.108, 0.108)], "4a4038", 9)
    for k in range(5):
        a = k * math.tau / 5
        spike((math.cos(a) * 0.098, math.sin(a) * 0.098, -SHIN * 0.56), (0, 0, -1), 0.085, 0.050, "3b332d", 4)
    rod((0, 0, -SHIN * 0.5), (0, 0, -SHIN), 0.092, ASH, 0.092, 8)
    stitches([(math.cos(a) * 0.094, math.sin(a) * 0.094, -SHIN * 0.84) for a in (0.5, -0.6, -1.7, -2.8)], THREAD, 0.05)


def f_foot():
    shoe("40332c", "1f1816", 0.10, 1.22, LEAD)
    for x in (0.02, 0.09):
        rod((x, -0.12, 0.030 - x * 0.5), (x, 0.12, 0.030 - x * 0.5), 0.024, "d6ccb0", sides=5)


# ------------------------------------------------------------ the night guest
# An old gentleman of excellent manners, who has not been seen by day.

BONE, WAN, WINE, WINE_LOW = "dccbc4", "b89a98", "5e1826", "3a0f1a"
COAT, COAT_LOW, PEWTER, LINING, ASHEN = "463650", "33263a", "b8aca0", "c4273a", "d9d3dd"


def v_head():
    skull(BONE, 0.66)
    eyes("ff2a38", 0.88, -0.10, 0.36, 0.100, "3a1420")
    for s in BOTH:
        rod(h(0.94, 0.12, s * 0.16), h(0.84, 0.34, s * 0.62), 0.050 * R, "8d8794", 0.030 * R, 5)
        slab([(0.02, 0.0), (0.10, 0.10), (-0.13, 0.17), (-0.03, -0.03)], WAN, 0.03, s * 0.250)    # ears with a point
        spike(h(0.88, -0.56, s * 0.13), (0.15, 0, -1), 0.20 * R, 0.050 * R, "fffaf0", 4)
    ball(h(1.00, -0.28), 0.105 * R, BONE, (1.1, 0.8, 1.1), detail=1)
    rod(h(0.925, -0.54, -0.22), h(0.925, -0.54, 0.22), 0.028 * R, "7a2a34", sides=4)
    # Ash-white hair, straight back off a peak, tied, and long.
    dome("b7afbe", 0.20, 1.05, 1.08, 12, 4)
    ball(h(-0.22, -0.02), 0.93 * R, "b7afbe", (0.94, 1.04, 1.0), detail=2)
    for y, wide in ((0.0, 0.36), (0.36, 0.34), (-0.36, 0.34), (0.70, 0.30), (-0.70, 0.30)):
        lock(((0.94 - abs(y) * 0.35, 0.44 + (0.12 if y else -0.02), y * 0.9), (0.52, 0.98 - abs(y) * 0.2, y), (-0.06, 1.14 - abs(y) * 0.25, y * 1.05),
              (-0.66, 0.86 - abs(y) * 0.2, y), (-1.10, 0.20, y * 0.45)), wide, ASHEN)
    for s in BOTH:
        lock(((0.62, 0.46, s * 0.80), (0.52, 0.16, s * 1.00), (0.44, -0.20, s * 1.02), (0.40, -0.60, s * 0.94), (0.52, -0.96, s * 0.90)), 0.15, ASHEN)
    ball(h(-1.10, 0.04), 0.19 * R, LINING, (0.8, 1.1, 1.0), detail=1)
    lock(((-1.06, 0.02, 0.0), (-1.34, -0.24, 0.0), (-1.46, -0.72, 0.03), (-1.44, -1.22, 0.05), (-1.62, -1.72, 0.10)), 0.34, ASHEN)


def v_hips():
    ball((0, 0, 0.0), 0.120, COAT_LOW, (1.0, 1.14, 0.95))
    for s in BOTH:                                                               # the skirts of his coat
        slab([(-0.10, 0.06), (0.055, 0.06), (0.045, -0.16), (-0.18, -0.30)], COAT, 0.030, s * 0.150)
        slab([(-0.17, -0.27), (0.047, -0.14), (0.045, -0.17), (-0.185, -0.31)], PEWTER, 0.038, s * 0.150)


def v_chest():
    neck(BONE, 0.9)
    lathe([(-T * 0.16, 0.150, 0.176), (T * 0.14, 0.118, 0.142), (T * 0.45, 0.142, 0.182, 0.008), (T * 0.78, 0.160, 0.226, 0.006),
           (T * 0.97, 0.138, 0.214), (T * 1.07, 0.080, 0.110)], COAT, 12)
    slab([(0.120, -T * 0.02), (0.155, -T * 0.02), (0.176, T * 0.86), (0.120, T * 0.90)], WINE, 0.155)  # a waistcoat
    for z in (0.22, 0.42, 0.62):
        ball((0.166, 0, T * z), 0.020, PEWTER, detail=1)
    for s in BOTH:
        rod((0.150, s * 0.086, T * 0.02), (0.170, s * 0.090, T * 0.88), 0.017, PEWTER, sides=5)
    ball((0.150, 0, T * 0.97), 0.066, "efe6df", (0.8, 1.0, 1.1), detail=1)       # a cravat
    ball((0.176, 0, T * 0.86), 0.050, "efe6df", (0.7, 1.1, 1.2), detail=1)
    gem((0.205, 0, T * 0.93), 0.030, "ff3040", 0.8)
    # The collar, taller than his ears: the shape he is known by from behind.
    for s in BOTH:
        points = [(-0.13, s * 0.02, T * 0.90), (-0.05, s * 0.185, T * 0.92), (0.085, s * 0.200, T * 0.95),
                  (0.130, s * 0.330, T * 1.66), (-0.110, s * 0.390, T * 1.98), (-0.330, s * 0.03, T * 1.70)]
        inner = [(x + (0.018 if x < 0 else -0.004), y * 0.95, z) for x, y, z in points]
        for shape, colour, side in ((points, COAT, -1.0), (inner, LINING, 1.0)):
            faces = [(0, 1, 4, 5), (1, 2, 3, 4)]
            sheet_of(shape, faces, colour)["way"] = (side, -side * s * 0.25 if side > 0 else s * 0.9, 0.0)
        rod(points[3], points[4], 0.014, PEWTER, sides=4)
        rod(points[4], points[5], 0.014, PEWTER, sides=4)
        rod(points[2], points[3], 0.014, PEWTER, sides=4)


def v_upper():
    ball((0, 0, 0.0), 0.098, COAT, (1.0, 1.05, 1.0))
    ball((0, -0.018, 0.035), 0.100, WINE, (1.05, 1.0, 0.62), detail=2)
    rod((0, 0, 0), (0, 0, -UPPER_ARM), 0.088, COAT, 0.074, 8)


def v_fore():
    ball((0, 0, 0), 0.078, COAT)
    rod((0, 0, 0), (0, 0, -FOREARM * 0.70), 0.076, COAT, 0.090, 8)
    lathe([(-FOREARM * 0.86, 0.118, 0.118), (-FOREARM * 0.58, 0.100, 0.100)], WINE, 8)       # a deep cuff
    lathe([(-FOREARM * 0.89, 0.121, 0.121), (-FOREARM * 0.84, 0.121, 0.121)], PEWTER, 8)
    lathe([(-FOREARM * 1.0, 0.105, 0.105), (-FOREARM * 0.86, 0.080, 0.080)], "efe6df", 8)    # and lace


def v_hand():
    ball((0, 0, -0.012), F * 0.74, BONE, (0.85, 0.95, 1.05))
    claws(BONE, 0.150, 0.024, 4, 0.043, 1.0, 0.42)
    for k in range(4):                                                           # what he does it with
        y = (k - 1.5) * 0.043
        shine(rod((0.090, y * 1.15, -0.160), (0.150, y * 1.2, -0.280), 0.022, "ff3040", 0.001, 4), "ff3040", 0.75)
    rod((0.04, 0.060, -0.01), (0.115, 0.095, -0.09), 0.026, BONE, 0.004, 5)


def v_thigh():
    ball((0, 0, 0), 0.096, COAT_LOW)
    rod((0, 0, 0), (0, 0, -THIGH), 0.096, COAT_LOW, 0.084, 8)


def v_shin():
    ball((0, 0, 0), 0.086, COAT_LOW)
    rod((0, 0, 0), (0, 0, -SHIN), 0.084, "181218", 0.076, 8)
    lathe([(-SHIN * 0.22, 0.104, 0.104), (-SHIN * 0.10, 0.112, 0.112)], WINE, 8)              # tall boots, turned down
    block((0.095, 0, -SHIN * 0.16), (0.03, 0.05, 0.05), PEWTER)


def v_foot():
    shoe("181218", "3a0f1a", 0.12, 0.92)
    spike((TOE * 1.6, 0, -0.045), (1, 0, 0.10), 0.12, 0.060, "181218", 6)
    block((TOE * 0.7, 0, 0.060), (0.05, 0.09, 0.03), PEWTER)


def v_cape():
    """A bat's wings, folded."""
    def edge(u):
        return 0.80 + 0.20 * abs(math.cos(u * math.pi * 4)) ** 0.7
    cloth(LINING, lambda u, v: ("4a3856", "3b2c45")[int(u * 8) % 2] if v < 0.86 else "4a1420", 12, 10, edge)
    for k in range(5):
        u = k / 4.0
        line = [on_cloth(0.5 + (u - 0.5) * (0.55 + 0.45 * t), t * 0.98, 0.016) for t in (0, 0.33, 0.66, 1)]
        for n, (a, b) in enumerate(zip(line, line[1:])):
            rod(a, b, 0.022 - n * 0.005, "57425a", 0.017 - n * 0.005, 5)


# ------------------------------------------------------- the one who changes
# By day a woodman who eats alone. The rest of him is under it.

FUR, FUR_LOW, FUR_PALE, TAWNY = "6a4a35", "48321f", "9a7550", "c08a5c"
SHIRT, STRAPS, AMBER = "7a3428", "3d2a1c", "ffb020"
PELT, PELT_LOW, MANE, MUZZLE = "57545f", "3b3944", "85808d", "a29aa0"


def tuft(at, way, long, wide, colour):
    return spike(at, way, long, wide, colour, 4)


def w_head():
    skull("b98a6c", 0.72)
    eyes(AMBER, 0.90, -0.08, 0.37, 0.105)
    for s in BOTH:
        rod(h(0.92, 0.10, s * 0.12), h(0.84, 0.32, s * 0.60), 0.085 * R, FUR_LOW, 0.045 * R, 5)
        slab([(0.0, -0.02), (0.07, 0.10), (-0.09, 0.20), (-0.07, -0.02)], FUR, 0.045, s * 0.245)
    ball(h(1.00, -0.26), 0.125 * R, "a5745a", detail=1)
    # A beard that joins his hair, and hair that joins his back.
    for k in range(7):
        a = (k - 3) * 0.36
        lock(((0.78 * math.cos(a), -0.30 - 0.04 * abs(k - 3), 0.86 * math.sin(a)), (0.94 * math.cos(a), -0.52, 0.96 * math.sin(a)),
              (0.92 * math.cos(a), -0.78, 0.94 * math.sin(a)), (0.84 * math.cos(a), -1.00, 0.86 * math.sin(a)),
              (0.80 * math.cos(a), -1.22 + 0.06 * abs(k - 3), 0.78 * math.sin(a))), 0.25, (FUR, FUR_LOW)[k % 2])
    dome(FUR_LOW, 0.10, 1.07, 1.10, 12, 4)
    ball(h(-0.24, -0.10), 0.96 * R, FUR_LOW, (0.96, 1.08, 1.0), detail=2)
    for row, (z0, back, long) in enumerate(((1.10, -0.10, 0.62), (0.70, -0.70, 0.60), (0.20, -0.94, 0.62), (-0.30, -0.90, 0.66))):
        for k in range(5):
            y = (k - 2) * (0.36 + 0.03 * row)
            x = back - 0.10 * abs(k - 2) * (0 if row else 1)
            lock(((x + 0.40, z0 - 0.02 - 0.07 * abs(k - 2), y * 0.8), (x + 0.10, z0 + 0.12 - 0.09 * abs(k - 2), y),
                  (x - 0.24, z0 + 0.02 - 0.09 * abs(k - 2), y * 1.12), (x - 0.46, z0 - 0.16, y * 1.2),
                  (x - 0.46 - long * 0.5, z0 - 0.20, y * 1.28)), 0.31, (FUR, FUR_PALE, FUR_LOW)[(k + row) % 3])
    for y in (-0.44, 0.0, 0.40):
        lock(((0.30, 1.00, y), (0.66, 1.10, y * 1.05), (0.98, 0.82, y * 1.0 + 0.06), (1.06, 0.52, y + 0.12), (1.02, 0.28, y + 0.20)), 0.26, FUR)


def w_hips():
    ball((0, 0, 0.0), 0.130, "4b3a2c", (1.0, 1.18, 0.95))
    lathe([(0.00, 0.150, 0.176), (0.07, 0.148, 0.172)], STRAPS, 11)
    block((0.150, 0, 0.035), (0.04, 0.09, 0.08), "a07a40")
    for k in range(9):                                                           # a hide round his middle
        a = 0.9 + k * 0.56
        tuft((math.cos(a) * 0.125, math.sin(a) * 0.150, 0.02), (math.cos(a) * 0.28, math.sin(a) * 0.28, -1), 0.24, 0.074,
             (FUR, FUR_LOW, FUR_PALE)[k % 3])


def w_chest():
    neck("b98a6c", 1.25)
    lathe([(-T * 0.10, 0.148, 0.172), (T * 0.20, 0.142, 0.168), (T * 0.50, 0.166, 0.214, 0.010), (T * 0.80, 0.180, 0.256, 0.008),
           (T * 0.98, 0.152, 0.236), (T * 1.08, 0.090, 0.130)], SHIRT, 12)
    lathe([(-T * 0.18, 0.156, 0.182), (-T * 0.06, 0.152, 0.176)], "5c251d", 12)
    slab([(0.120, T * 0.40), (0.190, T * 0.46), (0.182, T * 0.98), (0.110, T * 1.00)], "b98a6c", 0.15)  # it has no buttons left
    for z, y in ((0.86, -0.04), (0.74, 0.04), (0.62, -0.02)):
        tuft((0.178, y, T * z), (0.5, y * 2, -1), 0.08, 0.034, FUR_LOW)
    for k in range(5):                                                           # teeth on a string
        a = (k - 2) * 0.42
        at = (0.110 + 0.085 * math.cos(a), math.sin(a) * 0.165, T * (0.98 - 0.13 * math.cos(a)))
        spike(at, (0.35, 0, -1), 0.075, 0.020, "efe4c8", 4)
    # A whole wolf's hide over his shoulders, fur outwards.
    for row, (z, rx, ry, long) in enumerate(((1.10, 0.10, 0.17, 0.20), (0.98, 0.16, 0.27, 0.22), (0.80, 0.19, 0.27, 0.24), (0.60, 0.17, 0.23, 0.24))):
        for k in range(9 - row):
            a = math.radians(70 + k * (220 / (8 - row)))
            tuft((math.cos(a) * rx, math.sin(a) * ry, T * z), (math.cos(a) * 0.75, math.sin(a) * 0.75, -0.85), long, 0.090,
                 (FUR, FUR_PALE, FUR_LOW)[(k + row) % 3])


def w_upper():
    ball((0, 0, 0.0), 0.110, SHIRT, (1.05, 1.0, 1.0))
    rod((0, 0, 0), (0, 0, -UPPER_ARM), 0.100, "b98a6c", 0.086, 8)
    lathe([(-0.13, 0.116, 0.116), (0.02, 0.110, 0.110)], SHIRT, 9)
    for k in range(5):
        a = k * math.tau / 5
        spike((math.cos(a) * 0.098, math.sin(a) * 0.098, -0.12), (0, 0, -1), 0.06, 0.045, SHIRT, 4)
    for k in range(3):
        tuft((-0.02 + k * 0.03, -0.075, 0.07 - k * 0.03), (-0.2 + k * 0.25, -0.8, -0.5), 0.15, 0.070, (FUR, FUR_PALE, FUR_LOW)[k])


def w_fore():
    ball((0, 0, 0), 0.090, "b98a6c")
    rod((0, 0, 0), (0, 0, -FOREARM), 0.088, "a5745a", 0.090, 8)
    for z in (0.34, 0.60, 0.86):
        lathe([(-FOREARM * z - 0.020, 0.103, 0.103), (-FOREARM * z + 0.020, 0.103, 0.103)], STRAPS, 8)
    for k in range(4):
        tuft((-0.075, -0.02 + (k % 2) * 0.04, -0.03 - k * 0.055), (-0.9, 0, -0.5), 0.10, 0.045, FUR)


def w_hand():
    ball((0, 0, 0), F * 0.98, "a5745a", (1.0, 0.95, 1.0))
    ball((-0.01, -0.055, 0.02), F * 0.70, FUR, (1.0, 0.7, 1.0), detail=1)
    claws("e9dcbc", 0.115, 0.027, 4, 0.050, 1.0, 0.45)
    ball((0.080, 0.070, 0.0), 0.044, "a5745a", (1.0, 0.8, 1.25), detail=1)


def w_thigh():
    ball((0, 0, 0), 0.110, "4b3a2c")
    rod((0, 0, 0), (0, 0, -THIGH), 0.110, "4b3a2c", 0.096, 8)


def w_shin():
    ball((0, 0, 0), 0.098, "4b3a2c")
    lathe([(-SHIN * 0.40, 0.106, 0.106), (0, 0.094, 0.094)], "4b3a2c", 8)
    lathe([(-SHIN, 0.082, 0.082), (-SHIN * 0.36, 0.102, 0.102)], FUR, 8)
    for z in (0.52, 0.72, 0.92):
        lathe([(-SHIN * z - 0.012, 0.102, 0.102), (-SHIN * z + 0.012, 0.102, 0.102)], STRAPS, 8)
    for k in range(5):
        a = k * math.tau / 5
        tuft((math.cos(a) * 0.085, math.sin(a) * 0.085, -SHIN * 0.34), (math.cos(a) * 0.5, math.sin(a) * 0.5, 1), 0.075, 0.045, FUR_PALE)


def w_foot():
    shoe(STRAPS, "1f1610", 0.09, 1.0)
    for k in range(4):
        a = -2.4 + k * 0.6
        tuft((-0.02 + math.cos(a) * 0.05, math.sin(a) * 0.05, 0.10), (math.cos(a), math.sin(a), 0.2), 0.10, 0.045, FUR)


# --- and under it

def b_head():
    """A wolf, and somewhere in it a man who is sorry."""
    ball(h(-0.12, 0.02), 0.96 * R, PELT, (1.05, 0.98, 0.94), detail=2)
    ball(h(0.62, -0.20), 0.62 * R, PELT, (1.15, 0.86, 0.74), detail=2)
    rod(h(0.66, -0.20), h(1.62, -0.34), 0.44 * R, MUZZLE, 0.27 * R, 7)           # the muzzle
    rod(h(0.50, -0.02), h(1.52, -0.16), 0.24 * R, PELT_LOW, 0.15 * R, 6)
    ball(h(1.66, -0.22), 0.17 * R, "1c1a20", (0.9, 1.1, 0.8), detail=1)
    rod(h(0.56, -0.62), h(1.40, -0.72), 0.32 * R, PELT_LOW, 0.17 * R, 6)          # a jaw, open
    slab([(0.60 * R, -0.52 * R), (1.42 * R, -0.60 * R), (1.36 * R, -0.52 * R), (0.62 * R, -0.42 * R)], "8a2430", 0.10)
    for s in BOTH:
        for x, z, long in ((1.50, -0.44, 0.24), (1.22, -0.44, 0.15), (0.98, -0.42, 0.14)):
            spike(h(x, z, s * 0.19), (0.05, 0, -1), long * R, 0.060 * R, "fffaf0", 4)
        spike(h(1.32, -0.62, s * 0.13), (0.05, 0, 1), 0.18 * R, 0.050 * R, "fffaf0", 4)
        shine(ball(h(0.82, 0.13, s * 0.40), 0.135 * R, AMBER, (0.6, 1.0, 0.70), detail=1), AMBER, 1.0)
        rod(h(0.98, 0.20, s * 0.20), h(0.66, 0.38, s * 0.60), 0.090 * R, PELT_LOW, 0.05 * R, 5)
        # Ears, laid a little back.
        put(lathe([(0, 0.21 * R, 0.33 * R), (0.40 * R, 0.17 * R, 0.27 * R), (1.05 * R, 0.01, 0.01)], PELT_LOW, 5),
            h(-0.18, 0.70, s * 0.56), (-s * 0.28, -0.30, 0))
        put(lathe([(0, 0.08 * R, 0.20 * R), (0.80 * R, 0.01, 0.01)], "9c6a68", 4), h(0.00, 0.74, s * 0.58), (-s * 0.28, -0.30, 0))
        for k in range(3):                                                       # cheeks
            tuft(h(0.42 - k * 0.22, -0.18 - 0.16 * k, s * 0.70), (-0.45, s * 0.75, -0.6), 0.62 * R, 0.25 * R, (MUZZLE, MANE, PELT)[k])
    for row in range(4):                                                         # the mane, down to his back
        for k in range(5 if row < 3 else 4):
            y = (k - (2 if row < 3 else 1.5)) * 0.36
            tuft(h(-0.10 - row * 0.28, 0.86 - row * 0.36 - 0.12 * abs(y), y), (-1.0, y * 0.8, 0.45 - row * 0.32), (0.80 + 0.06 * row) * R, 0.30 * R,
                 (MANE, PELT, PELT_LOW)[(k + row) % 3])


def b_hips():
    ball((0, 0, 0.0), 0.142, PELT, (1.05, 1.15, 0.95))
    for k in range(8):
        a = k * math.tau / 8
        tuft((math.cos(a) * 0.115, math.sin(a) * 0.130, 0.02), (math.cos(a) * 0.35, math.sin(a) * 0.35, -1), 0.20, 0.080,
             ("4b3a2c", "3d2f24")[k % 2])                                          # what is left of his trousers
    tail = [(-0.11, 0, 0.03), (-0.27, 0.02, -0.03), (-0.42, 0.03, -0.16), (-0.52, 0.02, -0.33)]   # and a tail
    for k, (a, b) in enumerate(zip(tail, tail[1:])):
        rod(a, b, (0.050, 0.088, 0.105)[k], (PELT, PELT, MANE)[k], (0.088, 0.105, 0.012)[k], 6)


def b_chest():
    rod((0, 0, T * 0.80), (0.02, 0, T + NECK - R * 0.4), 0.130, PELT, 0.120, 8)
    lathe([(-T * 0.06, 0.140, 0.158), (T * 0.18, 0.134, 0.160), (T * 0.50, 0.190, 0.236, 0.016), (T * 0.78, 0.220, 0.300, 0.014),
           (T * 0.98, 0.190, 0.280), (T * 1.12, 0.120, 0.160)], PELT, 12)
    ball((0.135, 0, T * 0.70), 0.135, MANE, (0.8, 1.15, 1.2), detail=2)
    for row in range(3):
        for k in range(4):
            y = (k - 1.5) * 0.075
            tuft((0.20 - 0.03 * row, y, T * (0.98 - 0.20 * row)), (0.55, y * 2.0, -1), 0.16, 0.062, (MUZZLE, MANE)[(k + row) % 2])
    for row, (z, rx, ry, long) in enumerate(((1.14, 0.12, 0.17, 0.24), (1.00, 0.18, 0.28, 0.27), (0.80, 0.20, 0.28, 0.27), (0.58, 0.18, 0.23, 0.25),
                                             (0.36, 0.13, 0.16, 0.22))):
        for k in range(8 - row):
            a = math.radians(75 + k * (210 / (7 - row)))
            tuft((math.cos(a) * rx, math.sin(a) * ry, T * z), (math.cos(a) * 0.85, math.sin(a) * 0.85, -0.65), long, 0.095,
                 (PELT, MANE, PELT_LOW)[(k + row) % 3])


def b_upper():
    ball((0, 0, 0.0), 0.132, PELT, (1.05, 1.0, 1.05))
    rod((0, 0, 0), (0, 0, -UPPER_ARM), 0.118, PELT, 0.092, 8)
    for k in range(4):
        tuft((-0.05 + k * 0.03, -0.085, 0.08 - k * 0.05), (-0.45 + k * 0.2, -0.8, -0.5), 0.17, 0.075, (MANE, PELT_LOW, PELT, MANE)[k])


def b_fore():
    ball((0, 0, 0), 0.096, PELT)
    rod((0, 0, 0), (0, 0, -FOREARM * 0.55), 0.094, PELT, 0.118, 8)
    rod((0, 0, -FOREARM * 0.52), (0, 0, -FOREARM), 0.118, PELT, 0.098, 8)
    for k in range(5):
        tuft((-0.085, (k % 2 - 0.5) * 0.06, -0.01 - k * 0.050), (-0.95, 0, -0.45), 0.16, 0.060, (MANE, PELT_LOW)[k % 2])


def b_hand():
    ball((0, 0, 0), F * 1.16, PELT_LOW, (1.0, 0.95, 1.0))
    ball((-0.02, -0.05, 0.03), F * 0.85, PELT, (1.0, 0.8, 1.0), detail=1)
    claws(PELT_LOW, 0.150, 0.040, 4, 0.062, 1.0, 0.45)
    for k in range(4):
        y = (k - 1.5) * 0.062
        rod((0.068, y * 1.14, -0.150), (0.170, y * 1.22, -0.285), 0.034, "f4ead0", 0.001, 5)
    rod((0.05, 0.075, 0.0), (0.150, 0.130, -0.10), 0.036, "f4ead0", 0.002, 5)


def b_thigh():
    ball((0, 0, 0), 0.128, PELT, (1.1, 1.0, 1.0))
    rod((0, 0, 0), (0, 0, -THIGH), 0.134, PELT, 0.092, 8)
    lathe([(-0.16, 0.138, 0.134), (0.02, 0.132, 0.128)], "4b3a2c", 9)
    for k in range(6):
        a = k * math.tau / 6
        spike((math.cos(a) * 0.115, math.sin(a) * 0.112, -0.15), (0, 0, -1), 0.09, 0.058, "3d2f24", 4)


def b_shin():
    ball((0, 0, 0), 0.096, PELT)
    rod((0, 0, 0), (0, 0, -SHIN * 0.45), 0.098, PELT, 0.088, 8)
    rod((0, 0, -SHIN * 0.42), (0, 0, -SHIN), 0.088, PELT_LOW, 0.068, 8)
    for k in range(3):
        tuft((-0.07, 0, -0.03 - k * 0.07), (-0.8, 0, -0.7), 0.15, 0.060, (MANE, PELT, MANE)[k])


def b_foot():
    ball((0, 0, -0.012), 0.096, PELT_LOW, (1.05, 1.0, 0.9))
    ball((TOE * 1.05, 0, -0.030), 0.108, PELT, (1.15, 1.15, 0.70))
    rod((0, 0, -0.010), (TOE, 0, -0.030), 0.086, PELT_LOW, 0.090, 7)
    for k in range(3):
        y = (k - 1) * 0.070
        spike((TOE + 0.095, y, -0.045), (1, y, -0.45), 0.090, 0.030, "f4ead0", 5)


# ------------------------------------------------------------ the gravecaller
# Keeps the churchyard. They know the voice.

ROBE, ROBE_LOW, MOSS, CANDLE = "4d5c48", "384336", "7d8a5c", "e8dcb8"
GRAVE, GRAVE_LOW, RELIC, ROPE = "8dff7a", "3f9a4a", "e2d6b4", "8a6f45"


def hood(colour, inner, wide=1.0, tail=1.0):
    """Up, with a point that hangs down behind. His face is in the dark of it."""
    ball(h(-0.12, 0.10), 1.10 * R * wide, colour, (1.02, 0.98, 1.04), detail=2)
    for k in range(9):                                                           # its rim, round his face
        a, b = (math.radians(-58 + n * 37) for n in (k, k + 1))
        if k > 7:
            break
        p, q = (h(0.74 + 0.16 * math.sin(t), 0.16 + 1.04 * math.sin(t), 0.98 * math.cos(t)) for t in (a, b))
        rod(p, q, 0.17 * R, colour, sides=6)
        ball(q, 0.17 * R, colour, detail=1)
    ball(h(0.26, 0.02), 0.92 * R, inner, (0.92, 0.92, 1.0), detail=2)
    rod(h(-0.50, 0.86), h(-1.36, 0.86), 0.60 * R, colour, 0.30 * R, 8)
    rod(h(-1.32, 0.88), h(-1.98 * tail, 0.30), 0.30 * R, colour, 0.04, 7)
    lathe([(-0.98 * R, 1.00 * R * wide, 1.12 * R * wide, -0.06 * R), (-0.70 * R, 0.90 * R * wide, 0.98 * R * wide, -0.08 * R),
           (-0.34 * R, 0.98 * R * wide, 1.00 * R * wide, -0.12 * R)], colour, 12)


def n_head():
    hood(ROBE, "15180f")
    # Half a face in there: a long jaw with a grey beard, and two green lights.
    ball(h(0.60, -0.40), 0.52 * R, "a89c84", (1.0, 0.9, 0.9), detail=2)
    for s in BOTH:
        shine(ball(h(1.06, 0.04, s * 0.33), 0.135 * R, GRAVE, (0.55, 1.0, 0.80), detail=1), GRAVE, 1.0)
    ball(h(1.08, -0.24), 0.13 * R, "a89c84", (1.0, 0.8, 1.1), detail=1)
    for y in (-0.22, 0.0, 0.22):
        lock(((0.84, -0.46, y), (1.02, -0.70, y), (1.04, -1.02, y * 0.9), (1.00, -1.34, y * 0.7), (1.08, -1.70, y * 0.5)), 0.24, ("b7b19c", "cfc9b2")[y == 0.0])
    # Stag's antlers through the cloth, with a candle on each.
    for s in BOTH:
        beam = [h(-0.10, 1.00, s * 0.46), h(-0.24, 1.36, s * 0.86), h(-0.16, 1.80, s * 1.12), h(0.02, 2.14, s * 1.10)]
        horn(beam, 0.115 * R, RELIC, 6, 0.045 * R)
        rod(beam[1], h(0.22, 1.66, s * 0.96), 0.080 * R, RELIC, 0.015, 5)
        rod(beam[2], h(-0.56, 2.06, s * 1.34), 0.070 * R, RELIC, 0.012, 5)
        rod(beam[2], Vector(beam[2]) + Vector((0, 0, 0.075)), 0.030, CANDLE, sides=6)
        shine(rod(Vector(beam[2]) + Vector((0, 0, 0.072)), Vector(beam[2]) + Vector((0, 0, 0.150)), 0.026, GRAVE, 0.001, 5), GRAVE, 1.0)


def n_hips():
    ball((0, 0, 0.0), 0.130, ROBE_LOW, (1.0, 1.15, 0.95))
    lathe([(-0.24, 0.215, 0.235), (0.05, 0.150, 0.175)], ROBE_LOW, 12)
    slab([(0.150, 0.06), (0.186, 0.06), (0.250, -0.36), (0.210, -0.36)], MOSS, 0.155)        # a long stole
    slab([(0.196, -0.30), (0.256, -0.30), (0.262, -0.345), (0.200, -0.345)], CANDLE, 0.165)


def n_chest():
    neck("a89c84")
    lathe([(-T * 0.10, 0.172, 0.200), (T * 0.18, 0.140, 0.166), (T * 0.48, 0.150, 0.190, 0.006), (T * 0.80, 0.162, 0.220, 0.006),
           (T * 0.98, 0.140, 0.210), (T * 1.08, 0.090, 0.130)], ROBE, 12)
    lathe([(T * 0.05, 0.166, 0.194), (T * 0.17, 0.158, 0.186)], ROPE, 11)
    for s in BOTH:
        rod((0.150, s * 0.055, T * 0.04), (0.172, s * 0.060, T * 0.98), 0.036, MOSS, sides=5)
    # Ribs of somebody large, worn outside; and at his belt, a skull that talks.
    for z, wide in ((0.88, 0.268), (0.68, 0.256), (0.48, 0.230)):
        for s in BOTH:
            arc = [(-0.205, s * 0.02, T * z), (-0.168, s * wide * 0.66, T * (z + 0.02)), (-0.01, s * wide, T * (z - 0.03)),
                   (0.135, s * wide * 0.62, T * (z - 0.12))]
            for k, (a, b) in enumerate(zip(arc, arc[1:])):
                rod(a, b, 0.026 - k * 0.003, RELIC, 0.024 - k * 0.005, 5)
    for k in range(6):
        ball((-0.190 + 0.012 * abs(k - 3), 0, T * (0.30 + k * 0.135)), 0.040, RELIC, (1.1, 1.0, 0.72), detail=1)
    ball((0.05, 0.225, T * 0.02), 0.070, RELIC, detail=2)
    ball((0.085, 0.230, -T * 0.07), 0.046, RELIC, (1.0, 0.9, 0.7), detail=1)
    for s in BOTH:
        gem((0.108, 0.225 + s * 0.028, T * 0.03), 0.018, GRAVE, 1.0)


def n_upper():
    ball((0, 0, 0.0), 0.100, ROBE)
    rod((0, 0, 0), (0, 0, -UPPER_ARM), 0.096, ROBE, 0.098, 8)
    ball((0, -0.03, 0.05), 0.085, RELIC, (1.05, 1.0, 0.72), detail=2)            # a skull cap for a shoulder
    for k in range(3):
        spike((-0.05 + k * 0.05, -0.06, 0.10), (-0.3 + k * 0.3, -0.5, 0.8), 0.10, 0.028, RELIC, 5)


def n_fore():
    ball((0, 0, 0), 0.092, ROBE)
    lathe([(-FOREARM * 0.95, 0.150, 0.150, -0.030), (-FOREARM * 0.50, 0.108, 0.108, -0.012), (0, 0.088, 0.088)], ROBE, 9)
    lathe([(-FOREARM * 1.00, 0.158, 0.158, -0.032), (-FOREARM * 0.91, 0.156, 0.156, -0.030)], MOSS, 9)
    lathe([(-FOREARM * 1.012, 0.130, 0.130, -0.026), (-FOREARM * 0.995, 0.130, 0.130, -0.026)], "15180f", 9)
    rod((0, 0, -FOREARM * 0.5), (0, 0, -FOREARM), 0.050, "a89c84", 0.046, 6)


def n_hand():
    ball((0, 0, 0), F * 0.76, "a89c84", (1.0, 0.94, 1.0))
    ball((0.055, 0.050, 0.010), 0.036, "a89c84", (1.0, 0.8, 1.25), detail=1)
    gem((0.02, -0.078, 0.0), 0.028, GRAVE, 0.9)


def n_thigh():
    ball((0, 0, 0), 0.110, ROBE_LOW)
    lathe([(-THIGH, 0.120, 0.128), (0, 0.112, 0.112)], ROBE_LOW, 9)


def n_shin():
    ball((0, 0, 0), 0.118, ROBE_LOW)
    lathe([(-SHIN * 0.86, 0.158, 0.146), (0, 0.118, 0.122)], ROBE_LOW, 9)        # the robe, as far as it goes
    lathe([(-SHIN * 0.92, 0.164, 0.152), (-SHIN * 0.80, 0.160, 0.148)], MOSS, 9)
    rod((0, 0, -SHIN * 0.8), (0, 0, -SHIN), 0.062, "a89c84", 0.060, 7)


def n_foot():
    gear.body_foot_under()
    for x in (0.02, 0.10):
        rod((x, -0.09, -0.01), (x, 0.09, -0.01), 0.022, ROPE, sides=5)
    slab([(-0.10, -ANKLE), (TOE + 0.10, -ANKLE), (TOE + 0.11, -ANKLE + 0.03), (-0.10, -ANKLE + 0.03)], ROPE, 0.19)


def n_weapon():
    """A crook of black yew: a lantern hangs in the bend, and what is in it is awake."""
    line = [(0.02, 0, -0.62), (-0.015, 0.01, -0.20), (0.02, -0.01, 0.30), (-0.01, 0.01, 0.80), (0.00, 0, 1.18)]
    for k, (a, b) in enumerate(zip(line, line[1:])):
        rod(a, b, 0.034, "4a3a30", 0.034, 6)
        ball(b, 0.040, "382b24", detail=1)
    bend = [(0.00, 0, 1.18), (-0.06, 0, 1.36), (0.02, 0, 1.54), (0.20, 0, 1.58), (0.33, 0, 1.46), (0.31, 0, 1.34)]
    for k, (a, b) in enumerate(zip(bend, bend[1:])):
        rod(a, b, 0.040 - k * 0.004, "4a3a30", 0.036 - k * 0.004, 6)
        ball(b, 0.037 - k * 0.004, "4a3a30", detail=1)
    ball((0.17, 0, 1.26), 0.118, RELIC, (1.05, 0.9, 1.0), detail=2)              # a skull for a lantern
    ball((0.225, 0, 1.165), 0.078, RELIC, (1.0, 0.85, 0.65), detail=1)
    rod((0.17, 0, 1.37), (0.27, 0, 1.52), 0.014, ROPE, sides=4)
    for s in BOTH:
        gem((0.268, s * 0.046, 1.265), 0.036, GRAVE, 1.0)
    for k in range(3):
        shine(rod((0.10 - k * 0.05, 0, 1.33 - k * 0.05), (0.04 - k * 0.10, 0, 1.52 - k * 0.13), 0.052, GRAVE, 0.002, 5), GRAVE, 0.9)
    for z in (0.94, 1.04):
        lathe([(z - 0.018, 0.050, 0.050), (z + 0.018, 0.050, 0.050)], ROPE, 8)
    spike((0.02, 0, -0.60), (0, 0, -1), 0.13, 0.040, RELIC, 5)


def ragged(u, deep=0.16, k=17.0):
    return 1.0 - deep * abs(math.sin(u * k + 0.6)) - deep * 0.5 * abs(math.sin(u * k * 2.7))


def n_cape():
    cloth("23291f", lambda u, v: MOSS if 0.80 < v < 0.88 else (ROBE, "485344")[int(u * 7) % 2], 12, 10, lambda u: ragged(u, 0.12))


# ----------------------------------------------------------- the last visitor
# Comes once to everybody, and is never late.

SHROUD, SHROUD_LOW, SLATE, CHINA = "4c5682", "363d62", "7d89b8", "f2ede2"
PALEST, COLD, BLADE_BACK, BLADE = "c8f0ff", "8fd0ff", "6d7894", "dce6f2"


def r_head():
    hood(SHROUD, "0d0e18", 1.02, 1.12)
    # A china mask, with a crack in it, and no mouth.
    put(ball((0, 0, 0), 0.74 * R, CHINA, (0.46, 0.86, 1.16), detail=3), h(0.72, -0.10))
    for s in BOTH:
        ball(h(1.00, 0.02, s * 0.28), 0.17 * R, "0d0e18", (0.5, 1.05, 1.25), detail=2)
        shine(ball(h(1.085, 0.02, s * 0.27), 0.075 * R, COLD, (0.5, 1.0, 1.1), detail=1), PALEST, 1.0)
        rod(h(1.015, -0.24, s * 0.29), h(0.96, -0.62, s * 0.24), 0.034 * R, SLATE, 0.008 * R, 4)
    for a, b in (((1.02, 0.66, -0.10), (1.055, 0.40, -0.02)), ((1.055, 0.40, -0.02), (1.065, 0.30, -0.16)),
                 ((1.065, 0.30, -0.16), (1.05, 0.12, -0.10))):
        rod(h(*a), h(*b), 0.022 * R, "3a3140", sides=4)


def r_hips():
    ball((0, 0, 0.0), 0.126, SHROUD_LOW, (1.0, 1.15, 0.95))
    lathe([(-0.26, 0.205, 0.225), (0.05, 0.142, 0.168)], SHROUD_LOW, 12)
    for k in range(9):
        a = k * math.tau / 9
        spike((math.cos(a) * 0.185, math.sin(a) * 0.205, -0.25), (0, 0, -1), 0.13, 0.082, SHROUD_LOW, 4)


def r_chest():
    neck("0d0e18")
    lathe([(-T * 0.10, 0.158, 0.186), (T * 0.18, 0.126, 0.150), (T * 0.48, 0.140, 0.182, 0.006), (T * 0.80, 0.156, 0.222, 0.006),
           (T * 0.98, 0.140, 0.214), (T * 1.08, 0.090, 0.130)], SHROUD, 12)
    for z, c in ((0.10, "14172a"), (0.20, "14172a")):
        lathe([(T * z - 0.020, 0.150, 0.176), (T * z + 0.020, 0.148, 0.174)], c, 11)
    # An hourglass on a chain, and its sand does not run down.
    at = Vector((0.175, 0.045, T * 0.46))
    for s in BOTH:
        rod(at, at + Vector((0, 0, s * 0.085)), 0.014, COLD, 0.052, 8)
        rod(at + Vector((0, 0, s * 0.082)), at + Vector((0, 0, s * 0.104)), 0.062, "b7a06a", sides=8)
        rod((0.13, s * 0.13, T * 1.0), at + Vector((0, 0, 0.10)), 0.013, "b7a06a", sides=4)
    gem(at + Vector((0.01, 0, 0.045)), 0.034, PALEST, 1.0)
    gem(at - Vector((-0.01, 0, 0.045)), 0.034, PALEST, 1.0)
    # Shoulders of black feathers.
    for s in BOTH:
        for row in range(2):
            for k in range(5):
                a = math.radians(-60 + k * 42)
                spike((-0.02 - math.sin(a) * 0.105, s * (0.185 + 0.03 * row), T * (1.05 - 0.09 * row)),
                      (-math.sin(a) * 0.75, s * 0.75, -0.42 - 0.35 * row), 0.270, 0.086, (SLATE, "454d70")[(k + row) % 2], 4)


def r_upper():
    ball((0, 0, 0.0), 0.094, SHROUD)
    rod((0, 0, 0), (0, 0, -UPPER_ARM), 0.092, SHROUD, 0.090, 8)


def r_fore():
    ball((0, 0, 0), 0.086, SHROUD)
    lathe([(-FOREARM * 0.80, 0.138, 0.138, -0.030), (-FOREARM * 0.40, 0.104, 0.104, -0.010), (0, 0.084, 0.084)], SHROUD, 9)
    for k in range(6):
        a = k * math.tau / 6
        spike((-0.030 + math.cos(a) * 0.112, math.sin(a) * 0.112, -FOREARM * 0.78), (0, 0, -1), 0.070, 0.062, SHROUD, 4)
    for x, y in ((-0.014, 0.0), (0.018, 0.012)):                                 # two bones where an arm should be
        rod((x, y, -FOREARM * 0.45), (x * 0.8, y, -FOREARM), 0.026, CHINA, 0.028, 6)


def r_hand():
    ball((0, 0, 0.005), F * 0.58, CHINA, (1.0, 0.90, 1.0), detail=1)
    for k in range(4):
        y = (k - 1.5) * 0.036
        a, b, c = Vector((0.030, y, -0.045)), Vector((0.072, y * 1.05, -0.085)), Vector((0.050, y, -0.130))
        rod(a, b, 0.021, CHINA, 0.019, 5)
        ball(b, 0.024, CHINA, detail=1)
        rod(b, c, 0.019, CHINA, 0.011, 5)
    rod((0.03, 0.045, 0.0), (0.095, 0.060, -0.035), 0.022, CHINA, 0.012, 5)


def r_thigh():
    ball((0, 0, 0), 0.104, SHROUD_LOW)
    lathe([(-THIGH, 0.112, 0.118), (0, 0.104, 0.104)], SHROUD_LOW, 9)


def r_shin():
    ball((0, 0, 0), 0.110, SHROUD_LOW)
    lathe([(-SHIN * 0.62, 0.136, 0.130), (0, 0.108, 0.112)], SHROUD_LOW, 9)
    for k in range(6):
        a = k * math.tau / 6
        spike((math.cos(a) * 0.108, math.sin(a) * 0.102, -SHIN * 0.60), (0, 0, -1), 0.105, 0.070, SHROUD_LOW, 4)
    rod((0, 0, -SHIN * 0.5), (0, 0, -SHIN), 0.040, CHINA, 0.040, 6)


def r_foot():
    ball((0, 0, 0), 0.062, CHINA, detail=1)
    for k in range(3):
        y = (k - 1) * 0.052
        rod((0.0, y * 0.4, -0.01), (TOE, y, -0.045), 0.030, CHINA, 0.026, 5)
        rod((TOE, y, -0.045), (TOE + 0.075, y * 1.15, -0.082), 0.026, CHINA, 0.012, 5)


def r_weapon():
    """As tall as he is; the edge is colder than the rest of it."""
    line = [(0.05, 0, -0.66), (0.0, 0, -0.22), (0.02, 0, 0.30), (-0.03, 0, 0.84), (0.00, 0, 1.36)]
    for a, b in zip(line, line[1:]):
        rod(a, b, 0.031, "3a2f35", 0.031, 6)
    for z, w in ((-0.02, 0.040), (0.10, 0.040), (0.98, 0.046), (1.06, 0.046)):
        lathe([(z - 0.030, w, w), (z + 0.030, w, w)], "8b8fa6", 8)
    rod((0.0, 0, 1.18), (0.0, 0, 1.44), 0.062, SLATE, 0.052, 7)
    ball((0.0, 0, 1.46), 0.066, "8b8fa6", detail=1)
    spike((0, 0, 1.48), (-0.45, 0, 1), 0.17, 0.040, "8b8fa6", 5)
    # The blade: out over what he looks at, and down.
    count = 9
    outer, inner = [], []
    for k in range(count + 1):
        t = k / count
        a = math.radians(96 - 104 * t)
        outer.append((-0.02 + 1.02 * math.sin(t * math.pi * 0.5) ** 0.92, 1.46 + 0.10 * math.sin(t * math.pi) - 0.56 * t ** 2.1))
        inner.append((0.0 + 0.985 * math.sin(t * math.pi * 0.5) ** 0.92, outer[-1][1] - 0.255 * (1.0 - t) ** 0.62 - 0.004))
    for k in range(count):
        a, b, c, d = outer[k], outer[k + 1], inner[k + 1], inner[k]
        m, n = [(a[i] + d[i]) / 2 for i in (0, 1)], [(b[i] + c[i]) / 2 for i in (0, 1)]
        slab([a, b, n, m], BLADE_BACK, 0.050)
        slab([m, n, c, d], BLADE, 0.030)
        e, g = (d[0], d[1] + 0.030), (c[0], c[1] + 0.030 * (1.0 - (k + 1) / count))
        shine(slab([e, g, (c[0], c[1] - 0.012), (d[0], d[1] - 0.012)], COLD, 0.040), COLD, 0.85)
    for x, z in ((0.17, 1.42), (0.34, 1.41)):
        ball((x, 0, z), 0.030, "14172a", (1, 1.1, 1), detail=1)


def r_cape():
    cloth("1a1d30", lambda u, v: (SHROUD, "5d6898")[int(u * 7) % 2] if v < 0.72 else ("3d4570", SHROUD)[int(u * 7) % 2], 14, 10,
          lambda u: ragged(u, 0.24, 13.0))


def pieces(letter, extra=(), arms=None):
    made = {}
    for piece, called in (("hips", "hips"), ("chest", "chest"), ("head", "head"), ("upper_arm", "upper"), ("forearm", "fore"),
                          ("hand", "hand"), ("thigh", "thigh"), ("shin", "shin"), ("foot", "foot")):
        job = globals().get("%s_%s" % (letter, called))
        made[piece] = job
    for one in extra:
        made[one] = globals()["%s_%s" % (letter, one)]
    return made


def files():
    made = {
        "vampire": pieces("v", ("cape",)), "werewolf": pieces("w"), "werewolf_beast": pieces("b"),
        "necromancer": pieces("n", ("weapon", "cape")), "reaper": pieces("r", ("weapon", "cape")),
    }
    stitched = pieces("f")
    stitched.update({
        "upper_arm": lambda: f_upper(UMBER, "6a5044"), "forearm": lambda: f_fore(UMBER, CLAY), "hand": lambda: f_hand(UMBER),
        "left_upper_arm": lambda: f_upper(ASH, ROSE), "left_forearm": lambda: f_fore(CLAY, ROSE), "left_hand": lambda: f_hand(ASH)})
    made["frankenstein"] = stitched
    return made


def main() -> int:
    only = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    base.clear_scene()
    for name, meshes in files().items():
        if not only or any(part in name for part in only):
            export(os.path.join(gear.GAME, "assets", "models", "paths", name + ".glb"), meshes)
    return 0


if __name__ == "__main__":
    sys.exit(main())
