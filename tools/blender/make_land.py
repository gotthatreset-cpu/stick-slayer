"""Model one land: its stretches of ground, everything that stands on it, and
where each thing goes.

    blender --background --python tools/blender/make_land.py -- <land>
    blender --background --python tools/blender/make_land.py -- common

Writes assets/models/lands/<land>.glb and data/lands/<land>.json; "common" is
what every land can have: milestones, a boss's banners, what a world adds.

THE ROAD IS STRAIGHT HERE. A stretch ("tile") is LONG metres of it, from the far
edge of the island to the near one, and any tile fits behind any other because
all of them are the same at both ends. land.gdshader bends them to Road.bend(),
so one mesh serves wherever it is laid and nothing is built while he runs.

    a b c d   ordinary stretches, each with a little story of its own
    out, in   the island breaks off and a bridge leads on; and lands again. One
              after the other, of one land or of two.

In here x is along the road, y is AWAY from the near side and z is up. The game
has side = -y. The data file gives, for each tile and each kind of thing, five
numbers a piece: x, side, height, turn about the vertical, and size. A thing with
a `count` in land_list.py is a kind of its own, drawn as a MultiMesh; one that
only a story has is baked into that tile. `lamps` is where something shines.

A vertex colour's alpha says how much it shines: 1 not at all, 0 fully.
"""

import json
import math
import os
import random
import sys

import bmesh  # type: ignore
import bpy  # type: ignore
from mathutils import Matrix, Vector, noise  # type: ignore

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import dark_things  # noqa: E402
import grim  # noqa: E402
import hillside_things as old  # noqa: E402
import land_things as new  # noqa: E402
import make_props as props  # noqa: E402
import roadside_things as road  # noqa: E402
from hillside_shapes import *  # noqa: E402,F401,F403
from land_list import LANDS, COMMON  # noqa: E402

ROOT = os.path.join(HERE, "..", "..")
LONG = 12.0
FAR, NEAR = -8.8, 6.4          # the island's edges at a tile's ends, as `side`
PATH = 1.62
TO_CAMERA = Vector((-0.72, 0.69))  # (x, side): where he is looked at from


# ------------------------------------------------------------------- triangles

class Soup:
    def __init__(self):
        self.verts, self.faces, self.paint = [], [], []

    def add(self, points, faces, colours, glow=0.0):
        """Points are (x, side, height). One colour, or one for each face."""
        first = len(self.verts)
        self.verts += [(p[0], -p[1], p[2]) for p in points]
        for k, face in enumerate(faces):
            self.faces.append(tuple(first + v for v in face))
            self.paint.append((colours if isinstance(colours, str) else colours[k], glow))

    def build(self, name):
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata(self.verts, [], self.faces)
        mesh.update()
        colour_faces(mesh, self.paint)
        obj = bpy.data.objects.new(name, mesh)
        bpy.context.collection.objects.link(obj)
        return obj


MOOD = grim.LANDS[""]


class Done(tuple):
    """A colour that has been through grim.py already."""


def colour_faces(mesh, paint):
    for attribute in list(mesh.color_attributes):
        mesh.color_attributes.remove(attribute)
    col = mesh.color_attributes.new("Col", "BYTE_COLOR", "CORNER")
    for face, (colour, glow) in zip(mesh.polygons, paint):
        face.use_smooth = False
        if not isinstance(colour, Done):
            colour = grim.rgb(colour)
            if glow <= 0.0:
                tint, share, sat, dark = MOOD
                colour = grim.grim(colour, tint, share, sat, dark)
        rgb = colour
        for i in face.loop_indices:
            col.data[i].color_srgb = (*rgb, 1.0 - min(glow / 2.2, 1.0))
    mesh.color_attributes.active_color = col


def mixed(a, b, t):
    p, q = (tuple(int(c[i:i + 2], 16) for i in (0, 2, 4)) for c in (a, b))
    return "%02x%02x%02x" % tuple(round(x + (y - x) * t) for x, y in zip(p, q))


