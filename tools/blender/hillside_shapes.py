"""The shapes the hillside is built from: stones, crystals, trees, snow, cloth.

Used by hillside_things.py and make_hillside.py. Everything is faceted and
painted facet by facet, like the boulder, from a few near shades of one colour.
"""

import math
import os
import random
import sys

from mathutils import Vector  # type: ignore

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_props as props  # noqa: E402
import make_scatter as base  # noqa: E402
from make_props import ball, block, rod, sheet_of, wheel  # noqa: E402,F401

BARK, PALE_BARK = "5d4229", "8b7a66"
SNOW, SNOW_SHADE = "f1f6fb", "cfdeec"
DRIFT = (SNOW, SNOW, SNOW_SHADE)
ICE = ("bfe6f5", "93cfe8", "6db6da", "d9f2fa")
SLATE = ("4b4e5c", "5c6070", "3b3d49")
RED_ROCK = ("a9583a", "bf7248", "8e4630", "cf9360")
PALE_STONE = ("cfc3ae", "b9ab94", "ddd3c0")
MOON = ("8d857e", "756d68", "a39b93")
GOLD = ("d9a93a", "e9c25a", "c08d2a")
LEAF = ("5f8f38", "6fa042", "4f7d30", "7fae4c")
FIR = ("2f5a3a", "386a42", "284d33")
SNOWY_FIR = ("34594a", "3f6a57", "2b4c40")
MOSS = ("5f7f36", "6d8f40", "51702e")
CHAR = ("3a3338", "2f2a2f", "463d41")
WHEAT = ("e3c266", "d3ab4a", "f0d88c", "c39a3e")
TEAL = ("2fae9f", "4fcab9", "1d877b", "86dfd2")
AMBER = ("e09a38", "efb860", "c27a24")


# --------------------------------------------------------------------- paint

def paints(obj, colours, roughness=0.85, glow=0.0):
    """Every colour as a material of `obj`, with no facet given one yet."""
    if obj in props.PARTS:
        props.PARTS.remove(obj)
    obj.data.materials.clear()
    for colour in colours:
        props.paint(obj, colour, roughness, glow)
        props.PARTS.pop()
    props.PARTS.append(obj)
    return obj


def dapple(obj, colours, rng, glow=0.0):
    """Give every facet one of `colours`, the way the boulder's are."""
    paints(obj, colours, 0.3 if glow else 0.85, glow)
    for polygon in obj.data.polygons:
        polygon.material_index = rng.randrange(len(colours))
    return obj


def lit(colour, glow):
    """Make the last thing built shine."""
    return paints(props.PARTS[-1], (colour,), 0.5, glow)


def strata(obj, rng, colours=RED_ROCK, every=0.52):
    """Paint it in beds, level all the way across like the ones in the hill."""
    paints(obj, colours)
    for polygon in obj.data.polygons:
        bed = polygon.center.z / every + rng.uniform(-0.12, 0.12)
        polygon.material_index = int(bed) % len(colours)
    return obj


# --------------------------------------------------------------------- stone

def tube(points, sides, colour, cap=False):
    """Rings of `sides` points each, joined up."""
    faces, rings = [], len(points) // sides
    for k in range(rings - 1):
        for n in range(sides):
            a, b = k * sides + n, k * sides + (n + 1) % sides
            faces += [(a, b, b + sides), (a, b + sides, a + sides)]
    if cap:
        faces.append(tuple((rings - 1) * sides + n for n in range(sides)))
    return sheet_of(points, faces, colour)


def lump(rng, at, size, colours, stretch=(1, 1, 1), rough=0.16, detail=2, turn=0.0):
    """A stone, a bush or a heap of snow, by how rough it is."""
    obj = ball(at, size, colours[0], stretch, turn, detail)
    for vertex in obj.data.vertices:
        vertex.co *= rng.uniform(1.0 - rough, 1.0 + rough * 0.7)
    return dapple(obj, colours, rng)


