"""Render the pieces the climber is put together from.

    blender --background --python tools/blender/make_climber.py -- <outdir>
    python tools/blender/pack_climber.py <outdir> assets/sprites/climber_parts.png

HE IS A PUPPET, NOT A FILM. Until 2.3 whole figures were rendered, sixteen to a
cycle, and the game played them. Sixteen pictures of a stride cannot keep a
foot still on the ground, changing from one cycle to another meant showing two
of him at once, and a tired push and a fresh one each needed pictures of their
own. Now the game poses him (climber_pose.gd) and lays these pieces along his
bones, so every one of those is a sum instead of a picture.

What is rendered is therefore only what light does to a round thing:

    tube   a limb, seen at each of ANGLES directions over half a turn. The game
           looks up the slice for the way a bone is pointing, so the lit side
           stays up and to the left whichever way he swings it.
    ball   a joint, a hand, a foot.
    head   the same, larger and with smaller facets.

All of it GREY, to be tinted with whatever he is wearing.

pose() and build_figure() at the bottom pose a whole one in here. Only the app
icon (make_app_icon.py) still wants that.

Cycles on the CPU, not EEVEE: this runs headless on machines with no GPU
context, and EEVEE needs one.
"""

import math
import os
import sys

import bpy  # type: ignore  # provided by Blender, not pip
from mathutils import Vector  # type: ignore

# --- proportions, from climber.gd. Change there, re-port here. -------------
BODY_HEIGHT = 1.78
UPPER_ARM = 0.172
FOREARM = 0.157
THIGH = 0.245
SHIN = 0.238
## Climber.ELBOW_BEND / KNEE_BEND: elbows drop, knees lead.
ELBOW_BEND = -1.0
KNEE_BEND = 1.0

## The two numbers the baked hand position is derived from.
##
## granite is the starter boulder (data/boulders.json) and 0.52 is
## GameWorld.climber_back_off. Both are carried on `Climber` as
## SPRITE_ROCK_RADIUS and SPRITE_BACK_OFF, and `validate` checks them against
## the live values - if either drifts, the baked hands stop meeting the rock
## and nothing about a sprite would otherwise say so.
ROCK_RADIUS = 1.35
BACK_OFF = 0.85
## Climber.GRIP_BITE: how far the hands press into the stone.
GRIP_BITE = 0.18
## Climber.NEAR_AIM / FAR_AIM: the body heights the two hands aim from.
NEAR_AIM = 0.58
FAR_AIM = 0.46


def shoulder_at(lean: float):
    """Port of Climber.shoulder_at(). Where the shoulders sit for a lean."""
    hip = (0.06 + lean * 0.10, BODY_HEIGHT * 0.50 - lean * 0.045)
    return (
        hip[0] + 0.10 + lean * 0.26,
        hip[1] + BODY_HEIGHT * 0.30 - lean * 0.055,
    )


def hand_target(lean: float, aim: float = NEAR_AIM):
    """Where the game's IK puts the hands, derived the same way it is.

    This went wrong twice and both mistakes are worth keeping written down,
    because the pose that came out of them looked plausible enough to ship.

    FIRST: the hands were simply baked BACK_OFF metres ahead at shoulder
    height. That is not where the game puts them, and the arms came out
    folded backwards over the head.

    SECOND: the real derivation was ported faithfully - and faithfully
    reproduced a bug in it. `game_world.gd` aimed at the point on the rock
    nearest the climber's FEET, which on a boulder 2.7 m across is low on
    the face and nearly underneath him; then the clamp measured reach from a
    fixed anchor 0.10 m ahead of the feet while the arm was actually solved
    from the shoulder, which leaning carries out to about 0.52 m. The two
    errors compounded: the hands landed BEHIND the leading shoulder, and the
    figure met the rock with his upper body while his hands hung under his
    chest. He was pushing the boulder with his back.

    Both are fixed in the game now, and this is the corrected derivation:
    aim at the point on the rock nearest the CHEST, and clamp from the
    shoulder the arm really hangs from.
    """
    centre = (ROCK_RADIUS + BACK_OFF, ROCK_RADIUS)
    chest = (0.0, BODY_HEIGHT * aim)
    toward = (centre[0] - chest[0], centre[1] - chest[1])
    span = math.hypot(*toward)
    bite = ROCK_RADIUS - GRIP_BITE
    surface = (
        centre[0] - toward[0] / span * bite,
        centre[1] - toward[1] / span * bite,
    )
    shoulder = shoulder_at(lean)
    dx, dy = surface[0] - shoulder[0], surface[1] - shoulder[1]
    distance = math.hypot(dx, dy)
    reach = BODY_HEIGHT * (UPPER_ARM + FOREARM) * 0.98
    if distance > reach:
        dx, dy = dx / distance * reach, dy / distance * reach
    return (shoulder[0] + dx, shoulder[1] + dy)


