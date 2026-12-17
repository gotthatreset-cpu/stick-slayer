"""Model what stands on, behind and inside each stretch of the mountain.

    blender --background --python tools/blender/make_hillside.py -- <zone> <outdir> [id ...]
    python tools/blender/pack_hillside.py <outdir> assets/sprites/hill/<zone>.png

<zone> is an id from data/zones.json, or "summit", which is one picture and
needs no packing. data/hillside.json lists what each zone has, in the order it
lies on the sheet, and how many metres each picture covers; the game reads the
same file, so the two cannot disagree. Name some ids to render only those.

One sheet to a zone, in colour, because a lightning-split tree is only ever in
one zone: the game then holds the sheet of the zone it is in and no other.
Fourteen 256 px squares, and the zone's camp in the last two.

The things themselves are in hillside_things.py, the shapes they are made of in
hillside_shapes.py. The camera rule is make_scatter.py's: the frame starts at
the ground, so whatever is under it is cropped. Only what is BURIED is centred
instead, and what hangs from the surface has the surface at the top of its
frame. The lights are suns, because these run from half a metre across to seven
and a lamp would light each size differently.
"""

import json
import math
import os
import random
import sys

import bpy  # type: ignore  # provided by Blender, not pip

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import hillside_things as things  # noqa: E402
import make_props as props  # noqa: E402
import make_scatter as base  # noqa: E402
from hillside_shapes import *  # noqa: E402,F401,F403
from hillside_things import HULL, METAL, flag_line  # noqa: E402

TILE = 256
CAMP_TILE, CAMP_METRES = (512, 256), 3.84
SUMMIT_TILE, SUMMIT_METRES = (1024, 544), 8.0
LIST = os.path.join(os.path.dirname(os.path.abspath(__file__)),
                    "..", "..", "data", "hillside.json")


# ---------------------------------------------------------------------- camps
#
# The fire is in the same place in all of them, because landmarks.gd flickers a
# light over it.

FIRE_X = 0.62


def fire():
    for k in range(9):
        a = k * math.tau / 9
        ball((FIRE_X + math.cos(a) * 0.30, -0.3 + math.sin(a) * 0.22, 0.04), 0.085,
             "77726b", (1, 1, 0.8), k)
    for a in (-0.5, 0.45):
        rod((FIRE_X - 0.24, -0.3, 0.08 + a * 0.08), (FIRE_X + 0.24, -0.3, 0.12 - a * 0.16),
            0.045, props.WOOD)
    for dx, h, w, c in ((0.0, 0.46, 0.15, "f08a24"), (-0.10, 0.28, 0.10, "e8641c"),
                        (0.11, 0.32, 0.10, "e8641c"), (0.01, 0.26, 0.085, "ffd75e")):
        y = -0.40 if c == "ffd75e" else -0.32
        rod((FIRE_X + dx, y, 0.08), (FIRE_X + dx * 0.6, y, 0.08 + h), w, c, 0.0, sides=7)
        lit(c, 1.5)


def a_tent(canvas, shade, snow=False, patch=None):
    """An A-frame seen a little from the front, so the doorway shows."""
    l, r, top, near, far = -1.72, -0.22, 1.12, -0.55, 0.75
    ridge = (l + r) / 2
    sheet_of([(l, near, 0), (r, near, 0), (ridge, near, top), (l + 0.18, far, 0),
              (r + 0.18, far, 0), (ridge + 0.18, far, top)],
             [(0, 2, 5, 3), (1, 4, 5, 2)], canvas)
    sheet_of([(l, near, 0), (ridge - 0.18, near, 0), (ridge, near, top),
              (ridge + 0.20, near, 0), (r, near, 0)], [(0, 1, 2), (2, 3, 4)], canvas)
    sheet_of([(ridge - 0.2, near + 0.05, 0), (ridge + 0.22, near + 0.05, 0),
              (ridge, near + 0.05, top - 0.03)], [(0, 1, 2)], "2a1a14")
    rod((ridge, near - 0.01, 0), (ridge, near - 0.01, top + 0.10), 0.022, props.WOOD)
    for x in (l - 0.17, r + 0.2):
        rod((x, near, 0), (ridge, near, top), 0.008, props.ROPE)
    block((ridge, near - 0.03, 0.03), (r - l, 0.03, 0.06), shade)
    if patch:
        for z in (0.34, 0.58):
            block((l + (ridge - l) * z / top + 0.12, near - 0.015, z), (0.13, 0.02, 0.12),
                  patch, 0.3)
    if snow:
        rng = random.Random(5)
        for k in range(7):
            for side in (-1, 1):
                z = top - 0.077 * k
                lump(rng, (ridge + side * (ridge - l) * (top - z) / top, near - 0.01,
                           z + 0.015), 0.085, (SNOW, SNOW_SHADE), (1.4, 0.9, 0.62), 0.10, 1)


