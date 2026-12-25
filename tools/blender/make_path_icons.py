"""Model the pictures of the five paths: their skills, the artifacts, the medals.

    blender --background --python tools/blender/make_path_icons.py -- <outdir> [icon ...]
    python tools/blender/pack_sheet.py <outdir> assets/sprites/path_icons.png 8

The tiles, lamps and rules of make_tree_icons.py, at 160 px. Everything is
modelled round nothing and reaches about 0.7 each way. The order of ICONS at the
bottom is PathIcons.ORDER in scripts/ui/path_icons.gd; the five who are on the
paths are the heads from make_characters.py themselves.
"""

import math
import os
import sys

import bpy  # type: ignore  # provided by Blender, not pip
from mathutils import Vector  # type: ignore

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_characters as people  # noqa: E402
import make_icons as icons  # noqa: E402
import make_props as props  # noqa: E402
import make_scatter as base  # noqa: E402
from make_icons import bolt, lit, slab, star  # noqa: E402
from make_props import PARTS, ball, block, rod, wheel  # noqa: E402
from make_tree_icons import BONE, INK, bones, fist, flame, heart, rays, round_arrow, skull, turned  # noqa: E402

TILE = 160
RED, PALE, SPARK, IRON, BRASS = "ff4458", "fff4ea", "9fecff", "8f96a8", "e0a84a"


def gash(x, z, colour, size=1.0, lean=0.0, y=0.0, wide=0.10):
    """One line torn by a claw: thick in the middle, sharp at both ends."""
    slab(turned([(0, 0.72), (wide, 0.16), (wide * 0.8, -0.2), (0, -0.72), (-wide * 0.6, -0.2), (-wide * 0.5, 0.16)], (x, z), math.radians(lean), size),
         colour, 0.10, y)


def bat(at, size, colour="2f2140", y=0.0, eye="ff5a68"):
    x, z = at
    ball((x, y, z), 0.15 * size, colour, (0.9, 0.8, 1.2))
    for s in (-1, 1):
        wing = [(0.05, 0.10), (0.34, 0.36), (0.78, 0.28), (0.66, 0.02), (0.52, 0.06), (0.40, -0.14), (0.28, -0.02), (0.14, -0.18)]
        shape = [(x + s * p * size, z + q * size) for p, q in wing]
        slab(shape if s < 0 else shape[::-1], colour, 0.08, y)
        rod((x + s * 0.07 * size, y, z + 0.12 * size), (x + s * 0.12 * size, y, z + 0.30 * size), 0.06 * size, colour, 0.005)
        lit(ball((x + s * 0.06 * size, y - 0.12 * size, z + 0.05 * size), 0.035 * size, eye), eye, 1.6)


def crescent(at, radius, colour, y=0.0, bite=0.42):
    points = []
    for k in range(17):
        a = math.radians(50 + 260 * k / 16)
        points.append((at[0] + math.cos(a) * radius, at[1] + math.sin(a) * radius))
    for k in range(1, 12):
        a = math.radians(310 - (260 - 60) * 0 - k * 260 / 12)
        points.append((at[0] + bite * radius + math.cos(a) * radius * 0.74, at[1] + math.sin(a) * radius * 0.78))
    return slab(points[::-1], colour, 0.12, y)


def scythe(size=1.0, blade="eef4ff", edge="9fdcff"):
    rod((-0.42 * size, 0, -0.78 * size), (0.18 * size, 0, 0.66 * size), 0.050 * size, "6a4a3a", sides=8)
    out, back = [], []
    for k in range(11):
        t = k / 10
        a = math.radians(70 + 118 * t)
        out.append((0.10 + math.cos(a) * 0.78 * size, -0.06 + math.sin(a) * 0.74 * size))
        back.append((0.10 + math.cos(a) * (0.78 - 0.26 * (1 - t) ** 0.8) * size, -0.06 + math.sin(a) * (0.74 - 0.26 * (1 - t) ** 0.8) * size))
    slab(out + back[:-1][::-1], blade, 0.09, -0.02)
    lit(slab([(x * 0.985, z * 0.985 - 0.012) for x, z in back] + [(x, z - 0.045) for x, z in back[:-1]][::-1], edge, 0.10, -0.03), edge, 0.9)
    ball((0.18 * size, 0, 0.66 * size), 0.08 * size, IRON)


# ------------------------------------------------------------ frankenstein

