"""The monsters of the meadow, the forest, the cliffs and the snowline, and the chest.

One function to each, with the same name as in data/monsters.json. What they are
made of, and which way they face, is in monster_shapes.py.
"""

import math

from mathutils import Vector  # type: ignore

from monster_shapes import (
    GOLD, INK, STEEL, TOOTH, WHITE, Face, Paint, box, cap, crown, crystal, curve, fluff, hoop,
    leaf, lit, lump, make, metal, moved, only, piece, rng, rock, rod, rot, slab, snake, spike, turned)

BARK = ("4e3524", "6b4a30", "8a6340", "a67c52")
LEAVES = ("3f7a2c", "57993a", "74b848", "95d45c")
ICE = ("4fa9d8", "7cc8ec", "a9e2f8", "dcf6ff")
SNOW = ("c3d9ee", "dfecf8", "f3f9fe", "ffffff")
STONE = ("6e655e", "8b8077", "a69a8d", "c2b6a6")


def foot(name, x, y, size, paint, phase, toes=3, claw=TOOTH, long=1.35, high=0.6):
    """A foot that shuffles on the spot. Feet of one name are one piece: it is what is
    drawn separately that a phone has to pay for."""
    with piece(name, (x, y, size * high), parent="", move="step", amp=0.06, phase=phase):
        lump((x, y - size * 0.25, size * high * 0.8), (size, size * long, size * high), paint, 0.05, 1)
        for k in range(toes):
            s = (k - (toes - 1) / 2.0) / max(toes, 1) * 1.9
            spike((x + s * size, y - size * (long + 0.05), size * 0.28),
                  (x + s * size * 1.15, y - size * (long + 0.55), size * 0.05), size * 0.22, claw)


# --------------------------------------------------------------------- chest

def chest():
    """Shut, and looking out through the crack. `open` is its last moment."""
    wood, dark = ("7a3f1d", "9a5428", "b86c35", "cf8444"), "351a12"
    box((0, 0, 0.30), (1.06, 0.74, 0.50), Paint(wood, by="any"), taper=1.06)
    for x in (-0.43, 0.0, 0.43):
        box((x, 0, 0.29), (0.13, 0.80, 0.53), metal(), taper=1.05)
    for z in (0.08, 0.53):
        box((0, 0, z), (1.13, 0.81, 0.075), metal())
    box((0, 0, 0.555), (0.98, 0.68, 0.06), dark)
    for x in (-0.46, 0.46):
        for y in (-0.30, 0.30):
            lump((x, y, 0.05), 0.085, metal(), 0.02, 1)
    with only("calm", "blink", "hurt"):
        for k in range(4):
            spike((-0.33 + k * 0.22, -0.40, 0.57), (-0.33 + k * 0.22, -0.42, 0.67), 0.05, TOOTH)
    with only("dead"):
        heap = ("f2b92e", "ffd65a", "ffeb9c")
        lump((0, 0, 0.56), (0.48, 0.33, 0.25), lit(heap, 0.35, "any"), 0.10)
        for k in range(9):
            a = k * 2.4
            cap((math.cos(a) * 0.30, math.sin(a) * 0.2, 0.74 + 0.06 * math.cos(k)), 0.10,
                (math.cos(a) * 0.5, -0.4, 1), 60, lit(heap[k % 3], 0.4), sides=8)
        for x, colour in ((-0.22, "ff4d6d"), (0.18, "4cc9f0"), (0.02, "7ae582")):
            lump((x, -0.16, 0.83), 0.09, lit(colour, 0.4), 0, 0)
    # The lid turns at its back edge; its eyes are in the dark under it.
    with piece("lid", (0, 0.36, 0.60), move="lid", axis="nod", amp=-9.0):
        ribs = []
        for k in range(6):
            a = math.pi * k / 5
            ribs.append((-math.cos(a) * 0.40, math.sin(a) * 0.34))
        for part, half, grow, paint in ((0, 0.53, 1.0, Paint(wood, by="any")),
                                        (-0.43, 0.07, 1.09, metal()), (0.0, 0.07, 1.09, metal()),
                                        (0.43, 0.07, 1.09, metal())):
            points = [(part + s * half, y * grow, 0.66 + z * grow) for s in (-1, 1) for y, z in ribs]
            faces = [(k, k + 1, 7 + k, 6 + k) for k in range(5)]
            faces += [tuple(range(6)), tuple(range(6, 12)), (0, 5, 11, 6)]
            make(points, faces, paint)
        box((0, 0, 0.665), (1.14, 0.86, 0.07), metal())
        box((0, -0.45, 0.68), (0.22, 0.07, 0.24), metal(("dca02c", "fbd04c", "fff0b0")))
        box((0, -0.49, 0.66), (0.05, 0.02, 0.10), INK)
        for k in range(4):
            spike((-0.33 + k * 0.22, -0.40, 0.64), (-0.33 + k * 0.22, -0.42, 0.55), 0.045, TOOTH)
    face = Face((0, 0, 0.60), (0.52, 0.36, 0.30), "351a12", 6)
    for s in (-1, 1):
        face.eye(s * 0.27, 0.06, 0.125, s, "e8a020", anger=16, shut=0.25, deep=-0.1)
    return {"fall": "stay"}


def elite_crown():
    """What a monster that thinks too much of itself wears."""
    crown((0, 0, 0), 0.20, 0.23, lit(GOLD, 0.25, "any"), 5)
    return {"fall": "stay"}


# -------------------------------------------------------------------- meadow

def slime():
    """A pudding that set crooked, with a seedling on it and one tooth."""
    skin = ("3f9a34", "5cbd45", "82d95a", "b4f083")
    lean = lambda z: (0.10 * math.sin(z * 2.6), 0.07 * z)
    turned(((0.0, 0.50), (0.06, 0.55), (0.17, 0.49), (0.34, 0.47), (0.52, 0.43), (0.66, 0.33),
            (0.75, 0.20), (0.79, 0.07)), skin, sides=12, lean=lean, rough=0.035, wavy=0.11)
    face = Face((0.05, 0.0, 0.36), (0.475, 0.475, 0.44), skin[1:3], 12)
    face.eye(-0.16, 0.10, 0.125, -1, "c8531c", skin[0], 24, 0.30)
    face.eye(0.17, 0.13, 0.155, 1, "c8531c", skin[0], 24, 0.30)
    face.smirk(0.02, -0.12, 0.16, 0.02, -0.11, 0.024)
    face.cry(0.02, -0.13, 0.11, 0.09)
    for x, y, z, r in ((0.40, -0.14, 0.44, 0.06), (0.33, -0.28, 0.15, 0.05), (-0.36, 0.0, 0.50, 0.05),
                       (0.36, 0.12, 0.62, 0.045), (0.10, 0.30, 0.66, 0.06)):
        lump((x, y, z), r, lit("d6ffa6", 0.3), 0, 1)
    with piece("sprout", (0.09, 0.05, 0.76), move="swing", axis="roll", amp=13, speed=1.3):
        snake([(0.09, 0.05, 0.74), (0.08, 0.05, 0.88), (0.10, 0.04, 0.98)], [0.035, 0.022],
              ("5d8a2c", "7aa83a"), 5)
        leaf((0.10, 0.04, 0.96), (0.44, -0.08, 1.07), 0.23, ("4c9a2a", "8fdc4a"), curl=0.07)
        leaf((0.10, 0.04, 0.96), (-0.24, -0.02, 1.13), 0.20, ("3f8a26", "7fcf42"), curl=0.07)
    return {"fall": "flat"}


def puffling():
    """A very cross chick, all fluff, with the eyebrows of somebody's uncle."""
    down = ("e58bb0", "f7a8c6", "ffc3da", "ffe0ec")
    fluff((0, 0.04, 0.50), (0.43, 0.42, 0.41), down, 40, 0.34, 0.24, 0.12,
          bare=lambda w: w.y < -0.62 and -0.5 < w.z < 0.6)
    lump((0, -0.10, 0.36), (0.31, 0.32, 0.25), ("ffe6ef", "fff6fa"), 0.03)
    face = Face((0, 0.0, 0.52), (0.41, 0.42, 0.40), down[1:3], 14)
    for s in (-1, 1):
        face.eye(s * 0.165, 0.07, 0.135, s, "3a7bd0", down[0], 20, 0.26)
        face.brow(s * 0.19, 0.25, 0.15, s, "b8446f", 0.042, 0.5, 0.05)
    for faces, gape in ((("calm", "blink"), 0.03), (("hurt", "dead"), 0.13)):
        with only(*faces):
            spike(face.p(0, -0.06, -0.03), face.p(0, -0.08 + gape * 0.3, 0.22), 0.085,
                  ("f39a1f", "ffbe3d"), 5)
            spike(face.p(0, -0.11, -0.03), face.p(0, -0.14 - gape, 0.14), 0.065,
                  ("d97a12", "f39a1f"), 5)
    for k, (x, y) in enumerate(((0, 0.0), (-0.09, 0.05), (0.09, 0.05))):
        spike((x * 0.6, 0.02, 0.86), (x * 1.7, 0.12 + y, 1.13 - abs(x)), 0.055,
              ("f7a8c6", "d9487d"), 5, (0, -0.07, 0.02))
    for s in (-1, 1):
        with piece("wing_%s" % ("far" if s < 0 else "near"), (s * 0.38, 0.02, 0.56), move="flap",
                   axis="roll", amp=s * 26, speed=1.0):
            for k in range(3):
                leaf((s * 0.36, 0.0 + k * 0.05, 0.58), (s * (0.68 - k * 0.07), 0.12 + k * 0.10,
                                                      0.40 - k * 0.05), 0.20, down[:3], (s, 0, 0.7))
        with piece("foot_%s" % ("far" if s < 0 else "near"), (s * 0.15, 0, 0.14), parent="",
                   move="step", amp=0.07, phase=0.5 if s < 0 else 0.0):
            rod((s * 0.15, 0, 0.18), (s * 0.15, -0.02, 0.03), 0.032, "f39a1f")
            for k in (-1, 0, 1):
                spike((s * 0.15, -0.0, 0.03), (s * 0.15 + k * 0.09, -0.20, 0.02), 0.032, "f39a1f")