# --- the pieces ------------------------------------------------------------
## pack_climber.py knows these too, and Outfit in the game.
ANGLES = 64              # tube directions over half a turn
SPARE = 4                # and this many past each end, for the filtering
TUBE = (64, 4)           # pixels of one slice, across and along the limb
TUBE_COVERS = 64 / 48.0  # tube widths across that slice: the rest is air
BALL, HEAD = 96, 192     # pixels of those two tiles
BALL_COVERS = 1.10       # widths of the ball across its tile
SAMPLES = 64

## HIS BODY, in metres: radii, then the two lengths of his upper half. These
## are Climber's BONE_R, SPINE_R, JOINT_R, HAND_R, FOOT_R, HEAD_R, TORSO and
## NECK in the game; validate compares the two. Anything else that models him
## (make_powers.py) should take them from here.
GAME_BONE_R = 0.065      # arms, legs and neck
GAME_SPINE_R = 0.083
GAME_JOINT_R = 0.071     # elbows and knees
GAME_HAND_R = 0.092
GAME_FOOT_R = 0.071
GAME_HEAD_R = 0.180
GAME_TORSO = 0.545       # hip to shoulders
GAME_NECK = 0.308        # shoulders to the middle of his head
## How much larger his head is than the one hats and masks used to be cut for.
GAME_HEAD_OVER_OLD = GAME_HEAD_R / 0.135

## The icon's figure, which make_app_icon.py thickens by its own amounts.
BONE_R = 0.034
SPINE_R = 0.046
JOINT_R = 0.040
HAND_R = 0.052
FOOT_R = 0.048
HEAD_R = BODY_HEIGHT * 0.072
## How far limbs are pushed from the body plane so near and far read apart.
DEPTH = 0.13


def clear_scene() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)


# --------------------------------------------------------------------------
# the pose - a port of Climber._draw()
# --------------------------------------------------------------------------

def solve_joint(root, target, bone_a, bone_b, flip):
    """Two-bone IK by the law of cosines. Port of Climber._solve_joint()."""
    to_target = (target[0] - root[0], target[1] - root[1])
    span = math.hypot(*to_target)
    # Clamp to what the limb can actually reach, so a target too far away
    # gives a straight limb rather than a NaN.
    span = min(max(span, abs(bone_a - bone_b) + 0.001), bone_a + bone_b - 0.001)
    if span <= 0.0001:
        return (root[0] + bone_a, root[1])
    length = math.hypot(*to_target) or 1.0
    direction = (to_target[0] / length, to_target[1] / length)
    along = (span * span + bone_a * bone_a - bone_b * bone_b) / (2.0 * span)
    across = math.sqrt(max(bone_a * bone_a - along * along, 0.0))
    side = (-direction[1] * flip, direction[0] * flip)
    return (
        root[0] + direction[0] * along + side[0] * across,
        root[1] + direction[1] * along + side[1] * across,
    )


def pose(cycle: str, t: float) -> dict:
    """Him shoving, for the icon. Joints in metres, y up, from his foot. The
    game's own pose is ClimberPose.push()."""
    h = BODY_HEIGHT
    front_phase = math.sin(t * math.tau)
    surge = max(front_phase, 0.0) * 0.035
    hip = (0.16 + surge * 0.45, h * 0.50 - 0.045)
    shoulder = list(shoulder_at(1.0))
    shoulder[0] += surge
    head = (shoulder[0] + 0.110, shoulder[1] + h * 0.140 - surge * 0.15)
    front_foot = (0.36 + front_phase * 0.17, max(front_phase, 0.0) * 0.06)
    back_foot = (-0.36 - front_phase * 0.17, max(-front_phase, 0.0) * 0.06)
    near_hand, far_hand = hand_target(1.0, NEAR_AIM), hand_target(1.0, FAR_AIM)
    far_shoulder = (shoulder[0], shoulder[1] - 0.02)
    return {
        "hip": hip, "shoulder": tuple(shoulder), "head": head,
        "front_foot": front_foot, "back_foot": back_foot,
        "front_knee": solve_joint(hip, front_foot, h * THIGH, h * SHIN, KNEE_BEND),
        "back_knee": solve_joint(hip, back_foot, h * THIGH, h * SHIN, KNEE_BEND),
        "near_hand": near_hand, "far_hand": far_hand,
        "near_elbow": solve_joint(
            shoulder, near_hand, h * UPPER_ARM, h * FOREARM, ELBOW_BEND),
        "far_elbow": solve_joint(
            far_shoulder, far_hand, h * UPPER_ARM, h * FOREARM, ELBOW_BEND),
    }


