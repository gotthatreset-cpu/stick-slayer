"""The eight lands: their colours, what grows there, and their little stories.

`ground` is three tones of it, laid in soft patches; `joint` what shows between
the flagstones; `lip` and `soil` the turf's edge and what is right under it,
`rock` the cliff from the top down, `hang` what trails from it.

`kinds`: what stands there. make_land.py finds the function of that name, or
`make`. `count` is how many to a tile, `where` the bands they grow in as `side`
(below 0 is the far side), `room` metres about it that stay empty, `heap` how
many grow together, `near` the largest they may be on the near side, `most` how
many triangles, `sway` how far the wind moves it, `shadow` false for what is too
small to need one, `thin` true for what a slow phone can do without.

NOTHING OVER 0.8 m WITHIN 3 m OF THE ROAD ON THE NEAR SIDE: trees are far only.

`stories` are the things put down by hand: (kind, x, side, turn, size).
"""

from hillside_shapes import (AMBER, CHAR, DRIFT, FIR, GOLD, ICE, LEAF, MOON, MOSS, RED_ROCK, SLATE,
                             SNOWY_FIR, TEAL, WHEAT)
from land_things import *  # noqa: F401,F403
from roadside_things import GREY_STONE

GROVE = ((-8.2, -4.3),)
FAR_SIDE = ((-7.6, -2.5),)
EDGES = ((-3.6, -1.9), (1.9, 3.4))
NEAR_EDGE = ((3.9, 5.9),)
SHRUBS = ((-6.5, -2.9), (4.2, 5.9))
ALL_OVER = ((-8.2, -1.8), (1.8, 6.0))

WOODEN = {"deck": ("b08a5c", "a37c50", "bd986a", "96714a"), "beam": "6b4a2c", "posts": "7b5d3e",
          "caps": "94724d", "rail": "c2a36b", "rope": True}


def small(make, count, sway=0.0, where=ALL_OVER, heap=1, most=90, room=0.12, size=(0.8, 1.2), **more):
    return dict(make=make, count=count, sway=sway, where=where, heap=heap, most=most, room=room,
                size=size, shadow=False, **more)


