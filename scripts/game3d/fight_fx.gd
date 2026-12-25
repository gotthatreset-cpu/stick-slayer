class_name FightFx
extends Node3D
## Everything that flies, flashes and floats in a fight. It decides nothing.
##
## Four things are drawn, whatever goes on, and so a storm of blows costs hardly
## more than one of them:
##
##   space    FxSpace: flat pictures standing in the world, off one sheet
##   chips    FxSolids: splinters of whatever was hit. FxLoot has coins and gems
##   front    FxBatch on `flat`, over the world and under the HUD: the numbers
##   above    FxBatch over the HUD: what flies to its counters
##
## The sparks, rings and slashes are BITS: rows in the arrays below, moved and
## drawn by one loop. The skills' own shows are FxSkills'.

const LIGHT := FxBatch.LIGHT
const BITS := 330

enum Lies { FACING, STREAK, GROUND }

## What a blow is drawn in, by what dealt it.
const BLOWS: Dictionary = {
	"attack": Color("#ffb02e"), "click": Color("#ffcf3d"), "flurry": Color("#ff8a3c"),
	"storm": Color("#46c8f5"), "heavy": Color("#f0503f"), "titan": Color("#b667f1"),
	"slam": Color("#58c4e6"), "quake": Color("#58c4e6"), "bolt": Color("#6fd8ff"), "bats": Color("#c23a78"),
	"claws": Color("#ff3048"), "bleed": Color("#d8304a"), "rend": Color("#ff9a3c"), "pounce": Color("#ffb45a"),
	"dead": Color("#7ddc6a"), "spear": Color("#e8dcb8"), "burst": Color("#5fe08a"), "reap": Color("#9aa0ff"),
	"toll": Color("#ffcf6a"),
}

var world: GameWorld
var flat: CanvasLayer
var space := FxSpace.new(560)
var chips := FxSolids.new(FxSolids.chip(), 90, false)
var front := FxBatch.new(330)
var above := FxBatch.new(170)
var numbers := FxNumbers.new()
var loot: FxLoot
var skills: FxSkills
var paths: FxPaths

# --- the same for everyone this frame ---
var view := Vector2(500.0, 900.0)
## Flat sizes are for a phone held upright; a wide window has more units to it.
var unit: float = 1.0
## Screen units to a metre, where he is.
var metre: float = 60.0
## Solid things are a little smaller when seen from nearer.
var small: float = 1.0
var time: float = 0.0
var him := Vector3.ZERO
var ahead := Vector3.RIGHT
## Share of the splinters and sparks there is to be: less on a slow phone, and
## less for whoever has asked for less flashing and shaking.
var full: float = 1.0
var calm: bool = false
## Microseconds spent in _process, for tools/shoot_fx.gd.
var spent: int = 0

var _grade: ColorRect
var _paint: ShaderMaterial
var _flash := Color(1.0, 1.0, 1.0, 0.0)
var _flash_fall: float = 1.0
var _flash_wait: float = 0.0
## Tints asked for this frame by what lasts: summed by weight.
var _tint := Color(0.0, 0.0, 0.0, 0.0)
## While above 0 the bits all but stand still: the weight in a hard blow.
var _held: float = 0.0
var _heavy_before: int = 0
var _last_burst: float = 0.0
var _side: int = 0

var _early: int = 6

var _live: int = 0
var _at := PackedVector3Array()
var _way := PackedVector3Array()
var _lies := PackedInt32Array()
var _cell := PackedInt32Array()
var _age := PackedFloat32Array()
var _life := PackedFloat32Array()
var _wide := PackedVector2Array()  ## At birth, and at the end.
var _tall := PackedFloat32Array()  ## Times as tall as wide.
var _turn := PackedFloat32Array()
var _spin := PackedFloat32Array()
var _fall := PackedFloat32Array()
var _drag := PackedFloat32Array()
var _colour := PackedColorArray()


