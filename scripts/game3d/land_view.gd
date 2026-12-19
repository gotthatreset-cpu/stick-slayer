class_name LandView
extends Node3D
## The lands: ground, path, what grows, and what stands by the road. Light, sky
## and weather are LandAir's.
##
## The road is laid in TILES of 12 m that were modelled beforehand (LandKit), a
## few round him at a time. Coming to a new one means moving a handful of meshes
## and filling some MultiMeshes with numbers worked out long ago, so running at
## 25 m a second costs no more than standing still. Nothing is built on the way.

const CHUNK := 12.0
## An island ends, and a bridge leads to the next, every this many tiles.
const BRIDGE_EVERY := 8
const COMMON := "res://assets/models/lands/common.glb"
const FACING := -0.85  ## Turned so, the front of a thing is towards the camera.

## What may be drawn at once of each of the things below.
const MOST_MARKS := 24


## One kind of one land, as it is drawn.
class Bed:
	var kind: LandKit.Kind
	var drawn: MultiMeshInstance3D
	var rows := PackedFloat32Array()


## Something put down by the road as he comes, not modelled into it.
class Mark:
	var what: String
	var at: float
	var side: float
	var turn: float = FACING
	var size: float = 1.0
	var number: String = ""


var world: GameWorld
var air: LandAir

var _kits: Dictionary[int, LandKit] = {}
## zone index -> its beds, made when its kit is there.
var _beds: Dictionary[int, Array] = {}
## Tile number -> [zone index, tile name], for those in sight.
var _laid: Dictionary[int, Array] = {}
var _shown: Dictionary[int, MeshInstance3D] = {}
var _spare: Array[MeshInstance3D] = []
var _paints: Dictionary[float, ShaderMaterial] = {}
var _stale: bool = true
var _marks: Array[Mark] = []
var _mark_beds: Dictionary[String, MultiMeshInstance3D] = {}
var _common: Dictionary[String, Mesh] = {}
var _numbers: Array[Label3D] = []
## The boss whose arena was put up last.
var _arena_of: int = -1
var _arena_at: float = 0.0
## How many tiles the beds have room for.
var _room: int = 0


func setup(new_world: GameWorld) -> void:
	world = new_world


func _ready() -> void:
	_common = LandKit.meshes_in(load(COMMON) as PackedScene)
	air = LandAir.new()
	air.name = "Air"
	air.setup(self)
	add_child(air)
	Settings.changed.connect(func() -> void: _stale = true)
	_ready_marks()


## The material for what the wind moves this much.
func paint(sway: float) -> ShaderMaterial:
	if not _paints.has(sway):
		var made := ShaderMaterial.new()
		made.shader = load("res://resources/shaders/land.gdshader") as Shader
		made.set_shader_parameter("sway", sway)
		_paints[sway] = made
		_turn_paint(made)
		if air != null:
			air.dress(made)
	return _paints[sway]


func paints() -> Array[ShaderMaterial]:
	var all: Array[ShaderMaterial] = []
	all.assign(_paints.values())
	return all


func mesh_of(what: String) -> Mesh:
	return _common.get(what)


# ------------------------------------------------------------- which land where

## Where the world counts from has moved up: everything drawn goes with it.
func rebased() -> void:
	_stale = true
	_stale_marks = true


## The road was started again somewhere else.
func start_over() -> void:
	_laid.clear()
	_themed.clear()
	_marks.clear()
	_arena_of = -1
	for index: int in _shown:
		_put_away(_shown[index])
	_shown.clear()
	kit(world.road.land_at(0.0)).finish()
	_stale = true


func kit(zone: int) -> LandKit:
	if not _kits.has(zone):
		_kits[zone] = LandKit.of(String(ZoneManager.zone(zone)["id"]))
	return _kits[zone]


## The next place ahead where another land can begin: after everything that has
## been laid, with a tile to spare for the bridge there.
func border_ahead() -> float:
	var last := -1
	for index: int in _laid:
		last = maxi(last, index)
	if last < 0:
		last = floori((_at() + world.seen.y) / CHUNK)
	if _laid.has(last) and _laid[last][1] == "out":
		last += 1
	return (last + 2) * CHUNK


## The land after this one is fetched some stages before it is wanted: in a rush a
## stage takes a few seconds, and a tile that is not there yet is a hole.
func _fetch_ahead() -> void:
	var next := Hero.land_of(mini(Hero.stage + 6, Hero.STAGES))
	if next != Hero.land_of():
		kit(next).ready()


## Another land was laid ahead. Nothing of it has been drawn yet.
func laid() -> void:
	kit(int(world.road.lands.back().y)).ask()


