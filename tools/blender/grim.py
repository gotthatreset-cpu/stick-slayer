"""How dark the world is. Every script that writes a model sends its colours through
here, so that one table decides the mood of the whole game:

    grim("7ed957", tint="3f5a34", share=0.45, sat=0.5, dark=0.62) -> (r, g, b), 0 to 1, sRGB

What shines is never sent: lamps, eyes and embers are all that is bright.
"""

import colorsys


def rgb(colour):
    if isinstance(colour, str):
        colour = colour.lstrip("#")
        return tuple(int(colour[i:i + 2], 16) / 255 for i in (0, 2, 4))
    return tuple(colour[:3])


def grim(colour, tint="3a3440", share=0.35, sat=0.6, dark=0.62, lift=0.0):
    """Less of its own colour, some of `tint`'s, and darker: the light parts most,
    so that shapes stay readable and nothing looks like a sweet."""
    r, g, b = rgb(colour)
    h, s, v = colorsys.rgb_to_hsv(r, g, b)
    r, g, b = colorsys.hsv_to_rgb(h, s * sat, v)
    light = 0.3 * r + 0.59 * g + 0.11 * b
    t = rgb(tint)
    most = max(max(t), 0.01)
    toned = [min(c / most * light, 1.0) for c in t]
    mixed = [a + (c - a) * share for a, c in zip((r, g, b), toned)]
    return tuple(min(max(c * dark + lift, 0.0), 1.0) for c in mixed)


def text(colour, **how):
    return "".join("%02x" % round(c * 255) for c in grim(colour, **how))


# kind: (what it has gone towards, how far, how much of its colour is left, how dark, its eyes)
MONSTERS = {
    "": ("4a4450", 0.40, 0.60, 0.66, "ff3a1e"),
    "chest": ("5a4030", 0.35, 0.62, 0.66, "ff5a1e"),
    "slime": ("4e6a2c", 0.40, 0.70, 0.60, "e8ff5a"),
    "puffling": ("2e2a34", 0.85, 0.35, 0.40, "ff2a1a"),
    "thornback": ("4a3a34", 0.40, 0.55, 0.60, "ff4a1e"),
    "king_slime": ("4a5a26", 0.45, 0.70, 0.56, "ffd23a"),
    "old_stump": ("4a4038", 0.45, 0.55, 0.62, "ff8a1e"),
    "shroomer": ("6a5a52", 0.35, 0.72, 0.60, "b8ff5a"),
    "leaf_imp": ("4a5a34", 0.45, 0.65, 0.60, "ffc83a"),
    "web_weaver": ("2c2630", 0.70, 0.60, 0.48, "ff2a2a"),
    "elder_shroom": ("5a4450", 0.40, 0.70, 0.58, "a8ff5a"),
    "briar_queen": ("4a2434", 0.40, 0.85, 0.58, "ffe03a"),
    "pebbler": ("56525a", 0.45, 0.40, 0.66, "ff5a1e"),
    "sand_viper": ("6a5a44", 0.50, 0.50, 0.66, "ff3a1a"),
    "cliff_bat": ("4a1c26", 0.50, 0.80, 0.58, "ffb03a"),
    "boulder_golem": ("4c484e", 0.50, 0.45, 0.62, "ff5a14"),
    "dust_drake": ("4c3a34", 0.50, 0.65, 0.60, "ff7a1e"),
    "ice_imp": ("5a7488", 0.50, 0.55, 0.62, "8af6ff"),
    "frost_wolf": ("5c6474", 0.60, 0.40, 0.60, "ff3030"),
    "yeti": ("7a7c88", 0.50, 0.45, 0.66, "ff3a2a"),
    "ice_matron": ("56708a", 0.50, 0.50, 0.62, "b8f4ff"),
    "icicle_crab": ("3c5a6c", 0.45, 0.60, 0.60, "ff4a3a"),
    "frozen_eye": ("5c7c90", 0.45, 0.60, 0.64, "ff3a3a"),
    "glacier_worm": ("5c4a5a", 0.60, 0.50, 0.62, "ff5a3a"),
    "frost_giant": ("4c5c74", 0.50, 0.55, 0.62, "9af0ff"),
    "spark_wisp": ("7fb8a0", 0.75, 0.50, 0.74, "f0fff0"),
    "thunder_ram": ("2c2c3a", 0.60, 0.60, 0.52, "ff5a1e"),
    "storm_crow": ("26283a", 0.60, 0.60, 0.52, "c8ff5a"),
    "tempest": ("3c3e5c", 0.50, 0.65, 0.60, "f4ff9a"),
    "volt_titan": ("5a4a3c", 0.60, 0.60, 0.58, "ff5a2a"),
    "cloud_jelly": ("6a2c40", 0.60, 0.70, 0.60, "ffd25a"),
    "wind_sprite": ("7c9488", 0.60, 0.45, 0.66, "e8ffe0"),
    "sky_ray": ("3a3c58", 0.60, 0.55, 0.58, "ff7a3a"),
    "cloud_whale": ("44485a", 0.60, 0.50, 0.58, "ff4a2a"),
    "sun_guardian": ("6a2c1c", 0.45, 0.80, 0.62, "fff09a"),
    "moon_bug": ("5c586a", 0.55, 0.50, 0.60, "ff3a5a"),
    "star_blob": ("5a1c34", 0.60, 0.80, 0.56, "ffe05a"),
    "void_eye": ("2c1c44", 0.50, 0.85, 0.60, "ff2a6a"),
    "comet_dragon": ("5a1e1a", 0.40, 0.85, 0.60, "ffe85a"),
    "void_king": ("2a1c3c", 0.50, 0.85, 0.62, "ff3a7a"),
}


def monster(kind):
    return MONSTERS.get(kind, MONSTERS[""])


# land: (what it has gone towards, how far, how much of its colour is left, how dark)
LANDS = {
    "": ("48444c", 0.35, 0.55, 0.72),
    "meadow": ("584a3c", 0.62, 0.36, 0.74),
    "forest": ("34423a", 0.45, 0.50, 0.72),
    "cliffs": ("5c4238", 0.45, 0.55, 0.72),
    "snowline": ("6a7080", 0.60, 0.35, 0.77),
    "glacier": ("34505e", 0.55, 0.50, 0.65),
    "storm": ("40424e", 0.45, 0.60, 0.84),
    "clouds": ("6a5c58", 0.60, 0.35, 0.65),
    "space": ("443648", 0.55, 0.45, 0.72),
}