def crag(rng, x, y, wide, tall, colours, lean=0.0, sides=6, top=0.35, rings=4,
         foot=-0.1):
    """A standing rock: a few jagged rings on top of each other."""
    points = []
    for k in range(rings + 1):
        s = k / rings
        r = wide * 0.5 * (1.0 + (top - 1.0) * s ** 1.3) * rng.uniform(0.86, 1.12)
        for n in range(sides):
            a = n * math.tau / sides + 0.3
            q = r * rng.uniform(0.84, 1.14)
            bump = rng.uniform(-0.06, 0.10) * tall if k else 0.0
            points.append((x + lean * s + math.cos(a) * q, y + math.sin(a) * q * 0.8,
                           foot + (tall - foot) * s + bump))
    return dapple(tube(points, sides, colours[0], True), colours, rng)


def bow(rng, half, high, thick, thin, sides, rings, rough):
    """An arch of rock or ice, as a tube to be painted."""
    points = []
    for k in range(rings):
        a = math.pi * k / (rings - 1)
        r = thick - (thick - thin) * math.sin(a)
        way = Vector((math.cos(a), 0, math.sin(a) * 1.1)).normalized()
        for n in range(sides):
            t = n * math.tau / sides
            q = r * rng.uniform(1.0 - rough, 1.0 + rough)
            p = Vector((math.cos(a) * half, 0, math.sin(a) * high)) + way * math.cos(t) * q
            points.append((p.x, math.sin(t) * q * 0.95, p.z - 0.15))
    return tube(points, sides, "888888")


def spike(a, b, radius, colours, rng, sides=6, glow=0.0, blunt=0.72):
    """A crystal: a straight prism, then a point."""
    a, b = Vector(a), Vector(b)
    along = (b - a).normalized()
    u = along.cross(Vector((0.2, 1, 0.1))).normalized()
    v = along.cross(u)
    points, faces, off = [], [], rng.uniform(0, 1)
    for s, r in ((0.0, 0.80), (blunt, 1.0)):
        for n in range(sides):
            t = (n + off) * math.tau / sides
            points.append(tuple(a + (b - a) * s
                                + (u * math.cos(t) + v * math.sin(t)) * radius * r))
    points.append(tuple(b + u * radius * rng.uniform(-0.3, 0.3)))
    for n in range(sides):
        m = (n + 1) % sides
        faces += [(n, m, m + sides, n + sides), (n + sides, m + sides, 2 * sides)]
    return dapple(sheet_of(points, faces, colours[0]), colours, rng, glow)


def pebbles_of(rng, colours):
    for x, r in ((-0.18, 0.075), (-0.04, 0.055), (0.08, 0.095), (0.20, 0.05)):
        lump(rng, (x, 0, r * 0.35), r, colours, (1.25, 0.9, 0.75), 0.16, 1)


# -------------------------------------------------------------------- growing

def branch(rng, a, way, long, thick, colour, depth, spread=0.6, tips=None):
    """A bare bough that forks."""
    b = Vector(a) + way * long
    rod(a, b, thick, colour, thick * 0.66, sides=6)
    if depth == 0:
        if tips is not None:
            tips.append(b)
        return
    for side in (-1, 1) if depth > 1 or rng.random() < 0.8 else (1,):
        turn = side * rng.uniform(0.5, 1.0) * spread
        c, s = math.cos(turn), math.sin(turn)
        out = Vector((way.x * c + way.z * s, rng.uniform(-0.15, 0.15),
                      -way.x * s + way.z * c)).normalized()
        branch(rng, b, out, long * rng.uniform(0.62, 0.80), thick * 0.64, colour,
               depth - 1, spread, tips)


