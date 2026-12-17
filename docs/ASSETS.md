# How the pictures are made

## Monsters

Every monster is a Python function in `tools/blender/monsters_low.py` (meadow to
snowline, the chest, the elite's crown) or `monsters_high.py` (glacier to space),
named as in `data/monsters.json`. They are built from the shapes in
`tools/blender/monster_shapes.py`: lumps, snakes, slabs, leaves, crystals, crowns,
and a `Face` that puts eyes, brows and mouths on a body.

```
blender --background --python tools/blender/make_monsters.py -- <dir> [kind...] [glb] [portrait] [look]
python tools/blender/pack_monsters.py <dir>
```

- `glb` writes `assets/models/monsters/<kind>.glb` and its entry in
  `data/monster_rigs.json` (how its pieces move, how it falls, where an elite's
  crown goes, its height). `portrait` renders `<dir>/<kind>.png`, which
  `pack_monsters.py` packs into `assets/models/monsters/portraits.png`
  (`MonsterView.portrait(kind)`). `look` renders it as the game's camera sees it,
  calm, hurt, roaring and dead, to be judged in a contact sheet.
- After a new .glb is imported, set `meshes/generate_lods`,
  `meshes/create_shadow_meshes` and `meshes/ensure_tangents` to false in its
  `.import` file: flat faces need none of them.

**Modelled facing us** (-y), sides along x, metres, ground at z = 0; the script turns
it to face the hero. The camera looks down from in front at 38 degrees: big heads,
interesting tops and backs. Colours are hex strings, dark to light; a facet's shade
is picked by its height. `lit(...)` shines by itself (vertex alpha).

**Pieces.** `with piece(name, pivot, parent, move, axis, amp, ...)` makes a part the
game moves by itself: `swing`, `flap`, `step` (feet, which stay on the road),
`bob`, `hop`, `spin`, `shake`, `jaw`, `lid`, `pulse` (see `_move_piece` in
`scripts/game3d/monster_body.gd`). Every piece is a draw call: 3 to 6 for a common
one, up to 8 for a boss. Merge whatever need not move on its own, and give pieces
of the same name to feet that step together.

**Faces.** `Face.eye`, `grin`, `smirk`, `cry` (hurt, and the dead face), `bellow`
(a boss's roar) make every face at once; anything else can be put in one face with
`with only("hurt"):`. Each face is the whole piece over again, so that changing face
is changing one mesh.

**Death.** The .glb also has `whole` (everything in one, for the shadow) and `dead`
(everything lying limp, by `LIMP` in monster_shapes.py or a piece's `limp=`), so a
corpse is one draw call. The model's function may return `{"fall": "back" | "side"
| "flip" | "flat" | "stay", "top": (x, y, z)}`.

**A new monster**: write its function, add it to `KINDS`, put it in
`data/monsters.json` (name, move, height, colour, and a land), run the three
commands above, and look at it.

Sizes: 550 to 1250 triangles for a common one, up to 2500 for a boss; about 5 MB
imported for all 41. Two lands' monsters are loaded at once (MonsterModels.want).
