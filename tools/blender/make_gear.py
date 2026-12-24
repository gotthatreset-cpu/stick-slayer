"""Model him, and everything he can buy: eight looks for each of eight slots.

    blender --background --python tools/blender/make_gear.py -- models [kind ...]
    blender --background --python tools/blender/make_gear.py -- icons <outdir> [slot ...]
    python tools/blender/pack_gear_icons.py <outdir> assets/sprites/gear_icons.png

models  writes assets/models/hero/body.glb and assets/models/gear/<slot>_<look>.glb.
        Each holds one mesh for each bone it is worn on (PARTS_OF below names
        them), standing round that bone's joint. hero_body.gd in the game puts
        them all together into one mesh.
icons   photographs the very same pieces for the shop.

Arms and legs are modelled hanging straight down from their joint at the origin.
Right-hand pieces are modelled; the game mirrors them for the left.

HE IS SEEN FROM ABOVE AND BEHIND HIS RIGHT SHOULDER. So the crown of a helmet,
the tops of his shoulders, his back, his cape and his weapon are most of him,
and every piece has to be as good from there as it is from the front, which is
what its icon shows.

The looks go from joke to legend, and every slot has the same eight moods, so
that a set looks like one: 0 rubbish, 1 leather, 2 iron and chain, 3 dark iron
and red, 4 silver, blue and gold, 5 ice, 6 dragon, 7 stars. From 5 on, something
in each gives off light.

He is a hundred pixels tall on a phone, so every shape here is fat and every
colour is loud. Nothing under two centimetres is ever seen.
"""

import math
import os
import sys

import bpy  # type: ignore  # provided by Blender, not pip
from mathutils import Matrix, Vector  # type: ignore

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import grim  # noqa: E402
import make_icons as icons  # noqa: E402
import make_props as props  # noqa: E402
import make_scatter as base  # noqa: E402
from gear_shapes import *  # noqa: E402,F401,F403
from gear_shapes import PARTS  # noqa: E402

GAME = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
ICON = 176


def mood(colour):
    """Everything he wears has been worn before. Plain greys are cloth that the
    game dyes, and himself is as he was drawn: those are left alone."""
    if colour[0:2] == colour[2:4] == colour[4:6] or colour in OWN:
        return colour
    return grim.text(colour, tint="4a4650", share=0.30, sat=0.62, dark=0.66, lift=0.01)


OWN = {"cdb5a3", "a8877a", "332f3a", "201d26", "1a1418", "17141b", "3a3338", "2a2429", "3a2a22", "1c1512", "4c382c",
       "2a2630", "8a4a44", "5c3a36", "b9b4bd"}
props.MOOD = mood
LOOKS = 8
R, F, T = HEAD_R, HAND_R, TORSO
BOTH = (-1, 1)


# --------------------------------------------------------------------- him
# He went down this road once before and did not come back all the way: black hair
# with one white lock, a scar, coals for eyes, a belted tunic, worn shoes.
#
# GREY AND WHITE ARE CLOTH, which the game dyes in the colour of his outfit:
# every colour here that is not meant to be dyed must not be a plain grey, not
# even the white of his eyes. hero_body.gd looks for exactly that.
#
# The pieces called _under are what he has on beneath armour, slim enough to
# stay inside it; head_under has only the hair that shows under a helmet.

PALE, DIM = "ffffff", "cccccc"
SKIN, BLUSH, HAIR, HAIR_LOW = "cdb5a3", "a8877a", "332f3a", "201d26"
EYE, IRIS, BROW = "1a1418", "ff6a2a", "17141b"
TROUSERS, TROUSERS_LOW = "3a3338", "2a2429"
SHOE, SOLE, STRAP = "3a2a22", "1c1512", "4c382c"


def lock(points, wide, colour=HAIR, flat=0.50):
    """A lock of hair: a flat tapering ribbon with a ridge, lying along `points`
    (in heads from the middle of his), fattest a third of the way down."""
    path = [Vector(h(*p)) for p in points]
    last = len(path) - 1
    made, faces = [], []
    for k, at in enumerate(path):
        way = (path[min(k + 1, last)] - path[max(k - 1, 0)]).normalized()
        out = (at - way * at.dot(way)).normalized()
        side = way.cross(out)
        w = wide * R * (0.80, 1.0, 0.72, 0.40, 0.0)[k if last == 4 else round(k * 4 / last)]
        if k == last:
            made.append(at)
            break
        made += [at + side * w, at + out * w * flat, at - side * w, at - out * w * flat * 0.5]
    for k in range(last - 1):
        for j in range(4):
            n = (j + 1) % 4
            faces.append((4 * k + j, 4 * k + n, 4 * k + 4 + n, 4 * k + 4 + j))
    tip, ring = len(made) - 1, 4 * (last - 1)
    for j in range(4):
        faces.append((ring + j, ring + (j + 1) % 4, tip))
    faces.append((3, 2, 1, 0))
    return sheet_of(made, faces, colour)


def face():
    ball((0, 0, 0), R, SKIN, (0.98, 0.98, 1.0), detail=3)
    ball(h(0.30, -0.42), 0.70 * R, SKIN, (1.0, 0.98, 0.74), detail=2)      # cheeks and chin
    for s in BOTH:
        ball(h(-0.06, -0.12, s * 1.00), 0.24 * R, SKIN, (0.75, 0.55, 1.1), detail=1)
        ball(h(0.850, -0.13, s * 0.38), 0.215 * R, EYE, (0.40, 0.95, 0.78), detail=2)
        shine(ball(h(0.945, -0.13, s * 0.35), 0.080 * R, IRIS, (0.5, 1.0, 0.85), detail=1), IRIS, 1.0)
        ball(h(0.800, -0.46, s * 0.56), 0.130 * R, BLUSH, (0.40, 1.0, 0.62), detail=1)
        rod(h(0.935, 0.235, s * 0.20), h(0.865, 0.315, s * 0.44), 0.056 * R, BROW, 0.056 * R, 5)
        rod(h(0.865, 0.315, s * 0.44), h(0.770, 0.270, s * 0.66), 0.056 * R, BROW, 0.036 * R, 5)
    ball(h(1.00, -0.30), 0.100 * R, SKIN, (0.9, 0.9, 0.8), detail=1)
    for a, b in (((0.955, 0.10, -0.30), (0.90, -0.46, -0.46)),):
        rod(h(*a), h(*b), 0.022 * R, "8a4a44", sides=4)      # he has met one of them before
    smile = [h(0.965 - y * y * 0.9, -0.585 - y * y * 0.6, y) for y in (-0.20, -0.10, 0.0, 0.10, 0.20)]
    for p, q in zip(smile, smile[1:]):
        rod(p, q, 0.024 * R, "5c3a36", sides=4)


def tail_of_hair():
    """Low at his neck, so that it shows whatever is on his head."""
    ball(h(-1.00, -0.40), 0.20 * R, DIM, (0.8, 1.0, 1.0), detail=1)
    ball(h(-1.22, -0.50), 0.27 * R, HAIR, (1.0, 0.95, 1.05), detail=1)
    rod(h(-1.24, -0.52), h(-1.62, -0.98), 0.25 * R, HAIR, 0.15 * R, 6)
    rod(h(-1.62, -0.98), h(-1.70, -1.36), 0.15 * R, HAIR_LOW, 0.010, 6)


def over(side, up, back, kick, wide, colour=HAIR):
    """A lock from the crown: it runs over his skull to the back and kicks out."""
    lock(((0.42, 0.98, side * 0.45), (-0.10, 1.16, side * 0.75), (-0.62, 0.98 * up, side * 0.95),
          (-1.02 * back, 0.62 * up, side * 1.05), (-1.36 * back, 0.62 * up + kick, side * 1.16)), wide, colour)


def body_head():
    face()
    dome(HAIR_LOW, 0.18, 1.05, 1.08, 12, 4)
    ball(h(-0.24, -0.06), 0.92 * R, HAIR_LOW, (0.94, 1.05, 1.0), detail=2)
    for side, up, back, kick, wide in ((0.0, 1.06, 1.0, 0.20, 0.40), (0.42, 1.02, 1.0, 0.10, 0.36),
                                       (-0.42, 1.02, 1.02, 0.14, 0.36)):
        over(side, up, back, kick, wide)
    for s in BOTH:      # down the sides and round to his neck
        lock(((0.36, 0.86, s * 0.62), (-0.10, 0.74, s * 0.98), (-0.48, 0.44, s * 1.08),
              (-0.84, 0.08, s * 0.98), (-1.20, -0.02, s * 0.98)), 0.36)
        lock(((0.28, 0.66, s * 0.82), (-0.04, 0.40, s * 1.10), (-0.34, 0.06, s * 1.12),
              (-0.66, -0.28, s * 0.96), (-0.94, -0.46, s * 0.92)), 0.32)
        lock(((0.40, 0.72, s * 0.78), (0.52, 0.42, s * 0.98), (0.52, 0.12, s * 1.02),
              (0.46, -0.16, s * 1.00), (0.40, -0.40, s * 0.96)), 0.19)
    for side, long in ((0.0, 1.0), (0.46, 0.90), (-0.46, 0.94)):     # a second layer behind
        lock(((-0.50, 0.86, side * 0.8), (-0.86, 0.50, side * 1.1), (-1.02, 0.14, side * 1.25),
              (-1.04, -0.22 * long, side * 1.3), (-1.18, -0.52 * long, side * 1.35)), 0.36, "2a2630")
    # The fringe, all blown to his left, and one lock that never joined in.
    lock(((0.10, 1.06, -0.50), (0.56, 1.00, -0.44), (0.94, 0.72, -0.26), (1.08, 0.46, 0.02), (1.10, 0.28, 0.28)), 0.32)
    lock(((0.06, 1.10, -0.10), (0.52, 1.08, 0.02), (0.90, 0.80, 0.26), (0.98, 0.50, 0.54), (0.90, 0.26, 0.78)), 0.33)
    lock(((0.14, 0.98, -0.70), (0.58, 0.84, -0.66), (0.86, 0.56, -0.58), (0.96, 0.34, -0.42), (1.00, 0.22, -0.22)), 0.25)
    lock(((-0.06, 1.02, 0.10), (0.06, 1.30, 0.14), (0.02, 1.48, 0.20), (-0.14, 1.60, 0.28), (-0.36, 1.62, 0.36)), 0.20, "b9b4bd")
    tail_of_hair()


def body_head_under():
    face()
    ball(h(-0.22, -0.10), 0.92 * R, HAIR_LOW, (0.92, 1.04, 0.98), detail=2)
    for s in BOTH:
        lock(((0.36, 0.26, s * 0.90), (0.46, 0.08, s * 1.00), (0.48, -0.10, s * 1.02), (0.44, -0.28, s * 0.99),
              (0.38, -0.46, s * 0.94)), 0.17)
        lock(((-0.30, -0.02, s * 0.98), (-0.56, -0.22, s * 0.92), (-0.76, -0.44, s * 0.80),
              (-0.92, -0.62, s * 0.74), (-1.14, -0.70, s * 0.76)), 0.27)
    lock(((0.74, 0.40, -0.40), (0.90, 0.30, -0.28), (1.00, 0.20, -0.10), (1.04, 0.13, 0.06), (1.04, 0.07, 0.20)), 0.17)
    tail_of_hair()


def body_hips():
    ball((0, 0, 0.0), 0.128, TROUSERS, (1.0, 1.16, 0.95))


def his_neck():
    rod((0, 0, T * 0.95), (0.012, 0, T + NECK - R * 0.6), BONE_R, SKIN, BONE_R * 0.95, 8)


