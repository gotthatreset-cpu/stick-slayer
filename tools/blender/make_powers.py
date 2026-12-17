"""Model the hero powers: six short cutscenes, and the icon on each button.

    blender --background --python tools/blender/make_powers.py -- <kind> <outdir>

<kind> is punch, dash, web, hammer, giant, beam, close or icons.

A cutscene is sixteen 800 x 552 pictures of him alone, 4.8 m wide, with his
feet on the bottom edge. The boulder is NOT in them: scripts/ui/power_cutscene.gd
draws whichever one he is really pushing, at ROCK below, so he is posed
against that. `close` is the small panel of the page, one 1000 x 460 picture a
power, written ready to use as close_<kind>.png. Icons are six 192 px pictures.

IN COLOUR. He is the same stickman as make_climber.py's, in costume. Moves are
keyframes of hip, lean, hands and feet; elbows and knees are worked out.
"""

import math
import os
import random
import sys

import bpy  # type: ignore  # provided by Blender, not pip
from mathutils import Vector  # type: ignore

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_climber as him  # noqa: E402
import make_props as props  # noqa: E402
import make_scatter as base  # noqa: E402
from make_props import PARTS, ball, block, rod, sheet_of  # noqa: E402

TILE, METRES, FRAMES = (800, 552), (4.8, 3.312), 16
ORIGIN_X = 1.4           # his feet start this far from the left edge
ROCK = (3.05, 1.35)      # where the boulder's middle is, from the same origin
BODY = "a377f0"          # what Climber.cloth comes out as


def _his(name, otherwise):
    """One of make_climber.py's measurements, so that he is the same man here.
    If it is ever renamed there, the old value stands rather than the render."""
    return getattr(him, name, otherwise)


TALL = _his("BODY_HEIGHT", 1.78)
UPPER, FORE = TALL * _his("UPPER_ARM", 0.172), TALL * _his("FOREARM", 0.157)
THIGH, SHIN = TALL * _his("THIGH", 0.245), TALL * _his("SHIN", 0.238)
SPINE = _his("GAME_TORSO", 0.545)
# As thick as he is on the hill, where the game draws him from the same numbers.
BONE = _his("GAME_BONE_R", 0.065)
TRUNK = max(_his("GAME_SPINE_R", 0.083), BONE * 1.28)
JOINT = max(_his("GAME_JOINT_R", 0.071), BONE * 1.10)
HAND = _his("GAME_HAND_R", 0.092)
FOOT = max(_his("GAME_FOOT_R", 0.071), BONE * 1.22)
HEAD = _his("GAME_HEAD_R", 0.180)
# Everything worn on the head was modelled on one of 0.135 m.
FIT = HEAD / 0.135
# A giant is as thick as a giant, however sturdy he was to begin with.
GIANT = max(0.100, BONE * 1.25)


def glow(obj, colour, strength=3.0):
    material = props.MATERIALS.get((colour, "glow"))
    if material is None:
        material = base._material(colour + "glow", 0.5, 0.5)
        node = material.node_tree.nodes["Principled BSDF"]
        rgb = [(int(colour[i:i + 2], 16) / 255.0) ** 2.2 for i in (0, 2, 4)]
        node.inputs["Base Color"].default_value = (*rgb, 1.0)
        base._set_if_present(node, "Emission Color", (*rgb, 1.0))
        base._set_if_present(node, "Emission Strength", strength)
        props.MATERIALS[(colour, "glow")] = material
    obj.data.materials.clear()
    obj.data.materials.append(material)
    return obj


def smooth(t):
    return t * t * (3.0 - 2.0 * t)


def between(keys, t):
    """Keys are (time, {name: number or tuple}). A name a key leaves out keeps
    going towards the next key that has it."""
    out = {}
    for name in {n for _, k in keys for n in k}:
        mine = [(at, k[name]) for at, k in keys if name in k]
        value = mine[0][1] if t <= mine[0][0] else mine[-1][1]
        for (a, va), (b, vb) in zip(mine, mine[1:]):
            if a <= t <= b:
                s = smooth((t - a) / (b - a))
                value = tuple(x + (y - x) * s for x, y in zip(va, vb)) \
                    if isinstance(va, tuple) else va + (vb - va) * s
                break
        out[name] = value
    return out


