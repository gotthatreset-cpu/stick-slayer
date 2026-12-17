"""Model the ten skills, for the round buttons under the fight and the pages
that tell about them.

    blender --background --python tools/blender/make_skill_icons.py -- <outdir> [icon ...]
    python tools/blender/pack_sheet.py <outdir> assets/sprites/skill_icons.png 5

The tiles, lamps and rules of make_icons.py, at 192 px as these are seen large.
Each lies on a disc of its own colour in the game, so it is drawn in lighter
and warmer shades than that colour, and fills a circle rather than a square.
The order of SKILLS at the bottom is SkillIcons.ORDER in skill_icons.gd.
"""

import math
import os
import sys

import bpy  # type: ignore  # provided by Blender, not pip
from mathutils import Vector  # type: ignore

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_icons as icons  # noqa: E402
import make_scatter as base  # noqa: E402
from make_icons import GOLD, GREEN, RED, STEEL, WHITE, WOOD, bolt, ring, slab, star  # noqa: E402
from make_props import PARTS, ball, block, rod, sheet_of, wheel  # noqa: E402

TILE = 192
MID = 0.50


def turned(points, turn, at=(0.0, MID), size=1.0):
    c, s = math.cos(turn), math.sin(turn)
    return [(at[0] + (x * c - z * s) * size, at[1] + (x * s + z * c) * size) for x, z in points]


def sword(turn, at=(0.0, MID), size=1.0, y=0.0, light="ffffff", dark="aebcd4", hilt=GOLD,
          grip=WOOD, long=0.62):
    """Two faces of steel meeting down the middle, so that it has an edge."""
    slab(turned([(0, 0), (-.085, 0), (-.085, long - .15), (0, long)], turn, at, size), light, 0.06, y)
    slab(turned([(0, 0), (0, long), (.085, long - .15), (.085, 0)], turn, at, size), dark, 0.06, y)
    if hilt:
        slab(turned([(-.20, -.07), (.20, -.07), (.22, .03), (-.22, .03)], turn, at, size), hilt, 0.14,
             y - 0.02)
        slab(turned([(-.05, -.28), (.05, -.28), (.05, -.06), (-.05, -.06)], turn, at, size), grip, 0.10, y)
        end = turned([(0, -.31)], turn, at, size)[0]
        ball((end[0], y - 0.02, end[1]), 0.07 * size, hilt)


def sweep(at, radius, thick, start, end, colour, y=0.0, steps=14, deep=0.07):
    """The path a blade leaves in the air: an arc, thick in the middle and
    sharp at both ends. Angles in degrees."""
    out, back = [], []
    for k in range(steps + 1):
        t = k / steps
        a = math.radians(start + (end - start) * t)
        fat = thick * math.sin(math.pi * t) ** 0.8
        out.append((at[0] + math.cos(a) * radius, at[1] + math.sin(a) * radius))
        back.append((at[0] + math.cos(a) * (radius - fat), at[1] + math.sin(a) * (radius - fat)))
    return slab(out + list(reversed(back[1:-1])), colour, deep, y)


def flurry():
    """One blade, seen three times: it is that quick."""
    at = (-0.16, 0.30)
    for k, (turn, light, dark) in enumerate(((-82, "ffb066", "f28a35"), (-48, "ffdcae", "ffbe78"),
                                             (-14, "ffffff", "b9c6dc"))):
        sword(math.radians(turn), at, 1.0, 0.12 - k * 0.12, light, dark, GOLD if k == 2 else None)


def heavy():
    """A fist in a mailed glove, coming straight at you."""
    steel, shade = "dfe6f2", "a9b6ca"
    rod((0.03, 0.10, 0.06), (0.03, 0.04, 0.34), 0.23, "ffb02e", 0.21, 10)
    rod((0.03, 0.05, 0.06), (0.03, 0.05, 0.13), 0.27, "c97a12", 0.27, 10)
    block((0.0, 0.0, 0.55), (0.60, 0.34, 0.46), shade)
    for k in range(4):
        x = -0.235 + k * 0.157
        high = 0.72 - abs(k - 1.3) * 0.022
        ball((x, -0.17, high), 0.098, steel, (0.86, 1.1, 1.0))
        block((x, -0.22, high - 0.17), (0.135, 0.14, 0.24), steel)
        star((x, high + 0.015), 0.055, "ffcf52", y=-0.30, thick=0.05, points=4, inner=0.7)
    rod((-0.32, -0.26, 0.38), (0.12, -0.34, 0.40), 0.085, steel, 0.080, 10)
    ball((0.12, -0.34, 0.40), 0.082, steel)