def body_chest():
    his_neck()
    lathe([(-T * 0.40, 0.212, 0.236), (-T * 0.34, 0.206, 0.230), (T * 0.10, 0.142, 0.168),
           (T * 0.45, 0.158, 0.196, 0.008), (T * 0.78, 0.168, 0.220, 0.006), (T * 0.96, 0.140, 0.204),
           (T * 1.05, 0.086, 0.120)], PALE, 12)
    lathe([(-T * 0.46, 0.214, 0.238), (-T * 0.36, 0.216, 0.240)], DIM, 12)                  # the hem
    lathe([(T * 0.98, 0.146, 0.170), (T * 1.10, 0.138, 0.150), (T * 1.17, 0.100, 0.108)], DIM, 10)  # a scarf
    ball((0.130, -0.050, T * 0.99), 0.056, DIM, detail=1)
    rod((0.138, -0.060, T * 0.98), (0.188, -0.100, T * 0.70), 0.046, DIM, 0.062, 5)
    lathe([(T * 0.06, 0.158, 0.184), (T * 0.20, 0.158, 0.184)], STRAP, 12)                 # a belt
    block((0.160, 0, T * 0.13), (0.040, 0.090, 0.090), GOLD)
    block((-0.060, 0.196, T * 0.06), (0.110, 0.070, 0.110), STRAP)                         # and a pouch
    block((-0.060, 0.214, T * 0.115), (0.116, 0.052, 0.040), SHOE)
    for x, way in ((0.176, 1), (-0.168, -1)):                                              # its strap
        rod((x * 0.96, -0.150, T * 0.94), (x * 0.90, 0.120, T * 0.22), 0.026, STRAP, sides=5)


def body_chest_under():
    his_neck()
    lathe([(-0.02, 0.092, 0.108), (T * 0.35, 0.100, 0.122), (T * 0.72, 0.120, 0.168),
           (T * 0.93, 0.112, 0.175), (T * 1.06, 0.070, 0.090)], PALE, 10)


def body_upper_arm():
    ball((0, 0, 0), BONE_R * 1.10, SKIN)
    rod((0, 0, 0), (0, 0, -UPPER_ARM), BONE_R, SKIN, BONE_R * 0.95, 8)
    lathe([(-0.205, 0.122, 0.122), (-0.175, 0.126, 0.126), (-0.04, 0.112, 0.112), (0.045, 0.098, 0.098),
           (0.095, 0.050, 0.050)], PALE, 9)
    lathe([(-0.216, 0.130, 0.130), (-0.180, 0.132, 0.132)], DIM, 9)


def body_upper_arm_under():
    ball((0, 0, 0), BONE_R * 1.22, PALE)
    rod((0, 0, 0), (0, 0, -UPPER_ARM), BONE_R, PALE, BONE_R * 0.95, 8)


def body_forearm():
    ball((0, 0, 0), JOINT_R * 0.97, SKIN)
    rod((0, 0, 0), (0, 0, -FOREARM), BONE_R * 0.95, SKIN, BONE_R, 8)
    lathe([(-FOREARM * 0.88, 0.092, 0.092), (-FOREARM * 0.44, 0.098, 0.098)], STRAP, 8)    # a bracer
    for z in (0.50, 0.80):
        lathe([(-FOREARM * z - 0.014, 0.100, 0.100), (-FOREARM * z + 0.014, 0.100, 0.100)], SHOE, 8)


def body_hand():
    ball((0, 0, 0), F, SKIN, (1.0, 0.94, 1.0))
    ball((0.070, 0.070, 0.010), 0.046, SKIN, (1.0, 0.8, 1.25), detail=1)                   # a thumb


def body_thigh():
    ball((0, 0, 0), 0.104, TROUSERS)
    rod((0, 0, 0), (0, 0, -THIGH), 0.104, TROUSERS, 0.098, 8)


def body_shin():
    ball((0, 0, 0), 0.098, TROUSERS)
    rod((0, 0, 0), (0, 0, -SHIN * 0.72), 0.096, TROUSERS, 0.090, 8)
    rod((0, 0, -SHIN * 0.60), (0, 0, -SHIN), 0.074, TROUSERS_LOW, 0.074, 8)


def body_foot():
    """His own shoes."""
    shoe(SHOE, SOLE, 0.15, 1.02, STRAP)
    lathe([(0.030, 0.112, 0.112), (0.066, 0.114, 0.114)], STRAP, 9)
    block((0.020, -0.112, 0.048), (0.05, 0.03, 0.05), GOLD)


def body_foot_under():
    ball((-0.005, 0, -0.015), 0.084, SKIN)
    ball((TOE * 1.05, 0, -0.022), 0.082, SKIN, (1.25, 1.05, 0.95))
    rod((0, 0, -0.012), (TOE, 0, -0.022), 0.084, SKIN, 0.080, 8)


BODY = {"hips": body_hips, "chest": body_chest, "chest_under": body_chest_under, "head": body_head,
        "head_under": body_head_under, "upper_arm": body_upper_arm,
        "upper_arm_under": body_upper_arm_under, "forearm": body_forearm, "hand": body_hand,
        "thigh": body_thigh, "shin": body_shin, "foot": body_foot, "foot_under": body_foot_under}


# ------------------------------------------------------------------ weapons
# The hand is at z = 0, the cutting edge towards +x.

def grip(low, high, colour, pommel=GOLD, wide=0.032):
    rod((0, 0, low), (0, 0, high), wide, colour, sides=6)
    ball((0, 0, low), wide * 1.9, pommel, detail=1)


def stick():
    points = [(0.02, 0, -0.24), (-0.01, 0.01, 0.10), (0.05, -0.01, 0.42), (-0.01, 0.02, 0.72),
              (0.06, 0, 1.02)]
    for k, (a, b) in enumerate(zip(points, points[1:])):
        rod(a, b, 0.058 - k * 0.005, WOOD, 0.053 - k * 0.005, 6)
        ball(b, 0.056 - k * 0.005, BARK, detail=1)
    rod(points[-1], (0.068, 0, 1.045), 0.038, "e8c894", sides=6)
    rod((0.045, 0, 0.44), (0.21, -0.03, 0.64), 0.028, BARK, 0.018, 6)
    for x, y, z, turn in ((0.27, -0.03, 0.74, 0.5), (0.17, -0.04, 0.78, -0.35)):
        ball((x, y, z), 0.105, "6cc04f", (0.55, 0.22, 1.10), turn, 1)


def bent_sword():
    blade([(0.12, -0.085, 0.0, 0.085), (0.42, -0.080, 0.005, 0.095), (0.62, 0.015, 0.10, 0.185),
           (0.82, 0.02, 0.10, 0.175), (0.96, -0.06, 0.005, 0.07)],
          "8d8a84", "c2bcae", 0.045, (-0.08, 1.12))
    for x, z, s in ((-0.02, 0.30, 0.045), (0.10, 0.68, 0.050), (0.03, 0.90, 0.034)):
        ball((x, 0, z), s, "a8582c", (1, 1.15, 1.3), detail=1)
    rod((-0.19, 0, 0.14), (0.18, 0, 0.09), 0.042, WOOD, sides=6)
    grip(-0.18, 0.10, TAN, BARK, 0.036)


def iron_sword():
    blade([(0.13, -0.105, 0.0, 0.105), (0.90, -0.092, 0.0, 0.092)], "96a1b2", "e2e8f1", 0.045,
          (0.0, 1.16))
    slab([(-0.020, 0.16), (0.020, 0.16), (0.013, 0.82), (-0.013, 0.82)], "6c7686", 0.100)
    block((0, 0, 0.12), (0.40, 0.11, 0.08), IRON)
    for s in BOTH:
        ball((s * 0.21, 0, 0.12), 0.056, DARK, detail=1)
    grip(-0.20, 0.10, LEATHER, IRON, 0.036)


def long_blade():
    blade([(0.15, -0.100, 0.0, 0.100), (0.32, -0.078, 0.0, 0.078), (1.22, -0.072, 0.0, 0.072)],
          "a9bddd", "f6faff", 0.045, (0.0, 1.50))
    slab([(-0.018, 0.20), (0.018, 0.20), (0.011, 1.16), (-0.011, 1.16)], "58c8f0", 0.100)
    for s in BOTH:
        rod((0, 0, 0.12), (s * 0.22, 0, 0.18), 0.048, GOLD, 0.034, 6)
        ball((s * 0.23, 0, 0.19), 0.052, GOLD, detail=1)
    ball((0, 0, 0.125), 0.078, RED, detail=1)
    grip(-0.25, 0.10, RED, GOLD, 0.036)


def war_axe():
    rod((0, 0, -0.32), (0, 0, 1.24), 0.046, WOOD, 0.044, 7)
    for z in (0.48, 0.62):
        rod((0, 0, z), (0, 0, z + 0.06), 0.062, IRON, sides=7)
    ball((0, 0, -0.32), 0.074, IRON, detail=1)
    # The bit: a crescent, dark inside and bright along its edge.
    slab([(0.02, 0.84), (0.18, 0.78), (0.30, 0.58), (0.38, 0.70), (0.40, 0.92), (0.38, 1.14),
          (0.30, 1.28), (0.18, 1.06), (0.02, 1.00)], "59637a", 0.090)
    slab([(0.30, 0.54), (0.43, 0.68), (0.49, 0.92), (0.43, 1.16), (0.30, 1.32), (0.375, 1.12),
          (0.395, 0.92), (0.375, 0.72)], "f2f6fc", 0.11)
    slab([(0.11, 0.865), (0.27, 0.78), (0.31, 0.92), (0.27, 1.06), (0.11, 0.975)], RED, 0.112)
    spike((-0.02, 0, 0.92), (-1, 0, 0.1), 0.28, 0.085, STEEL)
    spike((0, 0, 1.22), (0, 0, 1), 0.22, 0.062, STEEL)
    block((0, 0, 0.92), (0.14, 0.15, 0.26), DARK)


def moon_sabre():
    points = []
    for k in range(8):
        t = k / 7.0
        bend = -0.36 * t * t + 0.15 * math.sin(t * math.pi)
        wide = 0.095 + 0.065 * math.sin(min(t * 1.25, 1.0) * math.pi * 0.75)
        wide *= 1.0 - max(t - 0.72, 0.0) * 2.4
        points.append((0.15 + t * 1.18, bend - wide * 0.75, bend - wide * 0.05, bend + wide))
    blade(points, "8090f0", "e6ecff", 0.045, (-0.48, 1.42))
    for a, b in zip(points, points[1:]):
        shine(rod((a[3], 0, a[0]), (b[3], 0, b[0]), 0.022, "cfe0ff", sides=5), "dbe8ff", 0.75)
    moon = [(math.cos(a) * 0.21, 0.14 + math.sin(a) * 0.21) for a in
            (math.radians(-200 + k * 24) for k in range(10))]
    inner = [(math.cos(a) * 0.16, 0.205 + math.sin(a) * 0.155) for a in
             (math.radians(16 - k * 24) for k in range(10))]
    slab(moon + inner, "f1f3ff", 0.11)
    gem((0, 0, 0.10), 0.078, "7a8cff")
    grip(-0.22, 0.04, "39407e", "f1f3ff", 0.036)


def dragon_fang():
    points = []
    for k in range(8):
        t = k / 7.0
        bend = 0.17 * math.sin(t * math.pi * 0.9) - 0.18 * t * t
        wide = (0.19 - 0.13 * t) * (1.12 if k % 2 else 0.94)
        points.append((0.16 + t * 1.14, bend - wide, bend - wide * 0.15, bend + wide * 0.95))
    blade(points, "c9a878", "fff3d6", 0.06, (-0.18, 1.50))
    for k in range(6):      # fire in the crack down the middle of it
        a, b = points[k], points[k + 1]
        shine(rod((a[2] + 0.02 * (-1) ** k, 0, a[0]), (b[2] - 0.02 * (-1) ** k, 0, b[0]),
                  0.074 - k * 0.003, EMBER, sides=4), "ff7a1e", 0.95)
    for k in range(4):
        z = 0.32 + k * 0.23
        x = 0.16 * math.sin(k * 0.8) - 0.13
        spike((x + 0.02, 0, z), (-1, 0, 0.75), 0.20 - k * 0.02, 0.058, BLOOD)
    ball((0, 0, 0.13), 0.135, SCALE, (1.5, 0.8, 0.75), detail=1)
    for s in BOTH:
        horn([(s * 0.12, 0, 0.12), (s * 0.27, 0, 0.15), (s * 0.33, 0, 0.32)], 0.062, BLOOD)
    for s in BOTH:
        gem((0.0, s * 0.085, 0.13), 0.066, "ffb03a", 0.95)
    grip(-0.24, 0.06, BLOOD, SCALE, 0.040)