def bend(root, tip, a, b, forward):
    gap = tip - root
    dist = min(gap.length, (a + b) * 0.998)
    along = (a * a - b * b + dist * dist) / (2 * dist)
    out = math.sqrt(max(a * a - along * along, 0.0))
    way = gap.normalized()
    side = Vector((-way.z, 0, way.x)) * (1 if forward else -1)
    return root + way * along + side * out, root + way * dist


def figure(p, look):
    """Him, in pose `p`, dressed by `look`. Returns the joints props hang on."""
    grow, bulk = p.get("grow", 1.0), p.get("bulk", 0.0)
    body = look.get("body", BODY)
    limb, sleeve = look.get("limb", body), look.get("glove", body)
    boot = look.get("boot", body)
    # How much thicker than himself he is, which is only ever the giant.
    more = (1.0 + (GIANT / BONE - 1.0) * min(bulk / 1.5, 1.0)) * grow
    r, joint, palm, sole, trunk = (w * more for w in (BONE, JOINT, HAND, FOOT, TRUNK))
    lean = math.radians(p["lean"])
    hip = Vector((p["hip"][0], 0, p["hip"][1]))
    up = Vector((math.sin(lean), 0, math.cos(lean)))
    shoulder = hip + up * SPINE * grow
    nod = math.radians(p["lean"] * 0.45 + p.get("nod", 0.0))
    # Shoulders that size would swallow his chin.
    neck = TALL * 0.028 + HEAD * 1.46 + 0.065 * bulk
    head = shoulder + Vector((math.sin(nod), 0, math.cos(nod))) * (neck * grow)
    made = {"hip": hip, "shoulder": shoulder, "head": head, "up": up}
    for side, y in (("far", 0.16), ("near", -0.16)):
        y *= grow * (1.0 + 0.3 * bulk)
        root = shoulder + Vector((0, y, -0.02))
        want = root + Vector((p[side][0], 0, p[side][1])) * grow
        elbow, hand = bend(root, want, UPPER * grow, FORE * grow, False)
        rod(root, elbow, r, limb, sides=10)
        rod(elbow, hand, r, sleeve, sides=10)
        ball(elbow, joint, sleeve)
        ball(hand, palm * (1.16 if look.get("glove") else 1.0), sleeve)
        made[side] = hand
        root = hip + Vector((0, y * 0.75, 0))
        foot = p["back" if side == "far" else "front"]
        want = root + Vector((foot[0], 0, foot[1])) * grow
        want.z = max(want.z, sole * 0.8)
        knee, foot = bend(root, want, THIGH * grow, SHIN * grow, True)
        rod(root, knee, r * 1.1, look.get("leg", limb), sides=10)
        rod(knee, foot, r * 1.05, boot, sides=10)
        ball(knee, max(joint, r * 1.1) * 1.18, boot)
        ball(foot + Vector((0.03, 0, 0)), sole, boot, (1.5, 1, 0.8))
    rod(hip - up * 0.02, shoulder, trunk, body, trunk + 0.9 * r * bulk, sides=10)
    ball(shoulder, trunk * 1.06 + 0.9 * r * bulk, body)
    ball(hip, trunk * (1.25 if look.get("belt") else 1.02), look.get("belt", body))
    rod(shoulder, head, r, body)
    ball(head, HEAD * grow, look.get("head", body), detail=3)
    if look.get("mask"):
        mask(made["head"], look["mask"], grow)
    made["trunk"] = trunk
    return made


def mask(head, colour, grow=1.0):
    """A band across the eyes, and the eyes. A ball with no face on it is nobody in
    particular, and this is the one time he is seen from close to."""
    grow *= FIT
    rod(head + Vector((0, 0, -0.028)) * grow, head + Vector((0, 0, 0.056)) * grow,
        0.1395 * grow, colour, sides=20)
    for y in (-0.112, 0.112):
        ball(head + Vector((0.078, y, 0.016)) * grow, 0.034 * grow, "ffffff",
             (1.25, 0.55, 0.72), -0.35)