def smooth(a, b, x):
    t = min(max((x - a) / (b - a), 0.0), 1.0)
    return t * t * (3 - 2 * t)


# ------------------------------------------------------------------- the ground

class Tile:
    """The shape of one stretch: its edges, how high it is, what is ground."""

    def __init__(self, name, seed, bites):
        self.name, self.seed, self.bites = name, seed, bites
        self.rng = random.Random(seed)

    def window(self, x):
        """0 at both ends and 1 between, so that tiles fit."""
        return smooth(0.0, 2.2, x) * (1.0 - smooth(LONG - 2.2, LONG, x))

    def far(self, x):
        s = FAR + self.window(x) * 0.7 * noise.noise((x * 0.35, self.seed * 7.7, 0))
        for where, at, wide, deep in self.bites:
            if where == "far":
                s += deep * math.exp(-((x - at) / wide) ** 2) * self.window(x)
        return s

    def near(self, x):
        s = NEAR + self.window(x) * 0.6 * noise.noise((x * 0.4, self.seed * 3.1, 5))
        for where, at, wide, deep in self.bites:
            if where == "near":
                s -= deep * math.exp(-((x - at) / wide) ** 2) * self.window(x)
        return s

    def ends(self, side):
        """From where to where there is ground, this far to the side."""
        ragged = 0.45 * noise.noise((side * 0.8, self.seed, 9)) + 0.25 * noise.noise((side * 2.1, self.seed, 3))
        round_off = 0.055 * max(0.0, abs(side + 1.2) - 1.6) ** 1.9
        if self.name == "out":
            return 0.0, 7.4 + ragged - round_off
        if self.name == "in":
            return 4.6 + ragged + round_off, LONG
        return 0.0, LONG

    def height(self, x, side):
        away = abs(side) - 2.1
        if away <= 0:
            return 0.0
        rise = smooth(0.0, 4.5, away) * (0.26 if side < 0 else 0.10)
        bump = noise.noise((x * 0.45, side * 0.45, self.seed * 1.3)) * self.window(x) \
            + 0.4 * noise.noise((side * 0.7, 3.3, 0))
        return rise * (1.0 + 0.9 * bump)

    def holds(self, x, side, room):
        a, b = self.ends(side)
        ends_ok = (a <= 0.0 or x > a + room) and (b >= LONG or x < b - room)
        return ends_ok and self.far(x) + room < side < self.near(x) - room


def ground(soup, tile, look):
    rng, nx = tile.rng, 16
    rows = [("far", k / 7) for k in range(7)] + [("way", -1.9), ("way", -1.0), ("way", 0.0),
            ("way", 1.0), ("way", 1.9)] + [("near", k / 5) for k in range(1, 6)]
    nj = len(rows)
    grid = {}
    for i in range(nx + 1):
        for j, (kind, v) in enumerate(rows):
            guess = v if kind == "way" else (-5.0 if kind == "far" else 4.0)
            a, b = tile.ends(guess)
            x = a + (b - a) * i / nx
            side = v if kind == "way" else tile.far(x) + (-1.9 - tile.far(x)) * v if kind == "far" \
                else 1.9 + (tile.near(x) - 1.9) * v
            if 0 < i < nx and 0 < j < nj - 1:
                x += rng.uniform(-0.24, 0.24)
                side += rng.uniform(-0.20, 0.20) * (0.4 if kind == "way" else 1.0)
            grid[i, j] = (x, side, tile.height(x, side))
    for i in range(nx):
        for j in range(nj - 1):
            ring = [grid[i, j], grid[i + 1, j], grid[i + 1, j + 1], grid[i, j + 1]]
            faces = ((0, 3, 2), (0, 2, 1)) if (i + j) % 2 else ((0, 3, 1), (3, 2, 1))
            paint = []
            for face in faces:
                x = sum(ring[v][0] for v in face) / 3
                side = sum(ring[v][1] for v in face) / 3
                patch = noise.noise((x * 0.42, side * 0.42, tile.seed)) * (0.3 + 0.7 * tile.window(x)) \
                    + 0.5 * noise.noise((x * 1.3, side * 1.3, 2.0)) + rng.uniform(-0.12, 0.12)
                tones = look["ground"]
                tone = tones[0] if patch < -0.14 else tones[1] if patch < 0.20 else tones[2]
                if abs(side) < PATH + rng.uniform(-0.2, 0.25):
                    tone = rng.choice(look["joint"])
                paint.append(tone)
            soup.add(ring, faces, paint)

    # Its edges, as one line all the way round from the near left corner.
    loops = [[(grid[i, nj - 1], (0, 1)) for i in range(nx + 1)], [(grid[i, 0], (0, -1)) for i in range(nx, -1, -1)]]
    if tile.name == "out":
        loops = [loops[0] + [(grid[nx, j], (1, 0)) for j in range(nj - 2, 0, -1)] + loops[1]]
    elif tile.name == "in":
        loops = [loops[1] + [(grid[0, j], (-1, 0)) for j in range(1, nj - 1)] + loops[0]]
    for loop in loops:
        cliff(soup, tile, look, loop)