def storm():
    """Four blades going round so fast that they leave rings."""
    for k in range(4):
        a = math.tau * k / 4 + 0.35
        sweep((0, MID), 0.47, 0.13, math.degrees(a) + 8, math.degrees(a) + 82, "d8f8ff", 0.10)
        at = (math.cos(a) * 0.10, MID + math.sin(a) * 0.10)
        sword(a - math.pi / 2, at, 0.62, -0.08, "ffffff", "8fc3de", None)
    wheel((0, -0.10, MID), 0.13, 0.16, "1f7fa8", sides=12)
    wheel((0, -0.20, MID), 0.07, 0.08, "ffffff", sides=12)


def titan():
    """A hammer far too big for anyone, landing."""
    way = math.radians(-32)

    def p(x, z):
        return turned([(x, z)], way, (0.02, 0.60))[0]
    a, b = p(0, -0.10), p(0, 0.62)
    rod((a[0], 0.02, a[1] - 0.0), (b[0], 0.02, b[1] - 0.16), 0.055, "e0a35c", 0.05, 10)
    head = [(-.34, -.36), (-.26, -.42), (.26, -.42), (.34, -.36), (.34, -.06), (.26, 0), (-.26, 0),
            (-.34, -.06)]
    slab(turned(head, way, (0.02, 0.74)), "efe6ff", 0.40, 0.0)
    for side in (-1, 1):
        edge = [(side * .34, -.40), (side * .42, -.34), (side * .42, -.08), (side * .34, -.02)]
        slab(turned(edge if side > 0 else edge[::-1], way, (0.02, 0.74)), "c7a3f7", 0.44, 0.0)
    slab(turned([(-.07, -.42), (.07, -.42), (.07, 0), (-.07, 0)], way, (0.02, 0.74)), GOLD, 0.44, 0.0)
    for angle, long in ((200, .26), (225, .34), (252, .30), (280, .24), (172, .18)):
        d = Vector((math.cos(math.radians(angle)), 0, math.sin(math.radians(angle))))
        o = Vector((-0.10, -0.26, 0.28))
        rod(o + d * 0.10, o + d * long, 0.045, "ffe07a", 0.0, 6)


def warcry():
    """A horn, blown."""
    path = []
    for k in range(9):
        a = math.radians(185 + k * 18)
        path.append(Vector((-0.08 + math.cos(a) * 0.36, 0.0, 0.50 + math.sin(a) * 0.36)))
    for k, (a, b) in enumerate(zip(path, path[1:])):
        rod(a, b, 0.050 + k * 0.019, "fff0d2" if k % 2 else "f3dcb0", 0.050 + (k + 1) * 0.019, 12)
    # It is blown upwards, and a little towards us.
    tip, last = path[-1], path[-2]
    way = (tip - last).normalized()
    rod(tip - way * 0.02, tip + way * 0.09, 0.215, "b45f16", 0.25, 14)
    ball(tip + way * 0.07, 0.19, "5a2c10", (1, 1, 1))
    rod(path[0] - (path[1] - path[0]) * 0.7, path[0], 0.075, "b45f16", 0.055, 10)
    rod(path[3], path[3] + (path[4] - path[3]) * 0.35, 0.125, "e0523c", 0.130, 12)
    middle = math.atan2(way.z, way.x)
    for reach in (0.30, 0.42):
        for p in ring((tip.x - way.x * 0.06, tip.z - way.z * 0.06), reach, 0.032, "ffffff",
                      middle - 0.62, middle + 0.62, 10, -0.10):
            ball((p.x, -0.104, p.z), 0.032, "ffffff")


def breath():
    """Two lungs, full."""
    dark, light = "2f7d2a", "c9f7a0"
    for s in (-1, 1):
        ball((s * 0.245, 0, 0.42), 0.235, light, (0.86, 0.8, 1.42))
        ball((s * 0.285, 0, 0.25), 0.205, "a6e878", (0.95, 0.8, 0.9))
        rod((0, -0.16, 0.66), (s * 0.18, -0.20, 0.48), 0.050, dark, 0.040)
        rod((s * 0.18, -0.20, 0.48), (s * 0.31, -0.20, 0.36), 0.036, dark, 0.018)
        rod((s * 0.18, -0.20, 0.48), (s * 0.19, -0.20, 0.28), 0.036, dark, 0.018)
    rod((0, -0.16, 0.64), (0, -0.10, 0.98), 0.070, WHITE, 0.078, 10)
    for k in range(3):
        rod((0, -0.145 + k * 0.016, 0.71 + k * 0.10), (0, -0.142 + k * 0.016, 0.745 + k * 0.10), 0.088,
            dark, 0.088, 10)


def quickstep():
    """A boot with a wing on it, and the air it leaves behind."""
    icons.boot("ffcf52", "7a4a1a", (0.10, 0.02), 0.94)
    for k, (long, high) in enumerate(((0.50, 0.80), (0.44, 0.67), (0.34, 0.55))):
        shape = [(0.02, high - 0.02), (-long * 0.55, high + 0.11), (-long, high + 0.12),
                 (-long * 0.72, high - 0.01), (0.02, high - 0.13)]
        slab([(x + 0.02, z) for x, z in shape], ("ffffff", "e2fbf8", "c4efea")[k], 0.07, -0.22 + k * 0.05)
    for z, x, long in ((0.36, -0.22, 0.22), (0.24, -0.28, 0.20), (0.12, -0.32, 0.15)):
        rod((x - long, -0.05, z), (x, -0.05, z), 0.0, "ffffff", 0.032, 6)


