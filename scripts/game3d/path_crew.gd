class_name PathCrew
extends Node3D
## Those who follow the gravecaller: small, pale-green shades of what he has beaten,
## that come up out of the road, run beside him, jump at whatever he fights, and go
## under again. PathArts says who and when; nothing here counts.

const PALE := Color(0.50, 1.0, 0.62)
const EDGE := Color(0.45, 1.0, 0.40, 1.7)
const RISE := 0.55
const JUMP := 0.42
const THROW := 0.30
## More than this many are led, but not drawn.
const MOST := 10
## Where each has its place: metres ahead of him, and to his right.
const PLACES: Array[Vector2] = [
	Vector2(-0.35, -1.15), Vector2(-0.55, 1.05), Vector2(-1.45, -0.75), Vector2(-1.55, 0.70), Vector2(-2.35, -1.20),
	Vector2(-2.45, 1.15), Vector2(-2.60, 0.0), Vector2(-3.35, -0.70), Vector2(-3.45, 0.75), Vector2(-4.10, 0.0),
]


class Shade:
	var id: int = 0
	var body: MonsterBody
	var like: Monster
	var place: int = 0
	var at := Vector2.ZERO
	var age: float = 0.0
	## Seconds into a jump at somebody, or under 0.
	var jump: float = -1.0
	## Thrown for good, or sinking; under 0 if neither.
	var thrown: float = -1.0
	var gone: float = -1.0


var world: GameWorld
var models: MonsterModels
var _shades: Array[Shade] = []
var _spare: Dictionary = {}
var _count: int = 0


func setup(new_world: GameWorld, new_models: MonsterModels) -> void:
	world = new_world
	models = new_models
	EventBus.path_did.connect(_on_path_did)


func _exit_tree() -> void:
	if EventBus.path_did.is_connected(_on_path_did):
		EventBus.path_did.disconnect(_on_path_did)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for kind: String in _spare:
			for body: MonsterBody in _spare[kind]:
				body.free()


func many() -> int:
	return _shades.size()


## Where they stand, for whoever draws light round them.
func spots() -> PackedVector3Array:
	var all := PackedVector3Array()
	for one: Shade in _shades:
		if one.gone < 0.0:
			all.append(one.body.position)
	return all


func _on_path_did(what: String, about: Dictionary) -> void:
	match what:
		"raised":
			_raise(about)
		"left":
			for one: Shade in _shades:
				if one.id == int(about["id"]) and one.gone < 0.0:
					one.gone = 0.0
		"strike":
			for one: Shade in _shades:
				if one.id == int(about["id"]):
					one.jump = 0.0
		"burst":
			var stay := {}
			for left: Dictionary in about["stay"]:
				stay[int(left["id"])] = true
			var late := 0.0
			for one: Shade in _shades:
				if not stay.has(one.id) and one.gone < 0.0:
					one.thrown = -late if late > 0.0 else 0.0
					one.jump = -1.0
					one.thrown = maxf(one.thrown, 0.0)
					late += 0.04


func _raise(about: Dictionary) -> void:
	if _shades.size() >= MOST:
		return
	var kind := String(about["kind"])
	var one := Shade.new()
	one.id = int(about["id"])
	_count += 1
	one.like = Monster.new()
	one.like.kind = kind
	one.like.dice = fposmod(_count * 0.381966, 1.0)
	# All of a size, whatever they were: a troop, not a crowd.
	one.like.size = 0.78 / maxf(models.model(kind).height, 0.5) / MonsterBody.COMMON_LOOK
	var rest: Array = _spare.get(kind, [])
	if rest.is_empty():
		one.body = MonsterBody.new()
		one.body.build(models.model(kind))
	else:
		one.body = rest.pop_back()
	add_child(one.body)
	one.body.wear(one.like, null)
	one.body.material.set_shader_parameter("tint", PALE)
	one.body.material.set_shader_parameter("rim", EDGE)
	var taken := {}
	for other: Shade in _shades:
		if other.gone < 0.0:
			taken[other.place] = true
	while taken.has(one.place):
		one.place += 1
	one.place = mini(one.place, PLACES.size() - 1)
	var here := float(about["at"]) - world.battle.at
	one.at = Vector2(clampf(here, -3.5, 3.0), PLACES[one.place].y * 0.6)
	_shades.append(one)


func _put_away(one: Shade) -> void:
	_shades.erase(one)
	remove_child(one.body)
	if not _spare.has(one.like.kind):
		_spare[one.like.kind] = []
	(_spare[one.like.kind] as Array).append(one.body)


func _process(delta: float) -> void:
	var battle := world.battle
	var foe := battle.in_reach()
	for one: Shade in _shades.duplicate():
		one.age += delta
		var home := PLACES[one.place]
		one.at = one.at.lerp(home, 1.0 - exp(-delta * 5.0))
		var at := battle.at + one.at.x
		var side := one.at.y
		var over := -(1.0 - smoothstep(0.0, 1.0, one.age / RISE)) * 0.95
		var far := (foe.at if foe != null else battle.at + 2.0) - 0.45 - at
		if one.jump >= 0.0:
			one.jump += delta
			var s := sin(minf(one.jump / JUMP, 1.0) * PI)
			at += far * s
			side *= 1.0 - 0.75 * s
			over += 0.55 * s
			if one.jump >= JUMP:
				one.jump = -1.0
		if one.thrown >= 0.0:
			one.thrown += delta
			var s := minf(one.thrown / THROW, 1.0)
			at += (far + 0.4) * s
			side *= 1.0 - s
			over += 1.3 * sin(s * PI) + 0.4 * s
			if s >= 1.0:
				_put_away(one)
				continue
		if one.gone >= 0.0:
			one.gone += delta
			over -= one.gone * 1.6
			one.body.material.set_shader_parameter("gone", minf(one.gone / 0.5, 1.0))
			if one.gone > 0.5:
				_put_away(one)
				continue
		one.like.at = at
		one.body.step(delta, 0.0, 0.0, false)
		one.body.position = Road.spot(at, side, over)
		one.body.rotation.y = Road.heading(at) + PI + 0.25


func forget() -> void:
	for one: Shade in _shades.duplicate():
		_put_away(one)


func shift(by: float) -> void:
	for one: Shade in _shades:
		one.body.position.x -= by
