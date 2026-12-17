"""Model what lies far off behind the climb: ranges, woods, mesas, ice, cloud.

    blender --background --python tools/blender/make_backdrop.py -- <outdir> [name ...]
    python tools/blender/pack_strip.py <outdir> assets/sprites/backdrop

Each is one long picture, 2048 x 512, that repeats sideways: the model is
built on a loop 8 m round, with a copy standing at either end. One picture is
one quad in the engine, so a whole range costs what a single peak used to.

The pictures hold no colour, only how brightly a face is lit, and which of two
materials it is: 0 to 0.5 is the body (rock, turf, the wall of a glacier) from
shadow to light, 0.5 to 1 the cap (snow, trees, the pale bands in a cliff).
Cloud is one material, and uses the whole of the range.
`sky_view.gd` gives both their colours, so one range serves several zones.

The shading is worked out here, a face at a time, rather than by a lamp: that
is exact, has no noise in it, and leaves Blender only the edges to smooth.
The light is where it is on the hillside, up and to the left.
"""

import math
import os
import random
import sys

import bpy  # type: ignore  # provided by Blender, not pip
import numpy as np  # bundled with Blender

LOOP = 8.0            # metres round; 2048 pixels of them
TALL = 2.0
LIGHT = np.array((-0.62, -0.50, 0.60))
LIGHT = LIGHT / np.linalg.norm(LIGHT)
BODY, CAP = 0, 1
# How far the ground runs on towards the camera below the edge of the picture,
# so that no picture ends in a torn hem.
FRONT = 1.6


# --------------------------------------------------------------------------
# sums
# --------------------------------------------------------------------------

def noise(x, y, cells, seed):
    """Smooth noise, -1 to 1, that meets itself after `cells` cells."""
    rng = np.random.default_rng(seed)
    table = rng.uniform(-1.0, 1.0, (cells, 64))
    u, v = np.asarray(x) / LOOP * cells, np.asarray(y) / LOOP * cells + 31.0
    i, j = np.floor(u).astype(int), np.floor(v).astype(int)
    fu, fv = u - i, v - j
    fu, fv = fu * fu * (3 - 2 * fu), fv * fv * (3 - 2 * fv)

    def at(a, b):
        return table[a % cells, b % 64]
    return ((at(i, j) * (1 - fu) + at(i + 1, j) * fu) * (1 - fv)
            + (at(i, j + 1) * (1 - fu) + at(i + 1, j + 1) * fu) * fv)


def fractal(x, y, cells, seed, octaves=4):
    total, size = 0.0, 1.0
    for k in range(octaves):
        total = total + noise(x, y, cells * 2 ** k, seed + k * 17) * size
        size *= 0.5
    return total


def ridged(x, y, cells, seed, octaves=4):
    """Sharp crests and rounded valleys, 0 to about 1.6."""
    total, size = 0.0, 1.0
    for k in range(octaves):
        total = total + (1.0 - np.abs(noise(x, y, cells * 2 ** k, seed + k * 17)) * 2.0) * size
        size *= 0.45
    return np.maximum(total, 0.0)


def around(x, centre):
    """The short way round the loop from `centre` to x."""
    return (x - centre + LOOP / 2) % LOOP - LOOP / 2