func setup(new_world: GameWorld) -> void:
	world = new_world
	flat = CanvasLayer.new()
	flat.layer = 0
	add_child(flat)
	loot = FxLoot.new(self)
	skills = FxSkills.new(self)
	paths = FxPaths.new(self)
	for list: Variant in [_at, _way, _lies, _cell, _age, _life, _wide, _tall, _turn, _spin,
			_fall, _drag, _colour]:
		list.resize(BITS)


func _ready() -> void:
	# Last, when the camera has been moved and the monsters drawn.
	process_priority = 50
	_grade = ColorRect.new()
	_grade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paint = ShaderMaterial.new()
	_paint.shader = preload("res://resources/shaders/fx_grade.gdshader")
	_grade.material = _paint
	_grade.visible = false
	flat.add_child(_grade)
	flat.add_child(front)
	var over := CanvasLayer.new()
	over.layer = 2
	add_child(over)
	over.add_child(above)
	for one: Node in [space, chips, loot.coins, loot.gems, loot.hoard]:
		add_child(one)
	for one: Array in _listens():
		(one[0] as Signal).connect(one[1])
	_on_settings_changed()


func _exit_tree() -> void:
	for one: Array in _listens():
		if (one[0] as Signal).is_connected(one[1]):
			(one[0] as Signal).disconnect(one[1])


func _listens() -> Array[Array]:
	return [
		[EventBus.monster_hit, _on_hit], [EventBus.monster_died, _on_died],
		[EventBus.boss_started, _on_boss_started], [EventBus.boss_escaped, _on_boss_escaped],
		[EventBus.stardust_gained, _on_stardust], [EventBus.level_up, _on_level_up],
		[EventBus.screen_flash_requested, flash], [EventBus.world_entered, _on_world_entered],
		[Settings.changed, _on_settings_changed],
		[EventBus.skill_used, skills.used], [EventBus.skill_ended, skills.ended],
		[EventBus.skill_used, paths.used], [EventBus.path_did, paths.did],
		[EventBus.shards_gained, _on_shards],
	]


func _on_settings_changed() -> void:
	calm = Settings.get("calm") == true
	full = Settings.detail() * (0.4 if calm else 1.0)


## A shake, unless he would rather not.
func shake(trauma: float) -> void:
	if not calm:
		EventBus.camera_shake_requested.emit(trauma)


# --------------------------------------------------------------------- places

static func tall_of(monster: Monster) -> float:
	return float(Content.monster(monster.kind).get("height", 1.0)) * monster.size


static func colour_of(monster: Monster) -> Color:
	return Color(String(Content.monster(monster.kind).get("colour", "#ffffff")))


## Where the blow lands: on the side of it that he stands on, and far enough
## towards the camera not to be inside it.
func contact(monster: Monster) -> Vector3:
	var tall := tall_of(monster)
	return world.spot(monster.at - tall * 0.30, 0.0, clampf(tall * 0.55, 0.4, 1.5)) \
		+ space.toward * (0.35 + tall * 0.35)


# ---------------------------------------------------------------------- every frame

