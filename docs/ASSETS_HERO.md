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
| `assets/models/hero/body.glb` | hips, chest, head, upper_arm, forearm, hand, thigh, shin, foot; and `_under` versions of chest, head, upper_arm and foot for when armour, a helmet or boots cover them |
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

## Who he is

A small adventurer: copper hair that will not lie down with a short tail at his
neck (it shows under every helmet), big eyes, freckled cheeks, a purple tunic
with a scarf, belt and pouch, brown trousers, worn shoes. His head is drawn 1.14
times as large as it is modelled (`HeroBody.HEADY`), hats and all.

In `body.glb` **plain greys and white are cloth** and take the outfit's dye;
everything else keeps its colour. So nothing of him that is not cloth may be a
plain grey, not even the white of his eyes. A paid outfit replaces the armour on
his chest and legs, so that its colour is seen.

The app icon (`make_app_icon.py`) is built from these same pieces.

## The five paths

```
blender --background --python tools/blender/make_characters.py         # assets/models/paths/*.glb
blender --background --python tools/blender/make_path_icons.py -- <dir>   # 45 pictures
godot --path . res://scenes/test/shoot_hero.tscn -- out.png portraits
```

Frankenstein, the vampire, the werewolf (and the beast he turns into), the
necromancer and the reaper, on the same 22 bones as the man, so gear, outline and
IK work as they are. What moves is `PathMoves`; who follows him, `PathCrew`; what
flies, `FxPaths`. The heads are our own: nobody's film. The beast's mesh is sewn
piece by piece beforehand (`HeroBody._look_ahead`), or turning into him would cost 50 ms.

## In the game

- `HeroBody` sews body + gear + cape into ONE skinned mesh when he changes
  clothes (about 5 ms on a PC), with a 22-bone skeleton without parents; a pose
  (`HeroMoves`, 31 numbers) is turned into bone transforms by hand (two-bone IK
  for limbs, a verlet chain for the cape). Two draws: him and his outline
  (`hero_outline.gdshader`, an inverted hull; TANGENT holds the welded normal).
- `hero.gdshader`: house light, plus UV.x = dyed cloth (Cosmetics outfit),
  UV.y = heats up with Heavy Hands, `halo` for skills, a sky rim light, and the
  same OUTPUT_IS_SRGB block as house.gdshader.
- `HeroInk`: trail, flames, whirlwind, sparks, puffs and rings in one
  ImmediateMesh. After-images (Quickstep): three extra skeletons sharing the mesh.
- Cost, measured by `tools/shoot_hero.gd -- out.png time`: 0.14 ms a frame
  fighting, 0.6 ms with War Cry, Fortune, Blade Storm and Quickstep all on.

## Pictures of him

`godot --path . res://scenes/test/shoot_hero.tscn -- out.png WHAT` with WHAT one of
`gear` (all eight sets from the road camera; `front=yes` from the front), `face`,
`swings`, `run`, `gestures`, `mirror`, `beat` (a real fight, `taps=11` for
tapping), a skill id or several joined by `+`, `escape`, `level`, `time`.

Icons: 9 x 9 tiles of 176 px. Rows weapon, helmet, chest, gloves, legs, boots,
ring, cape, Stardust hats; column 8 is the dark shape of an empty slot.
`GearIcons.of(slot, look)` and `GearIcons.empty(slot)`.
