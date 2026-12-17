#!/usr/bin/env python3
"""Put the monsters' portraits in one picture.

    python tools/blender/pack_monsters.py <dir with kind.png from make_monsters.py>

Writes assets/models/monsters/portraits.png, 192 px squares, seven to a row, and in
data/monster_rigs.json which square is whose ("portrait"). monster_view.gd reads both.
"""

import json
import os
import sys

from PIL import Image

TILE, COLUMNS = 192, 7
HOUSE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")


def main() -> int:
    if len(sys.argv) < 2:
        print(__doc__)
        return 2
    with open(os.path.join(HOUSE, "data", "monsters.json"), encoding="utf-8") as file:
        kinds = list(json.load(file)["monsters"])
    path = os.path.join(HOUSE, "data", "monster_rigs.json")
    with open(path, encoding="utf-8") as file:
        rigs = json.load(file)
    rows = -(-len(kinds) // COLUMNS)
    sheet = Image.new("RGBA", (TILE * COLUMNS, TILE * rows), (0, 0, 0, 0))
    for k, kind in enumerate(kinds):
        picture = Image.open(os.path.join(sys.argv[1], kind + ".png")).convert("RGBA")
        if picture.size != (TILE, TILE):
            print("%s is %s" % (kind, picture.size))
            return 1
        sheet.paste(picture, (k % COLUMNS * TILE, k // COLUMNS * TILE))
        rigs[kind]["portrait"] = k
    sheet.save(os.path.join(HOUSE, "assets", "models", "monsters", "portraits.png"), optimize=True)
    with open(path, "w", encoding="utf-8", newline="\n") as file:
        lines = ["\t%s: %s" % (json.dumps(k), json.dumps(v)) for k, v in sorted(rigs.items())]
        file.write("{\n" + ",\n".join(lines) + "\n}\n")
    print("packed %d" % len(kinds))
    return 0


if __name__ == "__main__":
    sys.exit(main())
