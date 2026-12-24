"""Model what flies about in a fight: coins, gems, chips, stars, leaves, a crown.

    blender --background --python tools/blender/make_fx.py -- <outdir> [name ...]
    godot --path . res://scenes/test/fx_glyphs.tscn -- <outdir>/glyphs
    python tools/pack_fx.py <outdir> assets/effects/fx.png scripts/game3d/fx_sheet.gd

One transparent PNG each, named after what it is. tools/pack_fx.py draws the
soft things (glows, slashes, rings) and puts the lot on one sheet, so that a
whole storm of blows is one draw call.

Chips, leaves and blades are near white: the game tints them with the colour of
whatever was hit.
"""

import math
import os
import random
import sys

import bpy  # type: ignore  # provided by Blender, not pip
from mathutils import Matrix, Vector  # type: ignore

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_icons as icons  # noqa: E402
import make_scatter as base  # noqa: E402
from make_icons import GOLD, slab, star  # noqa: E402
from make_props import PARTS, ball, rod, sheet_of  # noqa: E402

COIN_FRAMES = 8
PALE = "ffe58a"
DEEP = "c9821e"
PLAIN = "f4f2fa"


def turned(objects, matrix):
    for obj in objects:
        bpy.context.view_layer.update()
        obj.matrix_world = matrix @ obj.matrix_world


def prism(points, y0, y1, colour, top=None):
    """Points going round at depth y0, drawn in to `top` of their size at y1."""
    count = len(points)
    top = 1.0 if top is None else top
    front = [(x * top, y1, z * top) for x, z in points]
    back = [(x, y0, z) for x, z in points]
    sides = [(k, (k + 1) % count, count + (k + 1) % count, count + k) for k in range(count)]
    return sheet_of(front + back,
                    [tuple(range(count)), tuple(reversed(range(count, 2 * count)))] + sides, colour)


def round_(radius, sides, off=0.0):
    return [(math.cos(off + math.tau * k / sides) * radius,
             math.sin(off + math.tau * k / sides) * radius) for k in range(sides)]


def coin(frame):
    """Twelve-sided and thick, with a raised rim and a star on both faces."""
    sides = 12
    first = len(PARTS)
    prism(round_(0.46, sides, 0.13), 0.085, -0.085, DEEP)
    for way in (1, -1):
        prism(round_(0.46, sides, 0.13), 0.0, -0.115 * way, GOLD, 0.95)
        prism(round_(0.355, sides, 0.13), -0.10 * way, -0.122 * way, DEEP, 0.98)
        prism(round_(0.33, sides, 0.13), -0.10 * way, -0.128 * way, "f7c948", 0.98)
        points = []
        for k in range(10):
            a = math.pi / 2 + k * math.pi / 5
            r = 0.235 if k % 2 == 0 else 0.11
            points.append((math.cos(a) * r, math.sin(a) * r))
        prism(points, -0.10 * way, -0.165 * way, PALE, 0.78)
    turned(PARTS[first:], Matrix.Rotation(math.pi * frame / COIN_FRAMES + 0.06, 4, "Z"))


def gem(colour, light, seed):
    """Eight sides, a flat table, and a point underneath, seen a little from over."""
    first = len(PARTS)
    belt = [Vector((math.cos(a) * 0.44, math.sin(a) * 0.44, 0.14))
            for a in (math.tau * k / 8 + 0.2 for k in range(8))]
    table = [Vector((math.cos(a) * 0.25, math.sin(a) * 0.25, 0.33))
             for a in (math.tau * k / 8 + 0.2 + math.pi / 8 for k in range(8))]
    points = belt + table + [Vector((0, 0, -0.42))]
    rng = random.Random(seed)
    faces = {light: [tuple(range(8, 16))], colour: []}
    for k in range(8):
        n = (k + 1) % 8
        faces[light if rng.random() < 0.3 else colour].append((k, n, 8 + k))
        faces[light if rng.random() < 0.3 else colour].append((n, 8 + n, 8 + k))
        faces[light if rng.random() < 0.25 else colour].append((k, 16, n))
    for own, some in faces.items():
        obj = sheet_of([tuple(p) for p in points], some, own)
        node = obj.data.materials[0].node_tree.nodes["Principled BSDF"]
        node.inputs["Roughness"].default_value = 0.18
    turned(PARTS[first:], Matrix.Rotation(math.radians(22), 4, "X"))