func _process(delta: float) -> void:
	var began := Time.get_ticks_usec()
	delta = minf(delta, 0.05)
	time += delta
	var camera := world.camera
	view = get_viewport().get_visible_rect().size
	unit = 0.92 if Layout.upright(view) else 1.22
	space.right = camera.global_basis.x
	space.up = camera.global_basis.y
	space.toward = camera.global_basis.z
	him = world.spot(world.battle.at)
	ahead = (world.spot(world.battle.at + 1.0) - him).normalized()
	metre = (camera.unproject_position(him + space.right)
		- camera.unproject_position(him)).length()
	small = clampf(26.0 * unit / (0.33 * metre), 0.8, 1.35)

	_tint = Color(0.0, 0.0, 0.0, 0.0)
	_held = maxf(_held - delta, 0.0)
	var moves := delta * (0.12 if _held > 0.0 else 1.0)
	space.begin()
	front.begin()
	above.begin()
	skills.paint(moves)
	paths.paint(moves)
	_burn_the_road(delta)
	_move_bits(moves)
	chips.step(moves)
	loot.step(moves)
	loot.paint(delta, space, above)
	numbers.scale = unit
	var room := Layout.fight(view)
	numbers.paint(delta, front, camera, room)
	if _early > 0:
		# One speck of each, at once: whatever is drawn for the first time makes
		# the picture stand still, and that is not to be at the first blow.
		_early -= 1
		var near := Color(1.0, 1.0, 1.0, 0.01)
		space.facing(FxSheet.DOT, him, 0.01, 0.01, 0.0, near)
		front.sprite(FxSheet.DOT, view * 0.5, 1.0, 1.0, 0.0, near)
		above.sprite(FxSheet.DOT, view * 0.5, 1.0, 1.0, 0.0, near)
		if _early == 5:
			for one: FxSolids in [chips, loot.coins, loot.gems, loot.hoard]:
				one.add(him + Vector3(0.0, 0.2, 0.0), Vector3.ZERO, 0.002, 0.1)
	space.finish()
	front.finish()
	above.finish()
	_paint_grade(delta)
	_heavy_before = Hero.heavy_hits
	spent += Time.get_ticks_usec() - began


## What a rush leaves behind him: small flames where his feet have been, that
## stand on the road a moment and go out, over a scorched glow.
func _burn_the_road(delta: float) -> void:
	var hot := world.battle.rush
	_fire = lerpf(_fire, hot, 1.0 - exp(-delta * 6.0))
	var gone := him - _burnt
	if gone.length() > 8.0 or _fire < 0.12:
		_burnt = him
		return
	var every := 0.30 / maxf(full, 0.5)
	var steps := mini(floori(gone.length() / every), 8)
	for k in steps:
		_burnt += gone.normalized() * every
		_side_of_fire = -_side_of_fire
		var foot := _burnt + Vector3(0.0, 0.0, 0.13 * _side_of_fire + randf_range(-0.07, 0.07))
		var tall := lerpf(0.34, 0.85, _fire) * randf_range(0.75, 1.2)
		var life := lerpf(0.28, 0.62, _fire) * randf_range(0.8, 1.15)
		bit(Lies.GROUND, FxSheet.GLOW, foot + Vector3(0.0, 0.03, 0.0), Vector3.ZERO, life * 1.25,
			Vector2(0.9, 0.7) * lerpf(0.7, 1.25, _fire), 1.0, 0.0, Color(1.0, 0.34, 0.05, 0.75))
		bit(Lies.FACING, FxSheet.FLAME, foot + space.up * tall * 0.42, space.up * 0.5, life,
			Vector2(tall, tall * 0.35), 1.15, randf_range(-0.25, 0.25), Color(1.0, 0.42, 0.06, 0.95))
		bit(Lies.FACING, FxSheet.FLAME, foot + space.up * tall * 0.30 + space.toward * 0.03, space.up * 0.4,
			life * 0.8, Vector2(tall * 0.55, tall * 0.15), 1.15, randf_range(-0.2, 0.2),
			Color(1.0, 0.86, 0.30, 1.0))
		if randf() < 0.25 * _fire:
			bit(Lies.FACING, FxSheet.DOT, foot + space.up * tall * 0.6,
				space.up * randf_range(1.2, 2.6) + space.right * randf_range(-0.6, 0.6), 0.6,
				Vector2(0.09, 0.03), 1.0, 0.0, Color(1.0, 0.72, 0.22, 1.0))


var _fire: float = 0.0
var _burnt := Vector3.ZERO
var _side_of_fire: float = 1.0