def step(a, b, x):
    t = np.clip((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3 - 2 * t)


# --------------------------------------------------------------------------
# meshes: triangles, each with a brightness and a material
# --------------------------------------------------------------------------

class Heap:
    """Triangles gathered from everywhere, drawn as one mesh."""

    def __init__(self):
        self.tris, self.tones = [], []
        self.looped = False  # already has its copies at either end

    def add(self, tris, tones):
        """tris (n, 3, 3); tones (n,), or (n, 3) to shade it smoothly."""
        tones = np.asarray(tones, dtype=float)
        if tones.ndim == 1:
            tones = np.repeat(tones[:, None], 3, axis=1)
        self.tris.append(np.asarray(tris, dtype=float))
        self.tones.append(tones)

    def build(self):
        tris = np.concatenate(self.tris)
        tones = np.concatenate(self.tones)
        # What leaves one end of the loop comes in at the other.
        if not self.looped:
            tris = np.concatenate([tris + (k * LOOP, 0.0, 0.0) for k in (-1, 0, 1)])
            tones = np.concatenate([tones] * 3)
        seen = (tris[:, :, 0].max(1) > -0.1) & (tris[:, :, 0].min(1) < LOOP + 0.1)
        tris, tones = tris[seen], tones[seen]
        n = len(tris)
        mesh = bpy.data.meshes.new("backdrop")
        mesh.vertices.add(n * 3)
        mesh.vertices.foreach_set("co", tris.reshape(-1))
        mesh.loops.add(n * 3)
        mesh.loops.foreach_set("vertex_index", np.arange(n * 3))
        mesh.polygons.add(n)
        mesh.polygons.foreach_set("loop_start", np.arange(n) * 3)
        mesh.update(calc_edges=True)
        tone = mesh.attributes.new("tone", "FLOAT", "CORNER")
        tone.data.foreach_set("value", tones.reshape(-1))
        obj = bpy.data.objects.new("backdrop", mesh)
        bpy.context.collection.objects.link(obj)
        obj.data.materials.append(glowing())
        return obj


def glowing():
    material = bpy.data.materials.new("tone")
    material.use_nodes = True
    tree = material.node_tree
    tree.nodes.clear()
    read = tree.nodes.new("ShaderNodeAttribute")
    read.attribute_name = "tone"
    shine = tree.nodes.new("ShaderNodeEmission")
    out = tree.nodes.new("ShaderNodeOutputMaterial")
    tree.links.new(read.outputs["Fac"], shine.inputs["Strength"])
    tree.links.new(shine.outputs[0], out.inputs["Surface"])
    return material


def normals(tris):
    n = np.cross(tris[:, 1] - tris[:, 0], tris[:, 2] - tris[:, 0])
    n = n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
    # Nothing here is seen from behind.
    return np.where((n @ np.array((0.0, -1.0, 0.25)) < 0)[:, None], -n, n)


def lit(n, ambient=0.16):
    return np.clip(ambient + (1.06 - ambient) * np.maximum(n @ LIGHT, 0.0), 0.0, 1.0)


def tone(shine, material):
    """The two materials, each in its own half of the greys."""
    shine = np.clip(shine, 0.0, 1.0)
    return np.where(np.asarray(material) == CAP, 0.53 + 0.46 * shine, 0.01 + 0.46 * shine)


def land(height, deep, size, seed, wobble=0.32):
    """A sheet of ground from a height function, cut into uneven facets.
    Returns triangles and, for each, its middle, its normal and whether the
    ground between it and the light is in the way."""
    rng = np.random.default_rng(seed)
    nx = int(round(LOOP / size))
    ny = int(round((deep + FRONT) / size))
    gx, gy = np.meshgrid(np.arange(nx + 1) * LOOP / nx,
                         np.arange(ny + 1) * (deep + FRONT) / ny - FRONT)
    dx = rng.uniform(-wobble, wobble, gx.shape) * size
    dy = rng.uniform(-wobble, wobble, gx.shape) * size
    dx[:, -1], dy[:, -1] = dx[:, 0], dy[:, 0]
    gx, gy = gx + dx, gy + dy
    gz = height(gx, gy)
    gz[:, -1] = gz[:, 0]
    p = np.stack((gx, gy, gz), axis=-1)
    a, b, c, d = p[:-1, :-1], p[:-1, 1:], p[1:, 1:], p[1:, :-1]
    flip = (np.add.outer(np.arange(ny), np.arange(nx)) % 2 == 0)[..., None]
    one = np.stack((a, b, np.where(flip, c, d)), axis=2)
    two = np.stack((np.where(flip, a, b), c, d), axis=2)
    tris = np.concatenate((one.reshape(-1, 3, 3), two.reshape(-1, 3, 3)))
    middle = tris.mean(axis=1)
    shadow = np.zeros(len(tris), dtype=bool)
    for k in range(1, 22):
        along = middle + LIGHT * (0.05 + 0.055 * k)
        shadow |= height(along[:, 0], along[:, 1]) > along[:, 2] + 0.012
    return tris, middle, normals(tris), shadow


def shade_land(tris, n, shadow, rng, dim=0.50, speckle=0.05):
    shine = lit(n)
    shine = np.where(shadow, shine * dim, shine)
    return shine + rng.uniform(-speckle, speckle, len(tris))


# --------------------------------------------------------------------------
# things that stand on the land
# --------------------------------------------------------------------------

def pines(heap, rng, at, tall, lift=0.0, sides=6, tiers=3):
    """Conifers: `at` (n, 3) feet, `tall` (n,)."""
    n = len(at)
    turn = rng.uniform(0, math.tau, n)
    own = rng.uniform(-0.10, 0.10, n) + lift
    for level in range(tiers):
        share = level / tiers
        low = tall * (0.10 + 0.80 * share * 0.92)
        high = np.minimum(low + tall * (0.52 - 0.12 * share), tall)
        radius = tall * (0.215 - 0.145 * share)
        for k in range(sides):
            a0, a1 = turn + k * math.tau / sides, turn + (k + 1) * math.tau / sides
            zero = np.zeros(n)
            tris = np.stack((
                at + np.stack((np.cos(a0) * radius, np.sin(a0) * radius, low), 1),
                at + np.stack((np.cos(a1) * radius, np.sin(a1) * radius, low), 1),
                at + np.stack((zero, zero, high), 1),
            ), axis=1)
            facing = normals(tris)
            front = np.sin((a0 + a1) / 2) < 0.45
            shine = lit(facing, 0.10) * (0.72 + 0.28 * share) + own
            heap.add(tris[front], tone(shine[front], CAP))


def rings(heap, outline, levels, rng, bands, top_shine=0.0, top_cap=True):
    """Stack a closed outline into a tower. `levels` are (z, share of the
    outline's size, push); `bands` says which material each storey is."""
    sides = len(outline)
    centre = outline.mean(axis=0)
    loops = []
    for z, share, jig in levels:
        ring = centre + (outline - centre) * share
        ring = ring + rng.uniform(-jig, jig, ring.shape)
        loops.append(np.concatenate((ring, np.full((sides, 1), z)
                                     + rng.uniform(-jig, jig, (sides, 1)) * 0.6), axis=1))
    for k in range(len(loops) - 1):
        low, high = loops[k], loops[k + 1]
        nxt = np.roll(np.arange(sides), -1)
        tris = np.concatenate((np.stack((low, low[nxt], high[nxt]), 1),
                               np.stack((low, high[nxt], high), 1)))
        out = normals(tris)
        away = tris.mean(1)[:, :2] - centre
        front = (np.cross(tris[:, 1] - tris[:, 0], tris[:, 2] - tris[:, 0])[:, :2]
                 * away).sum(1) > -1e-9
        shine = lit(out) + rng.uniform(-0.05, 0.05, len(tris))
        heap.add(tris, tone(shine, np.full(len(tris), bands[k])))
        del front
    top = loops[-1]
    middle = top.mean(axis=0)
    tris = np.stack((top, np.roll(top, -1, axis=0), np.repeat(middle[None], sides, 0)), 1)
    heap.add(tris, tone(lit(normals(tris)) + top_shine,
                        np.full(sides, CAP if top_cap else BODY)))


def blob(rng, x, y, wide, deep, sides, rough):
    angles = (np.arange(sides) + rng.uniform(-0.3, 0.3, sides)) / sides * math.tau
    reach = 1.0 + rng.uniform(-rough, rough, sides)
    return np.stack((x + np.cos(angles) * wide * reach, y + np.sin(angles) * deep * reach), 1)


# --------------------------------------------------------------------------
# the pictures. Each returns a Heap and how far the camera looks down.
# --------------------------------------------------------------------------

def alps():
    """High snow mountains: big summits first, then crags cut into them."""
    summits = [(0.75, 1.5, 1.32, 1.05), (1.75, 1.9, 1.02, 0.95), (2.75, 1.4, 1.62, 1.25),
               (3.85, 1.8, 1.10, 1.0), (4.70, 1.5, 1.42, 1.10), (5.65, 1.9, 1.00, 0.9),
               (6.55, 1.45, 1.72, 1.25), (7.55, 1.9, 1.12, 0.95)]

    def height(x, y):
        bend = fractal(x, y, 5, 3, 3) * 0.16
        z = np.full(np.shape(x), -0.1)
        for cx, cy, top, reach in summits:
            dx, dy = around(x, cx) + bend, (y - cy) * 1.15
            away = np.hypot(dx, dy)
            spoke = np.cos(np.arctan2(dy, dx) * 5 + cx * 9.0 + away * 3.0)
            z = np.maximum(z, top * (1.0 - away / (reach * (1.0 + 0.14 * spoke))) ** 1.0)
        return z + (ridged(x, y, 14, 8, 3) - 0.75) * 0.14 * step(0.0, 0.5, z)
    rng = np.random.default_rng(2)
    tris, middle, n, shadow = land(height, 3.0, 0.072, 1)
    line = 0.58 + 0.17 * noise(middle[:, 0], middle[:, 1], 18, 5) \
        + 0.10 * noise(middle[:, 0], middle[:, 1], 40, 6)
    cap = (middle[:, 2] > line) & ((n[:, 2] > 0.33) | (middle[:, 2] > line + 0.45))
    heap = Heap()
    heap.add(tris, tone(shade_land(tris, n, shadow, rng), np.where(cap, CAP, BODY)))
    return heap, 10.0


def hills():
    """Round green hills one behind another, with copses on their backs."""
    rolls = [(0.6, 0.9, 0.42, 1.3), (2.3, 0.6, 0.34, 1.2), (4.1, 1.0, 0.50, 1.5),
             (6.0, 0.7, 0.36, 1.2), (7.3, 1.2, 0.50, 1.2), (1.5, 2.2, 0.78, 1.5),
             (3.2, 2.4, 0.64, 1.4), (5.1, 2.3, 0.88, 1.6), (6.8, 2.6, 0.74, 1.4)]

    def height(x, y):
        z = np.zeros(np.shape(x))
        for cx, cy, top, reach in rolls:
            away = np.hypot(around(x, cx), (y - cy) * 1.5) / reach
            z = np.maximum(z, top * np.clip(1.0 - away ** 2, 0.0, 1.0) ** 1.1)
        return z + fractal(x, y, 7, 21, 2) * 0.05
    rng = np.random.default_rng(4)
    tris, middle, n, shadow = land(height, 3.2, 0.105, 5)
    heap = Heap()
    heap.add(tris, tone(shade_land(tris, n, shadow, rng, 0.66, 0.035), np.zeros(len(tris))))
    x, y = rng.uniform(0, LOOP, 5200), rng.uniform(-1.0, 3.0, 5200)
    thick = noise(x, y, 9, 33) + 0.45 * noise(x, y, 22, 34)
    keep = (thick > 0.42) | ((thick > 0.1) & (rng.random(5200) < 0.035))
    x, y = x[keep], y[keep]
    pines(heap, rng, np.stack((x, y, height(x, y) - 0.02), 1),
          rng.uniform(0.11, 0.21, len(x)), tiers=2)
    return heap, 13.0


def wood():
    """Ridge behind ridge, every one of them under pines."""
    def height(x, y):
        back = np.maximum(y, -0.4) / 2.6
        ridge = 0.10 + 0.95 * back
        swell = 0.30 * noise(x, y * 0.0, 4, 41) + 0.16 * noise(x, y * 0.0, 9, 42)
        folds = 0.16 * noise(x, y, 6, 43)
        return ridge * (0.78 + swell) + folds * back
    rng = np.random.default_rng(6)
    tris, _middle, n, shadow = land(height, 2.6, 0.14, 7)
    heap = Heap()
    heap.add(tris, tone(shade_land(tris, n, shadow, rng) * 0.35, np.zeros(len(tris))))
    count = 3400
    x, y = rng.uniform(0, LOOP, count), 3.0 * rng.random(count) ** 0.8 - 0.45
    tall = rng.uniform(0.20, 0.34, count) * (1.0 + 0.25 * noise(x, y, 12, 44))
    # A few stand head and shoulders above the rest.
    tall = np.where(rng.random(count) < 0.06, tall * 1.4, tall)
    z = height(x, y)
    pines(heap, rng, np.stack((x, y, z - 0.03), 1), tall,
          lift=0.12 * noise(x, y, 16, 45))
    return heap, 9.0


def mesas():
    """Buttes and tables of banded stone standing on a scree of their own."""
    rng = np.random.default_rng(8)
    heap = Heap()

    def height(x, y):
        return 0.04 + 0.07 * ridged(x, y, 8, 51, 2) + 0.05 * y
    tris, _middle, n, shadow = land(height, 3.4, 0.16, 9)
    heap.add(tris, tone(shade_land(tris, n, shadow, rng), np.zeros(len(tris))))
    # x, y, half width, height
    for x, y, wide, tall in (
            (0.75, 1.9, 0.78, 1.18), (1.95, 2.6, 0.42, 0.92), (2.62, 1.4, 0.20, 1.02),
            (3.75, 2.2, 0.92, 1.34), (4.95, 1.5, 0.26, 0.86), (5.35, 2.7, 0.55, 1.12),
            (6.25, 1.6, 0.17, 1.28), (6.62, 1.8, 0.12, 0.90), (7.25, 2.5, 0.48, 1.00),
            (1.70, 1.0, 0.13, 0.62), (4.35, 0.9, 0.34, 0.40), (7.65, 0.8, 0.40, 0.34)):
        outline = blob(rng, x, y, wide, min(wide * 0.8, 0.5), 22 if wide > 0.3 else 11, 0.20)
        foot = height(np.array(x), np.array(y)).item() - 0.05
        rise = tall - foot
        skirt = 1.0 + 0.30 / wide * (0.5 + 0.5 * tall)
        levels = [(foot, skirt, 0.03),
                  (foot + rise * 0.20, 1.0 + (skirt - 1.0) * 0.42, 0.025),
                  (foot + rise * 0.34, 1.04, 0.012)]
        bands = [BODY, BODY]
        # Thick pale bands and thin dark ones, each standing back a little
        # from the one below so that it throws an edge.
        z, size, k = 0.34, 1.04, 0
        while z < 0.97:
            z = min(z + (rng.uniform(0.13, 0.24) if k % 2 == 0 else rng.uniform(0.035, 0.06)), 1.0)
            size -= rng.uniform(0.0, 0.012)
            levels.append((foot + rise * z, size, 0.016))
            bands.append(BODY if k % 2 == 0 else CAP)
            size -= rng.uniform(0.004, 0.030)
            levels.append((foot + rise * z + 0.006, size, 0.008))
            bands.append(CAP)
            k += 1
        rings(heap, outline, levels, rng, bands)
    return heap, 8.0


def foothills():
    """A broken, stony rise: the ground between here and the mountains."""
    def height(x, y):
        back = step(0.0, 2.6, y)
        crest = 0.25 + 0.34 * noise(x, y * 0.4, 5, 61) + 0.18 * noise(x, y * 0.4, 11, 62)
        return (0.22 + 0.72 * back) * (0.65 + crest) \
            + (ridged(x, y, 9, 63, 4) - 0.8) * 0.20 - 0.12
    rng = np.random.default_rng(10)
    tris, middle, n, shadow = land(height, 2.6, 0.088, 11)
    # Snow lies where it is flat enough to.
    lies = n[:, 2] + 0.18 * noise(middle[:, 0], middle[:, 1], 30, 64)
    heap = Heap()
    heap.add(tris, tone(shade_land(tris, n, shadow, rng),
                        np.where(lies > 0.64, CAP, BODY)))
    return heap, 11.0


def ice():
    """A glacier's broken front: walls of it, split from top to bottom, and
    bergs adrift before it."""
    rng = np.random.default_rng(12)
    heap = Heap()
    # The front: slabs shoulder to shoulder, two rows deep, some of them
    # leaning out, with their tops broken to points.
    for row, (y, tall, wide) in enumerate(((2.9, 1.10, 0.46), (1.9, 0.62, 0.34))):
        x = 0.0
        while x < LOOP - 0.1:
            half = wide * rng.uniform(0.35, 1.25)
            swell = 1.0 + 0.50 * noise(np.array(x), np.array(0.0), 4, 71 + row).item() \
                + 0.12 * noise(np.array(x), np.array(0.0), 11, 81 + row).item()
            top = tall * swell * rng.uniform(0.90, 1.06)
            if row == 1 and swell < 0.86:
                x += half * 1.5
                continue
            outline = blob(rng, x, y + rng.uniform(-0.14, 0.14), half, 0.30, 9, 0.20)
            levels = [(-0.1, 1.06, 0.02), (top * 0.30, 1.02, 0.03), (top * 0.62, 1.00, 0.04),
                      (top * 0.90, 0.95, 0.05), (top, rng.uniform(0.45, 0.80), 0.06)]
            rings(heap, outline, levels, rng, [BODY, BODY, BODY, CAP])
            x += half * 1.45
    # And what has broken off it.
    for x, y, wide, tall in ((0.9, 0.9, 0.36, 0.42), (2.6, 0.6, 0.22, 0.26), (3.9, 1.0, 0.46, 0.60),
                             (5.6, 0.7, 0.28, 0.30), (6.9, 0.9, 0.40, 0.48), (7.6, 0.4, 0.18, 0.18),
                             (4.7, 0.4, 0.20, 0.20)):
        outline = blob(rng, x, y, wide, wide * 0.6, 8, 0.22)
        lean = rng.uniform(-0.14, 0.14)
        levels = [(-0.08, 1.08, 0.02), (tall * 0.40, 0.94, 0.04), (tall, 0.46, 0.07)]
        rings(heap, outline + (lean, 0.0), levels, rng, [BODY, CAP])
    # Pack ice, so that they stand on something.
    flat = land(lambda a, b: 0.012 * fractal(a, b, 16, 75, 2), 3.2, 0.20, 13)
    heap.add(flat[0], tone(0.42 + 0.22 * rng.random(len(flat[0])), np.ones(len(flat[0]))))
    return heap, 8.0


def crags():
    """Needles and broken teeth: the mountains of a bad dream."""
    rng = np.random.default_rng(14)
    teeth = []
    x = 0.1
    while x < LOOP - 0.1:
        big = rng.random() < 0.42
        teeth.append((x, rng.uniform(1.2, 2.0), rng.uniform(1.25, 1.78) if big
                      else rng.uniform(0.55, 1.05), rng.uniform(0.50, 0.72) if big
                      else rng.uniform(0.34, 0.50), rng.uniform(-0.22, 0.10)))
        x += rng.uniform(0.28, 0.52)

    def height(x, y):
        z = 0.20 + 0.10 * noise(x, y, 8, 91)
        for cx, cy, top, reach, lean in teeth:
            near = around(x, cx)
            dy = (y - cy) * 1.2
            away = np.hypot(near, dy) / reach
            away = np.hypot(near - lean * np.clip(1.0 - away, 0, 1), dy) / reach
            spoke = np.cos(np.arctan2(dy, near) * 4 + cx * 7.0)
            z = np.maximum(z, top * np.clip(1.0 - away * (1.0 + 0.16 * spoke), 0.0, 1.0) ** 1.35)
        return z + (ridged(x, y, 18, 92, 3) - 0.8) * 0.13 * step(0.15, 0.5, z)
    tris, middle, n, shadow = land(height, 3.0, 0.062, 15)
    # Only a dusting, on the side the snow is blown from.
    dust = (n[:, 2] > 0.46) & (n[:, 0] < 0.05) & (middle[:, 2] > 0.42) \
        & (noise(middle[:, 0], middle[:, 1], 26, 93) > -0.05)
    heap = Heap()
    heap.add(tris, tone(shade_land(tris, n, shadow, rng), np.where(dust, CAP, BODY)))
    return heap, 8.0


BALL = None


def ball():
    global BALL
    if BALL is None:
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=4, radius=1.0)
        obj = bpy.context.active_object
        points = np.array([v.co[:] for v in obj.data.vertices])
        faces = np.array([f.vertices[:] for f in obj.data.polygons])
        bpy.data.objects.remove(obj, do_unlink=True)
        BALL = points, faces
    return BALL