def cliff(soup, tile, look, loop):
    """What is under the turf, all the way down to where nobody looks."""
    rng, rock = tile.rng, look["rock"]
    steps = ((0.0, 0.0), (0.16, -0.10), (0.55, 0.06), (1.35, 0.10), (1.5, 0.45), (2.7, 0.70), (3.0, 1.15),
             (4.6, 1.9), (6.6, 3.4))
    tops = [look["lip"], look["soil"], rock[0], rock[0], rock[1], rock[1], rock[2], rock[-1]]
    points = []
    for n, (top, out) in enumerate(loop):
        x, side, high = top
        end = x < 1e-3 or x > LONG - 1e-3
        if 0 < n < len(loop) - 1 and not end:
            a, b = loop[n - 1][0], loop[n + 1][0]
            way = Vector((b[0] - a[0], b[1] - a[1]))
            out = Vector((-way.y, way.x)).normalized()
            middle = Vector((6.0 if tile.name not in ("out", "in") else 3.5 if tile.name == "out" else 8.5, -1.2))
            if out.dot(Vector((x, side)) - middle) < 0:
                out = -out
        fixed = random.Random("%d %d" % (side > 0, 5)) if end else rng
        column = []
        for depth, into in steps:
            shake = 0.0 if depth == 0 else 0.10 + 0.07 * depth
            push = -into + fixed.uniform(-shake, shake)
            column.append((x + (0 if end else out[0] * push), side + (out[1] if not end else (1 if side > 0 else -1)) * push,
                           high - depth * (1.0 + (fixed.uniform(-0.10, 0.10) if depth else 0))))
        points.append(column)
    for n in range(len(points) - 1):
        mid = [(points[n][0][k] + points[n + 1][0][k]) / 2 for k in range(2)]
        hidden = mid[1] < -3 and abs(points[n][0][1] - points[n + 1][0][1]) < 0.8
        for k in range(len(steps) - 1):
            if hidden and k > 1:
                break
            ring = [points[n][k], points[n + 1][k], points[n + 1][k + 1], points[n][k + 1]]
            colour = tops[k]
            paint = [mixed(colour, rng.choice(rock), rng.uniform(0.0, 0.35)) if k > 1
                     else mixed(colour, look["ground"][0], rng.uniform(0, 0.4) if k == 0 else 0.0) for _ in range(2)]
            soup.add(ring, ((0, 1, 2), (0, 2, 3)) if rng.random() < 0.5 else ((0, 1, 3), (1, 2, 3)), paint)
        if mid[1] > 1.5 or tile.name == "in":
            if rng.random() < look.get("roots", 0.5):
                at, long = points[n][1], rng.uniform(0.5, 1.5)
                wide = rng.uniform(0.04, 0.09)
                soup.add([(at[0] - wide, at[1] + 0.10, at[2]), (at[0] + wide, at[1] + 0.10, at[2]),
                          (at[0] + rng.uniform(-0.2, 0.2), at[1] + 0.02, at[2] - long)], ((0, 1, 2),),
                         rng.choice(look["hang"]))
    # Shelves that stick out of it, with a little of the land on top.
    if tile.name not in ("out",):
        for _ in range(2):
            n = rng.randrange(2, len(points) - 2)
            at, r = points[n][3], rng.uniform(0.45, 0.75)
            if at[1] < 1.0:
                continue
            shelf(soup, rng, at[0], at[1] + 0.15, at[2] + rng.uniform(-0.5, 0.1), r, look)


