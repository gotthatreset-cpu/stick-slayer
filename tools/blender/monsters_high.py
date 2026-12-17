"""The monsters of the glacier, the storm, the clouds and space.

One function to each, with the same name as in data/monsters.json. What they are
made of, and which way they face, is in monster_shapes.py.
"""

import math

from mathutils import Vector  # type: ignore

from monster_shapes import (
    GOLD, INK, STEEL, TOOTH, Face, Paint, box, cap, crown, crystal, curve, fluff, hoop, leaf,
    lit, lump, metal, moved, only, piece, rng, rock, rod, rot, slab, snake, spike, turned)

ICE = ("4fa9d8", "7cc8ec", "a9e2f8", "dcf6ff")
BOLT = ("ffc21a", "ffe14a", "fff6b0")
SIDES = ((-1, "far"), (1, "near"))


def zigzag(points, wide, paint, y=0.0, at=(0, 0, 0), turn=None):
    """A bolt of lightning through `points`, (x, z), as a thin shape."""
    for k, (a, b) in enumerate(zip(points, points[1:])):
        w0 = wide * (1 - k / (len(points) - 1) * 0.6)
        w1 = wide * (1 - (k + 1) / (len(points) - 1) * 0.9)
        a, b = Vector(a), Vector(b)
        side = Vector((-(b - a).y, (b - a).x)).normalized()
        on = (b - a).normalized() * w0 * 0.3
        quad = [a - side * w0 - on, a + side * w0 - on, b + side * w1 + on, b - side * w1 + on]
        slab([(p.x, p.y) for p in quad], paint, (at[0], at[1] + y, at[2]), turn, wide * 0.5)


def cloud(at, size, paint, count=9, flat=0.7, rough=0.05):
    """Puffs about a middle."""
    at = Vector(at)
    lump(at, (size, size * 0.9, size * flat), paint, rough, 2)
    for k in range(count):
        a = k * math.tau / count + 0.3
        s = size * rng().uniform(0.42, 0.60)
        lump(at + Vector((math.cos(a) * size * 0.78, math.sin(a) * size * 0.68,
                          rng().uniform(-0.18, 0.12) * size)), (s, s, s * 0.85), paint, rough, 1)


# ------------------------------------------------------------------- glacier

def icicle_crab():
    """It moved into an ice cube. The rent is low and so is the ceiling."""
    shell, pale = ("1f6f94", "2f93b8", "5fc7e8"), ("bfeaf6", "e6fafd")
    lump((0, 0, 0.30), (0.46, 0.34, 0.20), shell, 0.05, 2)
    lump((0, -0.12, 0.20), (0.36, 0.26, 0.12), pale, 0.04, 1)
    frost = Paint(ICE, by="any")
    box((0, 0.14, 0.58), (0.58, 0.50, 0.40), frost, rot(-8, 5, 8), 0.06, 0.86)
    for x, y, tall, r in ((0.0, 0.14, 0.46, 0.10), (-0.18, 0.06, 0.32, 0.085), (0.19, 0.04, 0.30, 0.085),
                          (-0.14, 0.30, 0.30, 0.08), (0.15, 0.31, 0.36, 0.085)):
        crystal((x, y, 0.70), (x * 1.6, y + 0.06, 0.76 + tall), r, frost, 5, 0.45)
    face = Face((0, 0, 0.30), (0.46, 0.34, 0.22), shell[:2], 24)
    for s in (-1, 1):
        # Eyes on stalks.
        rod((s * 0.15, -0.22, 0.38), (s * 0.19, -0.32, 0.58), 0.045, shell)
        ball = Face((s * 0.19, -0.26, 0.64), 0.10, shell, 0)
        ball.eye(0, 0, 0.125, s, "e8602c", shell[0], 24, 0.28, deep=0.8)
    face.smirk(0, -0.10, 0.10, 0.015, -0.07, 0.018)
    face.cry(0, -0.10, 0.08, 0.05)
    for s, name in SIDES:
        big = 1.30 if s < 0 else 0.95
        with piece("arm_" + name, (s * 0.36, -0.14, 0.30), move="swing", axis="roll", amp=s * 12,
                   speed=1.5, phase=0.3 * s):
            snake([(s * 0.34, -0.14, 0.30), (s * 0.58, -0.22, 0.36), (s * 0.60, -0.38, 0.44)], [0.07, 0.06], shell, 5)
            at = Vector((s * 0.60, -0.46, 0.50))
            lump(at, (0.14 * big, 0.17 * big, 0.12 * big), shell, 0.05, 1)
            for side, wide in ((-1, 0.075), (1, 0.055)):
                spike(at + Vector((side * 0.07 * big, -0.08 * big, 0.04)),
                      at + Vector((side * 0.03 * big, -0.34 * big, 0.12)), wide * big, pale if side > 0 else shell[1:], 5,
                      (side * 0.08 * big, 0, 0.02))
    for k in range(3):
        for s, _name in SIDES:
            with piece("foot_" + "ab"[(k + (s > 0)) % 2], (0, 0.05, 0.1), parent="", move="step", amp=0.05, speed=1.5,
                       phase=0.5 * ((k + (s > 0)) % 2)):
                y = -0.06 + k * 0.15
                snake([(s * 0.36, y, 0.24), (s * 0.60, y + 0.02, 0.34), (s * 0.74, y + 0.04, 0.0)], [0.055, 0.045, 0.0], shell, 5)
    return {"fall": "flip", "top": (0, 0.12, 1.06)}


def frozen_eye():
    """Something huge was caught in the ice, and this was the part left looking."""
    z = 0.86
    frost = Paint(ICE, by="any")
    lump((0, 0.05, z), (0.44, 0.42, 0.44), frost, 0.10, 2)
    # Its collar of broken ice stands off the eye all round.
    for k in range(11):
        a = k * math.tau / 11 + 0.15
        c, s = math.cos(a), math.sin(a)
        long = 0.34 if k % 2 else 0.22
        crystal((c * 0.34, -0.10, z + s * 0.34), (c * (0.46 + long), 0.06, z + s * (0.46 + long)), 0.11, frost, 5, 0.4)
    for x, y, long in ((0.0, 0.05, 0.52), (-0.17, 0.12, 0.36), (0.18, 0.10, 0.40)):
        crystal((x, y, z - 0.28), (x * 1.2, y + 0.03, z - 0.30 - long), 0.10, Paint(ICE[:3], by="any"), 5, 0.3)
    face = Face((0, 0, z), (0.36, 0.40, 0.36), ("6fbfe4", "a9e2f8"), 12)
    face.eye(0, 0.0, 0.335, 0, "1f7fe0", ("5aa9d6", "8fd4f2"), 0, 0.22, pupil=0.50, deep=0.55, tall=1.0, glow=0.45)
    for k in range(4):
        # Veins, frozen too.
        a = 0.5 + k * 1.75
        snake([face.p(math.cos(a + d) * r, math.sin(a + d) * r, 0.135 - r * 0.28)
               for r, d in ((0.30, 0), (0.24, 0.10), (0.19, -0.05))], [0.014, 0.004], "e0607a", 4, 1)
    for k in range(2):
        s = -1 if k == 0 else 1
        with piece("shard_%d" % k, (s * 0.70, 0.0, z + 0.1), parent="", move="bob", amp=0.10, speed=0.9, phase=k * 0.5, axis="roll"):
            crystal((s * 0.72, -0.02, z - 0.10), (s * 0.76, 0.0, z + 0.26), 0.07, lit(ICE[1:], 0.2, "any"), 5, 0.6)
    return {"fall": "back"}