def star_cleaver():
    # As broad as he is, and the edge is a strip of light.
    slab([(-0.14, 0.20), (0.24, 0.20), (0.33, 0.42), (0.38, 1.14), (0.22, 1.52), (0.02, 1.36),
          (-0.16, 1.28)], NIGHT, 0.080)
    slab([(-0.10, 0.26), (0.15, 0.26), (0.22, 0.46), (0.24, 1.10), (0.13, 1.33), (0.0, 1.25),
          (-0.11, 1.17)], "6a58f0", 0.105)
    edge = [(0.24, 0.18), (0.355, 0.40), (0.415, 1.14), (0.22, 1.62)]
    for a, b in zip(edge, edge[1:]):
        shine(slab([(a[0] - 0.070, a[1] + 0.02), a, b, (b[0] - 0.070, b[1] - 0.06)], STAR, 0.12),
              "ffdf6e", 0.8)
    back = [(-0.14, 0.20), (-0.17, 1.28), (0.02, 1.38), (0.22, 1.57)]
    for a, b in zip(back, back[1:]):
        rod((a[0], 0, a[1]), (b[0], 0, b[1]), 0.042, GOLD, sides=5)
    for s in BOTH:
        star_at((0.06, s * 0.055, 0.82), 0.175, "fff6c8", (0, s, 0), 1.0, thick=0.25)
        star_at((0.07, s * 0.055, 0.46), 0.066, "ffe58a", (0, s, 0), 0.9, 4)
        star_at((0.07, s * 0.055, 1.14), 0.070, "ffe58a", (0, s, 0), 0.9, 4)
        rod((0, 0, 0.12), (s * 0.29, 0, 0.21), 0.068, GOLD, 0.024, 6)
        star_at((0, s * 0.065, 0.12), 0.12, "fffbe0", (0, s, 0), 1.0)
    grip(-0.27, 0.06, DUSK, GOLD, 0.042)


WEAPONS = (stick, bent_sword, iron_sword, long_blade, war_axe, moon_sabre, dragon_fang,
           star_cleaver)


# ------------------------------------------------------------------ helmets
# The middle of his head is the origin. Measured in head radii.

def h(x, z, y=0.0):
    return (x * R, y * R, z * R)


def dome(colour, low=0.0, wide=1.12, tall=1.16, sides=12, rows=5):
    """The top of a ball, from `low` up."""
    rings = []
    start = math.asin(max(min(low / tall, 1.0), -1.0))
    for k in range(rows + 1):
        a = start + (math.pi / 2 - start) * k / rows
        r = max(math.cos(a) * wide, 0.02)
        rings.append((math.sin(a) * tall * R, r * R))
    return lathe(rings, colour, sides)


def hoop(low, high, wide, colour, top=None, sides=12):
    top = wide if top is None else top
    return lathe([(low * R, wide * R), (high * R, top * R)], colour, sides)


def crest(points, thick, colour, width=0.10):
    """A fin over the top of his head, from front to back."""
    return slab([(x * R, z * R) for x, z in points], colour, width * R * 2)


def pot():
    before = len(PARTS)
    hoop(0.02, 1.10, 1.17, "7f9bb8", 1.12)
    hoop(1.10, 1.24, 1.12, "a3bcd6", 0.94)
    hoop(-0.08, 0.14, 1.28, "eef3f8", 1.28)
    hoop(0.58, 0.76, 1.19, "d8503f", 1.17)
    rod(h(-1.1, 0.62), h(-2.40, 0.80), 0.19 * R, "3d4452", 0.23 * R, 7)
    ball(h(-2.42, 0.805), 0.25 * R, "3d4452", detail=1)
    ball(h(0.10, 1.23, -0.35), 0.24 * R, "5f7896", (1, 1, 0.35), detail=1)
    for obj in PARTS[before:]:
        put(obj, (0, 0, 0), (0.10, -0.16, 0.35))


def leather_cap():
    dome(LEATHER, 0.10, 1.12, 1.15)
    for k in range(3):
        a = k * math.pi / 3 + 0.26
        points = [h(math.cos(a) * math.cos(b) * 1.14, math.sin(b) * 1.17,
                    math.sin(a) * math.cos(b) * 1.14) for b in (0.12, 0.8, 1.57, 2.34, 3.02)]
        for p, q in zip(points, points[1:]):
            rod(p, q, 0.075 * R, TAN, sides=4)
    hoop(0.0, 0.28, 1.19, HIDE, 1.18)
    for s in BOTH:       # flaps over his ears
        slab([(-0.55 * R, 0.10 * R), (0.16 * R, 0.10 * R), (0.06 * R, -0.62 * R),
              (-0.16 * R, -0.86 * R), (-0.42 * R, -0.62 * R)], LEATHER, 0.12 * R, s * 1.04 * R)
        ball(h(-0.18, -0.46, s * 1.12), 0.13 * R, GOLD, (1, 0.5, 1), detail=1)
    ball(h(0, 1.20), 0.20 * R, GOLD, detail=1)


def iron_helm():
    dome("a9b4c4", 0.12, 1.15, 1.24, 10)
    hoop(0.02, 0.36, 1.23, IRON, 1.21, 10)
    for k in range(8):
        a = k * math.tau / 8
        ball(h(math.cos(a) * 1.24, 0.19, math.sin(a) * 1.24), 0.10 * R, "eef2f8", detail=1)
    for a in (0.0, math.pi / 2):       # two straps crossing on top
        put(crest([(-1.10, 0.35), (-0.74, 0.98), (0.0, 1.34), (0.74, 0.98), (1.10, 0.35),
                   (0.70, 0.80), (0.0, 1.12), (-0.70, 0.80)], 0, IRON, 0.13), (0, 0, 0), (0, 0, a))
    slab([(0.98 * R, 0.20 * R), (1.28 * R, 0.20 * R), (1.32 * R, -0.50 * R), (1.10 * R, -0.50 * R)],
         "c9d2de", 0.30 * R)
    for s in BOTH:
        slab([(-0.80 * R, 0.10 * R), (0.40 * R, 0.10 * R), (0.46 * R, -0.62 * R),
              (-0.40 * R, -0.80 * R), (-0.76 * R, -0.30 * R)], "93a0b2", 0.14 * R, s * 1.02 * R)
    spike(h(0, 1.22), (0, 0, 1), 0.34 * R, 0.16 * R, "dfe6ef")


def horned_helm():
    dome("5d6679", 0.08, 1.16, 1.20, 10)
    hoop(0.0, 0.38, 1.25, GOLD, 1.23, 10)
    for k in range(8):
        a = k * math.tau / 8 + 0.2
        ball(h(math.cos(a) * 1.26, 0.19, math.sin(a) * 1.26), 0.115 * R, RED, detail=1)
    crest([(-1.12, 0.45), (-0.74, 1.04), (0.0, 1.40), (0.80, 1.02), (1.10, 0.45), (0, 0.9)], 0,
          "8793ad", 0.12)
    for s in BOTH:       # a bull's: out, forward and up
        ball(h(0.0, 0.62, s * 0.98), 0.40 * R, GOLD, detail=1)
        horn([h(0.0, 0.62, s * 0.98), h(0.10, 0.80, s * 1.62), h(0.50, 1.26, s * 2.02),
              h(0.86, 1.98, s * 1.96)], 0.37 * R, BONES)
        slab([(0.30 * R, 0.06 * R), (1.10 * R, 0.06 * R), (1.14 * R, -0.34 * R), (0.80 * R, -0.80 * R),
              (0.40 * R, -0.74 * R), (0.56 * R, -0.22 * R)], "474f60", 0.14 * R, s * 0.88 * R)


def knights_visor():
    dome("dfe7f2", -0.55, 1.18, 1.22, 12, 6)
    hoop(-1.00, -0.50, 1.06, "b6c2d4", 1.04)
    hoop(-1.06, -0.88, 1.20, GOLD, 1.14)
    # The visor comes to a point, and has one dark slit and some holes.
    lathe([(-0.70 * R, 0.72 * R, 0.84 * R, 0.40 * R), (-0.12 * R, 1.12 * R, 0.98 * R, 0.46 * R),
           (0.40 * R, 0.80 * R, 0.98 * R, 0.42 * R)], "f4f8ff", 9, 0.0)
    for a in (-1.5, -0.85, -0.2, 0.2, 0.85, 1.5):
        block(h(0.44 + math.cos(a) * 0.95, 0.17, math.sin(a) * 1.02), (0.36 * R, 0.24 * R, 0.15 * R),
              "20263a")
    for s in BOTH:
        for x in (0.62, 0.92):
            ball(h(x, -0.36, s * (0.82 - (x - 0.5) * 0.55)), 0.09 * R, "20263a", detail=1)
        ball(h(0.05, 0.30, s * 1.12), 0.20 * R, GOLD, (1, 0.5, 1), detail=1)
    crest([(-1.10, 0.50), (-0.78, 1.04), (0.0, 1.36), (0.70, 1.04), (1.0, 0.60), (0, 0.9)], 0, GOLD, 0.09)
    # A plume, blown back.
    horn([h(0.15, 1.20), h(-0.35, 1.80), h(-1.10, 1.96), h(-1.80, 1.50), h(-2.20, 0.70)], 0.40 * R,
         BLUE, 6, 0.08 * R)
    for s in BOTH:
        horn([h(-0.35, 1.55, s * 0.22), h(-1.05, 1.64, s * 0.34), h(-1.65, 1.10, s * 0.40)], 0.24 * R,
             "6fa0ff", 5, 0.05 * R)


def frost_crown():
    dome("8fd2f6", 0.02, 1.10, 1.08, 9)
    hoop(0.02, 0.46, 1.21, DEEP_ICE, 1.28, 10)
    for k in range(10):
        a = k * math.tau / 10
        tall = 1.45 if k == 0 else (0.80, 1.15)[k % 2]
        x, y = math.cos(a), math.sin(a)
        crystal(h(x * 1.14, 0.26, y * 1.14), (x * 0.42, y * 0.42, 1.0), tall * R, 0.26 * R)
    for k in range(8):
        a = k * math.tau / 8 + 0.2
        spike(h(math.cos(a) * 1.18, 0.12, math.sin(a) * 1.18), (0, 0, -1), (0.46, 0.28)[k % 2] * R,
              0.13 * R, FROST, 4, 0.2)
    crystal(h(0, 1.0), (0, 0, 1), 0.60 * R, 0.30 * R)
    gem(h(1.22, 0.30), 0.24 * R, "3f8cff", 0.9)


def dragon_skull():
    dome(BONES, -0.05, 1.18, 1.14, 10)
    # The upper jaw, out over his face, and what it has left of its teeth.
    put(lathe([(0, 0.62 * R, 0.84 * R), (0.75 * R, 0.52 * R, 0.64 * R), (1.30 * R, 0.30 * R, 0.42 * R)],
              "fff2d2", 8), h(0.62, 0.22), (0, math.radians(98), 0))
    for s in BOTH:
        for k in range(4):
            x = 0.75 + k * 0.32
            spike(h(x, -0.16 - k * 0.05, s * (0.56 - k * 0.07)), (0.15, 0, -1), (0.50 - k * 0.04) * R,
                  0.15 * R, WHITE, 4)
        ball(h(0.62, 0.52, s * 0.86), 0.32 * R, "2a0d14", (1.1, 0.5, 0.85), detail=1)
        gem(h(0.70, 0.50, s * 0.98), 0.20 * R, "ff7a1e", 1.0)
        horn([h(-0.20, 0.82, s * 0.68), h(-0.80, 1.34, s * 1.05), h(-1.65, 1.60, s * 1.22),
              h(-2.35, 1.38, s * 1.10)], 0.36 * R, SCALE)
        slab([(-0.80 * R, 0.0), (0.10 * R, 0.0), (-0.10 * R, -0.62 * R), (-0.70 * R, -0.50 * R)], SCALE,
             0.16 * R, s * 0.98 * R)
    for k in range(4):
        spike(h(0.60 - k * 0.48, 1.02 + 0.12 * math.sin(k)), (-0.55, 0, 1), 0.52 * R, 0.19 * R, SCALE)


