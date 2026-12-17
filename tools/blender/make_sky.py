"""Model what you can see from Space Ascent: the Earth, the Moon, a nebula.

    blender --background --python tools/blender/make_sky.py -- <outdir> [name ...]

Writes earth.png and nebula.png (1024 px) and moon.png (320 px), in colour.

They are shaded here rather than by a lamp, a face at a time, so that the
day can fade into the night over a set distance, and so that no cloud throws a
hard black shadow on the sea: those, in jagged steps, were what made the old
Earth look broken. Its coasts are cut THROUGH the facets along the shoreline
instead of following their edges.
"""

import math
import os
import sys

import bpy  # type: ignore  # provided by Blender, not pip
import numpy as np  # bundled with Blender

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_scatter as base  # noqa: E402

# The globe's radius as a share of the picture's width. The rest is its air.
# SkyView.EARTH_GLOBE is the same number.
EARTH_GLOBE = 0.42
# Right, away from us, up.
EARTH_LIGHT = np.array((-0.40, -0.52, 0.76))
EARTH_LIGHT = EARTH_LIGHT / np.linalg.norm(EARTH_LIGHT)
# Which way round it is: the longitude and latitude in the middle.
EARTH_FACES = (-8.0, 24.0)

# Coastlines, longitude and latitude, as few corners as will still be known.
LANDS = {
    "africa": [(-6, 35), (10, 37), (11, 33), (20, 31), (32, 31), (35, 27), (38, 20), (43, 12),
               (51, 12), (48, 5), (41, -2), (39, -8), (41, -15), (35, -20), (35, -25), (31, -30),
               (26, -34), (19, -35), (15, -27), (12, -17), (14, -9), (9, -1), (9, 4), (4, 6),
               (-4, 5), (-8, 4), (-13, 9), (-17, 14), (-17, 21), (-13, 27), (-9, 32)],
    "eurasia": [(-9, 37), (-9, 43), (-2, 44), (-1, 47), (-4, 48), (2, 51), (8, 54), (8, 57), (11, 54),
                (20, 55), (24, 59), (30, 60), (22, 61), (25, 65), (21, 65), (17, 61), (16, 57),
                (12, 56), (10, 59), (5, 59), (5, 62), (13, 66), (20, 70), (28, 71), (40, 67),
                (55, 68), (70, 73), (90, 76), (105, 77), (130, 72), (160, 70), (178, 66), (163, 60),
                (157, 52), (143, 59), (135, 54), (140, 46), (128, 40), (122, 39), (121, 30),
                (110, 20), (107, 11), (101, 13), (103, 2), (98, 9), (94, 17), (89, 22), (80, 14),
                (77, 8), (73, 18), (67, 25), (57, 26), (51, 29), (56, 25), (59, 22), (52, 16),
                (43, 13), (38, 22), (35, 28), (35, 36), (27, 37), (26, 40), (30, 41), (41, 41),
                (36, 46), (30, 46), (28, 42), (23, 40), (23, 37), (19, 42), (13, 45), (16, 41),
                (18, 40), (16, 38), (12, 42), (8, 44), (3, 42), (-1, 38), (-5, 36)],
    "britain": [(-5, 50), (1, 51), (0, 54), (-2, 57), (-5, 58.5), (-5, 55), (-3, 54)],
    "ireland": [(-10, 52), (-6, 52), (-6, 55), (-9, 54.5)],
    "iceland": [(-24, 65), (-18, 63.4), (-14, 65), (-18, 66.5), (-22, 66.3)],
    "greenland": [(-45, 60), (-40, 65), (-24, 70), (-20, 76), (-18, 81), (-35, 83.5), (-58, 82),
                  (-68, 77), (-55, 71), (-52, 65)],
    "madagascar": [(44, -17), (49, -12), (50, -16), (47, -25), (44, -23)],
    "south_america": [(-77, 8), (-72, 12), (-62, 10), (-52, 5), (-50, 0), (-40, -3), (-35, -7),
                      (-39, -15), (-41, -22), (-48, -26), (-54, -34), (-58, -38), (-65, -42),
                      (-68, -52), (-74, -50), (-73, -38), (-70, -20), (-76, -14), (-81, -5), (-79, 2)],
    "north_america": [(-97, 22), (-97, 28), (-84, 30), (-81, 25), (-80, 32), (-75, 37), (-70, 43),
                      (-60, 46), (-65, 50), (-56, 53), (-62, 58), (-70, 61), (-78, 62), (-77, 56),
                      (-80, 52), (-90, 57), (-94, 61), (-85, 69), (-110, 68), (-140, 70),
                      (-165, 68), (-165, 60), (-140, 59), (-125, 49), (-123, 38), (-110, 24),
                      (-100, 17), (-84, 9), (-83, 15), (-90, 21)],
}


