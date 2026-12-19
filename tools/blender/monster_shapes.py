"""What the monsters are built from: lumps, snakes, slabs - and faces.

Used by monsters_low.py, monsters_high.py and make_monsters.py. Nothing here needs
Blender but its mathutils: a shape is points, facets and a colour to each facet.

A monster is a RIG of rigid PIECES: a body, and whatever the game turns by itself
(a wing, an arm, a jaw). And it has FACES: "calm", "blink", "hurt", "dead", and for
a boss "roar". What is made inside `with only("hurt")` shows with that face alone.

    with piece("arm_near", (0.4, 0, 0.8), move="swing", axis="nod", amp=8):
        snake(...)

MODELLED FACING US: metres, the ground at z = 0, its front towards -y, its sides
along x. make_monsters.py turns it to face the hero. x over 0 is then the side nearer
the camera, which looks down on it from in front: tops and backs matter, and what is
under a chin is never seen.

Facets are few near shades of a colour, dark to light from the bottom up.
"""

import math
import random
from contextlib import contextmanager

from mathutils import Matrix, Vector  # type: ignore

import grim

FACES = ("calm", "blink", "hurt", "dead", "roar")
INK = "241a2e"
WHITE = "fffef8"
TOOTH = ("f1e8d2", "fffaf0")
TONGUE = ("d9536b", "ee7486")
MAW = "4a1430"
GOLD = ("c98a1e", "e6ad30", "fbd04c", "ffe88f")
STEEL = ("66708a", "8d99b3", "b7c3d9", "dfe8f5")


class Rig:
    """One monster while it is being built."""

    def __init__(self, seed):
        self.rng = random.Random(seed)
        self.kind = seed
        self.pieces = {"body": {"pivot": Vector((0, 0, 0)), "parent": "", "move": "",
                                "shapes": []}}
        self.now = self.pieces["body"]
        self.name = "body"
        self.faces = None
        # Where the last face was put, and on which piece: an elite's crown goes there.
        self.top = None
        self.shift = lambda p: p


RIG = None
# How the beaten lie, by what the name of a piece begins with: arms flung up, feet
# apart. The second and third are turned about for the other side.
LIMP = {"arm": (-100, 28, 0), "head": (20, 0, 0), "neck": (-30, 0, 0), "foot": (-14, 24, 14),
        "leg": (-14, 20, 10), "wing": (-10, 24, 0), "cap": (-14, 0, 0), "tail": (0, 0, 0)}


def begin(seed):
    global RIG
    RIG = Rig(seed)
    return RIG


def rng():
    return RIG.rng


@contextmanager
def piece(name, pivot, parent="body", move="swing", axis="nod", amp=6.0, speed=1.0,
          phase=0.0, strike=0.0, limp=None):
    """`pivot` is where it turns, in the model's own metres. `parent` "" is for feet:
    they stay on the road when the body squashes. `axis` is "nod" (over 0 is forward
    and down), "roll" (over 0 is its top towards the camera) or "turn". How `move`
    and the rest are used is in scripts/game2d/monster_view.gd, at _move_piece().
    `strike` is how far it nods, in degrees, when it hits out; `limp` is how it is
    turned when it lies dead, in degrees as rot() takes them."""
    was = (RIG.now, RIG.name)
    if limp is None:
        side = (pivot[0] > 0) - (pivot[0] < 0)
        for start, way in LIMP.items():
            if name.startswith(start):
                limp = (way[0], way[1] * side, way[2] * side)
    RIG.pieces.setdefault(name, {
        "pivot": Vector(pivot), "parent": parent, "move": move, "axis": axis, "amp": amp,
        "speed": speed, "phase": phase, "strike": strike, "limp": limp or (0, 0, 0),
        "shapes": []})
    RIG.now, RIG.name = RIG.pieces[name], name
    yield
    RIG.now, RIG.name = was


@contextmanager
def moved(by=(0, 0, 0), turn=None, about=(0, 0, 0), grow=1.0):
    """All that is made inside is turned, and grown, `about` a point and then pushed. Not the
    pivots of pieces, and not where a Face thinks it is."""
    was = RIG.shift
    turn, by, about = turn or rot(), Vector(by), Vector(about)
    RIG.shift = lambda p: was(turn @ (p - about) * grow + about + by)
    yield
    RIG.shift = was


@contextmanager
def only(*faces):
    was = RIG.faces
    RIG.faces = faces
    yield
    RIG.faces = was


# --------------------------------------------------------------------- paint

class Paint:
    """`colours` from dark to light. `by` is "height", or "any" for a dapple.
    `glow` from 0 to 1 is how much it shines by itself."""

    def __init__(self, colours, glow=0.0, by="height"):
        self.colours = (colours,) if isinstance(colours, str) else tuple(colours)
        self.glow, self.by = glow, by