def domed(colour, trim, tall, r, door):
    """A dome tent in panels, with the door towards the fire."""
    x, panels, rows = -0.95, 10, 4
    for p in range(panels):
        points = []
        for k in range(rows + 1):
            t = math.pi / 2 * k / rows
            for q in (math.tau * p / panels, math.tau * (p + 1) / panels):
                points.append((x + math.cos(q) * math.cos(t) * r,
                               0.1 + math.sin(q) * math.cos(t) * r, math.sin(t) * tall))
        sheet_of(points, [(k * 2, k * 2 + 1, k * 2 + 3, k * 2 + 2) for k in range(rows)],
                 colour if p % 2 else trim)
    sheet_of([(x + 0.28 + math.cos(a) * 0.26, -0.78, math.sin(a) * 0.60)
              for a in (math.pi * k / 8 for k in range(9))], [tuple(range(9))], door)


def seat():
    rod((1.08, -0.35, 0.12), (1.52, -0.05, 0.12), 0.12, props.WOOD, sides=9)


def pole(colour="8b8378"):
    rod((1.62, 0.2, 0), (1.62, 0.2, 1.78), 0.028, colour)


def pennant(colour):
    pole()
    sheet_of([(1.62, 0.2, 1.75), (1.62, 0.2, 1.35), (1.12, 0.14, 1.59)], [(0, 1, 2)],
             colour)


def camp_meadow(rng):
    a_tent("c4653a", "8f4527")
    fire()
    seat()
    pennant("e7d9a8")
    grass(rng, 10, 1.7, 0.10, 0.22, LEAF, y=0.3)


def camp_forest(_rng):
    a_tent("6f7f45", "4f5c30", patch="a5843f")
    fire()
    seat()
    pennant("d99438")
    for x, z in ((-0.02, 0.07), (0.14, 0.07), (0.06, 0.19)):
        rod((x, 0.35, z), (x + 0.02, 0.85, z), 0.07, "8a6a48", sides=8)
    for x, z in ((1.28, 0.10), (1.45, 0.08)):
        toadstool(x, -0.45, z, 0.07, "b3392c", False)


def camp_cliffs(rng):
    """A lean-to of patched cloth against a standing rock."""
    crag(rng, -1.45, 0.35, 0.72, 1.55, RED_ROCK[:3], 0.05, 6, 0.55, 3)
    sheet_of([(-1.45, -0.45, 1.30), (-0.15, -0.5, 0.0), (-0.10, 0.7, 0.0),
              (-1.40, 0.7, 1.30)], [(0, 1, 2, 3)], "c9a24a")
    sheet_of([(-1.45, -0.44, 1.28), (-0.15, -0.49, 0.0), (-1.45, -0.44, 0.0)],
             [(0, 1, 2)], "33231a")
    sheet_of([(-1.45, -0.46, 1.30), (-0.15, -0.51, 0.0), (-0.36, -0.51, 0.0),
              (-1.45, -0.46, 1.08)], [(0, 1, 2, 3)], "d8b45c")
    rod((-1.45, -0.46, 0), (-1.45, -0.46, 1.38), 0.028, props.WOOD)
    fire()
    seat()
    pennant("b8412f")


def camp_snowline(rng):
    a_tent("b8382c", "7c241d", snow=True)
    fire()
    seat()
    snow_on(rng, 1.30, -0.2, 0.23, 0.42, 0.5, 0.06)
    pennant("f1f6fb")
    for x, lean in ((0.05, 0.05), (0.14, 0.10)):
        rod((x, 0.5, 0), (x + lean, 0.5, 1.35), 0.032, "3f78c0", sides=6)
    snow_on(rng, -0.90, -0.5, 0.0, 1.9, 0.3, 0.10)