def cape(at, way, colour, t, long=1.15, wide=0.5):
    """Streams out from the shoulders along `way`, rippling."""
    way = Vector((way[0], 0, way[1])).normalized()
    side = Vector((-way.z, 0, way.x))
    points, faces = [], []
    steps = 9
    for k in range(steps + 1):
        s = k / steps
        ripple = 0.085 * math.sin(s * 8.0 - t * 22.0) * s
        mid = at + way * long * s + side * ripple + Vector((0, 0.05, 0))
        half = 0.09 + (wide - 0.09) * s * 0.55
        points += [mid + side * half, mid + Vector((0, -0.05 - 0.05 * math.sin(s * 9 - t * 20), 0)),
                   mid - side * half]
        if k:
            a = k * 3
            faces += [(a - 3, a, a + 1, a - 2), (a - 2, a + 1, a + 2, a - 1)]
    sheet_of([tuple(p) for p in points], faces, colour)


def bolt(a, b, seed, size=0.030, colour="ffe76a", jag=0.16):
    """A jagged line of light."""
    rng = random.Random(seed)
    a, b = Vector(a), Vector(b)
    last, steps = a, max(3, int((b - a).length / 0.28))
    for k in range(1, steps + 1):
        at = a.lerp(b, k / steps)
        if k < steps:
            at += Vector((rng.uniform(-jag, jag), 0, rng.uniform(-jag, jag)))
        glow(rod(last, at, size, "ffffff", sides=5), colour, 1.6)
        last = at


# ------------------------------------------------------------------ the moves
# Feet are measured from the hip, hands from the shoulder.

STAND = {"hip": (0.15, 0.80), "lean": 12.0, "near": (0.25, -0.40), "far": (0.30, -0.35),
         "front": (0.22, -0.78), "back": (-0.30, -0.78)}


def punch(t):
    p = between([
        (0.00, STAND),
        (0.22, {"hip": (0.02, 0.58), "lean": 38.0, "near": (-0.42, -0.12), "far": (0.42, 0.02),
                "front": (0.28, -0.56), "back": (-0.46, -0.54)}),
        (0.36, {"hip": (0.30, 1.22), "lean": 64.0, "near": (0.10, 0.10), "far": (0.20, -0.35),
                "front": (-0.40, -0.62), "back": (-0.62, -0.52)}),
        (0.50, {"hip": (0.55, 1.46), "lean": 84.0, "near": (0.58, 0.04), "far": (-0.28, -0.22),
                "front": (-0.34, -0.22), "back": (-0.84, -0.06)}),
        (0.62, {"hip": (0.84, 1.40), "lean": 86.0, "near": (0.585, 0.02), "far": (-0.34, -0.16),
                "front": (-0.40, -0.18), "back": (-0.85, 0.02)}),
        (0.80, {"hip": (1.10, 1.30), "lean": 80.0, "near": (0.585, 0.04), "far": (-0.36, -0.20),
                "front": (-0.38, -0.36), "back": (-0.80, -0.16)}),
        (1.00, {"hip": (1.35, 0.62), "lean": 30.0, "near": (0.50, 0.26), "far": (-0.30, -0.32),
                "front": (0.34, -0.60), "back": (-0.44, -0.58)}),
    ], t)
    j = figure(p, {"glove": "d8392f", "boot": "d8392f", "belt": "f2c230", "mask": "d8392f"})
    fly = min(max((t - 0.2) / 0.2, 0.0), 1.0) * (1.0 - max((t - 0.82) / 0.18, 0.0) * 0.6)
    cape(j["shoulder"], (-0.45 - fly * 0.6, -1.0 + fly * 1.02), "d8392f", t)


