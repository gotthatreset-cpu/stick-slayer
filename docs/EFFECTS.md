# Effects and sound

Everything that flies, flashes, floats, rings or bangs in a fight, and the big
moments. None of it decides anything: it listens on EventBus and draws.

## Who draws what

| | |
|---|---|
| `FightFx` (scripts/game3d/fight_fx.gd) | the owner. Blows, deaths, flashes, the colour at the edges. BITS: sparks, rings, slashes, puffs, as rows in packed arrays, moved and drawn by one loop |
| `FxSpace` | flat pictures standing in the 3D world: ONE MultiMesh, one draw call, off the effects sheet. `facing`, `lying`, `along`, `put` |
| `FxSolids` | small solid things that tumble and bounce: chips (tinted), coins, gems. One MultiMesh each, house material |
| `FxBatch` | the same as FxSpace, flat: numbers and words, coins on their way to the HUD. One draw call each |
| `FxNumbers` | damage numbers, "+123 Gold", "+2 Stardust" |
| `FxLoot` | coins and gems burst out, bounce in 3D, then fly flat to group `gold_counter`; experience as motes to him; Stardust to `stardust_counter`. Calls `bump()` on the counter if it has one |
| `FxSkills` | each skill's burst, and what goes on while it lasts |
| `Ceremony` (scripts/ui/ceremony.gd) | the big moments |
| `AudioManager`, `SoundBank` | every sound |

Draw calls for all of it: space 1, chips 1, coins 1 (+ shadow), gems 1 (+ shadow),
numbers 1, flying coins 1, edge colour 1 (only while there is some).

**Light and paint in one call.** resources/shaders/fx.gdshader and
fx_space.gdshader blend premultiplied: a colour whose alpha is 2 or more
(`+ FxBatch.LIGHT`) is added, as light; less is laid over, as paint. Light alone
is invisible on snow, so every glow has paint under it.

**Colour on the PC.** The Compatibility renderer works in sRGB and does not
convert instance colours: fx_space.gdshader uses `OUTPUT_IS_SRGB`, as house.gdshader does.

## The pictures

```
blender --background --python tools/blender/make_fx.py -- OUT          coins, gems, chips, crown...
godot --path . res://scenes/test/fx_glyphs.tscn -- OUT/glyphs/glyphs   the letters, in the game's font
python tools/pack_fx.py OUT assets/effects/fx.png scripts/game3d/fx_sheet.gd
```

pack_fx.py draws the soft things itself (glows, rings, slashes, streaks, cracks,
the clock) and writes FxSheet, which knows where everything is. crown.png,
horns.png and book.png go beside the sheet, for the ceremony.

## Numbers

Colour by what dealt the blow: attack white, tap pale yellow, Flurry orange, Blade
Storm cyan, Heavy Hands red, Titan Strike huge and purple, a critical gold, larger,
slanted, with "!". Each arrives too big and settles; for an instant it is white.

Twenty a second stay readable because:
- blows that follow close on each other are ADDED UP in the number already there,
  which jumps again. How long it gathers grows with the rate (0.06 s to 0.42 s);
  above 9 a second all ordinary blows share one; criticals gather among themselves;
- they take turns in three lanes, which spread wider as it gets busier, and
  criticals have the middle one to themselves when it is busy;
- a new number pushes those still in its lane up out of its way (never overlaps);
- they live a little shorter when busy, and at most 26 exist.

NEVER OVER HIM. He stands behind the monster, which from this camera is under
it and to the left. Numbers start 0.6 m above the monster's head, drift up and to
the right as they rise, and are pinned to where they first showed on the screen:
the camera keeps him in one place, so a number never comes back over him when he
runs on. "+123 Gold" is smaller (60 % of a critical), drawn under the blows,
starts above the corpse, and fast deaths are added into one. A boss has no gold or
Stardust figure: its fountain and the stars flying to the counter say it, and
"Beaten!" waits 0.45 s so its last blow is seen first. Banners keep their foot
above his head. `Settings.show_damage_numbers` turns all of them off.

## Blows

