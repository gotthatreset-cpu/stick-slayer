#!/usr/bin/env python3
"""Draw the soft half of the effects, and put all of them on one sheet.

    python tools/pack_fx.py <folder> assets/effects/fx.png scripts/game3d/fx_sheet.gd

<folder> is what tools/blender/make_fx.py and tools/fx_glyphs.gd filled. Writes
the sheet, and the script that knows where everything on it is. crown, horns and
book are shown large and seldom, so they go beside the sheet as files.

Everything drawn here is white, to be tinted.
"""

import json
import math
import os
import random
import sys

from PIL import Image, ImageChops, ImageDraw, ImageFilter

WIDE = 1024
GAP = 3


def smooth(a, b, x):
    t = min(max((x - a) / (b - a), 0.0), 1.0)
    return t * t * (3 - 2 * t)


def mask(wide, tall, how):
    """how(x, y) -> 0..1, both -1..1, y down."""
    data = bytearray(wide * tall)
    for j in range(tall):
        y = (j + 0.5) / tall * 2 - 1
        for i in range(wide):
            data[j * wide + i] = int(min(max(how((i + 0.5) / wide * 2 - 1, y), 0.0), 1.0) * 255 + 0.5)
    return white(Image.frombytes("L", (wide, tall), bytes(data)))


def white(alpha):
    out = Image.new("RGBA", alpha.size, (255, 255, 255, 0))
    out.putalpha(alpha)
    return out


def glow(x, y):
    r = math.hypot(x, y)
    return max(0.0, 1 - r) ** 2.2


def disc(x, y):
    return 1 - smooth(0.90, 0.97, math.hypot(x, y))


def ring(x, y):
    r = math.hypot(x, y)
    return smooth(0.80, 0.89, r) * (1 - smooth(0.91, 0.97, r)) + 0.22 * smooth(0.35, 0.88, r) * (r < 0.9)


def shock(x, y):
    """A wave of air: hard in front, trailing off behind."""
    r = math.hypot(x, y)
    return smooth(0.42, 0.92, r) ** 2.4 * (1 - smooth(0.93, 0.98, r))


def streak(x, y):
    """Flies to the right: a bright head and a long tail."""
    t = (x + 1) / 2
    body = 0.10 + 0.80 * t ** 0.7
    if t > 0.90:
        body *= math.sqrt(max(1 - ((t - 0.90) / 0.10) ** 2, 0.0))
    return (1 - smooth(body * 0.35, max(body, 0.02), abs(y))) * t ** 1.3


def beam(x, y):
    return (1 - abs(y)) ** 1.6 * smooth(-1.0, -0.6, x) * (1 - smooth(0.0, 1.0, x))


def wedge(x, y):
    """A ray of light from the left edge, wider and fainter to the right."""
    t = (x + 1) / 2
    return (1 - smooth(0.72, 1.0, abs(y) / max(t, 0.01))) * (1 - t) ** 1.2 if t > 0 else 0.0


def slash(power):
    def how(x, y):
        """A crescent, its back upwards: the trail of a blade."""
        # Circle through both ends of the box, bulging up.
        cy, r = 1.35, 1.62
        d = r - math.hypot(x * 1.18, (y * 0.94 - cy))
        along = x
        wide = 0.62 * max(1 - along * along, 0.0) ** 0.75 * (1.0 + 0.25 * along)
        if wide <= 0.01 or d < -0.06:
            return 0.0
        t = d / wide
        return smooth(-0.07, 0.03, d) * max(1 - t, 0.0) ** power * smooth(0.0, 0.16, 1 - abs(along))
    return how


def arc(x, y):
    """A slice of a sound: a bow of it, opening to the right."""
    r = math.hypot(x + 1.0, y * 0.95)
    a = abs(math.atan2(y * 0.95, x + 1.0))
    return smooth(1.45, 1.72, r) * (1 - smooth(1.78, 1.90, r)) * (1 - smooth(0.18, 0.52, a))


def flame(x, y):
    """Licks upwards."""
    t = (1 - y) / 2
    lean = 0.16 * math.sin(t * 5.0)
    body = 0.66 * math.sin(math.pi * min(t ** 0.62 + 0.05, 1.0)) ** 0.9
    return (1 - smooth(body * 0.55, body + 0.04, abs(x - lean * t))) * smooth(0.0, 0.10, 1 - t)