def camp_glacier(rng):
    """An ice house: warmer than it looks."""
    x, r = -0.95, 0.84
    for k in range(5):
        low, high = math.pi / 10 * k, math.pi / 10 * (k + 1) - 0.03
        count = max(12 - k * 2, 5)
        for p in range(count):
            a = math.tau * (p + (k % 2) * 0.5) / count
            b = a + math.tau / count - 0.06
            sheet_of([(x + math.cos(q) * math.cos(t) * r, 0.1 + math.sin(q) * math.cos(t) * r,
                       math.sin(t) * r * 1.10)
                      for q, t in ((a, low), (b, low), (b, high), (a, high))],
                     [(0, 1, 2, 3)], rng.choice(("e9f4fa", "d3e8f3", "f4fafd", "c3dfee")))
    ball((x, 0.1, 0.0), r * 0.94, "8fb9d0", (1, 1, 1.08), detail=3)
    for k in range(7):
        a = math.pi * k / 6
        block((x + 0.34 + math.cos(a) * 0.31, -0.80, math.sin(a) * 0.42 + 0.06),
              (0.17, 0.30, 0.15), "e9f4fa", math.pi / 2 - a)
    sheet_of([(x + 0.34 + math.cos(a) * 0.24, -0.93, math.sin(a) * 0.38)
              for a in (math.pi * k / 8 for k in range(9))], [tuple(range(9))], "d98a3a")
    lit("d98a3a", 0.5)
    fire()
    seat()
    snow_on(rng, 1.30, -0.2, 0.23, 0.42, 0.5, 0.06)
    pennant("e8662c")


def camp_storm(rng):
    """Low, dark, tied down at every corner and weighted with stones."""
    domed("4f6a86", "43596f", 0.80, 0.80, "1b2029")
    for x0, x1 in ((-1.50, -1.80), (-0.35, 0.02)):
        rope([(x0, -0.55, 0.50), (x1, -0.6, 0.0)], 0.012)
        lump(rng, (x1 + 0.02, -0.6, 0.05), 0.11, SLATE, (1.2, 1, 0.8), 0.15, 1)
    for x in (-1.45, -1.05):
        lump(rng, (x, -0.76, 0.02), 0.10, SLATE, (1.3, 1, 0.7), 0.15, 1)
    fire()
    seat()
    flag(1.62, 0.2, 1.72, -0.55, 0.34, "8e3430", rng, True)
    pole("7c7068")


def camp_clouds(rng):
    """A round white tent with gold on it."""
    x, sides = -0.95, 12
    for k in range(sides):
        def around(r, z, n=k):
            a = n * math.tau / sides
            return (x + math.cos(a) * r, 0.1 + math.sin(a) * r, z)
        for r, low, high, odd, even in ((0.74, 0.0, 0.66, "f4ecda", "e8dcc2"),
                                        (0.755, 0.50, 0.66, "c8402f", "e9bb3c")):
            sheet_of([around(r, low), around(r, low, k + 1), around(r, high, k + 1),
                      around(r, high)], [(0, 1, 2, 3)], odd if k % 2 else even)
        sheet_of([around(0.86, 0.62), around(0.86, 0.62, k + 1), (x, 0.1, 1.22)],
                 [(0, 1, 2)], "f4ecda" if k % 2 else "dcb24a")
    rod((x, 0.1, 1.15), (x, 0.1, 1.40), 0.03, GOLD[0], 0.01, sides=6)
    ball((x, 0.1, 1.36), 0.06, GOLD[1])
    block((x + 0.12, -0.70, 0.26), (0.34, 0.06, 0.52), "a8442f")
    fire()
    seat()
    pole("8b6b48")
    flag_line(rng, (x, 0.1, 1.36), (1.62, 0.2, 1.74), 0.22, 9, 0.17, 0.008)
    grass(rng, 10, 1.7, 0.12, 0.28, WHEAT, 0.3, y=0.3)