Every blow: a crescent cut in the monster's own colour (deepened so it shows on
snow) with a white edge; a comic star (at most one in 0.07 s for the quick
kinds); streaks; low-poly chips of the monster that bounce on the road. A critical
adds a gold ring, more of everything, and a 35 ms "hold": the effects all but
stop while the fight goes on. Heavy Hands: a red shockwave and dust. Titan
Strike: three shockwaves, a purple column, the ground cracked open in purple for
three seconds, rocks thrown up, a gentle flash, a shake.

Camera shakes: Titan Strike, a critical on a boss, a boss arriving and dying, War
Cry. Flashes (EventBus.screen_flash_requested, drawn here): never more than one in
0.55 s, never more than 34 % strong, and fading over at least 0.2 s.

**Settings.calm** ("Less flashing and shaking"): no flashes, no shakes, no hold,
40 % of the particles, shorter plates, fewer fireworks.

## Skills

| Skill | Burst | While it lasts |
|---|---|---|
| Flurry | five orange blades in a fan, one after another, into the next one | - |
| Heavy Hands | sparks off his hands | a flame over his head for every heavy blow left, red glow, embers, ring |
| Blade Storm | | five wind-crescents at different heights and seven knives round him, a cyan ring, leaves |
| Titan Strike | | a gathering purple light over him: rays, streaks drawn in, little lightning; then the blow above |
| War Cry | rings of sound out from his mouth, bows of it ahead | warm gold from the edges of the fight, a sun of rays at his feet, sparks rising |
| Second Breath | three green streams spiral into him, leaves; then he shines and plusses go up | - |
| Quickstep | a puff at his heels | speed lines going past along the road, wind curling at his heels, teal at the edges |
| Fortune | a gold flash | coins raining on the road (fixed to it, so he runs through), glints on every monster, gold at the edges |
| Rewind | a clock over him whose hands race backwards, and a ring in the colour of the skill it gave back | - |

The twenty skills of the paths are in `FxPaths` (what lasts: `LASTING`). WEDGE and
STREAK of the sheet fade to nothing, so they are only good for glow; a thing that
has to look solid (the bone spear) is made of DOT and DISC.

Every skill also leaves a ring of its colour on the ground. A level: a pillar of
gold round him, rings, stars going up it.

## The big moments (ceremony.gd)

CanvasLayer 3, nothing takes a touch (every Control IGNOREs, and the one tap it
looks at, to cut the end of a world short, is still a blow), the game never waits.

| Moment | Where | What |
|---|---|---|
| Boss arrives | banner | slanted plates in from both sides, horned mask, its name, "Stage 15" (1.4 s) |
| Boss beaten | banner | "Beaten!" landing big, a purple tag with the stage, a fountain of coins and rays |
| Boss escaped | banner | a soft blue card, "It got away" / "So close!", and a hint from what he lacks: skill points, gear he can pay for, levels he can afford, Titan Strike unused... |
| New land | banner | the land's name on a ribbon in its colour, "A new land" |
| World finished | the whole fight | dimmed, a crown is put on, rays behind it, fireworks, "World 3 is yours" (6.4 s, a tap cuts it short) |
| Level | plate | star, "Level 12", "3 skill points to spend" |
| Skill learnt | plate | book, its name, "New skill learnt" |
| Deed | plate | cup, its name, what it was and its reward |
| Stardust (5 or more) | plate | "+50 Stardust" |

Banners and plates are in different places, so a banner and a plate may show
together and nothing is ever drawn over anything. Each has a queue. With things
waiting, each is shown faster. Levels and Stardust are added into the one up or
waiting ("Level 14" jumps). Bosses closer than 9 s together are not announced,
and their "Beaten!" only changes its stage number. A boss dead before its turn is
not announced at all, and anything that has waited 9 s is dropped. While a world
is finished nothing small is said.

## Sound

Buses Master, Music, SFX (with a hard limiter at -1 dB), Ambience; 20 SFX players.
SoundBank.SOUNDS says for each sound: volume, pitch spread, the GAP before it may
start again (what comes sooner is left out: 20 blows a second become a patter),
how many may sound at once, and a weight (who gives way when all are busy).
<id>_2.ogg and so on are takes; never the same one twice running.

