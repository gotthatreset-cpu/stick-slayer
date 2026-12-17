#!/usr/bin/env python3
"""Store make_backdrop.py's renders as grey and alpha, and check that they loop.

    python tools/blender/pack_strip.py <framedir> <outdir>

Two channels instead of four is half the memory on the phone. The engine reads
the greys as two materials (see make_backdrop.py), so nothing here may touch
them.
"""

import os
import sys

from PIL import Image, ImageChops, ImageStat


def main() -> int:
    if len(sys.argv) < 3:
        print(__doc__)
        return 2
    framedir, out = sys.argv[1], sys.argv[2]
    os.makedirs(out, exist_ok=True)
    rows = []
    for name in sorted(n for n in os.listdir(framedir) if n.endswith(".png")):
        picture = Image.open(os.path.join(framedir, name)).convert("RGBA")
        alpha = picture.getchannel("A")
        if alpha.getextrema()[0] != 0:
            print("%s has no transparent pixels: film_transparent was off" % name)
            return 1
        wide, tall = picture.size
        shifted = ImageChops.offset(alpha, 1, 0)
        steps = ImageStat.Stat(ImageChops.difference(alpha, shifted)).mean[0]
        ends = ImageStat.Stat(
            ImageChops.difference(alpha, shifted).crop((0, 0, 1, tall))).mean[0]
        print("%-14s starts %d down, the loop closes to %.2f (%.2f is usual)"
              % (name, alpha.point(lambda v: 255 * (v > 8)).getbbox()[1], ends, steps))
        grey = Image.merge("LA", (picture.getchannel("R"), alpha))
        if name.startswith("clouds_"):
            rows.append(grey)
        else:
            grey.save(os.path.join(out, name), optimize=True)
    if rows:
        # The floating clouds go on one sheet, beside the folder.
        wide, tall = rows[0].size
        sheet = Image.new("LA", (wide, tall * len(rows)))
        for k, row in enumerate(rows):
            sheet.paste(row, (0, k * tall))
        where = os.path.join(os.path.dirname(os.path.normpath(out)), "clouds.png")
        sheet.save(where, optimize=True)
        solid = sheet.getchannel("A").point(lambda v: 255 * (v > 200))
        stat = ImageStat.Stat(sheet.getchannel("L"), solid)
        print("%s  CLOUD_MEAN = %.3f  CLOUD_PEAK = %.3f"
              % (where, stat.mean[0] / 255.0, stat.extrema[0][1] / 255.0))
    return 0


if __name__ == "__main__":
    sys.exit(main())