def puffs(heap, balls, rng, light, voxel=0.026, ambient=0.18):
    """Balls of cloud, `balls` being (x, y, z, radius), melted into one skin.
    Smooth, unlike everything else here: facets make a cloud a boulder. Left
    unmelted, with a hard crease round every ball, it is popcorn."""
    points, faces = ball()
    verts, polys, count = [], [], 0
    for x, y, z, radius in balls:
        shift = rng.uniform(0, 50, 3)
        lump = 1.0 + 0.10 * np.sin(points[:, 0] * 4.1 + shift[0]) * np.sin(points[:, 2] * 3.7 + shift[1]) \
            + 0.06 * np.sin(points[:, 0] * 9.0 + shift[2]) * np.sin(points[:, 2] * 8.0 + shift[0])
        # A copy off either end, or the skin would not meet itself.
        for k in (-1, 0, 1):
            if -1.2 < x + k * LOOP < LOOP + 1.2:
                verts.append(points * lump[:, None] * radius * (1.12, 1.0, 0.94)
                             + (x + k * LOOP, y, z))
                polys.append(faces + count)
                count += len(points)
    verts, polys = np.concatenate(verts), np.concatenate(polys)
    mesh = bpy.data.meshes.new("balls")
    mesh.from_pydata(verts.tolist(), [], polys.tolist())
    obj = bpy.data.objects.new("balls", mesh)
    bpy.context.collection.objects.link(obj)
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    melt = obj.modifiers.new("melt", "REMESH")
    melt.mode, melt.voxel_size = "VOXEL", voxel
    soften = obj.modifiers.new("soften", "SMOOTH")
    soften.factor, soften.iterations = 0.5, 6
    cut = obj.modifiers.new("cut", "TRIANGULATE")
    bpy.ops.object.convert(target="MESH")
    obj = bpy.context.active_object
    mesh = obj.data
    n = len(mesh.vertices)
    skin, out = np.empty(n * 3), np.empty(n * 3)
    mesh.vertices.foreach_get("co", skin)
    mesh.vertex_normals.foreach_get("vector", out)
    skin, out = skin.reshape(-1, 3), out.reshape(-1, 3)
    corners = np.empty(len(mesh.polygons) * 3, dtype=int)
    mesh.polygons.foreach_get("vertices", corners)
    corners = corners.reshape(-1, 3)
    # How far each point stands out of its surroundings: the folds between two
    # billows are dark, their backs bright.
    sides = np.concatenate((corners[:, (0, 1)], corners[:, (1, 2)], corners[:, (2, 0)]))
    many = np.maximum(np.bincount(sides[:, 0], minlength=n) + np.bincount(sides[:, 1], minlength=n), 1)

    def spread(values, times):
        for _ in range(times):
            values = np.stack([
                np.bincount(sides[:, 0], values[sides[:, 1], k], n)
                + np.bincount(sides[:, 1], values[sides[:, 0], k], n) for k in range(3)
            ], 1) / many[:, None]
        return values
    smooth = spread(skin, 44)
    # Light goes round the small lumps: the voxels underneath show otherwise.
    out = spread(out, 5)
    out = out / np.maximum(np.linalg.norm(out, axis=1, keepdims=True), 1e-9)
    proud = ((skin - smooth) * out).sum(1)
    proud = np.clip(proud / (np.percentile(np.abs(proud), 90) + 1e-6), -1.0, 1.0)
    light = np.asarray(light) / np.linalg.norm(light)
    shine = ambient + (0.92 - ambient) * np.clip(out @ light * 0.66 + 0.34, 0.0, 1.0)
    shine = shine + 0.15 * proud
    heap.looped = True
    bpy.data.objects.remove(obj, do_unlink=True)
    return skin, corners, shine