def slam():
    fist((0.0, 0.26), 1.15, "c9bdb2", "8f96a8", y=-0.05)
    for a, long in ((-78, 0.62), (-40, 0.44), (0, 0.34), (40, 0.44), (78, 0.62)):
        slab(turned([(-0.07, -0.30), (0.07, -0.30), (0.0, -0.36 - long)], (0, -0.02), math.radians(a * 0.72)), SPARK, 0.08, -0.12)
    slab([(-0.74, -0.44), (0.74, -0.44), (0.66, -0.56), (-0.66, -0.56)], "6d5a4c", 0.30, 0.1)


def living_bolt():
    lit(bolt((0.0, 0.05), 1.55, SPARK, -0.12), SPARK, 0.7)
    for a in (-60, -118, 58, 122):
        slab(turned([(-0.03, 0.42), (0.10, 0.56), (0.02, 0.58), (0.08, 0.80), (-0.10, 0.60), (-0.01, 0.58)], (0, 0), math.radians(a)), "ffffff", 0.06, 0.05)


def jolt():
    for s in (-1, 1):
        block((s * 0.44, 0, -0.10), (0.40, 0.36, 0.58), "c9bdb2" if s > 0 else "a9846e")
        for k in range(4):
            ball((s * 0.26, -0.12, 0.10 - k * 0.14), 0.085, "c9bdb2" if s > 0 else "a9846e", (1.3, 1, 0.85))
        block((s * 0.62, 0, -0.10), (0.12, 0.42, 0.66), IRON)
    bolt((0.0, 0.10), 1.0, "ffe06a", -0.30)
    for x, z in ((-0.34, 0.56), (0.0, 0.76), (0.34, 0.56)):
        star((x, z), 0.13, "fff3b0", y=-0.1)


def second_heart():
    slab([(x * 1.12, z * 1.12 + 0.02) for x, z in heart(26.0)], "d8453e", 0.34, 0.0)
    slab([(x * 0.72 - 0.05, z * 0.72 + 0.08) for x, z in heart(26.0)], "ff8a78", 0.10, -0.20)
    for z in (0.30, 0.06, -0.18):
        rod((-0.10, -0.26, z), (0.16, -0.26, z + 0.05), 0.025, INK)
    rod((0.03, -0.25, 0.44), (0.01, -0.25, -0.34), 0.025, INK)
    for s in (-1, 1):
        rod((s * 0.22, 0, 0.46), (s * 0.30, 0, 0.74), 0.075, BRASS)


# ----------------------------------------------------------------- vampire

def bats():
    bat((-0.02, -0.12), 1.05, "3a2850", -0.15)
    bat((-0.44, 0.48), 0.52, "59427a", 0.1)
    bat((0.44, 0.46), 0.60, "59427a", 0.1)


def red_claws():
    for k in range(4):
        gash(-0.42 + k * 0.28, 0.10 - 0.05 * k, RED if k % 2 == 0 else "ff7886", 1.0 - 0.08 * abs(k - 1.5), -24)
    ball((0.10, -0.1, -0.62), 0.08, RED)


def feast():
    """A goblet of something that is not wine."""
    rod((0, 0, -0.68), (0, 0, -0.60), 0.34, BRASS, 0.26, 14)
    rod((0, 0, -0.60), (0, 0, -0.16), 0.065, BRASS)
    ball((0, 0, -0.38), 0.11, BRASS)
    rod((0, 0, -0.18), (0, 0, 0.34), 0.16, BRASS, 0.42, 14)
    rod((0, 0, 0.33), (0, 0, 0.36), 0.38, "e02a40", 0.38, 14)
    icons.drop((0.0, 0.52), 0.13, "ff3a50", -0.2)
    for s in (-1, 1):
        ball((s * 0.40, 0, 0.16), 0.05, "ff5a68")


def night_flight():
    crescent((0.08, 0.06), 0.66, "dfe2ff")
    bat((0.06, -0.10), 0.92, "3a3560", -0.22)
    for z, x in ((-0.52, -0.2), (-0.64, 0.12)):
        rod((x - 0.34, -0.05, z), (x + 0.34, -0.05, z), 0.06, "a9b0e8", 0.02)


# ---------------------------------------------------------------- werewolf