func _at() -> float:
	return world.battle.at


func _border_at(index: int) -> bool:
	for i in range(1, world.road.lands.size()):
		if roundi(world.road.lands[i].x / CHUNK) == index:
			return true
	return false


func _breaks_off(index: int) -> bool:
	return posmod(index, BRIDGE_EVERY) == 5 and not (
		_border_at(index) or _border_at(index + 1) or _border_at(index + 2))


func _tile_for(index: int) -> String:
	if _border_at(index) or _breaks_off(index - 1):
		return "in"
	if _border_at(index + 1) or _breaks_off(index):
		return "out"
	# Each comes round once in four, in an order that changes.
	var round_ := floori(index / 4.0)
	return ["a", "b", "c", "d"][posmod(index * (1 if round_ % 2 == 0 else 3) + round_ * 2 + floori(round_ / 3.0), 4)]


# ------------------------------------------------------------------- every frame

func _process(_delta: float) -> void:
	if world.battle == null:
		return
	var from := floori((_at() + world.seen.x) / CHUNK)
	var to := floori((_at() + world.seen.y) / CHUNK)
	# Room for everything on every tile there can be, or the plants of the last
	# one would be left out until the first is behind him.
	var tiles := ceili((world.seen.y - world.seen.x) / CHUNK) + 1
	if tiles > _room:
		_room = tiles + 1
		for zone: int in _beds:
			for bed: Bed in _beds[zone]:
				bed.drawn.queue_free()
		_beds.clear()
		_stale = true
	for index in range(from, to + 1):
		if _laid.has(index):
			continue
		var zone := world.road.land_at((index + 0.5) * CHUNK)
		if not kit(zone).ready():
			continue  # its pictures are on their way
		_laid[index] = [zone, _tile_for(index)]
		_stale = true
	for index: int in _laid.keys():
		if index < from or index > to:
			_laid.erase(index)
			_stale = true
	if _stale:
		_lay_out()
	_tend_marks()


## Everything that is drawn, moved to where it is now.
func _lay_out() -> void:
	_stale = false
	for index: int in _shown.keys():
		if not _laid.has(index):
			_put_away(_shown[index])
			_shown.erase(index)
	var zones: Dictionary[int, bool] = {}
	for index: int in _laid:
		var zone := int(_laid[index][0])
		zones[zone] = true
		if not _shown.has(index):
			_shown[index] = _take_tile(kit(zone).tiles[_laid[index][1]])
		_shown[index].position = Vector3(index * CHUNK - Road.origin, 0.0, 0.0)
	for zone: int in zones:
		if not _beds.has(zone):
			_beds[zone] = _make_beds(kit(zone))
	for zone: int in _beds.keys():
		if zones.has(zone):
			_fill_beds(zone)
		elif zone != world.road.lands.back().y:
			for bed: Bed in _beds[zone]:
				bed.drawn.queue_free()
			_beds.erase(zone)
			_kits.erase(zone)
	for made: ShaderMaterial in _paints.values():
		_turn_paint(made)
	_themed = _theme_marks()
	_draw_marks()
	air.lamps_changed(_laid, _kits)


func _turn_paint(made: ShaderMaterial) -> void:
	made.set_shader_parameter("turns", Vector2(
		fmod(Road.origin * Road.WAVES[0].y, TAU), fmod(Road.origin * Road.WAVES[1].y, TAU)))


func _take_tile(mesh: Mesh) -> MeshInstance3D:
	var tile: MeshInstance3D
	if _spare.is_empty():
		tile = MeshInstance3D.new()
		tile.material_override = paint(0.0)
		# The road bends in the shader, which nobody else knows.
		tile.extra_cull_margin = 4.0
		add_child(tile)
	else:
		tile = _spare.pop_back()
		tile.visible = true
	tile.mesh = mesh
	return tile


func _put_away(tile: MeshInstance3D) -> void:
	tile.visible = false
	_spare.append(tile)


func _make_beds(from: LandKit) -> Array[Bed]:
	var made: Array[Bed] = []
	for kind: LandKit.Kind in from.kinds:
		var bed := Bed.new()
		bed.kind = kind
		bed.drawn = _many(kind.mesh, kind.most * _room, kind.sway, kind.shadow)
		bed.rows.resize(bed.drawn.multimesh.instance_count * LandKit.STRIDE)
		made.append(bed)
	return made


func _many(mesh: Mesh, most: int, sway: float, shadow: bool) -> MultiMeshInstance3D:
	var drawn := MultiMeshInstance3D.new()
	drawn.multimesh = MultiMesh.new()
	drawn.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	drawn.multimesh.mesh = mesh
	drawn.multimesh.instance_count = maxi(most, 1)
	drawn.multimesh.visible_instance_count = 0
	drawn.material_override = paint(sway)
	drawn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow \
		else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(drawn)
	return drawn


