#!/usr/bin/env python3
"""Lay the pictures of his gear out on one sheet.

    python tools/blender/pack_gear_icons.py <dir> assets/sprites/gear_icons.png

Nine columns of 176 px: the eight looks, then the dark shape of an empty slot.
Nine rows: the eight slots in the order of data/gear.json, then the hats bought
with Stardust. scripts/ui/gear_icons.gd knows the same. Each gets a soft dark
edge here, so that silver still shows on a pale button.
"""
import os
import sys

from PIL import Image, ImageChops, ImageFilter

TILE, EDGE = 176, (38, 20, 66)
folder, out = sys.argv[1], sys.argv[2]
sheet = Image.new("RGBA", (TILE * 9, TILE * 9), (0, 0, 0, 0))


def edged(picture, strength=0.85):
    alpha = picture.getchannel("A")
    wide = alpha.filter(ImageFilter.MaxFilter(7)).filter(ImageFilter.GaussianBlur(1.4))
    under = Image.new("RGBA", picture.size, EDGE + (0,))
    under.putalpha(wide.point(lambda a: int(a * strength)))
    return Image.alpha_composite(under, picture)


for row in range(9):
    for look in range(8):
        path = os.path.join(folder, "icon_%d_%d.png" % (row, look))
        if not os.path.exists(path):
            print("missing", path)
            continue
        picture = edged(Image.open(path).convert("RGBA"))
        sheet.paste(picture, (look * TILE, row * TILE))
    # Nothing there yet: the shape of the iron one, dark, with a paler rim.
    path = os.path.join(folder, "icon_%d_2.png" % row)
    if os.path.exists(path):
        alpha = Image.open(path).convert("RGBA").getchannel("A")
        inner = alpha.filter(ImageFilter.MinFilter(7))
        rim = ImageChops.subtract(alpha, inner)
        shape = Image.new("RGBA", (TILE, TILE), (30, 18, 58, 0))
        shape.putalpha(alpha.point(lambda a: int(a * 0.55)))
        line = Image.new("RGBA", (TILE, TILE), (170, 140, 235, 0))
        line.putalpha(rim.point(lambda a: int(a * 0.55)))
        sheet.paste(Image.alpha_composite(shape, line), (8 * TILE, row * TILE))
sheet.save(out)
print("wrote", out, sheet.size)