def wobble(p, cells, seed):
    """Smooth noise in three dimensions, -1 to 1, at each of many points."""
    table = np.random.default_rng(seed).uniform(-1.0, 1.0, (32, 32, 32))
    q = np.asarray(p) * cells + 100.0
    i = np.floor(q).astype(int)
    f = q - i
    f = f * f * (3 - 2 * f)
    out = 0.0
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1):
                weight = np.abs(1 - dx - f[:, 0]) * np.abs(1 - dy - f[:, 1]) * np.abs(1 - dz - f[:, 2])
                out = out + weight * table[(i[:, 0] + dx) % 32, (i[:, 1] + dy) % 32, (i[:, 2] + dz) % 32]
    return out


def clumps(p, cells, seed, octaves=4):
    return sum(wobble(p, cells * 2 ** k, seed + k) * 0.5 ** k for k in range(octaves))


def rgb(hexed):
    return np.array([int(hexed[i:i + 2], 16) / 255.0 for i in (0, 2, 4)])


def ico(detail):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=detail, radius=1.0)
    obj = bpy.context.active_object
    points = np.array([v.co[:] for v in obj.data.vertices])
    faces = np.array([f.vertices[:] for f in obj.data.polygons])
    bpy.data.objects.remove(obj, do_unlink=True)
    return points / np.linalg.norm(points, axis=1, keepdims=True), faces


def to_map(p):
    """Longitude and latitude of points on the globe as it is turned here."""
    lon0, lat0 = (math.radians(a) for a in EARTH_FACES)
    # Undo the tip towards us, then read the angles off.
    y = p[:, 1] * math.cos(lat0) + p[:, 2] * math.sin(lat0)
    z = -p[:, 1] * math.sin(lat0) + p[:, 2] * math.cos(lat0)
    lon = np.degrees(np.arctan2(p[:, 0], -y) + lon0)
    return (lon + 180.0) % 360.0 - 180.0, np.degrees(np.arcsin(np.clip(z, -1, 1)))


def inland(p):
    """How far each point is from the nearest shore, in degrees: more than
    nought on land, less at sea."""
    lon, lat = to_map(p)
    # A little wander, so that no coast runs straight from corner to corner.
    lon = lon + 1.5 * wobble(p, 9.0, 61) + 0.8 * wobble(p, 19.0, 62)
    lat = lat + 1.3 * wobble(p, 9.0, 63) + 0.7 * wobble(p, 19.0, 64)
    best = (-69.0 - lat) + 2.0 * np.sin(np.radians(lon) * 5.0)  # Antarctica
    for corners in LANDS.values():
        inside = np.zeros(len(p), dtype=bool)
        near = np.full(len(p), 1e9)
        for k in range(len(corners)):
            (ax, ay), (bx, by) = corners[k], corners[(k + 1) % len(corners)]
            squash = np.cos(np.radians(np.clip(lat, -80, 80)))
            ex, ey = (bx - ax) * squash, by - ay
            px, py = (lon - ax) * squash, lat - ay
            t = np.clip((px * ex + py * ey) / (ex * ex + ey * ey + 1e-9), 0.0, 1.0)
            near = np.minimum(near, np.hypot(px - t * ex, py - t * ey))
            crosses = (ay > lat) != (by > lat)
            if by != ay:
                inside ^= crosses & (lon < (bx - ax) * (lat - ay) / (by - ay) + ax)
        best = np.maximum(best, np.where(inside, near, -near))
    return best


def daylight(n):
    return np.clip((n @ EARTH_LIGHT + 0.10) / 0.62, 0.0, 1.0) ** 0.85