def penguin_knight():
    """Sworn to defend the fridge."""
    coat, belly, beak = ("25304a", "3b4b66", "536789"), ("e8eef6", "ffffff"), ("f39a1f", "ffbe3d")
    turned(((0.06, 0.26), (0.18, 0.36), (0.38, 0.38), (0.58, 0.31), (0.74, 0.24)), coat, sides=10)
    lump((0, -0.10, 0.38), (0.30, 0.31, 0.31), belly, 0.03, 2)
    with piece("head", (0, 0, 0.74), move="swing", axis="roll", amp=6, speed=1.3):
        lump((0, -0.02, 0.88), (0.28, 0.27, 0.25), coat, 0.03, 2)
        face = Face((0, -0.02, 0.88), (0.28, 0.27, 0.25), coat[1:], 8)
        face.oval(-0.10, -0.01, 0.10, 0.13, belly, 0.012)
        face.oval(0.10, -0.01, 0.10, 0.13, belly, 0.012)
        for s in (-1, 1):
            face.eye(s * 0.115, 0.015, 0.10, s, "2b6fd0", coat[1], 22, 0.22)
        for faces, gape in ((("calm", "blink"), 0.0), (("hurt", "dead"), 0.09)):
            with only(*faces):
                spike(face.p(0, -0.05, -0.03), face.p(0, -0.08 + gape * 0.4, 0.19), 0.075, beak, 5)
                spike(face.p(0, -0.09, -0.03), face.p(0, -0.11 - gape, 0.12), 0.05, beak[:1], 5)
        # A colander, which is nearly a helmet.
        steel = metal(STEEL)
        with moved(turn=rot(-9), about=(0, 0, 1.0)):
            turned(((0.96, 0.31), (1.0, 0.325), (1.12, 0.29), (1.22, 0.17), (1.25, 0.04)), steel, (0, 0.05, 0.05), 11, rough=0.02)
        hoop((0, 0.05, 1.035), 0.325, 0.032, metal(), None, 12, around=4)
        for k in range(4):
            leaf((0, 0.02 + k * 0.02, 1.20), (0, 0.18 + k * 0.10, 1.50 - k * 0.09), 0.18, ("c22b3e", "ee4a58", "ff8088"), (0.6, 0.5, 0.5), 0.04)
    with piece("arm_near", (0.34, 0, 0.60), move="swing", axis="nod", amp=14, speed=1.2):
        leaf((0.30, 0.02, 0.64), (0.46, -0.22, 0.36), 0.22, coat, (1, 0, 0.5))
        rod((0.45, -0.20, 0.42), (0.46, -0.32, 0.50), 0.035, ("6b4a2c", "8a6340"))
        box((0.46, -0.30, 0.50), (0.20, 0.05, 0.05), metal(), rot(-35))
        crystal((0.46, -0.30, 0.50), (0.48, -0.62, 1.02), 0.065, lit(ICE[1:], 0.3, "any"), 4, 0.6)
    with piece("arm_far", (-0.34, 0, 0.60), move="swing", axis="nod", amp=6, speed=0.9):
        leaf((-0.30, 0.02, 0.64), (-0.42, -0.22, 0.42), 0.22, coat, (-1, 0, 0.5))
        # A shield with a fish on it.
        slab(((-0.21, 0.22), (0.0, 0.28), (0.21, 0.22), (0.19, -0.06), (0.0, -0.28), (-0.19, -0.06)), ("3b6fc0", "5a92e0"), (-0.36, -0.38, 0.44), rot(-6, 0, -18), 0.07)
        with moved((-0.36, -0.46, 0.45), rot(-6, 0, -18)):
            slab(((-0.13, 0.0), (-0.04, 0.07), (0.06, 0.02), (0.13, 0.08), (0.12, -0.07), (0.06, -0.02), (-0.04, -0.06)), metal(), (0, 0, 0), None, 0.025, (0.0, 0.0))
    for s, name in SIDES:
        with piece("foot_" + name, (s * 0.15, 0, 0.08), parent="", move="step", amp=0.06, phase=0.25 + s * 0.25):
            lump((s * 0.16, -0.12, 0.05), (0.12, 0.20, 0.05), beak, 0.04, 1)


def glacier_worm():
    """Nobody has seen the other end of it."""
    hide, under, plate = ("2a8a9e", "45b0c2", "6fd0e0", "a5ecf3"), ("d7f4ee", "f2fffb"), Paint(ICE, by="any")
    for k in range(11):
        a = k * math.tau / 11
        rock((math.cos(a) * 0.60, math.sin(a) * 0.52, 0.06), (0.22, 0.20, 0.17 + 0.07 * (k % 2)), Paint(("8fc6e0", "c3e6f5", "f2fbff"), by="any"), 0.15)
    snake([(0, 0.10, -0.05), (0, 0.22, 0.42), (0, 0.20, 0.86), (0, 0.02, 1.22)], [0.44, 0.41, 0.36, 0.35], hide, 10, 2, bands=(0, 1, 2, 1))
    for k in range(4):
        z = 0.25 + k * 0.24
        y = (0.18, 0.24, 0.22, 0.12)[k]
        lump((0, y - 0.26, z), (0.28, 0.15, 0.12), under, 0.03, 1)
        crystal((0, y + 0.28, z + 0.05), (0, y + 0.68, z + 0.30), 0.13, plate, 5, 0.4)
        for s in (-1, 1):
            crystal((s * 0.20, y + 0.24, z + 0.06), (s * 0.44, y + 0.46, z + 0.22), 0.085, plate, 5, 0.4)
    with piece("head", (0, 0.04, 1.16), move="swing", axis="nod", amp=7, speed=0.8, strike=34):
        head = (0, -0.16, 1.48)
        lump(head, (0.50, 0.50, 0.42), hide, 0.04, 3)
        face = Face(head, (0.50, 0.50, 0.42), hide[:2], 16)
        for s in (-1, 1):
            face.eye(s * 0.27, 0.19, 0.125, s, "ff7a2a", hide[0], 30, 0.36, white="fff3b0", glow=0.6)
            spike((s * 0.34, 0.0, 1.74), (s * 0.66, 0.16, 2.10), 0.12, ("4fa9d8", "a9e2f8", "ffffff"), 6, (s * 0.12, 0.02, -0.05))
            spike((s * 0.44, -0.16, 1.40), (s * 0.78, -0.10, 1.30), 0.10, ("4fa9d8", "a9e2f8", "ffffff"), 5)
        for k in range(3):
            crystal((0, -0.36 + k * 0.22, 1.84 - abs(k - 1) * 0.02), (0, -0.40 + k * 0.30, 2.18 - k * 0.04), 0.095, lit(ICE[1:], 0.25, "any"), 5, 0.4)
        # A round mouth, with teeth the whole way round.
        for faces, w, h in ((("calm", "blink"), 0.24, 0.15), (("hurt",), 0.17, 0.17), (("dead",), 0.22, 0.10), (("roar",), 0.35, 0.28)):
            with only(*faces):
                v = -0.14
                face.oval(0, v, w * 1.22, h * 1.25, ("e8869a", "f5aab8"), 0.022, 12)
                face.oval(0, v, w, h, "3a1030", 0.045, 12)
                for k in range(10):
                    a = k * math.tau / 10 + 0.31
                    c, s = math.cos(a), math.sin(a)
                    spike(face.p(c * w, v + s * h, 0.05), face.p(c * w * 0.45, v + s * h * 0.45, 0.10), 0.045, TOOTH, 4)
    for k, x in enumerate((-0.74, 0.80)):
        with piece("tail_%d" % k, (x, 0.34, 0.0), parent="", move="swing", axis="roll", amp=8 * (1 - 2 * k), speed=0.9, phase=k * 0.4):
            s = 1 if x > 0 else -1
            snake([(x, 0.34, -0.05), (x * 1.18, 0.32, 0.34), (x * 1.08, 0.22, 0.66)], [0.13, 0.10, 0.0], hide, 6, 2, bands=(0, 1, 2))
            for j in range(4):
                a = j * 1.6
                rock((x + math.cos(a) * 0.17, 0.34 + math.sin(a) * 0.17, 0.03), 0.10, ("c3e6f5", "f2fbff"), 0.15)
    return {"fall": "back"}


def frost_giant():
    """Slow to anger. He started in spring."""
    skin, fur, hide = ("3f78b0", "5a96cc", "86bde6"), ("d9cfc0", "efe8dc", "ffffff"), ("5a4438", "7a5e4c", "957862")
    frost = lit(ICE[1:], 0.25, "any")
    lump((0, 0.02, 0.80), (0.52, 0.40, 0.40), skin, 0.04, 2)
    turned(((0.44, 0.50), (0.58, 0.46), (0.70, 0.45)), hide, (0, 0.02, 0), 12, 0.85, wavy=0.08)
    hoop((0, 0.02, 0.70), 0.44, 0.055, ("6b4a2c", "8a6340"), None, 12, squash=0.85, around=4)
    lump((0, -0.40, 0.70), (0.12, 0.05, 0.11), metal(), 0.02, 1)
    for k in range(13):
        # A collar of fur about his shoulders.
        a = k * math.tau / 13
        spike((math.cos(a) * 0.38, math.sin(a) * 0.30 + 0.04, 1.16), (math.cos(a) * 0.70, math.sin(a) * 0.54 + 0.06, 1.00 + 0.10 * (k % 2)), 0.17, fur, 5)
    for k in range(5):
        leaf(((k - 2) * 0.16, 0.36, 1.12), ((k - 2) * 0.24, 0.58, 0.30 + 0.06 * (k % 2)), 0.30, hide, (0, 1, 0.3))
    with piece("head", (0, -0.06, 1.20), move="swing", axis="nod", amp=4, speed=0.7, strike=16):
        head = (0, -0.16, 1.44)
        lump(head, (0.36, 0.33, 0.33), skin, 0.03, 2)
        face = Face(head, (0.36, 0.33, 0.33), skin[:2], 12)
        for s in (-1, 1):
            face.eye(s * 0.145, 0.05, 0.11, s, "0fb4e8", skin[0], 26, 0.34, white="e8fbff", glow=0.7)
            face.brow(s * 0.16, 0.18, 0.15, s, fur[1:], 0.05, 0.45, 0.05)
            lump((s * 0.35, -0.12, 1.42), (0.06, 0.07, 0.09), skin, 0.03, 1)
            # The horns of his crown.
            spike((s * 0.30, -0.08, 1.64), (s * 0.60, -0.10, 2.06), 0.10, ("d9cfc0", "fffaf0"), 6, (s * 0.17, 0, -0.06))
        lump(face.p(0, -0.02, 0.02), (0.085, 0.08, 0.075), skin[1:], 0.04, 1)
        lump((0, -0.06, 1.62), (0.33, 0.30, 0.20), fur, 0.06, 2)
        hoop((0, -0.10, 1.69), 0.33, 0.055, metal(), rot(10), 12, around=4)
        for k in range(5):
            x = (k - 2) * 0.135
            crystal((x, -0.36 + abs(k - 2) * 0.05, 1.70), (x * 1.25, -0.36 + abs(k - 2) * 0.04, 2.08 - abs(k - 2) * 0.09), 0.065, frost, 5, 0.45)
        # A beard that has not thawed since it was grown.
        for row, (count, v, long) in enumerate(((7, -0.16, 0.34), (5, -0.20, 0.50))):
            for k in range(count):
                s = (k - (count - 1) / 2) / ((count - 1) / 2)
                spike(face.p(s * 0.27, v + 0.10 * s * s, 0.0), face.p(s * 0.19, v - long * (1 - 0.3 * abs(s)), 0.16 - row * 0.05), 0.095,
                      ("9fd0ee", "d4eefb", "ffffff"), 5)
        face.grin(0, -0.135, 0.12, 0.05, 3, "16294a", up=False)
        face.cry(0, -0.14, 0.11, 0.08, 2, "16294a")
        face.bellow(0, -0.15, 0.18, 0.14, 4, "16294a")
    for s, name in SIDES:
        with piece("arm_" + name, (s * 0.50, 0, 1.08), move="swing", axis="nod", amp=s * 7, speed=0.7, strike=95):
            snake([(s * 0.46, 0, 1.08), (s * 0.74, -0.04, 0.88), (s * 0.80, -0.32, 0.70)], [0.18, 0.15, 0.14], skin, 8, 2)
            turned(((-0.10, 0.18), (0.10, 0.19)), fur, (s * 0.80, -0.28, 0.72), 9, turn=rot(60), wavy=0.12)
            lump((s * 0.81, -0.42, 0.66), 0.17, skin, 0.05, 1)
            if s > 0:
                rod((0.80, -0.30, 0.20), (0.86, -0.62, 1.54), 0.045, ("5a4438", "7a5e4c"))
                for way in (-1, 1):
                    slab(((0.02, 0.18), (0.40, 0.34), (0.50, 0.0), (0.40, -0.34), (0.02, -0.18)), frost, (0.85, -0.58, 1.36), rot(-12, 0, 90 * way - 10), 0.09, (0.12, 0))
                crystal((0.86, -0.60, 1.48), (0.88, -0.68, 1.82), 0.07, frost, 5, 0.4)
        with piece("foot_" + name, (s * 0.24, 0, 0.36), parent="", move="step", amp=0.05, phase=0.25 + s * 0.25):
            rod((s * 0.24, 0, 0.50), (s * 0.28, -0.02, 0.18), 0.18, skin, 0.16, 8)
            turned(((0.0, 0.21), (0.16, 0.22), (0.26, 0.20)), hide, (s * 0.29, -0.06, 0), 8, 1.3)
            turned(((0.22, 0.24), (0.32, 0.22)), fur, (s * 0.28, -0.02, 0), 9, wavy=0.12)


