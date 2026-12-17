"""Model what the mountain is made of: walls of earth that tile.

    blender --background --python tools/blender/make_ground.py -- <kind> <outdir>

<kind> is a zone's id, for the wall under that zone's path, or "soil", the grey
one behind the main menu. The frame goes straight to its place, with no packing:
assets/sprites/hill/wall_<zone>.png, or assets/sprites/ground_soil.png.

Each is ONE 1536 x 768 picture seen square on: 16 m of hill by 8 m of depth for
a zone, 12 by 6 for the soil. hillside.gd and terrain_view.gd have those sizes.
It repeats in both directions without a seam, because the mesh does: every
height comes off a grid that wraps, and the mesh runs on past the frame so the
light at one edge is the light at the other. That is also why the lights here
are suns and not make_scatter.py's area lamps, which fade across a wall. They
shine from the same upper left.

The zones' are in colour, because what tells red beds from black columns is
the colour of one layer against the next, and a tint can only give one.
"""

import math
import os
import random
import sys

import bpy  # type: ignore  # provided by Blender, not pip

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_scatter as base  # noqa: E402

TILE, WIDE, DEEP = (1536, 768), 12.0, 6.0
SPARE = 1.5  # metres of wall past the frame on every side
TONES = 7


def waves(rng, count, low, high):
    """Smooth noise that repeats every WIDE by DEEP metres."""
    parts = []
    for _ in range(count):
        a, b = rng.randint(-high, high), rng.randint(-high // 2, high // 2)
        if abs(a) + 2 * abs(b) < low:
            a = low
        parts.append((a, b, rng.uniform(0, math.tau), 1.0 / math.hypot(a, 2 * b)))
    total = sum(p[3] for p in parts)

    def at(x, z):
        return sum(w * math.cos(math.tau * (a * x / WIDE + b * z / DEEP) + p)
                   for a, b, p, w in parts) / total
    return at


def sun(name, strength, tilt, turn, colour=(1, 1, 1)):
    data = bpy.data.lights.new(name, type="SUN")
    data.energy, data.angle, data.color = strength, 0.25, colour
    obj = bpy.data.objects.new(name, data)
    obj.rotation_euler = (math.radians(tilt), 0.0, math.radians(turn))
    bpy.context.collection.objects.link(obj)


def wall(rng, nx, nz, relief, jitter, tone_of, greys, colours=None):
    """A sheet of triangles facing the camera, `relief(x, z)` metres proud.

    `tone_of` gives a shade from 0 to 1 between the two `greys`, or the number
    of one of the `colours`."""
    sx, sz = WIDE / nx, DEEP / nz
    push = {(i, j): (rng.uniform(-jitter, jitter) * sx,
                     rng.uniform(-jitter, jitter) * sz,
                     rng.uniform(-0.5, 0.5))
            for i in range(nx) for j in range(nz)}
    tone = {(i, j, k): rng.random()
            for i in range(nx) for j in range(nz) for k in range(2)}
    mi, mj = math.ceil(SPARE / sx), math.ceil(SPARE / sz)
    verts, faces, tones, index = [], [], [], {}
    for i in range(-mi, nx + mi + 1):
        for j in range(-mj, nz + mj + 1):
            dx, dz, dy = push[(i % nx, j % nz)]
            x, z = i * sx + dx, j * sz + dz
            index[(i, j)] = len(verts)
            verts.append((x - WIDE / 2, -relief(x, z, dy), z))
    for i in range(-mi, nx + mi):
        for j in range(-mj, nz + mj):
            a, b = index[(i, j)], index[(i + 1, j)]
            c, d = index[(i + 1, j + 1)], index[(i, j + 1)]
            halves = ((a, b, c), (a, c, d)) if (i % nx + j % nz) % 2 \
                else ((a, b, d), (b, c, d))
            for k, face in enumerate(halves):
                faces.append(face)
                x = sum(verts[v][0] for v in face) / 3 + WIDE / 2
                z = sum(verts[v][2] for v in face) / 3
                tones.append(tone_of(x, z, tone[(i % nx, j % nz, k)]))
    mesh = bpy.data.meshes.new("wall")
    mesh.from_pydata(verts, [], faces)
    mesh.update()
    obj = bpy.data.objects.new("wall", mesh)
    bpy.context.collection.objects.link(obj)
    for colour in colours or ():
        obj.data.materials.append(tinted(colour))
    for k in range(0 if colours else TONES):
        obj.data.materials.append(base._material(
            "tone%d" % k, greys[0] + (greys[1] - greys[0]) * k / (TONES - 1), 0.95))
    for polygon, t in zip(mesh.polygons, tones):
        polygon.material_index = max(0, min(
            len(obj.data.materials) - 1, int(t if colours else t * TONES)))
    base._flat_shade(obj)


def soil(rng):
    lumps, fine, bands = waves(rng, 9, 2, 6), waves(rng, 9, 9, 18), waves(rng, 6, 3, 5)
    wall(rng, 48, 28,
         lambda x, z, r: 0.20 * lumps(x, z) + 0.10 * fine(x, z) + 0.055 * r,
         0.34, lambda x, z, r: 0.5 + 0.40 * bands(x, z) + 0.75 * (r - 0.5),
         (0.20, 0.36))
    pale = [base._material("stone%d" % k, g, 0.9) for k, g in
            enumerate((0.34, 0.46, 0.60))]
    placed = []
    for _ in range(900):
        size = rng.choice((0.07, 0.09, 0.12, 0.12, 0.17, 0.24, 0.34))
        x, z = rng.uniform(0, WIDE), rng.uniform(0, DEEP)
        clear = all(math.hypot((x - a + WIDE / 2) % WIDE - WIDE / 2,
                               (z - b + DEEP / 2) % DEEP - DEEP / 2) > (size + s) * 1.7
                    for a, b, s in placed)
        if not clear or len(placed) >= 62:
            continue
        placed.append((x, z, size))
        turn, seed, grey = rng.uniform(0, math.tau), rng.random(), rng.choice(pale)
        shape = (rng.uniform(1.0, 1.45), 0.7, rng.uniform(0.62, 0.9))
        for ox in (-WIDE, 0, WIDE):
            for oz in (-DEEP, 0, DEEP):
                if not (-SPARE < x + ox < WIDE + SPARE
                        and -SPARE < z + oz < DEEP + SPARE):
                    continue
                bpy.ops.mesh.primitive_ico_sphere_add(
                    subdivisions=2 if size > 0.1 else 1, radius=size,
                    location=(x + ox - WIDE / 2,
                              -0.20 * lumps(x, z) - 0.05, z + oz))
                stone = bpy.context.active_object
                own = random.Random(seed)
                for vertex in stone.data.vertices:
                    vertex.co *= own.uniform(0.86, 1.10)
                stone.scale, stone.rotation_euler = shape, (0, turn % 0.9 - 0.45, 0)
                stone.data.materials.append(grey)
                base._flat_shade(stone)


# ------------------------------------------------- one wall for every zone
#
# In colour, 16 x 8 m, and everything in them repeats every WIDE by DEEP.

ZONE_WIDE, ZONE_DEEP = 16.0, 8.0


def across(a, b, size):
    """How far apart two places are, the short way round."""
    return (a - b + size / 2) % size - size / 2


def scattered(rng, count, sizes, gap):
    """Places for `count` round things, none of them touching."""
    placed = []
    for _ in range(4000):
        size = rng.choice(sizes)
        x, z = rng.uniform(0, WIDE), rng.uniform(0, DEEP)
        if len(placed) < count and all(
                math.hypot(across(x, a, WIDE), across(z, b, DEEP)) > (size + s) * gap
                for a, b, s in placed):
            placed.append((x, z, size))
    return placed


def earth(rng, earths, rocks, count, sizes):
    """Lumpy soil in soft level bands, with stones in it."""
    lumps, fine, bands = waves(rng, 9, 2, 6), waves(rng, 9, 9, 18), waves(rng, 6, 1, 3)
    last = len(earths) - 1

    def tone(x, z, r):
        level = 0.5 + 0.5 * math.sin(math.tau * (z / DEEP * 3 + 0.35 * bands(x, z)))
        return (0.15 + 0.62 * level + 0.40 * (r - 0.5)) * last
    wall(rng, 60, 34, lambda x, z, r: 0.18 * lumps(x, z) + 0.08 * fine(x, z) + 0.05 * r,
         0.34, tone, None, earths)
    for x, z, size in scattered(rng, count, sizes, 1.7):
        seed, turn = rng.random(), rng.uniform(-0.45, 0.45)
        shape, colour = (rng.uniform(1.0, 1.5), 0.7, rng.uniform(0.62, 0.9)), rng.choice(rocks)
        for ox in (-WIDE, 0, WIDE):
            for oz in (-DEEP, 0, DEEP):
                if abs(x + ox - WIDE / 2) > WIDE / 2 + SPARE \
                        or abs(z + oz - DEEP / 2) > DEEP / 2 + SPARE:
                    continue
                bpy.ops.mesh.primitive_ico_sphere_add(
                    subdivisions=2 if size > 0.14 else 1, radius=size,
                    location=(x + ox - WIDE / 2, -0.18 * lumps(x, z) - 0.04, z + oz))
                stone, own = bpy.context.active_object, random.Random(seed)
                for vertex in stone.data.vertices:
                    vertex.co *= own.uniform(0.86, 1.10)
                stone.scale, stone.rotation_euler = shape, (0, turn, 0)
                stone.data.materials.append(tinted(colour))
                base._flat_shade(stone)


def beds(rng, colours, order, count, tilt, wander, relief=0.16, seams=()):
    """Layers of rock. `tilt` is how many of them it climbs in one picture's
    width: none or all of them, or the far edge meets a different layer.
    `seams` are thin ones."""
    big, fine, wobble = waves(rng, 8, 1, 4), waves(rng, 8, 7, 15), waves(rng, 6, 1, 3)
    jut = [rng.uniform(-1, 1) for _ in range(count)]

    def bed(x, z):
        at = (z / DEEP * count + tilt * x / WIDE + wander * wobble(x, z)) % count
        return int(at) % count, at % 1.0

    def tone(x, z, r):
        k, through = bed(x, z)
        if k in seams and 0.42 < through + 0.1 * (r - 0.5) < 0.60:
            return len(colours) - 1
        return order[k] + (1 if r > 0.72 else 0)

    def proud(x, z, r):
        k, through = bed(x, z)
        return (0.26 * big(x, z) + 0.10 * fine(x, z) + relief * jut[k] * 0.6
                + relief * through + 0.10 * r)
    wall(rng, 56, 40, proud, 0.36, tone, None, colours)


def meadow(rng):
    earth(rng, ("5f452d", "6b4e33", "785a3b", "856544", "8f6e4c"),
          ("94887a", "a3968a", "84796c", "7a6a58"), 46, (0.09, 0.12, 0.17, 0.17, 0.26))


def forest(rng):
    earth(rng, ("3d2f22", "493828", "55422f", "614b35", "6e4d33"),
          ("6f6d62", "7c7a6e", "5f6650"), 40, (0.09, 0.13, 0.20, 0.32))


def cliffs(rng):
    beds(rng, ("7c3f2b", "8e4b32", "a35b3a", "b06a45", "c08455", "cb965f", "66352a", "744031"),
         (2, 0, 4, 2, 6, 3, 0, 4), 8, 0, 0.45)


def snowline(rng):
    beds(rng, ("4c5563", "566070", "606b7b", "6b7686", "78838f", "828d99", "c3d2df"),
         (2, 0, 3, 1, 4, 0, 2, 1, 3), 9, 9, 0.35, 0.20, (2, 6))


def glacier(rng):
    """Big clean facets, pale where the snow of one year lies on the last, and
    cracks wandering through all of it."""
    big, wobble = waves(rng, 8, 1, 4), waves(rng, 6, 1, 3)
    seeds = scattered(rng, 13, (1.0,), 1.05)

    def crack(x, z):
        near = sorted(math.hypot(across(x, a, WIDE), across(z, b, DEEP) * 1.25)
                      for a, b, _s in seeds)
        return near[1] - near[0]

    def tone(x, z, r):
        if crack(x, z) < 0.12 + 0.07 * wobble(x, z):
            return 0
        year = (z / DEEP * 5 + 0.5 * wobble(x, z)) % 1.0
        return 4 + (r > 0.6) if year > 0.80 else 1 + int(r * 2.99)
    wall(rng, 72, 40,
         lambda x, z, r: 0.34 * big(x, z) + 0.05 * r - (0.10 if crack(x, z) < 0.12 else 0),
         0.36, tone, None, ("2b678f", "4a93ba", "5199c0", "599fc5", "73b4d3", "7dbbd8"))


def storm(rng):
    """Columns of basalt, the way lava cracks when it cools slowly."""
    edges, x = [0.0], 0.0
    while x < WIDE - 1.35:
        x += rng.uniform(0.62, 1.15)
        edges.append(x)
    # Shifted, so that the picture's edge runs down the face of a column and not
    # along the groove between two.
    edges = [edge - 0.35 for edge in edges + [WIDE]]
    tones = ("424554", "4b4f5f", "55596b", "626779", "504c62")
    for k, (a, b) in enumerate(zip(edges, edges[1:])):
        out, cut, joints = rng.uniform(0.0, 0.14), (b - a) * 0.27, [rng.uniform(0, DEEP)]
        while joints[-1] < joints[0] + DEEP - 1.5:
            joints.append(joints[-1] + rng.uniform(0.55, 1.45))
        joints.append(joints[0] + DEEP)
        for low, high in zip(joints, joints[1:]):
            step, colour = out + rng.uniform(-0.07, 0.10), rng.choice(tones)
            slope = rng.uniform(-0.10, 0.10)
            for ox in (-WIDE, 0, WIDE):
                for oz in (-DEEP, 0, DEEP):
                    if b + ox < -SPARE or a + ox > WIDE + SPARE:
                        continue
                    line = ((a + ox, 0.20), (a + ox + cut, -step), (b + ox - cut, -step),
                            (b + ox, 0.20))
                    top = [(px - WIDE / 2, y, high + oz - 0.035 + slope * n)
                           for n, (px, y) in enumerate(line)]
                    low_points = [(px - WIDE / 2, y, low + oz + 0.035) for px, y in line]
                    mesh = bpy.data.meshes.new("column")
                    mesh.from_pydata(low_points + top + [
                        (line[0][0] - WIDE / 2, 0.20, high + oz - 0.02),
                        (line[3][0] - WIDE / 2, 0.20, high + oz - 0.02)], [],
                        [(n, n + 1, n + 5, n + 4) for n in range(3)] + [(4, 5, 6, 7, 9, 8)])
                    mesh.update()
                    obj = bpy.data.objects.new("column", mesh)
                    bpy.context.collection.objects.link(obj)
                    obj.data.materials.append(tinted(colour))
    back = bpy.data.meshes.new("back")
    back.from_pydata([(-WIDE, 0.25, -DEEP), (WIDE, 0.25, -DEEP), (WIDE, 0.25, 2 * DEEP),
                      (-WIDE, 0.25, 2 * DEEP)], [], [(0, 1, 2, 3)])
    obj = bpy.data.objects.new("back", back)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(tinted("3a3d4a"))


def clouds(rng):
    beds(rng, ("9c8465", "a88f6e", "b69c79", "c2a985", "cdb692", "d6c2a0", "e3bd5c"),
         (2, 0, 4, 1, 3, 0, 4, 2, 1, 3), 10, 0, 1.10, 0.10, (3, 8))


def space(rng):
    """Dust and stone full of round holes, as if it had once boiled."""
    big, fine = waves(rng, 8, 1, 4), waves(rng, 8, 8, 16)
    pits = scattered(rng, 34, (0.16, 0.22, 0.30, 0.45, 0.70), 1.35)

    def pit(x, z):
        """0 in the open, 1 on a rim, 2 and over down in the hole."""
        for a, b, r in pits:
            d = math.hypot(across(x, a, WIDE), across(z, b, DEEP)) / r
            if d < 1.25:
                return (1.0, r) if d > 0.85 else (3.0 - d, r)
        return 0.0, 0.0

    def proud(x, z, r):
        kind, size = pit(x, z)
        hole = 0.0 if kind == 0.0 else 0.14 * size if kind == 1.0 \
            else -0.50 * size * min(kind - 1.9, 1.0)
        return 0.22 * big(x, z) + 0.05 * fine(x, z) + 0.035 * r + hole

    def tone(x, z, r):
        kind, _size = pit(x, z)
        if kind >= 2.0:
            return 0
        return 4 if kind == 1.0 else 1 + int(r * 2.99)
    wall(rng, 100, 52, proud, 0.30, tone, None,
         ("322c36", "4a424c", "524954", "5a515c", "6a606b"))


TINTS = {}


def tinted(colour):
    if colour not in TINTS:
        material = base._material(colour, 0.5, 0.95)
        rgb = [(int(colour[i:i + 2], 16) / 255.0) ** 2.2 for i in (0, 2, 4)]
        material.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = \
            (*rgb, 1.0)
        TINTS[colour] = material
    return TINTS[colour]


ZONES = ("meadow", "forest", "cliffs", "snowline", "glacier", "storm", "clouds", "space")


def main() -> int:
    global WIDE, DEEP
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    if len(args) < 2 or args[0] not in ("soil",) + ZONES:
        print(__doc__)
        return 2
    if args[0] in ZONES:
        WIDE, DEEP = ZONE_WIDE, ZONE_DEEP
    base.clear_scene()
    base.build_camera_and_lights(WIDE, DEEP)
    for obj in [o for o in bpy.data.objects if o.type == "LIGHT"]:
        bpy.data.objects.remove(obj, do_unlink=True)
    sun("key", 3.3, 52.0, -42.0)
    sun("fill", 0.5, 80.0, 60.0, (0.80, 0.88, 1.0))
    world = bpy.data.worlds.new("sky")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.20, 0.21, 0.24, 1)
    bpy.context.scene.world = world
    base.configure_render(args[1], TILE)
    bpy.context.scene.view_settings.view_transform = "Standard"
    globals()[args[0]](random.Random(71 if args[0] == "soil" else args[0]))
    bpy.context.scene.render.filepath = os.path.join(args[1], "frame_00.png")
    bpy.ops.render.render(write_still=True)
    print("RENDERED %s  %s  %.1f x %.1f m" % (args[0], TILE, WIDE, DEEP))
    return 0


if __name__ == "__main__":
    sys.exit(main())