def rend():
    for k in range(3):
        gash(-0.34 + k * 0.34, 0.0, ("ffd08a", "fff0d0", "ffd08a")[k], 1.08, 26, 0.0, 0.14)
    for x, z in ((-0.62, -0.42), (0.62, 0.40)):
        star((x, z), 0.12, "ffb45a", points=4)


def paw(at, size, colour, claw=PALE, y=0.0):
    x, z = at
    ball((x, y, z - 0.10 * size), 0.34 * size, colour, (1.1, 0.6, 0.88))
    for k in range(4):
        a = math.radians(142 - k * 35)
        tx, tz = x + math.cos(a) * 0.50 * size, z + math.sin(a) * 0.44 * size
        ball((tx, y, tz), 0.15 * size, colour, (0.9, 0.7, 1.15))
        rod((tx, y - 0.05, tz + 0.08 * size), (tx + math.cos(a) * 0.12 * size, y - 0.08, tz + 0.34 * size), 0.055 * size, claw, 0.004)


def pounce():
    paw((0.12, -0.02), 1.05, "8a5f42", y=-0.1)
    for k, (x, z) in enumerate(((-0.62, 0.36), (-0.70, 0.06), (-0.62, -0.26))):
        rod((x - 0.04, 0.05, z), (x + 0.34, 0.05, z - 0.04), 0.05, "ffe0a8", 0.012)


def wolf_head(size=1.0, colour="8d8996", dark="5c5866", up=0.0):
    """From the side, looking right; `up` degrees up."""
    a = math.radians(up)
    slab(turned([(-0.62, -0.62), (-0.10, -0.66), (0.10, -0.30), (0.34, -0.26), (0.66, -0.12), (0.72, 0.04), (0.44, 0.16), (0.20, 0.30),
                 (0.12, 0.40), (-0.06, 0.74), (-0.18, 0.44), (-0.46, 0.34), (-0.40, 0.14), (-0.66, 0.02), (-0.52, -0.20), (-0.76, -0.36)],
                (0, 0), a, size), colour, 0.24)
    slab(turned([(0.10, -0.30), (0.62, -0.30), (0.56, -0.40), (0.20, -0.48)], (0, 0), a, size), dark, 0.18)
    eye = turned([(0.18, 0.14)], (0, 0), a, size)[0]
    lit(ball((eye[0], -0.16, eye[1]), 0.06 * size, "ffc040"), "ffc040", 1.5)
    nose = turned([(0.68, 0.0)], (0, 0), a, size)[0]
    ball((nose[0], -0.04, nose[1]), 0.08 * size, INK)
    for x in (0.34, 0.48):
        p, q = turned([(x, -0.20), (x, -0.36)], (0, 0), a, size)
        rod((p[0], -0.14, p[1]), (q[0], -0.14, q[1]), 0.035 * size, PALE, 0.003)


def howl():
    wolf_head(0.92, "a89a86", "6e6252", 48)
    for k in range(3):
        icons.ring((0.28, 0.40), 0.26 + 0.17 * k, 0.030, "fff0d0", math.radians(20), math.radians(100), 8, -0.05)


def full_moon():
    ball((0.0, 0.15, 0.06), 0.68, "f3efd2", (1, 0.3, 1))
    for x, z, r in ((-0.26, 0.30, 0.13), (0.22, 0.44, 0.09), (0.34, 0.0, 0.10)):
        ball((x, -0.06, z), r, "d9d2ac", (1, 0.4, 1))
    wolf_head(0.72, "4a4456", "322d3c", 42)


# ------------------------------------------------------------- necromancer

def raise_dead():
    """A hand out of the ground."""
    ball((0, 0.05, -0.62), 0.62, "5a4636", (1.15, 0.6, 0.38))
    for s in (-1, 1):
        rod((s * 0.07, 0, -0.52), (s * 0.08, 0, -0.04), 0.060, BONE)
    block((0, 0, 0.08), (0.36, 0.14, 0.24), BONE)
    for k, (a, long) in enumerate(((52, 0.34), (24, 0.52), (4, 0.58), (-16, 0.54), (-36, 0.44))):
        t = math.radians(a)
        root = Vector((-math.sin(t) * 0.16 - 0.0, -0.02, 0.12 + math.cos(t) * 0.06))
        mid = root + Vector((-math.sin(t), 0, math.cos(t))) * long * 0.55
        tip = mid + Vector((-math.sin(t * 0.4), -0.2, math.cos(t * 0.4))) * long * 0.5
        rod(root, mid, 0.050, BONE)
        ball(mid, 0.060, BONE)
        rod(mid, tip, 0.045, BONE, 0.022)
    for x, z in ((-0.58, -0.05), (0.60, -0.14), (0.50, 0.44)):
        flame((x, z), 0.42, "3f9a4a", "7de06a", "e0ffc8")


