# The hero and his gear

## Making them

```
blender --background --python tools/blender/make_gear.py -- models          # all .glb (about 40 s)
blender --background --python tools/blender/make_gear.py -- icons <dir>     # 72 pictures (about 20 s)
python tools/blender/pack_gear_icons.py <dir> assets/sprites/gear_icons.png
```

`make_gear.py` models everything once, in metres, round the joint each piece
hangs from (shapes in `gear_shapes.py`, sizes in step with `HeroBody`):

| file | meshes (one per bone) |
|---|---|
| `assets/models/hero/body.glb` | hips, chest, head, upper_arm, forearm, hand, thigh, shin, foot (white: the shader dyes him) |
| `hero/hat_0..7.glb`, `hero/cape.glb` | the Stardust hats (`picture` in cosmetics.json), a white cape the game dyes |
| `gear/weapon_N`, `helmet_N`, `gloves_N`, `boots_N`, `cape_N` | one mesh each (`boots_0` also has `left_foot`: odd socks) |
| `gear/chest_N` | chest, upper_arm (the shoulders come with it) |
| `gear/legs_N` | thigh, shin |
| `gear/ring_N` | left_hand: a glowing band round his free fist |

Right-hand pieces only: `HeroBody` mirrors them for the left. Colours are in
the corners (linear); alpha below 1 means "gives off light"; no textures, one
empty material. 100-900 triangles a piece; a full set is about 6k.

Looks: 0 rubbish, 1 leather, 2 iron and chain, 3 dark iron and red, 4 silver,
blue and gold, 5 ice, 6 dragon, 7 stars. From 5 on something glows. He is seen
from above and behind his right shoulder, so crowns, shoulders, backs, capes
and weapons carry the most.

## In the game

- `HeroBody` sews body + gear + cape into ONE skinned mesh when he changes
  clothes (about 5 ms on a PC), with a 22-bone skeleton without parents; a pose
  (`HeroMoves`, 31 numbers) is turned into bone transforms by hand (two-bone IK
  for limbs, a verlet chain for the cape). Two draws: him and his outline
  (`hero_outline.gdshader`, an inverted hull; TANGENT holds the welded normal).
- `hero.gdshader`: house light, plus UV.x = dyed skin (Cosmetics outfit),
  UV.y = heats up with Heavy Hands, `halo` for skills, a sky rim light, and the
  same OUTPUT_IS_SRGB block as house.gdshader.
- `HeroInk`: trail, flames, whirlwind, sparks, puffs and rings in one
  ImmediateMesh. After-images (Quickstep): three extra skeletons sharing the mesh.
- Cost, measured by `tools/shoot_hero.gd -- out.png time`: 0.14 ms a frame
  fighting, 0.6 ms with War Cry, Fortune, Blade Storm and Quickstep all on.

## Pictures of him

`godot --path . res://scenes/test/shoot_hero.tscn -- out.png WHAT` with WHAT one of
`gear` (all eight sets from the road camera; `front=yes` from the front),
`swings`, `run`, `gestures`, `mirror`, `beat` (a real fight, `taps=11` for
tapping), a skill id or several joined by `+`, `escape`, `level`, `time`.

Icons: 9 x 9 tiles of 176 px. Rows weapon, helmet, chest, gloves, legs, boots,
ring, cape, Stardust hats; column 8 is the dark shape of an empty slot.
`GearIcons.of(slot, look)` and `GearIcons.empty(slot)`.