def conifer(rng, x, y, tall, wide, colours, snow=False, tiers=5):
    rod((x, y, -0.1), (x, y, tall * 0.5), tall * 0.030, BARK, sides=7)
    sides = 9
    for k in range(tiers):
        s = k / tiers
        low = tall * (0.13 + 0.80 * s)
        r = wide * 0.5 * (1.0 - s) ** 0.85 + 0.06
        high = low + tall * 0.34 * (1.0 - s * 0.45)
        layers = [(0.0, colours, 1.0)]
        if snow:
            layers.append((0.045, DRIFT, 0.86))
        for lift, paint, share in layers:
            ring = []
            for n in range(sides):
                a, q = n * math.tau / sides + k * 0.5, rng.uniform(0.84, 1.12)
                ring.append((x + math.cos(a) * r * share * q,
                             y + math.sin(a) * r * share * q,
                             low + lift * tall + (0.10 * r if n % 2 else -0.10 * r)
                             + (0.25 * r if share < 1 else 0)))
            tip = (x + rng.uniform(-0.02, 0.02), y, min(high + lift * tall * 0.4, tall))
            dapple(sheet_of(ring + [tip], [(n, (n + 1) % sides, sides)
                                           for n in range(sides)], paint[0]), paint, rng)


def crown(rng, x, y, z, size, colours, count=7, flat=0.82):
    """The leaves of a broad tree: lumps about a middle."""
    lump(rng, (x, y, z), size * 0.72, colours, (1.1, 0.9, flat), 0.14)
    for k in range(count):
        a = k * math.tau / count + rng.uniform(-0.2, 0.2)
        lump(rng, (x + math.cos(a) * size * 0.62, y + rng.uniform(-0.35, 0.35) * size,
                   z + math.sin(a) * size * 0.44), size * rng.uniform(0.36, 0.50),
             colours, (1.1, 0.95, 0.92), 0.16)


def grass(rng, count, spread, low, high, colours, lean=0.0, thick=0.020, y=0.12):
    for _ in range(count):
        x, yy = rng.uniform(-spread, spread), rng.uniform(-y, y)
        tall = rng.uniform(low, high) * (1.0 - 0.35 * abs(x) / max(spread, 0.01))
        bend = lean * tall + rng.uniform(-0.22, 0.22) * tall
        mid = (x + bend * 0.35, yy, tall * 0.6)
        rod((x, yy, -0.03), mid, thick, rng.choice(colours), thick * 0.8, sides=4)
        rod(mid, (x + bend, yy, tall), thick * 0.8, rng.choice(colours), 0.001, sides=4)


def fern_of(rng, size, fronds):
    for k in range(fronds):
        out = (k - (fronds - 1) / 2.0) / max((fronds - 1) / 2.0, 1)
        last = Vector((0, rng.uniform(-0.05, 0.05), 0))
        tall = size * rng.uniform(0.78, 1.0) * (1.0 - 0.35 * abs(out))
        for n in range(1, 8):
            s = n / 7.0
            at = Vector((out * size * 0.72 * s ** 1.15, last.y,
                         tall * math.sin(s * (1.6 + 0.6 * abs(out)))))
            rod(last, at, size * 0.018, "3d5f2c", size * 0.014, sides=5)
            along = (at - last).normalized()
            side = Vector((-along.z, 0, along.x))
            leaf = size * 0.21 * (1.0 - s * 0.72)
            for way in (-1, 1):
                tip = at + side * way * leaf + along * leaf * 0.5
                sheet_of([tuple(at - along * leaf * 0.22), tuple(tip),
                          tuple(at + along * leaf * 0.28 + Vector((0, -0.01, 0)))],
                         [(0, 1, 2)], rng.choice(("4f8038", "5f9142", "437031")))
            last = at


def toadstool(x, y, tall, r, cap, spots=True):
    rod((x, y, -0.05), (x, y, tall), r * 0.30, "e6dcc6", r * 0.22, sides=9)
    obj = ball((x, y, tall), r, cap, (1.0, 0.9, 0.62))
    for vertex in obj.data.vertices:
        if vertex.co.z < 0:
            vertex.co.z *= 0.15
    if spots:
        for a, q in ((-0.55, 0.45), (0.35, 0.25), (0.75, 0.60), (-0.05, 0.75),
                     (-0.80, 0.18)):
            ball((x + a * r * 0.85, y - r * 0.74 * (1 - q * 0.5), tall + q * r * 0.46),
                 r * 0.12, "f2ece0", detail=1)


