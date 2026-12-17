#!/usr/bin/env python3
"""Put a dark edge round the rendered logo and crop it.

    python tools/pack_logo.py <raw.png> <out.png> [width]

The title stands in front of a bright sunset, and gold on orange is not a title.
"""

import sys

from PIL import Image, ImageChops, ImageDraw, ImageFilter

EDGE = (46, 28, 84)


def main() -> int:
    raw = Image.open(sys.argv[1]).convert("RGBA")
    width = int(sys.argv[3]) if len(sys.argv) > 3 else 1000
    thick = max(raw.width // 150, 3)
    alpha = Image.new("L", raw.size, 0)
    alpha.paste(raw.getchannel("A"))
    # Grown by drawing it again all the way round: a square filter would leave
    # square corners.
    grown = alpha.copy()
    for k in range(thick):
        grown = grown.filter(ImageFilter.MaxFilter(3) if k % 2 else ImageFilter.GaussianBlur(0.6))
        grown = ImageChops.lighter(grown, grown.filter(ImageFilter.MaxFilter(3)))
    grown = grown.filter(ImageFilter.GaussianBlur(1.2)).point(lambda v: min(max((v - 70) * 3, 0), 255))
    low = ImageChops.lighter(grown, ImageChops.offset(grown, 0, thick))
    # No peepholes between the letters: whatever the outside cannot reach is edge.
    outside = low.point(lambda v: 255 if v > 127 else 0)
    ImageDraw.floodfill(outside, (0, 0), 128)
    filled = outside.point(lambda v: 0 if v == 128 else 255)
    edge = Image.new("RGBA", raw.size, EDGE + (0,))
    edge.putalpha(ImageChops.lighter(low, filled.filter(ImageFilter.MinFilter(3))))
    edge.alpha_composite(raw)
    # The film leaves black behind the clear part, which would show as a rim.
    box = edge.getchannel("A").getbbox()
    out = edge.crop(box)
    out = out.resize((width, round(out.height * width / out.width)), Image.LANCZOS)
    out.save(sys.argv[2])
    print("wrote %s %dx%d" % (sys.argv[2], out.width, out.height))
    return 0


if __name__ == "__main__":
    sys.exit(main())