def settle(heap, skin, corners, shine):
    heap.add(skin[corners], (0.02 + 0.97 * np.clip(shine, 0.0, 1.0))[corners])


def billow(rng, x, y, wide, tall, floor, shoulders=1.7):
    """One heaped cloud: a few great puffs, and small ones over them."""
    out = []
    for _ in range(int(12 + wide * 22)):
        a = rng.uniform(-1.0, 1.0)
        crown = tall * (1.0 - abs(a) ** shoulders) * rng.uniform(0.70, 1.0)
        radius = wide * rng.uniform(0.15, 0.27) * (1.0 - 0.45 * abs(a))
        head = floor + max(crown - radius, 0.0) * rng.uniform(0.2, 1.0) ** 0.6
        z = head
        out.append((x + a * wide, y + rng.uniform(-0.2, 0.2) * wide, z, radius))
        # And cloud all the way down beneath it, or it is an arch.
        while z > floor + radius * 0.8:
            z -= radius * 0.9
            out.append((x + a * wide + rng.uniform(-0.2, 0.2) * radius, y + 0.25 * wide,
                        z, radius * 1.08))
        for _k in range(4):
            b, c = rng.uniform(0, math.pi), rng.uniform(0.0, 0.8)
            out.append((x + a * wide + math.cos(b) * radius * 0.85, y - radius * c,
                        head + math.sin(b) * radius * 0.80, radius * rng.uniform(0.28, 0.5)))
    return out