def spear():
    way = Vector((0.70, 0, 0.62)).normalized()
    a, b = way * -0.92, way * 0.44
    rod(a, b, 0.075, "e6dcc0", 0.065)
    for k in range(5):
        ball(a.lerp(b, 0.15 + 0.2 * k), 0.105, BONE)
    side = Vector((-way.z, 0, way.x))
    tip = way * 1.0
    slab([(p.x, p.z) for p in (b + side * 0.21, tip, b - side * 0.21, b + way * 0.06)][::-1], PALE, 0.14, -0.02)
    for k in (-1, 1):
        c = side * 0.26 * k - way * 0.1
        rod(c - way * 0.42, c + way * 0.30, 0.012, "9cf07a", 0.035)


def grave_dance():
    """Two of them, and a fiddle would not hurt."""
    for s, tone in ((-1, "a8e08a"), (1, "7cc46a")):
        skull((s * 0.36, 0.18 + 0.08 * s), 0.78, y=-0.1 * s, colour=tone, eyes="fff6c0")
        rod((s * 0.36, 0, -0.10), (s * 0.30, 0, -0.44), 0.05, tone)
        rod((s * 0.30, 0, -0.16), (s * 0.66, 0, 0.0 + 0.1 * s), 0.040, tone)
        rod((s * 0.30, 0, -0.44), (s * 0.52, 0, -0.72), 0.045, tone)
        rod((s * 0.30, 0, -0.44), (s * 0.12, 0, -0.70), 0.045, tone)


def last_service():
    rays((0, 0), 0.30, 0.84, 8, "8df0c0", 0.14, 0.2, 0.13)
    skull((0, 0.02), 1.20, colour="d8f5e0", eyes="3fe08a")


# ------------------------------------------------------------------ reaper

def harvest():
    scythe(1.0)
    for x, z in ((0.40, -0.30), (0.56, -0.02), (0.30, -0.62)):
        star((x, z), 0.11, "e4e0ff", points=4)


def soul(at, size, y=0.0):
    x, z = at
    lit(ball((x, y, z), 0.21 * size, "7fe8f2", (1, 0.7, 1.05)), "8ff0f8", 0.7)
    for k, (a, b, w) in enumerate((((0, 0.10), (0.12, 0.40), 0.18), ((0.12, 0.38), (0.02, 0.62), 0.10))):
        lit(rod((x + a[0] * size, y, z + a[1] * size), (x + b[0] * size, y, z + b[1] * size), w * size, "7fe8f2", w * 0.45 * size), "8ff0f8", 0.6)
    for s in (-1, 1):
        ball((x + s * 0.08 * size, y - 0.15 * size, z + 0.02 * size), 0.045 * size, INK, (0.8, 0.5, 1.4))


def soul_edge():
    slab([(-0.66, -0.66), (-0.52, -0.72), (0.70, 0.52), (0.72, 0.72), (0.50, 0.70)][::1], "eef4ff", 0.12, 0.0)
    slab([(-0.52, -0.72), (0.70, 0.52), (0.72, 0.72)], "9fdcff", 0.13, -0.01)
    soul((-0.36, 0.22), 1.05, -0.15)
    soul((0.36, -0.40), 0.85, -0.15)


def deaths_door():
    slab([(-0.50, -0.76), (0.50, -0.76), (0.50, 0.40), (0.30, 0.70), (0.0, 0.80), (-0.30, 0.70), (-0.50, 0.40)], "5a3a4a", 0.20, 0.10)
    lit(slab([(-0.34, -0.72), (0.34, -0.72), (0.34, 0.36), (0.20, 0.54), (0.0, 0.62), (-0.20, 0.54), (-0.34, 0.36)], "ff5a68", 0.10, -0.02), "ff5a68", 0.8)
    slab([(-0.36, -0.74), (0.04, -0.82), (0.04, 0.68), (-0.20, 0.55), (-0.36, 0.36)], "3a2434", 0.10, -0.14)
    ball((-0.05, -0.24, -0.08), 0.055, BRASS)
    skull((-0.17, 0.30), 0.42, y=-0.2, eyes="ff5a68")


