"""Build the monsters: a .glb of each, how it moves, and its portrait.

    blender --background --python tools/blender/make_monsters.py -- <outdir> [kind...] [look|glb|portrait]

With no kind, all of them. The models are in monsters_low.py and monsters_high.py;
what they are built from is in monster_shapes.py.

    glb       assets/models/monsters/<kind>.glb, one node to a piece, with its origin
              where it turns. What has a face is there once for each: "body" is calm,
              then "body__hurt" and so on: one mesh at a time, so one draw call.
              "whole" is all of it in one, which is what casts the shadow, and "dead"
              is the same lying limp: a corpse is a single draw call.
              Vertex colours, linear; alpha under 1 is how much a facet shines.
              How the pieces move is put in data/monster_rigs.json.
    portrait  <outdir>/<kind>.png, 192 px square, for pack_monsters.py
    look      <outdir>/<kind>.calm.png and so on, as the game's camera sees it: to judge

It is turned here to face the hero: -x, which is -X in Godot too.
"""

import json
import math
import os
import sys

import bpy  # type: ignore  # provided by Blender, not pip
import bmesh  # type: ignore
from mathutils import Matrix, Vector  # type: ignore

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import grim  # noqa: E402
import monster_shapes as kit  # noqa: E402
import monsters_high  # noqa: E402
import monsters_low  # noqa: E402

HOUSE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
MODELS = os.path.abspath(os.path.join(HOUSE, "assets", "models", "monsters"))
RIGS = os.environ.get("RIGS") or os.path.abspath(os.path.join(HOUSE, "data", "monster_rigs.json"))  # several at once each write their own
TO_HERO = Matrix.Rotation(math.radians(-90), 3, "Z")
# Where the game's camera is, seen from a monster: degrees round from the hero's
# side, and down.
CAMERA_ROUND, CAMERA_DOWN = 25.0, 38.0


def all_kinds():
    found = dict(monsters_low.KINDS)
    found.update(monsters_high.KINDS)
    return found


# --------------------------------------------------------------------- scene

def build_stage():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    data = bpy.data.cameras.new("cam")
    data.type = "ORTHO"
    camera = bpy.data.objects.new("cam", data)
    scene.collection.objects.link(camera)
    scene.camera = camera
    for name, strength, way, colour, soft in (
            ("key", 3.0, (-0.25, 0.75, -1.1), (1.0, 0.96, 0.90), 0.12),
            ("fill", 0.8, (-0.8, 0.3, -0.5), (0.72, 0.82, 1.0), 0.6)):
        light = bpy.data.lights.new(name, type="SUN")
        light.energy, light.angle, light.color = strength, soft, colour
        obj = bpy.data.objects.new(name, light)
        obj.rotation_euler = Vector(way).to_track_quat("-Z", "Y").to_euler()
        scene.collection.objects.link(obj)
    world = bpy.data.worlds.new("sky")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.62, 0.64, 0.74, 1)
    scene.world = world
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.use_denoising = True
    scene.cycles.max_bounces = 3
    scene.render.film_transparent = True
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.view_settings.view_transform = "Standard"


def material():
    """Reads the vertex colours; alpha under 1 is glow. The game has its own."""
    if "monster" in bpy.data.materials:
        return bpy.data.materials["monster"]
    made = bpy.data.materials.new("monster")
    made.use_nodes = True
    made.use_backface_culling = True
    tree = made.node_tree
    node = tree.nodes["Principled BSDF"]
    node.inputs["Roughness"].default_value = 0.8
    colour = tree.nodes.new("ShaderNodeVertexColor")
    colour.layer_name = "Col"
    glow = tree.nodes.new("ShaderNodeMath")
    glow.operation = "SUBTRACT"
    glow.inputs[0].default_value = 1.0
    tree.links.new(colour.outputs["Color"], node.inputs["Base Color"])
    tree.links.new(colour.outputs["Color"], node.inputs["Emission Color"])
    tree.links.new(colour.outputs["Alpha"], glow.inputs[1])
    tree.links.new(glow.outputs[0], node.inputs["Emission Strength"])
    return made


def _linear(colour):
    out = []
    for i in (0, 2, 4):
        v = int(colour[i:i + 2], 16) / 255.0
        out.append(v / 12.92 if v < 0.04045 else ((v + 0.055) / 1.055) ** 2.4)
    return out


# -------------------------------------------------------------------- meshes