def halo_helm():
    dome("fbf7ea", -0.45, 1.17, 1.24, 12, 6)
    hoop(-0.92, -0.42, 1.04, NIGHT, 1.06)
    hoop(0.26, 0.50, 1.25, GOLD, 1.22)
    # A dark face with light behind it.
    lathe([(-0.62 * R, 0.74 * R, 0.86 * R, 0.30 * R), (-0.10 * R, 0.96 * R, 0.98 * R, 0.34 * R),
           (0.26 * R, 0.90 * R, 0.98 * R, 0.30 * R)], DUSK, 10, 0.0)
    for a in (-1.35, -0.45, 0.45, 1.35):
        shine(block(h(0.34 + math.cos(a) * 0.90, 0.02, math.sin(a) * 0.98),
                    (0.44 * R, 0.30 * R, 0.17 * R), "9fe8ff"), "a8ecff", 1.0)
    crest([(-1.18, 0.50), (-0.80, 1.10), (0.0, 1.46), (0.86, 1.06), (1.22, 0.36), (0, 0.9)], 0, GOLD, 0.12)
    for s in BOTH:
        feathers(h(-0.10, 0.30, s * 1.10), (-0.75, s * 0.42, 0.85), 3, ("ffffff", "fff3cf", STAR),
                 1.75 * R, 0.52 * R, (0.30, s, 0.0), 0.11 * R)
        ball(h(-0.02, 0.28, s * 1.18), 0.25 * R, GOLD, (1, 0.5, 1), detail=1)
    steps = 14
    for k in range(steps):
        a, b = k * math.tau / steps, (k + 1) * math.tau / steps
        shine(rod(h(-0.05 + math.cos(a) * 1.00, 2.00, math.sin(a) * 1.00),
                  h(-0.05 + math.cos(b) * 1.00, 2.00, math.sin(b) * 1.00), 0.15 * R, GLOW, sides=6),
              "ffe27a", 0.95)


HELMETS = (pot, leather_cap, iron_helm, horned_helm, knights_visor, frost_crown, dragon_skull,
           halo_helm)


# ------------------------------------------------------------------- chests
# The middle of his hips is the origin, the line of his shoulders at z = TORSO.

def trunk(colour, wide=1.0, low=-0.06, high=1.04, sides=10):
    """Narrow at the waist, broad and deep in the chest."""
    w = wide
    return lathe([
        (T * low, 0.140 * w, 0.162 * w), (T * 0.20, 0.134 * w, 0.158 * w, 0.004),
        (T * 0.48, 0.158 * w, 0.196 * w, 0.010), (T * 0.78, 0.180 * w, 0.232 * w, 0.010),
        (T * 0.95, 0.158 * w, 0.222 * w), (T * high, 0.095 * w, 0.130 * w),
    ], colour, sides)


def neck_of(colour, wide=1.0):
    lathe([(T * 0.96, 0.120 * wide, 0.150 * wide), (T * 1.16, 0.098 * wide, 0.108 * wide)], colour, 10)


def band(z, colour, wide=1.0, tall=0.05, rx=0.145, ry=0.170):
    lathe([(T * z - tall / 2, rx * wide, ry * wide), (T * z + tall / 2, rx * wide, ry * wide)], colour, 10)


def belt(colour, buckle, z=0.08, wide=1.0):
    band(z, colour, wide * 1.04, 0.075)
    for x in (0.152, -0.152):
        block((x * wide, 0, T * z), (0.045, 0.085, 0.085), buckle)


def old_shirt():
    trunk("efe3c4", 0.96, -0.22, 1.02)
    for k in range(10):      # a hem nobody finished
        a = k * math.tau / 10
        spike((math.cos(a) * 0.120, math.sin(a) * 0.140, -0.09), (0, 0, -1), 0.05 + 0.035 * (k % 2),
              0.058, "efe3c4", 4)
    for x, y, z, c, turn in ((-0.158, -0.06, 0.62, "e0663a", 0.25), (0.165, 0.07, 0.60, "6fa1d8", -0.2)):
        put(block((0, 0, 0), (0.035, 0.150, 0.150), c), (x, y, T * z), (turn, 0, 0.25 if x < 0 else 0.3))
    block((-0.005, -0.170, T * 0.30), (0.115, 0.035, 0.115), "7cba5a", 0.25)
    for z in (0.28, 0.48, 0.68):
        ball((0.140 + 0.045 * (z > 0.3), 0, T * z), 0.024, HIDE, detail=1)


def leather_vest():
    trunk(LEATHER, 1.0, -0.10, 1.02)
    neck_of(TAN)
    belt(HIDE, GOLD, 0.04)
    for s in BOTH:       # straps crossing on his back, and over his chest
        rod((-0.175, s * 0.13, T * 0.90), (-0.150, -s * 0.10, T * 0.22), 0.028, HIDE, sides=5)
        rod((0.185, s * 0.13, T * 0.88), (0.150, -s * 0.05, T * 0.30), 0.024, HIDE, sides=5)
    ball((-0.178, 0, T * 0.60), 0.048, GOLD, (0.5, 1, 1), detail=1)
    for s in BOTH:
        block((0.02, s * 0.215, T * 0.52), (0.10, 0.025, 0.05), TAN)


def mail_rows(start, step, count, tall, over):
    rows = []
    for k in range(count):
        z = T * (start + k * step)
        t = max(min(z / T, 1.0), 0.0)
        bulge = math.sin(t * math.pi * 0.80)
        rows.append((z + tall, z - over, 0.142 + 0.042 * bulge, 0.166 + 0.070 * bulge, 0.004))
    return rows


def chain_mail():
    trunk("6d7787", 0.95, -0.10, 1.00)
    scales(mail_rows(-0.08, 0.165, 6, 0.095, 0.025), ("b3bdcb", "828da0"), 9, 1.08)
    neck_of("c9d2de", 1.05)
    belt(LEATHER, "e3e9f1", 0.08, 1.12)
    for x in (0.172, -0.172):      # a red strip down his front and his back
        put(slab([(-0.065, -0.10), (0.065, -0.10), (0.085, T * 0.86), (-0.085, T * 0.86)], "c23a34", 0.045),
            (x, 0, 0), (0, 0.04 if x > 0 else -0.04, math.pi / 2))


def iron_plate():
    trunk("3f4654", 0.92, -0.10, 1.02)
    trunk("6b7690", 1.06, 0.30, 0.98)
    for k in range(4):     # hoops over his belly
        band(-0.04 + k * 0.10, ("555f74", "8490a8")[k % 2], 1.14 - 0.02 * k, 0.05)
    for s in BOTH:         # shoulder blades
        ball((-0.135, s * 0.105, T * 0.72), 0.105, "8793ad", (0.65, 0.95, 1.15), detail=1)
        ball((0.140, s * 0.095, T * 0.72), 0.105, "8793ad", (0.65, 0.95, 1.0), detail=1)
    for x in (-1, 1):
        rod((x * 0.185, -0.15, T * 0.92), (x * 0.165, 0.12, T * 0.24), 0.040, RED, sides=5)
    ball((-0.212, -0.02, T * 0.58), 0.056, GOLD, (0.5, 1, 1), detail=1)
    neck_of(DARK, 1.15)


def knights_plate():
    trunk("cfdaea", 0.96, -0.10, 1.02)
    trunk("f2f6fd", 1.08, 0.32, 0.99)
    for x, flip in ((-0.196, -1), (0.200, 1)):     # a blue field with a gold star, both sides
        put(slab([(-0.10, T * 0.34), (0.10, T * 0.34), (0.145, T * 0.62), (0.11, T * 0.92), (-0.11, T * 0.92),
                  (-0.145, T * 0.62)], BLUE, 0.05), (x * 0.90, 0, 0), (0, 0, math.pi / 2))
        star_at((x * 1.03, 0, T * 0.66), 0.085, GOLD, (flip, 0, 0), 0.0, 4, thick=0.3)
    band(0.30, GOLD, 1.14, 0.045, 0.145, 0.172)
    belt(GOLD, BLUE, 0.04, 1.06)
    for k in range(6):
        a = k * math.tau / 6 + 0.5
        put(slab([(-0.085, 0.0), (0.085, 0.0), (0.075, -0.15), (0.0, -0.19), (-0.075, -0.15)], "e6edf8", 0.035),
            (math.cos(a) * 0.145, math.sin(a) * 0.170, 0.02), (0, 0, a + math.pi / 2))
    neck_of(GOLD, 1.18)


def frost_plate():
    trunk("6fbfe8", 0.98, -0.10, 1.00, 9)
    trunk(ICE, 1.06, 0.36, 0.98, 8)
    for k in range(9):
        a = k * math.tau / 9
        spike((math.cos(a) * 0.135, math.sin(a) * 0.160, 0.02), (math.cos(a) * 0.35, math.sin(a) * 0.35, -1),
              (0.21, 0.14)[k % 2], 0.060, (ICE, FROST)[k % 2], 4, 0.2)
    for s in BOTH:         # a spine of ice, fanned
        crystal((-0.13, s * 0.075, T * 0.84), (-0.85, s * 0.55, 0.95), 0.34, 0.066)
        crystal((-0.14, s * 0.060, T * 0.58), (-1.0, s * 0.55, 0.45), 0.26, 0.056)
    crystal((-0.14, 0, T * 0.74), (-1.0, 0, 0.80), 0.40, 0.070)
    gem((0.185, 0, T * 0.66), 0.075, "2f7dff", 1.0)
    for s in BOTH:
        ball((0.140, s * 0.10, T * 0.72), 0.095, FROST, (0.6, 1, 1), detail=1)
    neck_of(FROST, 1.15)


def dragon_scale():
    trunk(BLOOD, 0.97, -0.12, 1.02)
    scales(mail_rows(-0.10, 0.195, 5, 0.120, 0.045), (SCALE, "ea5540"), 8, 1.13)
    for k in range(4):     # a ridge of bone down his back, with fire showing through
        spike((-0.160, 0.0, T * (0.16 + k * 0.23)), (-1, 0, 0.70), 0.17 + 0.035 * k, 0.066, BONES)
        if k < 3:
            for s in BOTH:
                shine(ball((-0.172, s * 0.055, T * (0.30 + k * 0.23)), 0.036, EMBER, detail=1), "ff9a30", 1.0)
    gem((0.185, 0, T * 0.66), 0.080, "ff9a30", 1.0, (0.6, 1, 1.2))
    belt("3a0d16", EMBER, 0.02, 1.10)
    neck_of(BONES, 1.15)


def star_plate():
    trunk(DUSK, 0.97, -0.12, 1.02)
    trunk(NIGHT, 1.08, 0.28, 0.99)
    for x, flip in ((-0.196, -1), (0.200, 1)):
        for s in BOTH:
            rod((x * 0.88, s * 0.165, T * 0.92), (x * 0.86, s * 0.02, T * 0.30), 0.026, GOLD, sides=5)
        star_at((x * 1.02, 0, T * 0.70), 0.135, "fffbe0", (flip, 0, 0), 1.0, thick=0.3)
    band(0.28, GOLD, 1.13, 0.05, 0.145, 0.172)
    belt(GOLD, "9fe8ff", 0.04, 1.08)
    for k in range(7):
        a = k * math.tau / 7 + 0.45
        put(slab([(-0.080, 0.0), (0.080, 0.0), (0.060, -0.17), (0.0, -0.24), (-0.060, -0.17)],
                 ("fbf7ea", "ffe9a6")[k % 2], 0.035),
            (math.cos(a) * 0.148, math.sin(a) * 0.174, 0.02), (0, 0, a + math.pi / 2))
    neck_of(GOLD, 1.20)