# --------------------------------------------------------------------- storm

def spark_wisp():
    """Rub a cat the wrong way, and one of these gets out."""
    z = 0.80
    glow = lit(("ffb81a", "ffd938", "fff08a"), 0.55)
    lump((0, 0, z), (0.34, 0.32, 0.33), glow, 0.03, 2)
    # Hair that stands on end.
    for x, y, tall, lean in ((0, 0, 0.52, 0.06), (-0.16, 0.04, 0.38, -0.14), (0.16, 0.04, 0.40, 0.18), (0.0, 0.18, 0.36, 0.04)):
        zigzag(((x, z + 0.22), (x + lean + 0.07, z + 0.28 + tall * 0.35), (x + lean - 0.04, z + 0.28 + tall * 0.6), (x + lean * 1.6, z + 0.28 + tall)), 0.10, lit(BOLT, 0.8), y)
    face = Face((0, 0, z), (0.34, 0.32, 0.33), ("f5a81a", "ffc83a"), 8)
    for s in (-1, 1):
        face.eye(s * 0.145, 0.03, 0.12, s, "5a3fd0", None, 24, 0.26)
        face.oval(s * 0.25, -0.09, 0.05, 0.035, "ff8a3a", 0.015, 8, 1)
    face.grin(0, -0.10, 0.14, 0.075, 4, up=False)
    face.cry(0, -0.12, 0.08, 0.07)
    with piece("tail", (0, 0.05, z - 0.28), move="swing", axis="roll", amp=14, speed=2.0):
        snake([(0, 0.02, z - 0.24), (0.07, 0.05, z - 0.42), (-0.06, 0.05, z - 0.56), (0.04, 0.02, z - 0.74)], [0.17, 0.12, 0.07, 0.0], glow, 6, 2)
    with piece("ring", (0, 0, z - 0.02), move="spin", axis="turn", amp=1, speed=2.4):
        for k in range(3):
            a = k * math.tau / 3
            with moved((0, 0, z - 0.02), rot(0, 0, k * 120)):
                zigzag(((-0.17, 0.10), (0.02, 0.02), (-0.04, -0.03), (0.19, -0.12)), 0.055, lit(("4a5ae0", "8fa3ff", "dfe6ff"), 0.9), -0.58)
    for s, name in SIDES:
        with piece("arm_" + name, (s * 0.32, 0, z - 0.06), move="swing", axis="roll", amp=s * 22, speed=2.6):
            snake([(s * 0.30, 0, z - 0.06), (s * 0.44, -0.06, z + 0.00), (s * 0.50, -0.14, z + 0.14)], [0.05, 0.04, 0.055], glow, 5)
    return {"fall": "flat"}


def thunder_ram():
    """A cloud with a grudge and a good pair of horns."""
    wool, face_c, horn = ("3d4170", "565b8e", "7379ad", "9aa0cf"), ("2a2c4a", "3d4063"), ("b8791c", "f0b52c", "ffe382")
    lump((0, 0.14, 0.62), (0.38, 0.48, 0.34), wool, 0.04, 2)
    for k in range(20):
        a, row = (k % 5 - 2) * 0.62, k // 5
        y = -0.20 + row * 0.22
        fall = math.sqrt(max(1 - ((y - 0.14) / 0.60) ** 2, 0.2))
        lump((math.sin(a) * 0.36 * fall, y, 0.64 + math.cos(a) * 0.30 * fall), 0.165, wool[1:], 0.06, 1)
    for s in (-1, 1):
        for y in (-0.02, 0.30):
            with moved((s * 0.50, y, 0.66), rot(0, 0, 90 + s * 6)):
                zigzag(((-0.05, 0.17), (0.04, 0.03), (-0.03, 0.0), (0.05, -0.20)), 0.05, lit(BOLT, 0.9))
    with piece("head", (0, -0.30, 0.72), move="swing", axis="nod", amp=7, speed=1.1):
        head = (0, -0.46, 0.76)
        lump(head, (0.24, 0.24, 0.24), face_c, 0.04, 2)
        lump((0, -0.64, 0.66), (0.16, 0.17, 0.14), face_c, 0.04, 1)
        lump((0, -0.46, 0.97), (0.20, 0.19, 0.12), wool[1:], 0.06, 1)
        face = Face(head, (0.24, 0.24, 0.24), face_c, 20)
        for s in (-1, 1):
            face.eye(s * 0.125, 0.015, 0.10, s, "f0a818", face_c[1], 30, 0.34, white="fffbe0", glow=0.7, deep=0.1)
            lump((s * 0.06, -0.80, 0.70), 0.022, INK, 0, 0)
            # Round, forward and out again, banded.
            snake([(s * 0.16, -0.40, 0.95), (s * 0.40, -0.22, 1.04), (s * 0.56, -0.28, 0.80), (s * 0.48, -0.52, 0.64), (s * 0.40, -0.66, 0.78), (s * 0.48, -0.74, 0.92)],
                  [0.125, 0.12, 0.10, 0.075, 0.05, 0.0], horn, 7, 2, bands=(1, 2, 1, 0))
            spike((s * 0.22, -0.42, 0.78), (s * 0.40, -0.36, 0.60), 0.06, face_c, 4)
        with only("calm", "blink"):
            snake([(-0.08, -0.80, 0.60), (0, -0.815, 0.58), (0.08, -0.80, 0.61)], [0.014], "8f94c0", 4, 1)
        with only("hurt", "dead"):
            lump((0, -0.78, 0.59), (0.06, 0.05, 0.045), "d9536b", 0.02, 1)
    for k, (x, y, phase) in enumerate(((-0.20, -0.16, 0.0), (0.20, -0.16, 0.5), (-0.20, 0.42, 0.5), (0.20, 0.42, 0.0))):
        with piece("leg_%s" % "ab"[phase > 0], (0, 0.14, 0.42), parent="", move="step", amp=0.07, phase=phase):
            rod((x, y, 0.46), (x, y, 0.10), 0.07, face_c, 0.06)
            turned(((0.0, 0.085), (0.13, 0.07)), horn[:2], (x, y - 0.02, 0), 6)
    return {"fall": "side"}