def lay(tris, colours, alphas=None):
    """Triangles (n, 3, 3) that shine in the colours given at their corners."""
    n = len(tris)
    mesh = bpy.data.meshes.new("lay")
    mesh.vertices.add(n * 3)
    mesh.vertices.foreach_set("co", np.asarray(tris, dtype=float).reshape(-1))
    mesh.loops.add(n * 3)
    mesh.loops.foreach_set("vertex_index", np.arange(n * 3))
    mesh.polygons.add(n)
    mesh.polygons.foreach_set("loop_start", np.arange(n) * 3)
    mesh.update(calc_edges=True)
    colour = mesh.attributes.new("tint", "FLOAT_VECTOR", "CORNER")
    colour.data.foreach_set("vector", np.asarray(colours, dtype=float).reshape(-1))
    cover = mesh.attributes.new("cover", "FLOAT", "CORNER")
    cover.data.foreach_set(
        "value", (np.ones(n * 3) if alphas is None else np.asarray(alphas, dtype=float).reshape(-1)))
    obj = bpy.data.objects.new("lay", mesh)
    bpy.context.collection.objects.link(obj)
    material = bpy.data.materials.new("lay")
    material.use_nodes = True
    tree = material.node_tree
    tree.nodes.clear()
    tint = tree.nodes.new("ShaderNodeAttribute")
    tint.attribute_name = "tint"
    much = tree.nodes.new("ShaderNodeAttribute")
    much.attribute_name = "cover"
    shine = tree.nodes.new("ShaderNodeEmission")
    clear = tree.nodes.new("ShaderNodeBsdfTransparent")
    both = tree.nodes.new("ShaderNodeMixShader")
    out = tree.nodes.new("ShaderNodeOutputMaterial")
    tree.links.new(tint.outputs["Vector"], shine.inputs["Color"])
    tree.links.new(much.outputs["Fac"], both.inputs[0])
    tree.links.new(clear.outputs[0], both.inputs[1])
    tree.links.new(shine.outputs[0], both.inputs[2])
    tree.links.new(both.outputs[0], out.inputs["Surface"])
    obj.data.materials.append(material)
    return obj


def ashore(tris, inside):
    """Cut triangles along the shoreline and keep the land side of them."""
    kept = [tris[(inside > 0).all(axis=1)]]
    for tri, how in zip(tris[(inside > 0).any(1) & (inside <= 0).any(1)],
                        inside[(inside > 0).any(1) & (inside <= 0).any(1)]):
        ring = []
        for k in range(3):
            a, b = tri[k], tri[(k + 1) % 3]
            u, v = how[k], how[(k + 1) % 3]
            if u > 0:
                ring.append(a)
            if (u > 0) != (v > 0):
                ring.append(a + (b - a) * (u / (u - v)))
        for k in range(1, len(ring) - 1):
            kept.append(np.array([[ring[0], ring[k], ring[k + 1]]]))
    return np.concatenate(kept)


def cloud_cover(p):
    """Long streaks and swirls, 0 to 1."""
    warp = np.stack([clumps(p, 2.2, seed, 2) for seed in (70, 80, 90)], axis=1)
    q = (p + warp * 0.30) * (1.0, 1.0, 1.9)
    much = clumps(q, 3.6, 100, 5)
    return np.clip((much - 0.14) / 0.62, 0.0, 1.0)