def chip(seed):
    rng = random.Random(seed)
    obj = ball((0, 0, 0), 0.42, PLAIN, (1.0, 0.7, 0.62), rng.uniform(0, 6), detail=1)
    for vertex in obj.data.vertices:
        vertex.co *= rng.uniform(0.72, 1.12)


def leaf():
    sheet_of([(0, 0, 0.46), (0.22, 0.06, 0.12), (0.17, 0.05, -0.2), (0, 0, -0.44),
              (-0.17, 0.05, -0.2), (-0.22, 0.06, 0.12), (0, -0.09, 0.05)],
             [(k, (k + 1) % 6, 6) for k in range(6)], PLAIN)


def blade():
    """One of the storm's: a thin curved knife with no handle."""
    outer = [(-0.46 + 0.92 * k / 8, 0.33 * math.sin(math.pi * k / 8) - 0.10) for k in range(9)]
    inner = [(0.46 - 0.92 * k / 8, 0.13 * math.sin(math.pi * k / 8) - 0.11) for k in range(1, 8)]
    ridge = []
    points = [(x, 0.02, z) for x, z in outer + inner]
    count = len(points)
    for k in range(9):
        x, z = outer[k]
        ridge.append((x * 0.96, -0.10 * math.sin(math.pi * k / 8), z - 0.09 * math.sin(math.pi * k / 8)))
    faces = [(k, k + 1, count + k + 1, count + k) for k in range(8)]
    for k in range(8):
        a = 8 + k
        faces.append((a, (a + 1) % count, count + 7 - k, count + 8 - k))
    sheet_of(points + ridge, faces, PLAIN)


def mote():
    """Experience: a little eight-sided crystal."""
    points = [(0, 0, 0.46), (0.28, 0, 0), (0, -0.28, 0), (-0.28, 0, 0), (0, 0.28, 0), (0, 0, -0.46)]
    faces = [(0, 1, 2), (0, 2, 3), (0, 3, 4), (0, 4, 1), (5, 2, 1), (5, 3, 2), (5, 4, 3), (5, 1, 4)]
    obj = sheet_of(points, faces, "8ea0ff")
    obj.rotation_euler = (0, 0, 0.5)


def stardust():
    star((0, 0), 0.47, "c9a6ff", thick=0.24, points=4, inner=0.40)


def star5():
    star((0, -0.02), 0.48, "ffcf45", thick=0.22, points=5, inner=0.50)


def crown():
    """For a world finished: iron, thorns round the foot of it, and one red stone."""
    sides = 20
    low, high = 0.33, 0.37
    points, faces = [], []
    for k in range(sides):
        a = math.tau * k / sides - math.pi / 2
        tall = 0.40 if k % 4 == 0 else 0.15 if k % 2 == 0 else 0.22
        points += [(math.cos(a) * low, math.sin(a) * low * 0.86, -0.22),
                   (math.cos(a) * high * 1.12, math.sin(a) * high, tall)]
    count = len(points)
    for k in range(sides):
        n = (k + 1) % sides
        faces.append((k * 2, n * 2, n * 2 + 1, k * 2 + 1))
    points += [(x * 0.90, y * 0.90, z) for x, y, z in points[:count]]
    faces += [tuple(count + i for i in reversed(f)) for f in list(faces)]
    sheet_of(points, faces, "6a5c52")
    for k in range(0, sides, 4):
        a = math.tau * k / sides - math.pi / 2
        ball((math.cos(a) * high * 1.14, math.sin(a) * high, 0.43), 0.040, "d8ccb0", (0.8, 0.8, 1.7), detail=1)
    for k in range(sides):
        a = math.tau * k / sides
        at = (math.cos(a) * 0.335, math.sin(a) * 0.29, -0.225)
        ball(at, 0.058, "2c2224", detail=1)
        rod(at, (at[0] * 1.32, at[1] * 1.32, -0.225 + (0.09 if k % 2 else -0.06)), 0.026, "3c2e2e", 0.0, sides=4)
    for x, own in ((-0.19, "4a1014"), (0.0, "d01824"), (0.19, "4a1014")):
        y = -0.36 + abs(x) * 0.42
        for part in (0,):
            size = 0.075 if x == 0 else 0.056
            obj = sheet_of([(x, y, -0.02 + size * 1.25), (x + size, y + 0.02, -0.02), (x, y, -0.02 - size * 1.25),
                            (x - size, y + 0.02, -0.02), (x, y - 0.06, -0.02)],
                           [(0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4)], own)
    ball((0, 0.05, 0.02), 0.27, "2a1014", (1.0, 0.8, 0.95), detail=2)