def shelf(soup, rng, x, side, z, r, look, deep=0.9):
    n = 7
    top = [(x + math.cos(k * math.tau / n) * r * rng.uniform(0.85, 1.15),
            side + math.sin(k * math.tau / n) * r * 0.8 * rng.uniform(0.85, 1.15), z) for k in range(n)]
    low = [(x + (p[0] - x) * 1.02, side + (p[1] - side) * 1.02, z - 0.14) for p in top]
    foot = (x, side, z - r * 1.5 * deep)
    soup.add([(x, side, z + 0.05)] + top, [(0, k + 1, (k + 1) % n + 1) for k in range(n)],
             [rng.choice(look["ground"]) for _ in range(n)])
    soup.add(top + low, [(k, k + n, (k + 1) % n + n, (k + 1) % n) for k in range(n)], look["lip"])
    soup.add(low + [foot], [(k, n, (k + 1) % n) for k in range(n)],
             [mixed(look["rock"][0], rng.choice(look["rock"]), 0.5) for _ in range(n)])


# --------------------------------------------------------------------- the path

def cut(ring, middle, normal):
    """Keep what lies on this side of a line."""
    out = []
    for a, b in zip(ring, ring[1:] + ring[:1]):
        da, db = (a - middle).dot(normal), (b - middle).dot(normal)
        if da <= 0:
            out.append(a)
        if (da < 0) != (db < 0) and abs(da - db) > 1e-9:
            out.append(a.lerp(b, da / (da - db)))
    return out


def stones(look, seed):
    """Places for the middles of flagstones, the same at both ends of a tile."""
    size = look.get("stone", 0.60)
    shake = look.get("shake", 0.30)
    nx, ny = round(LONG / size), max(round(2 * PATH / size / 0.92), 3)
    edge, own, seeds = random.Random("edge"), random.Random(seed), []
    for j in range(ny + 1):
        for i in range(nx):
            rng = edge if i < 2 or i >= nx - 2 else own
            x = (i + (0.5 if j % 2 else 0.0) + 0.25 + rng.uniform(-shake, shake)) * LONG / nx
            side = (j - ny / 2) * 2 * PATH / ny * 0.96 + rng.uniform(-shake, shake) * size * 0.8
            seeds.append((Vector((x, side)), rng.random(), rng.random()))
    return seeds, size