def lit(colours, glow=1.0, by="height"):
    return Paint(colours, glow, by)


def metal(colours=GOLD):
    return Paint(colours, 0.0, "any")


def _normal(a, b, c):
    return (b - a).cross(c - a)


def make(points, faces, paint, at=None, turn=None, picks=None, away_from=None):
    """Every shape ends here. Facets with more than three corners are cut up.
    `picks` says which colour each facet has. `away_from` is for what is not shut: a
    point its facets face away from. The rest are turned outwards by themselves."""
    if not isinstance(paint, Paint):
        paint = Paint(paint)
    points = [Vector(p) for p in points]
    if turn is not None:
        points = [turn @ p for p in points]
    if at is not None:
        points = [p + Vector(at) for p in points]
    points = [RIG.shift(p) for p in points]
    tris, marks = [], []
    for k, face in enumerate(faces):
        for n in range(1, len(face) - 1):
            tri = (face[0], face[n], face[n + 1])
            if _normal(points[tri[0]], points[tri[1]], points[tri[2]]).length > 1e-10:
                tris.append(tri)
                marks.append(k)
    if away_from is not None:
        hub = RIG.shift(Vector(away_from))
        tris = [t if _normal(*(points[i] for i in t)).dot(points[t[0]] - hub) > 0
                else (t[0], t[2], t[1]) for t in tris]
    count = len(paint.colours)
    low, high = min(p.z for p in points), max(p.z for p in points)
    colours = []
    for t, mark in zip(tris, marks):
        if picks is not None:
            pick = picks[mark] % count
        elif paint.by == "any" or count == 1:
            pick = RIG.rng.randrange(count)
        else:
            s = (sum(points[i].z for i in t) / 3 - low) / max(high - low, 1e-6)
            pick = int(s * count * 0.92 + RIG.rng.uniform(-0.55, 0.65))
        colours.append((paint.colours[min(max(pick, 0), count - 1)], paint.glow))
    RIG.now["shapes"].append({"points": points, "tris": tris, "colours": colours,
                              "faces": RIG.faces, "loose": away_from is not None})


# -------------------------------------------------------------------- shapes

def rot(x=0.0, y=0.0, z=0.0):
    """Degrees: x over 0 tips its top towards us (its front), y to the right, z turns
    it on the spot. In that order."""
    return (Matrix.Rotation(math.radians(z), 3, "Z") @ Matrix.Rotation(math.radians(y), 3, "Y")
            @ Matrix.Rotation(math.radians(x), 3, "X"))


def _ball(detail):
    """8, 20, 80 or 320 facets."""
    if detail == 0:
        points = [Vector(p) for p in ((1, 0, 0), (0, 1, 0), (-1, 0, 0), (0, -1, 0),
                                      (0, 0, 1), (0, 0, -1))]
        return points, [(n, (n + 1) % 4, 4) for n in range(4)] + [
            ((n + 1) % 4, n, 5) for n in range(4)]
    g = (1 + math.sqrt(5)) / 2
    points = [Vector(p).normalized() for p in (
        (-1, g, 0), (1, g, 0), (-1, -g, 0), (1, -g, 0), (0, -1, g), (0, 1, g),
        (0, -1, -g), (0, 1, -g), (g, 0, -1), (g, 0, 1), (-g, 0, -1), (-g, 0, 1))]
    faces = [(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4),
             (11, 10, 2), (10, 7, 6), (7, 1, 8), (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8),
             (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1)]
    for _ in range(detail - 1):
        seen, out = {}, []

        def mid(a, b):
            key = (min(a, b), max(a, b))
            if key not in seen:
                points.append(((points[a] + points[b]) / 2).normalized())
                seen[key] = len(points) - 1
            return seen[key]
        for a, b, c in faces:
            ab, bc, ca = mid(a, b), mid(b, c), mid(c, a)
            out += [(a, ab, ca), (b, bc, ab), (c, ca, bc), (ab, bc, ca)]
        faces = out
    return points, faces


def three(size):
    return (size,) * 3 if isinstance(size, (int, float)) else tuple(size)


def lump(at, size, paint, rough=0.05, detail=2, turn=None, shape=None):
    """A ball, or an egg if `size` is three numbers. `shape` may move each point
    of the unit ball before it is stretched."""
    size = three(size)
    points, faces = _ball(detail)
    out = []
    for p in points:
        if shape:
            p = Vector(shape(p))
        p = p * RIG.rng.uniform(1 - rough, 1 + rough)
        out.append((p.x * size[0], p.y * size[1], p.z * size[2]))
    make(out, faces, paint, at, turn)