def earth():
    rng = np.random.default_rng(5)
    points, faces = ico(6)
    front = (points[faces].mean(1)[:, 1] < 0.12)
    tris = points[faces][front]
    how = inland(points)[faces][front]
    night = rgb("0a1430")

    def lit(middle, flat, colour):
        day = daylight(0.45 * flat + 0.55 * middle)[:, None]
        shadow = 1.0 - 0.26 * cloud_cover(middle + EARTH_LIGHT * 0.030)[:, None]
        return night * (0.45 + 0.55 * colour) * (1 - day) + colour * shadow * (0.10 + 0.95 * day) * day ** 0.35

    # The sea, paler where it is shallow.
    middle = tris.mean(1)
    middle /= np.linalg.norm(middle, axis=1, keepdims=True)
    shore = how.mean(1)
    sea = rgb("1c5fa8") + (rgb("2f86c8") - rgb("1c5fa8")) * np.clip(
        0.5 + 0.8 * clumps(middle, 2.0, 11, 2), 0, 1)[:, None]
    sea = sea + (rgb("58b7d4") - sea) * (np.clip(1.0 + shore / 3.6, 0, 1) ** 1.5)[:, None]
    sea = sea * rng.uniform(0.965, 1.035, len(sea))[:, None]
    sea = lit(middle, middle, np.clip(sea, 0, 1))
    parts = [lay(tris, np.repeat(sea[:, None], 3, axis=1))]

    # The land, a little proud of it and faceted.
    land = ashore(tris, how)
    flat = land.reshape(-1, 3)
    up = 1.004 + 0.016 * np.clip(clumps(flat, 5.0, 21, 3) + 0.35, 0, 1) \
        * np.clip(inland(flat) / 5.0, 0, 1)
    land = (flat * up[:, None]).reshape(-1, 3, 3)
    middle = land.mean(1)
    middle /= np.linalg.norm(middle, axis=1, keepdims=True)
    face = np.cross(land[:, 1] - land[:, 0], land[:, 2] - land[:, 0])
    face /= np.maximum(np.linalg.norm(face, axis=1, keepdims=True), 1e-12)
    face = np.where((face * middle).sum(1, keepdims=True) < 0, -face, face)
    face = middle + (face - middle) * 2.2  # its hills, told a little tall
    face /= np.linalg.norm(face, axis=1, keepdims=True)
    lon, lat = to_map(middle)
    rough = clumps(middle, 4.0, 31, 3)
    at = np.abs(lat + 5.0 * rough)
    desert = np.clip(1.0 - np.abs(lat - 24.0 + 6.0 * rough) / 11.0, 0, 1) * ((lon > -19) & (lon < 62)) \
        + np.clip(1.0 - np.abs(lat + 24.0 + 5 * rough) / 7.0, 0, 1) * ((lon > 10) & (lon < 25)) \
        + np.clip(1.0 - np.abs(lat - 42.0 + 6 * rough) / 8.0, 0, 1) * (lon > 55)
    desert = np.clip(desert * 2.2, 0, 1)
    colour = np.where((at < 12)[:, None], rgb("2f8a4a"), np.where(
        (at < 50)[:, None], rgb("6fae56"), rgb("4f9264")))
    colour = np.where(((rough > 0.28) & (at > 12))[:, None], rgb("93b765"), colour)
    colour = colour + (np.where((rough > 0.1)[:, None], rgb("e6bf7c"), rgb("d9a866")) - colour) * desert[:, None]
    white = (at > 70) | ((lon < -18) & (lon > -70) & (lat > 60)) | (lat < -62)
    colour = np.where(white[:, None], rgb("eef6fb"), colour)
    colour = np.clip(colour * rng.uniform(0.95, 1.05, len(colour))[:, None], 0, 1)
    parts.append(lay(land, np.repeat(lit(middle, face, colour)[:, None], 3, axis=1)))

    # Towns, on the side where it is night.
    dark = np.where((daylight(middle) < 0.06) & ~white & (desert < 0.5))[0]
    towns = middle[rng.choice(dark, min(150, len(dark)), replace=False)] if len(dark) else middle[:0]
    for k, town in enumerate(towns):
        town = town + rng.normal(0, 0.004, 3)
        size = rng.choice((0.0032, 0.0045, 0.0068), p=(0.6, 0.3, 0.1))
        side = np.cross(town, (0, 0, 1.0))
        side /= np.linalg.norm(side)
        tall = np.cross(side, town)
        ring = [town * 1.024 + (side * math.cos(a) + tall * math.sin(a)) * size
                for a in np.arange(6) * math.tau / 6]
        glow = np.array([[ring[0], ring[j], ring[j + 1]] for j in range(1, 5)])
        parts.append(lay(glow, np.tile(rgb("ffd48a"), (4, 3, 1))))

    # The clouds: soft, so shaded smoothly and cut nowhere.
    points, faces = ico(8)
    faces = faces[points[faces].mean(1)[:, 1] < 0.05]
    cover = cloud_cover(points) * 0.94
    day = daylight(points)[:, None]
    thick = np.clip(cloud_cover(points) - cloud_cover(points - EARTH_LIGHT * 0.020), -0.6, 0.6)
    white = np.clip(rgb("f6fafd") * (0.86 + 0.34 * thick)[:, None], 0, 1)
    white = rgb("16223f") * (1 - day) + white * day
    # Seen edge-on they would stand off the globe as a torn rim.
    cover = cover * (0.35 + 0.65 * day[:, 0]) * np.clip(-points[:, 1] / 0.30, 0, 1)
    some = cover[faces].max(1) > 0.004
    parts.append(lay((points * 1.028)[faces][some], white[faces][some], cover[faces][some]))
    return parts


