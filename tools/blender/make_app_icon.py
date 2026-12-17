"""The app icon: him, mid-swing, and a slime that is about to regret it.

    blender --background --python tools/blender/make_app_icon.py -- <out.png> [size]
    python tools/pack_app_icon.py <out.png>

Made to be read at 60 px on a home screen: two shapes, big and bold, nothing
thin. He is far thicker than in the game; the sword is wider than his arm. The
sky is pack_app_icon.py's.
"""

import math
import os
import random
import sys

import bpy  # type: ignore  # provided by Blender, not pip
from mathutils import Vector  # type: ignore

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_boulder as boulder  # noqa: E402

WIDE = 3.9


def linear(colour):
    return [(int(colour[i:i + 2], 16) / 255.0) ** 2.2 for i in (0, 2, 4)] + [1.0]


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


def flat(obj):
    for face in obj.data.polygons:
        face.use_smooth = False
    return obj


def rod(a, b, r, material, end=None, sides=8):
    a, b = Vector(a), Vector(b)
    bpy.ops.mesh.primitive_cone_add(vertices=sides, radius1=r, radius2=r if end is None else end,
                                    depth=(b - a).length, location=(a + b) / 2)
    obj = bpy.context.active_object
    obj.rotation_euler = (b - a).to_track_quat("Z", "Y").to_euler()
    obj.data.materials.append(material)
    return flat(obj)


def ball(at, r, material, squash=(1, 1, 1), detail=2):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=detail, radius=r, location=at)
    obj = bpy.context.active_object
    obj.scale = squash
    obj.data.materials.append(material)
    return flat(obj)


def ground(rng):
    """A piece of island: grass on top, rock under, breaking off at the right."""
    grass = [flat_colour("g%d" % k, c) for k, c in enumerate(("6fa23a", "83b646", "5f8f32"))]
    rock = [flat_colour("r%d" % k, c) for k, c in enumerate(("a98f72", "8f7660", "7a6352"))]
    verts, faces, mats = [], [], []
    n = 16
    for k in range(n + 1):
        x = -2.6 + 5.4 * k / n
        verts += [(x, -1.0 + rng.uniform(-0.06, 0.06), rng.uniform(-0.04, 0.04)),
                  (x, 1.5, 0.0)]
    for k in range(n):
        a = k * 2
        faces += [(a, a + 2, a + 3, a + 1)]
        mats.append(rng.randrange(3))
    base = len(verts)
    for k in range(n + 1):
        x = -2.6 + 5.4 * k / n
        for depth, inset in ((0.22, 0.03), (0.9, 0.25), (1.8, 0.6)):
            verts.append((x * (1 - inset * 0.1), -1.0 + inset, -depth + rng.uniform(-0.08, 0.08)))
    for k in range(n):
        top0, top1 = k * 2, k * 2 + 2
        row0, row1 = base + k * 3, base + (k + 1) * 3
        faces.append((top0, top1, row1, row0))
        mats.append(3 + 0)
        for r in range(2):
            faces.append((row0 + r, row1 + r, row1 + r + 1, row0 + r + 1))
            mats.append(3 + r + (1 if rng.random() < 0.3 else 0) % 3)
    mesh = bpy.data.meshes.new("ground")
    mesh.from_pydata(verts, [], faces)
    mesh.update()
    for m in grass + rock:
        mesh.materials.append(m)
    for face, m in zip(mesh.polygons, mats):
        face.material_index = min(m, 5)
    obj = bpy.data.objects.new("ground", mesh)
    bpy.context.collection.objects.link(obj)
    flat(obj)
    stone = [flat_colour("s%d" % k, c) for k, c in enumerate(("d9d0bc", "c9bfa8", "e4dccb"))]
    for k in range(9):
        x = -2.2 + k * 0.52 + rng.uniform(-0.08, 0.08)
        bpy.ops.mesh.primitive_cylinder_add(vertices=6, radius=0.22, depth=0.06,
                                            location=(x, rng.uniform(-0.2, 0.4), 0.03))
        slab = bpy.context.active_object
        slab.scale = (1.15, 0.8, 1)
        slab.rotation_euler = (0, 0, rng.uniform(0, 1))
        slab.data.materials.append(rng.choice(stone))
        flat(slab)