LANDS = {
    "meadow": {
        "ground": ("6f9c3a", "83b046", "9cc455"), "joint": ("93a052", "a3945f", "86954a"),
        "lip": "5d8a31", "soil": "8a6242", "rock": ("a98f72", "96806a", "80705f", "6f6460"),
        "hang": ("4f7d30", "6b8f3a", "7b5a3c"),
        "stones": ("cfc5ae", "c2b69d", "d9d0bc", "b5a994", "c9b79c"), "worn": "dccaa4", "shade": "6e5a48",
        "missing": 0.05,
        "bridge": WOODEN,
        "kinds": {
            "oak_tree": dict(make=round_tree(LEAF, tall=3.9, wide=1.45), most=430, count=2.2, where=GROVE, room=1.25,
                             size=(0.85, 1.1), sway=0.25),
            "apple_tree": dict(make=round_tree(("86b84a", "97c657", "74a53f"), tall=3.1, wide=1.15,
                               fruit=("d8402f", "e2593f")), most=470, count=1.6, where=GROVE, room=1.0,
                               size=(0.85, 1.05), sway=0.25),
            "pink_tree": dict(make=round_tree(("f2b0c8", "f8c8d8", "e895b4", "fbdde6"), "6a4a3c", 3.4, 1.25),
                              most=430, count=1.2, where=GROVE, room=1.1, size=(0.85, 1.1), sway=0.3),
            "bush": dict(make=bush_of(LEAF, 0.50), most=130, count=5, where=SHRUBS, room=0.55, size=(0.75, 1.25),
                         near=0.85, sway=0.25),
            "berry_bush": dict(make=bush_of(("5f9440", "72a84c", "4f8236"), 0.46, ("e2483a", "f06a50")), most=230,
                               count=1.6, where=SHRUBS, room=0.5, near=0.85, sway=0.25),
            "rocks": dict(make=rocks_of(GREY_STONE, MOSS, 0.40), most=150, count=2.6, where=SHRUBS, room=0.5,
                          near=0.9),
            "tuft": small(tuft_of(LEAF), 44, 1.0, thin=True),
            "tall_tuft": small(tuft_of(("8fbf4e", "a5cf62", "78aa3e"), 8, 0.30, 0.55, 0.2), 15, 1.0, thin=True),
            "daisies": small(flowers_of(("ffffff", "fff6e0"), "f5c22e"), 10, 0.8, heap=4, most=72),
            "poppies": small(flowers_of(("ee5a3e", "f47a4c"), "5a2a24"), 8, 0.8, heap=4, most=72),
            "bluebells": small(flowers_of(("7f8df0", "a58cf2", "c3a4f7"), "fff0a8"), 8, 0.8, heap=4, most=72),
            "toadstools": small(mushrooms_of("e2503a"), 2.4, where=FAR_SIDE, heap=2, most=130),
            "pebbles": small(pebble_of(GREY_STONE), 7, where=EDGES, most=60),
            "garden": dict(most=420), "post_fence": dict(make="log_rail", most=230), "scarecrow": dict(most=230),
            "signpost": dict(most=230), "stone_wall": dict(most=430), "hay_cart": dict(most=560),
            "wishing_well": dict(most=560), "beehives": dict(most=380), "hollow_stump": dict(most=230),
            "lily_pond": dict(most=300), "reeds": dict(most=80, sway=0.6, shadow=False),
        },
        "stories": {
            "a": (("garden", 5.0, -5.0, 0.0, 1.0, 1.9), ("post_fence", 5.0, -3.75, 0.0, 0.95, 0.5),
                  ("scarecrow", 5.6, -5.9, -0.7, 1.0, 0.4), ("signpost", 10.3, -2.6, -0.5, 0.95),
                  ("post_fence", 8.6, 3.3, 0.06, 0.74, 0.5), ("hay_cart", 2.0, -5.3, -0.5, 0.9, 1.2)),
            "b": (("wishing_well", 8.0, -4.2, -0.6, 0.95, 1.2), ("stone_wall", 4.2, -3.6, 0.05, 1.0, 0.6),
                  ("stone_wall", 8.2, 4.0, 3.1, 0.85, 0.6), ("hollow_stump", 1.6, 3.2, 0.4, 0.8, 0.6)),
            "c": (("beehives", 3.2, -3.7, -0.7, 1.1, 0.9), ("hollow_stump", 6.4, -3.5, -0.6, 1.1, 0.8),
                  ("post_fence", 9.6, -3.1, 0.0, 0.95, 0.5), ("post_fence", 9.2, 3.2, -0.05, 0.74, 0.5)),
            "d": (("lily_pond", 4.6, -4.0, 0.2, 1.15, 1.6), ("reeds", 3.2, -4.6, 0.0, 1.1, 0.3),
                  ("reeds", 6.0, -4.5, 1.0, 1.0, 0.3), ("post_fence", 10.4, -2.9, 0.0, 0.9, 0.5),
                  ("stone_wall", 3.4, 3.6, 0.0, 0.85, 0.6)),
            "out": (("signpost", 5.7, -2.4, -0.5, 1.0),),
            "in": (("post_fence", 8.6, -2.9, 0.0, 0.95, 0.5),),
        },
    },

    "forest": {
        "ground": ("47672f", "557a38", "668c42"), "joint": ("5f5a38", "6d5c40", "556b34"),
        "lip": "3f5f2a", "soil": "5c4330", "rock": ("75705f", "66635a", "575652", "4b4b4d"),
        "hang": ("3f6a2c", "5a7a34", "5d4630"),
        "stones": ("8f9480", "7f8573", "a0a48e", "72786a"), "worn": "a89a7c", "shade": "33382f",
        "missing": 0.14, "gap": 0.06, "shake": 0.36,
        "bridge": {"deck": ("7a624a", "6b543e", "866d52", "5f4b38"), "beam": "4b3828", "posts": "5d4a35",
                   "caps": "6f9040", "rail": "6b5440", "plank": 0.34, "missing": 0.06},
        "kinds": {
            "fir_tree": dict(make=pine(FIR, 4.7, 2.3), most=230, count=4.2, where=GROVE, room=0.95, size=(0.75, 1.1),
                             sway=0.2),
            "dark_fir": dict(make=pine(("2b5544", "346350", "244a3b"), 3.6, 1.9), most=230, count=2.4, where=GROVE,
                             room=0.85, size=(0.7, 1.1), sway=0.2),
            "gold_maple": dict(make=round_tree(("c8762c", "d99438", "b25a26", "e0ab48"), tall=3.6, wide=1.3), most=430,
                               count=1.0, where=GROVE, room=1.2, sway=0.25),
            "bush": dict(make=bush_of(("4c7a38", "5b8b42", "3f692f"), 0.50), most=130, count=4, where=SHRUBS,
                         room=0.55, near=0.85, sway=0.25),
            "big_mushrooms": dict(make="giant_mushrooms", most=330, count=0.9, where=((-6.2, -3.6),), room=1.1,
                                  size=(0.65, 0.95)),
            "rocks": dict(make=rocks_of(("7d8272", "8b907f", "6c7164"), MOSS, 0.42), most=150, count=3, where=SHRUBS,
                          room=0.5, near=0.9),
            "fern": small(tuft_of(("4f8a3c", "5f9c48", "3f7630"), 9, 0.34, 0.58, 0.30, 0.075), 15, 0.8, room=0.25,
                          most=60),
            "tuft": small(tuft_of(("56803a", "6b9a45", "466c30")), 34, 1.0, thin=True),
            "toadstools": small(mushrooms_of("d8432f"), 8, heap=3, most=130),
            "brown_caps": small(mushrooms_of("b5834c", "e2d6bd", "b5834c"), 5, heap=3, most=72),
            "wood_flowers": small(flowers_of(("f6f2ff", "c9b8f5"), "f5d65a"), 7, 0.8, heap=3, most=72),
            "pebbles": small(pebble_of(("7d8272", "6c7164")), 6, where=EDGES, most=60),
            "lantern_post": dict(most=230), "mossy_arch": dict(most=420), "wood_pile": dict(most=300),
            "log_rail": dict(most=230), "fallen_tree": dict(most=260), "hollow_stump": dict(most=230),
            "shrine": dict(most=200), "tent": dict(make=tent_of("7f9148", "66763a"), most=80),
            "campfire": dict(most=260),
        },
        "stories": {
            "a": (("tent", 4.0, -5.4, -0.7, 1.15, 1.2), ("campfire", 5.9, -4.2, 0.3, 0.85, 0.9),
                  ("wood_pile", 2.0, -3.9, -0.5, 0.85, 0.9), ("lantern_post", 9.9, -2.5, -0.5, 1.05),
                  ("log_rail", 8.6, 3.3, 0.04, 0.74, 0.5)),
            "b": (("mossy_arch", 7.6, -4.2, -0.35, 1.0, 1.4), ("fallen_tree", 2.6, -3.3, 0.15, 0.8, 1.1),
                  ("hollow_stump", 9.4, 3.4, 0.0, 0.85, 0.6)),
            "c": (("shrine", 5.2, -3.8, -0.7, 1.05, 0.9), ("lantern_post", 3.6, -2.7, -0.5, 1.0),
                  ("log_rail", 9.4, -3.0, 0.0, 0.95, 0.5), ("fallen_tree", 9.0, 4.0, 0.1, 0.5, 0.8)),
            "d": (("hollow_stump", 3.4, -3.2, 0.2, 1.15, 0.8), ("lantern_post", 10.2, -2.5, -0.4, 1.05),
                  ("log_rail", 3.0, 3.3, 0.0, 0.74, 0.5)),
            "out": (("lantern_post", 5.6, -2.3, -0.4, 1.05),), "in": (("lantern_post", 6.6, -2.4, -0.4, 1.05),),
        },
    },

    "cliffs": {
        "ground": ("c29a6a", "d3ad7c", "a9a066"), "joint": ("c9a271", "b9925f", "d6b383"),
        "lip": "c07c4a", "soil": "a65f3c", "rock": ("bf7248", "a9583a", "8e4630", "733a30"),
        "hang": ("a08a4a", "8b6f4c", "b79f5c"),
        "stones": ("ecd0a2", "e2c08e", "f3dcb4", "d6b07e"), "worn": "f6e0b8", "shade": "8a5238",
        "stone": 0.72, "missing": 0.10, "gap": 0.05,
        "bridge": {"deck": ("a98a62", "9a7a54", "b89a70", "8b6c4a"), "beam": "6b4f36", "posts": "7b5f42",
                   "caps": "a5835a", "rail": "d8bb80", "rope": True, "plank": 0.36, "missing": 0.10},
        "kinds": {
            "juniper": dict(most=330, count=1.6, where=GROVE, room=1.1, size=(0.85, 1.15), sway=0.12),
            "hoodoos": dict(most=330, count=1.3, where=((-8.0, -5.4),), room=1.4, size=(0.75, 1.0)),
            "red_slabs": dict(make="slabs", most=170, count=1.3, where=((-8.0, -5.0),), room=1.3, size=(0.75, 1.0)),
            "cactus": dict(most=230, count=2.0, where=((-7.4, -3.4),), room=0.6, size=(0.85, 1.25)),
            "dry_bush": dict(most=180, count=3, where=SHRUBS, room=0.5, near=0.9, sway=0.4),
            "rocks": dict(make=rocks_of(RED_ROCK, None, 0.44), most=100, count=5, where=SHRUBS, room=0.5, near=0.9),
            "pale_rocks": dict(make=rocks_of(("e0b98a", "d3a674", "eccb9f"), None, 0.34), most=100, count=3,
                               where=SHRUBS, room=0.45),
            "dry_tuft": small(tuft_of(("c2a65c", "d6bd74", "a88c48"), 7, 0.22, 0.46), 24, 1.0, thin=True),
            "green_tuft": small(tuft_of(("8f9a4a", "a3ad58"), 6, 0.16, 0.30), 10, 1.0, thin=True),
            "desert_flowers": small(flowers_of(("ff8f5a", "f25f7a", "ffc04a"), "6a3020"), 7, 0.8, heap=3, most=72),
            "pebbles": small(pebble_of(RED_ROCK), 12, most=60),
            "rope_rail": dict(most=330), "adobe_ruin": dict(most=430), "old_wagon": dict(most=560),
            "desert_sign": dict(most=260), "fossil": dict(most=300), "cairn": dict(most=200),
            "campfire": dict(most=260), "stone_arch": dict(make="arch", most=200),
        },
        "stories": {
            "a": (("old_wagon", 4.4, -4.3, -0.35, 1.0, 1.4), ("desert_sign", 10.0, -2.6, -0.5, 1.05),
                  ("rope_rail", 8.6, 3.5, 0.0, 0.76, 0.5), ("cairn", 1.6, 3.0, 0.0, 0.7)),
            "b": (("adobe_ruin", 8.0, -4.5, -0.3, 1.05, 1.5), ("campfire", 5.6, -3.4, 0.3, 0.75, 0.8),
                  ("rope_rail", 2.4, -3.0, 0.1, 0.95, 0.5)),
            "c": (("fossil", 5.4, -3.8, 0.2, 1.15, 1.3), ("cairn", 9.8, -2.6, 0.0, 0.95),
                  ("cairn", 9.2, 3.1, 0.4, 0.7)),
            "d": (("stone_arch", 3.6, -5.4, -0.2, 0.75, 1.8), ("rope_rail", 8.4, -3.2, 0.05, 0.95, 0.5),
                  ("rope_rail", 3.4, 3.4, 0.0, 0.76, 0.5)),
            "out": (("desert_sign", 5.4, -2.5, -0.4, 1.0),), "in": (("cairn", 7.0, -2.5, 0.0, 1.0),),
        },
    },

    "snowline": {
        "ground": ("c9d9ea", "dde8f3", "eff5fa"), "joint": ("bccfe2", "cbdaea", "aec4da"),
        "lip": "e8f0f8", "soil": "8c99ab", "rock": ("8792a4", "768194", "656f83", "565f73"),
        "hang": ("d9ecf8", "c3def0", "b0d2ea"), "roots": 0.8,
        "stones": ("a3adbd", "939eb0", "b5becb", "8892a5"), "worn": "ccd8e6", "shade": "55617a",
        "missing": 0.20, "stone": 0.52, "high": 0.045,
        "bridge": {"deck": ("8b7460", "7b6450", "9a826c", "eef4fa"), "beam": "5d4a3a", "posts": "6a5543",
                   "caps": "f4f8fc", "rail": "8a725c"},
        "kinds": {
            "snowy_pine": dict(make=pine(SNOWY_FIR, 4.4, 2.2, True), most=330, count=3.6, where=GROVE, room=0.95,
                               size=(0.75, 1.1), sway=0.12),
            "small_pine": dict(make=pine(SNOWY_FIR, 2.5, 1.5, True, 3), most=220, count=2.4,
                               where=((-7.8, -3.4),), room=0.7, size=(0.8, 1.15), sway=0.12),
            "bare_tree": dict(most=260, count=0.8, where=GROVE, room=0.9, size=(0.75, 0.95), sway=0.12),
            "snow_bush": dict(make=bush_of(SNOWY_FIR, 0.46, ("d8402f",), True), most=240, count=3, where=SHRUBS,
                              room=0.55, near=0.82),
            "snow_rocks": dict(make=rocks_of(("7d8798", "8f99aa", "6c7687"), DRIFT, 0.44), most=150, count=4,
                               where=SHRUBS, room=0.5, near=0.9),
            "drift": dict(make=lambda rng: snow_on(rng, 0, 0, 0, 1.5, 0.75, 0.30), most=70, count=8, where=ALL_OVER,
                          room=0.45, size=(0.6, 1.2), shadow=False),
            "frost_tuft": small(tuft_of(("b9a67c", "cdbd94", "a3957a"), 6, 0.20, 0.42, 0.16, 0.035), 13, 0.8,
                                thin=True),
            "snowdrops": small(flowers_of(("ffffff", "dfe9ff"), "8fb54a", ("6f9a58", "84ad68"), tall=0.22), 7, 0.7,
                               heap=4, most=72),
            "pebbles": small(pebble_of(("8f99aa", "6c7687")), 5, where=EDGES, most=60),
            "woodcutters_hut": dict(most=620), "snowman": dict(make="penguin_snowman", most=330),
            "snowy_signpost": dict(most=260), "snowy_lantern": dict(most=260), "snowy_fence": dict(most=260),
            "sled": dict(most=260), "wood_pile": dict(most=300),
        },
        "stories": {
            "a": (("woodcutters_hut", 4.6, -5.6, -0.6, 0.95, 1.8), ("wood_pile", 7.2, -4.2, -0.4, 0.85, 0.9),
                  ("snowy_lantern", 10.2, -2.5, -0.4, 1.0), ("snowy_fence", 8.8, 3.3, 0.0, 0.72, 0.5)),
            "b": (("snowman", 7.8, -3.5, -0.8, 1.05, 0.7), ("snowy_fence", 4.0, -3.1, 0.0, 0.95, 0.5),
                  ("sled", 9.8, -3.2, -0.5, 1.0, 0.7)),
            "c": (("snowy_lantern", 2.6, -2.5, -0.4, 1.0), ("sled", 5.2, -3.4, -0.2, 1.0, 0.8),
                  ("snowy_fence", 9.4, -3.1, 0.0, 0.95, 0.5)),
            "d": (("snowy_fence", 4.0, -3.2, 0.0, 0.95, 0.5), ("snowy_lantern", 10.2, -2.5, -0.4, 1.0),
                  ("snowman", 3.4, 3.3, -0.8, 0.50, 0.5)),
            "out": (("snowy_signpost", 5.5, -2.5, -0.5, 1.0),), "in": (("snowy_lantern", 6.8, -2.5, -0.4, 1.0),),
        },
    },

    "glacier": {
        "ground": ("9ccde6", "c9e6f3", "eef8fc"), "joint": ("8fcbe4", "a5d8ec", "7dbedb"),
        "lip": "dff2fb", "soil": "8fcde6", "rock": ("7fc4e2", "5dabd0", "4590ba", "3577a3"),
        "hang": ("e6f7fe", "c5ebf8", "a8dcf0"), "roots": 0.9,
        "stones": ("6fbede", "86cde8", "a4dcf0", "5eaed2"), "worn": "d8f3fc", "shade": "2f6f9c",
        "stone": 0.78, "missing": 0.08, "shake": 0.36, "high": 0.065, "bevel": 0.12,
        "bridge": {"deck": ("c5e9f7", "aadcf0", "dcf3fb", "93cfe8"), "beam": "5dabd0", "posts": "a9ddf0",
                   "caps": "f2fbff", "rail": "d8f1fa", "plank": 0.85, "post": 0.13, "glow": "8ff0ff"},
        "kinds": {
            "ice_spires": dict(most=170, count=2.2, where=((-8.2, -4.8),), room=1.1, size=(0.65, 0.95)),
            "ice_blades": dict(most=200, count=2.0, where=GROVE, room=0.9, size=(0.65, 0.95)),
            "frozen_wave": dict(most=200, count=0.7, where=((-8.0, -5.2),), room=1.6, size=(0.6, 0.75)),
            "ice_crystals": dict(make=crystal_cluster(ICE, 0.12, 0.95), most=110, count=5, where=SHRUBS, room=0.5,
                                 near=0.8),
            "blue_crystals": dict(make=crystal_cluster(("54c8ec", "7fe0f7", "38aede"), 0.45, 0.75), most=110, count=2.6,
                                  where=SHRUBS, room=0.5, near=0.9),
            "frost_rocks": dict(make=rocks_of(("8fb9d6", "7aa8c9", "a6cbe2"), DRIFT, 0.42), most=150, count=4,
                                where=SHRUBS, room=0.5, near=0.9),
            "drift": dict(make=lambda rng: snow_on(rng, 0, 0, 0, 1.5, 0.75, 0.30), most=70, count=9, where=ALL_OVER,
                          room=0.45, size=(0.6, 1.2), shadow=False),
            "ice_chips": small(pebble_of(("b5e3f4", "e6f7fe", "8fd0ea")), 12, most=60),
            "frost_flowers": small(flowers_of(("d8f6ff", "a9e6fb", "ffffff"), "5cc4ec", ("8fc6dc", "a9d8e8")), 10, 0.4,
                                   heap=4, most=72),
            "ice_wall": dict(most=330), "ice_lantern": dict(most=200), "frozen_boat": dict(most=460),
            "pennant_rope": dict(most=330), "ice_fishing": dict(most=330), "snowman": dict(make="penguin_snowman", most=330),
            "ice_arch": dict(most=300),
        },
        "stories": {
            "a": (("frozen_boat", 4.8, -4.8, -0.35, 1.0, 1.8), ("ice_lantern", 10.0, -2.6, -0.5, 1.0),
                  ("ice_wall", 8.8, 3.5, 0.0, 0.60, 0.5)),
            "b": (("ice_fishing", 8.0, -3.7, -0.5, 1.15, 1.2), ("pennant_rope", 4.0, -3.2, 0.0, 1.0, 0.6),
                  ("ice_lantern", 10.6, 2.9, 0.0, 0.6)),
            "c": (("ice_wall", 5.0, -3.6, 0.0, 1.0, 0.9), ("snowman", 8.6, -3.3, -0.8, 1.0, 0.7),
                  ("ice_lantern", 2.2, -2.6, 0.0, 1.0)),
            "d": (("ice_arch", 3.8, -5.6, -0.25, 0.85, 1.8), ("pennant_rope", 8.6, -3.0, 0.0, 1.0, 0.6),
                  ("ice_wall", 3.6, 3.6, 0.0, 0.60, 0.5)),
            "out": (("ice_lantern", 5.6, -2.4, 0.0, 1.0),), "in": (("ice_lantern", 6.8, -2.4, 0.0, 1.0),),
        },
    },

    "storm": {
        "ground": ("565f74", "667087", "78839b"), "joint": ("454c5f", "525a6e", "3d4355"),
        "lip": "4b5367", "soil": "494c60", "rock": ("55596b", "474b5d", "3b3e50", "313344"),
        "hang": ("6f7468", "84887a", "5a6152"),
        "stones": ("8f9ab0", "7e899f", "a0abc0", "6f7a90"), "worn": "b0bbcf", "shade": "2b3042",
        "stone": 0.62, "missing": 0.09, "lamp": "8fd0ff",
        "bridge": {"deck": ("6a7184", "5b6274", "7a8296", "525869"), "beam": "343a4a", "posts": "4b5162",
                   "caps": "6a7184", "rail": "3d4250", "plank": 0.62, "post": 0.12, "glow": "ffc04a"},
        "kinds": {
            "split_tree": dict(most=260, count=1.4, where=GROVE, room=0.9, size=(0.75, 1.0), sway=0.15),
            "dead_tree": dict(most=260, count=2.0, where=GROVE, room=0.85, size=(0.75, 1.0), sway=0.15),
            "slate_spires": dict(most=170, count=2.4, where=((-8.2, -4.8),), room=1.1, size=(0.65, 0.95)),
            "thorn_bush": dict(make=bush_of(("4a4f48", "5a5f54", "3d423d"), 0.46), most=130, count=3.4, where=SHRUBS,
                               room=0.5, near=0.85, sway=0.3),
            "slate_rocks": dict(make=rocks_of(SLATE, None, 0.46), most=100, count=6, where=SHRUBS, room=0.5, near=0.9),
            "storm_crystals": dict(make=crystal_cluster(("7fb8ff", "a9d2ff", "5f98ee"), 0.8, 0.7), most=110, count=2.6,
                                   where=SHRUBS, room=0.5, near=0.9),
            "grey_tuft": small(tuft_of(("7c8378", "8f968a", "6a7168"), 7, 0.22, 0.46), 26, 1.6, thin=True),
            "thistles": small(flowers_of(("b48cf0", "8f7ae0"), "e8d8ff", ("6f7a68", "7f8a76"), tall=0.40), 8, 1.2,
                              heap=3, most=72),
            "shards": small(pebble_of(("6a7184", "4b5162", "8d99ae")), 12, most=60),
            "iron_fence": dict(most=400), "storm_lamp": dict(most=260), "fallen_gate": dict(most=330),
            "warning_stone": dict(most=200), "lightning_rod": dict(make="bent_rod", most=200),
            "grave_stones": dict(most=120), "torn_flag": dict(most=200, sway=0.5),
        },
        "stories": {
            "a": (("fallen_gate", 5.0, -4.6, -0.3, 1.0, 1.6), ("storm_lamp", 10.0, -2.6, -0.4, 1.05),
                  ("iron_fence", 8.8, 3.5, 0.0, 0.68, 0.5)),
            "b": (("grave_stones", 7.4, -3.8, -0.6, 1.1, 0.9), ("grave_stones", 8.9, -4.6, -0.7, 1.0, 0.8),
                  ("iron_fence", 4.0, -3.2, 0.0, 0.95, 0.5), ("storm_lamp", 10.6, -2.6, -0.4, 1.0)),
            "c": (("warning_stone", 5.6, -3.4, -0.7, 1.1, 0.8), ("torn_flag", 2.4, -3.6, -0.5, 0.9, 0.7),
                  ("iron_fence", 9.4, -3.1, 0.0, 0.95, 0.5)),
            "d": (("lightning_rod", 4.0, -4.0, -0.5, 0.85, 0.9), ("storm_lamp", 10.0, -2.6, -0.4, 1.05),
                  ("iron_fence", 3.4, 3.5, 0.0, 0.68, 0.5)),
            "out": (("storm_lamp", 5.5, -2.4, -0.4, 1.05),), "in": (("warning_stone", 7.0, -2.7, -0.6, 0.9),),
        },
    },

    "clouds": {
        "ground": ("b9c46a", "d8cf7c", "eedc9c"), "joint": ("d6c486", "e2d49c", "c7b674"),
        "lip": "c79a3c", "soil": "e8dcc4", "rock": ("f3ead8", "e3d6c0", "d2c0ae", "c0a9a4"),
        "hang": ("d8a83a", "8f9f4a", "f2d274"),
        "stones": ("f7f0e2", "ece2cf", "fffaf0", "e2d5be"), "worn": "ffffff", "shade": "b08f72",
        "stone": 0.66, "shake": 0.12, "missing": 0.03, "gap": 0.035,
        "bridge": {"deck": ("f2e9d8", "e6dac4", "fbf5e8", "e0c070"), "beam": "d6c4a4", "posts": "efe4cf",
                   "caps": "e9c25a", "rail": "f5ecda", "plank": 0.72, "post": 0.12},
        "kinds": {
            "golden_tree": dict(make=round_tree(("eec04a", "f7d574", "dca436", "fbe6a0"), "a8835a", 3.5, 1.3), most=430,
                                count=2.2, where=GROVE, room=1.2, size=(0.85, 1.1), sway=0.25),
            "white_tree": dict(make=round_tree(("fff4f4", "fbe3ea", "f4d2de", "ffffff"), "b09078", 3.0, 1.1), most=430,
                               count=1.5, where=GROVE, room=1.05, size=(0.85, 1.1), sway=0.3),
            "pillars": dict(most=420, count=0.8, where=((-8.0, -5.4),), room=1.4, size=(0.75, 0.9)),
            "broken_pillar": dict(most=260, count=0.8, where=((-7.4, -4.0),), room=1.1, size=(0.75, 0.95)),
            "gold_bush": dict(make=bush_of(("cfae48", "dfc160", "b89638"), 0.46, ("ffffff", "ffd0e0")), most=230,
                              count=4, where=SHRUBS, room=0.5, near=0.85, sway=0.25),
            "cloud_puff": dict(most=220, count=3.4, where=((-8.4, -4.0), (4.8, 6.2)), room=0.6, size=(0.7, 1.3),
                               near=0.9, shadow=False),
            "marble_bits": dict(make=rocks_of(("efe4d0", "ded0b8", "fbf5e8"), None, 0.34), most=100, count=3,
                                where=SHRUBS, room=0.45),
            "gold_tuft": small(tuft_of(WHEAT, 7, 0.22, 0.48), 34, 1.0, thin=True),
            "sky_flowers": small(flowers_of(("8fd0ff", "ffffff", "b9b4ff"), "ffd24a", ("c9a848", "dcc060")), 10, 0.8,
                                 heap=4, most=72),
            "rose_flowers": small(flowers_of(("ff9fbe", "ffc6d6"), "fff0a8", ("c9a848", "dcc060")), 8, 0.8, heap=4,
                                  most=110),
            "balustrade": dict(most=430), "sun_post": dict(most=260), "planter": dict(most=260),
            "wind_chimes": dict(most=200), "stone_lantern": dict(most=200), "sun_ring": dict(make="harp_stone", most=260),
            "shrine_gate": dict(most=330),
        },
        "stories": {
            "a": (("sun_ring", 5.0, -4.2, -0.5, 1.25, 1.2), ("planter", 3.2, -3.0, 0.0, 1.0), ("planter", 6.8, -3.0, 0.0, 1.0),
                  ("sun_post", 10.2, -2.5, -0.5, 1.0), ("balustrade", 8.8, 3.6, 0.0, 0.66, 0.5)),
            "b": (("wind_chimes", 8.2, -3.5, -0.5, 1.1, 0.9), ("balustrade", 4.2, -3.2, 0.0, 0.95, 0.5),
                  ("stone_lantern", 10.4, 3.0, 0.0, 0.50)),
            "c": (("shrine_gate", 5.2, -4.6, -0.4, 0.85, 1.6), ("stone_lantern", 3.0, -2.7, -0.4, 1.0),
                  ("balustrade", 9.6, -3.1, 0.0, 0.95, 0.5)),
            "d": (("planter", 3.2, -2.7, 0.0, 1.05), ("sun_post", 10.0, -2.5, -0.5, 1.0), ("wind_chimes", 5.0, -3.6, -0.5, 1.1),
                  ("balustrade", 3.4, 3.6, 0.0, 0.66, 0.5)),
            "out": (("sun_post", 5.6, -2.4, -0.5, 1.0),), "in": (("stone_lantern", 6.8, -2.5, -0.4, 1.0),),
        },
    },

    "space": {
        "ground": ("8a7f9c", "9c91ae", "b3a8c2"), "joint": ("6f6584", "7c7292", "635a78"),
        "lip": "7b708e", "soil": "6a6080", "rock": ("6b6180", "5a5170", "4a425f", "3b344e"),
        "hang": ("2fae9f", "4fcab9", "86dfd2"), "roots": 0.35,
        "stones": ("cfd0e0", "bfc0d4", "dfe0ec", "aeb0c8"), "worn": "f0f0fa", "shade": "4a4468",
        "stone": 0.74, "shake": 0.05, "missing": 0.02, "gap": 0.04, "flat": True, "high": 0.07, "lamp": "7ff0e0",
        "bridge": {"deck": ("b8bccb", "a6abbd", "c9ccd8", "969bb0"), "beam": "4a5168", "posts": "c3c9d2",
                   "caps": "5b6274", "rail": "d9dde3", "plank": 0.80, "post": 0.08, "glow": "7ff0e0"},
        "kinds": {
            "tall_crystals": dict(most=170, count=2.4, where=((-8.2, -4.8),), room=1.1, size=(0.65, 0.95)),
            "violet_crystals": dict(make=crystal_cluster(("b667f1", "d08cff", "9a4ce0"), 0.6, 1.6), most=110, count=2.4,
                                    where=GROVE, room=0.9, size=(0.8, 1.4)),
            "small_crystals": dict(make=crystal_cluster(TEAL, 0.6, 0.65), most=110, count=4, where=SHRUBS, room=0.45,
                                   near=1.0),
            "crater": dict(most=100, count=2.4, where=((-7.0, -3.2), (3.6, 4.8)), room=1.2, size=(0.6, 1.1), near=0.65,
                           shadow=False),
            "moon_rocks": dict(make=rocks_of(("9a90ac", "877d9a", "b0a6c0"), None, 0.48), most=100, count=5, where=SHRUBS,
                               room=0.5, near=0.85),
            "glow_fern": small("glow_fern", 12, 0.8, room=0.2, most=90),
            "star_flowers": small(flowers_of(("ffe27a", "ffb0f0", "a9f7ff"), "ffffff", ("4a9f98", "5fb8ae")), 9, 0.6,
                                  heap=3, most=72),
            "moon_pebbles": small(pebble_of(("9a90ac", "c0b6cc", "776d8a")), 14, most=60),
            "lander": dict(most=520), "dish": dict(most=330), "rover": dict(most=400), "lamp_mast": dict(most=230),
            "cargo": dict(most=200), "solar_panel": dict(most=260), "moon_sign": dict(most=230), "moon_flag": dict(most=60),
        },
        "stories": {
            "a": (("lander", 4.8, -5.2, -0.6, 0.85, 1.8), ("moon_flag", 7.2, -3.8, -0.6, 1.1), ("cargo", 2.2, -3.6, -0.5, 0.95, 0.9),
                  ("lamp_mast", 10.2, -2.5, -0.4, 1.05)),
            "b": (("rover", 7.6, -3.8, -0.4, 1.05, 1.2), ("solar_panel", 3.0, -3.6, -0.6, 1.0, 0.9),
                  ("moon_sign", 10.6, -2.5, -0.5, 1.0)),
            "c": (("dish", 5.0, -4.6, -0.6, 0.85, 1.4), ("lamp_mast", 2.6, -2.5, -0.4, 1.05), ("cargo", 8.6, -3.3, -0.4, 0.85, 0.8)),
            "d": (("solar_panel", 4.0, -3.5, -0.6, 1.0, 0.9), ("lamp_mast", 10.0, -2.5, -0.4, 1.05), ("cargo", 3.2, 3.5, 0.2, 0.55, 0.6)),
            "out": (("lamp_mast", 5.6, -2.4, -0.4, 1.05),), "in": (("lamp_mast", 6.8, -2.4, -0.4, 1.05),),
        },
    },
}


def _isle(name, tree):
    look = LANDS[name]
    return dict(make=sky_isle(look["ground"], look["rock"], tree), most=420)


# What any land can have. scripts/game3d/land_view.gd says when.
COMMON = {
    "milestone": dict(most=160), "boss_banner": dict(most=260), "brazier": dict(most=230),
    "war_stakes": dict(most=160), "skull_sign": dict(most=200), "bone_pile": dict(most=230),
    "leaf_pile": dict(most=200), "gourds": dict(most=330),
    "lantern_pole": dict(most=330), "ground_lantern": dict(most=230),
    "candy_tree": dict(most=430), "candy_bloom": dict(most=200),
    "ember_rock": dict(most=230), "burnt_tree": dict(most=260),
    "far_cloud": dict(most=560),
    "isle_meadow": _isle("meadow", LEAF), "isle_forest": _isle("forest", FIR),
    "isle_cliffs": _isle("cliffs", None), "isle_snowline": _isle("snowline", SNOWY_FIR),
    "isle_glacier": _isle("glacier", None), "isle_storm": _isle("storm", None),
    "isle_clouds": _isle("clouds", ("eec04a", "f7d574", "dca436")), "isle_space": _isle("space", None),
}