## A bit. `wide` is metres at birth and at the end; `tall` how many times as tall.
func bit(
	lies: Lies, cell: int, at: Vector3, way: Vector3, life: float, wide: Vector2, tall: float,
	turn: float, colour: Color, fall: float = 0.0, drag: float = 0.0, spin: float = 0.0
) -> void:
	if _live >= BITS:
		return
	var i := _live
	_live += 1
	_lies[i] = lies
	_cell[i] = cell
	_at[i] = at
	_way[i] = way
	_age[i] = 0.0
	_life[i] = life
	_wide[i] = wide
	_tall[i] = tall
	_turn[i] = turn
	_spin[i] = spin
	_fall[i] = fall
	_drag[i] = drag
	_colour[i] = colour


## One that stays where it is and goes out.
func spark(at: Vector3, cell: int, wide: float, colour: Color, life: float) -> void:
	bit(Lies.FACING, cell, at, Vector3.ZERO, life, Vector2(wide, wide * 1.3), 1.0, randf() * TAU, colour)


## Streaks thrown out of a place, mostly away from him.
func spray(at: Vector3, many: int, colour: Color, speed: float, wide: float = 0.10) -> void:
	for _k in many:
		var way := (space.right * randf_range(-0.5, 1.0) + space.up * randf_range(-0.35, 1.0)
			+ ahead * 0.35).normalized() * speed * randf_range(0.55, 1.15)
		bit(Lies.STREAK, FxSheet.STREAK, at, way, randf_range(0.20, 0.36), Vector2(wide, wide * 0.4),
			0.055, 0.0, colour, 9.0, 3.5)


func puffs(at: Vector3, many: int, colour: Color, wide: float, speed: float) -> void:
	for k in many:
		var a := k * TAU / many + randf() * 0.8
		var way := Vector3(cos(a), randf_range(0.1, 0.7), sin(a)) * speed * randf_range(0.6, 1.1)
		bit(Lies.FACING, FxSheet.PUFF_0 + k % 2, at, way, randf_range(0.42, 0.70),
			Vector2(wide * 0.55, wide * randf_range(0.9, 1.3)), 1.0, randf() * TAU, colour,
			-0.6, 4.0, randf_range(-1.5, 1.5))


func _move_bits(delta: float) -> void:
	var i := 0
	while i < _live:
		_age[i] += delta
		var t := _age[i] / _life[i]
		if t >= 1.0:
			_live -= 1
			_lies[i] = _lies[_live]
			_cell[i] = _cell[_live]
			_at[i] = _at[_live]
			_way[i] = _way[_live]
			_age[i] = _age[_live]
			_life[i] = _life[_live]
			_wide[i] = _wide[_live]
			_tall[i] = _tall[_live]
			_turn[i] = _turn[_live]
			_spin[i] = _spin[_live]
			_fall[i] = _fall[_live]
			_drag[i] = _drag[_live]
			_colour[i] = _colour[_live]
			continue
		var way := _way[i]
		if _drag[i] > 0.0:
			way *= maxf(1.0 - _drag[i] * delta, 0.0)
		way.y -= _fall[i] * delta
		_way[i] = way
		var at := _at[i] + way * delta
		_at[i] = at
		var size := _wide[i]
		# Out fast, and then hardly any more.
		var wide := lerpf(size.x, size.y, 1.0 - (1.0 - t) * (1.0 - t))
		var colour := _colour[i]
		var seen := 1.0 - t * t
		colour.a = colour.a * seen if colour.a < LIGHT else LIGHT + (colour.a - LIGHT) * seen
		match _lies[i]:
			Lies.FACING:
				space.facing(_cell[i], at, wide, wide * _tall[i], _turn[i] + _spin[i] * _age[i], colour)
			Lies.STREAK:
				space.along(_cell[i], at - way * _tall[i], at, wide, colour)
			Lies.GROUND:
				space.lying(_cell[i], at, wide, wide * _tall[i], _turn[i], colour)
		i += 1


# -------------------------------------------------------------- light over all