def cloudbank():
    """Heaped cloud standing along the horizon."""
    rng = np.random.default_rng(16)
    heap, balls = Heap(), []
    for x, y, wide, tall in ((0.7, 1.6, 0.95, 1.00), (2.1, 1.9, 0.75, 0.70), (3.2, 1.5, 1.0, 1.36),
                             (4.6, 1.8, 0.8, 0.82), (5.8, 1.5, 1.0, 1.12), (7.2, 1.8, 0.85, 0.80),
                             (1.4, 0.8, 0.8, 0.44), (4.0, 0.8, 0.9, 0.50), (6.5, 0.8, 0.8, 0.46),
                             (0.0, 0.9, 0.8, 0.40), (2.7, 0.7, 0.7, 0.34), (5.3, 0.7, 0.7, 0.36)):
        balls += billow(rng, x, y, wide, tall, 0.02)
    # A floor of it, so that there is no seeing through underneath.
    for x in np.arange(0.0, LOOP, 0.16):
        for y in (0.9, 1.6):
            balls.append((x, y, 0.02, rng.uniform(0.16, 0.24)))
    settle(heap, *puffs(heap, balls, rng, (-0.66, -0.34, 0.66), 0.021))
    return heap, 6.0


def cloudsea():
    """Cloud all the way out, looked at from above it."""
    rng = np.random.default_rng(18)
    heap, balls = Heap(), []
    deep, y = 9.0, -1.0

    def swell(x, y):
        return (noise(np.array(x), np.array(y * 1.4), 5, 101)
                + 0.55 * noise(np.array(x), np.array(y * 1.4), 12, 102)).item()
    while y < deep:
        near = min(1.0 - y / deep, 1.0)
        size = 0.075 + 0.26 * near ** 1.4
        x = rng.uniform(0, size)
        while x < LOOP:
            rise = swell(x, y)
            # Skipping some leaves the dark gaps between one heap and the next.
            if rise > -0.45 or rng.random() < 0.5:
                radius = size * rng.uniform(0.45, 1.15) * (1.0 + 0.45 * rise)
                z = rise * (0.12 + size * 1.0)
                balls.append((x, y + rng.uniform(-0.4, 0.4) * size, z - radius * 0.3, radius))
            x += size * rng.uniform(0.55, 1.1)
        y += size * 0.75
    for x in np.arange(0.0, LOOP, 0.30):
        for y in np.arange(-1.0, deep, 0.30):
            balls.append((x, y, -0.42, 0.34))
    skin, corners, shine = puffs(heap, balls, rng, (-0.84, -0.22, 0.42), 0.030)
    # Deep places lie in the shadow of the ones round them.
    shine = shine - 0.30 * step(0.10, -0.30, skin[:, 2])
    settle(heap, skin, corners, shine)
    return heap, 9.0