def thornback():
    """Half hedgehog, half bramble; it has not slept well."""
    fur, belly, thorn = ("7a4f2c", "966438", "b07a45"), ("d9b58a", "eed2ab"), ("4d2f1e", "84502c", "e3b777")
    lump((0, 0.12, 0.34), (0.40, 0.52, 0.30), fur, 0.05, 3)
    for row in range(5):
        for k in range(7 if row % 2 else 6):
            a = (k - (3 if row % 2 else 2.5)) * 0.44
            y = -0.22 + row * 0.19
            way = Vector((math.sin(a), 0.42 + row * 0.12, math.cos(a))).normalized()
            fall = math.sqrt(max(1 - ((y - 0.12) / 0.56) ** 2, 0.1))
            at = Vector((math.sin(a) * 0.38 * fall, y, 0.34 + math.cos(a) * 0.28 * fall))
            spike(at, at + way * rng().uniform(0.27, 0.36), 0.062, thorn, 4)
    with piece("head", (0, -0.24, 0.36), move="swing", axis="nod", amp=5, speed=1.1):
        head = (0, -0.36, 0.40)
        lump(head, (0.29, 0.27, 0.25), fur[1:] + ("c99058",), 0.04)
        snake([(0, -0.50, 0.36), (0, -0.64, 0.33), (0, -0.74, 0.36)], [0.16, 0.11, 0.07],
              belly, 7, 2)
        lump((0, -0.77, 0.38), 0.075, (INK, "4a3a52"), 0.03, 1)
        face = Face(head, (0.29, 0.27, 0.25), fur[1:], 22)
        for s in (-1, 1):
            face.eye(s * 0.135, 0.03, 0.095, s, "d8401e", fur[0], 30, 0.36, deep=0.15)
            lump((s * 0.24, -0.28, 0.57), (0.085, 0.05, 0.10), fur[1:], 0.03, 1)
            lump((s * 0.245, -0.315, 0.57), (0.05, 0.03, 0.065), "e89a86", 0.03, 1)
            with only("calm", "blink"):
                spike((s * 0.075, -0.66, 0.30), (s * 0.08, -0.69, 0.40), 0.028, TOOTH)
        with only("hurt", "dead"):
            lump((0, -0.64, 0.25), (0.07, 0.09, 0.035), ("d9536b",), 0.02, 1)
    for name, x, y, phase in (("a", -0.27, -0.16, 0.0), ("b", 0.27, -0.16, 0.5),
                              ("b", -0.29, 0.38, 0.5), ("a", 0.29, 0.38, 0.0)):
        foot("foot_" + name, x, y, 0.105, belly, phase)
    return {"fall": "flip"}


def king_slime():
    """He ate the last king. The crown is the only part that did not agree with him."""
    skin = ("2c7d2b", "46a33a", "66c646", "a3ea6d")
    lean = lambda z: (0.09 * math.sin(z * 2.4), 0.05 * z)
    turned(((0.0, 0.92), (0.09, 1.0), (0.24, 0.89), (0.46, 0.84), (0.60, 0.74), (0.70, 0.72),
            (0.90, 0.66), (1.08, 0.53), (1.20, 0.36), (1.25, 0.14)), skin, sides=14, lean=lean,
           rough=0.035, wavy=0.10)
    for k in range(7):
        a = -2.9 + k * 0.88
        lump((0.06 + math.cos(a) * 0.78, math.sin(a) * 0.78, 0.56 - 0.05 * (k % 2)), 0.115,
             skin[1:], 0.05, 1)
    face = Face((0.05, 0, 0.72), (0.76, 0.76, 0.62), skin[1:3], 8)
    face.eye(-0.27, 0.15, 0.185, -1, "e0a011", skin[0], 26, 0.34)
    face.eye(0.28, 0.19, 0.23, 1, "e0a011", skin[0], 26, 0.34)
    face.grin(0.0, -0.17, 0.42, 0.18, 5, lean=0.03)
    face.cry(0.0, -0.20, 0.24, 0.16, 2)
    face.bellow(0.0, -0.20, 0.40, 0.28, 5)
    # What he has eaten shows through.
    for at, turn in (((0.70, -0.30, 0.34), 30), ((-0.60, -0.44, 0.30), -20)):
        lump(at, (0.09, 0.05, 0.11), ("f2ead6", "fffaf0"), 0.03, 1, rot(0, turn, 0))
    for x, y, z, r in ((0.62, 0.20, 0.82, 0.09), (0.45, 0.45, 0.90, 0.07), (-0.55, 0.1, 0.92, 0.08),
                       (0.78, -0.08, 0.60, 0.07), (0.30, -0.62, 0.98, 0.06)):
        lump((x, y, z), r, lit("ccff9a", 0.3), 0, 1)
    with piece("crown", (0.10, 0.06, 1.18), move="swing", axis="roll", amp=4, speed=0.9, strike=10):
        crown((0.13, 0.05, 1.15), 0.40, 0.42, points=6, turn=rot(4, 13, 10))
        lump((0.13, 0.05, 1.20), (0.36, 0.36, 0.16), ("a32342", "c83556"), 0.03)
    for s, name in ((-1, "far"), (1, "near")):
        with piece("arm_" + name, (s * 0.66, -0.16, 0.62), move="swing", axis="nod", amp=s * 9,
                   speed=0.8, phase=0.3 * s, strike=70):
            snake([(s * 0.62, -0.10, 0.62), (s * 0.98, -0.30, 0.60), (s * 1.05, -0.66, 0.86)],
                  [0.21, 0.14, 0.12], skin, 7, 3)
            lump((s * 1.05, -0.69, 0.90), 0.165, skin[1:], 0.05, 1)
            if s > 0:
                # His sceptre is a soup ladle.
                rod((1.02, -0.56, 0.48), (1.10, -0.86, 1.46), 0.036, metal())
                lump((1.12, -0.94, 1.55), (0.17, 0.17, 0.11), metal(), 0.02, 2)
                cap((1.12, -0.94, 1.57), 0.14, (0, 0, 1), 80, lit("a3ea6d", 0.4), (1, 1, 0.5))
    return {"fall": "flat"}


def old_stump():
    """Somebody left an axe in him, a hundred years ago. He remembers who."""
    core = ("c99a63", "e3bb82")
    turned(((0.22, 0.62), (0.34, 0.52), (0.60, 0.47), (0.90, 0.49), (1.18, 0.55), (1.26, 0.53)),
           Paint(BARK), sides=13, rough=0.07)
    for r, z, colour in ((0.49, 1.265, core[1]), (0.35, 1.28, core[0]), (0.23, 1.295, core[1]),
                         (0.11, 1.31, core[0])):
        turned(((z - 0.02, r), (z, r * 0.97)), colour, sides=13, rough=0.03)
    for k in range(13):
        a = k * math.tau / 13 + 0.2
        if math.sin(a) < -0.75:
            continue
        rod((math.cos(a) * 0.56, math.sin(a) * 0.56, 0.30),
            (math.cos(a) * 0.55, math.sin(a) * 0.55, 1.24), 0.05, BARK, 0.06, 4)
    face = Face((0, 0, 0.76), (0.50, 0.50, 0.62), BARK[1:3], 4)
    for s in (-1, 1):
        face.oval(s * 0.21, 0.17, 0.165, 0.16, "2a1714", 0.025)
        face.eye(s * 0.21, 0.16, 0.135, s, "ff8c1a", BARK[2], 26, 0.30, white="ffe566", glow=0.9,
                 deep=0.2, pupil=0.45)
        face.brow(s * 0.23, 0.36, 0.21, s, LEAVES, 0.07, 0.40, 0.05)
    snake([face.p(0, 0.08, 0.0), face.p(0.03, 0.02, 0.20), face.p(0.05, 0.0, 0.40)],
          [0.10, 0.06, 0.05], BARK[1:], 6, 2)
    leaf(face.p(0.05, 0.0, 0.36), face.p(0.12, 0.16, 0.52), 0.13, LEAVES[1:], (0, -1, 0.4))
    face.grin(0, -0.20, 0.30, 0.15, 4, "2a1714")
    face.cry(0, -0.22, 0.17, 0.15, 2, "2a1714")
    face.bellow(0, -0.22, 0.29, 0.25, 4, "2a1714")
    for x, z in ((-0.20, -0.34), (0.0, -0.42), (0.20, -0.34)):
        leaf(face.p(x, z, 0.02), face.p(x * 1.1, z - 0.26, 0.10), 0.19, LEAVES[:3], (0, -1, 0.2))
    # The axe, and mushrooms where the rain sits.
    rod((-0.10, 0.12, 1.36), (0.34, 0.50, 1.92), 0.038, ("8a5a2e", "b07a45"), 0.045)
    slab(((-0.10, 1.22), (0.06, 1.30), (0.08, 1.50), (-0.06, 1.56), (-0.26, 1.50), (-0.34, 1.34),
          (-0.24, 1.22)), metal(STEEL), (0.0, 0.10, 0.0), rot(0, 0, 40), 0.06)
    for x, y, z, r in ((0.50, 0.10, 0.96, 0.15), (0.53, -0.04, 0.80, 0.11), (-0.49, 0.10, 0.90, 0.13)):
        lump((x, y, z), (r, r, r * 0.45), ("d96a3a", "f08a4c", "ffb06e"), 0.05, 1)
    for s, name in ((-1, "far"), (1, "near")):
        with piece("arm_" + name, (s * 0.50, 0, 0.92), move="swing", axis="nod", amp=s * 7,
                   speed=0.7, strike=75):
            snake([(s * 0.46, 0, 0.92), (s * 0.80, -0.06, 0.98), (s * 0.96, -0.34, 0.74),
                   (s * 1.0, -0.60, 0.62)], [0.14, 0.11, 0.10, 0.14], BARK, 6, 2)
            for k in range(4):
                spike((s * 1.0 + (k - 1.5) * 0.07, -0.62, 0.62),
                      (s * 1.0 + (k - 1.5) * 0.14, -0.88, 0.50 + 0.05 * (k % 2)), 0.05, BARK[:3], 4)
            rod((s * 0.82, -0.05, 0.98), (s * 0.94, 0.06, 1.26), 0.045, BARK, 0.015, 5)
            leaf((s * 0.93, 0.05, 1.22), (s * 1.12, -0.04, 1.40), 0.18, LEAVES, (0, -0.6, 1))
            leaf((s * 0.93, 0.05, 1.22), (s * 0.78, 0.02, 1.44), 0.16, LEAVES, (0, -0.6, 1))
    with piece("twig", (-0.30, 0.22, 1.24), move="swing", axis="roll", amp=5, speed=1.1):
        rod((-0.30, 0.22, 1.20), (-0.42, 0.20, 1.60), 0.06, BARK, 0.03, 5)
        rod((-0.38, 0.21, 1.46), (-0.62, 0.16, 1.66), 0.035, BARK, 0.012, 5)
        for a, b in (((-0.42, 0.20, 1.58), (-0.28, 0.1, 1.80)), ((-0.42, 0.20, 1.58), (-0.54, 0.16, 1.84)),
                     ((-0.60, 0.16, 1.64), (-0.82, 0.10, 1.70))):
            leaf(a, b, 0.18, LEAVES[1:], (0, -0.7, 1))
    for k, (x, y, phase) in enumerate(((-0.34, -0.30, 0.0), (0.36, -0.28, 0.5), (0.40, 0.30, 0.0),
                                       (-0.40, 0.30, 0.5))):
        with piece("root_%d" % (k % 2), (0, 0, 0.30), parent="", move="step", amp=0.07,
                   phase=phase):
            snake([(x * 0.8, y * 0.8, 0.36), (x * 1.5, y * 1.5, 0.20), (x * 2.1, y * 2.0, 0.03)],
                  [0.21, 0.13, 0.03], BARK, 6, 2)
            spike((x * 1.4, y * 1.5, 0.18), (x * 1.3, y * 2.5, 0.02), 0.08, BARK[:3], 5)