## One gentle flash. Never more than two in a second, never bright enough to
## hurt, and it goes out slowly: some people have to be able to look at this.
func flash(colour: Color, duration: float) -> void:
	if calm or _flash_wait > 0.0:
		return
	_flash_wait = 0.55
	_flash = Color(colour, minf(colour.a, 0.34))
	_flash_fall = _flash.a / maxf(duration, 0.2)


## For as long as it is asked for every frame. `much` is 0 to 1.
func tint(colour: Color, much: float) -> void:
	_tint += Color(colour.r * much, colour.g * much, colour.b * much, much)


func _paint_grade(delta: float) -> void:
	_flash_wait = maxf(_flash_wait - delta, 0.0)
	_flash.a = maxf(_flash.a - _flash_fall * delta, 0.0)
	_grade.visible = _flash.a > 0.002 or _tint.a > 0.002
	if not _grade.visible:
		return
	_grade.size = view
	_paint.set_shader_parameter("all", _flash)
	var much := maxf(_tint.a, 0.001)
	_paint.set_shader_parameter("edge",
		Color(_tint.r / much, _tint.g / much, _tint.b / much, minf(_tint.a, 0.62)))


# ----------------------------------------------------------------------- blows

func _on_hit(monster: Monster, amount: float, kind: String, crit: bool) -> void:
	# Heavy Hands have no kind of their own: one fewer is left than there was.
	if Hero.heavy_hits < _heavy_before and kind != "titan":
		kind = "heavy"
	_heavy_before = Hero.heavy_hits
	if monster.boss:
		loot.shake_out(monster, kind == "titan" or crit)
	var at := contact(monster)
	if Settings.show_damage_numbers:
		numbers.blow(world.spot(monster.at, 0.0, tall_of(monster) + 0.6),
			amount, kind, crit)
	var own := colour_of(monster)
	var ink: Color = BLOWS.get(kind, BLOWS["attack"])
	if kind == "titan":
		skills.titan_lands(monster)
		_hold(0.09)
		return
	if kind == "toll":
		paths.tolled(monster)
		_hold(0.07)
		return
	_side += 1
	var near := at + space.right * randf_range(-0.16, 0.16) + space.up * randf_range(-0.22, 0.22)
	var strong := kind == "attack" or kind == "heavy" or crit
	# The cut: its own colour, deepened so that it shows on snow, and white on it.
	if kind not in ["click", "bolt", "bleed", "burst", "spear", "claws", "rend"]:
		var turn := randf_range(0.25, 0.95) * (1.0 if _side % 2 == 0 else -1.0) \
			+ (PI if _side % 4 > 1 else 0.0)
		var wide := (2.3 if kind == "heavy" else 1.6 if kind == "storm" else 1.95) * (1.25 if crit else 1.0)
		var deep := (own if kind == "attack" else ink).lerp(Color("#5a2030"), 0.22)
		bit(Lies.FACING, FxSheet.SLASH, near, Vector3.ZERO, 0.22, Vector2(wide * 0.8, wide * 1.25),
			0.50, turn, Color(deep, 0.95))
		bit(Lies.FACING, FxSheet.SLASH_THIN, near + space.toward * 0.02, Vector3.ZERO, 0.17,
			Vector2(wide * 0.78, wide * 1.15), 0.46, turn, Color(1.0, 1.0, 1.0, 1.0))
	# The star, no more than one in a few hundredths of a second.
	if strong or time - _last_burst > 0.07:
		_last_burst = time
		var big := 1.0 if kind == "attack" else 0.7 if kind == "click" else 0.62 if kind in ["storm", "dead"] else 0.45 if kind == "bleed" else 1.15
		if crit:
			big *= 1.5
			ink = Color("#ffc21f")
		var turn := randf() * TAU
		var cell := FxSheet.BURST_0 + _side % 2
		bit(Lies.FACING, cell, near, Vector3.ZERO, 0.15, Vector2(big * 0.75, big * 1.2), 1.0, turn,
			Color(ink.darkened(0.12), 0.95))
		bit(Lies.FACING, cell, near + space.toward * 0.02, Vector3.ZERO, 0.12,
			Vector2(big * 0.5, big * 0.6), 1.0, turn, Color(1.0, 1.0, 0.95, 1.0))
	spray(near, roundi((8 if crit else 4 if strong else 2) * full), Color(ink.lightened(0.15), 1.0),
		7.5 if crit else 5.5)
	if strong or _side % 2 == 0:
		for _k in roundi((4 if crit else 2) * full):
			chips.add(near, (ahead * randf_range(0.2, 2.2) + Vector3(randf_range(-1.0, 1.0),
				randf_range(2.0, 4.6), randf_range(-1.4, 1.4))), randf_range(0.11, 0.20) * small,
				randf_range(0.45, 0.7), own.lightened(randf() * 0.25))
	if crit:
		bit(Lies.FACING, FxSheet.RING, near, Vector3.ZERO, 0.26, Vector2(0.5, 2.3), 1.0, 0.0,
			Color(1.0, 0.78, 0.15, 0.9))
		_hold(0.035)
	if kind == "heavy":
		bit(Lies.GROUND, FxSheet.SHOCK, world.spot(monster.at - 0.3, 0.0, 0.05), Vector3.ZERO, 0.38,
			Vector2(0.8, 3.4), 1.0, 0.0, Color(0.95, 0.32, 0.22, 0.75))
		puffs(world.spot(monster.at - 0.4, 0.0, 0.15), 4, Color(0.92, 0.86, 0.78, 0.8), 0.6, 2.4)