def dash(t):
    run = t * 6.2 * math.tau
    p = between([
        (0.00, {"hip": (-0.55, 0.72), "lean": 30.0}),
        (0.18, {"hip": (-0.60, 0.66), "lean": 50.0}),
        (0.50, {"hip": (0.40, 0.80), "lean": 48.0}),
        (0.62, {"hip": (0.95, 0.80), "lean": 44.0}),
        (1.00, {"hip": (1.75, 0.82), "lean": 46.0}),
    ], t)
    swing = math.sin(run)
    for name, way in (("front", 1), ("back", -1)):
        s = swing * way
        p[name] = (-0.10 + 0.55 * s, -0.72 + 0.34 * max(0.0, math.cos(run) * way))
    hold = min(max((t - 0.48) / 0.12, 0.0), 1.0)
    for name, way in (("near", -1), ("far", 1)):
        s = swing * way
        p[name] = tuple(a + (b - a) * hold for a, b in zip(
            (0.10 + 0.42 * s, -0.22 + 0.16 * s), (0.52, 0.08 + 0.10 * way)))
    j = figure(p, {"glove": "f6b21c", "boot": "f6b21c", "belt": "f6b21c", "mask": "f6b21c"})
    rod(j["head"] + Vector((-0.02, -0.02, 0.045)) * FIT,
        j["head"] + Vector((0.02, -0.02, 0.085)) * FIT, 0.142 * FIT, "f6b21c", 0.12 * FIT)
    cape(j["shoulder"] + Vector((0, 0, 0.06)), (-1.0, 0.12), "f6b21c", t, 0.75, 0.16)
    # The lightning behind him is the game's: in here it stopped dead at the edge
    # of the picture.


def strand(a, b, taut=1.0):
    a, b = Vector(a), Vector(b)
    side = (b - a).normalized()
    side = Vector((-side.z, 0, side.x)) * 0.035
    rod(a, b, 0.014, "f4f6fa", sides=5)
    rod(a + side, b + side * 2, 0.009, "dfe6f0", sides=5)
    for k in range(1, int((b - a).length / 0.20)):
        at = a.lerp(b, k * 0.20 / (b - a).length)
        rod(at - side * 0.5, at + side * 1.8, 0.008, "dfe6f0", sides=4)


def web(t):
    p = between([
        (0.00, STAND),
        (0.14, {"hip": (0.20, 0.74), "lean": 8.0, "near": (0.34, 0.46), "far": (0.42, 0.38),
                "front": (0.30, -0.70), "back": (-0.36, -0.70)}),
        (0.46, {"hip": (-0.85, 0.46), "lean": -26.0, "near": (0.50, 0.28), "far": (0.46, 0.34),
                "front": (0.62, -0.36), "back": (0.36, -0.42)}),
        (0.54, {"hip": (-0.90, 0.46), "lean": -28.0, "near": (0.50, 0.28), "far": (0.46, 0.34),
                "front": (0.62, -0.36), "back": (0.36, -0.42)}),
        (0.64, {"hip": (0.86, 1.22), "lean": -62.0, "near": (0.40, 0.42), "far": (0.30, 0.48),
                "front": (0.84, 0.10), "back": (0.80, -0.06)}),
        (0.80, {"hip": (1.15, 1.45), "lean": -70.0, "near": (0.20, 0.54), "far": (-0.10, 0.54),
                "front": (0.80, 0.22), "back": (0.66, -0.20)}),
        (1.00, {"hip": (1.10, 0.62), "lean": 18.0, "near": (0.46, 0.20), "far": (-0.42, 0.10),
                "front": (0.48, -0.56), "back": (-0.50, -0.54)}),
    ], t)
    j = figure(p, {"body": "1f9c94", "limb": BODY, "head": "1f9c94", "glove": "1f9c94",
                   "boot": "f07b2e", "belt": "f07b2e"})
    for y in (-0.10, 0.02):
        ball(j["head"] + Vector((0.075, y - 0.05, 0.02)) * FIT, 0.048 * FIT, "ffffff", (0.8, 0.6, 1.1), 0.4)
    if 0.10 < t < 0.70:
        reach = min((t - 0.10) / 0.10, 1.0)
        for hand, far in (("near", (2.5, -0.1, 3.75)), ("far", (3.1, 0.1, 3.65))):
            a = j[hand]
            strand(a, a.lerp(Vector(far), reach))