def path(soup, tile, look):
    seeds, size = stones(look, tile.name + look["id"])
    every = [(p + Vector((over, 0)), a, b) for over in (-LONG, 0, LONG) for p, a, b in seeds]
    gap, rng = look.get("gap", 0.045), tile.rng
    for at, chance, shade in every:
        if not -1e-6 <= at.x < LONG:
            continue
        edge = abs(at.y) - (PATH - size * 0.62)
        if chance < look.get("missing", 0.05) or (edge > 0 and chance < 0.30 + edge):
            continue
        if not tile.holds(at.x, at.y, 0.55):
            continue
        ring = [at + Vector((sx * size, sy * size)) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        for other, _a, _b in every:
            apart = other - at
            if 1e-6 < apart.length < size * 2.6:
                way = apart.normalized()
                ring = cut(ring, at + apart * 0.5 - way * gap * (0.6 + chance), way)
                if len(ring) < 3:
                    break
        if len(ring) < 3:
            continue
        # Corners knocked off, where they are sharp enough to matter.
        worn = []
        for k, p in enumerate(ring):
            a, b = ring[k - 1], ring[(k + 1) % len(ring)]
            if min((a - p).length, (b - p).length) > size * 0.36 and len(ring) < 7:
                worn += [p.lerp(a, 0.20), p.lerp(b, 0.20)]
            else:
                worn.append(p)
        slab(soup, worn, look, rng, shade, at)


def slab(soup, ring, look, rng, shade, at):
    high = look.get("high", 0.055) * (0.8 + 0.5 * shade)
    middle = sum(ring, Vector((0, 0))) / len(ring)
    tilt = Vector((rng.uniform(-0.035, 0.035), rng.uniform(-0.035, 0.035)))
    base = look["stones"][int(shade * len(look["stones"])) % len(look["stones"])]
    worn = mixed(base, look["worn"], smooth(1.1, 0.2, abs(at.y)) * 0.40)
    n = len(ring)
    inner = [middle + (p - middle) * (1.0 - look.get("bevel", 0.10)) for p in ring]
    top = [(p.x, p.y, high + (p - middle).dot(tilt)) for p in inner]
    foot = [(p.x, p.y, 0.005) for p in ring]
    soup.add(top, [tuple(range(n - 1, -1, -1))] if look.get("flat") else
             [(0, k + 1, k) for k in range(1, n - 1)],
             worn if look.get("flat") else [mixed(worn, look["ground"][2], 0.0 if rng.random() < 0.7 else 0.12)
                                            for _ in range(n - 2)])
    for k in range(n):
        m = (k + 1) % n
        out = (ring[k] + ring[m]) / 2 - middle
        if out.dot(TO_CAMERA) < -0.02:
            continue
        soup.add([foot[k], foot[m], top[m], top[k]], ((0, 1, 2, 3),),
                 mixed(base, "ffffff" if out.y < -abs(out.x) else look["shade"], 0.18 if out.y < -abs(out.x) else 0.42))
    if look.get("lamp") and shade > 0.93:
        r = 0.07
        soup.add([(middle.x + math.cos(a) * r, middle.y + math.sin(a) * r, high + 0.012)
                  for a in (k * math.tau / 6 for k in range(6))], (tuple(range(5, -1, -1)),), look["lamp"], 2.2)


def bridge(soup, tile, look):
    """Planks over nothing, and something to hold on to. In the middle of the
    gap the next tile's half of it begins."""
    rng, b = tile.rng, look["bridge"]
    a0, a1 = (6.5, LONG) if tile.name == "out" else (0.0, 5.5)
    count = round((a1 - a0) / b.get("plank", 0.42))
    step = (a1 - a0) / count
    for k in range(count):
        x0, x1 = a0 + k * step + 0.02, a0 + (k + 1) * step - 0.02
        if b.get("plank", 0.42) < 0.8 and rng.random() < b.get("missing", 0.0) and 0 < k < count - 1:
            continue
        w0, w1 = 1.62 + rng.uniform(-0.1, 0.1), 1.62 + rng.uniform(-0.1, 0.1)
        z, colour, t = 0.02 + rng.uniform(-0.012, 0.02), rng.choice(b["deck"]), rng.uniform(-0.02, 0.02)
        box(soup, (x0, -w0, z - 0.12), (x1, w1, z), colour, rng, t)
    for side in (-1.45, 1.45):
        box(soup, (a0, side - 0.10, -0.38), (a1, side + 0.10, -0.12), b["beam"], rng)
    x = a0 + 0.55
    posts = []
    while x < a1 + 0.01:
        posts.append(x)
        x += 1.62
    for side in (-1.62, 1.62):
        tall = 0.95 if side < 0 else 0.66
        last = None
        for x in posts:
            r = b.get("post", 0.09)
            box(soup, (x - r, side - r, -0.45), (x + r, side + r, tall), b["posts"], rng)
            box(soup, (x - r * 1.35, side - r * 1.35, tall), (x + r * 1.35, side + r * 1.35, tall + 0.10), b["caps"], rng)
            if b.get("glow"):
                box(soup, (x - r * 0.8, side - r * 0.8, tall + 0.10), (x + r * 0.8, side + r * 0.8, tall + 0.24),
                    b["glow"], rng, 0, 2.0)
            if last is not None:
                rail(soup, last, x, side, tall * 0.86, b)
            last = x
        # To the edge of the tile, where the other half takes over.
        if tile.name == "out":
            rail(soup, last, LONG, side, tall * 0.86, b, True)
        else:
            rail(soup, 0.0, posts[0], side, tall * 0.86, b, True)


def rail(soup, x0, x1, side, z, b, half=False):
    if b.get("rope"):
        last, n = None, 5
        for k in range(n + 1):
            s = k / n
            sag = 0.0 if half else 0.14 * 4 * s * (1 - s)
            at = (x0 + (x1 - x0) * s, side, z - sag)
            if last:
                strand(soup, last, at, 0.035, b["rail"])
            last = at
    else:
        for share in (1.0, 0.55):
            strand(soup, (x0, side, z * share), (x1, side, z * share), 0.05, b["rail"])


def strand(soup, a, b, r, colour):
    """Two sides of a bar: the top and the one that is looked at."""
    soup.add([(a[0], a[1] - r, a[2] + r), (b[0], b[1] - r, b[2] + r), (b[0], b[1] + r, b[2] + r * 0.6),
              (a[0], a[1] + r, a[2] + r * 0.6), (b[0], b[1] + r, b[2] - r), (a[0], a[1] + r, a[2] - r)],
             ((0, 3, 2, 1), (3, 5, 4, 2)), [mixed(colour, "ffffff", 0.14), colour])


def box(soup, low, high, colour, rng, turn=0.0, glow=0.0):
    (x0, s0, z0), (x1, s1, z1) = low, high
    p = [(x0, s0, z0), (x1, s0, z0), (x1, s1, z0), (x0, s1, z0),
         (x0 + turn, s0, z1), (x1 + turn, s0, z1), (x1 - turn, s1, z1), (x0 - turn, s1, z1)]
    soup.add(p, ((4, 7, 6, 5), (3, 2, 6, 7), (0, 3, 7, 4), (1, 5, 6, 2)),
             [mixed(colour, "ffffff", 0.08 * rng.random()), mixed(colour, "1a1030", 0.12),
              mixed(colour, "1a1030", 0.04), mixed(colour, "1a1030", 0.25)], glow)


# ------------------------------------------------------------------- the things

def model(name, make, most, sunk=-0.03):
    """Build it, make it one mesh of few triangles, and paint its vertices."""
    props.PARTS.clear()
    props.MATERIALS.clear()
    make(random.Random(name))
    parts = list(dict.fromkeys(props.PARTS))
    bpy.ops.object.select_all(action="DESELECT")
    for obj in parts:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    if len(parts) > 1:
        bpy.ops.object.join()
    obj = bpy.context.view_layer.objects.active
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    obj.name = obj.data.name = name
    shape = bmesh.new()
    shape.from_mesh(obj.data)
    under = [f for f in shape.faces if all(v.co.z < sunk for v in f.verts)]
    bmesh.ops.delete(shape, geom=under, context="FACES")
    bmesh.ops.triangulate(shape, faces=shape.faces)
    shape.to_mesh(obj.data)
    count = len(shape.faces)
    shape.free()
    if count > most:
        squeeze = obj.modifiers.new("fewer", "DECIMATE")
        squeeze.ratio = most / count
        bpy.ops.object.modifier_apply(modifier=squeeze.name)
    looks = []
    for slot in obj.material_slots:
        node = slot.material.node_tree.nodes["Principled BSDF"]
        rgb = tuple(c ** (1 / 2.2) for c in node.inputs["Base Color"].default_value[:3])
        looks.append((rgb, node.inputs["Emission Strength"].default_value
                      if max(node.inputs["Emission Color"].default_value[:3]) > 0 and
                      node.inputs["Emission Color"].default_value[:3] != (1.0, 1.0, 1.0) else 0.0))
    colour_faces(obj.data, [looks[f.material_index] for f in obj.data.polygons])
    obj.data.materials.clear()
    return obj


def find(what):
    if callable(what):
        return what
    for where in (dark_things, new, road, old):
        if hasattr(where, what):
            return getattr(where, what)
    raise KeyError(what)


def fill(tile, look):
    """Where everything goes on one tile. First the story, then what is left."""
    rng, put, taken, story = random.Random("fill" + tile.name + look["id"]), {}, [], []
    kinds = look["kinds"]

    def place(kind, x, side, turn, size, room=None):
        taken.append((x, side, room if room is not None else kinds[kind].get("room", 0.5) * size))
        if "count" in kinds[kind]:
            put.setdefault(kind, []).extend(round(v, 3) for v in (x, side, tile.height(x, side), turn, size))
        else:
            story.append((kind, x, side, tile.height(x, side), turn, size))

    def free(x, side, room):
        return all(math.hypot(x - a, side - b) > room + r for a, b, r in taken)

    for kind, x, side, *more in look["stories"].get(tile.name, ()):
        place(kind, x, side, more[0] if more else -0.75, more[1] if len(more) > 1 else 1.0,
              more[2] if len(more) > 2 else None)
    for kind, about in kinds.items():
        count = about.get("count", 0) * (0.55 if tile.name in ("out", "in") else 1.0)
        bands = about.get("where", ((-8.0, -2.2), (2.2, 5.9)))
        room, heap = about.get("room", 0.5), about.get("heap", 1)
        low, high = about.get("size", (0.8, 1.15))
        wanted, tries = int(count) + (rng.random() < count % 1), 0
        while wanted > 0 and tries < 500:
            tries += 1
            a, b = rng.choices(bands, [q - p for p, q in bands])[0]
            x, side = rng.uniform(0.0, LONG), rng.uniform(a, b)
            for _ in range(heap):
                u = x + (rng.gauss(0, 0.6) if heap > 1 else 0)
                v = side + (rng.gauss(0, 0.45) if heap > 1 else 0)
                size = rng.uniform(low, high)
                if not (0.0 <= u < LONG and a - 0.3 <= v <= b + 0.3 and abs(v) > 1.72 + room * 0.4):
                    continue
                if v > 0:
                    size = min(size, about.get("near", size))
                if tile.holds(u, v, 0.25 + room * 0.5) and free(u, v, room * size):
                    turn = rng.uniform(-math.pi, math.pi) if about.get("spin", True) else -0.75 + rng.uniform(-0.3, 0.3)
                    place(kind, u, v, turn, size)
                    wanted -= 1
                    if wanted <= 0:
                        break
    return put, story


# What shines at night, and how high up: the game lays a glow over each.
LAMPS = {"red_lantern": (0.30, 1.53, "ff5a2a"), "candles": (0.0, 0.25, "ffa03a"), "obelisk": (0.0, 1.4, "ff3a1e"), "crypt": (0.0, 1.0, "ff3a1e"),
         "lantern_post": (0.26, 1.53, "ffd36a"), "snowy_lantern": (0.26, 1.53, "ffc95e"), "storm_lamp": (0.42, 1.52, "ffc04a"),
         "ice_lantern": (0.0, 0.95, "8ff0ff"), "lamp_mast": (0.42, 1.75, "bff4ff"), "campfire": (0.0, 0.45, "ff9a3a"),
         "shrine": (0.0, 0.50, "ffd36a"), "stone_lantern": (0.0, 0.85, "ffe08a"), "woodcutters_hut": (0.3, 0.72, "ffcf6b"),
         "sun_ring": (0.0, 0.86, "ffe9a0"), "moon_sign": (0.0, 1.78, "7ff0e0"), "brazier": (0.0, 1.1, "ff9a3a")}


def settle(tile_obj, story, models):
    """Make the story part of its tile: one mesh, and nothing more to draw."""
    copies, lamps = [], []
    for kind, x, side, high, turn, size in story:
        copy = models[kind].copy()
        copy.data = models[kind].data.copy()
        copy.matrix_world = Matrix.Translation((x, -side, high)) @ Matrix.Rotation(turn, 4, "Z") \
            @ Matrix.Scale(size, 4)
        bpy.context.collection.objects.link(copy)
        copies.append(copy)
        if kind in LAMPS:
            out, up, colour = LAMPS[kind]
            lamps.append([round(x + math.cos(turn) * out * size, 2), round(side - math.sin(turn) * out * size, 2),
                          round(high + up * size, 2), colour])
    if copies:
        bpy.ops.object.select_all(action="DESELECT")
        for obj in copies + [tile_obj]:
            obj.select_set(True)
        bpy.context.view_layer.objects.active = tile_obj
        bpy.ops.object.join()
    return lamps


BITES = {
    "a": (("near", 8.6, 1.5, 2.1),),
    "b": (("far", 3.6, 1.7, 2.6), ("near", 3.0, 1.2, 0.9)),
    "c": (("near", 4.2, 2.1, 2.6), ("far", 9.0, 1.2, -1.0)),
    "d": (("far", 8.2, 2.0, 2.9),),
    "out": (), "in": (),
}


def export(objects, out):
    mat = bpy.data.materials.new("house")
    bpy.ops.object.select_all(action="DESELECT")
    for obj in objects:
        obj.data.materials.clear()
        obj.data.materials.append(mat)
        obj.select_set(True)
    os.makedirs(os.path.dirname(out), exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=os.path.abspath(out), export_format="GLB", use_selection=True, export_yup=True,
        export_apply=True, export_animations=False, export_skins=False, export_morph=False,
        export_texcoords=False, export_normals=False, export_vertex_color="ACTIVE",
        export_all_vertex_colors=False, export_materials="EXPORT", export_cameras=False, export_lights=False)
    return sum(len(f.vertices) - 2 for o in objects for f in o.data.polygons)


def main() -> int:
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    if not args or (args[0] != "common" and args[0] not in LANDS):
        print(__doc__)
        return 2
    bpy.ops.wm.read_factory_settings(use_empty=True)
    noise.seed_set(7)
    global MOOD
    objects, name = [], args[0]
    MOOD = grim.LANDS.get(name, grim.LANDS[""])
    if name == "common":
        kinds = COMMON
    else:
        look = dict(LANDS[name], id=name)
        kinds, laid, lamps = look["kinds"], {}, {}
        models = {kind: model(kind, find(about.get("make", kind)), about.get("most", 420))
                  for kind, about in kinds.items()}
        for k, part in enumerate(("a", "b", "c", "d", "out", "in")):
            tile, soup = Tile(part, k + 1, BITES[part]), Soup()
            ground(soup, tile, look)
            path(soup, tile, look)
            if part in ("out", "in"):
                bridge(soup, tile, look)
            laid[part], story = fill(tile, look)
            objects.append(soup.build("tile_" + part))
            lamps[part] = settle(objects[-1], story, models)
        objects += [models[kind] for kind, about in kinds.items() if "count" in about]
        os.makedirs(os.path.join(ROOT, "data", "lands"), exist_ok=True)
        about = {k: {q: v[q] for q in ("sway", "shadow", "thin") if q in v} for k, v in kinds.items()
                 if "count" in v}
        with open(os.path.join(ROOT, "data", "lands", name + ".json"), "w", newline="\n") as file:
            json.dump({"kinds": about, "tiles": laid, "lamps": lamps}, file, separators=(",", ":"))
    if name == "common":
        objects = [model(kind, find(about.get("make", kind)), about.get("most", 420))
                   for kind, about in kinds.items()]
    print("TRIANGLES", " ".join("%s:%d" % (o.name, len(o.data.polygons)) for o in objects))
    total = export(objects, os.path.join(ROOT, "assets", "models", "lands", name + ".glb"))
    print("DONE %s  %d models  %d triangles" % (name, len(objects), total))
    return 0


if __name__ == "__main__":
    sys.exit(main())