It listens by itself: swishes by what dealt the blow; blows by what the monster is
made of (soft, stone, ice), a crit ringing over it; squeaks, grunts and chirps by
how it moves, now and then on a hit and always at the end with a pop or a
crumble; a boss's arrival (drums and a roar, quieter if bosses come fast), its
fall, the victory sting; the last five seconds ticking, twice as fast in the last
two; coins climbing a scale as they arrive at the counter; gear levels a semitone
higher each level, more at every tenth; skills each their own; a storm's own loop
while it blows; steps at his pace by the land underfoot; thunder in Storm Peaks
and gusts where it is windy. Music crossfades by land; a boss brings "violent"
over it after 1.2 s of fighting, and it goes again slowly. The music ducks under
the big moments.

For others: `AudioManager.click()`, `hover()`, `play(id, volume, pitch)`,
`coin()`, `duck(to, seconds)`, `set_music_mood()`. The previous game's names
(`purchase`, `chime_good`...) still work through SoundBank.ALSO.

**Made, not recorded.** tools/audio/make_sounds.py synthesises all 53 of them (102
files with the takes) from sines, noise, filters and a little room, seeded, so
the same every time. Run with Blender's Python, which has numpy, and its
libsndfile writes the Ogg Vorbis (tools/audio/ogg.py). The recordings of the old
game that this one does not use (breathing, the boulder, climbing, sheep, chimes)
are gone. assets/audio/CREDITS.md says what is whose.

### Measured, because nobody can listen here

`tools/audio/measure.py` reads every file back: length, peak, loudest 50 ms (what
one hears), the ends (dB, so no click), DC, the middle of its spectrum, the share
over 6 kHz (shrill). "Wrong" at the foot lists what fails; ui_click and
ui_hover are recorded clicks, abrupt on purpose.

The MIX, measured through a capture on the Master bus with `--audio-driver Dummy`
(tools/shoot_fx.gd `sound=yes`), over three seconds of each, music and wind in:

| What | Peak dB | RMS dB |
|---|---|---|
| ordinary blows, 2 a second | -11.1 | -23.8 |
| a patter of 20 a second, mixed, crits | -7.3 | -21.7 |
| a kill | -9.3 | -28.1 |
| a chest | -8.6 | -23.1 |
| a boss falls | -3.2 | -16.0 |
| Titan Strike | -2.5 | -17.4 |
| War Cry | -7.4 | -20.0 |
| Blade Storm blowing | -8.8 | -22.8 |
| a world finished | -5.2 | -18.3 |

Twenty blows a second are only 2 dB louder than two, and nothing clips.