def air(path):
    """The thin blue line round the Earth, painted onto its picture: brightest
    where the sun is on it, and gone within a hand's breadth."""
    picture = bpy.data.images.load(path)
    picture.colorspace_settings.name = "Non-Color"
    size = picture.size[0]
    px = np.empty(size * size * 4, dtype=np.float32)
    picture.pixels.foreach_get(px)
    px = px.reshape(size, size, 4)
    x, z = np.meshgrid(np.arange(size) + 0.5, np.arange(size) + 0.5)
    x, z = (x / size - 0.5) / EARTH_GLOBE, (z / size - 0.5) / EARTH_GLOBE
    r = np.hypot(x, z)
    facing = np.clip((x * EARTH_LIGHT[0] + z * EARTH_LIGHT[2]) / np.maximum(r, 1e-6) / 0.86 * 0.62 + 0.42, 0.0, 1.0)
    inner = np.clip((r - 0.72) / 0.28, 0, 1) ** 2.4 * (r <= 1.03) * 0.72 * facing
    rim, sky = np.array((0.52, 0.82, 1.0)), np.array((0.30, 0.62, 1.0))
    px[:, :, :3] = px[:, :, :3] * (1 - inner[..., None]) + rim * inner[..., None]
    # Outside it: alpha that falls away, blue going to nothing before the edge
    # of the picture comes.
    out = np.clip(r - 1.0, 0, None)
    glow = (0.80 * np.exp(-out / 0.022) + 0.30 * np.exp(-out / 0.075)) * facing
    glow = glow * np.clip((0.5 / EARTH_GLOBE - r) / 0.10, 0, 1)
    a = px[:, :, 3]
    total = a + glow * (1 - a)
    blue = sky + (rim - sky) * np.exp(-out / 0.02)[..., None]
    px[:, :, :3] = (px[:, :, :3] * a[..., None] + blue * (glow * (1 - a))[..., None]) \
        / np.maximum(total, 1e-4)[..., None]
    px[:, :, 3] = total
    picture.pixels.foreach_set(np.clip(px, 0, 1).reshape(-1).astype(np.float32))
    picture.filepath_raw, picture.file_format = path, "PNG"
    picture.save()


def nebula():
    """A river of lit gas, cut into big soft facets like everything else, and
    as clear as it is faint so that it lies over any sky."""
    rng = np.random.default_rng(9)
    n = 76
    gx, gz = np.meshgrid(np.linspace(-1.1, 1.1, n + 1), np.linspace(-1.1, 1.1, n + 1))
    gx = gx + rng.uniform(-0.34, 0.34, gx.shape) * 2.2 / n
    gz = gz + rng.uniform(-0.34, 0.34, gz.shape) * 2.2 / n
    p = np.stack((gx, np.zeros_like(gx), gz), axis=-1)
    tris = np.concatenate((
        np.stack((p[:-1, :-1], p[:-1, 1:], p[1:, 1:]), 2).reshape(-1, 3, 3),
        np.stack((p[:-1, :-1], p[1:, 1:], p[1:, :-1]), 2).reshape(-1, 3, 3)))

    def look(q):
        flat = q.reshape(-1, 3)
        warp = np.stack([clumps(flat, 1.4, seed, 3) for seed in (41, 46, 51)], 1) * 0.36
        w = flat + warp
        # It runs from the lower left to the upper right.
        across = (w[:, 2] - w[:, 0] * 0.80 - 0.06) / 0.80
        body = np.exp(-across ** 2 * 1.7)
        much = np.clip(body * (0.58 + 0.72 * clumps(w, 2.6, 56, 5)), 0, 1)
        lane = np.clip(1.0 - np.abs(clumps(w, 1.5, 66, 3) - 0.02) / 0.13, 0, 1) * body
        hue = np.clip(0.5 + 0.9 * clumps(flat, 0.9, 76, 2), 0, 1)[:, None]
        colour = rgb("3350c8") * (1 - hue) + rgb("b04fb8") * hue
        heart = np.clip((much - 0.62) / 0.6, 0, 1)[:, None] * 0.8
        colour = colour * (1 - heart) + rgb("ff9fb4") * heart
        teal = np.clip(clumps(flat, 1.2, 86, 2) - 0.15, 0, 1)[:, None] * 0.9
        colour = colour * (1 - teal) + rgb("3fb7c4") * teal
        return colour.reshape(q.shape), (np.clip(much * (1.0 - 0.75 * lane), 0, 1) * 0.56).reshape(q.shape[:-1])
    smooth, cover = look(tris)
    flat, level = look(np.repeat(tris.mean(1, keepdims=True), 3, axis=1))
    return [lay(tris, smooth * 0.4 + flat * 0.6, cover * 0.4 + level * 0.6)]