def stormroof():
    """The underside of a storm: great sagging bellies of cloud, hung from the
    top of the picture and catching what light there is below."""
    rng = np.random.default_rng(20)
    heap, balls = Heap(), []
    for row in range(6):
        x = rng.uniform(0, 0.3)
        while x < LOOP:
            radius = rng.uniform(0.16, 0.44) * (1.10 - row * 0.10)
            sag = 0.42 * noise(np.array(x), np.array(0.0), 4, 111).item() \
                + 0.24 * noise(np.array(x), np.array(0.0), 10, 112).item()
            z = 1.86 - row * 0.17 - max(sag, -0.2) * (row / 5.0) * 1.0 + rng.uniform(-0.08, 0.08)
            if row < 4 or sag > -0.08:
                balls.append((x, 2.0 - row * 0.12, z, radius))
                for _ in range(3):
                    b = rng.uniform(-math.pi, 0)
                    balls.append((x + math.cos(b) * radius * 0.8, 2.0 - row * 0.12 - radius * 0.5,
                                  z + math.sin(b) * radius * 0.8, radius * rng.uniform(0.25, 0.5)))
            x += radius * rng.uniform(0.7, 1.1)
    skin, corners, shine = puffs(heap, balls, rng, (-0.55, -0.45, -0.60), 0.024, 0.08)
    # It gathers darkness towards the top.
    shine = shine * (1.0 - 0.62 * step(0.75, 2.0, skin[:, 2]))
    settle(heap, skin, corners, shine)
    slab = np.array([[(-1, 4, 1.4), (9, 4, 1.4), (9, 4, 3)], [(-1, 4, 1.4), (9, 4, 3), (-1, 4, 3)]])
    heap.add(slab, np.full(2, 0.06))
    return heap, 0.0