# -------------------------------------------------------------------- forest

def shroomer():
    """It took years to grow that hat, and it has gone over one eye."""
    stem, cap_red, spot = ("d9c39a", "efdcb6", "fff2d6"), ("a3201f", "cf332b", "ec5340"), ("ffe9c4", "fffaf0")
    turned(((0.06, 0.26), (0.18, 0.33), (0.40, 0.34), (0.62, 0.29), (0.78, 0.24)), stem, sides=10)
    for k in range(9):
        a = k * math.tau / 9
        leaf((math.cos(a) * 0.20, math.sin(a) * 0.20, 0.84), (math.cos(a) * 0.36, math.sin(a) * 0.36, 0.74),
             0.20, ("e0c79b", "f5e3bf"), (math.cos(a), math.sin(a), 1))
    face = Face((0, 0, 0.42), (0.34, 0.34, 0.40), stem[:2], 10)
    for s in (-1, 1):
        face.eye(s * 0.145, 0.07, 0.13, s, "8a2be2", stem[0], 14, 0.34)
    face.smirk(0, -0.11, 0.10, -0.01, 0.0, 0.022, glad=-1.2)
    face.cry(0, -0.12, 0.075, 0.065)
    with piece("cap", (0, 0.02, 0.80), move="swing", axis="roll", amp=7, speed=0.9), \
            moved((0, 0.07, 0.20), rot(-17), (0, 0, 0.6)):
        tip = [(0, 0, 0.60), (0, 0.02, 0.80), (0.06, 0.06, 0.98), (0.20, 0.10, 1.12), (0.36, 0.06, 1.14),
               (0.47, 0.0, 1.04)]
        turned(((0.56, 0.50), (0.60, 0.56), (0.68, 0.52), (0.80, 0.39), (0.94, 0.27)), cap_red,
               sides=12, lean=lambda z: (max(z - 0.75, 0) * 0.25, 0.03), rough=0.05, wavy=0.05)
        snake(tip[2:], [0.26, 0.17, 0.10, 0.05], cap_red, 8, 2)
        lump((0.49, -0.01, 0.99), 0.075, spot, 0.03, 1)
        dome = Face((0, 0.02, 0.56), (0.55, 0.55, 0.44), spot, 22)
        for u, v, r in ((-0.22, 0.02, 0.095), (0.12, 0.10, 0.12), (0.46, 0.0, 0.10), (0.80, 0.08, 0.11),
                        (-0.62, 0.06, 0.09), (1.25, 0.04, 0.10), (1.75, 0.06, 0.11)):
            dome.oval(u, v, r, r * 0.8, spot, 0.02, 8, 1)
    for s, name in ((-1, "far"), (1, "near")):
        with piece("arm_" + name, (s * 0.28, -0.02, 0.42), move="swing", axis="nod", amp=s * 14,
                   speed=1.0):
            snake([(s * 0.26, 0, 0.42), (s * 0.42, -0.06, 0.32), (s * 0.43, -0.20, 0.24)],
                  [0.06, 0.05, 0.075], stem, 6, 2)
        with piece("foot_" + name, (s * 0.14, 0, 0.12), parent="", move="step", amp=0.06,
                   phase=0.25 + s * 0.25):
            lump((s * 0.15, -0.06, 0.07), (0.12, 0.17, 0.08), ("b99a68", "d9c39a"), 0.04, 1)


def leaf_imp():
    """Acorn on his head, catapult in his hand, nothing in his head."""
    skin, nut = ("4b8a2e", "63a83c", "86c952"), ("7a4a22", "9a6230", "b97b40")
    turned(((0.20, 0.13), (0.30, 0.18), (0.44, 0.16), (0.54, 0.11)), skin, sides=8)
    for k in range(8):
        a = k * math.tau / 8 + 0.2
        leaf((math.cos(a) * 0.14, math.sin(a) * 0.14, 0.38), (math.cos(a) * 0.30, math.sin(a) * 0.30, 0.16),
             0.17, ("d97a1e", "f0a030", "c25a18"), (math.cos(a), math.sin(a), 0.6))
    with piece("head", (0, 0, 0.54), move="swing", axis="roll", amp=5, speed=1.3):
        head = (0, -0.03, 0.74)
        lump(head, (0.31, 0.29, 0.25), skin, 0.04)
        face = Face(head, (0.31, 0.29, 0.25), skin[:2], 10)
        for s in (-1, 1):
            face.eye(s * 0.135, 0.045, 0.115, s, "b5310f", skin[0], 26, 0.30, white="fff3a0")
        spike(face.p(0, -0.01, -0.02), face.p(0, -0.05, 0.15), 0.05, skin[1:], 5)
        face.grin(0, -0.115, 0.17, 0.065, 5, up=False)
        face.cry(0, -0.13, 0.08, 0.06)
        # An acorn's cup, the stalk and all.
        turned(((0.84, 0.30), (0.88, 0.34), (0.98, 0.29), (1.06, 0.16), (1.08, 0.05)), nut, (0, 0.02, 0),
               10, rough=0.06)
        snake([(0, 0.02, 1.06), (0.02, 0.04, 1.15), (0.08, 0.04, 1.21)], [0.035, 0.03], BARK, 5)
        for s in (-1, 1):
            leaf((s * 0.25, 0.0, 0.74), (s * 0.66, 0.08, 0.92), 0.25, LEAVES, (0, -1, 0.5), 0.05)
    for s, name in ((-1, "far"), (1, "near")):
        with piece("arm_" + name, (s * 0.15, 0, 0.48), move="swing", axis="nod", amp=s * 12, speed=1.2):
            snake([(s * 0.14, 0, 0.48), (s * 0.30, -0.08, 0.38), (s * 0.30, -0.28, 0.46)],
                  [0.05, 0.045, 0.05], skin, 6, 2)
            lump((s * 0.30, -0.30, 0.47), 0.065, skin[1:], 0.03, 1)
            if s > 0:
                rod((0.30, -0.31, 0.36), (0.30, -0.32, 0.60), 0.033, BARK)
                for k in (-1, 1):
                    rod((0.30, -0.32, 0.59), (0.30 + k * 0.11, -0.33, 0.76), 0.027, BARK, 0.022)
                snake([(0.19, -0.33, 0.74), (0.30, -0.20, 0.70), (0.41, -0.33, 0.74)], [0.013], "e8d9b0", 4)
                lump((0.30, -0.20, 0.70), 0.055, ("c83556", "ee5a6e"), 0.05, 1)
        with piece("foot_" + name, (s * 0.09, 0, 0.20), parent="", move="step", amp=0.07,
                   phase=0.25 + s * 0.25):
            rod((s * 0.09, 0.0, 0.24), (s * 0.11, 0, 0.06), 0.05, skin)
            lump((s * 0.11, -0.07, 0.05), (0.07, 0.14, 0.05), skin[:2], 0.03, 1)


def web_weaver():
    """She has knitted herself a home to carry about, and it is nearly the right size."""
    skin, wool = ("4c3272", "64448f", "8461b5"), ("c2417a", "e0609a", "f58bbb")
    with piece("wool", (0, 0.10, 0.44), move="swing", axis="nod", amp=5, speed=1.2):
        ball = (0, 0.36, 0.60)
        lump(ball, (0.43, 0.42, 0.40), wool, 0.03)
        for k, (x, y, z) in enumerate(((0, 0, 0), (70, 20, 10), (-60, 10, 40), (30, 0, 80), (95, 0, 60))):
            hoop(ball, 0.415, 0.036, Paint(("a12c62", "f58bbb", "ffb3d4")[k % 3]), rot(x, y, z), 12, around=4)
        snake([(0.30, 0.50, 0.30), (0.46, 0.62, 0.06), (0.36, 0.84, 0.03), (0.60, 0.96, 0.03)], [0.026],
              wool[1], 5, 2)
    head = (0, -0.16, 0.42)
    lump(head, (0.30, 0.28, 0.26), skin, 0.04)
    face = Face(head, (0.30, 0.28, 0.26), skin[:2], 18)
    for s in (-1, 1):
        face.eye(s * 0.125, 0.02, 0.115, s, "d9487d", skin[0], 18, 0.26)
        for u, v, r in ((0.24, 0.12, 0.048), (0.10, 0.165, 0.042)):
            at = face.p(s * u, v, 0.0)
            lump(at, r, lit("fff3a0", 0.6), 0, 1)
            lump(at + Vector((0, -r * 0.7, r * 0.2)), r * 0.5, INK, 0, 0)
        with only("calm", "blink"):
            spike(face.p(s * 0.05, -0.12, 0.0), face.p(s * 0.045, -0.23, 0.05), 0.035, TOOTH)
    face.cry(0, -0.13, 0.08, 0.06, 2)
    joint = ("3a2458", "4c3272", "64448f")
    for s, name in ((-1, "far"), (1, "near")):
        for k, (y, out, back) in enumerate(((-0.12, 0.62, -0.30), (0.02, 0.70, 0.04), (0.14, 0.62, 0.40))):
            with piece("leg_%s" % "ab"[(k + (s > 0)) % 2], (0, 0.02, 0.0), parent="", move="step", amp=0.05,
                       speed=1.6, phase=0.5 * ((k + (s > 0)) % 2)):
                snake([(s * 0.20, y, 0.40), (s * 0.46, y + back * 0.4, 0.76), (s * out, y + back, 0.36),
                       (s * (out + 0.10), y + back * 1.3, 0.0)], [0.06, 0.05, 0.04, 0.012], joint, 5, 2,
                      bands=(0, 1, 2, 1))
        with piece("needles", (0, -0.34, 0.34), move="swing", axis="roll", amp=9, speed=3.0):
            snake([(s * 0.16, -0.30, 0.34), (s * 0.34, -0.46, 0.46), (s * 0.20, -0.62, 0.40)],
                  [0.05, 0.04, 0.035], joint, 5, 2)
            rod((s * 0.34, -0.58, 0.24), (s * -0.10, -0.70, 0.72), 0.02, metal(STEEL), 0.008, 5)
            lump((s * 0.35, -0.575, 0.22), 0.045, ("ffd24a",), 0.02, 1)
    return {"fall": "flip"}