# --------------------------------------------------------------------------
# building the figure
# --------------------------------------------------------------------------

def _material(grey: float) -> "bpy.types.Material":
    material = bpy.data.materials.new("stick")
    material.use_nodes = True
    principled = material.node_tree.nodes["Principled BSDF"]
    principled.inputs["Base Color"].default_value = (grey, grey, grey, 1.0)
    principled.inputs["Roughness"].default_value = 0.72
    if "Specular IOR Level" in principled.inputs:
        principled.inputs["Specular IOR Level"].default_value = 0.25
    return material


def _flat(obj) -> None:
    for polygon in obj.data.polygons:
        polygon.use_smooth = False


def _bone(a, b, radius: float, depth: float, material, parts: list) -> None:
    """One limb segment, as a capped tube from a to b.

    `depth` is the metres toward (negative) or away from (positive) the
    camera. Pushing the far arm and leg back and pulling the near ones
    forward is the whole of the depth cue: a stickman drawn in one plane has
    no way to say which leg is which, and the two cross constantly.
    """
    start = Vector((a[0], depth, a[1]))
    end = Vector((b[0], depth, b[1]))
    along = end - start
    length = along.length
    if length < 1e-5:
        return
    bpy.ops.mesh.primitive_cylinder_add(vertices=14, radius=radius, depth=length)
    tube = bpy.context.active_object
    tube.rotation_mode = "QUATERNION"
    # to_track_quat aims the cylinder's local +Z down the bone. Doing this
    # with eulers means picking an order and discovering a gimbal case on
    # whichever frame happens to point straight up.
    tube.rotation_quaternion = along.to_track_quat("Z", "Y")
    tube.location = (start + end) * 0.5
    _flat(tube)
    tube.data.materials.append(material)
    parts.append(tube)


def _ball(at, radius: float, depth: float, material, parts: list) -> None:
    bpy.ops.mesh.primitive_uv_sphere_add(
        segments=16, ring_count=8, radius=radius,
        location=(at[0], depth, at[1]),
    )
    ball = bpy.context.active_object
    _flat(ball)
    ball.data.materials.append(material)
    parts.append(ball)


def build_figure(p: dict, material) -> list:
    parts: list = []
    hand = HAND_R
    far = DEPTH
    near = -DEPTH

    # Far limbs first so that, at the same depth cue, the draw order and the
    # geometry agree about which is behind.
    _bone(p["back_foot"], p["back_knee"], BONE_R, far, material, parts)
    _bone(p["back_knee"], p["hip"], BONE_R, far, material, parts)
    _ball(p["back_knee"], JOINT_R, far, material, parts)
    _ball(p["back_foot"], FOOT_R, far, material, parts)

    _bone(p["shoulder"], p["far_elbow"], BONE_R, far, material, parts)
    _bone(p["far_elbow"], p["far_hand"], BONE_R, far, material, parts)
    _ball(p["far_elbow"], JOINT_R, far, material, parts)
    _ball(p["far_hand"], hand, far, material, parts)

    # Spine and head on the centre plane.
    _bone(p["hip"], p["shoulder"], SPINE_R, 0.0, material, parts)
    _ball(p["hip"], SPINE_R, 0.0, material, parts)
    _ball(p["shoulder"], SPINE_R, 0.0, material, parts)
    # A neck. Without it the head floats a clear gap above the shoulders -
    # which the first render did, and which reads as a decapitation rather
    # than as a stickman.
    _bone(p["shoulder"], p["head"], BONE_R, 0.0, material, parts)
    _ball(p["head"], HEAD_R, 0.0, material, parts)

    _bone(p["front_foot"], p["front_knee"], BONE_R, near, material, parts)
    _bone(p["front_knee"], p["hip"], BONE_R, near, material, parts)
    _ball(p["front_knee"], JOINT_R, near, material, parts)
    _ball(p["front_foot"], FOOT_R, near, material, parts)

    _bone(p["shoulder"], p["near_elbow"], BONE_R, near, material, parts)
    _bone(p["near_elbow"], p["near_hand"], BONE_R, near, material, parts)
    _ball(p["near_elbow"], JOINT_R, near, material, parts)
    _ball(p["near_hand"], hand, near, material, parts)
    return parts