def drifting(kind):
    """Four clouds in a row, 2 m to each, afloat clear of every edge."""
    rng = np.random.default_rng({"heaps": 31, "more": 32, "wisps": 33}[kind])
    heap = Heap()
    for k in range(4):
        x, balls = k * 2.0 + 1.0, []
        if kind == "wisps":
            # Long and flat: what a wind makes of one.
            for level in range(2 + k % 2):
                off, long = rng.uniform(-0.20, 0.20), rng.uniform(0.34, 0.70)
                for a in np.linspace(-1.0, 1.0, 41):
                    radius = 0.062 * (1.0 - abs(a) ** 1.6) + 0.018
                    balls.append((x + off + a * long, rng.uniform(-0.03, 0.03),
                                  0.25 + level * 0.225 + 0.022 * math.sin(a * 2.6 + k)
                                  + radius * 0.5, radius * rng.uniform(0.85, 1.15)))
        else:
            wide, tall = rng.uniform(0.52, 0.66), rng.uniform(0.38, 0.60)
            for one in billow(rng, x, 0.0, wide, tall, 0.22, 3.2):
                # Nearly flat underneath, as they are.
                if one[2] - one[3] * 0.4 > 0.14:
                    balls.append(one)
            for a in np.linspace(-0.92, 0.92, 15):
                balls.append((x + a * wide, 0.0, 0.26, 0.125 * (1.0 - 0.25 * a * a)))
        parts = puffs(heap, balls, rng, (-0.60, -0.34, 0.72),
                      0.014 if kind == "wisps" else 0.018, 0.26)
        skin, corners, shine = parts
        if kind != "wisps":
            skin[:, 2] = np.where(skin[:, 2] < 0.22, 0.22 + (skin[:, 2] - 0.22) * 0.35, skin[:, 2])
            shine = shine * (0.66 + 0.34 * step(0.14, 0.46, skin[:, 2]))
        settle(heap, skin, corners, shine)
    return heap, 0.0