## What is laid, as a box. Said outright, because working it out from hundreds
## of things is slow, and no larger than it is: the sun's shadows are only as
## fine as the box they have to cover.
func _box() -> AABB:
	var from := INF
	var to := -INF
	for index: int in _laid:
		from = minf(from, index * CHUNK)
		to = maxf(to, (index + 1) * CHUNK)
	return AABB(Vector3(from - Road.origin, -1.0, -12.5), Vector3(to - from, 7.0, 22.0))


func _fill_beds(zone: int) -> void:
	for bed: Bed in _beds[zone]:
		var used := 0
		var rows := bed.rows
		var room := bed.drawn.multimesh.instance_count
		for index: int in _laid:
			if int(_laid[index][0]) != zone:
				continue
			var put: PackedFloat32Array = bed.kind.places[_laid[index][1]]
			@warning_ignore("integer_division")
			var count := put.size() / LandKit.STRIDE
			if bed.kind.thin:
				count = ceili(count * Settings.detail())
			count = mini(count, room - used)
			var over := index * CHUNK - Road.origin
			var k := used * LandKit.STRIDE
			for n in count * LandKit.STRIDE:
				rows[k + n] = put[n]
			for i in count:
				rows[k + i * LandKit.STRIDE + 3] += over
			used += count
		bed.drawn.custom_aabb = _box()
		bed.drawn.multimesh.buffer = rows
		bed.drawn.multimesh.visible_instance_count = used


# ------------------------------------------------------- put down as he comes

## Before a boss: a sign that says so, a milestone with the stage on it, his
## banners and fires, and the bones of those who came before.
const ARENA: Array = [
	# what, metres from the boss, side, turn, size
	["skull_sign", -9.5, -2.3, -0.7, 1.0], ["milestone", -4.2, -2.25, -0.55, 0.95],
	["boss_banner", -2.4, -2.5, -0.5, 1.0], ["boss_banner", 2.6, -2.5, -0.9, 1.0],
	["brazier", -1.2, 2.25, 0.0, 0.70], ["brazier", 3.4, 2.25, 0.0, 0.70],
	["war_stakes", 0.6, -3.4, -0.2, 1.0], ["bone_pile", 1.4, 2.6, 0.6, 0.8],
	["war_stakes", 5.0, -3.0, 0.2, 0.9],
]


func _ready_marks() -> void:
	for what: String in ["skull_sign", "milestone", "boss_banner", "brazier", "war_stakes", "bone_pile",
			"leaf_pile", "gourds", "lantern_pole", "ground_lantern", "candy_tree", "candy_bloom",
			"ember_rock", "burnt_tree"]:
		var drawn := _many(_common[what], MOST_MARKS, 0.3 if what in ["boss_banner", "candy_tree"] else 0.0, true)
		_mark_beds[what] = drawn
	for i in 3:
		var number := Label3D.new()
		number.font_size = 64
		number.pixel_size = 0.0042
		number.outline_size = 10
		number.modulate = Color("#4a4048")
		number.outline_modulate = Color("#e8e0d4")
		number.shaded = true
		number.visible = false
		add_child(number)
		_numbers.append(number)


## As soon as a boss stands in line, which is long before he can be seen, his
## arena stands round him. If he is sent away unseen, it goes with him.
func _put_up_arena() -> void:
	var boss: Monster = null
	var waiting := false
	for one: Monster in world.battle.monsters:
		waiting = waiting or one.id == _arena_of
		if one.boss and boss == null:
			boss = one
	if _arena_of >= 0 and not waiting and _arena_at > _at() + 12.0:
		for i in range(_marks.size() - 1, -1, -1):
			if _marks[i].at > _at() + 1.0:
				_marks.remove_at(i)
		_stale_marks = true
	if not waiting:
		_arena_of = -1
	if boss == null or boss.id == _arena_of:
		return
	_arena_of = boss.id
	_arena_at = boss.at
	for one: Array in ARENA:
		var mark := Mark.new()
		mark.what = one[0]
		mark.at = boss.at + float(one[1])
		mark.side = float(one[2])
		mark.turn = float(one[3])
		mark.size = float(one[4])
		if mark.what == "milestone":
			mark.number = str(boss.stage)
		_marks.append(mark)
	_stale_marks = true


