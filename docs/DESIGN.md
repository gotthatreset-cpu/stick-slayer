# Stick Slayer - how it is put together

An incremental game in the manner of the side-scrolling clicker RPGs: a small
adventurer runs along a road by himself, meets monsters, hits them; you tap to hit
harder. Godot 4.7.2, GDScript, phone (upright) and PC (wide). The fight is 3D,
seen from above at an angle; everything else is flat on top of it.

**It is dark.** A dead land at night, a hero who came back wrong, and things with
coals for eyes. Grim, dry and never gory: bones, graves and fire, no wounds. Nothing
is cute, and no joke is cheerful. Colours: black iron, oxblood, old bone, embers.

**Its names, pictures and words are its own.** The game is public. Copy no other
game's characters, art, sounds, text, skill names or logo, and make nothing that
looks like a known character.

## The loop

- A **world** is 100 stages. A stage is 10 monsters; every 5th is one **boss**
  against a 30 s clock. Lose, and he is put back a stage with auto-advance off.
- Monsters drop **gold** (gear: 8 slots, three offers at a time, levels, every
  10th level a jump) and **experience** (levels: one skill point each).
- The **tree** (792 nodes, `tools/design/make_tree.py`) has the numbers and the
  skills: six arms of a hexagon, then three belts of constellations, then six
  legends. Inner nodes add, outer ones multiply. `Hero.tree_sums()` adds it all
  up once for each change.
- **Energy** pays for taps (one each; his own swings bring it back) and for
  the four skills that are blows: Flurry, Heavy Hands, Blade Storm, Titan Strike.
  **Mana** (from waiting) pays for the other five. Hover
  over a skill, or keep a finger on it, and the bar shows what it would take; a
  finger works a skill when it goes UP, so it can slide off.
- The **rush**: every monster that falls to one blow while he is being tapped
  along adds to `Battle.rush`, 0 to 1, up to 2.7 times his pace, with his heels on
  fire. A tap between two monsters waits and lands on the next.
- The **Automator** (a node, `autoload/automator.gd`) follows a plan: a list of
  lines, each an *omen* (when) and an *order* (what). Ten times a second the
  first line from the top whose omen holds and whose order is ready is carried
  out. Omens, orders, more lines and two more plans are bought in a tree of its
  own (48 nodes, `tools/design/make_automator.py`) with Automator points: 6 with
  the node, 36 in the great tree, the rest as Brass Cogs in the Bazaar. All of
  it stays through ascending and transcending.
- From level 10 the tree has five more branches, the **paths** (`data/paths.json`, written
  by `tools/design/make_paths.py`, which must run before `make_tree.py`: that one moves
  the arms apart to let them through; `PathArts` does the fighting). Each begins at a gate
  by the middle, which turns him into whoever stands in it, and has 25 stars behind it.
  They are in `Hero.nodes` like all others, ids `pa_`, but count only while `Hero.path` is
  theirs; between gates he has learnt he changes over for nothing. They bring 26 points of
  their own (`path_points()`: two at level 10, one every third level) that are good for
  nothing else, or it would be cleverest to spend them elsewhere; past those they take any.
  They must be equally quick, to within a twentieth, after one world and after two:
  `playthrough.tscn -- path=ID`. Each has a gauge (`PathGauge`) and a body of its own.
- **Artifacts** (`data/artifacts.json`): twelve, three worn, made and bettered with
  shards from bosses he beats for the first time in a world, and from challenges. For good.
- **Challenges** (`Trial`, `data/trials.json`): six, in the fight itself. Foes are
  so many seconds of all he can do, so they stay as hard as they were; weighed for
  each path. Gold opens a tougher rank.
- **Plans** (`Planner`): three lists of stars, drawn on the tree or ready-made.
  Points go into them by themselves. As text a plan begins with STARS1.
- **Traits** (`data/traits.json`): each world from the second on has one, from the
  fourteenth on two; each is good and bad at once.
- Finishing a world opens the next. Gold and gear stay behind; level, tree,
  Stardust and looks go along, and each finished world is a Crown: more damage.
- After the first world he can **ascend**: back to world 1 without Crowns, with
  **Embers** for `Hero.deepest`, for twelve guardians. After four worlds in one
  go he can **transcend**: Embers and guardians go too, for **Suns**, for six
  elders. `data/spirits.json`, `RebirthPage`. Level and tree are never taken.
- There is no last world. From world 13 on each is a smaller step than the ones
  before (`far_hp`): the road goes on instead of stalling, with deeds up to 35.
- After the first world he can raise a **clan** (`Clan`, `data/clan.json`,
  `ClanPage`): dead he digs up and trains, hunts that go by the clock on the wall
  and go on while the game is shut, contracts, a hall of eleven rooms, a god under
  it for half a minute of tapping, and wars of eight hours with other clans. The
  others are made up by the game: there is no server. Nothing resets it. It earns
  Renown, and is meant to last: level 100 after about 9,700 hours.
  `scenes/test/clan_years.tscn` plays ten thousand hours of it in half a minute.
- **Stardust** (bosses the first time, deeds) buys brews in the Bazaar, and looks.
- Away, he goes on at half pace, for up to eight hours.
- A save can be a **text file** (`SaveFile`): squeezed, locked with AES-256 and
  sealed, so that one changed letter keeps it shut. The key is in the game and the
  source is public: it keeps out the curious, not the determined. Saves > To file,
  and Load a save, which only ever fills an empty one. Windows and Android have
  their own window for files; an iPhone shows the game's folder in the Files app.
  All of them can copy and paste it.

## Who is who

| | |
|---|---|
| `Content` | data/*.json: monsters, gear, skills, tree, bazaar, spirits, balance |
| `Clan` | the clan: members, hunts, hall, god, war. Saved; adds to his stats |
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
| `Unlocks` | what he has not come to yet, which the interface leaves out, and the word when it opens |
| `Board` | the leaderboard: one card online for each player with an account and a name |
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
godot --headless --path . res://scenes/test/make_endgame.tscn -- out=FILE.txt clan=CLAN.json until=42   a save from the far end
godot --path . res://scenes/test/play_through.tscn -- FOLDER part=start|worlds|ways   plays with a finger
godot --path . res://scenes/test/measure_frames.tscn -- 390 844 paths=yes   what a fight costs on every path
python tools/progress_graphs.py OUT.html tapping=A.csv idle=B.csv long=C.csv paths=D.txt   how it progresses
godot --path . res://scenes/test/look_at_save.tscn -- FOLDER size=390x844 file=FILE.txt   every page of a save
```