def elder_shroom():
    """Older than the forest, and has been sitting on it ever since."""
    stem, red, spot = ("c9ae83", "e3cca0", "f7e6c4"), ("7d1840", "a82a54", "cf4572", "ea7096"), ("ffe3c2", "fff8ea")
    turned(((0.0, 0.50), (0.12, 0.56), (0.40, 0.54), (0.80, 0.46), (1.16, 0.38)), stem, sides=12, rough=0.05)
    face = Face((0, 0, 0.70), (0.50, 0.50, 0.56), stem[:2], 8)
    for s in (-1, 1):
        face.eye(s * 0.20, 0.13, 0.16, s, "c2185b", stem[0], 20, 0.38, white="fff6d0")
        face.brow(s * 0.22, 0.33, 0.22, s, ("f2ead6", "ffffff"), 0.065, 0.35, 0.07)
    lump(face.p(0, 0.0, 0.06), (0.11, 0.13, 0.10), ("d99a86", "efb8a0"), 0.04, 1)
    with only("roar"):
        face.bellow(0, -0.20, 0.23, 0.17, 4)
    face.cry(0, -0.18, 0.13, 0.10)
    with piece("beard", (0, -0.46, 0.52), move="swing", axis="nod", amp=4, speed=0.9):
        for k in range(9):
            s = (k - 4) / 4.0
            deep = 0.52 * (1 - 0.35 * abs(s))
            spike(face.p(s * 0.36, -0.14 + 0.08 * s * s, 0.0),
                  face.p(s * 0.28, -0.14 - deep * 0.92, 0.16), 0.11, ("d9d2bd", "f2ead6", "ffffff"), 5)
        for s in (-1, 1):
            snake([face.p(s * 0.02, -0.07, 0.06), face.p(s * 0.16, -0.10, 0.10), face.p(s * 0.34, -0.04, 0.12)],
                  [0.055, 0.06, 0.008], ("f2ead6", "ffffff"), 5, 2)
    with piece("cap", (0, 0, 0.92), move="swing", axis="roll", amp=3, speed=0.8, strike=14), \
            moved((0, 0.10, 0.30), rot(-17), (0, 0, 0.9)):
        turned(((0.86, 0.92), (0.92, 1.02), (1.02, 0.98), (1.18, 0.78), (1.34, 0.52), (1.46, 0.24), (1.49, 0.05)),
               red, sides=15, rough=0.04, wavy=0.05)
        turned(((0.84, 0.36), (0.87, 0.93)), ("e8c9a0", "d9b58a"), sides=15)
        dome = Face((0, 0, 0.88), (0.98, 0.98, 0.60), spot, 24)
        for u, v, r in ((-0.55, 0.0, 0.13), (0.0, 0.10, 0.17), (0.55, -0.02, 0.14), (1.05, 0.08, 0.16),
                        (1.65, 0.0, 0.14), (2.3, 0.08, 0.16), (-1.1, 0.08, 0.14), (3.0, 0.02, 0.15)):
            dome.oval(u, v, r, r * 0.8, spot, 0.03, 9, 1)
        # A crown of young ones.
        for k in range(7):
            a = k * math.tau / 7 - math.pi / 2
            x, y = math.cos(a) * 0.36, math.sin(a) * 0.36
            tall = 0.30 if k % 2 == 0 else 0.20
            rod((x, y, 1.34), (x * 1.18, y * 1.18, 1.42 + tall), 0.045, stem)
            lump((x * 1.2, y * 1.2, 1.44 + tall), (0.125, 0.125, 0.09), lit(("ffb02e", "ffd76a"), 0.35), 0.05, 1)
    for s, name in ((-1, "far"), (1, "near")):
        with piece("arm_" + name, (s * 0.46, -0.05, 0.66), move="swing", axis="nod", amp=s * 6, speed=0.8,
                   strike=60):
            snake([(s * 0.42, 0, 0.66), (s * 0.74, -0.16, 0.54), (s * 0.74, -0.50, 0.62)],
                  [0.13, 0.10, 0.10], stem, 7, 2)
            lump((s * 0.74, -0.55, 0.64), 0.135, stem[1:], 0.04, 1)
            if s > 0:
                snake([(0.76, -0.52, 0.02), (0.70, -0.58, 0.50), (0.78, -0.60, 1.0), (0.74, -0.62, 1.42)],
                      [0.05, 0.045, 0.06, 0.05], BARK, 6, 2)
                snake([(0.74, -0.62, 1.40), (0.92, -0.62, 1.58), (0.80, -0.62, 1.78), (0.62, -0.62, 1.66)],
                      [0.055, 0.045, 0.02], BARK, 6, 2)
                lump((0.77, -0.62, 1.60), 0.11, lit(("8affc1", "d0ffe6"), 0.9), 0.02, 1)
    for s in (-1, 1):
        foot("foot_" + ("far" if s < 0 else "near"), s * 0.28, -0.30, 0.17, stem[:2], 0.25 + 0.25 * s, 0)


def briar_queen():
    """Every rose in the wood is hers. Pick one, and see."""
    skin, rose = ("8fae5a", "aac96f", "c8e08c"), ("a11d4f", "cf3468", "ee5a88", "ff93b3")
    vine, thorn = ("2f5f2a", "437f36", "5c9e45"), ("f4e3c0", "fff8e6")
    # A skirt of petals over a skirt of leaves.
    turned(((0.04, 0.62), (0.14, 0.64), (0.40, 0.42), (0.72, 0.22), (0.92, 0.20)), vine, sides=12)
    for tier, (count, z, r, drop, paint) in enumerate(((10, 0.46, 0.40, 0.42, LEAVES), (9, 0.64, 0.28, 0.36, rose),
                                                      (8, 0.80, 0.20, 0.30, rose[1:]))):
        for k in range(count):
            a = (k + tier * 0.5) * math.tau / count
            c, s = math.cos(a), math.sin(a)
            leaf((c * r * 0.5, s * r * 0.5, z + 0.12), (c * (r + 0.36), s * (r + 0.36), z - drop * 0.72), 0.36, paint,
                 (c, s, 0.9), 0.08)
    turned(((0.80, 0.16), (0.94, 0.19), (1.08, 0.17), (1.16, 0.08)), skin, sides=8)
    with piece("head", (0, 0, 1.12), move="swing", axis="roll", amp=4, speed=0.9, strike=12), \
            moved(turn=rot(-6), about=(0, 0, 1.12), grow=1.28):
        # The rose she is the middle of.
        for ring, (count, r, size, tip) in enumerate(((9, 0.30, 0.50, 0.10), (8, 0.24, 0.42, 0.26), (6, 0.16, 0.34, 0.36))):
            for k in range(count):
                a = (k + ring * 0.5) * math.tau / count
                c, s = math.cos(a), math.sin(a)
                leaf((c * r * 0.4, 0.14 - ring * 0.02, 1.40 + s * r * 0.4),
                     (c * (r + size * 0.5), 0.20 - tip * 0.5, 1.40 + s * (r + size * 0.5)), size * 0.95,
                     rose[:3] if ring == 0 else rose[1:], (-c * 0.3, -1, 0.3 - s * 0.3), 0.06)
        head = (0, -0.05, 1.38)
        lump(head, (0.29, 0.27, 0.29), skin, 0.03)
        face = Face(head, (0.29, 0.27, 0.29), ("3f7a2c", "57993a"), 8)
        for s in (-1, 1):
            face.eye(s * 0.125, 0.03, 0.105, s, "cf3468", ("d9487d", "ee5a88"), 24, 0.32, tall=1.25)
            face.brow(s * 0.14, 0.17, 0.11, s, vine[0], 0.024, 0.6, 0.02)
        with only("calm", "blink"):
            face.oval(0, -0.135, 0.075, 0.032, ("a11d4f", "cf3468"), 0.02, 8, 1)
        face.cry(0, -0.14, 0.07, 0.065)
        face.bellow(0, -0.13, 0.13, 0.115, 4)
        # A crown of thorns, gilded.
        hoop((0, 0.0, 1.60), 0.25, 0.04, metal(), rot(10), 12)
        for k in range(9):
            a = k * math.tau / 9 - math.pi / 2
            tall = 0.34 if k % 3 == 0 else 0.22
            spike((math.cos(a) * 0.25, math.sin(a) * 0.25, 1.60), (math.cos(a) * 0.36, math.sin(a) * 0.34, 1.62 + tall),
                  0.05, metal(), 4)
        lump((0, -0.27, 1.64), 0.07, lit("ff4d8d", 0.6), 0, 0)
    for s, name in ((-1, "far"), (1, "near")):
        with piece("arm_" + name, (s * 0.18, 0, 1.06), move="swing", axis="nod", amp=s * 8, speed=0.9, strike=60):
            path = [(s * 0.16, 0, 1.06), (s * 0.46, -0.04, 0.96), (s * 0.58, -0.32, 1.08), (s * 0.74, -0.56, 0.92),
                    (s * 0.66, -0.86, 0.62), (s * 0.84, -1.06, 0.50)]
            snake(path, [0.065, 0.06, 0.055, 0.05, 0.04, 0.012], vine, 6, 3)
            for k, p in enumerate(curve(path, 3)[3:-1:2]):
                way = Vector((s * (1 if k % 2 else -0.6), -0.2, 1.0 if k % 2 else 0.6)).normalized()
                spike(p, p + way * 0.13, 0.034, thorn, 4)
            for k in range(5):
                a = k * math.tau / 5
                leaf((s * 0.58, -0.33, 1.10), (s * 0.58 + math.cos(a) * 0.15, -0.33 + math.sin(a) * 0.15, 1.18), 0.14,
                     rose[1:], (0, 0, 1))
    for s in (-1, 1):
        with piece("vine_%s" % ("far" if s < 0 else "near"), (s * 0.42, 0.1, 0.10), parent="", move="swing",
                   axis="turn", amp=s * 8, speed=0.6):
            path = [(s * 0.40, 0.10, 0.06), (s * 0.82, 0.22, 0.10), (s * 1.02, -0.08, 0.20), (s * 1.18, -0.16, 0.44)]
            snake(path, [0.08, 0.06, 0.045, 0.01], vine, 6, 2)
            for p in curve(path, 2)[1:-1]:
                spike(p, p + Vector((s * 0.05, -0.03, 0.13)), 0.034, thorn, 4)


