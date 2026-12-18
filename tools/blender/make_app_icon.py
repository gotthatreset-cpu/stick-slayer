"""The app icon: the hero himself, sword up, and a slime that is about to regret it.

    blender --background --python tools/blender/make_app_icon.py -- <out.png> [size]
    python tools/pack_app_icon.py <out.png>

Made to be read at 60 px on a home screen: one big face, one big blade, one
small round victim. He is put together from the very pieces the game uses
(make_gear.py). The sky is pack_app_icon.py's.
"""

import math
import os
import sys

import bpy  # type: ignore  # provided by Blender, not pip
from mathutils import Matrix, Vector  # type: ignore

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_gear as him  # noqa: E402
import make_scatter as base  # noqa: E402
from gear_shapes import FOREARM, NECK, SHOULDER, TORSO, UPPER_ARM, ball, gather, rod  # noqa: E402

WIDE = 1.56
# What the game would dye his tunic, and the scarf and hems on it.
him.PALE, him.DIM = "a56bff", "7440d8"


def along(a, b):
    """Puts a limb, modelled hanging from the origin, between two places."""
    a, b = Vector(a), Vector(b)
    up = (a - b).normalized()
    ahead = (Vector((1, 0, 0)) - up * up.x).normalized()
    turn = Matrix((ahead, up.cross(ahead), up)).transposed().to_4x4()
    return Matrix.Translation(a) @ turn


def limb(shoulder, elbow, hand, left=False):
    over = Matrix.Scale(-1, 4, (0, 1, 0)) if left else Matrix.Identity(4)
    gather(him.body_upper_arm, along(shoulder, elbow) @ over)
    gather(him.body_forearm, along(elbow, hand) @ over)
    gather(him.body_hand, Matrix.Translation(hand) @ along(elbow, hand).to_3x3().to_4x4() @ over)


def reach(a, way, long):
    return Vector(a) + Vector(way).normalized() * long


def hero():
    turn = Matrix.Rotation(math.radians(-10), 4, "Z")
    gather(him.body_chest, turn)
    nod = Matrix.Translation((0.03, 0.0, TORSO + NECK + 0.03)) @ Matrix.Rotation(math.radians(8), 4, "Z") \
        @ Matrix.Rotation(math.radians(7), 4, "Y") @ Matrix.Rotation(math.radians(5), 4, "X")
    gather(him.body_head, nod @ Matrix.Scale(1.34, 4))
    # His right arm up, with the sword; his left fist in front of him.
    right, left = turn @ Vector((0, -SHOULDER, TORSO)), turn @ Vector((0, SHOULDER, TORSO))
    elbow = reach(right, (0.35, -1.0, -0.10), UPPER_ARM)
    hand = reach(elbow, (0.55, -0.10, 1.0), FOREARM)
    limb(right, elbow, hand)
    blade = Matrix.Translation(hand) @ Matrix.Rotation(math.radians(-13), 4, "X") \
        @ Matrix.Rotation(math.radians(20), 4, "Y") @ Matrix.Rotation(math.radians(78), 4, "Z")
    gather(him.iron_sword, blade @ Matrix.Scale(0.86, 4))
    elbow = reach(left, (0.10, 0.75, -0.80), UPPER_ARM)
    limb(left, elbow, reach(elbow, (1.0, -0.35, 0.25), FOREARM), left=True)


def slime():
    """In the corner, looking up at what is coming."""
    at = Vector((0.62, 0.50, 0.10))
    ball(at, 0.33, "62d24c", (1.0, 1.12, 0.86), detail=2)
    ball(at + Vector((0.10, -0.12, 0.25)), 0.085, "c4f7ae", (0.6, 1.0, 0.5), detail=1)
    rod(at + Vector((0, 0.02, 0.28)), at + Vector((0.02, 0.05, 0.44)), 0.026, "3f9a38", 0.018, 5)
    for s in (-1, 1):
        ball(at + Vector((0.01, 0.05 + s * 0.085, 0.47)), 0.075, "7be05c", (0.5, 1.25, 0.55), detail=1)
        ball(at + Vector((0.31, s * 0.125 - 0.04, 0.09)), 0.085, "fffaf0", (0.55, 1, 1.1), detail=2)
        ball(at + Vector((0.355, s * 0.120 - 0.065, 0.125)), 0.045, "241838", (0.5, 1, 1.1), detail=2)
    ball(at + Vector((0.35, -0.04, -0.06)), 0.045, "2c6b2a", (0.4, 1.0, 1.2), detail=1)


def light(name, energy, colour, way, size):
    data = bpy.data.lights.new(name, type="SUN")
    data.energy, data.color, data.angle = energy, colour, size
    obj = bpy.data.objects.new(name, data)
    obj.rotation_mode = "QUATERNION"
    obj.rotation_quaternion = (-Vector(way)).to_track_quat("-Z", "Y")
    bpy.context.collection.objects.link(obj)


def main() -> int:
    args = sys.argv[sys.argv.index("--") + 1:]
    out, size = os.path.abspath(args[0]), int(args[1]) if len(args) > 1 else 1024
    base.clear_scene()
    hero()
    slime()
    # He faces +x, so that is where we stand; his right is on our left.
    light("key", 3.6, (1.0, 0.94, 0.84), (0.85, -0.75, 0.95), 0.05)
    light("fill", 1.0, (0.70, 0.64, 1.0), (0.8, 1.0, 0.1), 0.6)
    light("rim", 3.4, (1.0, 0.78, 0.55), (-0.8, 0.9, 0.7), 0.05)
    world = bpy.data.worlds.new("dusk")
    world.use_nodes = True
    back = world.node_tree.nodes["Background"]
    back.inputs[0].default_value = (0.60, 0.52, 0.72, 1.0)
    back.inputs[1].default_value = 0.55
    bpy.context.scene.world = world
    data = bpy.data.cameras.new("cam")
    data.type, data.ortho_scale = "ORTHO", WIDE
    camera = bpy.data.objects.new("cam", data)
    middle, way = Vector((0.0, -0.01, 0.735)), Vector((1.0, -0.10, 0.10)).normalized()
    camera.location = middle + way * 8.0
    camera.rotation_mode = "QUATERNION"
    camera.rotation_quaternion = (-way).to_track_quat("-Z", "Y")
    bpy.context.collection.objects.link(camera)
    scene = bpy.context.scene
    scene.camera = camera
    base.configure_render(os.path.dirname(out), (size, size))
    scene.cycles.samples = 96
    scene.view_settings.view_transform = "Standard"
    scene.render.filepath = out
    bpy.ops.render.render(write_still=True)
    print("RENDERED", out)
    return 0


if __name__ == "__main__":
    sys.exit(main())