func _hold(seconds: float) -> void:
	if not calm:
		_held = maxf(_held, seconds)


func _on_died(monster: Monster, gold: float, _xp: float) -> void:
	var tall := tall_of(monster)
	var middle := world.spot(monster.at, 0.0, tall * 0.5)
	var own := colour_of(monster)
	var many := 26 if monster.boss else 12 if monster.elite else 8
	for _k in roundi(many * full):
		var a := randf() * TAU
		var out := randf_range(1.2, 3.6) * (1.3 if monster.boss else 1.0)
		chips.add(middle + Vector3(cos(a), randf_range(-0.4, 0.5), sin(a)) * tall * 0.3,
			Vector3(cos(a) * out + 0.8, randf_range(2.5, 5.5), sin(a) * out),
			randf_range(0.14, 0.27) * small * (1.35 if monster.boss else 1.0),
			randf_range(0.55, 0.95), own.lightened(randf() * 0.3))
	puffs(middle + space.toward * 0.3, 7 if monster.boss else 5, Color(own.lerp(Color.WHITE, 0.72), 0.92),
		tall * 0.85, 1.6 + tall * 0.6)
	bit(Lies.FACING, FxSheet.RING, middle + space.toward * 0.4, Vector3.ZERO, 0.30,
		Vector2(tall * 0.5, tall * 2.2), 1.0, 0.0, Color(own.lerp(Color.WHITE, 0.35), 0.9))
	loot.spill(monster, middle)
	loot.learn_from(monster, middle)
	# A boss has its fountain and its banner: a figure as well is one thing too many.
	if Settings.show_damage_numbers and not monster.boss:
		numbers.gold(world.spot(monster.at, 0.0, maxf(tall + 0.5, 2.4)), gold)
	if monster.boss:
		_boss_bursts(monster, middle)