# -------------------------------------------------------------------- cliffs

def pebbler():
    """Three stones that fell on top of each other and took it personally."""
    moss = ("5f8a35", "7fae48")
    lump((0, 0.02, 0.28), (0.40, 0.36, 0.22), STONE, 0.10, 2)
    lump((0, -0.02, 0.60), (0.35, 0.32, 0.26), STONE[1:] + ("d6ccbc",), 0.07, 2)
    face = Face((0, -0.02, 0.60), (0.35, 0.32, 0.26), STONE[:2], 12)
    for s in (-1, 1):
        face.eye(s * 0.145, 0.015, 0.115, s, "ff7a1a", STONE[0], 24, 0.34, white="ffe08a", glow=0.8)
    face.grin(0, -0.13, 0.15, 0.06, 3, "3a2a2a", up=False)
    face.cry(0, -0.14, 0.09, 0.06, 0, "3a2a2a")
    for x, y, z, r in ((0.26, -0.18, 0.36, 0.10), (-0.22, 0.16, 0.80, 0.12), (0.10, 0.24, 0.76, 0.13)):
        lump((x, y, z), (r * 1.3, r * 1.2, r * 0.5), moss, 0.1, 1)
    with piece("hat", (0.02, 0.02, 0.84), move="hop", axis="roll", amp=0.06, speed=1.4):
        lump((0.04, 0.02, 0.93), (0.22, 0.20, 0.13), STONE[1:], 0.10, 1)
        lump((0.02, 0.03, 1.07), (0.12, 0.11, 0.08), ("a3604a", "c77f5c"), 0.10, 1)
    for s, name in ((-1, "far"), (1, "near")):
        with piece("fist_" + name, (s * 0.40, -0.04, 0.52), move="bob", axis="nod", amp=0.045, speed=1.1,
                   phase=0.25 + s * 0.25):
            lump((s * 0.54, -0.16, 0.42), (0.16, 0.18, 0.15), STONE, 0.12, 1)
            lump((s * 0.55, -0.30, 0.40), (0.11, 0.07, 0.09), STONE[:2], 0.12, 1)
        with piece("foot_" + name, (s * 0.20, 0, 0.14), parent="", move="step", amp=0.07, phase=0.25 + s * 0.25):
            lump((s * 0.21, -0.06, 0.08), (0.15, 0.20, 0.10), STONE[:3], 0.12, 1)
    return {"fall": "back"}


def sand_viper():
    """Rattles before it strikes. It thinks that is good manners."""
    sand, mark, belly = ("b5802c", "d9a441", "f0c463"), "8a4a1e", ("f5dfa6", "fff1cc")
    # Its coils, banded.
    for z, r, thick in ((0.10, 0.40, 0.115), (0.27, 0.29, 0.10)):
        for k in range(8):
            hoop((0, 0.14, z), r, thick, Paint(mark if k % 4 == 0 else sand), rot(0, 4 * (1 if z < 0.2 else -1), z * 300), 16,
                 (k / 8, (k + 1) / 8 + 0.004), around=6)
    with piece("neck", (0, 0.08, 0.28), move="swing", axis="roll", amp=7, speed=1.1):
        path = [(0, 0.16, 0.22), (0.0, 0.26, 0.46), (0, 0.10, 0.70), (0, -0.06, 0.88)]
        snake(path, [0.13, 0.13, 0.12, 0.13], sand, 8, 3)
        for k, (y, z) in enumerate(((0.06, 0.50), (-0.02, 0.64), (-0.10, 0.76))):
            box((0, y, z), (0.16, 0.05, 0.09), Paint(belly), rot(-30))
        # The hood, with a mark on its back for those behind.
        slab(((0, 1.16), (0.24, 1.10), (0.42, 0.90), (0.38, 0.68), (0.18, 0.50), (0, 0.46), (-0.18, 0.50),
              (-0.38, 0.68), (-0.42, 0.90), (-0.24, 1.10)), sand, (0, 0.06, 0), rot(-6), 0.09, (0, 0.84))
        for s in (-1, 1):
            slab(((s * 0.17, 0.98), (s * 0.33, 0.88), (s * 0.30, 0.70), (s * 0.17, 0.62)), mark, (0, 0.0, 0), rot(-6), 0.03)
        with piece("head", (0, -0.02, 0.92), parent="neck", move="swing", axis="nod", amp=6, speed=1.4, phase=0.2):
            head = (0, -0.16, 1.0)
            lump(head, (0.23, 0.30, 0.17), sand, 0.03, 2)
            lump((0, -0.34, 0.95), (0.17, 0.17, 0.11), sand[1:], 0.03, 1)
            face = Face(head, (0.23, 0.30, 0.17), sand[:2], 26)
            for s in (-1, 1):
                face.eye(s * 0.145, 0.0, 0.092, s, "3f9a34", mark, 30, 0.34, white="f3ffb0", slit=0.35, pupil=0.75)
                spike((s * 0.09, 0.0, 1.12), (s * 0.15, 0.12, 1.27), 0.04, (mark, "c98f3a"), 5, (0, -0.02, 0.03))
                with only("calm", "blink"):
                    spike((s * 0.075, -0.46, 0.91), (s * 0.075, -0.47, 0.77), 0.026, TOOTH)
                with only("hurt", "dead"):
                    spike((s * 0.075, -0.46, 0.92), (s * 0.085, -0.50, 0.82), 0.026, TOOTH)
            with only("hurt", "dead"):
                lump((0, -0.38, 0.82), (0.12, 0.16, 0.05), ("4a1430", "d9536b"), 0.03, 1)
            with only("calm", "blink"):
                snake([(0, -0.46, 0.88), (0, -0.60, 0.86), (0, -0.70, 0.90)], [0.016], "e0304e", 4, 2)
                for s in (-1, 1):
                    spike((0, -0.69, 0.90), (s * 0.05, -0.78, 0.94), 0.014, "e0304e", 4)
    with piece("rattle", (0.34, 0.40, 0.16), move="shake", axis="roll", amp=14, speed=1.0):
        snake([(0.30, 0.38, 0.12), (0.46, 0.46, 0.24), (0.48, 0.44, 0.44)], [0.08, 0.06, 0.05], sand, 6, 2)
        for k in range(4):
            lump((0.48, 0.44, 0.48 + k * 0.075), (0.085 - k * 0.012, 0.085 - k * 0.012, 0.045), ("e8d0a0", "fff1cc")[k % 2], 0.02, 1)
    return {"fall": "side"}


def cliff_bat():
    """All ears. It has heard what you said."""
    fur, skin, inner = ("5c3546", "7a485c", "9c6075"), ("a34560", "c75d76", "e28496"), ("f2a0a8",)
    z = 0.82
    fluff((0, 0, z), (0.30, 0.28, 0.29), fur, 26, 0.26, 0.22, 0.15, bare=lambda w: w.y < -0.5)
    lump((0, -0.10, z - 0.10), (0.21, 0.20, 0.18), ("c99aa6", "e3bcc4"), 0.04, 1)
    face = Face((0, 0, z), (0.30, 0.29, 0.29), fur[:2], 14)
    for s in (-1, 1):
        face.eye(s * 0.125, 0.05, 0.12, s, "e8b020", fur[0], 22, 0.26)
        leaf((s * 0.14, 0.02, z + 0.16), (s * 0.34, 0.06, z + 0.66), 0.30, fur, (0, -1, 0.2), 0.0, 0.05)
        leaf((s * 0.155, -0.03, z + 0.22), (s * 0.31, 0.01, z + 0.56), 0.18, inner, (0, -1, 0.2), 0.0, 0.10)
        rod((s * 0.10, 0.02, z - 0.26), (s * 0.12, -0.04, z - 0.40), 0.03, skin[0])
        for k in (-1, 0, 1):
            spike((s * 0.12, -0.04, z - 0.39), (s * 0.12 + k * 0.05, -0.12, z - 0.45), 0.018, skin[0], 4)
        with piece("wing_%s" % ("far" if s < 0 else "near"), (s * 0.24, 0.04, z + 0.06), move="flap", axis="roll",
                   amp=s * 34, speed=2.2):
            wrist = (s * 0.62, z + 0.40)
            slab([(s * 0.22, z + 0.14), wrist, (s * 1.02, z + 0.10), (s * 0.86, z + 0.02), (s * 0.80, z - 0.22),
                  (s * 0.62, z - 0.08), (s * 0.48, z - 0.26), (s * 0.38, z - 0.08), (s * 0.22, z - 0.12)], skin,
                 (0, 0.06, 0), None, 0.035, (s * 0.52, z + 0.12))
            snake([(s * 0.22, 0.05, z + 0.12), (wrist[0], 0.05, wrist[1]), (s * 1.02, 0.06, z + 0.10)], [0.045, 0.035, 0.012], fur, 5, 1)
            for x, zz in ((0.80, -0.20), (0.48, -0.24)):
                rod((wrist[0], 0.03, wrist[1]), (s * x, 0.04, z + zz), 0.018, fur, 0.008, 4)
            spike((wrist[0], 0.03, wrist[1]), (wrist[0] + s * 0.04, -0.03, wrist[1] + 0.12), 0.03, TOOTH)
    lump(face.p(0, -0.04, 0.02), (0.055, 0.04, 0.04), ("a34560", "e28496"), 0.03, 1)
    face.smirk(0, -0.12, 0.10, 0.02, -0.09, 0.016)
    face.cry(0, -0.13, 0.075, 0.06, 2)