def swirl(x, y):
    """A curl of wind: a long tail, rolled up at its right end."""
    best = 0.0
    for k in range(90):
        t = k / 89
        if t < 0.5:
            s = t / 0.5
            px, py, w = -0.95 + 1.25 * s, 0.42 - 0.10 * math.sin(s * math.pi), 0.02 + 0.07 * s
        else:
            s = (t - 0.5) / 0.5
            a = math.pi / 2 - s * math.tau * 0.86
            rr = 0.46 - 0.26 * s
            px, py, w = 0.30 + math.cos(a) * rr * 0.9, -0.04 + math.sin(a) * rr, 0.09 - 0.05 * s
        d = math.hypot((x - px), (y - py))
        if d < w * 1.3:
            best = max(best, 1 - smooth(w * 0.7, w * 1.3, d))
    return best


def big(wide, tall, paint, blur=0.0, times=4):
    image = Image.new("L", (wide * times, tall * times), 0)
    paint(ImageDraw.Draw(image), wide * times, tall * times)
    if blur:
        image = image.filter(ImageFilter.GaussianBlur(blur * times))
    return image.resize((wide, tall), Image.LANCZOS)


def burst(seed, spikes, inner):
    """The shape a blow makes in a comic."""
    def paint(d, w, h):
        rng = random.Random(seed)
        points = []
        for k in range(spikes * 2):
            a = math.tau * k / (spikes * 2) + rng.uniform(-0.09, 0.09)
            r = (rng.uniform(0.74, 0.98) if k % 2 == 0 else inner * rng.uniform(0.85, 1.15)) * w / 2
            points.append((w / 2 + math.cos(a) * r, h / 2 + math.sin(a) * r))
        d.polygon(points, fill=255)
    return paint


def cracks(d, w, h):
    """Down into the ground from the middle of the top edge."""
    rng = random.Random(5)

    def crack(x, y, way, long, wide):
        steps = max(int(long / 62), 2)
        for k in range(steps):
            t = k / steps
            go = long / steps * rng.uniform(0.7, 1.3)
            bend = way + rng.uniform(-0.6, 0.6)
            nx, ny = x + math.sin(bend) * go, y + math.cos(bend) * go * 0.72
            a, b = wide * (1 - t) + 1.5, wide * (1 - t - 1 / steps) + 1.0
            s = math.atan2(ny - y, nx - x) + math.pi / 2
            d.polygon([(x + math.cos(s) * a, y + math.sin(s) * a), (nx + math.cos(s) * b, ny + math.sin(s) * b),
                       (nx - math.cos(s) * b, ny - math.sin(s) * b), (x - math.cos(s) * a, y - math.sin(s) * a)],
                      fill=255)
            d.ellipse((nx - b, ny - b, nx + b, ny + b), fill=255)
            if wide > 5 and 0 < k < steps - 1 and rng.random() < 0.30:
                crack(nx, ny, way + rng.choice((-1, 1)) * rng.uniform(0.5, 1.0), long * (1 - t) * 0.5, wide * 0.5)
            x, y = nx, ny

    for k in range(7):
        way = -1.46 + 2.92 * k / 6 + rng.uniform(-0.1, 0.1)
        crack(w / 2 + rng.uniform(-14, 14), 4, way, w * (0.40 + 0.10 * rng.random()) * (1.0 - 0.28 * (k % 2)),
              17 if k % 2 == 0 else 10)


def clock(d, w, h):
    m = w / 2
    d.ellipse((4, 4, w - 4, h - 4), fill=255)
    d.ellipse((4 + w * 0.055, 4 + w * 0.055, w - 4 - w * 0.055, h - 4 - w * 0.055), fill=46)
    for k in range(12):
        a = math.tau * k / 12
        long, wide = (0.15, 0.022) if k % 3 == 0 else (0.085, 0.014)
        c, s = math.cos(a), math.sin(a)
        p = [(0.415, -wide), (0.415, wide), (0.415 - long, wide), (0.415 - long, -wide)]
        d.polygon([(m + (x * c - y * s) * w, m + (x * s + y * c) * w) for x, y in p], fill=235)