| File | Seconds | Peak dB | Loudest 50 ms dB | Ends dB | DC | Middle Hz | Over 6 kHz |
|---|---|---|---|---|---|---|---|
| `night_loop` | 24.00 | -16.4 | -22.0 | loop, -54.8 | -0.0000 | 595 | 0.0% |
| `boss_arrives` | 2.25 | -5.0 | -13.5 | -64 | -0.0000 | 214 | 0.0% |
| `boss_down` | 1.50 | -7.9 | -14.0 | -109 | -0.0001 | 311 | 0.0% |
| `boss_lost` | 1.79 | -9.7 | -17.0 | -80 | -0.0000 | 486 | 0.0% |
| `boss_roar` | 1.52 | -5.8 | -14.0 | -94 | 0.0000 | 633 | 0.1% |
| `boss_roar_2` | 1.52 | -4.6 | -14.0 | -88 | 0.0000 | 638 | 0.1% |
| `boss_thud` | 0.75 | -8.3 | -14.5 | -70 | -0.0001 | 180 | 0.0% |
| `boss_thud_2` | 0.75 | -8.6 | -14.5 | -75 | -0.0001 | 160 | 0.0% |
| `boss_tick` | 0.09 | -8.4 | -20.1 | -53 | -0.0000 | 1329 | 0.0% |
| `boss_tick_2` | 0.09 | -8.0 | -20.0 | -58 | 0.0000 | 1068 | 0.1% |
| `brew` | 1.25 | -12.1 | -18.0 | -81 | -0.0000 | 865 | 0.3% |
| `chest_open` | 2.00 | -8.6 | -17.1 | -60 | -0.0000 | 1482 | 0.1% |
| `coin` | 0.34 | -13.2 | -20.9 | -62 | -0.0000 | 1683 | 0.3% |
| `coin_2` | 0.34 | -13.4 | -21.1 | -67 | -0.0000 | 1697 | 0.3% |
| `coin_3` | 0.34 | -12.6 | -21.0 | -65 | -0.0000 | 1683 | 0.3% |
| `coin_drop` | 0.34 | -11.3 | -23.0 | -79 | 0.0000 | 1495 | 0.0% |
| `coin_drop_2` | 0.33 | -12.7 | -23.0 | -109 | -0.0000 | 1289 | 0.0% |
| `coin_drop_3` | 0.34 | -12.0 | -23.1 | -94 | -0.0000 | 1425 | 0.0% |
| `deed` | 1.03 | -9.6 | -17.5 | -65 | -0.0000 | 1046 | 0.3% |
| `gear_buy` | 0.99 | -8.8 | -17.0 | -57 | -0.0000 | 961 | 0.1% |
| `gear_level` | 0.20 | -12.1 | -20.0 | -56 | 0.0000 | 939 | 0.0% |
| `gear_level_2` | 0.20 | -11.3 | -20.0 | -60 | 0.0000 | 951 | 0.0% |
| `gear_level_3` | 0.20 | -11.9 | -20.1 | -61 | 0.0000 | 940 | 0.0% |
| `gear_tenth` | 1.25 | -8.8 | -16.5 | -66 | -0.0000 | 944 | 0.1% |
| `gem_ping` | 0.69 | -13.4 | -20.1 | -60 | 0.0000 | 1962 | 0.8% |
| `gem_ping_2` | 0.69 | -12.4 | -20.0 | -63 | 0.0000 | 2624 | 4.5% |
| `gem_ping_3` | 0.69 | -13.0 | -20.2 | -61 | -0.0000 | 2950 | 4.5% |
| `hit_crit` | 0.55 | -8.6 | -15.5 | -53 | -0.0000 | 605 | 0.3% |
| `hit_crit_2` | 0.55 | -8.5 | -15.6 | -49 | -0.0001 | 639 | 0.3% |
| `hit_crit_3` | 0.55 | -9.0 | -15.5 | -59 | -0.0001 | 598 | 0.2% |
| `hit_hard` | 0.20 | -11.0 | -18.5 | -54 | -0.0001 | 458 | 0.1% |
| `hit_hard_2` | 0.20 | -9.5 | -18.5 | -59 | -0.0003 | 490 | 0.2% |
| `hit_hard_3` | 0.20 | -8.3 | -18.5 | -58 | -0.0002 | 539 | 0.2% |
| `hit_hard_4` | 0.20 | -10.8 | -18.5 | -59 | -0.0003 | 565 | 0.2% |
| `hit_ice` | 0.26 | -8.4 | -19.0 | -55 | -0.0001 | 1048 | 0.4% |
| `hit_ice_2` | 0.26 | -8.4 | -19.0 | -53 | -0.0001 | 1103 | 0.3% |
| `hit_ice_3` | 0.26 | -7.8 | -19.0 | -52 | -0.0001 | 1167 | 0.3% |
| `hit_soft` | 0.20 | -11.7 | -18.0 | -63 | -0.0003 | 276 | 0.0% |
| `hit_soft_2` | 0.20 | -11.7 | -18.0 | -62 | -0.0002 | 300 | 0.0% |
| `hit_soft_3` | 0.20 | -11.1 | -18.0 | -63 | -0.0002 | 341 | 0.0% |
| `hit_soft_4` | 0.20 | -11.5 | -18.1 | -61 | -0.0002 | 371 | 0.1% |
| `hit_titan` | 2.60 | -3.4 | -11.5 | -51 | 0.0002 | 323 | 0.6% |
| `learn` | 0.71 | -10.9 | -18.0 | -72 | -0.0000 | 704 | 0.1% |
| `learn_skill` | 1.69 | -7.3 | -16.5 | -66 | -0.0000 | 1090 | 0.4% |
| `level_up` | 1.27 | -5.9 | -15.4 | -63 | -0.0000 | 987 | 0.7% |
| `mob_chirp` | 0.22 | -13.5 | -22.1 | -80 | 0.0000 | 1600 | 0.7% |
| `mob_chirp_2` | 0.22 | -13.8 | -22.0 | -71 | 0.0000 | 1589 | 0.7% |
| `mob_chirp_3` | 0.22 | -14.5 | -22.0 | -85 | 0.0000 | 1375 | 0.5% |
| `mob_crumble` | 0.46 | -7.5 | -18.0 | -55 | -0.0001 | 859 | 0.5% |
| `mob_crumble_2` | 0.46 | -6.8 | -18.1 | -57 | -0.0001 | 956 | 0.5% |
| `mob_crumble_3` | 0.46 | -5.9 | -18.0 | -59 | -0.0001 | 1057 | 0.5% |
| `mob_grunt` | 0.26 | -13.1 | -19.5 | -92 | -0.0000 | 639 | 0.0% |
| `mob_grunt_2` | 0.26 | -12.3 | -19.5 | -103 | -0.0000 | 628 | 0.0% |
| `mob_grunt_3` | 0.26 | -13.0 | -19.5 | -96 | -0.0000 | 638 | 0.0% |
| `mob_grunt_4` | 0.26 | -11.7 | -19.5 | -104 | 0.0000 | 638 | 0.0% |
| `mob_pop` | 0.34 | -13.1 | -18.0 | -83 | 0.0001 | 517 | 0.5% |
| `mob_pop_2` | 0.34 | -11.9 | -18.0 | -78 | -0.0000 | 587 | 0.6% |
| `mob_pop_3` | 0.34 | -11.7 | -18.0 | -69 | -0.0000 | 674 | 0.8% |
| `mob_pop_4` | 0.34 | -11.6 | -18.1 | -78 | -0.0000 | 765 | 1.0% |
| `mob_squeak` | 0.17 | -16.8 | -21.2 | -85 | -0.0000 | 1242 | 0.0% |
| `mob_squeak_2` | 0.19 | -16.5 | -20.9 | -85 | -0.0000 | 1328 | 0.0% |
| `mob_squeak_3` | 0.21 | -16.0 | -21.0 | -86 | -0.0000 | 1128 | 0.0% |
| `mob_squeak_4` | 0.23 | -16.3 | -21.1 | -88 | 0.0000 | 1167 | 0.0% |
| `new_land` | 2.29 | -7.7 | -17.5 | -98 | -0.0000 | 731 | 0.8% |
| `nope` | 0.27 | -14.8 | -19.9 | -100 | -0.0000 | 295 | 0.0% |
| `rain` | 34.00 | -8.2 | -21.5 | loop, -28.7 | -0.0000 | 1939 | 4.5% |
| `rocket_pop` | 0.95 | -9.1 | -17.0 | -60 | -0.0000 | 293 | 0.1% |
| `rocket_pop_2` | 1.65 | -10.7 | -17.0 | -64 | -0.0000 | 242 | 0.1% |
| `rocket_pop_3` | 0.96 | -9.1 | -17.0 | -58 | -0.0000 | 375 | 0.2% |
| `rocket_up` | 0.62 | -14.7 | -25.2 | -99 | 0.0000 | 1952 | 4.3% |
| `skill_breath` | 1.42 | -6.5 | -18.0 | -97 | 0.0000 | 1919 | 5.1% |
| `skill_end` | 0.35 | -15.0 | -26.2 | -95 | 0.0000 | 2476 | 8.5% |
| `skill_flurry` | 0.42 | -7.9 | -18.7 | -76 | 0.0000 | 2332 | 0.2% |
| `skill_fortune` | 1.44 | -7.0 | -17.0 | -102 | 0.0000 | 1708 | 2.1% |
| `skill_heavy` | 0.90 | -7.9 | -15.5 | -67 | -0.0000 | 293 | 0.2% |
| `skill_quickstep` | 0.55 | -5.8 | -17.6 | -94 | -0.0000 | 2268 | 0.9% |
| `skill_ready` | 0.36 | -17.0 | -25.1 | -83 | 0.0000 | 1021 | 0.1% |
| `skill_rewind` | 1.20 | -9.3 | -17.5 | -63 | 0.0000 | 1025 | 0.2% |
| `skill_storm` | 0.85 | -5.5 | -17.7 | -81 | 0.0000 | 2735 | 8.8% |
| `skill_titan` | 1.27 | -7.8 | -16.7 | -99 | 0.0000 | 1734 | 4.7% |
| `skill_warcry` | 2.30 | -5.3 | -14.5 | -75 | -0.0001 | 629 | 0.0% |
| `stage_clear` | 0.49 | -15.0 | -22.9 | -75 | -0.0000 | 685 | 0.1% |
| `stardust` | 1.74 | -8.7 | -17.9 | -73 | -0.0000 | 1392 | 0.2% |
| `step_dirt` | 0.69 | -2.4 | -19.7 | -38 | -0.0001 | 1619 | 1.0% |
| `step_dirt_2` | 0.67 | -3.2 | -19.4 | -28 | -0.0002 | 2599 | 3.3% |
| `step_dirt_3` | 0.67 | -8.9 | -19.8 | -34 | -0.0001 | 2449 | 3.9% |
| `step_dirt_4` | 0.59 | -2.1 | -20.4 | -34 | -0.0003 | 1200 | 0.9% |
| `step_grass` | 0.32 | -6.7 | -19.5 | -27 | -0.0004 | 360 | 0.0% |
| `step_grass_2` | 0.32 | -7.8 | -19.6 | -35 | -0.0002 | 647 | 0.1% |
| `step_grass_3` | 0.32 | -7.3 | -19.7 | -34 | -0.0002 | 593 | 0.1% |
| `step_grass_4` | 0.32 | -5.5 | -19.3 | -28 | -0.0005 | 346 | 0.0% |
| `step_grass_5` | 0.32 | -6.1 | -19.6 | -32 | -0.0004 | 362 | 0.0% |
| `step_ice` | 0.19 | -7.7 | -20.4 | -37 | -0.0006 | 473 | 0.0% |
| `step_ice_2` | 0.17 | -7.0 | -20.6 | -34 | -0.0004 | 604 | 0.0% |
| `step_ice_3` | 0.17 | -6.2 | -20.7 | -35 | -0.0005 | 552 | 0.0% |
| `step_ice_4` | 0.17 | -7.4 | -20.6 | -38 | -0.0006 | 514 | 0.0% |
| `step_rock` | 0.21 | -7.3 | -20.5 | -37 | -0.0007 | 610 | 0.4% |
| `step_rock_2` | 0.21 | -6.2 | -20.4 | -35 | -0.0005 | 712 | 0.2% |
| `step_rock_3` | 0.21 | -5.2 | -20.3 | -30 | -0.0006 | 485 | 0.1% |
| `step_rock_4` | 0.21 | -6.5 | -20.4 | -37 | -0.0007 | 402 | 0.1% |
| `step_snow` | 0.16 | -5.0 | -19.6 | -57 | 0.0001 | 482 | 0.1% |
| `step_snow_2` | 0.17 | -7.7 | -18.1 | -50 | 0.0006 | 333 | 0.0% |
| `step_snow_3` | 0.17 | -8.1 | -18.2 | -47 | 0.0004 | 296 | 0.0% |
| `step_snow_4` | 0.16 | -3.2 | -19.2 | -45 | 0.0011 | 317 | 0.0% |
| `step_snow_5` | 0.16 | -5.5 | -18.4 | -54 | 0.0004 | 331 | 0.0% |
| `storm_loop` | 3.00 | -10.4 | -22.0 | loop, -63.5 | -0.0000 | 1592 | 0.3% |
| `swish` | 0.17 | -15.5 | -25.4 | -78 | 0.0000 | 1940 | 0.1% |
| `swish_2` | 0.19 | -16.2 | -25.4 | -84 | 0.0000 | 2122 | 0.1% |
| `swish_3` | 0.21 | -14.9 | -25.3 | -98 | -0.0000 | 2361 | 0.2% |
| `swish_4` | 0.17 | -13.8 | -25.3 | -69 | -0.0000 | 2458 | 0.2% |
| `swish_5` | 0.19 | -14.5 | -25.3 | -76 | 0.0000 | 2516 | 0.2% |
| `swish_big` | 0.42 | -7.7 | -19.1 | -90 | 0.0000 | 1685 | 4.1% |
| `swish_big_2` | 0.42 | -8.1 | -19.1 | -86 | -0.0000 | 1909 | 5.1% |
| `thunder` | 4.50 | -2.7 | -10.1 | -77 | 0.0000 | 204 | 0.0% |
| `ui_click` | 0.04 | -3.5 | -17.9 | -16 | 0.0003 | 1086 | 0.0% |
| `ui_close` | 0.16 | -14.9 | -26.0 | -67 | 0.0000 | 1956 | 7.1% |
| `ui_hover` | 0.03 | -8.3 | -22.1 | -24 | -0.0003 | 1174 | 0.1% |
| `ui_open` | 0.16 | -15.5 | -25.0 | -59 | 0.0000 | 1767 | 5.6% |
| `victory` | 2.60 | -3.6 | -14.1 | -70 | -0.0000 | 834 | 0.1% |
| `wind_gust` | 4.00 | -8.4 | -15.7 | loop, -120.0 | 0.0000 | 583 | 0.0% |
| `wind_heavy` | 32.00 | -7.7 | -17.5 | loop, -35.6 | 0.0000 | 588 | 0.0% |
| `wind_light` | 40.00 | -11.2 | -20.9 | loop, -36.3 | 0.0000 | 574 | 0.0% |
| `world_done` | 6.40 | -4.5 | -13.5 | -66 | -0.0001 | 966 | 0.3% |
| `xp_blip` | 0.12 | -20.2 | -25.2 | -78 | 0.0000 | 1142 | 0.0% |
| `xp_blip_2` | 0.12 | -20.2 | -25.2 | -76 | -0.0000 | 1285 | 0.0% |