def roots_at(rng, count, long, thick, colours):
    """They come through the surface, which is the top of the frame."""
    for k in range(count):
        x = (k - (count - 1) / 2.0) * 0.24 + rng.uniform(-0.1, 0.1)
        at = Vector((x * 0.5, 0.1, 0.15))
        way, r = x * 0.9, thick * rng.uniform(0.7, 1.1)
        deep, steps, colour = long * rng.uniform(0.55, 1.0), 7, rng.choice(colours)
        for s in range(steps):
            way += rng.uniform(-0.45, 0.45) - way * 0.25
            to = at + Vector((way * deep / steps * 0.8, 0, -deep / steps))
            rod(at, to, r, colour, r * 0.78, sides=6)
            if s in (2, 4):
                side = rng.choice((-1, 1))
                rod(to, to + Vector((side * deep * 0.16, 0, -deep * 0.12)), r * 0.6,
                    colour, 0.004, sides=5)
            at, r = to, r * 0.78


# ------------------------------------------------------------- snow and cloth

def snow_on(rng, x, y, z, wide, deep=0.5, thick=0.22):
    lump(rng, (x, y, z), wide * 0.5, DRIFT, (1.0, deep, thick / (wide * 0.5)), 0.10)


def icicle_row(rng, x0, x1, y, z, long):
    x = x0
    while x < x1:
        rod((x, y, z + 0.05), (x, y, z - long * rng.uniform(0.35, 1.0)), 0.045,
            rng.choice(ICE), 0.002, sides=5)
        x += rng.uniform(0.09, 0.16)


def rope(points, radius=0.022, colour=props.ROPE, sag=0.0):
    for a, b in zip(points, points[1:]):
        a, b, last = Vector(a), Vector(b), Vector(a)
        steps = 8 if sag else 1
        for k in range(1, steps + 1):
            s = k / steps
            at = a.lerp(b, s) - Vector((0, 0, sag * 4 * s * (1 - s)))
            rod(last, at, radius, colour, sides=5)
            last = at


def flag(x, y, z, wide, tall, colour, rng, torn=False, waves=7.0):
    """A cloth blowing from its pole; in rags, if it is torn."""
    points, faces, steps = [], [], 8
    for k in range(steps + 1):
        s = k / steps
        wave = 0.09 * abs(wide) * math.sin(s * waves) * s
        rag = rng.uniform(0.0, 0.5) * tall * s if torn else 0.0
        points += [(x + s * wide, y + wave * 2, z + wave - rag * 0.3),
                   (x + s * wide, y + wave * 2, z - tall + wave + rag)]
        if k and torn and k in (5, 7):
            faces.append((k * 2 - 2, k * 2, k * 2 - 1))
        elif k:
            faces.append((k * 2 - 2, k * 2, k * 2 + 1, k * 2 - 1))
    return sheet_of(points, faces, colour)


def dome(at, r, way, colour, inner="b9c2cc"):
    """A shallow dish, open towards `way`."""
    at, way = Vector(at), way.normalized()
    u = way.cross(Vector((0, 0.3, 1))).normalized()
    v = way.cross(u)
    sides, points = 14, []
    for s in (0.02, 0.5, 1.0):
        for n in range(sides):
            a = n * math.tau / sides
            points.append(tuple(at + (u * math.cos(a) + v * math.sin(a)) * r * s
                                + way * r * 0.42 * s * s))
    dapple(tube(points, sides, colour), (colour, inner), random.Random(3))
    return at, way


# --------------------------------------------------------------------- buried

def socket(rng, wide, tall, colour):
    """The hole in the mountain that something buried lies in."""
    sides, ring = 11, [(0, 1.0, 0)]
    for n in range(sides):
        a, q = n * math.tau / sides, rng.uniform(0.82, 1.08)
        ring.append((math.cos(a) * wide * 0.5 * q, 0.9, math.sin(a) * tall * 0.5 * q))
    sheet_of(ring, [(0, (n + 1) % sides + 1, n + 1) for n in range(sides)], colour)


