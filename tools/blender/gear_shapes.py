"""What his body and his gear are built out of. Used by make_gear.py.

AXES, in here: x is forward (the way he faces), y is to his LEFT, z is up; the
glb exporter turns that into Godot's (+Y up, and he faces +X, his right hand at
+Z). Metres. Every piece stands round the joint it hangs from.

COLOUR IS IN THE CORNERS. There are no textures and one material: solid()
writes each part's colour into the vertex colours, and how much light it gives
off into their alpha (1 none, 0 all of it), where hero.gdshader looks for it.
"""

import math
import os
import sys

import bmesh  # type: ignore  # provided by Blender, not pip
import bpy  # type: ignore
from mathutils import Matrix, Vector  # type: ignore

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_icons as icons  # noqa: E402
import make_props as props  # noqa: E402
import make_scatter as base  # noqa: E402
from make_icons import slab  # noqa: E402,F401
from make_props import PARTS, ball, block, paint, rod, sheet_of  # noqa: E402,F401

# --- his measurements, in metres. The same numbers are in hero_pose.gd.
HEAD_R = 0.250
BONE_R = 0.074        # arms and legs
JOINT_R = 0.084       # elbows and knees
HAND_R = 0.118
TORSO = 0.480         # hips to the line of his shoulders
NECK = 0.330          # from there to the middle of his head
SHOULDER = 0.245      # out to each side
HIP = 0.115
UPPER_ARM = 0.270
FOREARM = 0.260
THIGH = 0.360
SHIN = 0.340
ANKLE = 0.100         # over the ground
TOE = 0.130           # ankle to the ball of his foot

WOOD, BARK = "9a6a3c", "6f4a2a"
LEATHER, TAN, HIDE = "a0622f", "d09a5c", "6b4022"
STEEL, IRON, DARK = "d3dbe6", "7d8797", "4a5262"
RED, GOLD, BLUE, WHITE = "dc3b33", "ffc637", "3d74e8", "f6f3ec"
ICE, DEEP_ICE, FROST = "a4e6ff", "4fb4f0", "eafcff"
SCALE, BLOOD, EMBER, BONES = "cf2f36", "7a1522", "ff9330", "f5e8c8"
NIGHT, DUSK, STAR, GLOW = "4a3cc0", "2b2170", "ffd75e", "fff1a8"


def lathe(rings, colour, sides=12, turn=0.13):
    """A round thing about the z axis, closed at both ends. Each ring is (z, how
    far it reaches forward, how far sideways, how far forward its middle is)."""
    points, faces = [], []
    for ring in rings:
        z, rx = ring[0], ring[1]
        ry = ring[2] if len(ring) > 2 else rx
        cx = ring[3] if len(ring) > 3 else 0.0
        for k in range(sides):
            a = turn + k * math.tau / sides
            points.append((cx + math.cos(a) * rx, math.sin(a) * ry, z))
    for row in range(len(rings) - 1):
        for k in range(sides):
            n = (k + 1) % sides
            faces.append((row * sides + k, row * sides + n,
                          (row + 1) * sides + n, (row + 1) * sides + k))
    faces.append(tuple(reversed(range(sides))))
    faces.append(tuple(range((len(rings) - 1) * sides, len(rings) * sides)))
    return sheet_of(points, faces, colour)


def shine(obj, colour, strength=0.8):
    """It gives off its own light."""
    PARTS.remove(obj)
    obj.data.materials.clear()
    return paint(obj, colour, 0.5, strength)


def put(obj, at=(0, 0, 0), turn=(0, 0, 0)):
    bpy.context.view_layer.update()
    obj.matrix_world = Matrix.Translation(at) @ Matrix.Rotation(turn[2], 4, "Z") \
        @ Matrix.Rotation(turn[1], 4, "Y") @ Matrix.Rotation(turn[0], 4, "X") @ obj.matrix_world
    return obj


def gather(job, move):
    """Build `job` and put all of it through `move`."""
    before = len(PARTS)
    job()
    bpy.context.view_layer.update()
    for obj in PARTS[before:]:
        obj.matrix_world = move @ obj.matrix_world