def hammer(t):
    p = between([
        (0.00, STAND),
        (0.18, {"hip": (0.10, 0.76), "lean": -4.0, "near": (0.14, 0.50), "far": (0.06, 0.48),
                "front": (0.32, -0.74), "back": (-0.36, -0.74), "swing": 80.0}),
        (0.46, {"hip": (0.10, 0.80), "lean": -8.0, "near": (0.10, 0.55), "far": (0.02, 0.52),
                "front": (0.32, -0.78), "back": (-0.36, -0.78), "swing": 92.0}),
        (0.55, {"hip": (0.05, 0.74), "lean": -22.0, "near": (-0.30, 0.44), "far": (-0.26, 0.42),
                "front": (0.42, -0.72), "back": (-0.30, -0.72), "swing": 165.0}),
        (0.64, {"hip": (0.78, 0.78), "lean": 34.0, "near": (0.50, 0.06), "far": (0.46, 0.02),
                "front": (0.50, -0.72), "back": (-0.52, -0.66), "swing": 20.0}),
        (0.80, {"hip": (0.92, 0.72), "lean": 44.0, "near": (0.50, -0.12), "far": (0.46, -0.14),
                "front": (0.54, -0.66), "back": (-0.60, -0.60), "swing": -8.0}),
        (1.00, {"hip": (0.95, 0.80), "lean": 14.0, "near": (0.28, -0.36), "far": (0.30, -0.30),
                "front": (0.36, -0.76), "back": (-0.42, -0.74), "swing": -60.0}),
    ], t)
    p.setdefault("swing", -70.0)
    if t < 0.18:
        p["swing"] = -70.0 + 150.0 * smooth(t / 0.18)
    j = figure(p, {"glove": "8b96a8", "boot": "8b96a8", "belt": "f2c230", "body": "4a5f9c",
                   "limb": BODY, "head": BODY, "mask": "3a4a86"})
    for low, high, wide, top in ((0.045, 0.105, 0.152, 0.140), (0.105, 0.19, 0.140, 0.030)):
        rod(j["head"] + Vector((0, 0, low)) * FIT, j["head"] + Vector((-0.01, 0, high)) * FIT,
            wide * FIT, "aab4c4", top * FIT, sides=14, roughness=0.3)
    cape(j["shoulder"], (-0.75, -0.75 + 0.5 * math.sin(t * 9)), "3a4a86", t, 1.05)
    a = math.radians(p["swing"])
    way = Vector((math.cos(a), 0, math.sin(a)))
    grip = j["near"] - Vector((0, 0.02, 0))
    top = grip + way * 0.50
    rod(grip - way * 0.12, top, 0.032, "6b4a2c")
    side = Vector((-way.z, 0, way.x))
    for s, r in ((-1, 0.17), (1, 0.17)):
        rod(top + way * 0.06, top + way * 0.06 + side * s * 0.27, r, "a7b0bf", r * 0.94,
            sides=6, roughness=0.3)
    if 0.30 < t < 0.70:
        for k in range(3):
            aim = k * 2.1 + t * 40
            glow(ball(top, 0.05, "ffffff"), "c8f0ff", 5.0)
            bolt(top, top + Vector((math.cos(aim), 0, math.sin(aim))) * 0.62,
                 int(t * 100) + k, 0.020, "9fe4ff", 0.10)
    if 0.28 < t < 0.50:
        bolt(top, (top.x + 0.25, 0.1, 4.3), int(t * 100), 0.050, "d8f4ff", 0.20)


def mix(a, b, s):
    return "".join("%02x" % round(int(a[i:i + 2], 16) * (1 - s) + int(b[i:i + 2], 16) * s)
                   for i in (0, 2, 4))