def bell_shape(colour, dark, crack=False, tilt=0.0):
    rings = ((-0.50, 0.58), (-0.40, 0.52), (-0.10, 0.36), (0.26, 0.29), (0.42, 0.20), (0.48, 0.04))
    for (z0, r0), (z1, r1) in zip(rings, rings[1:]):
        rod((0, 0, z0), (0, 0, z1), r0, colour, r1, 16)
    rod((0, 0, -0.55), (0, 0, -0.47), 0.60, dark, 0.60, 16)
    rod((0, 0, 0.02), (0, 0, 0.08), 0.355, dark, 0.335, 16)
    ball((0, -0.05, -0.62), 0.13, dark)
    icons.ring((0.0, 0.58), 0.12, 0.045, dark)
    if crack:
        for a, b in (((0.12, -0.46), (0.22, -0.22)), ((0.22, -0.22), (0.10, -0.06)), ((0.10, -0.06), (0.17, 0.12))):
            y = -0.40
            rod((a[0], y - 0.12, a[1]), (b[0], y, b[1]), 0.030, INK, 0.02)


def toll():
    bell_shape("ffd878", "c98f2e")
    for s in (-1, 1):
        for k in range(2):
            mid = 0 if s > 0 else 180
            icons.ring((0, -0.10), 0.72 + 0.14 * k, 0.030, "fff3c8", math.radians(mid - 24), math.radians(mid + 24), 6, -0.1)


# ------------------------------------------------------- those on the paths

def someone(job, size=2.15, turn=-68, up=0.0):
    """His own head, turned to us."""
    hub = bpy.data.objects.new("face", None)
    bpy.context.scene.collection.objects.link(hub)
    before = len(PARTS)
    job()
    for part in PARTS[before:]:
        part.parent = hub
    hub.rotation_euler = (0, 0, math.radians(turn))
    hub.scale = (size, size, size)
    hub.location = (0, 0, up)
    PARTS.append(hub)


def path_frankenstein():
    someone(people.f_head, 2.35)


def path_vampire():
    someone(people.v_head, 2.45, -62, 0.05)


def path_werewolf():
    someone(people.b_head, 2.0, -58, -0.05)


def path_necromancer():
    someone(people.n_head, 1.75, -66, -0.15)


def path_reaper():
    someone(people.r_head, 2.15, -66)


# --------------------------------------------------------------- artifacts

def candle():
    rod((0, 0, -0.62), (0, 0, 0.10), 0.26, "4a4058", 0.24, 12)
    for x, z in ((-0.18, 0.02), (0.02, -0.10), (0.17, -0.02)):
        rod((x, -0.18, 0.10), (x, -0.20, z - 0.14), 0.065, "5d5270", 0.05)
        ball((x, -0.20, z - 0.14), 0.06, "5d5270")
    rod((0, 0, -0.70), (0, 0, -0.60), 0.48, BRASS, 0.42, 14)
    rod((0, 0, 0.10), (0, 0, 0.22), 0.025, INK)
    flame((0, 0.40), 0.85, "7a4ad8", "b48cff", "f4ecff", -0.1)


def crow_skull():
    ball((-0.22, 0, 0.14), 0.42, BONE, (1.05, 0.8, 0.95))
    a, b, c = Vector((0.04, 0, 0.10)), Vector((0.48, 0, -0.04)), Vector((0.74, 0, -0.34))
    rod(a, b, 0.25, "8a7f72", 0.15, 10)
    rod(b, c, 0.15, "6a6058", 0.01, 10)
    rod((0.02, 0, -0.14), (0.44, 0, -0.28), 0.12, "8a7f72", 0.03, 8)
    ball((-0.10, -0.30, 0.18), 0.15, INK, (1, 0.5, 1))
    lit(ball((-0.09, -0.37, 0.18), 0.05, "c86aff"), "c86aff", 1.5)
    for k in range(3):
        slab(turned([(0, 0), (0.09, 0.30), (0, 0.62), (-0.09, 0.30)], (-0.42, 0.30), math.radians(28 + k * 26)), ("3a3548", "524b66", "3a3548")[k], 0.05, 0.1 + 0.02 * k)


def cracked_bell():
    bell_shape("d8a050", "8f6228", True)