def fortune():
    """A purse that could not hold any more."""
    ball((0.0, 0.06, 0.40), 0.34, "a5552a", (1.05, 0.85, 0.94))
    rod((0.0, 0.06, 0.66), (0.0, 0.06, 0.76), 0.17, "a5552a", 0.25, 12)
    rod((0.0, 0.06, 0.645), (0.0, 0.06, 0.685), 0.185, "f4f1ea", 0.185, 12)
    for x, z, y, size in ((0.05, 0.86, 0.04, 0.190), (-0.16, 0.80, -0.02, 0.115),
                          (0.34, 0.62, -0.20, 0.105),
                          (-0.26, 0.13, -0.30, 0.150), (0.00, 0.10, -0.34, 0.125),
                          (0.33, 0.14, -0.30, 0.140)):
        wheel((x, y, z), size, 0.07, "e09a20", 0.45, 14)
        wheel((x, y - 0.035, z), size * 0.80, 0.04, "ffe07a", 0.45, 14)
    star((0.0, 0.38), 0.20, "ffe07a", y=-0.27, thick=0.10)


def rewind():
    """A watch, and time going the wrong way round it."""
    blue = "ffffff"
    points = ring((0, MID), 0.42, 0.058, blue, math.radians(120), math.radians(-165), 24, 0.04)
    for p in points:
        ball((p.x, 0.036, p.z), 0.057, blue)
    end = points[0]
    slab([(end.x + 0.04, end.z + 0.18), (end.x - 0.25, end.z - 0.08), (end.x + 0.07, end.z - 0.19)], blue,
         0.10, -0.02)
    wheel((0, 0, MID), 0.28, 0.14, "ffcf52", 0.45, 18)
    wheel((0, -0.07, MID), 0.225, 0.06, "fffaf0", sides=18)
    for k in range(4):
        a = math.tau * k / 4
        ball((math.cos(a) * 0.175, -0.10, MID + math.sin(a) * 0.175), 0.020, "41336e")
    rod((0, -0.12, MID), (0, -0.12, MID + 0.155), 0.024, "41336e")
    rod((0, -0.12, MID), (-0.105, -0.12, MID + 0.02), 0.024, "e0523c")
    ball((0, -0.12, MID), 0.032, "41336e")


def autopilot():
    """A tin head that never gets bored."""
    tin, shade = "e6ebf5", "aab4cb"
    block((0, 0, 0.46), (0.66, 0.44, 0.50), tin)
    rod((-0.33, 0, 0.71), (0.33, 0, 0.71), 0.10, tin, sides=8)
    rod((-0.33, 0, 0.21), (0.33, 0, 0.21), 0.08, shade, sides=8)
    block((0, -0.21, 0.52), (0.54, 0.06, 0.26), "2a1b4a")
    for s in (-1, 1):
        icons.lit(ball((s * 0.135, -0.25, 0.52), 0.075, "62f0d0", (1, 0.5, 1.15)), "62f0d0", 1.1)
        wheel_side(s, shade)
    for k in range(4):
        block((-0.135 + k * 0.09, -0.235, 0.29), (0.045, 0.03, 0.075), "6f7a95")
    rod((0, 0, 0.78), (0, 0, 0.92), 0.028, shade)
    icons.lit(ball((0, 0, 0.94), 0.070, "ff6a5a"), "ff6a5a", 0.9)


def wheel_side(s, colour):
    rod((s * 0.32, 0, 0.48), (s * 0.43, 0, 0.48), 0.13, colour, 0.11, 10)


SKILLS = (flurry, heavy, storm, titan, warcry, breath, quickstep, fortune, rewind, autopilot)


NEARER = {"heavy": 0.90, "titan": 0.95, "storm": 1.02, "warcry": 1.10, "flurry": 0.98}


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
    bpy.context.scene.cycles.samples = 48
    bpy.context.scene.view_settings.view_transform = "Standard"
    bpy.context.scene.camera.location.z -= 0.06
    for index, job in enumerate(SKILLS):
        if only and job.__name__ not in only:
            continue
        job()
        # The small ones come a little closer.
        bpy.context.scene.camera.data.ortho_scale = 1.12 * NEARER.get(job.__name__, 1.0)
        bpy.context.scene.render.filepath = os.path.join(outdir, "skill_%02d.png" % index)
        bpy.ops.render.render(write_still=True)
        base._delete(list(PARTS))
        PARTS.clear()
    print("RENDERED %d skills: %s" % (len(SKILLS), " ".join(i.__name__ for i in SKILLS)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