def build_object(name, shapes, pivot):
    """All of `shapes` in one mesh, facing the hero, with its origin at `pivot`."""
    points, tris, colours = [], [], []
    for shape in shapes:
        mesh = bmesh.new()
        dots = [mesh.verts.new(TO_HERO @ (p - pivot)) for p in shape["points"]]
        for k, tri in enumerate(shape["tris"]):
            try:
                face = mesh.faces.new([dots[i] for i in tri])
            except ValueError:
                continue  # the same three corners twice
            face.material_index = k
        if not shape["loose"]:
            bmesh.ops.recalc_face_normals(mesh, faces=mesh.faces)
        mesh.verts.index_update()
        start = len(points)
        points += [v.co.copy() for v in mesh.verts]
        for face in mesh.faces:
            tris.append([start + v.index for v in face.verts])
            colours.append(shape["colours"][face.material_index])
        mesh.free()
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(points, [], tris)
    mesh.update()
    mood = grim.monster(kit.RIG.kind)
    paint = mesh.color_attributes.new("Col", "FLOAT_COLOR", "CORNER")
    for polygon in mesh.polygons:
        polygon.use_smooth = False
        colour, glow = colours[polygon.index]
        # What faces the road is darker, as if it lay in its own shade.
        shade = 1.0 if glow > 0 else 0.86 + 0.14 * max(polygon.normal.z + 0.35, 0.0)
        if glow < 0.95:  # what shines stays as bright as it was
            colour = grim.text(colour, tint=mood[0], share=mood[1], sat=mood[2], dark=mood[3] + glow * 0.3)
        rgb = [min(v * shade, 1.0) for v in _linear(colour)]
        for corner in polygon.loop_indices:
            paint.data[corner].color = (*rgb, 1.0 - glow)
    mesh.color_attributes.active_color = paint
    mesh.materials.append(material())
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    return obj


def merged(rig, face, limp):
    """Every piece in one list of shapes, in the model's own metres."""
    out = []
    for name, piece in rig.pieces.items():
        chain = [piece]
        while chain[-1]["parent"]:
            chain.append(rig.pieces[chain[-1]["parent"]])
        for shape in piece["shapes"]:
            if shape["faces"] is not None and face not in shape["faces"]:
                continue
            points = shape["points"]
            if limp:
                for link in chain:
                    turn = kit.rot(*link.get("limp", (0, 0, 0)))
                    points = [link["pivot"] + turn @ (p - link["pivot"]) for p in points]
            out.append(dict(shape, points=points))
    return out


def build(kind, model, boss):
    """The rig as objects. Returns them, each with the face it belongs to, and the
    description of its pieces."""
    for obj in [o for o in bpy.data.objects if o.type == "MESH"]:
        bpy.data.objects.remove(obj, do_unlink=True)
    for mesh in list(bpy.data.meshes):
        bpy.data.meshes.remove(mesh)
    rig = kit.begin(kind)
    extra = model() or {}
    faces = kit.FACES if boss else kit.FACES[:4]
    made, table, nodes = [], {}, {}
    for name, piece in rig.pieces.items():
        pivot = piece["pivot"]
        above = rig.pieces.get(piece["parent"])
        own = {f for s in piece["shapes"] for f in (s["faces"] or ())}
        for face in faces:
            if face != "calm" and face not in own or face == "dead":
                continue
            node = build_object(name if face == "calm" else "%s__%s" % (name, face),
                                [s for s in piece["shapes"]
                                 if s["faces"] is None or face in s["faces"]], pivot)
            node.location = TO_HERO @ (pivot - (above["pivot"] if above else Vector()))
            if above:
                node.parent = nodes[piece["parent"]]
            if face == "calm":
                nodes[name] = node
            made.append((node, name, face, own))
        table[name] = {k: piece[k] for k in ("parent", "move", "axis", "amp", "speed", "phase",
                                             "strike") if piece.get(k)}
    for name, face in (("whole", "calm"), ("dead", "dead")):
        made.append((build_object(name, merged(rig, face, name == "dead"), Vector()), name, name, {name}))
    out = {"pieces": table, "fall": extra.get("fall", "back")}
    # Where an elite wears his crown: on top of whatever is over his face.
    if rig.top:
        name, at, size = rig.top
        at = Vector(extra.get("top", (at.x, at.y + size.y * 0.25, 0)))
        spots = [p for s in merged(rig, "calm", False) for p in s["points"]
                 if (p.xy - at.xy).length < 0.16]
        high = at.z or max((p.z for p in spots), default=1.0) - 0.04
        local = TO_HERO @ (Vector((at.x, at.y, high)) - rig.pieces[name]["pivot"])
        out["top"] = [name] + [round(v, 3) for v in (local.x, local.z, -local.y)]
        out["head"] = round(size.x, 2)
    return made, out


# ------------------------------------------------------------------ pictures