def hand(d, w, h):
    """Points up; turns about the middle of the tile's foot."""
    d.polygon([(w * 0.5, 0), (w * 0.80, h * 0.20), (w * 0.62, h * 0.94), (w * 0.38, h * 0.94), (w * 0.20, h * 0.20)],
              fill=255)
    d.ellipse((w * 0.22, h - w * 0.56, w * 0.78, h), fill=255)


def bolt(seed):
    def paint(d, w, h):
        rng = random.Random(seed)
        points = [(0, h / 2)]
        for k in range(1, 9):
            points.append((w * k / 9, h * (0.5 + rng.uniform(0.16, 0.40) * (-1 if k % 2 else 1))))
        points.append((w, h / 2))
        for k in range(9):
            t = k / 9
            wide = int(h * 0.15 * (1 - 0.6 * t)) + 1
            d.line([points[k], points[k + 1]], fill=255, width=wide)
            x, y = points[k + 1]
            d.ellipse((x - wide / 2, y - wide / 2, x + wide / 2, y + wide / 2), fill=255)
    return paint


def glyphs(folder):
    """The letters: a dark edge all round, a darker lip under the face, as the
    buttons have, and the face itself a little brighter at the top."""
    info = json.load(open(os.path.join(folder, "glyphs", "glyphs.json")))
    edge = Image.open(os.path.join(folder, "glyphs", "glyphs_edge.png")).getchannel("A")
    fill = Image.open(os.path.join(folder, "glyphs", "glyphs_fill.png")).getchannel("A")
    tall = info["tall"]
    drop = 5
    fat = ImageChops.lighter(edge, ImageChops.offset(edge, 0, drop))
    under = ImageChops.offset(fill, 0, drop)
    # offset() goes round: what left at the foot must not come in at the top.
    fat.paste(0, (0, 0, fat.width, 3))
    under.paste(0, (0, 0, fat.width, 3))
    out = Image.new("RGBA", fill.size, (30, 14, 46, 0))
    out.putalpha(fat)
    lip = Image.new("RGBA", fill.size, (150, 140, 165, 255))
    out.paste(lip, (0, 0), under)
    face = Image.new("RGBA", fill.size)
    draw = ImageDraw.Draw(face)
    for y in range(fill.size[1]):
        t = min(max(((y % tall) - 14) / 58.0, 0.0), 1.0)
        v = int(255 - 46 * smooth(0.45, 1.0, t))
        draw.line((0, y, fill.size[0], y), fill=(v, v, min(v + 8, 255), 255))
    out.paste(face, (0, 0), fill)
    # The edge must stay whole where the lip was laid over it.
    return out, info


def shaded(image, strength):
    """More between the light facets and the dark than the lamps gave."""
    r, g, b, a = image.split()
    curve = [int(255 * (i / 255.0) ** strength) for i in range(256)]
    return Image.merge("RGBA", (r.point(curve), g.point(curve), b.point(curve), a))


