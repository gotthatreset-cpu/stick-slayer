# The lands: how they are made and drawn

## Made beforehand (Blender, `tools/blender/`)

`make_land.py <land>` builds one land and writes two files:

- `assets/models/lands/<land>.glb`: six **tiles** (`tile_a` to `tile_d`, `tile_out`,
  `tile_in`), each 12 m of road with the island round it, and one mesh per
  **kind** of thing that stands about (trees, bushes, rocks, tufts, flowers...).
- `data/lands/<land>.json`: for every tile and kind, where each one stands
  (x, side, height, turn, size), and where on each tile something shines (`lamps`).

`make_land.py common` writes `common.glb`: milestones, a boss's banners, braziers,
stakes, the skull sign, bones, what each kind of world adds (leaf piles, gourds,
lantern poles, candy trees, ember rocks...), far clouds and the islands below.

What a land is made of is `tools/blender/land_list.py`: ground, path and cliff
colours, its bridge, its kinds with counts and bands, and its **stories**, the
things put down by hand (a vegetable garden behind a fence, a woodcutter's hut,
a frozen boat, a lander...). Stories are baked into their tile, so they cost no
draw call. The models come from `land_things.py` (new, made to be seen from
above), `roadside_things.py` (signs, lamps, walls, carts, ruins) and the old
game's `hillside_things.py`.

All of it: flat faces, colours in vertex colours, **alpha = how little it
shines** (1 not at all), no normals (the shader works them out), Z up in
Blender = Y up in Godot, side = -y. The .glb imports have LODs, shadow meshes and
tangents switched off in their `.import` files.

Each tile is the same at both ends (far edge at side -8.8, near edge at +6.4), so
any can follow any. The path is flagstones from a jittered lattice, cut into
cells, worn at the corners, some missing at the edges. The cliff is rings of
rock going down and in, with roots hanging and shelves sticking out. `out` ends
the island with a bridge to the tile's end; `in` takes it up again.

Other pictures: `make_logo.py` + `tools/pack_logo.py` (assets/sprites/logo.png),
`make_app_icon.py` + `tools/pack_app_icon.py` (assets/icons, icon.png, icon.ico),
`tools/shoot_badges.gd` (assets/sprites/land_badges.png, photographs of the real
lands for ZoneBadge: run it again after a land changes).

## Drawn in the game (`scripts/game3d/`)

- `Road`: where the road goes. `Road.origin` is where the picture counts from;
  GameWorld moves it up behind him every 3 km (signal `rebased`), so nothing
  shakes after a night of running. `Road.spot()` takes it off.
- `LandKit`: one land's .glb and .json, fetched and unpacked on threads.
- `LandView`: lays the tiles that can be seen (15 m behind him to 21 m ahead),
  each a pooled MeshInstance3D, and fills one MultiMesh per kind with numbers
  worked out in Blender. Nothing is built while he runs. Where one land ends
  (`border_ahead()`) an `out` tile and an `in` tile with a bridge are laid.
  Also the **marks**: before every boss a skull sign, a milestone with the stage
  on it, banners, braziers, stakes and bones that come up out of the ground; and
  two of the world's own things on every tile.
- `land.gdshader`: bends the straight tiles to `Road.bend()`, sways what grows,
  turns green things towards the world's leaf colour and washes everything
  towards its tint, works out flat normals, converts colours on the PC renderer.
- `LandAir`: sun, shade, fog, the sky behind (`land_sky.gdshader`: colours,
  stars, northern lights, lightning), clouds and islands far below, glows over
  lamps (`land_glow.gdshader`). Each land's light runs into the next one's over
  the bridge between them; it gets later with every stage of a land; a boss
  darkens and reddens it, and it brightens when the boss falls. On the PC
  (Compatibility renderer, sRGB light) sun and shade are turned to match the phone.
- `LandWeather`: rain, snow, ice dust, grit, pollen, and what the world adds
  (falling leaves, fireflies, petals, embers): screen-space sheets, one draw
  call each. Lines of wind when he runs fast.

`data/zones.json`: each land's sky, fog, light and shade, weather, wind; and the
**themes**: world 1 is spring, 2 autumn, 3 a night of lanterns, 4 candy dusk,
5 ash and embers, then round again with the colours turned.

## Measuring

`tools/measure_frames.gd` (scenes/test/measure_frames.tscn) runs him at 25 m/s
through all eight lands and prints frame times, draw calls and triangles.
`tools/shoot.gd` has `land=N` to look at one land.