def hero():
    """Thick limbs, a round head, both hands on the sword, swinging down."""
    him = flat_colour("him", "9a4dff", 0.5)
    hip, chest, head = Vector((-0.55, 0, 0.95)), Vector((-0.38, 0, 1.62)), Vector((-0.28, 0, 2.02))
    r = 0.13
    rod(hip, chest, r * 1.15, him)
    ball(head, 0.27, him, detail=3)
    for joint in (hip, chest):
        ball(joint, r * 1.15, him)
    # Legs: a lunge, the front one bent.
    for knee, foot in (((-0.18, 0.05, 0.55), (0.08, 0.05, 0.12)), ((-0.85, -0.05, 0.50), (-1.12, -0.05, 0.12))):
        rod(hip, knee, r, him)
        ball(Vector(knee), r, him)
        rod(knee, foot, r, him)
        ball(Vector(foot) + Vector((0.07, 0, -0.02)), r * 1.2, him, (1.5, 1, 0.8))
    hands = Vector((0.12, -0.12, 1.80))
    for elbow in ((-0.10, -0.08, 1.38), (-0.05, 0.10, 1.48)):
        rod(chest, elbow, r * 0.9, him)
        ball(Vector(elbow), r * 0.9, him)
        rod(elbow, hands, r * 0.9, him)
    ball(hands, r * 1.25, him)
    # The sword, on its way down to the slime.
    steel, guard, grip = flat_colour("steel", "eef3fa", 0.25), flat_colour("guard", "f2b93a", 0.4), \
        flat_colour("grip", "5a2e8a", 0.6)
    way = Vector((0.95, 0, 0.30)).normalized()
    side = Vector((-way.z, 0, way.x))
    base = hands + way * 0.16
    rod(hands - way * 0.20, base, 0.075, grip, sides=6)
    rod(base - side * 0.30, base + side * 0.30, 0.075, guard, sides=6)
    tip = base + way * 1.85
    blade = [base - side * 0.13, base + side * 0.13, tip - way * 0.30 + side * 0.13, tip,
             tip - way * 0.30 - side * 0.13]
    verts = [(p.x, -0.15, p.z) for p in blade] + [(p.x, 0.05, p.z) for p in blade]
    verts += [((base + tip) / 2).to_tuple()]
    mesh = bpy.data.meshes.new("blade")
    mesh.from_pydata(verts, [], [(0, 1, 2, 3, 4), (9, 8, 7, 6, 5)] + [(k, (k + 1) % 5, 5 + (k + 1) % 5, 5 + k)
                                                                     for k in range(5)])
    mesh.update()
    mesh.materials.append(steel)
    obj = bpy.data.objects.new("blade", mesh)
    bpy.context.collection.objects.link(obj)
    flat(obj)
    # A streak of the swing behind it.
    swish = flat_colour("swish", "ffe9ff", 1.0, 1.2)
    pts = []
    for k in range(9):
        a = math.radians(62 - k * 8)
        for rr in (1.62 + k * 0.012, 1.98 - k * 0.025):
            pts.append((hands.x - 0.1 + math.cos(a) * rr, 0.2, hands.z - 0.55 + math.sin(a) * rr))
    mesh = bpy.data.meshes.new("swish")
    mesh.from_pydata(pts, [], [(k * 2, k * 2 + 2, k * 2 + 3, k * 2 + 1) for k in range(8)])
    mesh.update()
    mesh.materials.append(swish)
    obj = bpy.data.objects.new("swish", mesh)
    bpy.context.collection.objects.link(obj)


def slime():
    """A big green one, a little squashed, looking up at what is coming."""
    body = flat_colour("slime", "5fd04a", 0.35)
    dark = flat_colour("slime dark", "3e9a34", 0.4)
    ball((1.55, 0.2, 0.52), 0.78, body, (1.15, 1.0, 0.78), 2)
    ball((1.35, 0.0, 1.02), 0.24, flat_colour("shine", "b8f5a0", 0.2), (1.0, 0.6, 0.55), 1)
    eye, pupil = flat_colour("eye", "ffffff", 0.3), flat_colour("pupil", "1f1430", 0.3)
    for x in (1.12, 1.52):
        ball((x, -0.55, 0.70), 0.15, eye, (1, 0.6, 1.15), 2)
        ball((x - 0.05, -0.64, 0.75), 0.075, pupil, (1, 0.6, 1), 1)
    rod((1.15, -0.62, 0.40), (1.45, -0.62, 0.42), 0.035, dark, sides=6)
    for x, h in ((0.85, 0.05), (2.25, 0.05)):
        ball((x, 0.1, h), 0.16, dark, (1.4, 1, 0.6), 1)


def main() -> int:
    args = sys.argv[sys.argv.index("--") + 1:]
    out, size = args[0], int(args[1]) if len(args) > 1 else 1024
    boulder.clear_scene()
    rng = random.Random(11)
    ground(rng)
    hero()
    slime()
    light("key", "SUN", 4.0, (1.0, 0.94, 0.84), (-0.75, -0.9, 0.95), 0.05)
    light("fill", "SUN", 0.9, (0.66, 0.62, 1.0), (0.7, -1.0, 0.1), 0.6)
    light("rim", "SUN", 3.0, (1.0, 0.75, 0.5), (0.75, 0.75, 0.62), 0.05)
    world = bpy.data.worlds.new("dusk")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.52, 0.46, 0.66, 1.0)
    world.node_tree.nodes["Background"].inputs[1].default_value = 0.45
    bpy.context.scene.world = world
    data = bpy.data.cameras.new("cam")
    data.type, data.ortho_scale = "ORTHO", WIDE
    camera = bpy.data.objects.new("cam", data)
    lift = math.radians(-16.0)
    camera.location = (0.42, -9.0 * math.cos(lift), 1.12 - 9.0 * math.sin(lift))
    camera.rotation_euler = (math.radians(90.0) + lift, 0.0, 0.0)
    bpy.context.collection.objects.link(camera)
    scene = bpy.context.scene
    scene.camera = camera
    boulder.configure_render(os.path.dirname(os.path.abspath(out)))
    scene.cycles.samples = 96
    scene.render.resolution_x = scene.render.resolution_y = size
    scene.view_settings.view_transform = "Standard"
    scene.render.filepath = os.path.abspath(out)
    bpy.ops.render.render(write_still=True)
    print("RENDERED", out)
    return 0


if __name__ == "__main__":
    sys.exit(main())