def main() -> int:
    if len(sys.argv) < 4:
        print(__doc__)
        return 2
    folder, sheet_to, script_to = sys.argv[1:4]

    def made(name, size, strength=1.0):
        image = Image.open(os.path.join(folder, name + ".png")).convert("RGBA")
        image = image.resize((size, size), Image.LANCZOS)
        return shaded(image, strength) if strength != 1.0 else image

    cells = [("coin_%d" % k, made("coin_%d" % k, 96)) for k in range(8)]
    cells += [(n, made(n, 96)) for n in ("gem_red", "gem_green", "gem_blue", "stardust", "star5")]
    cells += [("chip_%d" % k, made("chip_%d" % k, 64, 1.9)) for k in range(3)]
    cells += [("leaf", made("leaf", 64, 1.5)), ("mote", made("mote", 64)),
              ("blade", made("blade", 192, 0.6))]
    cells += [
        ("dot", white(Image.new("L", (16, 16), 255))),
        ("glow", mask(128, 128, glow)), ("disc", mask(96, 96, disc)),
        ("ring", mask(192, 192, ring)), ("shock", mask(256, 256, shock)),
        ("streak", mask(128, 32, streak)), ("beam", mask(64, 64, beam)),
        ("wedge", mask(192, 64, wedge)),
        ("slash", mask(256, 112, slash(0.55))), ("slash_thin", mask(256, 112, slash(3.0))),
        ("arc", mask(96, 192, arc)), ("flame", mask(64, 96, flame)),
        ("swirl", mask(192, 128, swirl)),
        ("burst_0", white(big(160, 160, burst(4, 9, 0.50)))),
        ("burst_1", white(big(160, 160, burst(9, 7, 0.42)))),
        ("crack", white(big(384, 160, cracks))),
        ("crack_glow", white(big(384, 160, cracks, 5.0).point([min(i * 2, 255) for i in range(256)]))),
        ("clock", white(big(256, 256, clock))), ("hand", white(big(32, 128, hand))),
        ("bolt_0", white(big(256, 64, bolt(2)))), ("bolt_1", white(big(256, 64, bolt(7)))),
        ("puff_0", Image.open("assets/effects/puff.png").convert("RGBA").resize((96, 96), Image.LANCZOS)),
        ("puff_1", Image.open("assets/effects/puff_2.png").convert("RGBA").resize((96, 96), Image.LANCZOS)),
        ("sparkle", Image.open("assets/effects/sparkle.png").convert("RGBA")),
        ("glint", Image.open("assets/effects/glint.png").convert("RGBA")),
    ]

    letters, info = glyphs(folder)
    spots = {}
    x = y = row = 0
    for name, image in sorted(cells, key=lambda c: (-c[1].height, -c[1].width)):
        if x + image.width > WIDE:
            x, y, row = 0, y + row + GAP, 0
        spots[name] = (x, y)
        x += image.width + GAP
        row = max(row, image.height)
    top = y + row + GAP
    sheet = Image.new("RGBA", (WIDE, top + letters.height), (255, 255, 255, 0))
    for name, image in cells:
        sheet.paste(image, spots[name])
    sheet.paste(letters, (0, top))
    sheet.save(sheet_to)

    tall = float(sheet.height)
    lines = ["class_name FxSheet", "extends RefCounted",
             "## Where everything on assets/effects/fx.png is. WRITTEN BY tools/pack_fx.py:",
             "## change that, and run it again.", "",
             "const SHEET: Texture2D = preload(\"res://assets/effects/fx.png\")", "", "enum {"]
    lines += ["\t%s," % name.upper() for name, _i in cells]
    lines += ["}", "", "## Share of the sheet: left, top, wide, tall. In the order above.",
              "const PLACES: Array[Rect2] = ["]
    for name, image in cells:
        # Half a pixel in, so that a neighbour never bleeds over.
        px, py = spots[name]
        lines.append("\tRect2(%.6f, %.6f, %.6f, %.6f)," % (
            (px + 0.5) / WIDE, (py + 0.5) / tall, (image.width - 1) / WIDE, (image.height - 1) / tall))
    lines += ["]", "",
              "## The letters were drawn this large; a letter's box is so much taller, and",
              "## begins so far to the left of where the letter does.",
              "const LETTER_SIZE := %.1f" % info["size"], "const LETTER_TALL := %.1f" % info["tall"],
              "const LETTER_PAD := %.1f" % info["pad"],
              "## Letter -> its place on the sheet, how wide that is, and how far on the next starts.",
              "const LETTERS: Dictionary = {"]
    for letter, (px, py, wide, along) in info["at"].items():
        lines.append("\t\"%s\": [Rect2(%.6f, %.6f, %.6f, %.6f), %.1f, %.2f]," % (
            letter, px / WIDE, (py + top) / tall, wide / WIDE, info["tall"] / tall, wide, along))
    lines += ["}", ""]
    open(script_to, "w", newline="\n").write("\n".join(lines))
    for name in ("crown", "horns", "book"):
        Image.open(os.path.join(folder, name + ".png")).save(
            os.path.join(os.path.dirname(sheet_to), name + ".png"))
    print("sheet %dx%d, %d pictures, %d letters" % (*sheet.size, len(cells), len(info["at"])))
    return 0


if __name__ == "__main__":
    sys.exit(main())