## What the kind of world adds by the road, two to a tile, the same each time.
func _theme_marks() -> Array[Mark]:
	var found: Array[Mark] = []
	var things: Array = ZoneManager.theme(Hero.world).get("things", [])
	if things.is_empty():
		return found
	var rng := RandomNumberGenerator.new()
	for index: int in _laid:
		if _laid[index][1] in ["out", "in"]:
			continue
		rng.seed = hash(Vector2i(index, Hero.world))
		for k in 2:
			var mark := Mark.new()
			mark.what = String(things[k])
			var low := mark.what in ["leaf_pile", "gourds", "ground_lantern", "candy_bloom", "ember_rock"]
			mark.at = index * CHUNK + (k + rng.randf_range(0.15, 0.85)) * CHUNK * 0.5
			mark.side = rng.randf_range(2.1, 2.6) if low and rng.randf() < 0.6 else -rng.randf_range(2.3, 3.0)
			mark.size = rng.randf_range(0.8, 1.0)
			mark.turn = FACING + rng.randf_range(-0.4, 0.4)
			found.append(mark)
	return found


var _stale_marks: bool = false
## Frames left of drawing one of each mark out of sight, so that the first boss
## does not wait for its banners' shaders to be made.
var _warm: int = 4
var _themed: Array[Mark] = []


func _tend_marks() -> void:
	_put_up_arena()
	_fetch_ahead()
	for i in range(_marks.size() - 1, -1, -1):
		var mark := _marks[i]
		if mark.at < _at() + world.seen.x - 4.0:
			_marks.remove_at(i)
			_stale_marks = true
	if _warm > 0:
		_warm -= 1
		_stale_marks = true
	if _stale_marks:
		_stale_marks = false
		_draw_marks()


func _draw_marks() -> void:
	var rows: Dictionary[String, PackedFloat32Array] = {}
	var counts: Dictionary[String, int] = {}
	var numbered := 0
	for what: String in _mark_beds:
		rows[what] = PackedFloat32Array()
		rows[what].resize(MOST_MARKS * LandKit.STRIDE)
		counts[what] = 0
	if _warm > 0:
		for what: String in _mark_beds:
			LandKit.write(rows[what], 0, Vector3(_at() - Road.origin, -30.0, 0.0), 0.0, 0.1)
			counts[what] = 1
		_numbers[0].text = "0"
		_numbers[0].visible = true
		_numbers[0].position = Vector3(_at() - Road.origin, -30.0, 0.0)
		numbered = 1
	for mark: Mark in _marks + _themed:
		var n := counts[mark.what]
		if n >= MOST_MARKS:
			continue
		var size := mark.size
		var place := Vector3(mark.at - Road.origin, 0.0, mark.side)
		LandKit.write(rows[mark.what], n, place, mark.turn, size)
		counts[mark.what] = n + 1
		if not mark.number.is_empty() and numbered < _numbers.size():
			var label := _numbers[numbered]
			label.text = mark.number
			label.visible = true
			label.position = Road.spot(mark.at, mark.side, 0.0) \
				+ Vector3(0.0, 0.58 * size, 0.0) \
				+ Vector3(sin(mark.turn), 0.0, cos(mark.turn)) * 0.24 * size
			label.rotation = Vector3(0.0, mark.turn, 0.0)
			label.scale = Vector3.ONE * size
			numbered += 1
	for i in range(numbered, _numbers.size()):
		_numbers[i].visible = false
	for what: String in _mark_beds:
		var drawn := _mark_beds[what]
		drawn.multimesh.buffer = rows[what]
		drawn.multimesh.visible_instance_count = counts[what]
		drawn.visible = counts[what] > 0
		drawn.custom_aabb = _box()
	air.marks_changed()


## Those of them that shine, as LandAir wants them: along, side, up, colour, reach.
func mark_lamps() -> Array:
	var lamps: Array = []
	if _warm > 0:  # one deep down, so that its shader is made before it is wanted
		lamps.append([_at(), 0.0, -30.0, Color.BLACK, 0.01])
	for mark: Mark in _marks + _themed:
		match mark.what:
			"brazier":
				lamps.append([mark.at, mark.side, 1.15 * mark.size, Color("#ff9a3a"), 1.25])
			"lantern_pole":
				for way: float in [-1.0, 1.0]:
					lamps.append([mark.at + cos(mark.turn) * way * 0.5 * mark.size,
						mark.side - sin(mark.turn) * way * 0.5 * mark.size, 1.76 * mark.size, Color("#ffb45a"), 0.9])
			"ground_lantern":
				lamps.append([mark.at, mark.side, 0.45 * mark.size, Color("#ffcf6b"), 0.8])
			"ember_rock":
				lamps.append([mark.at, mark.side, 0.25, Color("#ff7a2a"), 0.7])
	return lamps
