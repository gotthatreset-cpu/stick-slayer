"""Shared by every Blender script that makes a model for the 3D fight.

    import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    import house_glb as house

    house.clean()
    body = house.part("body", mesh_object, "#7ed957")        # one colour ...
    house.paint(body, lambda centre, normal: "#58c43a")       # ... or one per face
    house.export("assets/models/monsters/slime.glb", [body])  # parents travel along

The rules: metres, foot at z=0, +X is ahead in Blender and in Godot (glTF turns
Z up into Y up), flat faces, every colour in a vertex colour called "Col", no
textures and no materials worth having: the game puts resources/shaders/
house.gdshader on everything. An object's origin is the joint it turns about.
"""
import bpy, os

WHITE = "#ffffff"


def clean():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def rgb(colour):
    """'#rrggbb' or a tuple, as the sRGB numbers the shader expects."""
    if isinstance(colour, str):
        h = colour.lstrip("#")
        return tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)) + (1.0,)
    return tuple(colour[:3]) + (1.0,)


def paint(obj, colour):
    """`colour` is one colour, or a function of (face centre, normal) in the
    object's own space."""
    mesh = obj.data
    for old in list(mesh.color_attributes):
        mesh.color_attributes.remove(old)
    col = mesh.color_attributes.new("Col", "BYTE_COLOR", "CORNER")
    for face in mesh.polygons:
        face.use_smooth = False
        c = rgb(colour(face.center, face.normal) if callable(colour) else colour)
        for i in face.loop_indices:
            # Written as stored, so that the game reads back this very number.
            col.data[i].color_srgb = c
    mesh.color_attributes.active_color = col
    return obj


def bake_materials(obj):
    """Turn each face's material colour (its Principled base colour, or the
    viewport colour) into vertex colours. For models made to be rendered."""
    def linear_to_srgb(v):
        return 12.92 * v if v <= .0031308 else 1.055 * v ** (1 / 2.4) - .055
    looks = []
    for slot in obj.material_slots:
        m, c = slot.material, (.8, .8, .8)
        if m:
            c = m.diffuse_color[:3]
            if m.use_nodes:
                for n in m.node_tree.nodes:
                    if n.type == "BSDF_PRINCIPLED" and not n.inputs["Base Color"].is_linked:
                        c = n.inputs["Base Color"].default_value[:3]
        looks.append(tuple(linear_to_srgb(max(0, min(1, v))) for v in c))
    which = [f.material_index for f in obj.data.polygons]
    mesh = obj.data
    for old in list(mesh.color_attributes):
        mesh.color_attributes.remove(old)
    col = mesh.color_attributes.new("Col", "BYTE_COLOR", "CORNER")
    for face, k in zip(mesh.polygons, which):
        face.use_smooth = False
        c = (looks[min(k, len(looks) - 1)] if looks else (.8, .8, .8)) + (1.0,)
        for i in face.loop_indices:
            col.data[i].color_srgb = c
    mesh.color_attributes.active_color = col
    return obj


def part(name, obj, colour=None, parent=None):
    obj.name = name
    if colour is not None:
        paint(obj, colour)
    if parent is not None:
        keep = obj.matrix_world.copy()
        obj.parent = parent
        obj.matrix_parent_inverse = parent.matrix_world.inverted()
        obj.matrix_world = keep
    return obj


def triangles(objects):
    return sum(len(f.vertices) - 2 for o in objects if o.type == "MESH" for f in o.data.polygons)


def export(path, objects):
    """Only these and their children. One shared, empty material."""
    mat = bpy.data.materials.get("house") or bpy.data.materials.new("house")
    everyone = set()
    def take(o):
        everyone.add(o)
        for c in o.children:
            take(c)
    for o in objects:
        take(o)
    bpy.ops.object.select_all(action="DESELECT")
    for o in everyone:
        o.select_set(True)
        if o.type == "MESH":
            for m in list(o.modifiers):
                bpy.context.view_layer.objects.active = o
                bpy.ops.object.modifier_apply(modifier=m.name)
            o.data.materials.clear()
            o.data.materials.append(mat)
    os.makedirs(os.path.dirname(path) or ".", exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=os.path.abspath(path), export_format="GLB", use_selection=True,
        export_yup=True, export_apply=True, export_animations=False, export_skins=False,
        export_morph=False, export_texcoords=False, export_normals=True,
        export_vertex_color="ACTIVE", export_all_vertex_colors=False,
        export_materials="EXPORT", export_cameras=False, export_lights=False)
    print("GLB", path, triangles(everyone), "triangles")