def rock(at, size, paint, rough=0.13, detail=1, turn=None):
    lump(at, size, paint, rough, detail, turn)


def fluff(at, size, paint, count=34, long=0.30, wide=0.20, droop=0.1, rough=0.25, bare=None,
          detail=2):
    """A ball of fur: a lump with pointed tufts all over it, but not where
    `bare(way)` says so, which is where its face is."""
    size, at = Vector(three(size)), Vector(at)
    lump(at, size * 0.95, paint, 0.04, detail)
    for k in range(count):
        z = 1 - 2 * (k + 0.5) / count
        a, q = k * 2.39996, math.sqrt(1 - z * z)
        way = Vector((math.cos(a) * q, math.sin(a) * q, z))
        if z < -0.75 or (bare and bare(way)):
            continue
        foot = at + Vector((way.x * size.x, way.y * size.y, way.z * size.z)) * 0.84
        mean = (size.x + size.z) * 0.5
        spike(foot, foot + (way - Vector((0, 0, droop))).normalized() * mean * long
              * RIG.rng.uniform(1 - rough, 1 + rough) + way * mean * 0.12,
              mean * wide * RIG.rng.uniform(0.85, 1.15), paint)


def turned(rings, paint, at=(0, 0, 0), sides=10, deep=1.0, rough=0.04, lean=None, picks=None,
           wavy=0.0, turn=None, shut=True):
    """Turned on a lathe: `rings` is (z, radius) from the bottom up. `lean(z)` is how
    far each is pushed, (x, y); `wavy` makes the lowest rings run in drips."""
    points, faces = [], []
    for k, (z, r) in enumerate(rings):
        off = (k % 2) * 0.5
        push = lean(z) if lean else (0, 0)
        for n in range(sides):
            a = (n + off) * math.tau / sides
            q = r * RIG.rng.uniform(1 - rough, 1 + rough)
            if k < 2 and wavy:
                q *= 1.0 + wavy * (1 if n % 2 else -0.6)
            points.append((push[0] + math.cos(a) * q, push[1] + math.sin(a) * q * deep, z))
    marks = []
    for k in range(len(rings) - 1):
        for n in range(sides):
            m = (n + 1) % sides
            a, b, c, d = k * sides + n, k * sides + m, (k + 1) * sides + m, (k + 1) * sides + n
            faces += [(a, b, d), (b, c, d)] if k % 2 == 0 else [(a, b, c), (a, c, d)]
            marks += [picks[min(k, len(picks) - 1)] if picks else 0] * 2
    if shut:
        faces.append(tuple(range(sides))[::-1])
        faces.append(tuple((len(rings) - 1) * sides + n for n in range(sides)))
        marks += [marks[0], marks[-1]]
    make(points, faces, paint, at, turn, marks if picks is not None else None)


def curve(points, fine=3):
    """More points on a smooth line through `points`."""
    p = [Vector(q) for q in points]
    if fine <= 1:
        return p
    p = [p[0] * 2 - p[1]] + p + [p[-1] * 2 - p[-2]]
    out = []
    for k in range(1, len(p) - 2):
        for n in range(fine):
            t = n / fine
            out.append(0.5 * ((2 * p[k]) + (p[k + 1] - p[k - 1]) * t
                              + (2 * p[k - 1] - 5 * p[k] + 4 * p[k + 1] - p[k + 2]) * t * t
                              + (3 * p[k] - p[k - 1] - 3 * p[k + 1] + p[k + 2]) * t ** 3))
    out.append(p[-2])
    return out


def between(values, count):
    """`values` spread over `count` places."""
    if len(values) == 1:
        return list(values) * count
    out = []
    for k in range(count):
        s = k / max(count - 1, 1) * (len(values) - 1)
        i = min(int(s), len(values) - 2)
        out.append(values[i] + (values[i + 1] - values[i]) * (s - i))
    return out