def camp_space(_rng):
    """A pressure dome. Nothing burns up here, so the fire is a lamp."""
    domed(HULL, "c3c9d2", 0.98, 0.80, "2b5a7a")
    sheet_of([(-0.67 + math.cos(a) * 0.15, -0.86, 0.30 + math.sin(a) * 0.15)
              for a in (n * math.tau / 12 for n in range(12))], [tuple(range(12))], "ffd27a")
    lit("ffd27a", 1.1)
    for k in range(9):
        a = math.pi * k / 8
        ball((-0.67 + math.cos(a) * 0.29, -0.80, math.sin(a) * 0.63), 0.045, "e8662c",
             detail=1)
    rod((-0.95, 0.1, 0.95), (-0.95, 0.1, 1.45), 0.018, METAL, sides=5)
    ball((-0.95, 0.1, 1.47), 0.045, "ff6a4a")
    lit("ff6a4a", 1.4)
    for x, y in ((-0.22, -0.1), (0.22, -0.1), (0.0, 0.2)):
        rod((FIRE_X + x, y - 0.3, 0.0), (FIRE_X, -0.3, 0.20), 0.022, METAL, sides=5)
    ball((FIRE_X, -0.3, 0.30), 0.15, "ffb545")
    lit("ffb545", 1.6)
    block((FIRE_X, -0.3, 0.47), (0.20, 0.2, 0.05), "8f949c")
    block((1.22, -0.1, 0.14), (0.42, 0.34, 0.28), "c2683a")
    block((1.22, -0.28, 0.14), (0.44, 0.02, 0.05), HULL)
    pole("d8d8d4")
    sheet_of([(1.62, 0.2, 1.76), (1.08, 0.16, 1.76), (1.08, 0.16, 1.42),
              (1.62, 0.2, 1.42)], [(0, 1, 2, 3)], "2f6fb8")
    sheet_of([(1.46, 0.1, 1.51), (1.35, 0.1, 1.69), (1.24, 0.1, 1.51)], [(0, 1, 2)],
             "e8662c")


CAMPS = {"meadow": camp_meadow, "forest": camp_forest, "cliffs": camp_cliffs,
         "snowline": camp_snowline, "glacier": camp_glacier, "storm": camp_storm,
         "clouds": camp_clouds, "space": camp_space}


# --------------------------------------------------------------------- summit

def summit(rng):
    """The top of the world: old stones round a star, the crystals the mountain
    has been growing all this way, and his flag over everything."""
    stone = ("b8b0c4", "a39bb2", "cdc6d8")
    # Three broad steps, so it reads as a place and not as one more rock.
    for k, (wide, deep) in enumerate(((6.9, 2.6), (5.5, 2.2), (4.1, 1.8))):
        points, n = [], 14
        for dz in (-0.14, 0.10):
            for q in range(n):
                a, r = q * math.tau / n, rng.uniform(0.97, 1.02)
                points.append((math.cos(a) * wide / 2 * r, 0.7 + math.sin(a) * deep / 2,
                               0.10 + k * 0.20 + dz))
        dapple(tube(points, n, stone[0], True), stone, rng)
    # Standing stones, tallest in the middle, with gold let into each.
    for x, y, tall, lean in ((-2.35, 0.5, 1.55, -0.08), (-1.45, 0.9, 2.35, -0.05),
                             (1.45, 0.9, 2.35, 0.05), (2.35, 0.5, 1.55, 0.08)):
        crag(rng, x, y, 0.62, 0.5 + tall, stone, lean, 5, 0.62, 3, 0.3)
        for k in range(3):
            block((x + lean * 0.5, y - 0.27, 0.75 + tall * (0.18 + 0.20 * k)),
                  (0.20 - k * 0.04, 0.05, 0.06), GOLD[1])
            lit(GOLD[1], 0.7)
    # The star, in a gold ring.
    middle = Vector((0, 0.6, 2.35))
    for n in range(20):
        a, b = n * math.tau / 20, (n + 1) * math.tau / 20
        rod(middle + Vector((math.cos(a) * 1.02, 0, math.sin(a) * 1.02)),
            middle + Vector((math.cos(b) * 1.02, 0, math.sin(b) * 1.02)), 0.085,
            GOLD[n % 3], sides=6)
    tips = []
    for n in range(10):
        a, r = math.pi / 2 + n * math.tau / 10, 0.31 if n % 2 else 0.74
        tips.append((math.cos(a) * r, 0.5, 2.35 + math.sin(a) * r))
    for n in range(10):
        sheet_of([(0, 0.28, 2.35), tips[n], tips[(n + 1) % 10]], [(0, 1, 2)], "f3b93a")
        lit("ffe08a" if n % 2 else "f3b93a", 0.45 if n % 2 else 0.30)
    for side in (-1, 1):
        rod((side * 0.62, 0.6, 0.6), (side * 0.80, 0.6, 1.72), 0.13, stone[0], 0.10, sides=7)
    for x, tall, r, lean in ((-3.05, 0.95, 0.12, -0.28), (-2.75, 1.35, 0.15, -0.05),
                             (2.78, 1.30, 0.15, 0.08), (3.10, 0.90, 0.12, 0.28),
                             (-0.95, 0.95, 0.07, -0.10), (0.98, 0.92, 0.07, 0.10)):
        spike((x, 0.2, 0.0), (x + lean, 0.2, tall), r, TEAL, rng, 6, 0.45)
    # No higher than this, or it stands in the words "The summit".
    rod((-1.95, 1.2, 0.2), (-1.95, 1.2, 3.55), 0.055, "efe6d2", 0.045, sides=8)
    ball((-1.95, 1.2, 3.59), 0.10, GOLD[1])
    flag(-1.99, 1.2, 3.46, -1.75, 0.98, "c8332a", rng)