def moon():
    """Craters pressed into a faceted ball, with the same soft dusk as the
    Earth: a lamp left its dark side a ragged black hole in the stars."""
    rng = np.random.default_rng(12)
    points, faces = ico(5)
    pits = rng.normal(0, 1, (54, 3))
    pits /= np.linalg.norm(pits, axis=1, keepdims=True)
    dip = np.zeros(len(points))
    floor = np.zeros(len(points))
    for pit, r in zip(pits, rng.choice((0.09, 0.12, 0.17, 0.25, 0.34), 54)):
        away = np.linalg.norm(points - pit, axis=1) / r
        dip += np.where(away < 1, -0.17 * r * (1 - away ** 2), 0)
        dip += np.where((away >= 1) & (away < 1.3), 0.12 * r * (1.3 - away), 0)
        floor = np.maximum(floor, np.clip(1.15 - away, 0, 1))
    tris = (points * (1.0 + dip)[:, None])[faces]
    middle = tris.mean(1)
    middle /= np.linalg.norm(middle, axis=1, keepdims=True)
    flat = np.cross(tris[:, 1] - tris[:, 0], tris[:, 2] - tris[:, 0])
    flat /= np.linalg.norm(flat, axis=1, keepdims=True)
    flat = np.where((flat * middle).sum(1, keepdims=True) < 0, -flat, flat)
    seas = np.clip(0.5 + 1.1 * clumps(middle, 1.6, 33, 3), 0, 1)[:, None]
    colour = rgb("8e8f9c") + (rgb("dcd7cc") - rgb("8e8f9c")) * seas
    colour = colour * (1.0 - 0.16 * floor[faces].mean(1))[:, None] \
        * rng.uniform(0.96, 1.04, len(middle))[:, None]
    day = daylight(0.62 * flat + 0.38 * middle)[:, None]
    shade = rgb("232743") * (0.6 + 0.4 * colour)
    colour = shade * (1 - day) + colour * day
    return [lay(tris, np.repeat(np.clip(colour, 0, 1)[:, None], 3, axis=1))]


def main() -> int:
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    if not args:
        print(__doc__)
        return 2
    wanted = args[1:] or ["earth", "nebula", "moon"]
    for name in wanted:
        base.clear_scene()
        span = {"earth": 1.0 / EARTH_GLOBE, "nebula": 2.0, "moon": 2.08}[name]
        base.build_camera_and_lights(span, 0.0)
        for obj in [o for o in bpy.data.objects if o.type == "LIGHT"]:
            bpy.data.objects.remove(obj, do_unlink=True)
        size = 320 if name == "moon" else 1024
        base.configure_render(args[0], (size, size))
        scene = bpy.context.scene
        # They bring their own colours and light, to be left just as they are.
        scene.view_settings.view_transform = "Raw"
        scene.cycles.use_denoising = False
        scene.cycles.transparent_max_bounces = 16
        globals()[name]()
        path = os.path.join(args[0], name + ".png")
        scene.render.filepath = path
        bpy.ops.render.render(write_still=True)
        if name == "earth":
            air(path)
        print("RENDERED", name, size)
    return 0


if __name__ == "__main__":
    sys.exit(main())
