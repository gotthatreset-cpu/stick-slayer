# Stick Slayer - how it is put together

An incremental game in the manner of the side-scrolling clicker RPGs: a small
adventurer runs along a road by himself, meets monsters, hits them; you tap to hit
harder. Godot 4.7.2, GDScript, phone (upright) and PC (wide). The fight is 3D,
seen from above at an angle; everything else is flat on top of it.

**Its names, pictures and words are its own.** The game is public. Copy no other
game's characters, art, sounds, text, skill names or logo, and make nothing that
looks like a known character.

## The loop

- A **world** is 100 stages. A stage is 10 monsters; every 5th is one **boss**
  against a 30 s clock. Lose, and he is put back a stage with auto-advance off.
- Monsters drop **gold** (gear: 8 slots, three offers at a time, levels, every
  10th level a jump) and **experience** (levels: one skill point each).
- The **tree** (127 nodes, `tools/design/make_tree.py`) has the numbers and the
  skills. **Skills** cost energy (from swinging) or mana (from waiting).
- **Autopilot** (a node) uses chosen skills and can buy gear.
- Finishing a world opens the next. Gold and gear stay behind; level, tree,
  Stardust and looks go along, and each finished world is a Crown: more damage.
- **Stardust** (bosses the first time, deeds) buys brews in the Bazaar, and looks.
- Away, he goes on at half pace, for up to eight hours.

## Who is who

| | |
|---|---|
| `Content` | data/*.json: monsters, gear, skills, tree, bazaar, balance |
| `Hero` | everything he has and is: `stat(key)`, gold, gear, tree, worlds. Saved |
| `Battle` (`scripts/battle/`) | the fight, in numbers: `step`, `click`, `use_skill`, `go_to_stage`, `set_auto_advance`, `monsters`, `boss_clock`, `target()`. Group "battle" |
| `EventBus` | every signal, with what each means |
| `Road` (`scripts/game3d/`) | where the road goes (+X for ever, winding a little) and which land is where; `Road.spot(at, side, over)` |
| `GameWorld` | Node3D: road, camera, views. Group "world". `spot()` -> Vector3, `place()` -> the same on the SCREEN |
| `LandView`, `MonsterView`, `HeroView`, `FightFx` | draw; decide nothing. `FightFx.flat` is a CanvasLayer over the world and under the HUD |
| `House` | the one material: vertex colours, flat faces. `House.model(path, with)` |
| `Layout` | where fight, skills, dock and top strip are, upright and wide |
| `PanelHost` | the dock: `open("gear")`, `close()`, `showing`. Group "panels" |
| `Hud`, `Ceremony` | always-on parts; big moments |
| `SaveManager`, `Settings`, `Platform`, `UiTheme`, `AudioManager`, `Cosmetics`, `Achievements` | as their first comment says |

Numbers never live in a view. A view never changes `Hero` except through the
functions meant for it. UI finds things by group, never by path.

## Rules of the house

- Typed GDScript (`untyped_declaration` warns), tabs, comments that say why.
  Plain English everywhere the player reads: short, warm, a little dry. No
  "click here", no jargon; on a phone it is a tap.
- **Phones are slow.** One atlas rather than many pictures; `InkBatch` for many
  small flat shapes; no node per number, spark or coin: pools. Nothing allocated per
  frame that could be kept. 60 frames a second with storms of hits (20 a second).
- Everything must fit upright at 590x1280 and 720x1280, and wide at 1280x720
  and 1920x1080, with the notch (`Platform` insets). Buttons at least 44 high.
- **The picture**: a high three-quarter camera (pitch 38, narrow lens), the road
  running from lower left to upper right, steeper on a phone. He is about 100 px
  tall. The world is lush floating islands; what he has beaten lies on the road
  behind him. Never lose him or the monster he fights behind scenery: nothing
  taller than 0.8 m within 3 m of the road on the NEAR side (side > 0).
- **Models** are low-poly `.glb` in assets/models, made by scripts in
  `tools/blender/` through `house_glb.py`: rigid parts, flat faces, vertex colours
  (linear), no textures, no own materials. Repeated things are MultiMeshes. Whole
  fight on a phone: under ~80k triangles, ~80 draw calls, one shadowed sun.
- Icons are flat pictures rendered from those same models, packed into atlases.
- Tests and tools call `SaveManager.use_scratch_folder()` first.

## Tools

```
godot --headless --path . res://scenes/test/compile.tscn       every script loads
godot --headless --path . res://scenes/test/playthrough.tscn   plays a world in seconds
godot --path . res://scenes/test/shoot.tscn -- out.png 590 1280 stage=33 gear=9
```