CHESTS = (old_shirt, leather_vest, chain_mail, iron_plate, knights_plate, frost_plate, dragon_scale,
          star_plate)


# ---------------------------------------------------------------- shoulders
# The right one: the joint is the origin, the arm hangs down, outwards is -y.
# They are bought with the chest. From above they are half of how broad he is.

def cap(colour, wide=0.135, tall=0.13, low=-0.05, sides=9, out=-0.022):
    """A bowl over the top of the arm."""
    rings = [(low, wide * 1.06, wide * 1.10)]
    for k in range(5):
        a = k * math.pi / 2 / 4.5
        rings.append((math.sin(a) * tall, math.cos(a) * wide, math.cos(a) * wide * 1.05))
    return put(lathe(rings, colour, sides), (0, out, 0), (0.22, 0, 0))


def rim(colour, low, wide, tall=0.032, sides=9, out=-0.022):
    return put(lathe([(low - tall / 2, wide, wide * 1.05), (low + tall / 2, wide * 0.985, wide * 1.035)],
                     colour, sides), (0, out, 0), (0.22, 0, 0))


def sleeve(colour, long=0.20, wide=0.100, low=None, sides=8):
    return lathe([(-long, low or wide * 1.10, low or wide * 1.10), (-0.02, wide, wide),
                  (0.070, wide * 0.80, wide * 0.80)], colour, sides)


def shoulder_0():
    sleeve("efe3c4", 0.18, 0.106, 0.132)
    lathe([(-0.200, 0.136, 0.136), (-0.160, 0.134, 0.134)], "d0bd90", 8)


def shoulder_1():
    sleeve(TAN, 0.20, 0.094)
    cap(LEATHER, 0.134, 0.11, -0.06)
    rim(HIDE, -0.060, 0.152, 0.040)
    ball((0.0, -0.10, 0.085), 0.030, GOLD, detail=1)


def shoulder_2():
    sleeve("6d7787", 0.20, 0.098)
    scales([(-0.10, -0.23, 0.118, 0.118, 0), (-0.01, -0.13, 0.122, 0.122, 0)], ("b3bdcb", "828da0"), 8, 1.10)
    cap("c9d2de", 0.122, 0.11, -0.01)


def shoulder_3():
    sleeve("3f4654", 0.20, 0.092)
    cap("555f74", 0.148, 0.10, -0.12)
    cap("8793ad", 0.152, 0.135, -0.03)
    rim(RED, -0.035, 0.168, 0.040)
    spike((0.0, -0.06, 0.11), (0, -0.55, 1), 0.15, 0.055, "eef3fa")


def shoulder_4():
    sleeve("9fb0cc", 0.22, 0.094)
    for k, (low, wide) in enumerate(((-0.17, 0.138), (-0.10, 0.156), (-0.02, 0.172))):
        cap(("cfdaea", "e6edf8", "ffffff")[k], wide, 0.11 + 0.016 * k, low, 9, -0.02 - 0.010 * k)
        rim(GOLD, low, wide * 1.09, 0.028, 9, -0.02 - 0.010 * k)
    ball((0.0, -0.115, 0.095), 0.050, BLUE, detail=1)


def shoulder_5():
    sleeve("6fbfe8", 0.20, 0.094, sides=7)
    cap(ICE, 0.154, 0.12, -0.06, 7)
    for way, long in (((-0.35, -0.75, 1), 0.34), ((0.45, -0.65, 0.9), 0.25), ((-0.9, -0.6, 0.6), 0.25)):
        crystal((way[0] * 0.05, -0.05, 0.05), way, long, 0.070)
    for x, y in ((-0.10, -0.08), (0.0, -0.15), (0.10, -0.08)):
        spike((x, y, -0.05), (0, -0.2, -1), 0.14, 0.046, FROST, 4, 0.2)


def shoulder_6():
    sleeve(BLOOD, 0.22, 0.094)
    scales([(-0.06, -0.22, 0.132, 0.132, 0), (0.04, -0.11, 0.146, 0.146, 0)], (SCALE, "ea5540"), 7, 1.13)
    cap("ea5540", 0.138, 0.13, 0.0, 8)
    horn([(0, -0.07, 0.09), (-0.02, -0.17, 0.22), (-0.12, -0.20, 0.34)], 0.072, BONES)
    horn([(0.06, -0.06, 0.08), (0.08, -0.14, 0.17), (0.02, -0.19, 0.25)], 0.050, BONES)


def shoulder_7():
    sleeve(DUSK, 0.22, 0.094)
    cap("fbf7ea", 0.172, 0.14, -0.07, 10)
    rim(GOLD, -0.075, 0.190, 0.044, 10)
    feathers((-0.04, -0.08, 0.10), (-0.65, -0.75, 0.75), 3, (GOLD, "fffaf0", STAR), 0.36, 0.11, (0.4, -0.6, 0.7), 0.03)
    star_at((0.035, -0.115, 0.115), 0.085, "fffbe0", (0.1, -0.7, 0.75), 1.0)


SHOULDERS = (shoulder_0, shoulder_1, shoulder_2, shoulder_3, shoulder_4, shoulder_5, shoulder_6,
             shoulder_7)


# ------------------------------------------------------------------- gloves
# The right one. The middle of his fist is the origin, his elbow at z = FOREARM;
# the back of his hand is -y.

def fist(colour, size=1.12, knuckles=None, detail=2):
    ball((0, 0, 0), F * size, colour, (1.04, 1.0, 0.98), detail=detail)
    if knuckles:
        for k in range(4):
            x = F * (-0.48 + k * 0.32)
            ball((x, F * -0.82 * size, F * -0.42), F * 0.28, knuckles, (0.9, 0.8, 1.2), detail=1)


def cuff(colour, low=0.08, high=0.20, wide=0.094, top=0.114, sides=8):
    return lathe([(low, wide, wide), (high, top, top)], colour, sides)


def mittens():
    fist("e0483c", 1.18)
    ball((F * 0.95, -F * 0.1, F * 0.35), F * 0.50, "e0483c", (0.8, 0.9, 1.25), detail=1)
    lathe([(-0.018, F * 1.19, F * 1.17), (0.018, F * 1.19, F * 1.17)], WHITE, 10)
    cuff("f6f3ec", 0.085, 0.185, 0.118, 0.122)


def work_gloves():
    fist(TAN, 1.12, HIDE)
    cuff(TAN, 0.06, 0.21, 0.090, 0.134)
    cuff(LEATHER, 0.165, 0.215, 0.132, 0.142)


def iron_fists():
    fist("8f9cb0", 1.16, "dfe6ef")
    cuff("6d7787", 0.06, 0.16, 0.096, 0.108)
    cuff("a9b4c4", 0.13, 0.225, 0.126, 0.114)


def spiked_fists():
    fist("59637a", 1.18)
    for x, y, z in ((0.55, -0.9, -0.2), (-0.10, -1.0, -0.45), (-0.65, -0.8, -0.2), (0.45, -0.5, -0.9),
                    (-0.4, -0.5, -0.95)):
        spike((F * x * 0.9, F * y * 0.9, F * z * 0.9), (x, y, z), 0.12, 0.042, "eef3fa", 4)
    cuff(DARK, 0.06, 0.235, 0.100, 0.122)
    cuff(RED, 0.185, 0.230, 0.126, 0.130)
    spike((0, -0.10, 0.15), (0, -1, 0.5), 0.11, 0.040, "eef3fa", 4)


def gauntlets():
    fist("e6edf8", 1.16, "ffffff")
    cuff("dfe7f2", 0.055, 0.25, 0.096, 0.158, 9)
    cuff(GOLD, 0.232, 0.270, 0.158, 0.166, 9)
    cuff(GOLD, 0.055, 0.090, 0.108, 0.112, 9)
    put(slab([(-0.050, 0.10), (0.050, 0.10), (0.075, 0.215), (-0.075, 0.215)], BLUE, 0.05), (0, -0.115, 0),
        (-0.28, 0, 0))


def frost_grips():
    fist("8fd8f8", 1.16, FROST, 1)
    cuff("6fbfe8", 0.05, 0.20, 0.094, 0.124, 7)
    for way, long in (((-0.1, -1, 1), 0.25), ((0.7, -0.7, 1), 0.20), ((-0.8, -0.7, 0.8), 0.20)):
        crystal((way[0] * 0.07, -0.07, 0.14), way, long, 0.052)
    gem((0.0, -0.125, 0.01), 0.050, "2f7dff", 1.0)


def dragon_claws():
    fist(SCALE, 1.18, "ea5540")
    for x in (0.60, 0.0, -0.60):
        horn([(F * x, -F * 0.75, -F * 0.75), (F * x * 1.15, -F * 1.25, -F * 1.35),
              (F * x * 1.2, -F * 0.95, -F * 2.0)], 0.044, BONES, 5)
    scales([(0.15, 0.04, 0.112, 0.112, 0), (0.245, 0.12, 0.120, 0.120, 0)], ("ea5540", BLOOD), 7, 1.16)
    spike((0, -0.10, 0.17), (-0.2, -1, 0.9), 0.17, 0.048, BONES)
    gem((0.0, -0.128, 0.02), 0.052, "ffa02e", 1.0)


def star_hands():
    fist(NIGHT, 1.18, "8a7af8")
    cuff("fbf7ea", 0.055, 0.25, 0.100, 0.160, 9)
    cuff(GOLD, 0.232, 0.272, 0.160, 0.170, 9)
    cuff(GOLD, 0.055, 0.090, 0.110, 0.116, 9)
    feathers((-0.02, -0.125, 0.17), (-0.5, -0.6, 0.8), 2, (GOLD, "fffaf0"), 0.22, 0.08, (0.7, -0.6, 0.0))
    star_at((0.0, -0.135, 0.01), 0.088, "fffbe0", (0, -1, 0.15), 1.0)


GLOVES = (mittens, work_gloves, iron_fists, spiked_fists, gauntlets, frost_grips, dragon_claws,
          star_hands)


# --------------------------------------------------------------------- legs
# Right ones, hanging down: the thigh from his hip, the shin from his knee.
# `low` and `high` are shares of the bone, from its lower end.

def pipe(colour, length, low, high, wide, top, sides=8):
    return lathe([(length * (low - 1.0), wide, wide), (length * (high - 1.0), top, top)], colour, sides)


def knee(colour, size=0.114, detail=1):
    return ball((0.012, 0, 0.0), size, colour, (1.0, 1.0, 1.05), detail=detail)


def patch(x, y, z, size, colour, way):
    put(block((0, 0, 0), (0.035, size, size), colour), (x, y, z), (0.3, 0, way))


def thigh_0():
    pipe("5f86c4", THIGH, -0.04, 1.06, 0.112, 0.130)
    patch(-0.085, -0.085, -THIGH * 0.45, 0.125, "f0a53c", 0.8)


def shin_0():
    pipe("5f86c4", SHIN, 0.36, 1.06, 0.130, 0.112)
    for k in range(8):
        a = k * math.tau / 8
        spike((math.cos(a) * 0.108, math.sin(a) * 0.108, -SHIN * 0.63), (0, 0, -1), 0.05 + 0.035 * (k % 2),
              0.050, "5f86c4", 4)
    patch(0.10, -0.03, -0.01, 0.115, "d8584a", 0.0)


def thigh_1():
    pipe(LEATHER, THIGH, -0.03, 1.06, 0.108, 0.130)
    for z in (0.35, 0.66):
        pipe(HIDE, THIGH, z, z + 0.11, 0.126, 0.130)
    block((0, -0.128, -THIGH * 0.29), (0.055, 0.03, 0.055), GOLD)