def giant(t):
    s = smooth(min(max((t - 0.10) / 0.34, 0.0), 1.0))
    s = round(s * 8) / 8
    p = between([
        (0.00, STAND),
        (0.14, {"hip": (0.05, 0.62), "lean": 50.0, "near": (0.20, -0.30), "far": (0.24, -0.26),
                "front": (0.26, -0.60), "back": (-0.36, -0.58)}),
        # A roar with his arms out, then one enormous haymaker. He used to raise
        # both fists over his head, and neither his face nor the blow was seen.
        (0.40, {"hip": (0.10, 1.34), "lean": -14.0, "near": (-0.42, 0.26), "far": (0.52, 0.22),
                "front": (0.40, -0.76), "back": (-0.42, -0.76)}),
        (0.53, {"hip": (0.02, 1.27), "lean": -19.0, "near": (-0.40, 0.34), "far": (0.50, 0.12),
                "front": (0.48, -0.70), "back": (-0.34, -0.74)}),
        (0.64, {"hip": (0.42, 1.24), "lean": 30.0, "near": (0.565, 0.02), "far": (-0.40, -0.06),
                "front": (0.50, -0.68), "back": (-0.54, -0.68)}),
        (0.80, {"hip": (0.55, 1.22), "lean": 36.0, "near": (0.50, -0.26), "far": (-0.42, -0.14),
                "front": (0.50, -0.68), "back": (-0.58, -0.64)}),
        (1.00, {"hip": (0.55, 1.34), "lean": 4.0, "near": (0.30, 0.42), "far": (0.34, 0.36),
                "front": (0.40, -0.76), "back": (-0.42, -0.76)}),
    ], t)
    p["grow"], p["bulk"] = 1.0 + 0.72 * s, 1.5 * s
    skin = mix(BODY, "5fb548", s)
    j = figure(p, {"body": skin, "leg": "b8692f", "belt": "e2b25a"})
    g = p["grow"] * FIT
    if s > 0.3:
        for y in (-0.085, 0.085):
            ball(j["head"] + Vector((0.098, y, 0.020)) * g, 0.030 * g, "ffffff", (1, 0.7, 0.8))
            # A brow, coming down over it.
            block(j["head"] + Vector((0.105, y, 0.062)) * g, (0.085 * g, 0.075 * g, 0.028 * g),
                  "2c3a26", 0.45)
        # Shouting, until the blow lands.
        wide = 1.0 if 0.2 < t < 0.6 else 0.4
        ball(j["head"] + Vector((0.112, -0.030, -0.062)) * g, 0.040 * g, "3b1820",
             (0.7, 1.5, 0.9 * wide))
        # Bald, as ever, with a band in his own purple: what is left of him. The
        # dark hair and purple trousers he had first were somebody else's.
        rod(j["head"] + Vector((-0.012, 0, 0.066)) * g, j["head"] + Vector((-0.022, 0, 0.108)) * g,
            0.131 * g, BODY, 0.117 * g, sides=14)
        for k, drop in ((0, 0.10), (1, 0.19)):
            knot = j["head"] + Vector((-0.135, -0.03, 0.085)) * g
            rod(knot, knot + Vector((-0.15 - 0.03 * k, -0.02, -drop + 0.03 * math.sin(t * 20 + k))) * g,
                0.016 * g, BODY, 0.026 * g, sides=5)


def beam(t):
    p = between([
        (0.00, STAND),
        (0.20, {"hip": (0.05, 0.74), "lean": 4.0, "near": (-0.30, -0.10), "far": (-0.10, -0.20),
                "front": (0.34, -0.72), "back": (-0.40, -0.70)}),
        (0.46, {"hip": (-0.02, 0.70), "lean": 0.0, "near": (-0.26, 0.00), "far": (-0.12, -0.04),
                "front": (0.38, -0.68), "back": (-0.44, -0.66)}),
        (0.54, {"hip": (0.16, 0.78), "lean": 20.0, "near": (0.56, 0.10), "far": (0.54, 0.02),
                "front": (0.44, -0.74), "back": (-0.50, -0.70)}),
        (0.90, {"hip": (0.04, 0.74), "lean": 14.0, "near": (0.56, 0.10), "far": (0.54, 0.02),
                "front": (0.48, -0.70), "back": (-0.52, -0.68)}),
        (1.00, {"hip": (0.06, 0.80), "lean": 8.0, "near": (0.40, -0.20), "far": (0.36, -0.28),
                "front": (0.36, -0.76), "back": (-0.40, -0.76)}),
    ], t)
    shell, trim = "c9d3df", "2f7f9e"
    j = figure(p, {"body": shell, "limb": trim, "glove": shell, "boot": shell, "belt": trim,
                   "head": shell})
    up, front = j["up"], Vector((j["up"].z, 0, -j["up"].x))
    chest = max(0.11, j["trunk"] * 1.2)
    rod(j["shoulder"] - up * 0.30, j["shoulder"] - up * 0.02, chest, shell, chest * 1.55,
        roughness=0.3)
    for y in (-0.16, 0.16):
        ball(j["shoulder"] + Vector((0, y, 0)), max(0.095, BONE * 1.7), trim)
    glow(ball(j["shoulder"] - up * 0.13 + front * (chest + 0.01) + Vector((0, -0.07, 0)), 0.055, "ffffff"),
         "8ff2ff", 5.0)
    block(j["head"] + Vector((0.07, -0.06, 0.02)) * FIT,
          (0.16 * FIT, 0.16 * FIT, 0.045 * FIT), trim, 0.1)
    glow(PARTS[-1], "8ff2ff", 3.0)
    palm = (j["near"] + j["far"]) / 2
    if 0.14 < t < 0.54:
        size = 0.06 + 0.24 * smooth((t - 0.14) / 0.40)
        glow(ball(palm + Vector((0.08, -0.05, 0)), size, "ffffff"), "6fe0ff", 1.5)
    elif t <= 0.92 and t >= 0.54:
        # The beam itself runs off the picture, so the game draws that part.
        start = palm + Vector((0.10, -0.05, 0))
        glow(ball(start, 0.24 + 0.04 * math.sin(t * 90), "ffffff"), "6fe0ff", 1.5)
        print("BEAM from %.2f %.2f" % (start.x, start.z))


