#!/usr/bin/env python3
"""Pack one zone's pictures into its sheet.

    python tools/blender/pack_hillside.py <framedir> <out.png>

Four 256 px squares by four. Pictures go in the order of their names, which
make_hillside.py numbers from data/hillside.json; the camp is two squares wide
and always has the last two. hillside.gd reads the same layout.

Says which pictures run off their square, because a clipped one is hard to see
once it is small. Off the bottom is right: that is the ground. What is buried
must touch nothing, and roots only the top.
"""

import os
import sys

from PIL import Image

TILE, COLUMNS, CAMP_SLOT = 256, 4, 14


def main() -> int:
    if len(sys.argv) < 3:
        print(__doc__)
        return 2
    folder, out = sys.argv[1], sys.argv[2]
    names = sorted(n for n in os.listdir(folder) if n[:2].isdigit())
    if len(names) > CAMP_SLOT:
        print("%d at most, and there are %d" % (CAMP_SLOT, len(names)))
        return 1
    sheet = Image.new("RGBA", (TILE * COLUMNS, TILE * COLUMNS), (0, 0, 0, 0))
    for name in names + ["camp.png"]:
        picture = Image.open(os.path.join(folder, name)).convert("RGBA")
        slot = CAMP_SLOT if name == "camp.png" else int(name[:2])
        wanted = (TILE * 2 if slot == CAMP_SLOT else TILE, TILE)
        if picture.size != wanted:
            print("%s is %s, expected %s" % (name, picture.size, wanted))
            return 1
        box = picture.getchannel("A").getbbox()
        if box is None:
            print("%s is empty" % name)
            return 1
        edges = "".join(k if t else "-" for k, t in zip("LRTB", (
            box[0] == 0, box[2] == picture.width, box[1] == 0,
            box[3] == picture.height)))
        print("  %-22s %s  %dx%d" % (name, edges, box[2] - box[0], box[3] - box[1]))
        sheet.paste(picture, (slot % COLUMNS * TILE, slot // COLUMNS * TILE))
    os.makedirs(os.path.dirname(out) or ".", exist_ok=True)
    sheet.save(out, optimize=True)
    print("wrote %s" % out)
    return 0


if __name__ == "__main__":
    sys.exit(main())