def shin_1():
    pipe(LEATHER, SHIN, 0.10, 1.04, 0.096, 0.110)
    knee(TAN, 0.112)
    pipe(TAN, SHIN, 0.34, 0.44, 0.108, 0.110)


def thigh_2():
    pipe("6d7787", THIGH, 0.05, 1.0, 0.100, 0.120)
    scales([(-THIGH * 0.36, -THIGH * 0.88, 0.140, 0.140, 0), (THIGH * 0.04, -THIGH * 0.48, 0.134, 0.134, 0)],
           ("828da0", "b3bdcb"), 8, 1.12)


def shin_2():
    pipe(HIDE, SHIN, 0.10, 1.0, 0.092, 0.104)
    for k in range(3):
        pipe(TAN, SHIN, 0.20 + k * 0.22, 0.31 + k * 0.22, 0.102 + k * 0.003, 0.105 + k * 0.003)
    knee("a9b4c4", 0.112)


def thigh_3():
    pipe("3f4654", THIGH, -0.02, 1.04, 0.104, 0.124)
    pipe("77839c", THIGH, 0.38, 1.06, 0.130, 0.146)
    pipe(RED, THIGH, 0.34, 0.44, 0.136, 0.138)


def shin_3():
    pipe("6b7690", SHIN, 0.04, 0.98, 0.108, 0.122)
    for z in (0.18, 0.60):
        pipe(RED, SHIN, z, z + 0.10, 0.124, 0.126)
    knee("8793ad", 0.124)
    spike((0.10, 0, 0.0), (1, 0, 0.35), 0.13, 0.048, "eef3fa")


def thigh_4():
    pipe("9fb0cc", THIGH, -0.02, 1.04, 0.104, 0.122)
    pipe("f0f4fb", THIGH, 0.34, 1.06, 0.134, 0.152, 9)
    pipe(GOLD, THIGH, 0.29, 0.39, 0.140, 0.142, 9)
    put(block((0, 0, 0), (0.035, 0.09, 0.16), BLUE), (0, -0.142, -THIGH * 0.30), (0, 0, math.pi / 2))


def shin_4():
    pipe("e6edf8", SHIN, 0.06, 0.98, 0.108, 0.132, 9)
    for z in (0.02, 0.74):
        pipe(GOLD, SHIN, z, z + 0.10, 0.120 + z * 0.025, 0.122 + z * 0.025, 9)
    knee(GOLD, 0.130)
    ball((0.0, -0.125, 0.0), 0.046, BLUE, detail=1)


def thigh_5():
    pipe("6fbfe8", THIGH, -0.02, 1.04, 0.106, 0.130, 7)
    for k in range(5):
        a = k * math.tau / 5
        spike((math.cos(a) * 0.10, math.sin(a) * 0.10, -THIGH * 0.40), (math.cos(a) * 0.25, math.sin(a) * 0.25, -1),
              0.17, 0.060, (ICE, FROST)[k % 2], 4, 0.2)


def shin_5():
    pipe("8fd8f8", SHIN, 0.06, 1.0, 0.100, 0.118, 7)
    knee(FROST, 0.122)
    crystal((0.07, -0.02, 0.0), (0.75, -0.2, 1.0), 0.26, 0.056)
    crystal((-0.06, -0.06, -SHIN * 0.20), (-0.8, -0.6, 0.8), 0.25, 0.052)
    crystal((-0.05, -0.05, -SHIN * 0.52), (-0.8, -0.6, 0.5), 0.19, 0.046)


def thigh_6():
    pipe(BLOOD, THIGH, -0.02, 1.04, 0.104, 0.122)
    scales([(-THIGH * 0.44, -THIGH * 0.92, 0.126, 0.126, 0), (-THIGH * 0.02, -THIGH * 0.54, 0.134, 0.134, 0)],
           (SCALE, "ea5540"), 7, 1.14)


def shin_6():
    pipe(BLOOD, SHIN, 0.06, 1.0, 0.094, 0.106)
    scales([(-SHIN * 0.48, -SHIN * 0.96, 0.114, 0.114, 0), (-SHIN * 0.06, -SHIN * 0.56, 0.122, 0.122, 0)],
           ("ea5540", SCALE), 7, 1.14)
    knee(BONES, 0.118)
    horn([(0.08, 0, 0), (0.18, 0, 0.04), (0.21, 0, 0.16)], 0.056, BONES, 5)
    spike((-0.08, -0.05, -SHIN * 0.35), (-1, -0.6, 0.7), 0.16, 0.046, BONES)


def thigh_7():
    pipe(DUSK, THIGH, -0.02, 1.04, 0.104, 0.122)
    pipe("fbf7ea", THIGH, 0.36, 1.06, 0.132, 0.154, 9)
    pipe(GOLD, THIGH, 0.31, 0.42, 0.140, 0.142, 9)
    star_at((0, -0.145, -THIGH * 0.28), 0.070, "fffbe0", (0, -1, 0), 1.0)


def shin_7():
    pipe(NIGHT, SHIN, 0.06, 0.98, 0.104, 0.128, 9)
    for z in (0.02, 0.72):
        pipe(GOLD, SHIN, z, z + 0.11, 0.118 + z * 0.025, 0.120 + z * 0.025, 9)
    knee(GOLD, 0.130)
    feathers((-0.06, -0.10, -SHIN * 0.22), (-0.75, -0.35, 0.9), 2, ("fffaf0", STAR), 0.26, 0.09, (0.4, -1, 0))
    star_at((0.03, -0.125, 0.0), 0.072, "fffbe0", (0.2, -1, 0), 1.0)


THIGHS = (thigh_0, thigh_1, thigh_2, thigh_3, thigh_4, thigh_5, thigh_6, thigh_7)
SHINS = (shin_0, shin_1, shin_2, shin_3, shin_4, shin_5, shin_6, shin_7)


# -------------------------------------------------------------------- boots
# The right one. His ankle is the origin, his toes ahead, the ground at z = -ANKLE.

def shoe(colour, sole=None, shaft=0.15, wide=1.0, top=None, sides=9):
    """The foot, the heel and something up the ankle."""
    ball((-0.012, 0, -0.012), 0.104 * wide, colour, (1.05, 1.0, 0.84))
    ball((TOE * 1.12, 0, -0.022), 0.098 * wide, colour, (1.25, 1.05, 0.78))
    rod((0, 0, -0.008), (TOE * 1.1, 0, -0.022), 0.092 * wide, colour, 0.084 * wide, 7)
    if shaft:
        lathe([(-0.01, 0.100 * wide, 0.100 * wide), (shaft, 0.114 * wide, 0.114 * wide)], colour, sides)
        if top:
            lathe([(shaft - 0.025, 0.124 * wide, 0.124 * wide), (shaft + 0.028, 0.130 * wide, 0.130 * wide)],
                  top, sides)
    if sole:
        slab([(-0.120, -ANKLE), (TOE * 1.1 + 0.112, -ANKLE), (TOE * 1.1 + 0.128, -ANKLE + 0.042),
              (-0.124, -ANKLE + 0.042)], sole, 0.225)


def odd_sock(colour=RED, other=WHITE, dots=False):
    shoe(colour, None, 0.20, 0.98)
    lathe([(0.165, 0.122, 0.122), (0.235, 0.126, 0.126)], other, 9)
    ball((TOE * 1.38, 0, -0.024), 0.092, other, (1.05, 1.08, 0.82), detail=2)
    ball((-0.060, 0, -0.028), 0.088, other, (0.9, 1.06, 0.82), detail=2)
    if dots:
        for a, z in ((0.4, 0.05), (-0.7, 0.11), (-1.8, 0.05), (-2.6, 0.12), (2.6, 0.06)):
            ball((math.cos(a) * 0.104, math.sin(a) * 0.104, z), 0.034, WHITE, detail=1)
    else:
        for z in (0.035, 0.115):
            lathe([(z - 0.020, 0.112, 0.112), (z + 0.020, 0.115, 0.115)], other, 9)


def other_sock():
    odd_sock("49b06a", "ffd75e", True)


def sandals():
    slab([(-0.125, -ANKLE), (TOE + 0.135, -ANKLE), (TOE + 0.145, -ANKLE + 0.030), (-0.125, -ANKLE + 0.030)],
         HIDE, 0.23)
    slab([(-0.118, -ANKLE + 0.026), (TOE + 0.130, -ANKLE + 0.026), (TOE + 0.130, -ANKLE + 0.046),
          (-0.118, -ANKLE + 0.046)], TAN, 0.215)
    for x, wide in ((TOE + 0.02, 0.098), (0.055, 0.098)):
        put(lathe([(-0.022, wide, wide * 0.92), (0.022, wide, wide * 0.92)], LEATHER, 9), (x, 0, -0.018),
            (0, math.pi / 2, 0))
    for z in (0.045, 0.125):
        lathe([(z - 0.020, 0.096, 0.096), (z + 0.020, 0.096, 0.096)], LEATHER, 9)
    ball((0.0, -0.100, 0.125), 0.032, GOLD, detail=1)


def leather_boots():
    shoe(LEATHER, HIDE, 0.20, 1.02, TAN)
    lathe([(0.055, 0.114, 0.114), (0.095, 0.116, 0.116)], HIDE, 9)
    ball((0.0, -0.118, 0.075), 0.034, GOLD, detail=1)


def iron_boots():
    shoe("77839c", "363c49", 0.18, 1.04, RED)
    for k in range(3):
        rod((0.055 + k * 0.056, 0, -0.008 - k * 0.006), (0.082 + k * 0.056, 0, -0.011 - k * 0.006),
            0.108 - k * 0.003, ("93a0ba", "566078")[k % 2], sides=9)
    spike((TOE + 0.11, 0, -0.032), (1, 0, 0.10), 0.11, 0.054, "eef3fa")


def winged_boots():
    shoe("e9eff9", "8a95aa", 0.18, 1.02, GOLD)
    ball((TOE + 0.060, 0, -0.024), 0.088, GOLD, (1.0, 1.10, 0.82))
    feathers((-0.04, -0.100, 0.06), (-0.80, -0.55, 0.75), 3, ("ffffff", "d3e0ff", "ffffff"), 0.34, 0.10,
             (0.5, -1, 0.1), 0.030)
    ball((-0.010, -0.118, 0.065), 0.046, BLUE, detail=1)


def frost_walkers():
    shoe("7fcdf2", None, 0.18, 1.02, FROST, 7)
    shine(slab([(-0.135, -ANKLE + 0.035), (TOE + 0.12, -ANKLE + 0.035), (TOE + 0.235, -ANKLE + 0.050),
                (TOE + 0.14, -ANKLE - 0.004), (-0.11, -ANKLE - 0.004)], ICE, 0.10), "c9f4ff", 0.5)
    crystal((-0.06, -0.06, 0.08), (-0.9, -0.5, 0.9), 0.24, 0.052)
    crystal((-0.05, -0.04, 0.02), (-1, -0.1, 0.35), 0.18, 0.044)
    crystal((TOE * 0.6, -0.03, 0.04), (0.5, -0.4, 1), 0.15, 0.046)


def dragon_treads():
    shoe(SCALE, "3a0d16", 0.16, 1.04)
    scales([(0.12, -0.02, 0.112, 0.112, 0), (0.215, 0.07, 0.120, 0.120, 0)], ("ea5540", BLOOD), 7, 1.16)
    for y in (-0.085, 0.0, 0.085):
        horn([(TOE + 0.080, y, -0.022), (TOE + 0.170, y, -0.015), (TOE + 0.225, y, -0.080)], 0.042, BONES, 5)
    horn([(-0.09, 0, 0.0), (-0.18, 0, 0.040), (-0.23, 0, 0.14)], 0.048, BONES, 5)