# The small panel of the page: one moment of each, close to. When, where the
# middle of the picture is, and how wide it is, in metres.
CLOSE_TILE = (1000, 460)
CLOSE = {"punch": (0.50, 1.24, 1.50, 2.0), "dash": (0.50, 0.76, 1.18, 2.2),
         "web": (0.46, -0.72, 1.10, 2.0), "hammer": (0.40, 0.14, 1.97, 3.2),
         "giant": (0.42, 0.14, 2.60, 3.1), "beam": (0.30, -0.02, 1.38, 1.95)}


MOVES = {"punch": punch, "dash": dash, "web": web, "hammer": hammer, "giant": giant,
         "beam": beam}


# ------------------------------------------------------------------- the icons

def fist(colour, cuff):
    """Coming at you, up and to the right."""
    block((0.06, 0, 0.60), (0.40, 0.34, 0.36), colour, -0.45)
    for k in range(4):
        ball((0.17 + 0.052 * k, -0.17, 0.80 - 0.105 * k), 0.088, colour, (1, 1, 0.8))
    rod((-0.02, -0.21, 0.50), (0.14, -0.24, 0.58), 0.06, colour)
    ball((0.14, -0.24, 0.58), 0.062, colour)
    rod((-0.34, 0, 0.20), (-0.06, 0, 0.48), 0.15, cuff, 0.17)


def icon_punch():
    fist("e8b08a", "d8392f")
    sheet_of([(-0.45, 0.2, 0.15), (-0.10, 0.2, 0.62), (-0.46, 0.2, 0.86), (-0.36, 0.2, 0.55)],
             [(0, 1, 2, 3)], "a82820")


def icon_dash():
    points = [(0.10, 0, 0.95), (-0.24, 0, 0.46), (-0.03, 0, 0.46), (-0.12, 0, 0.05),
              (0.26, 0, 0.60), (0.04, 0, 0.60)]
    front = [(x, -0.10, z) for x, _, z in points]
    back = [(x, 0.10, z) for x, _, z in points]
    sides = [(k, (k + 1) % 6, 6 + (k + 1) % 6, 6 + k) for k in range(6)]
    sheet_of(front + back, [(0, 1, 2, 5), (2, 3, 4, 5)] + sides, "ffc928")
    for z, long in ((0.72, 0.20), (0.50, 0.14), (0.28, 0.22)):
        rod((-0.30, 0, z), (-0.30 - long, 0, z), 0.026, "ffffff", 0.006)


def icon_web():
    for k in range(8):
        a = k * math.tau / 8
        rod((0, 0, 0.5), (math.cos(a) * 0.43, 0, 0.5 + math.sin(a) * 0.43), 0.018, "ffffff",
            sides=5)
        for r in (0.15, 0.28, 0.40):
            b = a + math.tau / 8
            mid = (a + b) / 2
            at = [Vector((math.cos(q) * w, 0, 0.5 + math.sin(q) * w))
                  for q, w in ((a, r), (mid, r * 0.80), (b, r))]
            rod(at[0], at[1], 0.015, "ffffff", sides=5)
            rod(at[1], at[2], 0.015, "ffffff", sides=5)