def snake(points, radii, paint, sides=6, fine=2, rough=0.03, flat=1.0, bands=None):
    """A tube along a smooth line. `bands` paints it in rings: a colour to each."""
    path = curve(points, fine)
    radii = between(radii, len(path))
    out, faces, picks = [], [], []
    u = None
    for k, at in enumerate(path):
        along = (path[min(k + 1, len(path) - 1)] - path[max(k - 1, 0)]).normalized()
        if u is None:
            u = along.cross(Vector((0.13, 0.2, 1.0)))
            if u.length < 0.2:
                u = along.cross(Vector((1, 0, 0)))
        u = (u - along * u.dot(along)).normalized()
        v = along.cross(u)
        if radii[k] < 0.004 and k == len(path) - 1:
            out.append(at)
            break
        for n in range(sides):
            a = (n + (k % 2) * 0.5) * math.tau / sides
            q = radii[k] * RIG.rng.uniform(1 - rough, 1 + rough)
            out.append(at + u * math.cos(a) * q + v * math.sin(a) * q * flat)
    point = len(out) % sides == 1
    for k in range(len(path) - 1):
        for n in range(sides):
            m = (n + 1) % sides
            a, b = k * sides + n, k * sides + m
            if point and k == len(path) - 2:
                new = [(a, b, len(out) - 1)]
            else:
                c, d = (k + 1) * sides + m, (k + 1) * sides + n
                new = [(a, b, d), (b, c, d)] if k % 2 == 0 else [(a, b, c), (a, c, d)]
            faces += new
            picks += [bands[k % len(bands)] if bands else 0] * len(new)
    faces.append(tuple(range(sides))[::-1])
    picks.append(0)
    if not point:
        faces.append(tuple((len(path) - 1) * sides + n for n in range(sides)))
        picks.append(picks[-2])
    make(out, faces, paint, picks=picks if bands else None)


def rod(a, b, r, paint, end=None, sides=6):
    snake([a, b], [r, r if end is None else end], paint, sides, 1, 0.02)


def spike(a, b, r, paint, sides=4, bend=None):
    """A cone; `bend` is a push at its middle, which makes it a horn."""
    a, b = Vector(a), Vector(b)
    if bend is not None:
        snake([a, (a + b) * 0.5 + Vector(bend), b], [r, r * 0.68, 0.0], paint, max(sides, 5), 2)
        return
    along = (b - a).normalized()
    u = along.cross(Vector((0.1, 1, 0.05)))
    u = along.cross(Vector((1, 0, 0))).normalized() if u.length < 0.1 else u.normalized()
    v = along.cross(u)
    off = RIG.rng.uniform(0, 1)
    ring = [a + (u * math.cos((n + off) * math.tau / sides)
                 + v * math.sin((n + off) * math.tau / sides)) * r for n in range(sides)]
    make(ring + [b], [(n, (n + 1) % sides, sides) for n in range(sides)], paint,
         away_from=a + (b - a) * 0.1)


def crystal(a, b, r, paint, sides=5, blunt=0.7):
    """A prism that ends in a point."""
    a, b = Vector(a), Vector(b)
    along = (b - a).normalized()
    u = along.cross(Vector((0.2, 1, 0.1))).normalized()
    v = along.cross(u)
    points, faces, off = [], [], RIG.rng.uniform(0, 1)
    for s, q in ((0.0, 0.72), (blunt, 1.0)):
        for n in range(sides):
            t = (n + off) * math.tau / sides
            points.append(a + (b - a) * s + (u * math.cos(t) + v * math.sin(t)) * r * q)
    points.append(b)
    for n in range(sides):
        m = (n + 1) % sides
        faces += [(n, m, m + sides, n + sides), (n + sides, m + sides, 2 * sides)]
    faces.append(tuple(range(sides))[::-1])
    if not isinstance(paint, Paint):
        paint = Paint(paint, by="any")
    make(points, faces, paint)


def slab(outline, paint, at=(0, 0, 0), turn=None, swell=0.05, middle=None):
    """A thin shape drawn in (x, z), thickest in the `middle`, from where every corner
    must be in sight. Stands facing us; `turn` it. Wings, fins, stars, plates."""
    n = len(outline)
    mid = middle or (sum(p[0] for p in outline) / n, sum(p[1] for p in outline) / n)
    points = [(p[0], p[2] if len(p) > 2 else 0.0, p[1]) for p in outline]
    points += [(mid[0], -swell, mid[1]), (mid[0], swell, mid[1])]
    faces = []
    for k in range(n):
        m = (k + 1) % n
        faces += [(k, m, n), (m, k, n + 1)]
    make(points, faces, paint, at, turn)


def leaf(a, b, wide, paint, up=(0, 0, 1), curl=0.0, fold=0.12):
    """A pointed leaf or feather from a to b, lying so that its face is towards `up`.
    `curl` bows its middle that way."""
    a, b, up = Vector(a), Vector(b), Vector(up)
    along = b - a
    side = along.cross(up).normalized()
    up = side.cross(along).normalized()
    at = lambda s, w: a + along * s + side * w * wide * 0.5 + up * curl * 4 * s * (1 - s)
    points = [a, at(0.28, 0.9), at(0.62, 0.8), b, at(0.62, -0.8), at(0.28, -0.9),
              at(0.40, 0) + up * wide * fold, at(0.40, 0) - up * wide * fold * 0.4]
    faces = []
    for k in range(6):
        m = (k + 1) % 6
        faces += [(k, m, 6), (m, k, 7)]
    make(points, faces, paint)