def hook():
    points = [Vector((0.0, 0, 0.30))]
    for k in range(11):
        a = math.radians(70 - k * 25)
        points.append(Vector((0.02 + math.cos(a) * 0.36, 0, -0.22 + math.sin(a) * 0.36)))
    for k, (a, b) in enumerate(zip(points, points[1:])):
        w = 0.085 if k < 8 else 0.085 - (k - 7) * 0.026
        rod(a, b, w, "c6ccda", max(w - (0.026 if k >= 7 else 0), 0.006), 9)
        ball(a, w, "c6ccda")
    rod((-0.34, 0, 0.44), (0.34, 0, 0.44), 0.12, "8a4a3a", 0.12, 10)
    rod((0, 0, 0.44), (0, 0, 0.24), 0.075, "c6ccda")
    for s in (-1, 1):
        rod((s * 0.30, 0, 0.44), (s * 0.40, 0, 0.44), 0.14, BRASS, 0.14, 10)
    ball((-0.31, -0.04, -0.42), 0.065, RED)


def wolf_tooth():
    icons.ring((0.0, 0.46), 0.44, 0.035, "8a5a3a", math.radians(200), math.radians(340), 10)
    pts = [Vector((0.02, 0, 0.12)), Vector((0.04, 0, -0.18)), Vector((-0.04, 0, -0.48)), Vector((-0.22, 0, -0.74))]
    for (a, b), (r, s) in zip(zip(pts, pts[1:]), ((0.25, 0.22), (0.22, 0.14), (0.14, 0.01))):
        rod(a, b, r, "fff2d0", s, 10)
    ball(pts[0], 0.25, "efdcae")
    rod((0.02, 0, 0.02), (0.02, 0, 0.16), 0.28, BRASS, 0.26, 10)


def bottled_storm():
    ball((0, 0, -0.16), 0.50, "4a86b8", (1, 0.8, 1))
    ball((0.0, -0.20, -0.14), 0.36, "8fc8ec", (1, 0.5, 1))
    rod((0, 0, 0.26), (0, 0, 0.52), 0.17, "8fc8ec", 0.17, 12)
    rod((0, 0, 0.48), (0, 0, 0.56), 0.22, "c8e4f8", 0.22, 12)
    rod((0, 0, 0.54), (0, 0, 0.74), 0.16, "a8744a", 0.14, 10)
    lit(bolt((0.02, -0.14), 0.72, "fff3a0", -0.46), "fff3a0", 0.8)


def old_ring():
    icons.ring((0, -0.18), 0.44, 0.105, "ffd35a", steps=22)
    ball((0, -0.02, 0.36), 0.25, "ffd35a", (1.1, 0.8, 0.7))
    slab([(-0.24, 0.50), (-0.12, 0.72), (0.12, 0.72), (0.24, 0.50), (0.0, 0.28)][::-1], "d8364a", 0.20, -0.14)
    slab([(-0.12, 0.50), (-0.05, 0.64), (0.07, 0.64), (0.0, 0.40)][::-1], "ff96a4", 0.06, -0.27)


def grave_dirt():
    ball((0, 0, -0.26), 0.52, "9a7450", (1, 0.75, 0.88))
    rod((0, 0, 0.06), (0, 0, 0.26), 0.40, "9a7450", 0.24, 12)
    rod((0, 0, 0.24), (0, 0, 0.30), 0.26, "e0c890", 0.26, 12)
    rod((0, 0, 0.30), (0, 0, 0.46), 0.22, "9a7450", 0.36, 12)
    ball((0, 0, 0.46), 0.33, "4a3424", (1, 0.8, 0.5))
    bones((0.0, -0.26), 0.36, -0.42)


def frozen_heart():
    slab([(x * 1.08, z * 1.08) for x, z in heart(26.0)], "6cc8ee", 0.30, 0.0)
    slab([(x * 0.78 - 0.04, z * 0.78 + 0.05) for x, z in heart(26.0)], "c8f2ff", 0.10, -0.18)
    for a in (0, 60, 120):
        p, q = turned([(0, -0.30), (0, 0.30)], (0, 0.06), math.radians(a))
        rod((p[0], -0.27, p[1]), (q[0], -0.27, q[1]), 0.030, "ffffff")
    for x, z in ((0.60, 0.52), (-0.62, -0.36), (0.52, -0.48)):
        star((x, z), 0.13, "e8fbff", points=4)