def icon_hammer():
    way = Vector((0.5, 0, 0.62)).normalized()
    side = Vector((-way.z, 0, way.x))
    top = Vector((0.08, 0, 0.62))
    rod(Vector((-0.30, 0, 0.12)), top, 0.045, "7a5431")
    rod(top - side * 0.28, top + side * 0.28, 0.20, "b9c3d2", sides=6, roughness=0.3)
    for s in (-1, 1):
        rod(top + side * s * 0.25, top + side * s * 0.31, 0.215, "8b96a8", sides=6)
    bolt((0.22, -0.3, 0.30), (0.44, -0.3, 0.02), 4, 0.022, "ffe76a", 0.06)


def icon_giant():
    fist("62bb4a", "4f9c3a")


def icon_beam():
    glow(ball((-0.16, 0, 0.5), 0.17, "ffffff"), "c8fbff", 2.5)
    for k in range(12):
        a = k * math.tau / 12
        glow(rod((-0.16 + math.cos(a) * 0.22, 0, 0.5 + math.sin(a) * 0.22),
                 (-0.16 + math.cos(a) * 0.31, 0, 0.5 + math.sin(a) * 0.31), 0.020, "ffffff",
                 sides=5), "7fe6ff", 2.5)
    glow(rod((-0.10, 0, 0.5), (0.46, 0, 0.5), 0.10, "ffffff", 0.15), "5fd8ff", 2.2)
    glow(rod((-0.10, -0.1, 0.5), (0.46, -0.1, 0.5), 0.045, "ffffff", 0.07), "ffffff", 3.0)


ICONS = (icon_punch, icon_dash, icon_web, icon_hammer, icon_giant, icon_beam)


def main() -> int:
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    if len(args) < 2 or (args[0] not in MOVES and args[0] not in ("icons", "close")):
        print(__doc__)
        return 2
    kind, outdir = args[0], args[1]
    base.clear_scene()
    icons = kind == "icons"
    tile = (192, 192) if icons else TILE
    wide, high = (1.0, 1.0) if icons else METRES
    base.build_camera_and_lights(wide, high)
    if not icons:
        bpy.context.scene.camera.location.x = wide / 2 - ORIGIN_X
    for obj in [o for o in bpy.data.objects if o.type == "LIGHT"]:
        bpy.data.objects.remove(obj, do_unlink=True)
    for name, energy, tilt, turn in (("key", 3.6, 50, -38), ("rim", 1.6, 75, 120),
                                     ("fill", 0.9, 80, 40)):
        data = bpy.data.lights.new(name, type="SUN")
        data.energy = energy
        lamp = bpy.data.objects.new(name, data)
        lamp.rotation_euler = (math.radians(tilt), 0, math.radians(turn))
        bpy.context.collection.objects.link(lamp)
    world = bpy.data.worlds.new("air")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.25, 0.26, 0.32, 1)
    bpy.context.scene.world = world
    base.configure_render(outdir, tile)
    bpy.context.scene.cycles.samples = 24
    bpy.context.scene.view_settings.view_transform = "Standard"
    jobs = list(ICONS) if icons else [
        lambda t=k / (FRAMES - 1): MOVES[kind](t) for k in range(FRAMES)]
    if kind == "close":
        camera = bpy.context.scene.camera
        base.configure_render(outdir, CLOSE_TILE)
        for name, (t, x, z, width) in CLOSE.items():
            camera.location.x, camera.location.z = x, z
            camera.data.ortho_scale = width
            MOVES[name](t)
            bpy.context.scene.render.filepath = os.path.join(outdir, "close_%s.png" % name)
            bpy.ops.render.render(write_still=True)
            base._delete(list(PARTS))
            PARTS.clear()
        return 0
    only = [int(a) for a in args[2:]]
    for index, job in enumerate(jobs):
        if only and index not in only:
            continue
        job()
        bpy.context.scene.render.filepath = os.path.join(outdir, "frame_%02d.png" % index)
        bpy.ops.render.render(write_still=True)
        base._delete(list(PARTS))
        PARTS.clear()
    print("RENDERED %s, %d pictures, tile=%s" % (kind, len(jobs), tile))
    return 0


if __name__ == "__main__":
    sys.exit(main())