def horns():
    """What stands beside a boss's name: a horned mask."""
    face = [(-0.27, 0.16), (-0.12, 0.23), (0.12, 0.23), (0.27, 0.16), (0.24, -0.10),
            (0.12, -0.20), (0.11, -0.34), (-0.11, -0.34), (-0.12, -0.20), (-0.24, -0.10)]
    count = len(face)
    sheet_of([(x, 0, z) for x, z in face] + [(0, -0.20, 0.02)],
             [(k, (k + 1) % count, count) for k in range(count)], "fbf3e6")
    for s in (-1, 1):
        slab([(s * 0.05, -0.02), (s * 0.19, 0.06), (s * 0.18, -0.08), (s * 0.09, -0.10)],
             "3a1030", 0.05, -0.20)
        path = [Vector((s * 0.21, 0, 0.14)), Vector((s * 0.36, 0, 0.20)),
                Vector((s * 0.44, 0, 0.34)), Vector((s * 0.40, 0, 0.48))]
        wide = [0.095, 0.075, 0.045, 0.0]
        for k in range(3):
            rod(path[k], path[k + 1], wide[k], "d9a15a", wide[k + 1], 7)
            if k:
                ball(path[k], wide[k] * 0.99, "d9a15a")
    for x in (-0.06, 0.0, 0.06):
        slab([(x - 0.012, -0.22), (x + 0.012, -0.22), (x + 0.010, -0.33), (x - 0.010, -0.33)],
             "3a1030", 0.04, -0.12)
    slab([(0.0, 0.0), (0.035, -0.08), (-0.035, -0.08)], "3a1030", 0.05, -0.215)


def book():
    """A skill learnt."""
    for s in (-1, 1):
        sheet_of([(0, -0.06, -0.26), (s * 0.44, 0.02, -0.20), (s * 0.44, 0.02, 0.30), (0, -0.06, 0.24)],
                 [(0, 1, 2, 3)], "fff3d8" if s < 0 else "f1e2c0")
        slab([(0, -0.31), (s * 0.48, -0.25), (s * 0.48, 0.34), (0, 0.28)], "7a4fd0", 0.05, 0.08)
    star((0, 0.03), 0.20, "ffcf45", y=-0.14, thick=0.12, points=4, inner=0.36)


THINGS = {("coin_%d" % k): (lambda k=k: coin(k), 128) for k in range(COIN_FRAMES)}
THINGS.update({
    "gem_red": (lambda: gem("e8304f", "ff8a96", 2), 128),
    "gem_green": (lambda: gem("28b45c", "8df0a0", 5), 128),
    "gem_blue": (lambda: gem("2f86ee", "96d4ff", 9), 128),
    "chip_0": (lambda: chip(3), 128), "chip_1": (lambda: chip(11), 128),
    "chip_2": (lambda: chip(27), 128),
    "leaf": (leaf, 128), "blade": (blade, 256), "mote": (mote, 128),
    "stardust": (stardust, 128), "star5": (star5, 128),
    "crown": (crown, 512), "horns": (horns, 256), "book": (book, 256),
})


def main() -> int:
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    if not args:
        print(__doc__)
        return 2
    outdir, only = args[0], args[1:]
    base.clear_scene()
    base.build_camera_and_lights(1.06, 0.0)
    icons.light_for_icons()
    scene = bpy.context.scene
    for name, (job, tile) in THINGS.items():
        if only and name not in only:
            continue
        base.configure_render(outdir, (tile, tile))
        scene.cycles.samples = 32
        scene.view_settings.view_transform = "Standard"
        tilted = name == "crown"
        scene.camera.location = (0.0, -6.0, 1.35 if tilted else 0.0)
        scene.camera.rotation_euler = (math.radians(78 if tilted else 90), 0, 0)
        job()
        for obj in PARTS:
            base._flat_shade(obj)
        scene.render.filepath = os.path.join(outdir, name + ".png")
        bpy.ops.render.render(write_still=True)
        base._delete(list(PARTS))
        PARTS.clear()
    return 0


if __name__ == "__main__":
    sys.exit(main())