Wrong: ui_click.ogg: clicks; ui_hover.ogg: clicks

## Looking and measuring

```
godot --path . --fixed-fps 60 res://scenes/test/shoot_fx.tscn -- OUT.png 590 1280 \
    what=hits,crit,patter,kill,chest,boss_dies,titan,m_world at=0.05,0.2,0.5,1 tall=300
godot --path . res://scenes/test/shoot_fx.tscn -- cost 590 1280
```

A sheet: a row to each effect, a column to each moment, the fight cut out
(`whole=yes` for the window). `--fixed-fps` makes the moments exact. The list of
what can be staged is at the top of tools/shoot_fx.gd.

COST on this PC (8 s each, vsync off), "storm": 20 blows a second, a death every
third of a second with its coins, Blade Storm + War Cry + Fortune going:

| | effects a frame | worst frame | pictures | coins etc. | draw calls |
|---|---|---|---|---|---|
| 590x1280, quiet | 0.06 ms | 0.87 ms | 0 | 0 | 18 |
| 590x1280, storm | 0.77 ms | 1.85 ms | 319 | 70 (all there are) | 39 |
| 1280x720, quiet | 0.04 ms | 0.28 ms | 0 | 0 | 23 |
| 1280x720, storm | 0.71 ms | 1.22 ms | 334 | 53 | 53 |

The coins, gems and chips cast shadows, which is most of the extra draw calls.

## The boss's hoard, and the road on fire

`FxLoot.hoard` is the heap behind a boss: as many coins as he has lost health,
each with a place of its own to lie (`FxSolids.lie_at`), all hopping at every
blow (`hop`). It is the player's when he falls (`burst`) and is gone if he gets
away. It is worth nothing; the gold comes from `Battle` as ever.

`FightFx._burn_the_road` lays small flames where his feet have been while
`Battle.rush` is above nothing much.

The camera does not move for a monster that falls, however many do: it steps
back for a boss and for a rush, slowly, and shakes from side to side only.

## How dark it is

`tools/blender/grim.py` is one table for the whole game: what colour each monster
and each land has gone towards, how much of its own is left, how dark it is, and
what burns in its eyes. Every script that writes a model sends its colours through
it; what shines is left alone. The light itself is in `data/zones.json`.

He carries a light (`GameWorld.torch`), and monsters and he have a rim of moonlight
in their shaders, so that on the darkest land one still sees who is there. Change
the mood there and in grim.py, never by darkening the screen.