def scales(rows, colours, sides=9, flare=1.10):
    """Overlapping rows of them. Each row is (top z, bottom z, rx, ry, cx)."""
    for index, (top, low, rx, ry, cx) in enumerate(rows):
        points, faces = [], []
        half = 0.5 * (index % 2)
        mid = top + (low - top) * 0.55

        def at(k, z, wide):
            a = (k + half) * math.tau / sides
            return (cx + math.cos(a) * rx * wide, math.sin(a) * ry * wide, z)
        for k in range(sides):
            first = len(points)
            points += [at(k, top, 0.97), at(k, mid, (1 + flare) / 2), at(k + 0.5, low, flare),
                       at(k + 1, mid, (1 + flare) / 2), at(k + 1, top, 0.97)]
            faces.append(tuple(range(first, first + 5)))
        sheet_of(points, faces, colours[index % len(colours)])


def blade(stations, back, edge=None, thick=0.04, tip=None):
    """A blade standing on z = 0, with a ridge down both sides of it. Each station
    is (z, back edge, ridge, cutting edge), the last three along x. `back` and
    `edge` are the colours of the two slopes; `tip` is (x, z)."""
    edge = edge or back
    for a, b, colour in ((1, 2, back), (2, 3, edge)):
        points, faces = [], []
        for side in (-1, 1):
            start = len(points)
            for s in stations:
                points += [(s[a], side * (thick if a == 2 else 0.003), s[0]),
                           (s[b], side * (thick if b == 2 else 0.003), s[0])]
            for k in range(len(stations) - 1):
                quad = (start + 2 * k, start + 2 * k + 1, start + 2 * k + 3, start + 2 * k + 2)
                faces.append(quad if side < 0 else tuple(reversed(quad)))
            if tip:
                points.append((tip[0], 0, tip[1]))
                n = start + 2 * (len(stations) - 1)
                last = (n, n + 1, len(points) - 1)
                faces.append(last if side < 0 else tuple(reversed(last)))
        sheet_of(points, faces, colour)["flat"] = True


def spike(at, way, long, wide, colour, sides=5, glow=0.0):
    a = Vector(at)
    obj = rod(a, a + Vector(way).normalized() * long, wide, colour, 0.0, sides)
    return shine(obj, colour, glow) if glow else obj


def crystal(at, way, long, wide, colour=ICE, glow=0.30):
    """A splinter of ice: fat a third of the way up, pointed at both ends."""
    a, way = Vector(at), Vector(way).normalized()
    b = a + way * long * 0.35
    low = rod(a, b, wide * 0.55, colour, wide, 5)
    high = rod(b, a + way * long, wide, FROST, 0.0, 5)
    if glow:
        shine(low, colour, glow)
        shine(high, FROST, glow)


def gem(at, size, colour, glow=0.7, stretch=(1, 1, 1)):
    return shine(ball(at, size, colour, stretch, detail=1), colour, glow)


def star_at(at, size, colour=GLOW, way=(0, -1, 0), glow=1.0, points=5, inner=0.45, thick=0.35):
    """A fat star whose face looks along `way`, pointing up as near as it can."""
    way = Vector(way).normalized()
    up = Vector((0, 0, 1)) if abs(way.z) < 0.9 else Vector((1, 0, 0))
    side = up.cross(way).normalized()
    up = way.cross(side).normalized()
    at = Vector(at)
    ringed = []
    for k in range(points * 2):
        a = math.pi / 2 + k * math.pi / points
        r = size if k % 2 == 0 else size * inner
        ringed.append(at + side * math.cos(a) * r + up * math.sin(a) * r)
    count = len(ringed)
    faces = []
    for k in range(count):
        n = (k + 1) % count
        faces += [(k, n, count), (n, k, count + 1)]
    obj = sheet_of(ringed + [at + way * size * thick, at - way * size * thick], faces, colour)
    return shine(obj, colour, glow) if glow else obj


def horn(points, wide, colour, sides=6, end=0.0):
    """Through all of `points`, tapering."""
    last = len(points) - 1
    for k in range(last):
        a = wide + (end - wide) * k / last
        b = wide + (end - wide) * (k + 1) / last
        rod(points[k], points[k + 1], a, colour, b, sides)
        if k:
            ball(points[k], a * 0.98, colour, detail=1)


def feathers(root, way, count, colours, long=0.30, wide=0.085, out=(0, -1, 0), thick=0.028):
    """A small stiff wing: blades fanned from `root`, the longest first."""
    root, out = Vector(root), Vector(out).normalized()
    way = Vector(way).normalized()
    for k in range(count):
        turn = Matrix.Rotation(-0.42 * k, 3, out) @ way
        side = out.cross(turn).normalized()
        size = long * (1.0 - 0.20 * k)
        start = root + out * 0.012 * k
        flat = [start - side * wide * 0.35, start + side * wide * 0.35,
                start + turn * size * 0.72 + side * wide * 0.55, start + turn * size,
                start + turn * size * 0.66 - side * wide * 0.50]
        count_ = len(flat)
        points = [p + out * thick / 2 for p in flat] + [p - out * thick / 2 for p in flat]
        faces = [tuple(range(count_)), tuple(reversed(range(count_, 2 * count_)))]
        faces += [(i, (i + 1) % count_, count_ + (i + 1) % count_, count_ + i) for i in range(count_)]
        sheet_of(points, faces, colours[k % len(colours)])