def bounds(made):
    bpy.context.view_layer.update()
    return [obj.matrix_world @ Vector(c) for obj, _n, face, _o in made
            if face == "calm" and len(obj.data.vertices) for c in obj.bound_box]


def aim(spots, round_, down, margin, tile):
    """Look from there at all of `spots`, and take them all in."""
    camera = bpy.context.scene.camera
    a, b = math.radians(round_), math.radians(down)
    way = Vector((-math.cos(a) * math.cos(b), -math.sin(a) * math.cos(b), math.sin(b)))
    turn = (-way).to_track_quat("-Z", "Y")
    right, up = turn @ Vector((1, 0, 0)), turn @ Vector((0, 1, 0))
    xs, ys = [s.dot(right) for s in spots], [s.dot(up) for s in spots]
    camera.rotation_euler = turn.to_euler()
    camera.location = right * (min(xs) + max(xs)) / 2 + up * (min(ys) + max(ys)) / 2 + way * 20
    camera.data.ortho_scale = max(max(xs) - min(xs), max(ys) - min(ys)) * margin
    bpy.context.scene.render.resolution_x = bpy.context.scene.render.resolution_y = tile


def wear(made, face):
    for obj, _name, its, own in made:
        obj.hide_render = its != face if face in own else its != "calm" or face == "dead"


def picture(made, path, samples):
    bpy.context.scene.cycles.samples = samples
    bpy.context.scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


def look(kind, made, boss, outdir):
    aim(bounds(made), CAMERA_ROUND, CAMERA_DOWN, 1.06, 300 if boss else 220)
    for face in ("calm", "hurt", "roar", "dead") if boss else ("calm", "hurt", "dead"):
        if face == "dead":
            for obj, name, _face, _own in made:
                if name == "dead":
                    obj.rotation_euler = (0, math.radians(90), 0)
                    obj.location.z = max(v.co.x for v in obj.data.vertices)
                    obj.location.x = -0.5 * max(v.co.z for v in obj.data.vertices)
        wear(made, face)
        picture(made, os.path.join(outdir, "%s.%s.png" % (kind, face)), 10)


def triangles(made):
    return sum(len(o.data.polygons) for o, _n, f, _o in made if f == "whole")


def export(kind, made, table):
    bpy.ops.object.select_all(action="DESELECT")
    for obj, _name, _face, _own in made:
        obj.hide_render = False
        obj.select_set(True)
    os.makedirs(MODELS, exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=os.path.join(MODELS, kind + ".glb"), export_format="GLB", use_selection=True,
        export_yup=True, export_apply=False, export_animations=False, export_normals=True,
        export_texcoords=False, export_materials="EXPORT", export_vertex_color="ACTIVE",
        export_all_vertex_colors=False, export_skins=False, export_morph=False)
    table["height"] = round(max(s.z for s in bounds(made)), 2)
    with open(RIGS, encoding="utf-8") as file:
        rigs = json.load(file)
    if "portrait" in rigs.get(kind, {}):
        table["portrait"] = rigs[kind]["portrait"]
    rigs[kind] = table
    with open(RIGS, "w", encoding="utf-8", newline="\n") as file:
        rows = ["\t%s: %s" % (json.dumps(k), json.dumps(v)) for k, v in sorted(rigs.items())]
        file.write("{\n" + ",\n".join(rows) + "\n}\n")


def main() -> int:
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    if not args:
        print(__doc__)
        return 2
    jobs = [a for a in args[1:] if a in ("look", "glb", "portrait")] or ["glb", "portrait"]
    outdir, wanted = args[0], [a for a in args[1:] if a not in ("look", "glb", "portrait")]
    os.makedirs(outdir, exist_ok=True)
    if not os.path.exists(RIGS):
        with open(RIGS, "w", encoding="utf-8") as file:
            file.write("{}")
    with open(os.path.join(HOUSE, "data", "monsters.json"), encoding="utf-8") as file:
        lands = json.load(file)["lands"]
    bosses = {kind for land in lands.values() for kind in land["bosses"]}
    build_stage()
    for kind, model in all_kinds().items():
        if wanted and kind not in wanted:
            continue
        boss = kind in bosses
        made, table = build(kind, model, boss)
        if "look" in jobs:
            look(kind, made, boss, outdir)
        if "portrait" in jobs:
            wear(made, "calm")
            aim(bounds(made), 30, 22, 1.04, 192)
            picture(made, os.path.join(outdir, kind + ".png"), 48)
        if "glb" in jobs:
            export(kind, made, table)
        print("MADE %-16s %4d triangles, %d pieces, %.2f m" % (
            kind, triangles(made), len(table["pieces"]), max(s.z for s in bounds(made))), flush=True)
    return 0


if __name__ == "__main__":
    sys.exit(main())