# --------------------------------------------------------------------------
# the pieces
# --------------------------------------------------------------------------

def build_camera_and_lights():
    """Returns the empty the lamps hang from. Turning that instead of the limb
    is what gives a limb at an angle: the picture stays the right way up."""
    camera_data = bpy.data.cameras.new("cam")
    camera_data.type = "ORTHO"
    camera = bpy.data.objects.new("cam", camera_data)
    camera.location = (0.0, -8.0, 0.0)
    camera.rotation_euler = (math.radians(90.0), 0.0, 0.0)
    bpy.context.collection.objects.link(camera)
    bpy.context.scene.camera = camera

    rig = bpy.data.objects.new("lamps", None)
    bpy.context.collection.objects.link(rig)
    # The same upper left as everything else on the hill. The fill is only just
    # blue: he is tinted, and a strong one turned his shaded side grey.
    for name, energy, colour, way in (
            ("key", 3.3, (1.0, 0.98, 0.94), (-0.72, -0.95, 0.95)),
            ("fill", 0.75, (0.80, 0.86, 1.0), (0.9, -0.8, -0.1)),
            ("sky", 0.9, (0.92, 0.95, 1.0), (0.1, 0.35, 1.0))):
        data = bpy.data.lights.new(name, type="SUN")
        data.energy, data.color, data.angle = energy, colour, 0.15
        lamp = bpy.data.objects.new(name, data)
        lamp.rotation_mode = "QUATERNION"
        lamp.rotation_quaternion = (-Vector(way)).to_track_quat("-Z", "Y")
        lamp.parent = rig
        bpy.context.collection.objects.link(lamp)
    world = bpy.data.worlds.new("air")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.5, 0.52, 0.58, 1)
    world.node_tree.nodes["Background"].inputs[1].default_value = 0.42
    bpy.context.scene.world = world
    return rig


def configure_render(outdir: str) -> None:
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = SAMPLES
    scene.cycles.use_denoising = False
    scene.cycles.seed = 3
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.render.film_transparent = True
    scene.view_settings.view_transform = "Standard"
    os.makedirs(outdir, exist_ok=True)


def shoot(path: str, size, wide: float) -> None:
    scene = bpy.context.scene
    scene.render.resolution_x, scene.render.resolution_y = size
    scene.camera.data.ortho_scale = wide
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


def main() -> int:
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    if not args:
        print(__doc__)
        return 2
    outdir = args[0]
    clear_scene()
    rig = build_camera_and_lights()
    configure_render(outdir)
    material = _material(0.50)

    # A unit tube, standing up. Nine sides, turned so that no edge of it faces
    # the camera dead on: three or four flat planes show, as on the rock.
    bpy.ops.mesh.primitive_cylinder_add(
        vertices=9, radius=0.5, depth=4.0, rotation=(0.0, 0.0, math.radians(8)))
    tube = bpy.context.active_object
    _flat(tube)
    tube.data.materials.append(material)
    for index in range(-SPARE, ANGLES + SPARE + 1):
        # A limb that has turned this far clockwise from straight up is lit as
        # an upright one would be with the lamps turned back by as much.
        rig.rotation_euler = (0.0, -math.pi * index / ANGLES, 0.0)
        shoot(os.path.join(outdir, "tube_%02d.png" % (index + SPARE)), TUBE, TUBE_COVERS)
    bpy.data.objects.remove(tube, do_unlink=True)

    rig.rotation_euler = (0.0, 0.0, 0.0)
    for name, size, segments, rings in (("ball", BALL, 12, 7), ("head", HEAD, 16, 10)):
        bpy.ops.mesh.primitive_uv_sphere_add(
            segments=segments, ring_count=rings, radius=0.5,
            rotation=(math.radians(14), math.radians(-12), math.radians(20)))
        ball = bpy.context.active_object
        _flat(ball)
        ball.data.materials.append(material)
        shoot(os.path.join(outdir, name + ".png"), (size, size), BALL_COVERS)
        bpy.data.objects.remove(ball, do_unlink=True)
    print("RENDERED the climber's pieces into %s" % outdir)
    return 0


if __name__ == "__main__":
    sys.exit(main())