def box(at, size, paint, turn=None, rough=0.0, taper=1.0):
    """`taper` is how wide its top is next to its foot."""
    points = [Vector(((i & 1) - 0.5, (i >> 1 & 1) - 0.5, (i >> 2) - 0.5)) for i in range(8)]
    points = [Vector((p.x * size[0] * (taper if p.z > 0 else 1),
                      p.y * size[1] * (taper if p.z > 0 else 1), p.z * size[2]))
              * RIG.rng.uniform(1 - rough, 1 + rough) for p in points]
    make(points, [(0, 1, 5, 4), (1, 3, 7, 5), (3, 2, 6, 7), (2, 0, 4, 6), (4, 5, 7, 6),
                  (0, 2, 3, 1)], paint, at, turn)


def hoop(at, radius, thick, paint, turn=None, sides=14, span=(0.0, 1.0), squash=1.0, flat=1.0,
         around=5):
    """A ring lying on the ground, or whichever way `turn` puts it; or a part of one."""
    whole = span == (0.0, 1.0)
    steps = sides if whole else max(int(sides * (span[1] - span[0])), 3)
    points, faces = [], []
    for k in range(steps + (0 if whole else 1)):
        a = (span[0] + (span[1] - span[0]) * k / steps) * math.tau
        for n in range(around):
            t = n * math.tau / around
            r = radius + math.cos(t) * thick
            points.append((math.cos(a) * r, math.sin(a) * r * squash, math.sin(t) * thick * flat))
    for k in range(steps):
        j = (k + 1) % steps if whole else k + 1
        for n in range(around):
            m = (n + 1) % around
            faces.append((k * around + n, j * around + n, j * around + m, k * around + m))
    if not whole:
        faces += [tuple(range(around)), tuple(steps * around + n for n in range(around))]
    make(points, faces, paint, at, turn)


def _across(way):
    """Two directions square to `way`: to the right, and up, as it faces us."""
    right = Vector((0, 0, 1)).cross(way)
    right = Vector((1, 0, 0)) if right.length < 1e-3 else right.normalized()
    up = way.cross(right).normalized()
    return right, (up if up.z >= 0 else -up)


def cap(at, r, way, half, paint, stretch=(1, 1, 1), sides=10, narrow=1.0, rings=None):
    """The part of a ball within `half` degrees of `way`. Eyes are made of these.
    `narrow` under 1 makes it a slit."""
    way = Vector(way).normalized()
    u, v = _across(way)
    rings = rings or max(round(half / 38), 1)
    points, faces = [way * r], []
    for k in range(1, rings + 1):
        t = math.radians(half) * k / rings
        for n in range(sides):
            a = n * math.tau / sides
            points.append((way * math.cos(t) + (u * math.cos(a) * narrow + v * math.sin(a))
                           * math.sin(t)).normalized() * r)
    for n in range(sides):
        m = (n + 1) % sides
        faces.append((0, 1 + n, 1 + m))
        for k in range(rings - 1):
            a, b = 1 + k * sides, 1 + (k + 1) * sides
            faces.append((a + n, b + n, b + m, a + m))
    points = [(p.x * stretch[0], p.y * stretch[1], p.z * stretch[2]) for p in points]
    make(points, faces, paint, at, away_from=at)


def crown(at, r, tall, paint=None, points=5, turn=None, gem="f0415c", band=0.35):
    """The kind a king has. Stands on `at`."""
    paint = paint or metal()
    sides = points * 2
    rings, faces = [[], [], []], []
    for k in range(sides):
        a = k * math.tau / sides - math.pi / 2
        way = Vector((math.cos(a), math.sin(a), 0))
        high = tall if k % 2 == 0 else tall * band
        rings[0].append(way * r)
        rings[1].append(way * r * (1.22 if k % 2 == 0 else 1.06) + Vector((0, 0, high)))
        rings[2].append(way * r * 0.84 + Vector((0, 0, 0.02)))
    for k in range(sides):
        m = (k + 1) % sides
        faces += [(k, m, sides + m, sides + k),
                  (sides + k, sides + m, 2 * sides + m, 2 * sides + k)]
    faces.append(tuple(2 * sides + k for k in range(sides)))
    faces.append(tuple(range(sides)))
    make(rings[0] + rings[1] + rings[2], faces, paint, at, turn)
    here, turn = Vector(at), turn or rot()
    for k in range(0, sides, 2):
        lump(here + turn @ rings[1][k], r * 0.14, paint, 0, 0)
        if gem:
            lump(here + turn @ (rings[0][k] * 1.09 + Vector((0, 0, tall * 0.30))), r * 0.15,
                 lit(gem, 0.5), 0, 0)