def storm_crow():
    """Brings bad news, and the weather to go with it."""
    z = 0.84
    coat, beak = ("2c3052", "414770", "5a6294"), ("d98a1a", "f7b733", "ffd76a")
    lump((0, 0.06, z - 0.04), (0.25, 0.36, 0.25), coat, 0.04, 2)
    lump((0, -0.16, z - 0.06), (0.19, 0.19, 0.18), ("6d76aa", "8a94c8"), 0.05, 1)
    head = (0, -0.20, z + 0.20)
    lump(head, (0.24, 0.24, 0.23), coat, 0.03, 2)
    face = Face(head, (0.24, 0.24, 0.23), coat[:2], 14)
    for s in (-1, 1):
        face.eye(s * 0.12, 0.03, 0.105, s, "f0c018", coat[0], 30, 0.32, white="fffce8")
        lump((s * 0.10, -0.10, z - 0.30), 0.055, beak, 0.05, 1)
        for k in (-1, 0, 1):
            spike((s * 0.10, -0.12, z - 0.31), (s * 0.10 + k * 0.05, -0.24, z - 0.38), 0.022, beak[0], 4)
    for faces, gape in ((("calm", "blink"), 0.02), (("hurt", "dead"), 0.12)):
        with only(*faces):
            spike(face.p(0, -0.02, -0.05), face.p(0, -0.12 + gape * 0.5, 0.36), 0.105, beak, 6, (0, 0.0, 0.05))
            spike(face.p(0, -0.09, -0.05), face.p(0, -0.16 - gape, 0.22), 0.07, beak[:2], 5)
    for k in range(5):
        leaf((0, -0.22 + k * 0.05, z + 0.40), (0.02 * (k - 2), -0.12 + k * 0.13, z + 0.72 - k * 0.07), 0.13, (coat[1], "f7c52c") if k % 2 else coat, (0.5, -0.5, 0.5), 0.03)
    for k in range(5):
        leaf(((k - 2) * 0.05, 0.34, z - 0.02), ((k - 2) * 0.16, 0.78, z + 0.04 - abs(k - 2) * 0.03), 0.16, coat, (0, 0, 1))
    for s, name in SIDES:
        with piece("wing_" + name, (s * 0.20, 0.02, z + 0.04), move="flap", axis="roll", amp=s * 32, speed=1.5):
            for k in range(6):
                a = -0.15 + k * 0.30
                leaf((s * (0.18 + 0.05 * k), 0.02 + k * 0.03, z + 0.08), (s * (0.24 + math.cos(a) * 0.80), 0.02 + math.sin(a) * 0.56, z + 0.22 - k * 0.04), 0.25,
                     coat if k else (coat[1], "f7c52c", "ffe382"), (0, -0.2, 1), 0.04)
            snake([(s * 0.18, -0.02, z + 0.08), (s * 0.50, -0.06, z + 0.20), (s * 0.82, -0.02, z + 0.22)], [0.07, 0.05, 0.0], coat[1:], 5, 1)
    return {"fall": "back"}