# ---------------------------------------------------------------------- scene

def aim(camera, tile, metres, place):
    scene = bpy.context.scene
    scene.render.resolution_x, scene.render.resolution_y = tile
    camera.data.ortho_scale = metres
    tall = metres * tile[1] / tile[0]
    camera.location = (0.0, -12.0, {"buried": 0.0, "roots": -tall / 2.0}.get(
        place, tall / 2.0))


def build_lights():
    for obj in [o for o in bpy.data.objects if o.type == "LIGHT"]:
        bpy.data.objects.remove(obj, do_unlink=True)
    for name, strength, tilt, turn, colour in (
            ("key", 3.5, 52.0, -42.0, (1.0, 0.97, 0.92)),
            ("fill", 0.55, 80.0, 60.0, (0.70, 0.82, 1.0))):
        data = bpy.data.lights.new(name, type="SUN")
        data.energy, data.angle, data.color = strength, 0.15, colour
        obj = bpy.data.objects.new(name, data)
        obj.rotation_euler = (math.radians(tilt), 0.0, math.radians(turn))
        bpy.context.collection.objects.link(obj)
    world = bpy.data.worlds.new("sky")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.36, 0.40, 0.48, 1)
    bpy.context.scene.world = world


def main() -> int:
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    if len(args) < 2 or (args[0] != "summit" and args[0] not in CAMPS):
        print(__doc__)
        return 2
    zone, outdir, only = args[0], args[1], args[2:]
    if zone == "summit":
        jobs = [("summit", "summit", summit, SUMMIT_TILE, SUMMIT_METRES, "on")]
    else:
        with open(LIST, encoding="utf-8") as file:
            listed = json.load(file)[zone]["things"]
        jobs = [("%02d_%s" % (index, thing["id"]), thing["id"], getattr(things, thing["id"]),
                 (TILE, TILE), thing["metres"], thing["place"])
                for index, thing in enumerate(listed)]
        jobs.append(("camp", "camp", CAMPS[zone], CAMP_TILE, CAMP_METRES, "on"))
    base.clear_scene()
    base.build_camera_and_lights(1.0, 1.0)
    build_lights()
    base.configure_render(outdir, (TILE, TILE))
    bpy.context.scene.view_settings.view_transform = "Standard"
    for name, what, job, tile, metres, place in jobs:
        if only and what not in only:
            continue
        aim(bpy.context.scene.camera, tile, metres, place)
        job(random.Random(what))
        bpy.context.scene.render.filepath = os.path.join(outdir, name + ".png")
        bpy.ops.render.render(write_still=True)
        base._delete(list(props.PARTS))
        props.PARTS.clear()
        props.MATERIALS.clear()
    print("RENDERED %s" % zone)
    return 0


if __name__ == "__main__":
    sys.exit(main())