def boulder_golem():
    """There was a mountain. It got up."""
    grit, glow = ("5f5750", "7c7269", "988c80", "b8ab9b"), lit(("ff7a1a", "ffb03a", "ffe07a"), 1.0)
    lump((0, 0.06, 0.96), (0.72, 0.50, 0.44), grit, 0.09, 2)
    lump((0, 0.02, 0.56), (0.42, 0.36, 0.26), grit[:3], 0.10, 2)
    # The fire in his chest, and the cracks it makes.
    with piece("core", (0, -0.40, 0.86), move="pulse", amp=0.10, speed=1.2):
        lump((0, -0.43, 0.86), (0.19, 0.12, 0.19), glow, 0.08, 1)
    for a in range(6):
        t = a * math.tau / 6 + 0.4
        snake([(math.cos(t) * 0.20, -0.46, 0.86 + math.sin(t) * 0.17), (math.cos(t + 0.15) * 0.34, -0.44, 0.88 + math.sin(t + 0.15) * 0.27),
               (math.cos(t) * 0.44, -0.40, 0.90 + math.sin(t) * 0.36)], [0.035, 0.02, 0.0], glow, 4, 1)
    for x, y, z, r in ((-0.58, 0.10, 1.22, 0.30), (0.58, 0.10, 1.22, 0.32), (0.18, 0.38, 1.22, 0.28), (-0.24, 0.40, 1.16, 0.26)):
        rock((x, y, z), (r, r * 0.95, r * 0.8), grit, 0.13, 1)
    with piece("head", (0, -0.22, 1.28), move="swing", axis="nod", amp=4, speed=0.7, strike=15):
        head = (0, -0.36, 1.36)
        lump(head, (0.31, 0.28, 0.24), grit[1:], 0.06, 2)
        rock((0, -0.50, 1.22), (0.26, 0.18, 0.11), grit, 0.08, 1)
        face = Face(head, (0.31, 0.28, 0.24), grit[:2], 12)
        for s in (-1, 1):
            face.eye(s * 0.13, 0.02, 0.10, s, "ff5a0a", grit[0], 24, 0.36, white="ffd84a", glow=1.0, pupil=0.45)
        box(face.p(0, 0.10, 0.03), (0.52, 0.16, 0.10), Paint(grit[:3]), rot(-12), 0.08)
        for k, x in enumerate((-0.14, -0.05, 0.05, 0.14)):
            spike((x, -0.63, 1.26), (x, -0.65, 1.36 + 0.05 * (k in (0, 3))), 0.04, ("d6ccbc", "efe6d6"), 4)
        with only("roar", "hurt"):
            lump((0, -0.55, 1.20), (0.17, 0.12, 0.10), glow, 0.04, 1)
        # His crown grew there.
        for k in range(7):
            a = math.pi * (k / 6.0) + math.pi
            x, y = math.cos(a) * 0.27, math.sin(a) * 0.20 - 0.30
            crystal((x, y + 0.04, 1.50), (x * 1.45, y + 0.0, 1.74 + 0.16 * math.sin(math.pi * k / 6.0)), 0.065, lit(("ff9a3a", "ffc24d", "ffe08a"), 0.35, "any"))
    # A pine has taken root on his shoulder.
    with piece("pine", (0.62, 0.14, 1.42), move="swing", axis="roll", amp=4, speed=0.9):
        rod((0.62, 0.14, 1.40), (0.64, 0.14, 1.56), 0.035, BARK)
        for k in range(3):
            turned(((0, 0.19 - k * 0.045), (0.20, 0.01)), LEAVES[:3], (0.64, 0.14, 1.52 + k * 0.12), 7, rough=0.10)
    for x, y, z, r in ((0.50, -0.06, 1.46, 0.17), (-0.60, 0.04, 1.46, 0.20), (-0.1, 0.40, 1.42, 0.18)):
        lump((x, y, z), (r, r, r * 0.35), ("5f8a35", "7fae48"), 0.1, 1)
    for s, name in ((-1, "far"), (1, "near")):
        with piece("arm_" + name, (s * 0.70, 0, 1.16), move="swing", axis="nod", amp=s * 7, speed=0.7, strike=95):
            rock((s * 0.86, -0.06, 0.94), (0.19, 0.19, 0.24), grit, 0.12)
            rock((s * 0.94, -0.16, 0.48), (0.31, 0.32, 0.30), grit, 0.11, 2)
            for k in range(3):
                rock((s * 0.94 + (k - 1) * 0.17, -0.44, 0.42), (0.10, 0.10, 0.13), grit[1:], 0.1)
            hoop((s * 0.89, -0.10, 0.74), 0.16, 0.03, glow, rot(12), 10, around=4)
        with piece("foot_" + name, (s * 0.26, 0, 0.36), parent="", move="step", amp=0.05, phase=0.25 + s * 0.25):
            rock((s * 0.28, 0, 0.32), (0.18, 0.18, 0.17), grit[:3], 0.12)
            rock((s * 0.30, -0.08, 0.13), (0.25, 0.31, 0.15), grit, 0.10)


def dust_drake():
    """Wings too small to fly. Do not mention it."""
    hide, belly, horn = ("9c5a2c", "be7a3e", "d89a58", "efbd80"), ("f0d9a8", "fff0cc"), ("6b4a3a", "a88468", "f0e0c4")
    lump((0, 0.16, 0.66), (0.46, 0.60, 0.42), hide, 0.04, 3)
    for k in range(5):
        y = -0.36 + k * 0.13
        lump((0, y + 0.06, 0.44 - k * 0.01), (0.34, 0.11, 0.26), belly, 0.03, 1)
    plates = ("7a3f24", "c2542c", "ee8a3c")
    for k in range(6):
        y = -0.20 + k * 0.17
        z = 0.66 + 0.40 * math.sqrt(max(1 - ((y - 0.16) / 0.62) ** 2, 0.05))
        slab(((-0.13, 0), (0.13, 0), (0.07, 0.22 + 0.04 * (k % 2)), (-0.05, 0.28)), plates, (0, y, z - 0.05), rot(0, 0, 90), 0.04, (0, 0.08))
    with piece("head", (0, -0.34, 0.92), move="swing", axis="nod", amp=5, speed=0.8, strike=22):
        snake([(0, -0.18, 0.80), (0, -0.38, 1.0), (0, -0.50, 1.16)], [0.27, 0.22, 0.20], hide, 8, 2)
        head = (0, -0.56, 1.26)
        lump(head, (0.34, 0.33, 0.28), hide[1:], 0.04, 2)
        lump((0, -0.86, 1.18), (0.25, 0.25, 0.16), hide[1:], 0.04, 2)
        face = Face(head, (0.34, 0.33, 0.28), hide[:2], 24)
        for s in (-1, 1):
            face.eye(s * 0.185, 0.02, 0.125, s, "2c8a6a", plates[0], 30, 0.36, white="fff0a0", slit=0.4, pupil=0.7)
            lump((s * 0.11, -1.05, 1.28), (0.055, 0.06, 0.045), hide[2:], 0.03, 1)
            lump((s * 0.115, -1.10, 1.28), 0.025, INK, 0, 0)
            spike((s * 0.18, -0.44, 1.44), (s * 0.44, -0.10, 1.82), 0.085, horn, 6, (s * 0.06, 0.02, -0.10))
            spike((s * 0.30, -0.46, 1.22), (s * 0.56, -0.26, 1.30), 0.06, horn, 5)
            # A frill of sails behind its jaw.
            slab(((s * 0.22, 1.02), (s * 0.60, 1.00), (s * 0.48, 1.12), (s * 0.66, 1.20), (s * 0.46, 1.30), (s * 0.24, 1.36)), plates,
                 (0, -0.36, 0), None, 0.03, (s * 0.32, 1.18))
            spike((s * 0.17, -1.02, 1.12), (s * 0.18, -1.07, 0.98), 0.035, TOOTH)
            spike((s * 0.06, -1.08, 1.12), (s * 0.06, -1.12, 1.02), 0.028, TOOTH)
        with piece("jaw", (0, -0.62, 1.10), parent="head", move="jaw", axis="nod", amp=26, speed=0.8):
            lump((0, -0.80, 1.04), (0.21, 0.26, 0.08), belly, 0.03, 1)
            lump((0, -0.84, 1.09), (0.12, 0.20, 0.04), ("c23b55", "ee7486"), 0.02, 1)
            for s in (-1, 1):
                spike((s * 0.14, -0.98, 1.06), (s * 0.15, -1.02, 1.17), 0.03, TOOTH)
    with piece("tail", (0, 0.66, 0.56), move="swing", axis="turn", amp=12, speed=0.8):
        snake([(0, 0.56, 0.62), (0.04, 0.92, 0.44), (0.12, 1.20, 0.34), (0.30, 1.42, 0.44)], [0.27, 0.18, 0.11, 0.07], hide, 8, 2)
        lump((0.33, 1.46, 0.48), 0.15, ("7a5a44", "a88468"), 0.06, 1)
        for k in range(7):
            a = k * 2.4
            way = Vector((math.cos(a) * 0.9, math.sin(a) * 0.9, 0.4 + 0.5 * math.cos(k * 1.7))).normalized()
            spike(Vector((0.33, 1.46, 0.48)) + way * 0.11, Vector((0.33, 1.46, 0.48)) + way * 0.28, 0.05, horn, 4)
        for k in range(3):
            slab(((-0.08, 0), (0.08, 0), (0.0, 0.18)), plates, (0.03 + 0.03 * k, 0.78 + k * 0.18, 0.66 - k * 0.12), rot(0, 0, 90), 0.03)
    for s, name in ((-1, "far"), (1, "near")):
        with piece("wing_" + name, (s * 0.30, 0.10, 0.96), move="flap", axis="roll", amp=s * 20, speed=1.5, strike=-20):
            slab(((s * 0.26, 0.92), (s * 0.54, 1.44), (s * 1.0, 1.36), (s * 0.82, 1.20), (s * 0.88, 1.0), (s * 0.62, 1.04), (s * 0.48, 0.86)),
                 plates, (0, 0.16, 0), rot(0, 0, s * 18), 0.035, (s * 0.50, 1.10))
            snake([(s * 0.26, 0.14, 0.92), (s * 0.52, 0.18, 1.45), (s * 0.98, 0.34, 1.36)], [0.06, 0.045, 0.012], hide, 5, 1)
    for k, (x, y, phase) in enumerate(((-0.34, -0.22, 0.0), (0.34, -0.22, 0.5), (-0.38, 0.46, 0.5), (0.38, 0.46, 0.0))):
        with piece("leg_%s" % "ab"[phase > 0], (0, 0.12, 0.42), parent="", move="step", amp=0.05, phase=phase):
            lump((x, y, 0.36), (0.17, 0.21, 0.23), hide, 0.04, 1)
            rod((x, y, 0.34), (x * 1.05, y - 0.04, 0.10), 0.12, hide, 0.10)
            lump((x * 1.05, y - 0.10, 0.08), (0.15, 0.20, 0.09), hide[1:], 0.04, 1)
            for t in (-1, 0, 1):
                spike((x * 1.05 + t * 0.09, y - 0.26, 0.07), (x * 1.05 + t * 0.10, y - 0.38, 0.02), 0.04, TOOTH)
    return {"fall": "side"}


