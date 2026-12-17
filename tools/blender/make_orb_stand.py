"""Model the stand the two glass balls of the HUD sit in: energy and mana.

    blender --background --python tools/blender/make_orb_stand.py -- assets/sprites/orb_stand.png

One 320 px picture. The ball itself is not in it: resources/shaders/orb.gdshader
draws that, under this, where HudOrb.BALL says the hole is. Lamps and colours as
in make_icons.py.
"""

import math
import os
import sys

import bpy  # type: ignore  # provided by Blender, not pip

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_icons as icons  # noqa: E402
import make_scatter as base  # noqa: E402
from make_icons import slab  # noqa: E402
from make_props import ball, block, rod  # noqa: E402

TILE = 320
MIDDLE, R = (0.0, 0.585), 0.36       # of the glass, in a 1 x 1 tile
PURPLE, DEEP, PALE, GOLD = "7a5fd0", "4b3a92", "a892f2", "ffc23d"


def hoop(radius, thick, wide, colour, start, end, steps, y):
    """A band round the glass: square-cut, so that its faces catch the light."""
    for k in range(steps):
        a, b = (start + (end - start) * (k + t) / steps for t in (0.0, 1.0))
        inner, outer = radius, radius + wide
        pts = [(MIDDLE[0] + math.cos(t) * r, MIDDLE[1] + math.sin(t) * r)
               for t, r in ((a, inner), (a, outer), (b, outer), (b, inner))]
        slab(pts, colour[k % len(colour)], thick, y)


def stand():
    hoop(R - 0.015, 0.16, 0.060, (PURPLE, "7159c6"), 0, math.tau, 26, 0.0)
    hoop(R - 0.018, 0.19, 0.020, (PALE,), 0, math.tau, 26, 0.0)
    for angle in (20, 90, 160, 215, 325):
        a = math.radians(angle)
        x, z = MIDDLE[0] + math.cos(a) * (R + 0.018), MIDDLE[1] + math.sin(a) * (R + 0.018)
        ball((x, -0.10, z), 0.036, GOLD, (1, 0.8, 1))
    # The foot: two claws, a neck and a broad block to stand on.
    for s in (-1, 1):
        slab([(s * 0.10, 0.10), (s * 0.30, 0.12), (s * 0.40, 0.30), (s * 0.37, 0.42), (s * 0.28, 0.30),
              (s * 0.12, 0.215)][::s], PURPLE, 0.20, -0.06)
        ball((s * 0.375, -0.14, 0.415), 0.042, GOLD)
    rod((0, 0, 0.10), (0, 0, 0.215), 0.22, DEEP, 0.13, 10)
    block((0, -0.02, 0.095), (0.60, 0.30, 0.075), PURPLE)
    block((0, -0.02, 0.040), (0.72, 0.34, 0.060), DEEP)
    slab([(-0.085, 0.125), (0.0, 0.055), (0.085, 0.125), (0.0, 0.205)], GOLD, 0.08, -0.19)


def main() -> int:
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    if not args:
        print(__doc__)
        return 2
    base.clear_scene()
    base.build_camera_and_lights(1.0, 1.0)
    icons.light_for_icons()
    base.configure_render(os.path.dirname(args[0]) or ".", (TILE, TILE))
    bpy.context.scene.cycles.samples = 64
    bpy.context.scene.view_settings.view_transform = "Standard"
    stand()
    bpy.context.scene.render.filepath = os.path.abspath(args[0])
    bpy.ops.render.render(write_still=True)
    print("RENDERED the stand")
    return 0


if __name__ == "__main__":
    sys.exit(main())