# --------------------------------------------------------------------- faces

class Face:
    """The front of an egg-shaped body. Features are placed in metres along its skin
    from the middle of the face, u to the right and v up. `el` tips it to the sky,
    which is where the camera is."""

    def __init__(self, at, size, skin, el=12.0, az=0.0):
        self.at, self.size = Vector(at), Vector(three(size))
        self.az, self.el, self.skin = math.radians(az), math.radians(el), skin
        RIG.top = (RIG.name, RIG.shift(self.at), self.size)

    def way(self, u, v):
        a = self.az + u / (self.size.x * 0.5 + self.size.y * 0.5)
        e = self.el + v / self.size.z
        return Vector((math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e)))

    def normal(self, u, v):
        w = self.way(u, v)
        return Vector((w.x / self.size.x, w.y / self.size.y, w.z / self.size.z)).normalized()

    def p(self, u, v, out=0.0):
        w = self.way(u, v)
        return self.at + Vector((w.x * self.size.x, w.y * self.size.y, w.z * self.size.z)) \
            + self.normal(u, v) * out

    def line(self, points, r, paint=INK, out=0.012):
        snake([self.p(u, v, out) for u, v in points], [r * 0.6, r, r, r * 0.6], paint, 4, 2, 0)

    def patch(self, outline, paint, out=0.025, rings=2):
        """A flat shape laid on the skin."""
        n = len(outline)
        mid = (sum(p[0] for p in outline) / n, sum(p[1] for p in outline) / n)
        points = [self.p(*mid, out)]
        for k in range(1, rings + 1):
            s = k / rings
            points += [self.p(mid[0] + (u - mid[0]) * s, mid[1] + (v - mid[1]) * s, out)
                       for u, v in outline]
        faces = []
        for i in range(n):
            j = (i + 1) % n
            faces.append((0, 1 + i, 1 + j))
            for k in range(rings - 1):
                a, b = 1 + k * n, 1 + (k + 1) * n
                faces.append((a + i, b + i, b + j, a + j))
        make(points, faces, paint, away_from=self.at)

    def oval(self, u, v, w, h, paint, out=0.025, count=10, rings=2):
        self.patch([(u + math.cos(k * math.tau / count) * w,
                     v + math.sin(k * math.tau / count) * h) for k in range(count)],
                   paint, out, rings)

    def tooth(self, u, v, wide, long, out=0.034, lean=0.0, paint=TOOTH):
        """Hangs down if `long` is under 0."""
        spike(self.p(u, v, out), self.p(u + lean, v + long, out * 1.4 + abs(long) * 0.1),
              wide, paint, 4)

    # ---- eyes

    def eye(self, u, v, r, side, iris="7a4a1e", lid=None, anger=22.0, shut=0.30, look=(0.0, 0.0),
            tall=1.12, white=WHITE, pupil=0.55, glow=0.35, deep=0.30, slit=1.0):
        """`side` is -1 for the one on the left and 1 for the right, 0 for an only eye.
        `anger` tips the lid down towards the nose; `shut` is how much of the eye it
        covers."""
        # `white`, `iris` and `glow` are from a kinder age: now it is a black hole
        # with something burning in it, of the colour grim.py gives the kind.
        fire = grim.monster(RIG.kind)[4]
        lid = lid or self.skin
        n = self.normal(u, v)
        at, stretch = self.p(u, v, -r * deep), (1.0, 1.0, tall * 0.92)
        right, up = _across(n)
        # Both look where the face does, not each its own way.
        gaze = (n + Vector((0, -0.8, 0.12)) + right * look[0] + up * look[1]).normalized()
        anger, shut, r = anger + 14.0, min(shut + 0.06, 0.42), r * 0.92
        for face, size, cover in (("calm", 1.0, shut), ("roar", 1.16, shut * 0.7)):
            with only(face):
                q = r * size
                cap(at, q, n, 112, "0c080c", stretch, 12, 1.0, 3)
                big = (46 if side == 0 else 27) * (1.0 if face == "calm" else 1.25)
                cap(at, q * 1.05, gaze, big * 1.5, grim.text(fire, tint=fire, share=0, sat=1.0, dark=0.30), stretch, 10)
                cap(at, q * 1.08, gaze, big, Paint(fire, 1.0), stretch, 10)
                if side == 0:
                    cap(at, q * 1.12, gaze, big * 0.66, "1a0808", stretch, 8, 0.24)
                tip = math.radians(anger if face == "calm" else anger * 1.25)
                lean = up * math.cos(tip) - right * math.sin(tip) * side
                cap(at, q * 1.18, lean + n * 0.30, 112 * cover + 8, lid, stretch, 10, 1.0, 2)
        with only("blink", "hurt"):
            cap(at, r * 1.04, n, 110, lid, stretch, 10, 1.0, 3)
        with only("dead"):  # the fire is out
            cap(at, r * 1.02, n, 112, "0c080c", stretch, 10, 1.0, 3)
        # A line that can be seen on the lid, whichever colour that is.
        lid = lid if isinstance(lid, Paint) else Paint(lid)
        shade = lid.colours[0]
        ink = INK if sum(int(shade[i:i + 2], 16) for i in (0, 2, 4)) > 330 else lit("ffeccb", 0.5)
        with only("blink"):
            self._stroke(at, r, n, stretch, ink, [(-0.62, 0.05), (0, -0.22), (0.62, 0.05)], 2)
        with only("hurt"):
            s = side or 1
            self._stroke(at, r, n, stretch, ink, [(0.55 * s, 0.52), (-0.45 * s, 0.04), (0.55 * s, -0.42)])
        return at

    @staticmethod
    def _stroke(at, r, n, stretch, ink, points, fine=1):
        right, up = _across(n)
        line = []
        for a, b in points:
            w = (n + right * a + up * b).normalized() * r * 1.09
            line.append(at + Vector((w.x * stretch[0], w.y * stretch[1], w.z * stretch[2])))
        if len(line) == 2:
            line.insert(1, at + (n * r * 1.16))
        snake(line, [r * 0.15, r * 0.18, r * 0.15], ink, 4, fine, 0)

    def brow(self, u, v, w, side, paint, r=0.03, tip=0.45, out=0.04):
        """A thick eyebrow, low at the nose; up in the middle when it hurts."""
        for faces, turn in ((("calm", "blink", "roar"), 1.0), (("hurt", "dead"), -0.8)):
            with only(*faces):
                snake([self.p(u - side * w, v - w * tip * turn, out), self.p(u, v + w * 0.12, out),
                       self.p(u + side * w, v + w * tip * 0.6 * turn, out)],
                      [r * 0.9, r * 1.1, r * 0.3], paint, 5, 2)

    # ---- mouths

    def grin(self, u, v, w, h, teeth=4, paint=MAW, faces=("calm", "blink"), lean=0.0,
             up=True, size=1.0):
        """Open, and full of teeth: a crescent, tipped by `lean`."""
        with only(*faces):
            top = [(-1.0, 0.45), (-0.5, 0.10), (0.0, 0.0), (0.5, 0.10), (1.0, 0.45)]
            low = [(0.72, -0.45), (0.35, -0.85), (-0.35, -0.85), (-0.72, -0.45)]
            self.patch([(u + a * w, v + b * h + a * lean) for a, b in top + low], paint)
            for k in range(teeth):
                s = (k + 0.5) / teeth * 2 - 1
                a = s * 0.84
                self.tooth(u + a * w, v + (0.34 * s * s + 0.06) * h + a * lean,
                           w / teeth * 0.75 * size, -h * 0.66 * size * (1.2 - 0.4 * s * s))
                if up and k < teeth - 1:
                    a = ((k + 1.0) / teeth * 2 - 1) * 0.62
                    self.tooth(u + a * w, v + (-0.90 + 1.0 * a * a) * h + a * lean,
                               w / teeth * 0.6 * size, h * 0.5 * size)

    def smirk(self, u, v, w, lean=0.03, tooth=0.0, r=0.018, faces=("calm", "blink"), glad=1.0):
        """A line, and one snaggle tooth if `tooth` is its length. `glad` under 0 sulks."""
        with only(*faces):
            self.line([(u - w, v + lean + w * 0.28 * glad), (u - w * 0.4, v - w * 0.08 * glad),
                       (u + w * 0.4, v - w * 0.08 * glad), (u + w, v - lean + w * 0.28 * glad)], r)
            if tooth:
                self.tooth(u + w * 0.42, v - w * 0.04 * glad, abs(tooth) * 0.42, tooth)

    def cry(self, u, v, w, h, teeth=0, paint=MAW):
        """Open in pain; and when it is dead, shut on its tongue."""
        with only("hurt"):
            self.patch([(u + math.cos(a) * w * (1 + 0.10 * math.sin(3 * a + 1)),
                         v + math.sin(a) * h * (1 + 0.10 * math.cos(2 * a)))
                        for a in (k * math.tau / 10 for k in range(10))], paint)
            self.oval(u + w * 0.05, v - h * 0.45, w * 0.60, h * 0.38, TONGUE, 0.034, 8, 1)
            for k in range(teeth):
                s = (k + 0.5) / teeth * 2 - 1
                self.tooth(u + s * w * 0.62, v + h * 0.84 * math.sqrt(1 - s * s * 0.5),
                           w / max(teeth, 2) * 0.55, -h * 0.42)
        with only("dead"):
            w = max(w, 0.07)
            self.line([(u - w, v), (u - w * 0.4, v + w * 0.25), (u + w * 0.4, v + w * 0.15),
                       (u + w, v - w * 0.15)], w * 0.16)
            self.oval(u + w * 0.35, v - w * 0.45, w * 0.36, w * 0.62, TONGUE, 0.03, 8, 1)

    def bellow(self, u, v, w, h, teeth=5, paint=MAW, size=1.0):
        """A boss with his mouth as wide as it goes."""
        with only("roar"):
            shape = [(-1.0, 0.45), (-0.55, 0.85), (0.0, 0.92), (0.55, 0.85), (1.0, 0.45),
                     (0.92, -0.35), (0.55, -0.88), (0.0, -1.0), (-0.55, -0.88), (-0.92, -0.35)]
            self.patch([(u + a * w, v + b * h) for a, b in shape], paint)
            self.oval(u, v - h * 0.50, w * 0.58, h * 0.36, TONGUE, 0.036, 8, 1)
            for k in range(teeth):
                s = (k + 0.5) / teeth * 2 - 1
                big = 1.35 if k in (0, teeth - 1) else 1.0
                self.tooth(u + s * w * 0.86, v + h * (0.86 - 0.30 * s * s),
                           w / teeth * 0.72 * size, -h * 0.46 * big * size)
                self.tooth(u + s * w * 0.74, v - h * (0.90 - 0.42 * s * s),
                           w / teeth * 0.64 * size, h * 0.36 * big * size)