# ------------------------------------------------------------------ snowline

def snow_puff():
    """A snowball somebody's grandmother has taken pity on."""
    ice = ("9ccdf0", "c8e6fa")
    fluff((0, 0, 0.46), (0.44, 0.42, 0.42), SNOW, 38, 0.24, 0.26, 0.2, bare=lambda w: w.y < -0.55 and w.z < 0.7)
    face = Face((0, 0, 0.46), (0.44, 0.43, 0.42), SNOW[:2], 10)
    face.oval(0, 0.0, 0.31, 0.24, ("8fc4ea", "a9d6f5"), 0.02, 12)
    for s in (-1, 1):
        face.eye(s * 0.15, 0.05, 0.125, s, "2b5fb8", ("6ea8d9", "8fc4ea"), 16, 0.26)
        lump((s * 0.20, -0.16, 0.06), (0.14, 0.20, 0.08), ice, 0.05, 1)
    face.smirk(0, -0.09, 0.12, 0.01, 0.0, 0.02, glad=-0.8)
    with only("calm", "blink"):
        for x in (-0.07, 0.07):
            face.tooth(x, -0.11, 0.035, 0.09, 0.02, 0, ICE)
    face.cry(0, -0.12, 0.085, 0.065)
    # The scarf, and the hat.
    knit, trim = ("b8283c", "dc4152", "f2707a"), ("fff3e0", "ffffff")
    hoop((0, 0, 0.17), 0.40, 0.085, Paint(knit, by="any"), rot(-4), 14, flat=0.9)
    with piece("scarf", (0.34, -0.22, 0.20), move="swing", axis="turn", amp=16, speed=1.6):
        for k in range(4):
            box((0.40 + k * 0.10, -0.24 + k * 0.05, 0.18 - k * 0.015), (0.115, 0.05, 0.17), Paint(knit[1] if k % 2 else trim[0]), rot(8, 0, 26))
    with piece("hat", (0.03, 0.03, 0.80), move="swing", axis="roll", amp=6, speed=1.2):
        turned(((0.74, 0.31), (0.80, 0.335), (0.86, 0.31)), Paint(trim, by="any"), (0.02, 0.03, 0), 12, rough=0.05)
        turned(((0.84, 0.29), (0.96, 0.27), (1.08, 0.17), (1.14, 0.05)), knit, (0.02, 0.03, 0), 12, rough=0.03, picks=(0, 2, 1),
               lean=lambda z: ((z - 0.84) * 0.3, 0))
        fluff((0.12, 0.03, 1.20), 0.09, trim, 10, 0.4, 0.4, 0, detail=1)
    return {"fall": "side"}


def ice_imp():
    """Cold hands, cold heart, very cold nose."""
    skin = ("3f93cf", "62b4e6", "8fd4f7", "c9f0ff")
    frost = Paint(ICE, by="any")
    turned(((0.18, 0.05), (0.34, 0.20), (0.50, 0.17), (0.58, 0.09)), Paint(skin, by="any"), sides=6, rough=0.08)
    with piece("head", (0, 0, 0.58), move="swing", axis="nod", amp=5, speed=1.4):
        head = (0, -0.03, 0.76)
        lump(head, (0.31, 0.28, 0.23), skin, 0.03, 2, None, lambda p: (p.x, p.y, p.z * (1.0 - 0.20 * abs(p.x))))
        face = Face(head, (0.31, 0.28, 0.23), skin[:2], 12)
        for s in (-1, 1):
            face.eye(s * 0.135, 0.04, 0.105, s, "1f4fb0", skin[0], 30, 0.34, white="f4fdff", glow=0.6)
            crystal((s * 0.24, 0.0, 0.84), (s * 0.60, 0.10, 1.04), 0.07, frost, 4, 0.35)
        face.grin(0, -0.10, 0.17, 0.065, 6, "173a6a")
        face.cry(0, -0.13, 0.08, 0.05, 0, "173a6a")
        crystal(face.p(0, -0.01, -0.03), face.p(0, -0.06, 0.24), 0.045, lit(("dff7ff", "ffffff"), 0.2), 5, 0.3)
        for k, (x, y, tall, r) in enumerate(((0, -0.10, 0.36, 0.085), (-0.12, -0.02, 0.28, 0.07), (0.12, -0.02, 0.28, 0.07), (0, 0.08, 0.30, 0.08),
                                            (-0.07, 0.17, 0.20, 0.07), (0.08, 0.18, 0.20, 0.07))):
            crystal((x, y, 0.90), (x * 1.9, y * 1.4 + 0.08, 0.92 + tall), r, frost, 5, 0.45)
    for s, name in ((-1, "far"), (1, "near")):
        with piece("arm_" + name, (s * 0.16, 0, 0.50), move="swing", axis="nod", amp=s * 14, speed=1.3):
            snake([(s * 0.15, 0, 0.50), (s * 0.33, -0.04, 0.40), (s * 0.34, -0.24, 0.42)], [0.045, 0.04, 0.045], skin, 5, 2)
            lump((s * 0.34, -0.27, 0.43), 0.06, skin[1:], 0.05, 1)
            if s > 0:
                crystal((0.34, -0.22, 0.34), (0.36, -0.52, 0.86), 0.06, lit(ICE[1:], 0.25, "any"), 4, 0.5)
                box((0.345, -0.28, 0.45), (0.17, 0.06, 0.05), Paint(skin[0]), rot(-30))
        with piece("foot_" + name, (s * 0.09, 0, 0.22), parent="", move="step", amp=0.08, phase=0.25 + s * 0.25):
            rod((s * 0.07, 0, 0.28), (s * 0.11, 0, 0.06), 0.05, skin, 0.04, 5)
            crystal((s * 0.11, 0.05, 0.05), (s * 0.12, -0.22, 0.04), 0.065, frost, 5, 0.5)


def frost_wolf():
    """Its breath is the weather forecast."""
    fur, dark, mane = ("8aa3c2", "a9c0da", "c9dcef", "eef6fd"), ("50688c", "6a84a8"), Paint(("6fb6e6", "a5dcf8", "e2f7ff"), by="height")
    lump((0, 0.20, 0.56), (0.27, 0.46, 0.26), fur, 0.05, 2)
    lump((0, -0.10, 0.62), (0.30, 0.30, 0.30), fur, 0.05, 2)
    lump((0, -0.18, 0.50), (0.22, 0.24, 0.22), ("eef6fd", "ffffff"), 0.04, 1)
    for k in range(15):
        a = (k % 5 - 2) * 0.55
        row = k // 5
        at = Vector((math.sin(a) * 0.26, -0.14 + row * 0.19, 0.62 + math.cos(a) * 0.24))
        spike(at, at + Vector((math.sin(a) * 0.22, 0.20, math.cos(a) * 0.26 + 0.04)), 0.10, mane, 4)
    with piece("head", (0, -0.28, 0.76), move="swing", axis="nod", amp=5, speed=1.1):
        head = (0, -0.40, 0.84)
        lump(head, (0.28, 0.26, 0.23), fur[1:], 0.04, 2)
        snake([(0, -0.54, 0.80), (0, -0.74, 0.76), (0, -0.84, 0.77)], [0.16, 0.12, 0.085], ("dbe9f6", "ffffff"), 7, 2)
        lump((0, -0.87, 0.83), (0.065, 0.05, 0.045), (INK, "4a4a66"), 0.03, 1)
        face = Face(head, (0.28, 0.26, 0.23), dark, 24)
        for s in (-1, 1):
            face.eye(s * 0.14, 0.0, 0.095, s, "18a0e8", dark[0], 32, 0.36, white="e8fbff", glow=0.8, deep=0.2)
            spike((s * 0.17, -0.34, 0.98), (s * 0.25, -0.30, 1.28), 0.105, fur[:3], 4)
            spike((s * 0.172, -0.375, 0.99), (s * 0.235, -0.345, 1.19), 0.06, "e89ab0", 4)
            spike((s * 0.26, -0.36, 0.78), (s * 0.44, -0.18, 0.70), 0.10, fur[1:], 4)
            spike((s * 0.085, -0.76, 0.72), (s * 0.085, -0.79, 0.60), 0.028, TOOTH)
        snake([(0, -0.50, 0.70), (0, -0.78, 0.66)], [0.10, 0.06], dark, 6, 1)
        lump((0, -0.70, 0.70), (0.05, 0.14, 0.025), "ee7486", 0.02, 1)
    with piece("tail", (0, 0.58, 0.62), move="swing", axis="turn", amp=20, speed=1.8):
        snake([(0, 0.56, 0.62), (0.02, 0.80, 0.74), (0.05, 0.98, 0.98), (0.04, 1.0, 1.20)], [0.08, 0.15, 0.14, 0.0], mane, 7, 2)
    for k, (x, y, phase) in enumerate(((-0.17, -0.18, 0.0), (0.17, -0.18, 0.5), (-0.18, 0.46, 0.5), (0.18, 0.46, 0.0))):
        with piece("leg_%s" % "ab"[phase > 0], (0, 0.14, 0.44), parent="", move="step", amp=0.07, phase=phase):
            rod((x, y, 0.52), (x, y + 0.03, 0.24), 0.105, fur, 0.065)
            rod((x, y + 0.03, 0.26), (x, y - 0.01, 0.06), 0.065, fur[1:], 0.06)
            lump((x, y - 0.06, 0.055), (0.085, 0.13, 0.06), ("eef6fd", "ffffff"), 0.04, 1)
    return {"fall": "side"}