def shine(obj, glow):
    for material in obj.data.materials:
        node = material.node_tree.nodes["Principled BSDF"]
        base._set_if_present(node, "Emission Color",
                             node.inputs["Base Color"].default_value)
        base._set_if_present(node, "Emission Strength", glow)


def vein(rng, colours, rock, glow=0.0, wide=2.4):
    """Ore: a crooked seam of darker rock with nuggets shining in it."""
    path = []
    for k in range(7):
        s = k / 6.0
        path.append(((s - 0.5) * wide, 0.30 * math.sin(s * 5.0 + 0.6) + (s - 0.5) * 0.9))
    upper, lower = [], []
    for k, (x, z) in enumerate(path):
        fat = 0.30 * math.sin(math.pi * (0.06 + 0.88 * k / 6.0)) * rng.uniform(0.8, 1.25)
        upper.append((x, 0.5, z + fat))
        lower.append((x, 0.5, z - fat))
    dapple(sheet_of(upper + lower, [(k, k + 1, 8 + k, 7 + k) for k in range(6)], rock[0]),
           rock, rng)
    for _ in range(26):
        k, s = rng.randrange(6), rng.random()
        x = path[k][0] + (path[k + 1][0] - path[k][0]) * s
        z = path[k][1] + (path[k + 1][1] - path[k][1]) * s
        size = rng.choice((0.05, 0.07, 0.09, 0.13))
        nugget = lump(rng, (x, 0.1, z + rng.uniform(-0.13, 0.13)), size, colours,
                      (1.2, 0.7, 0.9), 0.22, 1, rng.uniform(-0.6, 0.6))
        if glow:
            shine(nugget, glow)


def geode(rng, shell, colours, glow, wide=1.9):
    """A hollow stone lined with crystals that all point inward."""
    sides, outer, inner = 13, [], []
    for n in range(sides):
        a, q = n * math.tau / sides, rng.uniform(0.88, 1.06)
        outer.append((math.cos(a) * wide * 0.5 * q, 0.4, math.sin(a) * wide * 0.40 * q))
        inner.append((math.cos(a) * wide * 0.36 * q, 0.1, math.sin(a) * wide * 0.28 * q))
    dapple(tube(outer + inner, sides, shell[0]), shell, rng)
    sheet_of([(0, 0.8, 0)] + [(x, 0.8, z) for x, _y, z in outer],
             [(0, (n + 1) % sides + 1, n + 1) for n in range(sides)], shell[-1])
    for n in range(sides * 2):
        a = n * math.tau / (sides * 2) + rng.uniform(-0.08, 0.08)
        foot = Vector((math.cos(a) * wide * 0.36, 0.2, math.sin(a) * wide * 0.28))
        tip = foot * rng.uniform(0.30, 0.66)
        tip.y = rng.uniform(-0.2, 0.2)
        spike(foot, tip, wide * rng.uniform(0.028, 0.045), colours, rng, 5, glow)


def spiral(size, colours, turns, fat, ribs=False):
    """A coiled shell, seen from the side."""
    steps = int(turns * 16)
    for k in range(steps):
        s = k / steps
        a, r = s * turns * math.tau, size * (1.0 - s) ** 0.85
        way = Vector((math.cos(a), 0, math.sin(a)))
        at = way * r + Vector((0, 0.1 - s * 0.25, 0))
        q = max(fat * (1.0 - s) ** 0.8, 0.02)
        ball(at, q * 1.12, colours[k % len(colours)], (1, 0.7, 1), detail=1)
        if ribs and k % 2 == 0:
            near = Vector((0, -q * 0.75, 0))
            rod(at - way * q * 0.9 + near, at + way * q * 0.9 + near, q * 0.16,
                colours[-1], sides=4)


def bone(a, b, r, colour="ddd2bb"):
    a, b = Vector(a), Vector(b)
    rod(a, b, r, colour, sides=6)
    side = Vector((-(b - a).z, 0, (b - a).x)).normalized() * r * 0.9
    for at in (a, b):
        for way in (-1, 1):
            ball(at + side * way, r * 1.25, colour, detail=1)