def clouds_0():
    return drifting("heaps")


def clouds_1():
    return drifting("more")


def clouds_2():
    return drifting("wisps")


PICTURES = ("alps", "hills", "wood", "mesas", "foothills", "ice", "crags",
            "cloudbank", "cloudsea", "stormroof",
            "clouds_0", "clouds_1", "clouds_2")


def main() -> int:
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    if not args:
        print(__doc__)
        return 2
    for name in args[1:] or PICTURES:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        global BALL
        BALL = None
        heap, pitch = globals()[name]()
        # The clouds that float on their own are three rows of one sheet.
        tall = TALL / 2 if name.startswith("clouds_") else TALL
        heap.build()
        scene = bpy.context.scene
        lean = math.radians(pitch)
        camera = bpy.data.objects.new("camera", bpy.data.cameras.new("camera"))
        camera.data.type = "ORTHO"
        camera.data.ortho_scale = LOOP
        camera.data.clip_end = 200.0
        # Aimed so that the ground nearest the camera lies on the bottom edge.
        up = np.array((0.0, math.sin(lean), math.cos(lean)))
        ahead = np.array((0.0, math.cos(lean), -math.sin(lean)))
        camera.location = np.array((LOOP / 2, 0.0, 0.0)) + up * tall / 2 - ahead * 40.0
        camera.rotation_euler = (math.pi / 2 - lean, 0.0, 0.0)
        scene.collection.objects.link(camera)
        scene.camera = camera
        scene.render.engine = "CYCLES"
        scene.cycles.device = "CPU"
        scene.cycles.samples = 48
        scene.cycles.use_denoising = False
        scene.cycles.max_bounces = 0
        scene.render.film_transparent = True
        scene.render.resolution_x, scene.render.resolution_y = 2048, int(2048 * tall / LOOP)
        scene.render.image_settings.file_format = "PNG"
        scene.render.image_settings.color_mode = "RGBA"
        # The numbers as they are: nothing may bend the greys on the way out.
        scene.view_settings.view_transform = "Raw"
        scene.render.filepath = os.path.join(args[0], name + ".png")
        bpy.ops.render.render(write_still=True)
        print("RENDERED", name)
    return 0


if __name__ == "__main__":
    sys.exit(main())
