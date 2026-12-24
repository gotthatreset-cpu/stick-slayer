"""Puts a sky behind make_app_icon.py's render and writes every icon.

    python tools/pack_app_icon.py <render.png>

All of them opaque: the App Store refuses an icon with an alpha channel.
"""

import math
import os
import random
import sys

from PIL import Image, ImageDraw, ImageFilter

SIZES = (1024, 180, 167, 152, 120, 87, 80, 76, 60, 58, 40)
SKY = ((0.0, (10, 6, 12)), (0.45, (48, 10, 16)), (0.75, (120, 22, 20)), (1.0, (190, 64, 28)))
SUN = (0.40, 0.30)    # behind his raised sword
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def sky(size):
    strip = Image.new("RGB", (1, size))
    for y in range(size):
        t = y / (size - 1)
        for (a, low), (b, high) in zip(SKY, SKY[1:]):
            if a <= t <= b:
                k = (t - a) / (b - a)
                strip.putpixel((0, y), tuple(round(p + (q - p) * k) for p, q in zip(low, high)))
                break
    back = strip.resize((size, size))

    rays = Image.new("L", (size, size), 0)
    draw = ImageDraw.Draw(rays)
    cx, cy = SUN[0] * size, SUN[1] * size
    for k in range(14):
        a = k * math.tau / 14 + 0.1
        half = math.tau / 56
        draw.polygon([(cx, cy)] + [
            (cx + math.cos(a + s) * size * 1.6, cy + math.sin(a + s) * size * 1.6)
            for s in (-half, half)], fill=46)
    back.paste((150, 34, 24), mask=rays.filter(ImageFilter.GaussianBlur(size / 300)))

    glow = Image.new("L", (size, size), 0)
    r = size * 0.36
    ImageDraw.Draw(glow).ellipse((cx - r, cy - r, cx + r, cy + r), fill=150)
    back.paste((226, 70, 36), mask=glow.filter(ImageFilter.GaussianBlur(size * 0.10)))

    far = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    rng = random.Random(5)
    for base, tall, colour in ((0.80, 0.30, (58, 16, 18)), (0.92, 0.24, (24, 10, 14))):
        line = [(0, size)]
        x = -0.08
        while x < 1.1:
            line.append((x * size, (base - rng.uniform(0.5, 1.0) * tall) * size))
            x += rng.uniform(0.09, 0.14)
            line.append((x * size, (base - rng.uniform(0.0, 0.25) * tall) * size))
            x += rng.uniform(0.09, 0.14)
        ImageDraw.Draw(far).polygon(line + [(size, size)], fill=colour + (255,))
    back.paste(far, mask=far)
    return back


def android(whole):
    """The launcher cuts a circle or a drop out of the middle two thirds: the
    whole picture has to fit there, on something that goes on past its edge."""
    back = whole.resize((560, 560), Image.LANCZOS).filter(ImageFilter.GaussianBlur(26)).crop((64, 64, 496, 496))
    front = back.convert("RGBA")
    front.paste(whole.resize((304, 304), Image.LANCZOS), (64, 64))
    folder = os.path.join(ROOT, "assets", "icons")
    whole.resize((192, 192), Image.LANCZOS).save(os.path.join(folder, "android_192.png"))
    front.save(os.path.join(folder, "android_front.png"))
    back.save(os.path.join(folder, "android_back.png"))


def main() -> int:
    front = Image.open(sys.argv[1]).convert("RGBA")
    whole = sky(front.width)
    whole.paste(front, mask=front)
    if whole.width != 1024:
        whole = whole.resize((1024, 1024), Image.LANCZOS)
    folder = os.path.join(ROOT, "assets", "icons")
    for size in SIZES:
        small = whole.resize((size, size), Image.LANCZOS)
        if size <= 180:
            small = small.filter(ImageFilter.UnsharpMask(0.8, 70, 0))
        small.save(os.path.join(folder, "icon_%d.png" % size))
    android(whole.convert("RGB"))
    whole.resize((256, 256), Image.LANCZOS).save(os.path.join(ROOT, "icon.png"))
    whole.convert("RGBA").save(
        os.path.join(folder, "icon.ico"), sizes=[(s, s) for s in (16, 32, 48, 64, 128, 256)])
    print("wrote", len(SIZES) + 2, "icons")
    return 0


if __name__ == "__main__":
    sys.exit(main())