func _boss_bursts(monster: Monster, middle: Vector3) -> void:
	flash(Color(1.0, 0.95, 0.8, 0.30), 0.5)
	_hold(0.10)
	var foot := world.spot(monster.at, 0.0, 0.06)
	for k in 2:
		bit(Lies.GROUND, FxSheet.SHOCK, foot, Vector3.ZERO, 0.55 + k * 0.25, Vector2(1.0, 8.0 + k * 3.0), 1.0,
			0.0, Color(1.0, 0.93, 0.75, 0.85 - k * 0.3))
	for k in 12:
		var a := k * TAU / 12.0
		var way := (space.right * cos(a) + space.up * sin(a)) * 9.0
		bit(Lies.STREAK, FxSheet.STREAK, middle + space.toward * 0.8, way, 0.5, Vector2(0.34, 0.1), 0.16, 0.0,
			Color(1.0, 0.85, 0.35, 1.0), 2.0, 2.6)
	spark(middle + space.toward, FxSheet.BURST_0, 2.6, Color(1.0, 0.72, 0.16, 0.95), 0.18)
	spark(middle + space.toward * 1.05, FxSheet.BURST_1, 1.7, Color(1.0, 1.0, 0.92, 1.0), 0.15)


# ------------------------------------------------------------- the other moments

## It puts its foot down.
func _on_boss_started(monster: Monster) -> void:
	var foot := world.spot(monster.at, 0.0, 0.05)
	shake(0.4)
	bit(Lies.GROUND, FxSheet.SHOCK, foot, Vector3.ZERO, 0.6, Vector2(1.5, 8.0), 1.0, 0.0,
		Color(1.0, 0.97, 0.9, 0.7))
	puffs(foot + Vector3(0.0, 0.2, 0.0), 9, Color(0.95, 0.91, 0.84, 0.9), 1.1, 5.0)


func _on_boss_escaped(_stage: int) -> void:
	loot.lose_hoard()
	puffs(him + ahead * 1.6 + Vector3(0.0, 0.5, 0.0), 8, Color(0.92, 0.92, 0.97, 0.9), 1.3, 3.0)


func _on_stardust(amount: int, source: String, at: float) -> void:
	var from := world.spot(at, 0.0, 1.6) if source == "boss" else him + Vector3(0.0, 2.2, 0.0)
	# What it is worth is on the counter they fly to, and on a plate when it is much.
	loot.shed_dust(amount, from)


## A shard of what the boss was: it goes up out of him, turning, and is gone.
func _on_shards(amount: int, at: float) -> void:
	var from := world.spot(at, 0.0, 1.4) + space.toward * 0.8
	flash(Color(0.85, 0.65, 1.0, 0.18), 0.4)
	for k in mini(amount + 2, 7):
		var a := k * 2.4
		var way := space.right * cos(a) * 1.4 + space.up * (3.2 + sin(a))
		bit(Lies.FACING, FxSheet.GLOW, from, way, 1.3, Vector2(1.1, 0.5), 1.0, 0.0, Color(0.55, 0.25, 0.95, 0.8), 2.2, 0.6)
		bit(Lies.FACING, FxSheet.CHIP_0 + k % 3, from + space.toward * 0.05, way, 1.3, Vector2(0.42, 0.30), 1.3, a,
			Color(0.88, 0.70, 1.0, 1.0), 2.2, 0.6, 3.0)
	bit(Lies.FACING, FxSheet.RING, from, Vector3.ZERO, 0.5, Vector2(0.5, 3.4), 1.0, 0.0, Color(0.80, 0.55, 1.0, 0.95))


## A pillar of light round him, and stars going up in it.
func _on_level_up(_level: int) -> void:
	skills.rise()


func _on_world_entered(_world: int) -> void:
	_live = 0
	numbers.clear()
	chips.clear()
	loot.clear()
	skills.clear()
	paths.clear()

## The world's middle moved `by` metres on (GameWorld.rebased): so does all
## that is remembered as a place rather than worked out each frame.
func shift(by: float) -> void:
	var back := Vector3(-by, 0.0, 0.0)
	for i in _at.size():
		_at[i] += back
	_burnt += back
	chips.shift(by)
	loot.shift(by)
	skills.shift(by)
	paths.shift(by)