def star_striders():
    shoe(NIGHT, GOLD, 0.18, 1.04, GOLD)
    ball((TOE + 0.066, 0, -0.024), 0.092, STAR, (1.0, 1.10, 0.82))
    feathers((-0.04, -0.105, 0.07), (-0.80, -0.55, 0.80), 3, ("fffaf0", STAR, "fffaf0"), 0.37, 0.11,
             (0.5, -1, 0.1), 0.030)
    star_at((0.02, -0.122, 0.075), 0.070, "fffbe0", (0, -1, 0.1), 1.0)


BOOTS = (odd_sock, sandals, leather_boots, iron_boots, winged_boots, frost_walkers, dragon_treads,
         star_striders)


# -------------------------------------------------------------------- rings
# Worn round the fist like an armband of light; the icon is the thing itself.

def hoop_ring(colour, size=0.075, thick=0.017, steps=14, at=(0, 0, 0)):
    for k in range(steps):
        a, b = k * math.tau / steps, (k + 1) * math.tau / steps
        rod((at[0] + math.cos(a) * size, at[1], at[2] + math.sin(a) * size),
            (at[0] + math.cos(b) * size, at[1], at[2] + math.sin(b) * size), thick, colour, sides=6)


def curtain_ring():
    hoop_ring("c9a25c", 0.076, 0.016)
    hoop_ring("e8c67c", 0.022, 0.009, 8, (0, 0, 0.112))


def copper_ring():
    hoop_ring("d67a45", 0.074, 0.021)
    for k in range(4):
        a = k * math.tau / 4 + 0.78
        ball((math.cos(a) * 0.074, 0, math.sin(a) * 0.074), 0.027, "f0a070", detail=1)


def silver_ring():
    hoop_ring("dfe6f0", 0.074, 0.019)
    ball((0, 0, 0.085), 0.034, "aebccf", (1.6, 1.2, 0.7), detail=1)


def gold_ring():
    hoop_ring(GOLD, 0.073, 0.024)
    ball((0, 0, 0.090), 0.038, "fff0b0", (1.5, 1.2, 0.7), detail=1)


def ruby_ring():
    hoop_ring(GOLD, 0.068, 0.019)
    rod((0, 0, 0.065), (0, 0, 0.092), 0.030, GOLD, 0.046, 8)
    gem((0, 0, 0.110), 0.052, "ff2f4d", 0.3, (1.1, 1.0, 0.8))


def moon_ring():
    hoop_ring("e9ecff", 0.068, 0.018)
    moon = [(math.cos(a) * 0.060, 0.112 + math.sin(a) * 0.060) for a in
            (math.radians(40 + k * 28) for k in range(11))]
    inner = [(0.026 + math.cos(a) * 0.044, 0.121 + math.sin(a) * 0.044) for a in
             (math.radians(320 - k * 28) for k in range(11))]
    shine(slab(moon + inner, "dfe6ff", 0.044), "e4eaff", 0.6)
    gem((0.028, 0, 0.116), 0.022, "7a8cff", 0.9)


def dragon_eye():
    hoop_ring("8e1b28", 0.068, 0.023)
    for s in BOTH:
        horn([(s * 0.045, 0, 0.075), (s * 0.076, -0.01, 0.112), (s * 0.050, -0.015, 0.158)], 0.020, BONES, 5)
    gem((0, -0.005, 0.108), 0.052, EMBER, 0.8, (1.15, 1.0, 0.85))
    ball((0, -0.052, 0.108), 0.032, "2a0610", (0.32, 0.4, 1.1), detail=1)


def star_ring():
    hoop_ring(GOLD, 0.066, 0.019)
    star_at((0, -0.01, 0.112), 0.080, "fffbe0", (0, -1, 0.1), 1.0)


RINGS = (curtain_ring, copper_ring, silver_ring, gold_ring, ruby_ring, moon_ring, dragon_eye,
         star_ring)
## What shows of it on his hand: the colour of the band, and of the stone.
RING_WORN = (("c9a25c", None), ("e08a50", None), ("eef3fa", None), ("ffd24a", None),
             ("ffc637", "ff2f4d"), ("e9ecff", "8fa0ff"), ("a3202c", "ff9a30"), ("ffd75e", "fffbe0"))


def ring_worn(look):
    """Round his left hand, the one with nothing else in it."""
    def job():
        colour, stone = RING_WORN[look]
        wide = 0.140 + 0.004 * look
        lathe([(-0.020 - 0.002 * look, wide, wide), (0.020 + 0.002 * look, wide, wide)], colour, 9)
        if stone:
            gem((0, -wide, 0), 0.050, stone, 1.0)
    return job


# -------------------------------------------------------------------- capes
# Cloth, hanging from the back of his neck at the origin: -x is out behind him,
# which is the side we see. `u` goes across it from his left to his right, `v`
# down it. The game bends it by five bones, so its rows matter more than its folds.

CAPE_LONG, CAPE_TOP, CAPE_FOOT = 1.06, 0.40, 0.80


def drape(u, v):
    """Round his shoulders at the top, spread at the foot, in folds."""
    wide = CAPE_TOP + (CAPE_FOOT - CAPE_TOP) * v ** 0.8
    x = (u - 0.5) * 2.0
    fold = 0.020 * math.cos(u * math.pi * 7.0) * (0.3 + v)
    return Vector((0.085 * x * x * (1.0 - 0.6 * v) - fold, -(u - 0.5) * wide, -v * CAPE_LONG))


def cloth(lining, where, across=7, down=10, foot=None):
    """`where(u, v)` says what colour it is; `foot(u)` where it ends."""
    made = {}

    def face(points, colour, way=-1.0):
        corners, faces = made.setdefault((colour, way), ([], []))
        first = len(corners)
        corners += points
        faces += [(first, first + 1, first + 2), (first, first + 2, first + 3)]
    for i in range(across):
        for j in range(down):
            u0, u1, v0, v1 = i / across, (i + 1) / across, j / down, (j + 1) / down
            low0, low1 = v1, v1
            if foot:
                low0, low1 = min(v1, foot(u0)), min(v1, foot(u1))
                if low0 <= v0 and low1 <= v0:
                    continue
                low0, low1 = max(low0, v0), max(low1, v0)
            a, b, c, d = drape(u0, v0), drape(u1, v0), drape(u1, low1), drape(u0, low0)
            face([a, b, c, d], where((u0 + u1) / 2, (v0 + v1) / 2))
            back = Vector((0.016, 0, 0))
            face([d + back, c + back, b + back, a + back], lining, 1.0)
    for (colour, way), (corners, faces) in made.items():
        sheet_of(corners, faces, colour)["way"] = (way, 0.0, 0.0)


def on_cloth(u, v, lift=0.03):
    return drape(u, v) + Vector((-lift, 0, 0))


def spot(u, v, size, colour, glow=0.0, star=0):
    at = on_cloth(u, v, 0.022)
    if star:
        return star_at(at, size, colour, (-1, 0, 0), glow, star, 0.45 if star > 4 else 0.32, 0.25)
    obj = ball(at, size, colour, (0.25, 1, 1), detail=2)
    return shine(obj, colour, glow) if glow else obj


def hem(colour, v, wide=0.020, across=7):
    points = [on_cloth(k / across, v(k / across) if callable(v) else v, 0.004) for k in range(across + 1)]
    for a, b in zip(points, points[1:]):
        rod(a, b, wide, colour, sides=5)


def collar(colour, clasp, wide=0.052):
    points = []
    for k in range(9):
        a = math.radians(70 + k * 27.5)
        points.append(Vector((0.075 + math.cos(a) * 0.140, math.sin(a) * 0.200, 0.010 - 0.04 * (math.cos(a) > 0.1))))
    for a, b in zip(points, points[1:]):
        rod(a, b, wide, colour, sides=6)
    ball((0.205, 0, -0.035), 0.050, clasp, detail=1)


def bath_towel():
    cloth("5a5450", lambda u, v: ("8c857a", "7a7368")[int(u * 7 + v * 3) % 2], foot=lambda u: 1.0 - 0.14 * abs(math.sin(u * 17.0)))
    for k in range(8):
        a = on_cloth((k + 0.5) / 8, 1.0, 0)
        if k % 3 == 0:
            rod(a + Vector((0, 0, 0.10)), a - Vector((0, 0, 0.06)), 0.018, "8c857a", 0.006, 4)
    collar("8c857a", BONES, 0.042)


def wool_cloak():
    cloth("6e5c48", lambda u, v: ("8d7760", "a58f75")[int(u * 7 + v * 10) % 2],
          foot=lambda u: 0.98 - 0.08 * (int(u * 7 + 0.5) % 2))
    for u, v, c in ((0.32, 0.55, "5f86a8"), (0.70, 0.74, "c8793f")):
        put(block((0, 0, 0), (0.028, 0.17, 0.17), c), on_cloth(u, v, 0.02), (0.25, 0, 0))
    collar("d8c8b0", BARK, 0.062)


def travel_cloak():
    cloth("2f5c36", lambda u, v: ("55a05c", "458a4d")[int(u * 7) % 2])
    hem("e3bd6c", 0.965, 0.030)
    collar("3c7042", GOLD)


def red_cape():
    cloth("8e1d1a", lambda u, v: ("ee4a3e", "d1352c")[int(u * 7) % 2])
    hem(GOLD, 0.965, 0.034)
    collar("c22a24", GOLD)


def royal_cape():
    cloth("f0e6c8", lambda u, v: WHITE if v > 0.88 else ("8f45e2", "7632c2")[int(u * 7) % 2])
    hem(GOLD, 0.865, 0.022)
    for k in range(5):
        spot(0.10 + k * 0.20, 0.95, 0.022, "1f1a30")
    star_at(on_cloth(0.5, 0.42, 0.03), 0.105, GOLD, (-1, 0, 0), 0.0, 8, 0.55, 0.2)
    spot(0.5, 0.42, 0.040, RED)
    collar(WHITE, GOLD, 0.066)


def night_cape():
    cloth("131b48", lambda u, v: "1d2a68" if v > 0.70 else ("3048a8", "26388a")[int(u * 7) % 2])
    hem("c4d2ff", 0.965, 0.026)
    spot(0.50, 0.42, 0.135, "f0f3ff", 0.6)
    ball(on_cloth(0.42, 0.395, 0.034), 0.108, "2c419a", (0.28, 1, 1), detail=2)
    for u, v, s in ((0.18, 0.24, 0.040), (0.82, 0.26, 0.044), (0.22, 0.66, 0.046), (0.76, 0.64, 0.040),
                    (0.50, 0.80, 0.046)):
        spot(u, v, s, "f3f6ff", 0.9, 4)
    collar("1d2a68", "dfe6ff")


def dragon_wing():
    def edge(u):
        return 0.76 + 0.22 * abs(math.cos(u * math.pi * 3))
    cloth("5a0f1a", lambda u, v: ("dd4a3e", "c2323a", "a32430", "861a28")[min(int(v * 4.6), 3)], 12, 10, edge)
    for k in range(4):      # fingers of bone, spread from his shoulders
        u = k / 3.0
        line = [on_cloth(0.5 + (u - 0.5) * (0.35 + 0.65 * t), t * 0.97, 0.022) for t in (0, 0.33, 0.66, 1)]
        for n, (a, b) in enumerate(zip(line, line[1:])):
            rod(a, b, 0.034 - n * 0.007, BONES, 0.027 - n * 0.007, 5)
        spike(line[-1], (-0.15, 0, -1), 0.09, 0.018, BONES, 4)
    for s in BOTH:
        spike((0.0, s * 0.19, 0.02), (-0.3, s * 0.5, 1), 0.16, 0.044, BONES)
    collar(SCALE, BONES)