def clear():
    base._delete(list(PARTS))
    PARTS.clear()


# ------------------------------------------------------------------- export

def _paint_of(obj):
    """(hex colour, glow) of a part, from the material props.paint() gave it."""
    wanted = obj.data.materials[0]
    for (colour, _rough, glow), material in props.MATERIALS.items():
        if material == wanted:
            return colour, glow
    return "ff00ff", 0.0


def flat_way(v):
    return Vector((v.x, v.y, 0.0))


def solid(name, parts):
    """All of `parts` as one mesh, with its colours in its corners."""
    bpy.context.view_layer.update()
    work = bmesh.new()
    layer = work.loops.layers.float_color.new("Col")
    for obj in parts:
        colour, glow = _paint_of(obj)
        rgb = [(int(colour[i:i + 2], 16) / 255.0) for i in (0, 2, 4)]
        rgb = [c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in rgb]
        one = bmesh.new()
        one.from_mesh(obj.data)
        one.transform(obj.matrix_world)
        edges = [e for e in one.edges if len(e.link_faces) < 2]
        way = obj.get("way")
        if not edges:
            bmesh.ops.recalc_face_normals(one, faces=one.faces)
            # It guesses, and calls some long thin ones inside out.
            if one.calc_volume(signed=True) < 0.0:
                bmesh.ops.reverse_faces(one, faces=one.faces)
        else:
            # Open ones cannot tell in from out: cloth says which way it looks,
            # the rest is wrapped round something.
            one.normal_update()
            middle = sum((v.co for v in one.verts), Vector()) / len(one.verts)
            if not way:
                middle.z = 0.0
            wrong = [f for f in one.faces if f.normal.dot(
                Vector(way) if way else flat_way(f.calc_center_median() - middle)) < 0] \
                if not obj.get("flat") else \
                [f for f in one.faces if f.normal.y * f.calc_center_median().y < 0]
            bmesh.ops.reverse_faces(one, faces=wrong)
        bmesh.ops.triangulate(one, faces=one.faces)
        bmesh.ops.delete(one, geom=[f for f in one.faces if f.calc_area() < 1e-8], context="FACES")
        start = len(work.verts)
        for vertex in one.verts:
            work.verts.new(vertex.co)
        work.verts.ensure_lookup_table()
        for face in one.faces:
            try:
                made = work.faces.new([work.verts[start + v.index] for v in face.verts])
            except ValueError:
                continue
            made.smooth = False
            for loop in made.loops:
                loop[layer] = (*rgb, 1.0 - min(glow, 1.0))
        one.free()
    mesh = bpy.data.meshes.new(name)
    work.to_mesh(mesh)
    work.free()
    mesh.color_attributes.active_color = mesh.color_attributes["Col"]
    mesh.color_attributes.render_color_index = 0
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(_corner_material())
    return obj


def _corner_material():
    """One, and empty: the game has its own."""
    return bpy.data.materials.get("hero") or bpy.data.materials.new("hero")


def export(path, meshes):
    """Write `meshes` (name -> a function that builds it) as one glb."""
    made = []
    for name, job in meshes.items():
        clear()
        job()
        made.append(solid(name, PARTS))
    clear()
    bpy.ops.object.select_all(action="DESELECT")
    for obj in made:
        obj.select_set(True)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    wanted = dict(filepath=path, export_format="GLB", use_selection=True, export_yup=True,
                  export_animations=False, export_skins=False, export_morph=False,
                  export_vertex_color="ACTIVE", export_all_vertex_colors=False,
                  export_active_vertex_color_when_no_material=True, export_materials="EXPORT",
                  export_texcoords=False)
    known = bpy.ops.export_scene.gltf.get_rna_type().properties.keys()
    bpy.ops.export_scene.gltf(**{k: v for k, v in wanted.items() if k in known})
    count = {o.name: len(o.data.polygons) for o in made}
    for obj in made:
        bpy.data.objects.remove(obj, do_unlink=True)
    print("GLB %s %s" % (os.path.basename(path), count), flush=True)