def yeti():
    """He was here first, and it is his mountain, and he would like you to be quiet."""
    coat, hide = SNOW, ("4a7fb5", "66a0d4", "8cc0ea")
    fluff((0, 0.08, 0.84), (0.60, 0.48, 0.52), coat, 60, 0.28, 0.20, 0.35, bare=lambda w: w.y < -0.75 and w.z > -0.2)
    lump((0, -0.28, 0.72), (0.34, 0.24, 0.32), hide, 0.04, 2)
    for x, z in ((-0.15, 0.86), (0.15, 0.86)):
        lump((x, -0.42, z), (0.17, 0.10, 0.12), hide[1:], 0.03, 1)
    with piece("head", (0, -0.22, 1.16), move="swing", axis="nod", amp=4, speed=0.8, strike=18):
        head = (0, -0.28, 1.34)
        fluff(head, (0.40, 0.36, 0.34), coat, 40, 0.34, 0.26, 0.15, bare=lambda w: w.y < -0.35 and w.z < 0.72)
        lump((0, -0.42, 1.30), (0.33, 0.28, 0.28), hide, 0.03, 2)
        face = Face((0, -0.42, 1.30), (0.33, 0.28, 0.28), hide[:2], 14)
        for s in (-1, 1):
            face.eye(s * 0.135, 0.06, 0.105, s, "e8a020", hide[0], 26, 0.32)
            face.brow(s * 0.15, 0.20, 0.17, s, coat[1:], 0.06, 0.45, 0.05)
            spike((s * 0.30, -0.22, 1.52), (s * 0.56, -0.30, 1.86), 0.10, ("5b6d8c", "9db3cf", "eaf4ff"), 6, (s * 0.13, 0.03, -0.06))
        lump(face.p(0, 0.0, 0.02), (0.07, 0.05, 0.05), hide[0], 0.04, 1)
        face.grin(0, -0.115, 0.20, 0.085, 4, "16294a", up=False)
        with only("calm", "blink", "roar"):
            for s in (-1, 1):
                face.tooth(s * 0.145, -0.16, 0.055, 0.21, 0.03, s * 0.02)
        face.cry(0, -0.13, 0.13, 0.09, 2, "16294a")
        face.bellow(0, -0.13, 0.23, 0.17, 4, "16294a")
        for k in range(5):
            crystal(((k - 2) * 0.11, -0.34 + abs(k - 2) * 0.03, 1.62), ((k - 2) * 0.17, -0.32, 1.96 - abs(k - 2) * 0.09), 0.06, lit(ICE, 0.25, "any"), 5, 0.4)
    for s, name in ((-1, "far"), (1, "near")):
        with piece("arm_" + name, (s * 0.54, 0, 1.12), move="swing", axis="nod", amp=s * 8, speed=0.8, strike=100):
            fluff((s * 0.70, -0.04, 0.96), (0.24, 0.23, 0.27), coat, 16, 0.4, 0.3, 0.5)
            fluff((s * 0.82, -0.18, 0.66), (0.21, 0.22, 0.24), coat, 16, 0.4, 0.3, 0.6)
            lump((s * 0.84, -0.34, 0.50), (0.18, 0.19, 0.17), hide, 0.04, 2)
            for k in range(3):
                lump((s * 0.84 + (k - 1) * 0.10, -0.50, 0.46), 0.07, hide[1:], 0.04, 1)
            if s > 0:
                # A mammoth did not need it any more.
                snake([(0.84, -0.30, 0.22), (0.86, -0.46, 0.66), (0.90, -0.62, 1.24)], [0.055, 0.065, 0.08], ("d9cdb0", "f2ead6", "fffaf0"), 7, 2)
                for x in (-0.09, 0.09):
                    lump((0.90 + x, -0.65, 1.32), 0.13, ("e6dcc0", "fffaf0"), 0.04, 1)
                lump((0.84, -0.27, 0.18), 0.09, ("e6dcc0",), 0.04, 1)
        with piece("foot_" + name, (s * 0.28, 0, 0.34), parent="", move="step", amp=0.06, phase=0.25 + s * 0.25):
            fluff((s * 0.28, 0.02, 0.32), (0.24, 0.24, 0.22), coat[:3], 12, 0.35, 0.3, 0.7, detail=1)
            lump((s * 0.30, -0.14, 0.10), (0.20, 0.28, 0.11), hide, 0.04, 2)
            for k in range(3):
                spike((s * 0.30 + (k - 1) * 0.12, -0.38, 0.09), (s * 0.30 + (k - 1) * 0.13, -0.49, 0.04), 0.045, TOOTH)


def ice_matron():
    """Wipe your feet. Wipe them again."""
    gown, skin = Paint(("2f7fc2", "4ba3dd", "7cc8f0", "c2ecff"), by="height"), ("b3d9f0", "d4edfa", "ecf8ff")
    glass = lit(("9fe4ff", "d0f4ff", "ffffff"), 0.25, "any")
    up = 0.16
    turned(((up, 0.26), (up + 0.10, 0.46), (up + 0.34, 0.42), (up + 0.66, 0.26), (up + 0.84, 0.17)), gown, sides=12, rough=0.05)
    for k in range(12):
        a = k * math.tau / 12
        c, s = math.cos(a), math.sin(a)
        crystal((c * 0.40, s * 0.40, up + 0.44), (c * 0.54, s * 0.54, up - 0.12 + 0.12 * (k % 2)), 0.11, Paint(("3f8fce", "6fc0ee", "a9e2f8"), by="any"), 4, 0.4)
    turned(((up + 0.80, 0.17), (up + 0.96, 0.24), (up + 1.08, 0.20), (up + 1.14, 0.08)), gown, sides=9)
    lump((0, -0.20, up + 0.98), 0.065, lit("ff5a8a", 0.5), 0, 0)
    # A collar like a window in winter.
    for k in range(9):
        a = math.pi * (k / 8.0) * 1.16 - 0.25
        c, s = math.cos(a), math.sin(a)
        tall = 0.62 if k % 2 == 0 else 0.48
        leaf((c * 0.12, 0.14, up + 1.02 + s * 0.06), (c * tall, 0.30, up + 1.16 + s * tall), 0.21, glass, (0, -1, 0.1), 0.0, 0.08)
    with piece("head", (0, -0.02, up + 1.12), move="swing", axis="roll", amp=3, speed=0.7, strike=12), \
            moved(turn=rot(-5), about=(0, 0, up + 1.10), grow=1.28):
        head = (0, -0.08, up + 1.34)
        lump(head, (0.28, 0.26, 0.27), skin, 0.03, 2)
        face = Face(head, (0.28, 0.26, 0.27), ("7cb8dc", "9fd0ea"), 8)
        for s in (-1, 1):
            face.eye(s * 0.12, 0.03, 0.10, s, "2b6fd0", None, 20, 0.40)
            face.brow(s * 0.135, 0.16, 0.10, s, "3f8fce", 0.022, 0.7, 0.02)
        # Her eyeglass, on a chain.
        at = face.p(0.125, 0.03, 0.10)
        hoop(at, 0.125, 0.016, metal(), rot(78, 0, 20), 12, around=4)
        snake([at + Vector((0.12, 0.02, -0.03)), at + Vector((0.20, 0.06, -0.20)), (0.20, -0.12, up + 1.04)], [0.012], metal(), 4, 2)
        spike(face.p(0, 0.02, -0.02), face.p(0, -0.04, 0.10), 0.04, skin, 5)
        face.smirk(0, -0.125, 0.075, 0.0, 0.0, 0.018, glad=-1.5)
        face.cry(0, -0.13, 0.06, 0.06)
        face.bellow(0, -0.125, 0.11, 0.11, 4)
        hair = ("8fc6ea", "bfe3f8", "f2fbff")
        lump((0, 0.04, up + 1.44), (0.30, 0.26, 0.22), hair, 0.05, 2)
        lump((0, 0.10, up + 1.68), (0.19, 0.19, 0.16), hair, 0.06, 2)
        for x in (-0.2, 0.2):
            rod((x * 1.3, 0.02, up + 1.80), (-x * 1.1, 0.16, up + 1.62), 0.018, metal(), 0.008, 4)
        for k in range(5):
            a = (k - 2) * 0.5 - math.pi / 2
            crystal((math.cos(a) * 0.25, math.sin(a) * 0.25 + 0.04, up + 1.60), (math.cos(a) * 0.31, math.sin(a) * 0.30, up + 1.80 - abs(k - 2) * 0.07), 0.05, glass, 4, 0.4)
    for s, name in ((-1, "far"), (1, "near")):
        with piece("arm_" + name, (s * 0.22, 0, up + 1.02), move="swing", axis="nod", amp=s * 7, speed=0.8, strike=55):
            snake([(s * 0.20, 0, up + 1.02), (s * 0.44, -0.04, up + 0.84), (s * 0.46, -0.34, up + 0.92)], [0.10, 0.10, 0.075], gown, 7, 2)
            crystal((s * 0.46, -0.28, up + 0.90), (s * 0.62, 0.02, up + 0.62), 0.11, glass, 4, 0.3)
            lump((s * 0.46, -0.41, up + 0.94), 0.075, skin, 0.03, 1)
            if s > 0:
                rod((0.46, -0.42, up + 0.50), (0.50, -0.48, up + 1.42), 0.026, metal(STEEL), 0.026)
                for k in range(6):
                    a = k * math.tau / 6
                    crystal((0.50, -0.48, up + 1.52), (0.50 + math.cos(a) * 0.23, -0.48, up + 1.52 + math.sin(a) * 0.23), 0.04, lit(("bff0ff", "ffffff"), 0.6), 4, 0.5)
                lump((0.50, -0.50, up + 1.52), 0.08, lit("e8fbff", 1.0), 0, 1)
    for k in range(3):
        a = k * math.tau / 3 + 0.5
        x, y = math.cos(a) * 0.86, math.sin(a) * 0.66
        with piece("shard_%d" % k, (x, y, up + 0.56), parent="", move="bob", axis="turn", amp=0.10, speed=0.7, phase=k / 3):
            crystal((x, y, up + 0.40), (x, y, up + 0.80), 0.075, glass, 5, 0.6)


KINDS = {f.__name__: f for f in (
    chest, elite_crown, slime, puffling, thornback, king_slime, old_stump, shroomer, leaf_imp, web_weaver,
    elder_shroom, briar_queen, pebbler, sand_viper, cliff_bat, boulder_golem, dust_drake,
    snow_puff, ice_imp, frost_wolf, yeti, ice_matron)}
