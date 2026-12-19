"""The name of the game, for the title screen: STICK over SLAYER, cut into
faceted blocks, with his sword run through the big word.

    blender --background --python tools/blender/make_logo.py -- <raw.png> [width]
    python tools/pack_logo.py <raw.png> assets/sprites/logo.png 1200

The letters are drawn here rather than taken from a font. Each is cut into faces
that all lean their own way, like everything else in the game.
"""

import math
import os
import random
import sys

import bpy  # type: ignore  # provided by Blender, not pip
from mathutils import Vector  # type: ignore
from mathutils.geometry import delaunay_2d_cdt  # type: ignore

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_boulder as boulder  # noqa: E402


def linear(colour):
    rgb = [int(colour[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in rgb) + (1.0,)


def flat_colour(name, colour, rough=0.8, glow=0.0):
    made = bpy.data.materials.new(name)
    made.use_nodes = True
    node = made.node_tree.nodes["Principled BSDF"]
    node.inputs["Base Color"].default_value = linear(colour)
    node.inputs["Roughness"].default_value = rough
    if glow:
        node.inputs["Emission Color"].default_value = linear(colour)
        node.inputs["Emission Strength"].default_value = glow
    return made


def light(name, kind, energy, colour, way, size):
    data = bpy.data.lights.new(name, type=kind)
    data.energy, data.color = energy, colour
    if kind == "SUN":
        data.angle = size
    obj = bpy.data.objects.new(name, data)
    obj.rotation_mode = "QUATERNION"
    obj.rotation_quaternion = (-Vector(way)).to_track_quat("-Z", "Y")
    bpy.context.collection.objects.link(obj)


# Each letter: how wide it is, its outline, and the holes in it. One unit tall.
LETTERS = {
    "P": (0.90, [(0, 0), (.34, 0), (.34, .32), (.76, .32), (.90, .46), (.90, .86), (.76, 1), (0, 1)],
          [[(.34, .54), (.34, .78), (.53, .78), (.57, .74), (.57, .58), (.53, .54)]]),
    "U": (0.90, [(0, .16), (.16, 0), (.74, 0), (.90, .16), (.90, 1), (.57, 1), (.57, .28), (.33, .28),
                 (.33, 1), (0, 1)], []),
    "S": (0.88, [(0, 0), (.74, 0), (.88, .14), (.88, .46), (.74, .61), (.34, .61), (.34, .74), (.86, .74),
                 (.86, 1), (.14, 1), (0, .86), (0, .52), (.14, .38), (.54, .38), (.54, .26), (0, .26)],
          []),
    "H": (0.90, [(0, 0), (.34, 0), (.34, .37), (.56, .37), (.56, 0), (.90, 0), (.90, 1), (.56, 1),
                 (.56, .63), (.34, .63), (.34, 1), (0, 1)], []),
    "T": (0.88, [(.27, 0), (.61, 0), (.61, .72), (.88, .72), (.88, 1), (0, 1), (0, .72), (.27, .72)], []),
    "E": (0.78, [(0, 0), (.78, 0), (.78, .26), (.34, .26), (.34, .38), (.68, .38), (.68, .62), (.34, .62),
                 (.34, .74), (.78, .74), (.78, 1), (0, 1)], []),
    "B": (0.92, [(0, 0), (.78, 0), (.92, .14), (.92, .42), (.82, .51), (.90, .60), (.90, .87), (.77, 1),
                 (0, 1)],
          [[(.34, .22), (.34, .40), (.53, .40), (.57, .36), (.57, .26), (.53, .22)],
           [(.34, .61), (.34, .78), (.52, .78), (.56, .74), (.56, .65), (.52, .61)]]),
    "L": (0.76, [(0, 0), (.76, 0), (.76, .28), (.34, .28), (.34, 1), (0, 1)], []),
    "D": (0.92, [(0, 0), (.72, 0), (.92, .20), (.92, .80), (.72, 1), (0, 1)],
          [[(.34, .26), (.34, .74), (.49, .74), (.57, .66), (.57, .34), (.49, .26)]]),
    "I": (0.36, [(0, 0), (.36, 0), (.36, 1), (0, 1)], []),
    "C": (0.86, [(.16, 0), (.86, 0), (.86, .27), (.36, .27), (.36, .73), (.86, .73), (.86, 1), (.16, 1),
                 (0, .84), (0, .16)], []),
    "K": (0.94, [(0, 0), (.34, 0), (.34, .30), (.42, .38), (.60, 0), (.96, 0), (.64, .56), (.92, 1), (.56, 1),
                 (.34, .64), (.34, 1), (0, 1)], []),
    "A": (0.98, [(0, 0), (.33, 0), (.38, .18), (.60, .18), (.65, 0), (.98, 0), (.66, 1), (.32, 1)],
          [[(.44, .40), (.54, .40), (.49, .64)]]),
    "Y": (0.94, [(.30, 0), (.64, 0), (.64, .40), (.94, 1), (.58, 1), (.47, .70), (.36, 1), (0, 1), (.30, .40)], []),
    "R": (0.94, [(0, 0), (.34, 0), (.34, .33), (.42, .33), (.56, 0), (.94, 0), (.78, .36), (.90, .48),
                 (.90, .86), (.76, 1), (0, 1)],
          [[(.34, .56), (.34, .78), (.53, .78), (.57, .74), (.57, .60), (.53, .56)]]),
}
FINE = 0.135      # how big the faces of the stone are
BEVEL = 0.075     # how far in from the edge it stops rising
DEEP = 0.34       # how thick a letter is


def gap_to(point, loops):
    """How far it is from a point to the nearest edge of the letter."""
    best = 9.0
    for loop in loops:
        for a, b in zip(loop, loop[1:] + loop[:1]):
            along = b - a
            t = max(0.0, min(1.0, (point - a).dot(along) / along.length_squared))
            best = min(best, (point - a - along * t).length)
    return best


def is_in(point, loops):
    crossed = False
    for loop in loops:
        for a, b in zip(loop, loop[1:] + loop[:1]):
            if (a.y > point.y) != (b.y > point.y) \
                    and point.x < a.x + (b.x - a.x) * (point.y - a.y) / (b.y - a.y):
                crossed = not crossed
    return crossed


def letter(char, at, size, tones, side, rng):
    """One letter standing at `at`, and how wide it came out."""
    width, outer, holes = LETTERS[char]
    loops = [[Vector(p) for p in loop] for loop in [outer] + holes]
    points, edges, rim = [], [], []
    for loop in loops:
        first = len(points)
        for a, b in zip(loop, loop[1:] + loop[:1]):
            cuts = max(1, round((b - a).length / (FINE * 1.5)))
            points += [a.lerp(b, k / cuts) for k in range(cuts)]
        last = len(points)
        rim += [(k, k + 1 if k + 1 < last else first) for k in range(first, last)]
    edges = list(rim)
    around = len(points)
    # Nothing between the edge and the top of the bevel, so that the bevel is
    # one clean cut; inside that, points scattered about evenly.
    for _try in range(1600):
        p = Vector((rng.uniform(0, width), rng.uniform(0, 1)))
        if is_in(p, loops) and gap_to(p, loops) > BEVEL * 0.9 \
                and all((p - q).length > FINE * 0.75 for q in points[around:]):
            points.append(p)
    places, _edges, faces, _a, _b, _c = delaunay_2d_cdt(points, edges, [], 0, 1e-5)
    faces = [f for f in faces if is_in(sum((places[k] for k in f), Vector((0, 0))) / 3, loops)]

    verts = []
    for p in places:
        gap = gap_to(p, loops)
        rise = min(gap / BEVEL, 1.0) * 0.085
        verts.append(Vector((p.x, -rise + (rng.uniform(-1, 1) * 0.020 if gap > 1e-4 else 0.0), p.y)))
    count = len(verts)
    verts += [Vector((p.x, DEEP, p.y)) for p in places]
    solid = [tuple(f) for f in faces]
    walls = [(a, b, count + b, count + a) for a, b in rim]
    mesh = bpy.data.meshes.new(char)
    mesh.from_pydata([v * size for v in verts], [], solid + walls)
    mesh.update()
    for tone in tones:
        mesh.materials.append(tone)
    mesh.materials.append(side)
    for k, face in enumerate(mesh.polygons):
        face.material_index = rng.randrange(len(tones)) if k < len(solid) else len(tones)
    obj = bpy.data.objects.new(char, mesh)
    obj.location = (at[0], 0.0, at[1])
    bpy.context.collection.objects.link(obj)
    return width * size


def turf(left, right, top, rng):
    """The grass the word stands on, ragged along the bottom like the hill's."""
    steps = 26
    verts, faces = [], []
    for k in range(steps + 1):
        x = left + (right - left) * k / steps + (rng.uniform(-0.05, 0.05) if 0 < k < steps else 0.0)
        low = 0.05 if k in (0, steps) else rng.uniform(0.13, 0.30)
        verts += [(x, -0.20, top), (x, -0.20 + rng.uniform(-0.05, 0.05), top - low), (x, 0.5, top)]
    for k in range(steps):
        a, b = k * 3, k * 3 + 3
        faces += [(a, a + 1, b + 1), (a, b + 1, b), (a, b, b + 2, a + 2)]
    mesh = bpy.data.meshes.new("turf")
    mesh.from_pydata(verts, [], faces)
    mesh.update()
    for tone in shades("turf", "4a4a38", (0.80, 1.0, 1.18)):
        mesh.materials.append(tone)
    for face in mesh.polygons:
        face.material_index = rng.randrange(3)
    obj = bpy.data.objects.new("turf", mesh)
    bpy.context.collection.objects.link(obj)


def shades(name, colour, spread):
    made = []
    for shade in spread:
        tone = flat_colour(name, colour, 0.9)
        base = tone.node_tree.nodes["Principled BSDF"].inputs["Base Color"]
        base.default_value = [min(c * shade, 1.0) for c in base.default_value[:3]] + [1.0]
        made.append(tone)
    return made


def wide(word, size, gap):
    total = 0.0
    for char in word:
        total += 0.42 if char == " " else 0.98 if char == "O" else LETTERS[char][0]
    return total * size + gap * (len(word) - 1)


def word(text, middle, low, size, gap, tones, side, rng):
    x = middle - wide(text, size, gap) / 2
    for char in text:
        if char == " ":
            x += 0.42 * size + gap
        elif char == "O":
            # The rock itself, a little bigger than the letters round it.
            rock = boulder.build_rock()
            r = 0.535 * size
            rock.scale = (r, r, r)
            rock.location = (x + 0.49 * size, 0.10, low + 0.50 * size)
            rock.rotation_euler = (0.0, 0.5, 0.0)
            tree = rock.data.materials[0].node_tree
            stone = tree.nodes["Principled BSDF"].inputs["Base Color"]
            tint = tree.nodes.new("ShaderNodeMixRGB")
            tint.blend_type, tint.inputs["Fac"].default_value = "MULTIPLY", 1.0
            tint.inputs["Color2"].default_value = (0.50, 0.45, 0.48, 1.0)
            tree.links.new(stone.links[0].from_socket, tint.inputs["Color1"])
            tree.links.new(tint.outputs["Color"], stone)
            x += 0.98 * size + gap
        else:
            x += letter(char, (x, low), size, tones, side, rng) + gap


def sword(base, tip, wide, rng):
    """His sword: a long faceted blade with a groove, a gold guard, a grip."""
    base, tip = Vector((base[0], 0.0, base[1])), Vector((tip[0], 0.0, tip[1]))
    along = (tip - base).normalized()
    side = Vector((-along.z, 0, along.x))
    steel = shades("steel", "a8acb4", (0.80, 1.0, 1.10))
    edge = flat_colour("edge", "e0d8c8", 0.3)
    guard = shades("guard", "8a6a34", (0.9, 1.0, 1.1))
    grip = flat_colour("grip", "3c1a1c", 0.7)
    long = (tip - base).length
    verts, faces, paint = [], [], []
    point = base + along * (long - wide * 1.8)
    # Cross-section: an edge either side, a ridge down the middle in front.
    ring = [(-wide, 0.0), (-wide * 0.35, -0.10), (0.0, -0.13), (wide * 0.35, -0.10), (wide, 0.0),
            (0.0, 0.10)]
    for at in (base, point):
        for x, y in ring:
            p = at + side * x
            verts.append((p.x, y, p.z))
    verts.append((tip.x, 0.0, tip.z))
    n = len(ring)
    for k in range(n):
        m = (k + 1) % n
        faces.append((k, m, n + m, n + k))
        faces.append((n + k, n + m, 2 * n))
    mesh = bpy.data.meshes.new("blade")
    mesh.from_pydata(verts, [], faces)
    mesh.update()
    for tone in steel + [edge]:
        mesh.materials.append(tone)
    for k, face in enumerate(mesh.polygons):
        face.material_index = 3 if k % 2 == 1 and k // 2 in (0, 3) else (k // 2) % 3
    obj = bpy.data.objects.new("blade", mesh)
    bpy.context.collection.objects.link(obj)
    def box(centre, half_along, half_side, half_y, mats):
        c = Vector(centre)
        pts = []
        for a in (-1, 1):
            for b in (-1, 1):
                for y in (-1, 1):
                    p = c + along * a * half_along + side * b * half_side
                    pts.append((p.x, y * half_y, p.z))
        m = bpy.data.meshes.new("part")
        m.from_pydata(pts, [], [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)])
        m.update()
        for tone in mats:
            m.materials.append(tone)
        for k, face in enumerate(m.polygons):
            face.material_index = k % len(mats)
        o = bpy.data.objects.new("part", m)
        bpy.context.collection.objects.link(o)
    box(base - along * 0.05, 0.07, wide * 3.3, 0.16, guard)
    box(base - along * 0.42, 0.33, wide * 0.55, 0.11, [grip])
    for k in range(4):
        box(base - along * (0.16 + k * 0.18), 0.022, wide * 0.62, 0.12, [guard[2]])
    box(base - along * 0.84, 0.10, wide * 0.95, 0.15, guard)


def main() -> int:
    args = sys.argv[sys.argv.index("--") + 1:]
    out, width = args[0], int(args[1]) if len(args) > 1 else 1200
    boulder.clear_scene()
    rng = random.Random(4)
    word("STICK", 2.9, 1.30, 0.84, 0.10, shades("him", "cfc3a8", (0.88, 1.0, 1.12)),
         flat_colour("him side", "4c4236"), rng)
    word("SLAYER", 2.9, 0.0, 1.12, 0.09, shades("gold", "a01c20", (0.90, 1.0, 1.10)),
         flat_colour("gold side", "3c080c"), rng)
    half = wide("SLAYER", 1.12, 0.09) / 2
    # Through the big word from lower left to upper right, behind the letters.
    sword((2.9 - half - 0.55, 0.36), (2.9 + half + 0.75, 1.05), 0.21, rng)
    bpy.data.objects["blade"].location.y = 0.16

    light("key", "SUN", 3.6, (1.0, 0.86, 0.72), (-0.75, -0.9, 0.95), 0.05)
    light("fill", "SUN", 1.0, (1.0, 0.42, 0.34), (0.7, -1.0, 0.1), 0.6)
    world = bpy.data.worlds.new("dusk")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.60, 0.50, 0.66, 1.0)
    world.node_tree.nodes["Background"].inputs[1].default_value = 0.45
    bpy.context.scene.world = world

    data = bpy.data.cameras.new("cam")
    data.type, data.ortho_scale = "ORTHO", 8.2
    camera = bpy.data.objects.new("cam", data)
    # From a little below, so that the letters have undersides.
    lift = math.radians(14.0)
    camera.location = (2.9, -9.0 * math.cos(lift), 1.12 - 9.0 * math.sin(lift))
    camera.rotation_euler = (math.radians(90.0) + lift, 0.0, 0.0)
    # Rolled, so that the words go uphill.
    camera.rotation_euler.rotate_axis("Z", math.radians(-3.0))
    bpy.context.collection.objects.link(camera)
    scene = bpy.context.scene
    scene.camera = camera
    boulder.configure_render(os.path.dirname(os.path.abspath(out)))
    scene.cycles.samples = 64
    scene.render.resolution_x, scene.render.resolution_y = width, width * 8 // 15
    scene.view_settings.view_transform = "Standard"
    scene.render.filepath = os.path.abspath(out)
    bpy.ops.render.render(write_still=True)
    print("RENDERED", out)
    return 0


if __name__ == "__main__":
    sys.exit(main())