def tempest():
    """All the bad days there ever were, in one place."""
    dark, light = ("474c86", "5f67ab", "808ad0", "a9b4f0"), ("7b86d0", "a3b0f2", "d4dcff")
    z = 1.36
    for k, (r, zz) in enumerate(((0.10, 0.05), (0.20, 0.24), (0.32, 0.44), (0.44, 0.66))):
        with piece("ring_%d" % (k // 2), (0, 0.04, 0.05), parent="", move="spin", axis="turn", amp=1, speed=3.2 - (k // 2) * 1.0):
            off = (0.07 * math.cos(k * 2.0), 0.05 * math.sin(k * 2.0) + 0.04, zz)
            hoop(off, r, 0.10 + k * 0.012, Paint(dark[k % 2:k % 2 + 3], by="any"), rot(8 * (-1) ** k, 6, k * 40), 12, squash=0.94, around=5)
            for j in range(3):
                a = j * 2.1 + k
                spike((off[0] + math.cos(a) * r, off[1] + math.sin(a) * r, zz), (math.cos(a + 0.9) * (r + 0.26), math.sin(a + 0.9) * (r + 0.26), zz + 0.10), 0.07, light, 4)
    turned(((0.66, 0.30), (0.90, 0.50), (1.10, 0.56)), dark, (0, 0.04, 0), 11, rough=0.07)
    cloud((0, 0.06, z - 0.14), 0.66, dark, 10, 0.62)
    lump((0, -0.10, z + 0.14), (0.52, 0.48, 0.46), dark, 0.04, 2)
    for x, y, zz, r in ((-0.36, 0.12, 0.44, 0.27), (0.36, 0.12, 0.46, 0.28), (0.0, 0.24, 0.54, 0.33), (-0.52, 0.0, 0.12, 0.25), (0.54, 0.0, 0.12, 0.26)):
        lump((x, y, z + zz), r, dark[1:], 0.06, 1)
    face = Face((0, -0.10, z + 0.14), (0.52, 0.48, 0.46), dark[:2], 8)
    for s in (-1, 1):
        face.eye(s * 0.21, 0.10, 0.155, s, "ffd21a", dark[0], 28, 0.36, white="fffbd0", glow=1.0, pupil=0.42)
        snake([face.p(-s * -0.06, 0.16, 0.05), face.p(s * 0.22, 0.31, 0.10), face.p(s * 0.44, 0.40, 0.02)], [0.05, 0.075, 0.01], light, 5, 2)
    face.grin(0, -0.15, 0.27, 0.12, 5, "1d1a4a")
    face.cry(0, -0.17, 0.16, 0.13, 2, "1d1a4a")
    face.bellow(0, -0.17, 0.31, 0.24, 5, "1d1a4a")
    with piece("crown", (0, 0.0, z + 0.62), move="bob", axis="turn", amp=0.05, speed=1.1):
        # Seven bolts that never come down.
        for k in range(7):
            with moved((0, 0.04, z + 0.62), rot(0, 0, k * 360 / 7)):
                zigzag(((0.0, 0.0), (0.09, 0.16), (-0.03, 0.20), (0.05, 0.44)), 0.085, lit(BOLT, 1.0), -0.36)
    for s, name in SIDES:
        with piece("arm_" + name, (s * 0.60, 0, z - 0.10), move="swing", axis="nod", amp=s * 9, speed=0.9, strike=75):
            for k, (x, y, zz, r) in enumerate(((0.70, 0.0, -0.08, 0.22), (0.88, -0.14, -0.14, 0.19), (0.94, -0.34, -0.06, 0.18))):
                lump((s * x, y, z + zz), r, dark[:3] if k < 2 else dark[1:], 0.06, 1)
            for k in range(4):
                spike((s * 0.94 + (k - 1.5) * 0.085, -0.46, z - 0.02), (s * 0.94 + (k - 1.5) * 0.13, -0.70, z + 0.02 - 0.04 * (k % 2)), 0.06, light, 4)
            if s > 0:
                with moved((0.97, -0.56, z + 0.16), rot(0, 0, 12)):
                    zigzag(((0.05, 0.50), (-0.10, 0.12), (0.08, 0.08), (-0.10, -0.40)), 0.12, lit(BOLT, 1.0))
    return {"fall": "back"}


def volt_titan():
    """The lightning rod of some lost city. It has been struck once too often."""
    brass, iron = ("a8781c", "d9a52c", "f7d53a", "fff08a"), ("3b4058", "555c7c", "78819f")
    glow = lit(("2fc8ff", "8fe9ff", "e8fcff"), 1.0)
    turned(((0.52, 0.30), (0.64, 0.34), (0.86, 0.48), (1.08, 0.54), (1.22, 0.42), (1.28, 0.24)), Paint(brass, by="any"), (0, 0.02, 0), 10, 0.82, 0.02)
    turned(((0.42, 0.28), (0.56, 0.26)), iron, (0, 0.02, 0), 9)
    hoop((0, 0.02, 0.66), 0.36, 0.045, iron, None, 12, squash=0.84, around=4)
    with piece("core", (0, -0.40, 0.98), move="pulse", amp=0.10, speed=1.6):
        lump((0, -0.42, 0.98), (0.17, 0.10, 0.17), glow, 0.02, 1)
    hoop((0, -0.42, 0.98), 0.20, 0.045, iron, rot(80), 12, around=4)
    for s in (-1, 1):
        # Coils on his back.
        rod((s * 0.28, 0.34, 1.10), (s * 0.40, 0.46, 1.74), 0.07, iron)
        for k in range(4):
            q = k / 3
            hoop((s * (0.31 + 0.08 * q), 0.37 + 0.08 * q, 1.26 + 0.36 * q), 0.125 - 0.018 * k, 0.034, ("c9642a", "f08a4c"), rot(-12, s * 12), 9, around=4)
        lump((s * 0.42, 0.48, 1.82), 0.135, glow, 0.02, 1)
    with piece("head", (0, -0.04, 1.26), move="swing", axis="turn", amp=8, speed=0.6, strike=10):
        head = (0, -0.10, 1.46)
        turned(((1.24, 0.24), (1.32, 0.32), (1.54, 0.33), (1.66, 0.24), (1.70, 0.08)), Paint(brass, by="any"), (0, -0.08, 0), 10, 0.95, 0.02)
        face = Face(head, (0.33, 0.33, 0.30), iron[1:], 6)
        face.patch([(-0.30, 0.10), (-0.16, 0.16), (0.16, 0.16), (0.30, 0.10), (0.26, -0.05), (0.10, -0.02), (-0.10, -0.02), (-0.26, -0.05)], "20243a", 0.02)
        for s in (-1, 1):
            face.eye(s * 0.145, 0.055, 0.10, s, "18a8f0", iron[1:], 28, 0.34, white="d8faff", glow=1.0, pupil=0.45)
        # A grille for a mouth.
        for faces, h in ((("calm", "blink"), 0.045), (("hurt", "dead"), 0.075), (("roar",), 0.115)):
            with only(*faces):
                v = -0.15
                w = 0.16 + h * 0.4
                face.patch([(-w, v + h), (w, v + h), (w * 0.8, v - h), (-w * 0.8, v - h)], glow if "roar" in faces else "20243a", 0.022)
                for k in range(5):
                    x = (k - 2) * w * 0.40
                    face.line([(x, v + h), (x * 0.96, v), (x * 0.9, v - h)], 0.018, iron[2], 0.04)
        with moved((0, -0.06, 1.66)):
            zigzag(((0.0, -0.04), (0.13, 0.22), (-0.05, 0.26), (0.08, 0.56)), 0.13, lit(BOLT, 0.9), 0.0, (0, 0, 0), rot(0, 0, 25))
        for s in (-1, 1):
            with moved((s * 0.30, -0.04, 1.52), rot(0, s * 50, 0)):
                zigzag(((0.0, -0.04), (s * 0.08, 0.16), (-s * 0.03, 0.19), (s * 0.04, 0.42)), 0.085, lit(BOLT, 0.9))
    for s, name in SIDES:
        with piece("arm_" + name, (s * 0.52, 0, 1.14), move="swing", axis="nod", amp=s * 7, speed=0.7, strike=95):
            lump((s * 0.62, 0.0, 1.18), (0.25, 0.25, 0.21), Paint(brass, by="any"), 0.02, 2)
            rod((s * 0.68, 0, 1.06), (s * 0.80, -0.06, 0.78), 0.09, iron)
            turned(((-0.18, 0.13), (0.12, 0.20), (0.16, 0.16)), Paint(brass, by="any"), (s * 0.84, -0.16, 0.66), 8, 1.0, 0.02, turn=rot(120))
            lump((s * 0.85, -0.36, 0.56), (0.19, 0.18, 0.17), iron, 0.05, 1)
            hoop((s * 0.84, -0.26, 0.61), 0.17, 0.032, glow, rot(60), 10, around=4)
            for k in range(3):
                box((s * 0.85 + (k - 1) * 0.12, -0.50, 0.53), (0.09, 0.10, 0.15), iron)
        with piece("foot_" + name, (s * 0.22, 0, 0.34), parent="", move="step", amp=0.05, phase=0.25 + s * 0.25):
            rod((s * 0.20, 0.0, 0.50), (s * 0.25, 0, 0.26), 0.11, iron)
            turned(((0.0, 0.24), (0.14, 0.22), (0.34, 0.15)), Paint(brass, by="any"), (s * 0.27, -0.04, 0), 8, 1.25, 0.02)


# -------------------------------------------------------------------- clouds

def cloud_jelly():
    """Tastes of strawberry. Do not."""
    z = 0.80
    bell = ("d672ae", "ee8cc4", "ffa9d6", "ffc4e4")
    turned(((z - 0.10, 0.40), (z - 0.04, 0.46), (z + 0.14, 0.45), (z + 0.32, 0.35), (z + 0.44, 0.19), (z + 0.48, 0.05)), bell, sides=12, wavy=0.07)
    for k in range(9):
        a = k * math.tau / 9 + 0.2
        lump((math.cos(a) * 0.40, math.sin(a) * 0.40, z - 0.06), 0.12, ("fff0f8", "ffffff"), 0.05, 1)
    for x, y, zz, r in ((0.22, 0.10, 0.38, 0.07), (-0.18, 0.16, 0.40, 0.085), (0.02, 0.28, 0.36, 0.07), (0.32, -0.04, 0.22, 0.05)):
        lump((x, y, z + zz), r, lit("ff6fb5", 0.3), 0, 1)
    face = Face((0, 0, z + 0.10), (0.45, 0.45, 0.36), bell[:2], 14)
    for s in (-1, 1):
        face.eye(s * 0.16, 0.03, 0.125, s, "8a4fd0", bell[0], 4, 0.46)
        face.oval(s * 0.27, -0.07, 0.05, 0.032, "ff6fb5", 0.016, 8, 1)
    face.smirk(0, -0.08, 0.075, 0.01, 0.0, 0.018)
    face.cry(0, -0.09, 0.07, 0.06)
    for j, (name, phase) in enumerate((("a", 0.0), ("b", 0.5), ("c", 0.25))):
        with piece("arms_" + name, (0, 0, z - 0.06), move="swing", axis=("roll", "nod", "roll")[j], amp=13, speed=1.1, phase=phase, limp=(30, 0, 0)):
            for k in range(2 if j < 2 else 3):
                a = k * math.tau / (2 if j < 2 else 3) + j * 1.2 + 0.4
                r = 0.24 if j < 2 else 0.10
                x, y = math.cos(a) * r, math.sin(a) * r
                snake([(x, y, z - 0.04), (x * 1.5 + 0.05, y * 1.4, z - 0.24), (x * 1.1 - 0.05, y * 1.2, z - 0.44), (x * 1.5 + 0.03, y * 1.5, z - 0.68 + 0.10 * k)],
                      [0.06, 0.055, 0.045, 0.0], ("d977b0", "ff9fd0", "ffd0ea") if j < 2 else ("9f7fe0", "c9b0ff"), 5, 2)
    return {"fall": "flat"}


def wind_sprite():
    """Slams doors. Loses hats. Never writes."""
    z = 0.80
    skin, hair = ("6fd0b4", "98e6cc", "c8f7e6"), ("3fa08c", "5fc4ac", "e8fff6")
    lump((0, 0, z), (0.31, 0.30, 0.29), skin, 0.03, 2)
    face = Face((0, 0, z), (0.31, 0.30, 0.29), skin[:2], 10)
    for s in (-1, 1):
        face.eye(s * 0.13, 0.045, 0.115, s, "1f8f78", None, 20, 0.24)
        # Cheeks full of weather.
        lump(face.p(s * 0.17, -0.09, 0.0), 0.095, ("98e6cc", "ffc0c0"), 0.03, 1)
    with only("calm", "blink"):
        lump(face.p(0, -0.095, 0.02), (0.055, 0.05, 0.05), ("2f8f7c", "c8f7e6"), 0.02, 1)
        lump(face.p(0, -0.095, 0.06), (0.028, 0.02, 0.028), "16544a", 0, 1)
    face.cry(0, -0.11, 0.075, 0.065)
    with piece("hair", (0, 0.06, z + 0.20), move="swing", axis="nod", amp=9, speed=1.7):
        # One great curl, like a wave, and a lock that will not lie down.
        snake([(0, 0.02, z + 0.12), (0.0, 0.06, z + 0.34), (0.12, 0.10, z + 0.56), (0.34, 0.10, z + 0.62),
               (0.48, 0.08, z + 0.48), (0.42, 0.06, z + 0.33), (0.30, 0.05, z + 0.36)],
              [0.29, 0.27, 0.20, 0.15, 0.11, 0.07, 0.0], hair, 8, 2, bands=(0, 1, 1, 2))
        snake([(-0.05, -0.22, z + 0.24), (-0.16, -0.30, z + 0.42), (-0.28, -0.20, z + 0.48), (-0.28, -0.12, z + 0.38)],
              [0.07, 0.055, 0.035, 0.0], hair[1:], 5, 2)
    with piece("tail", (0, 0.02, z - 0.22), move="spin", axis="turn", amp=1, speed=3.0):
        for k in range(4):
            r = 0.23 - k * 0.055
            hoop((0.03 * math.cos(k * 2), 0.03 * math.sin(k * 2), z - 0.26 - k * 0.13), r, 0.062 - k * 0.008, Paint(hair[k % 2:k % 2 + 2], by="any"), rot(9 * (-1) ** k, 7, k * 70), 10, around=4)
    for s, name in SIDES:
        with piece("arm_" + name, (s * 0.26, 0, z - 0.12), move="swing", axis="roll", amp=s * 18, speed=1.4):
            snake([(s * 0.26, 0, z - 0.12), (s * 0.44, -0.08, z - 0.16), (s * 0.52, -0.20, z - 0.04)], [0.05, 0.04, 0.05], skin, 5)
            if s > 0:
                # A leaf to stir it all up with.
                leaf((0.52, -0.22, z - 0.08), (0.66, -0.30, z + 0.42), 0.34, ("3f8f3a", "6fc04a", "b4ec7a"), (-0.3, -1, 0.3), 0.05)
    return {"fall": "back"}


def sky_ray():
    """Glides for miles. Holds it against you the whole way."""
    z = 0.78
    top, pale = ("2f74bd", "4a94dc", "6fb7f2", "a3d6ff"), ("e8f5ff", "ffffff")
    lump((0, 0.04, z), (0.34, 0.46, 0.20), top, 0.03, 2)
    lump((0, -0.02, z - 0.06), (0.30, 0.42, 0.16), pale, 0.03, 2)
    face = Face((0, -0.06, z + 0.01), (0.36, 0.40, 0.20), top[:2], 20)
    for s in (-1, 1):
        face.eye(s * 0.20, 0.03, 0.105, s, "f0802c", top[0], 26, 0.28, deep=0.1)
        # Its two horns, which are really lips.
        leaf((s * 0.16, -0.40, z - 0.02), (s * 0.22, -0.66, z + 0.04), 0.14, top[1:], (s, 0, 0.6))
    under = Face((0, -0.06, z - 0.03), (0.32, 0.42, 0.20), pale, 0)
    under.grin(0, -0.015, 0.16, 0.045, 5, up=False)
    under.cry(0, -0.02, 0.10, 0.05)
    for k, (x, y, r) in enumerate(((0.0, 0.10, 0.08), (-0.14, 0.24, 0.06), (0.14, 0.22, 0.065), (0.0, 0.34, 0.05))):
        cap((x, y, z + 0.08 - k * 0.008), r * 1.5, (0, 0, 1), 60, pale, (1, 1, 0.75), 8)
    for s, name in SIDES:
        with piece("wing_" + name, (s * 0.22, 0.04, z), move="flap", axis="roll", amp=s * 24, speed=0.85):
            outline = [(s * 0.20, -0.36), (s * 0.56, -0.26), (s * 1.02, 0.10), (s * 0.66, 0.20), (s * 0.44, 0.42), (s * 0.20, 0.42)]
            slab([(x, y, 0) for x, y in outline], top, (0, 0, z + 0.01), rot(-90), 0.075, (s * 0.42, 0.02))
            slab([(x * 0.94, y * 0.94, 0) for x, y in outline], pale, (0, 0, z - 0.035), rot(-90), 0.05, (s * 0.42, 0.02))
            for x, y, r in ((0.50, 0.0, 0.09), (0.70, 0.04, 0.06)):
                cap((s * x, y, z + 0.0), r * 1.3, (0, 0, 1), 60, top[3], (1, 1, 0.7), 8)
    with piece("tail", (0, 0.44, z), move="swing", axis="turn", amp=18, speed=1.1):
        snake([(0, 0.42, z), (0.03, 0.74, z + 0.04), (-0.03, 1.02, z + 0.14)], [0.07, 0.035, 0.02], top, 5, 2)
        leaf((-0.03, 1.00, z + 0.12), (0.16, 1.20, z + 0.22), 0.14, pale, (0, 0, 1))
        leaf((-0.03, 1.00, z + 0.12), (-0.20, 1.20, z + 0.22), 0.14, pale, (0, 0, 1))
    return {"fall": "back", "top": (0, -0.02, 0)}


def cloud_whale():
    """Towns have been built on it, and moved."""
    top, pale, puff = ("4f86c8", "6ea6e4", "9fc9f5", "c9e4ff"), ("eaf5ff", "ffffff"), ("cfe2f5", "eaf4fd", "ffffff")
    z = 0.86
    lump((0, 0.10, z), (0.62, 0.92, 0.50), top, 0.03, 3)
    lump((0, -0.10, z - 0.12), (0.56, 0.78, 0.42), pale, 0.02, 2)
    for k in range(5):
        x = (k - 2) * 0.16
        snake([(x, -0.80 + abs(x) * 0.5, z - 0.20), (x * 1.3, -0.50, z - 0.42), (x * 1.2, 0.0, z - 0.52)], [0.018], "b8d2ea", 4, 1)
    face = Face((0, 0.0, z), (0.64, 0.86, 0.50), top[:2], 10)
    for s in (-1, 1):
        face.eye(s * 0.40, 0.08, 0.15, s, "2b4fb8", top[0], 18, 0.34, deep=0.1)
        face.brow(s * 0.40, 0.28, 0.16, s, puff, 0.06, 0.4, 0.05)
    face.grin(0, -0.10, 0.36, 0.10, 6, "1f3a6a", up=False)
    face.cry(0, -0.13, 0.22, 0.14, 0, "1f3a6a")
    face.bellow(0, -0.16, 0.42, 0.26, 6, "1f3a6a")
    # Cloud lies along its back, and on that a castle, which makes it a king.
    for x, y, r in ((0, -0.10, 0.32), (-0.34, 0.10, 0.25), (0.34, 0.12, 0.26), (0.0, 0.36, 0.34), (-0.24, 0.58, 0.22), (0.26, 0.56, 0.24), (0.0, -0.40, 0.20)):
        lump((x, y, z + 0.44 - abs(x) * 0.25), (r, r, r * 0.6), puff, 0.06, 1)
    wall, roof = ("d9c39a", "f2e2bc", "fff5dc"), ("c22b3e", "ee4a58", "ff8088")
    for x, y, r, tall in ((0.0, 0.14, 0.16, 0.50), (-0.23, 0.08, 0.10, 0.32), (0.23, 0.06, 0.10, 0.36), (0.04, 0.40, 0.11, 0.34)):
        turned(((0, r), (tall, r * 0.92)), wall, (x, y, z + 0.50), 8, rough=0.02)
        turned(((0, r * 1.35), (r * 2.1, 0.01)), metal() if x == 0.0 else roof, (x, y, z + 0.50 + tall), 8, rough=0.02)
        box((x, y - r * 0.98, z + 0.50 + tall * 0.62), (r * 0.5, 0.04, r * 0.9), lit("ffd24a", 0.6))
    with piece("flag", (0.0, 0.14, z + 1.32), move="swing", axis="turn", amp=22, speed=2.2):
        rod((0, 0.14, z + 1.28), (0, 0.14, z + 1.56), 0.016, wall)
        slab(((0, 0.12), (0.26, 0.02), (0, -0.10)), roof, (0.0, 0.14, z + 1.44), rot(0, 0, 60), 0.02)
    with piece("tail", (0, 0.86, z + 0.06), move="swing", axis="nod", amp=12, speed=0.7, strike=-40):
        snake([(0, 0.78, z + 0.02), (0, 1.12, z + 0.14), (0, 1.34, z + 0.36)], [0.30, 0.17, 0.10], top, 8, 2)
        for s in (-1, 1):
            leaf((0, 1.30, z + 0.34), (s * 0.56, 1.48, z + 0.60), 0.34, top[1:], (0, 0.5, 1), 0.06)
    for s, name in SIDES:
        with piece("fin_" + name, (s * 0.50, -0.10, z - 0.20), move="flap", axis="roll", amp=s * 18, speed=0.5, strike=30):
            leaf((s * 0.46, -0.12, z - 0.18), (s * 1.10, 0.22, z - 0.36), 0.44, top, (0, 0, 1), 0.08)
    return {"fall": "side"}


def sun_guardian():
    """It rises when it feels like it."""
    gold, amber = Paint(("d98a1a", "f7b52e", "ffd95a", "fff2a8"), 0.25), lit(("ff7a1a", "ffa02e", "ffc94a"), 0.5)
    stone = ("8a6a4a", "b08c62", "d4b384")
    z = 1.24
    turned(((0.30, 0.07), (0.44, 0.20), (0.66, 0.32), (0.84, 0.37), (0.92, 0.24)), Paint(stone, by="any"), (0, 0.04, 0), 8, 0.8, 0.03)
    lump((0, -0.26, 0.74), (0.11, 0.07, 0.11), lit(("ffe382", "ffffff"), 1.0), 0, 1)
    for k in range(5):
        with moved((0, 0.04, 0.46), rot(0, 0, (k - 2) * 46)):
            slab(((-0.13, 0.02), (0.13, 0.02), (0.09, -0.26), (0, -0.36), (-0.09, -0.26)), ("a8342a", "d9503a"), (0, -0.20, 0.06), rot(12), 0.03)
    with piece("rays", (0, 0.14, z), move="spin", axis="roll", amp=1, speed=0.35):
        for k in range(12):
            a = k * math.tau / 12
            c, s = math.cos(a), math.sin(a)
            long = 0.50 if k % 2 == 0 else 0.30
            b = Vector((c, 0, s))
            side = Vector((-s, 0, c)) * (0.16 if k % 2 == 0 else 0.11)
            pts = [b * 0.44 - side, b * 0.44 + side, b * (0.50 + long)]
            slab([(p.x, p.z) for p in pts], gold if k % 2 == 0 else amber, (0, 0.14, z), None, 0.07)
    lump((0, 0.02, z), (0.50, 0.30, 0.50), gold, 0.02, 2)
    hoop((0, -0.04, z), 0.47, 0.055, amber, rot(90), 16, around=5)
    face = Face((0, 0.0, z), (0.48, 0.36, 0.48), Paint(("d98a1a", "f0a828"), 0.2), 6)
    for s in (-1, 1):
        face.eye(s * 0.185, 0.07, 0.125, s, "d9441a", None, 24, 0.36, white="fffbe0", glow=0.9)
        snake([face.p(s * 0.05, 0.12, 0.05), face.p(s * 0.20, 0.27, 0.08), face.p(s * 0.37, 0.24, 0.03)], [0.035, 0.045, 0.01], amber, 5, 2)
        face.oval(s * 0.28, -0.10, 0.06, 0.06, amber, 0.02, 8, 1)
    snake([face.p(0, 0.14, 0.02), face.p(0, 0.02, 0.10), face.p(0, -0.05, 0.10)], [0.035, 0.055, 0.05], gold, 5, 1)
    face.smirk(0, -0.17, 0.13, 0.0, 0.0, 0.026, glad=-0.8)
    face.cry(0, -0.18, 0.11, 0.09, 0, "7a2a12")
    face.bellow(0, -0.19, 0.22, 0.17, 5, "7a2a12")
    for s, name in SIDES:
        with piece("arm_" + name, (s * 0.70, 0, 0.80), parent="", move="bob", axis="nod", amp=0.06, speed=0.9, phase=0.25 + s * 0.2, strike=70):
            turned(((-0.17, 0.12), (0.10, 0.19), (0.15, 0.15)), gold, (s * 0.80, -0.16, 0.76), 8, 1.0, 0.02, turn=rot(110))
            lump((s * 0.81, -0.36, 0.72), 0.16, Paint(stone, by="any"), 0.06, 1)
            if s > 0:
                rod((0.82, -0.28, 0.14), (0.86, -0.50, 1.50), 0.04, stone)
                slab(((0, 0.40), (0.13, 0.06), (0.06, -0.06), (-0.06, -0.06), (-0.13, 0.06)), lit(("ffd95a", "fff2a8"), 0.7), (0.86, -0.52, 1.60), rot(-9, 0, 20), 0.06, (0, 0.06))
                for k in (-1, 1):
                    slab(((0, 0), (k * 0.24, 0.12), (k * 0.10, -0.10)), gold, (0.86, -0.51, 1.55), rot(-9, 0, 20), 0.03)
    return {"fall": "back"}


# --------------------------------------------------------------------- space

def moon_bug():
    """Carries a small moon about, in case."""
    moon, hole, skin = ("8f88ad", "b3acd0", "d4cfe8", "f0edfa"), ("6f6890", "857ea6"), ("3f3560", "5a4d85", "7a6aad")
    lump((0, 0.14, 0.40), (0.46, 0.48, 0.38), moon, 0.03, 3)
    ball = Face((0, 0.14, 0.40), (0.46, 0.48, 0.38), moon, 0)
    for a, e, r in ((20, 46, 0.12), (75, 30, 0.10), (-35, 58, 0.09), (120, 52, 0.13), (-80, 36, 0.10), (175, 40, 0.11), (60, 72, 0.06), (-10, 24, 0.07)):
        spot = Face((0, 0.14, 0.40), (0.46, 0.48, 0.38), moon, e, a)
        spot.oval(0, 0, r, r * 0.9, moon[3], 0.012, 9, 1)
        spot.oval(0.012, -0.012, r * 0.76, r * 0.68, hole, 0.022, 9, 1)
    head = (0, -0.34, 0.34)
    lump(head, (0.27, 0.23, 0.22), skin, 0.03, 2)
    face = Face(head, (0.27, 0.23, 0.22), skin[:2], 18)
    for s in (-1, 1):
        face.eye(s * 0.125, 0.02, 0.11, s, "e0407a", skin[0], 18, 0.24)
        spike(face.p(s * 0.06, -0.13, 0.0), face.p(s * 0.03, -0.17, 0.12), 0.035, TOOTH, 5)
    face.smirk(0, -0.10, 0.06, 0.0, 0.0, 0.016)
    face.cry(0, -0.11, 0.06, 0.05)
    with piece("horns", (0, -0.34, 0.52), move="swing", axis="nod", amp=10, speed=1.6):
        for s in (-1, 1):
            snake([(s * 0.09, -0.36, 0.50), (s * 0.20, -0.46, 0.72), (s * 0.30, -0.62, 0.78)], [0.026, 0.02], skin, 5)
            lump((s * 0.31, -0.65, 0.79), 0.075, lit(("a0ffe0", "e0fff6"), 0.9), 0, 1)
    for k in range(3):
        for s, _name in SIDES:
            with piece("foot_" + "ab"[(k + (s > 0)) % 2], (0, 0.05, 0.1), parent="", move="step", amp=0.05, speed=1.6, phase=0.5 * ((k + (s > 0)) % 2)):
                y = -0.16 + k * 0.22
                snake([(s * 0.30, y, 0.22), (s * 0.54, y - 0.02, 0.28), (s * 0.64, y - 0.05, 0.0)], [0.055, 0.045, 0.015], skin, 5)
    return {"fall": "flip"}


def star_blob():
    """Fell out of the sky. Says it jumped."""
    skin = ("7a35b8", "9a4fd9", "b96ff5", "dba8ff")
    # A star that has gone soft: its top has flopped over.
    for k, (x, z, long) in enumerate(((-0.62, 0.62, 0), (0.62, 0.62, 0), (-0.38, 0.06, 0), (0.40, 0.06, 0))):
        snake([(x * 0.2, 0, 0.46), (x * 0.65, -0.02, 0.46 + (z - 0.46) * 0.6), (x, -0.06, z)], [0.27, 0.19, 0.06], skin, 7, 2)
    lump((0, 0, 0.46), (0.36, 0.28, 0.34), skin, 0.03, 2)
    snake([(0, 0, 0.60), (0.02, 0.02, 0.88), (0.12, 0.02, 1.08), (0.28, -0.02, 1.08)], [0.25, 0.17, 0.11, 0.05], skin, 7, 2)
    lump((0.31, -0.03, 1.06), 0.07, lit("fff3a0", 0.8), 0, 1)
    face = Face((0, 0, 0.48), (0.35, 0.29, 0.34), skin[:2], 8)
    face.eye(-0.14, 0.06, 0.11, -1, "f0a020", skin[0], 16, 0.24)
    face.eye(0.14, 0.08, 0.14, 1, "f0a020", skin[0], 16, 0.24)
    face.grin(0.0, -0.11, 0.15, 0.085, 3, up=False)
    face.cry(0, -0.12, 0.09, 0.075)
    for u, v, r in ((0.40, 0.10, 0.030), (-0.36, -0.12, 0.028), (0.30, -0.20, 0.024), (0.60, -0.02, 0.026), (0.0, 0.30, 0.026), (0.62, 0.22, 0.02)):
        lump(face.p(u, v, 0.02), r, lit("fff3c0", 1.0), 0, 0)
    with piece("ring", (0, 0, 0.44), move="spin", axis="turn", amp=1, speed=1.0, limp=(0, 0, 0)):
        with moved((0, 0, 0.44), rot(10, 14)):
            hoop((0, 0, 0), 0.72, 0.05, lit(("38c8d8", "7ae8ee", "d8fcff"), 0.4, "any"), None, 18, flat=0.35, around=4)
            lump((0.72, 0, 0), 0.085, ("e0864a", "ffb878"), 0.06, 1)
            lump((-0.66, 0.28, 0), 0.055, ("8a94c8", "c8d0f0"), 0.06, 1)
    return {"fall": "back", "top": (0.0, 0.02, 1.02)}


def void_eye():
    """You look into it. That was your first mistake."""
    z = 0.86
    cloak, trim = ("2a1650", "43247c", "6238ae"), ("8f5ae0", "c9a0ff")
    # A hood with horns, open at the front, with the eye where a head should be.
    lump((0, 0.10, z), (0.40, 0.38, 0.42), cloak, 0.05, 2)
    for s in (-1, 1):
        spike((s * 0.26, 0.04, z + 0.26), (s * 0.40, -0.06, z + 0.70), 0.12, ("43247c", "8f5ae0", "e0c8ff"), 6, (s * 0.15, 0.03, 0.0))
    hoop((0, -0.14, z), 0.34, 0.065, trim, rot(90), 14, around=5)
    for k in range(10):
        # Rags where its feet are not.
        a = k * math.tau / 10
        c, s = math.cos(a), math.sin(a)
        leaf((c * 0.28, 0.10 + s * 0.26, z - 0.16), (c * 0.40, 0.14 + s * 0.36, z - 0.58 - 0.14 * (k % 2)), 0.26, cloak, (c, s, 0.3), 0.04)
    face = Face((0, -0.02, z), (0.34, 0.34, 0.34), cloak[1:], 10)
    face.eye(0, 0, 0.30, 0, "ff3fb0", cloak[1:], 0, 0.26, white="f2dcff", pupil=0.62, slit=0.32, deep=0.45, tall=1.0, glow=0.7)
    for s, name in SIDES:
        with piece("hand_" + name, (s * 0.56, -0.16, z - 0.12), parent="", move="bob", axis="nod", amp=0.08, speed=1.1, phase=0.25 + 0.25 * s):
            at = Vector((s * 0.58, -0.22, z - 0.14))
            lump(at, (0.10, 0.11, 0.09), trim, 0.05, 1)
            for k in range(3):
                spike(at + Vector(((k - 1) * 0.06, -0.06, 0.02)), at + Vector(((k - 1) * 0.11, -0.24, -0.02)), 0.038, trim, 4, (0, -0.01, 0.05))
    return {"fall": "back", "top": (0, 0.06, 0)}


def comet_dragon():
    """Comes round every seventy-six years. You are early."""
    hide, belly = ("a8321f", "d9482a", "ff7a4a", "ffb07a"), ("ffd9a0", "fff0cc")
    fire, horn = lit(("ff5a1a", "ff9a2a", "ffd54a", "fff3b0"), 0.9), ("4a2a4a", "8a5a7a", "f0d0e0")
    z = 0.60
    # It hangs in the air in coils, its head up in front.
    body = [(0, 0.10, z + 0.70), (0.02, 0.34, z + 0.42), (0.30, 0.50, z + 0.10), (0.16, 0.16, z - 0.18), (-0.34, 0.12, z - 0.08), (-0.46, 0.56, z + 0.10), (0.0, 0.92, z + 0.16)]
    snake(body, [0.24, 0.26, 0.27, 0.25, 0.22, 0.18, 0.13], hide, 8, 3, bands=(1, 2, 1, 0))
    for k, p in enumerate(curve(body, 3)[1:-2:2]):
        out = Vector((p.x * 0.5, 0.12, 1.0)).normalized()
        spike(p + out * 0.16, p + out * 0.48 + Vector((0, 0.12, 0)), 0.10, fire, 4)
    for x, y, zz in ((0, -0.08, z + 0.60), (0.0, 0.08, z + 0.40)):
        lump((x, y, zz), (0.19, 0.14, 0.14), belly, 0.03, 1)
    with piece("head", (0, 0.06, z + 0.74), move="swing", axis="nod", amp=6, speed=0.8, strike=26):
        head = (0, -0.12, z + 0.94)
        lump(head, (0.36, 0.35, 0.30), hide, 0.03, 2)
        lump((0, -0.46, z + 0.84), (0.24, 0.28, 0.16), hide[1:], 0.03, 2)
        face = Face(head, (0.36, 0.35, 0.30), hide[:2], 26)
        for s in (-1, 1):
            face.eye(s * 0.185, 0.01, 0.125, s, "2a4fe0", hide[0], 30, 0.34, white="fff6c0", glow=0.7, slit=0.45, pupil=0.7)
            lump((s * 0.11, -0.70, z + 0.92), (0.06, 0.06, 0.05), hide[2:], 0.03, 1)
            spike((s * 0.18, 0.04, z + 1.14), (s * 0.42, 0.42, z + 1.46), 0.085, horn, 6, (s * 0.10, 0.04, 0.10))
            for k in range(3):
                leaf((s * 0.26, 0.04, z + 0.96 - k * 0.06), (s * (0.62 - k * 0.05), 0.34, z + 1.10 - k * 0.20), 0.22, fire, (s * 0.3, -1, 0.6), 0.05)
            # Whiskers of light.
            snake([(s * 0.18, -0.64, z + 0.84), (s * 0.46, -0.66, z + 0.92), (s * 0.60, -0.42, z + 1.10), (s * 0.78, -0.40, z + 1.06)], [0.03, 0.025, 0.02, 0.0], lit(BOLT, 0.7), 4, 2)
            spike((s * 0.15, -0.66, z + 0.77), (s * 0.16, -0.71, z + 0.64), 0.034, TOOTH, 4)
        for k in range(7):
            # A mane that burns backwards.
            a = (k - 3) * 0.42
            leaf((math.sin(a) * 0.22, 0.02, z + 0.96 + math.cos(a) * 0.20), (math.sin(a) * 0.48, 0.66 - abs(k - 3) * 0.05, z + 1.06 + math.cos(a) * 0.46), 0.26, fire, (math.sin(a), -0.6, math.cos(a)), 0.06)
        with piece("jaw", (0, -0.24, z + 0.76), parent="head", move="jaw", axis="nod", amp=28, speed=0.9):
            lump((0, -0.42, z + 0.70), (0.19, 0.26, 0.07), belly, 0.03, 1)
            lump((0, -0.46, z + 0.755), (0.11, 0.20, 0.03), ("c23b55", "ee7486"), 0.02, 1)
            for s in (-1, 1):
                spike((s * 0.12, -0.60, z + 0.72), (s * 0.13, -0.64, z + 0.83), 0.028, TOOTH, 4)
    for s, name in SIDES:
        with piece("arm_" + name, (s * 0.24, 0.16, z + 0.42), move="swing", axis="nod", amp=s * 12, speed=1.0, strike=70):
            snake([(s * 0.22, 0.16, z + 0.42), (s * 0.48, 0.06, z + 0.26), (s * 0.50, -0.20, z + 0.28)], [0.09, 0.075, 0.07], hide, 6, 2)
            for k in range(3):
                spike((s * 0.50 + (k - 1) * 0.06, -0.22, z + 0.28), (s * 0.50 + (k - 1) * 0.11, -0.42, z + 0.22), 0.035, horn[1:], 4)
    with piece("tail", (0.0, 0.92, z + 0.16), move="swing", axis="turn", amp=20, speed=1.2):
        snake([(0, 0.88, z + 0.16), (0.14, 1.10, z + 0.24), (0.36, 1.14, z + 0.38)], [0.13, 0.10, 0.07], hide, 6, 2)
        lump((0.46, 1.14, z + 0.48), 0.19, lit(("ffc94a", "fff3b0", "ffffff"), 1.0), 0.06, 1)
        for k in range(6):
            a = k * math.tau / 6
            spike((0.48 + math.cos(a) * 0.12, 1.14 + math.sin(a) * 0.12, z + 0.52), (0.78 + math.cos(a) * 0.20, 1.18 + math.sin(a) * 0.20, z + 0.94), 0.09, fire, 4)
    return {"fall": "side"}


def void_king():
    """He put out the first star to see what would happen. Nothing did. He kept going."""
    robe, trim = ("1d0f3d", "331b66", "4c2a94", "6f42c8"), ("b88aff", "e0c8ff")
    glow = lit(("c03fff", "e88aff", "fbe0ff"), 1.0)
    gilt = Paint(("7a5ae0", "a98aff", "dccaff"), 0.35, "any")
    turned(((0.24, 0.40), (0.34, 0.58), (0.60, 0.44), (0.90, 0.32), (1.14, 0.40), (1.28, 0.26)), robe, (0, 0.04, 0), 12, 0.85, 0.05, wavy=0.16)
    for k in range(12):
        a = k * math.tau / 12
        c, s = math.cos(a), math.sin(a)
        leaf((c * 0.42, 0.04 + s * 0.36, 0.52), (c * 0.64, 0.04 + s * 0.56, 0.12 - 0.12 * (k % 2)), 0.32, robe, (c, s, 0.4), 0.05)
    for k in range(16):
        # Stars he has not got round to.
        a, zz = k * 2.4, 0.36 + (k * 0.37 % 0.62)
        r = 0.62 - (zz - 0.3) * 0.42
        lump((math.cos(a) * r, 0.04 + math.sin(a) * r * 0.86, zz), 0.026, lit("ffffff", 1.0), 0, 0)
    lump((0, -0.30, 1.04), (0.10, 0.06, 0.13), glow, 0, 1)
    for s in (-1, 1):
        # Shoulders like a cathedral.
        slab(((0.0, -0.10), (0.30, 0.0), (0.62, 0.40), (0.26, 0.22), (0.0, 0.16)), gilt, (s * 0.26, 0.0, 1.16), rot(0, 0, 0 if s > 0 else 180), 0.13, (0.20, 0.06))
        spike((s * 0.50, 0, 1.22), (s * 0.72, 0.04, 1.42), 0.08, glow, 4)
    with piece("cape", (0, 0.30, 1.20), move="swing", axis="nod", amp=6, speed=0.8, limp=(0, 0, 0)):
        for k in range(5):
            x = (k - 2)
            leaf((x * 0.14, 0.30, 1.24), (x * 0.34, 0.86 - abs(x) * 0.08, 0.10 + 0.08 * abs(x)), 0.42, ("2a0f55", "8a2fd0", "d94fc0"), (0, 1, 0.4), 0.10)
    with piece("head", (0, -0.02, 1.28), move="swing", axis="roll", amp=4, speed=0.7, strike=14):
        with moved(turn=rot(-4), about=(0, 0, 1.28), grow=1.12):
            lump((0, 0.04, 1.52), (0.34, 0.34, 0.36), robe, 0.04, 2)
            lump((0, -0.10, 1.50), (0.29, 0.26, 0.30), "0d0620", 0.02, 2)
            face = Face((0, -0.10, 1.50), (0.29, 0.26, 0.30), ("1d0f3d", "331b66"), 8)
            for s in (-1, 1):
                face.eye(s * 0.125, 0.05, 0.105, s, "c03fff", None, 32, 0.40, white="f8d8ff", glow=1.0, pupil=0.50)
            for faces, h in ((("calm", "blink"), 0.035), (("hurt", "dead"), 0.08), (("roar",), 0.125)):
                with only(*faces):
                    # A crack with light behind it.
                    top = [(-0.20, 0.05), (-0.12, 0.0), (-0.06, 0.045), (0.0, 0.0), (0.06, 0.045), (0.12, 0.0), (0.20, 0.05)]
                    low = [(0.12, -h), (0.05, -h * 1.6), (0.0, -h), (-0.05, -h * 1.6), (-0.12, -h)]
                    face.patch([(u, v - 0.12) for u, v in top + low], glow, 0.02)
            hoop((0, 0.0, 1.50), 0.335, 0.045, trim, rot(84), 14, span=(0.0, 1.0), around=4)
    with piece("crown", (0, 0.06, 2.04), parent="head", move="spin", axis="turn", amp=1, speed=0.5):
        # It does not touch him. Nothing does.
        for k in range(8):
            a = k * math.tau / 8
            tall = 0.42 if k % 2 == 0 else 0.26
            x, y = math.cos(a) * 0.30, math.sin(a) * 0.30
            crystal((x, 0.06 + y, 2.04 - tall * 0.10), (x * 1.25, 0.06 + y * 1.25, 2.06 + tall), 0.075, glow if k % 2 == 0 else Paint(("2a1650", "6238ae", "a98aff"), by="any"), 4, 0.4)
    for s, name in SIDES:
        with piece("arm_" + name, (s * 0.80, 0, 0.98), parent="", move="bob", axis="nod", amp=0.07, speed=0.8, phase=0.25 + s * 0.2, strike=80):
            at = Vector((s * 0.88, -0.28, 0.86))
            turned(((-0.14, 0.10), (0.10, 0.17), (0.14, 0.13)), gilt, at + Vector((0, 0.16, 0.03)), 8, 1.0, 0.03, turn=rot(105))
            lump(at, (0.14, 0.15, 0.13), robe[1:], 0.05, 1)
            for k in range(3):
                spike(at + Vector(((k - 1) * 0.08, -0.08, 0.02)), at + Vector(((k - 1) * 0.12, -0.28, -0.02)), 0.045, trim, 4, (0, 0, 0.05))
            if s > 0:
                rod((0.88, -0.22, 0.66), (0.90, -0.40, 1.06), 0.04, gilt)
                slab(((-0.24, 0.05), (0, 0.11), (0.24, 0.05), (0, -0.06)), gilt, (0.90, -0.40, 1.08), rot(-24, 0, 15), 0.05)
                slab(((-0.12, 0.0), (0.12, 0.0), (0.17, 0.46), (0.05, 0.62), (0.03, 1.02), (-0.09, 0.62), (-0.15, 0.40)), lit(("5a1fb0", "a03fff", "f0b0ff"), 0.9), (0.90, -0.42, 1.12), rot(-24, 0, 15), 0.07, (0.0, 0.36))
            else:
                lump(at + Vector((0, -0.18, 0.30)), 0.135, ("0d0620", "331b66"), 0.02, 1)
                hoop(at + Vector((0, -0.18, 0.30)), 0.23, 0.028, glow, rot(20, 15), 12, flat=0.5, around=4)
    return {"fall": "back"}


KINDS = {f.__name__: f for f in (
    icicle_crab, frozen_eye, penguin_knight, glacier_worm, frost_giant, spark_wisp, thunder_ram,
    storm_crow, tempest, volt_titan, cloud_jelly, wind_sprite, sky_ray, cloud_whale, sun_guardian,
    moon_bug, star_blob, void_eye, comet_dragon, void_king)}