def skull(at, size, eyes, bone=("8f8674", "b8ad96", "d8cfb8"), jaw=True, horns=0.0):
    """A dead man's head, with something still looking out of it. `size` is half its
    height; it looks towards -y."""
    at = Vector(at)
    lump(at + Vector((0, size * 0.10, size * 0.22)), (size * 0.86, size * 0.95, size * 0.80), bone, 0.04, 2)
    lump(at + Vector((0, -size * 0.42, -size * 0.22)), (size * 0.58, size * 0.46, size * 0.40), bone, 0.04, 1)
    for s in (-1, 1):
        hole = at + Vector((s * size * 0.35, -size * 0.66, size * 0.10))
        lump(hole, (size * 0.25, size * 0.22, size * 0.25), "0c080c", 0.05, 1)
        lump(hole + Vector((0, -size * 0.15, 0)), size * 0.115, lit(eyes, 1.0), 0.02, 1)
        # The brow over it, low at the nose.
        snake([hole + Vector((-s * size * 0.24, -size * 0.14, size * 0.12)), hole + Vector((0, -size * 0.18, size * 0.24)),
               hole + Vector((s * size * 0.26, -size * 0.02, size * 0.26))], [size * 0.07, size * 0.09, size * 0.05], bone, 5, 1)
        if horns:
            snake([at + Vector((s * size * 0.55, size * 0.1, size * 0.70)), at + Vector((s * size * 1.05, size * 0.15, size * (0.95 + horns * 0.3))),
                   at + Vector((s * size * 1.0, -size * 0.05, size * (1.05 + horns)))], [size * 0.16, size * 0.11, 0.01], ("3a332e", "5a5048"), 6, 2)
    spike(at + Vector((0, -size * 0.80, -size * 0.22)), at + Vector((0, -size * 0.86, size * 0.06)), size * 0.10, "0c080c", 3)
    for k in range(5):
        x = (k - 2) * size * 0.17
        spike(at + Vector((x, -size * 0.80 + abs(k - 2) * size * 0.05, -size * 0.42)),
              at + Vector((x, -size * 0.84 + abs(k - 2) * size * 0.05, -size * 0.68)), size * 0.08, bone[1:], 4)
    if jaw:
        for s in (-1, 1):
            snake([at + Vector((s * size * 0.60, -size * 0.05, -size * 0.30)), at + Vector((s * size * 0.46, -size * 0.40, -size * 0.84)),
                   at + Vector((0, -size * 0.70, -size * 0.95))], [size * 0.10, size * 0.12, size * 0.13], bone, 5, 1)
        for k in range(4):
            x = (k - 1.5) * size * 0.18
            spike(at + Vector((x, -size * 0.66, -size * 0.90)), at + Vector((x, -size * 0.70, -size * 0.66)), size * 0.06, bone[1:], 4)