def star_mantle():
    shades = ("3d31b8", "4d37c8", "6a3ccf", "8c46da", "b055e4", "d978f4")
    cloth("ffd75e", lambda u, v: shades[min(int(v * 6), 5)])
    hem("ffd75e", 0.965, 0.036)
    for u, v, s, n in ((0.50, 0.30, 0.120, 5), (0.20, 0.50, 0.060, 4), (0.78, 0.52, 0.066, 4),
                       (0.46, 0.70, 0.076, 5), (0.84, 0.20, 0.048, 4), (0.15, 0.20, 0.046, 4),
                       (0.78, 0.82, 0.052, 4), (0.16, 0.80, 0.048, 4)):
        spot(u, v, s, "fffbe0", 1.0, n)
    collar(GOLD, "9fe8ff", 0.060)


def plain_cape():
    """For the cloth he buys with Stardust: white, and the game dyes it. The
    hem and the collar are grey, which the game takes for `lining`."""
    cloth("808080", lambda u, v: ("ffffff", "e6e6e6")[int(u * 7) % 2])
    hem("808080", 0.965, 0.034)
    collar("808080", "808080")


CAPES = (bath_towel, wool_cloak, travel_cloak, red_cape, royal_cape, night_cape, dragon_wing,
         star_mantle)


# --------------------------------------------------------- hats, for Stardust

def bobble_hat():
    """A ragged hood, up."""
    hoop(0.02, 0.60, 1.18, "4a3c3a", 1.22)
    hoop(0.58, 1.02, 1.21, "54443f", 0.98)
    hoop(1.00, 1.34, 0.98, "4a3c3a", 0.44)
    rod(h(-0.10, 1.26), h(-0.92, 1.50), 0.46 * R, "54443f", 0.06 * R, 7)
    for k in range(9):
        a = math.radians(60 + k * 30)
        x, y = math.cos(a) * 1.16, math.sin(a) * 1.16
        spike(h(x, 0.10, y), (x * 0.25, y * 0.25, -1), 0.44 * R, 0.17 * R, "3c302e", 4)
    rod(h(-0.2, 0.74, 1.18), h(0.35, 0.60, 1.12), 0.05 * R, "a08c6c", sides=4)


def straw_hat():
    lathe([(0.34 * R, 2.00 * R), (0.46 * R, 2.05 * R), (0.56 * R, 1.10 * R)], "7a6644", 14)
    hoop(0.50, 1.24, 1.08, "8a7450", 0.84)
    hoop(0.54, 0.80, 1.13, "4a1a1a", 1.08)


def miner_hat():
    dome("6a5a3c", 0.26, 1.16, 1.22)
    hoop(0.20, 0.34, 1.38, "4c402c", 1.32)
    crest([(-1.05, 0.50), (-0.70, 1.02), (0.0, 1.36), (0.70, 1.02), (1.05, 0.50), (0, 0.9)], 0, "7c6a48", 0.14)
    rod(h(0.95, 0.74), h(1.42, 0.80), 0.36 * R, "4b5260", 0.44 * R, 9)
    shine(rod(h(1.40, 0.80), h(1.52, 0.815), 0.38 * R, "fff3b8", 0.38 * R, 9), "fff3b8", 1.0)


def viking_hat():
    dome("98a3b3", 0.24, 1.15, 1.18)
    hoop(0.16, 0.46, 1.24, "c08a35", 1.22)
    spike(h(0, 1.16), (0, 0, 1), 0.46 * R, 0.18 * R, "c08a35")
    for s in BOTH:
        horn([h(0, 0.55, s * 1.0), h(0.02, 0.72, s * 1.55), h(0.0, 1.18, s * 1.92), h(-0.05, 1.82, s * 1.88)],
             0.33 * R, "f3ead2")


def top_hat():
    lathe([(0.46 * R, 1.72 * R), (0.60 * R, 1.72 * R)], "1c181c", 14)
    hoop(0.58, 1.98, 1.00, "28222a", 1.14)
    hoop(0.62, 0.96, 1.06, "7a1c22", 1.07)


def crown_hat():
    hoop(0.40, 0.88, 1.14, "6c5a40", 1.18, 10)
    for k in range(8):
        a = k * math.tau / 8
        x, y = math.cos(a) * 1.12, math.sin(a) * 1.12
        rod(h(x, 0.84, y), h(x * 1.10, 1.56, y * 1.10), 0.36 * R, "6c5a40", 0.03, 4)
        ball(h(x * 1.10, 1.58, y * 1.10), 0.12 * R, "cfc3a8", detail=1)
        ball(h(x * 1.05, 0.64, y * 1.05), 0.18 * R, ("a01c20", "4a1014", "a01c20", "4a1014")[k % 4], detail=1)
    dome("2c1216", 0.50, 1.04, 1.16, 10, 3)


def wizard_hat():
    lathe([(0.34 * R, 1.92 * R), (0.46 * R, 1.96 * R), (0.56 * R, 1.10 * R)], "2a2630", 14)
    hoop(0.50, 1.40, 1.10, "342e3c", 0.66)
    rod(h(0, 1.38), h(-0.34, 2.24), 0.66 * R, "342e3c", 0.28 * R, 9)
    rod(h(-0.34, 2.20), h(-0.98, 2.56), 0.29 * R, "342e3c", 0.02, 8)
    hoop(0.52, 0.80, 1.14, "6a4a2a", 1.06)
    for a, z, size in ((2.6, 1.10, 0.30), (-1.5, 1.14, 0.26), (0.3, 1.06, 0.30), (-2.7, 1.62, 0.20)):
        way = (math.cos(a), math.sin(a), 0.35)
        star_at(h(way[0] * (1.24 - 0.40 * z + 0.28), z, way[1] * (1.24 - 0.40 * z + 0.28)), size * R, "8ad06a", way, 0.7)


def halo_hat():
    for k in range(16):
        a, b = k * math.tau / 16, (k + 1) * math.tau / 16
        shine(rod(h(math.cos(a) * 1.05, 1.62, math.sin(a) * 1.05), h(math.cos(b) * 1.05, 1.62, math.sin(b) * 1.05),
                  0.17 * R, "ffe98a", sides=6), "ffe27a", 0.95)


HATS = (bobble_hat, straw_hat, miner_hat, viking_hat, top_hat, crown_hat, wizard_hat, halo_hat)


# ------------------------------------------------------------------- models

## Slot -> the meshes in its file, each for one bone.
def files():
    made = {}
    made["hero/body"] = BODY
    for look in range(LOOKS):
        made["gear/weapon_%d" % look] = {"weapon": WEAPONS[look]}
        made["gear/helmet_%d" % look] = {"head": HELMETS[look]}
        made["gear/chest_%d" % look] = {"chest": CHESTS[look], "upper_arm": SHOULDERS[look]}
        made["gear/gloves_%d" % look] = {"hand": GLOVES[look]}
        made["gear/legs_%d" % look] = {"thigh": THIGHS[look], "shin": SHINS[look]}
        made["gear/boots_%d" % look] = {"foot": BOOTS[look]}
        made["gear/ring_%d" % look] = {"left_hand": ring_worn(look)}
        made["gear/cape_%d" % look] = {"cape": CAPES[look]}
        made["hero/hat_%d" % look] = {"head": HATS[look]}
    made["gear/boots_0"]["left_foot"] = other_sock
    made["hero/cape"] = {"cape": plain_cape}
    return made


# -------------------------------------------------------------------- icons

def moved(job, at=(0, 0, 0), turn=(0, 0, 0), size=1.0, flip=False):
    """`job`, turned about z, then tipped towards us and round, then put there."""
    q = [math.radians(a) for a in turn]
    move = Matrix.Translation(at) @ Matrix.Scale(size, 4) @ Matrix.Rotation(q[1], 4, "Y") \
        @ Matrix.Rotation(q[0], 4, "X") @ Matrix.Rotation(q[2], 4, "Z")
    if flip:
        move = move @ Matrix.Scale(-1, 4, (0, 1, 0))
    gather(job, move)


def whole_leg(look):
    def job():
        gather(THIGHS[look], Matrix.Translation((0, 0, SHIN)))
        gather(SHINS[look], Matrix.Translation((0, 0, SHIN)))
    return job


def whole_chest(look):
    def job():
        CHESTS[look]()
        for s in BOTH:
            move = Matrix.Translation((0, s * SHOULDER, T * 0.94)) @ Matrix.Rotation(s * 0.35, 4, "X")
            gather(SHOULDERS[look], move if s < 0 else move @ Matrix.Scale(-1, 4, (0, 1, 0)))
    return job


def compose(slot, look):
    """One thing, as large as the tile allows, the way a shop would show it. A
    turn of -60 about z faces it towards us and a little to the right."""
    if slot == "weapon":
        moved(WEAPONS[look], turn=(0, 42, 0))
    elif slot == "helmet":
        moved(HELMETS[look], turn=(14, 0, -40))
    elif slot == "chest":
        moved(whole_chest(look), turn=(10, 0, -66))
    elif slot == "gloves":
        # The backs of both, fingers up.
        moved(GLOVES[look], (0.17, 0.22, 0.03), (12, 168, 14), 0.95)
        moved(GLOVES[look], (-0.11, 0, 0), (12, 194, -14))
    elif slot == "legs":
        moved(whole_leg(look), (0.18, 0.25, 0.02), (6, -5, -55))
        moved(whole_leg(look), (-0.13, 0, 0), (6, 5, -42))
    elif slot == "boots":
        moved(other_sock if look == 0 else BOOTS[look], (0.12, 0.25, 0.10), (18, 0, -30))
        moved(BOOTS[look], (-0.08, 0, 0), (18, 0, -30))
    elif slot == "ring":
        moved(RINGS[look], turn=(14, 10, -28))
    elif slot == "cape":
        # Its back, as it is seen on the road.
        moved(CAPES[look], turn=(4, 0, 102))


SLOTS = ("weapon", "helmet", "chest", "gloves", "legs", "boots", "ring", "cape")


def frame_and_shoot(path, size):
    scene = bpy.context.scene
    bpy.context.view_layer.update()
    low, high = [1e9, 1e9], [-1e9, -1e9]
    for obj in PARTS:
        for vertex in obj.data.vertices:
            p = obj.matrix_world @ vertex.co
            low = [min(low[0], p.x), min(low[1], p.z)]
            high = [max(high[0], p.x), max(high[1], p.z)]
    scene.camera.location = ((low[0] + high[0]) / 2, -6.0, (low[1] + high[1]) / 2)
    scene.camera.data.ortho_scale = max(high[0] - low[0], high[1] - low[1]) * 1.10
    scene.render.resolution_x = scene.render.resolution_y = size
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
    clear()


def photograph(outdir, only):
    base.clear_scene()
    base.build_camera_and_lights(1.0, 1.0)
    icons.light_for_icons()
    bpy.context.scene.world.node_tree.nodes["Background"].inputs[1].default_value = 1.1
    base.configure_render(outdir, (ICON, ICON))
    bpy.context.scene.cycles.samples = 28
    bpy.context.scene.view_settings.view_transform = "Standard"
    bpy.context.scene.camera.rotation_euler = (math.radians(90), 0, 0)
    for row, slot in enumerate(SLOTS):
        if only and slot not in only:
            continue
        for look in range(LOOKS):
            compose(slot, look)
            frame_and_shoot(os.path.join(outdir, "icon_%d_%d.png" % (row, look)), ICON)
        print("icons", slot, flush=True)
    if not only or "hat" in only:
        for look in range(LOOKS):
            moved(HATS[look], turn=(16, 0, -40))
            frame_and_shoot(os.path.join(outdir, "icon_8_%d.png" % look), ICON)
        print("icons hats", flush=True)


def main() -> int:
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    if not args or args[0] not in ("models", "icons"):
        print(__doc__)
        return 2
    if args[0] == "icons":
        photograph(args[1], args[2:])
        return 0
    base.clear_scene()
    for name, meshes in files().items():
        if len(args) < 2 or any(part in name for part in args[1:]):
            export(os.path.join(GAME, "assets", "models", name + ".glb"), meshes)
    return 0


if __name__ == "__main__":
    sys.exit(main())