def thimble():
    rod((0, 0, -0.52), (0, 0, 0.30), 0.42, "c79af0", 0.31, 16)
    ball((0, 0, 0.30), 0.31, "c79af0", (1, 1, 0.62))
    rod((0, 0, -0.60), (0, 0, -0.46), 0.47, "e6c8ff", 0.46, 16)
    for row in range(4):
        for k in range(-2, 3):
            a = k * 0.42 + (0.2 if row % 2 else 0)
            r = 0.40 - row * 0.030
            ball((math.sin(a) * r, -math.cos(a) * r, -0.32 + row * 0.17), 0.042, "7a4ab0", detail=1)
    rod((-0.62, -0.30, -0.62), (0.60, -0.40, 0.62), 0.028, "eef4ff", 0.012)


def rusty_key():
    icons.ring((0, 0.42), 0.24, 0.080, "c8865a", steps=16)
    rod((0, 0, 0.20), (0, 0, -0.66), 0.080, "c8865a")
    rod((0, 0, 0.18), (0, 0, 0.08), 0.13, "8f5a38")
    for z, long in ((-0.58, 0.32), (-0.38, 0.24)):
        block((0.06 + long / 2, 0, z), (long, 0.12, 0.12), "c8865a")
    ball((0, -0.02, 0.42), 0.10, "8f5a38")


def dead_sand():
    for z in (-0.68, 0.68):
        rod((0, 0, z - 0.06), (0, 0, z + 0.06), 0.46, "8a6a4a", 0.46, 14)
    for s in (-1, 1):
        rod((0, 0, 0), (0, 0, s * 0.60), 0.05, "d8ecf4", 0.36, 14)
        rod((s * 0.38, 0, -0.62), (s * 0.38, 0, 0.62), 0.045, "8a6a4a")
    rod((0, -0.10, -0.60), (0, -0.10, -0.22), 0.33, "e8cc8a", 0.04, 14)
    rod((0, -0.14, 0.10), (0, -0.14, 0.34), 0.05, "e8cc8a", 0.20, 14)
    skull((0, -0.42), 0.40, y=-0.38)


# ------------------------------------------------------------------- others

def shard():
    lit(slab([(-0.10, -0.80), (0.24, -0.30), (0.30, 0.36), (0.04, 0.80), (-0.02, 0.0)], "9a5cf0", 0.26, 0.0), "9a5cf0", 0.35)
    lit(slab([(-0.10, -0.80), (-0.02, 0.0), (0.04, 0.80), (-0.30, 0.30), (-0.34, -0.26)], "d8b4ff", 0.26, 0.0), "d8b4ff", 0.35)
    slab([(0.40, -0.62), (0.58, -0.40), (0.52, -0.12), (0.36, -0.30)], "b684ff", 0.16, -0.1)
    slab([(-0.60, 0.10), (-0.44, 0.28), (-0.50, 0.56), (-0.66, 0.36)], "b684ff", 0.16, -0.1)


def medal(face, rim, ribbon, stars):
    for s in (-1, 1):
        shape = [(s * 0.02, 0.20), (s * 0.24, 0.10), (s * 0.44, 0.78), (s * 0.18, 0.80)]
        slab(shape if s > 0 else shape[::-1], ribbon, 0.08, 0.08)
    wheel((0, 0, -0.16), 0.54, 0.16, rim, 0.4, 24)
    wheel((0, -0.06, -0.16), 0.43, 0.14, face, 0.35, 24)
    for k in range(stars):
        star(((k - (stars - 1) / 2) * 0.27, -0.16 + (0.09 if k == 1 and stars == 3 else 0)), 0.30 if stars == 1 else 0.17, PALE, y=-0.18, thick=0.06)


def medal_0():
    medal("4a4456", "6a6478", "4a4456", 0)


def medal_1():
    medal("d08a52", "8f5630", "b8433e", 1)


def medal_2():
    medal("d4dcea", "8f9ab0", "4a7ad0", 2)


def medal_3():
    medal("ffcf4a", "c98a1e", "8a4ad0", 3)


def trial():
    """A clock with a sword through it."""
    wheel((0, 0.05, -0.04), 0.58, 0.18, "8f9ab0", 0.4, 24)
    wheel((0, -0.03, -0.04), 0.47, 0.14, PALE, 0.35, 24)
    rod((0, 0.05, 0.52), (0, 0.05, 0.72), 0.085, "8f9ab0")
    block((0, 0.05, 0.76), (0.28, 0.16, 0.12), "8f9ab0")
    for k in range(12):
        a = k * math.tau / 12
        block((math.sin(a) * 0.38, -0.13, -0.04 + math.cos(a) * 0.38), (0.05, 0.05, 0.05), INK)
    rod((0, -0.16, -0.04), (0.18, -0.16, 0.20), 0.045, RED, 0.02)
    rod((0, -0.16, -0.04), (-0.16, -0.16, 0.06), 0.045, INK, 0.03)
    ball((0, -0.17, -0.04), 0.06, INK)


def tab_path():
    """A road that parts in five."""
    for k, colour in enumerate(("6fb3a8", "e0485e", "d9984e", "8fc46a", "a89ae0")):
        a = math.radians(62 - k * 31)
        tip = Vector((-math.sin(a) * 0.92, 0, -0.52 + math.cos(a) * 1.10))
        mid = Vector((-math.sin(a) * 0.30, 0, -0.10 + math.cos(a) * 0.20))
        rod((0, 0, -0.44), mid, 0.075, colour)
        rod(mid, tip, 0.075, colour, 0.065)
        lit(ball(tip, 0.155, colour), colour, 0.5)
    rod((0, 0, -0.80), (0, 0, -0.44), 0.10, BONE, 0.085)
    ball((0, -0.02, -0.44), 0.13, BONE)


def plan():
    """A map of what he means to learn."""
    slab([(-0.62, -0.58), (0.50, -0.66), (0.62, 0.52), (-0.52, 0.62)], "f0dfb4", 0.08, 0.05)
    rod((-0.66, 0, 0.62), (0.66, 0, 0.54), 0.085, "d8bf86")
    rod((-0.66, 0, -0.58), (0.56, 0, -0.68), 0.085, "d8bf86")
    spots = [(-0.34, -0.34), (-0.12, 0.06), (0.26, -0.10), (0.30, 0.32)]
    for a, b in zip(spots, spots[1:]):
        rod((a[0], -0.05, a[1]), (b[0], -0.05, b[1]), 0.030, "8a5a3a")
    for k, (x, z) in enumerate(spots):
        ball((x, -0.08, z), 0.12, ("6fc46a", "6fc46a", "e0a84a", "e0485e")[k], (1, 0.5, 1))


ICONS = (
    slam, living_bolt, jolt, second_heart, bats, red_claws, feast, night_flight,
    rend, pounce, howl, full_moon, raise_dead, spear, grave_dance, last_service,
    harvest, soul_edge, deaths_door, toll,
    path_frankenstein, path_vampire, path_werewolf, path_necromancer, path_reaper,
    candle, crow_skull, cracked_bell, hook, wolf_tooth, bottled_storm, old_ring,
    grave_dirt, frozen_heart, thimble, rusty_key, dead_sand,
    shard, medal_0, medal_1, medal_2, medal_3, trial, tab_path, plan,
)


SMALLER = {slam: 0.62, jolt: 0.60, bats: 0.60, howl: 0.56, raise_dead: 0.62, last_service: 0.60, toll: 0.57, tab_path: 0.58,
           path_vampire: 0.60, path_necromancer: 0.60, path_werewolf: 0.64, soul_edge: 0.62, deaths_door: 0.62, crow_skull: 0.62, shard: 0.62,
           harvest: 0.62, candle: 0.62}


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
    share = next((a for a in only if "/" in a), "0/1").split("/")
    only = [a for a in only if "/" not in a]
    for index, job in enumerate(ICONS):
        if only and job.__name__ not in only or index % int(share[1]) != int(share[0]):
            continue
        props.MOOD = None
        job()
        hub = bpy.data.objects.new("hub", None)
        bpy.context.scene.collection.objects.link(hub)
        for part in PARTS:
            if part.parent is None:
                part.parent = hub
        size = SMALLER.get(job, 0.66)
        hub.scale, hub.location = (size, size, size), (0, 0, 0.5)
        PARTS.append(hub)
        bpy.context.scene.render.filepath = os.path.join(outdir, "icon_%03d.png" % index)
        bpy.ops.render.render(write_still=True)
        base._delete(list(PARTS))
        PARTS.clear()
        print("ICON %s" % job.__name__)
    return 0


if __name__ == "__main__":
    sys.exit(main())
