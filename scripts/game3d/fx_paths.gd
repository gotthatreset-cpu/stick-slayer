class_name FxPaths
extends RefCounted
## FxSkills for the five paths: the light, air and ground round what only they can
## do. The same way of working: a burst since it was used, and something that goes
## on while it lasts, painted afresh every frame.
##
## Dark, not bloody: what comes off the vampire's claws is sparks.

const LIGHT := FxBatch.LIGHT
const LONG_AGO := 99.0
const LASTING: Array[String] = ["bolt", "jolt", "heart", "feast", "mist", "howl", "beast", "rally", "souls", "door", "toll"]

const VIOLET := Color("#8a5cc2")
const RED := Color("#ff3048")
const SPARK := Color("#7fe0ff")
const GRAVE := Color("#7dff6a")
const AMBER := Color("#ffb45a")

var fx: FightFx
var _space: FxSpace
var _since: Dictionary = {}
var _on: Dictionary = {}
var _colour: Dictionary = {}
var _spin: float = 0.0
var _ember: float = 0.0
## Where lightning goes: [from, to, seconds since, salt]
var _bolts: Array[Array] = []
## Where he set off from as bats, and where the one is whom he strikes.
var _from := Vector3.ZERO
var _mark := Vector3.ZERO
var _spear := Vector3.ZERO
var _tolled: float = LONG_AGO


func _init(owner: FightFx) -> void:
	fx = owner
	for path: Dictionary in Content.paths:
		for one: Dictionary in path["skills"]:
			var id := String(one["id"])
			_since[id] = LONG_AGO
			_colour[id] = Color(String(one["colour"]))
	for id: String in LASTING:
		_on[id] = 0.0


func clear() -> void:
	for id: String in _since:
		_since[id] = LONG_AGO
	for id: String in _on:
		_on[id] = 0.0
	_bolts.clear()
	_tolled = LONG_AGO


func used(id: String) -> void:
	if not _since.has(id):
		return
	_since[id] = 0.0
	_from = fx.him
	var foe := fx.world.battle.in_reach()
	_mark = fx.world.spot(foe.at) if foe != null else fx.him + fx.ahead * 2.0
	var foot := fx.him + Vector3(0.0, 0.05, 0.0)
	fx.bit(FightFx.Lies.GROUND, FxSheet.SHOCK, foot, Vector3.ZERO, 0.45, Vector2(0.8, 4.2), 1.0, 0.0, Color(_colour[id], 0.85))
	match id:
		"bolt":
			fx.flash(Color(0.62, 0.88, 1.0, 0.24), 0.4)
			for k in 3:
				_bolts.append([fx.him + Vector3(0.0, 9.0, 0.0) + _side(k * 2.1, 1.5), fx.him + Vector3(0.0, 1.9, 0.0), -0.05 * k, k])
			fx.shake(0.3)
		"jolt":
			fx.flash(Color(1.0, 0.92, 0.5, 0.20), 0.35)
			fx.shake(0.25)
		"bats":
			fx.puffs(fx.him + Vector3(0.0, 0.9, 0.0), 7, Color(0.24, 0.16, 0.34, 0.85), 1.0, 2.6)
		"mist":
			fx.puffs(fx.him + Vector3(0.0, 0.7, 0.0), 9, Color(0.50, 0.48, 0.74, 0.8), 1.3, 2.4)
		"feast":
			fx.flash(Color(1.0, 0.2, 0.25, 0.16), 0.5)
		"howl":
			fx.shake(0.3)
		"moon":
			fx.flash(Color(0.95, 0.95, 0.80, 0.22), 0.5)
		"raise":
			fx.shake(0.25)
		"toll":
			fx.shake(0.15)


func did(what: String, about: Dictionary) -> void:
	match what:
		"bolt":
			if _bolts.size() < 8:
				var to := fx.world.spot(float(about["at"]), 0.0, 0.8)
				_bolts.append([fx.him + Vector3(0.0, 1.3, 0.0) + fx.ahead * 0.4, to, 0.0, randf() * 50.0])
				var next := _next_after(float(about["at"]))
				if next != null:
					_bolts.append([to, fx.world.spot(next.at, 0.0, 0.8), -0.04, randf() * 50.0])
		"beast":
			if about["on"]:
				fx.shake(0.45)
				fx.flash(Color(1.0, 0.75, 0.35, 0.24), 0.45)
				fx.puffs(fx.him + Vector3(0.0, 0.8, 0.0), 10, Color(0.44, 0.40, 0.46, 0.9), 1.3, 3.2)
		"raised":
			var foot := fx.world.spot(float(about["at"]), 0.0, 0.05)
			fx.bit(FightFx.Lies.GROUND, FxSheet.RING, foot, Vector3.ZERO, 0.7, Vector2(0.5, 1.9), 1.0, 0.0, Color(GRAVE.darkened(0.2), 0.95))
			fx.puffs(foot + Vector3(0.0, 0.15, 0.0), 4, Color(0.42, 0.50, 0.34, 0.8), 0.6, 1.2)
		"burst":
			fx.shake(0.4)
			fx.flash(Color(0.55, 1.0, 0.55, 0.20), 0.4)
		"blow":
			_blow(String(about["kind"]), fx.world.spot(float(about["at"])), int(about["others"]), float(about["at"]))


func _next_after(at: float) -> Monster:
	for one: Monster in fx.world.battle.monsters:
		if one.at > at + 0.2 and one.at < at + 6.0:
			return one
	return null


func _side(a: float, out: float) -> Vector3:
	return Vector3(cos(a) * out, 0.0, sin(a) * out)


func _blow(kind: String, foot: Vector3, others: int, at: float) -> void:
	_mark = foot
	var on_it := foot + Vector3(0.0, 0.9, 0.0) + fx.space.toward * 0.8
	match kind:
		"slam", "quake":
			var big := 1.0 if kind == "slam" else 0.62
			fx.skills.crack(foot - fx.ahead * 0.3 + Vector3(0.0, 0.05, 0.0), Color("#4fc6ee"), big)
			fx.shake(0.65 * big)
			for k in 2:
				fx.bit(FightFx.Lies.GROUND, FxSheet.SHOCK, foot + Vector3(0.0, 0.05, 0.0), Vector3.ZERO, 0.45 + 0.15 * k,
					Vector2(1.0, (6.0 + 2.5 * k) * big), 1.0, 0.0, Color(SPARK if k == 0 else Color.WHITE, 0.9))
			for k in 1 + mini(others, 3):  # It runs on down the road.
				var next := foot + fx.ahead * (1.2 + 1.5 * k)
				fx.puffs(next + Vector3(0.0, 0.2, 0.0), 4, Color(0.80, 0.74, 0.66, 0.9), 0.9 * big, 3.2)
				for _n in roundi(5 * fx.full):
					fx.chips.add(next, Vector3(randf_range(-1.5, 2.5), randf_range(3.5, 7.0) * big, randf_range(-2.0, 2.0)),
						randf_range(0.16, 0.30) * fx.small, randf_range(0.8, 1.2), Color("#7f6d5c").lightened(randf() * 0.25))
		"bats":
			fx.puffs(foot - fx.ahead * 0.8 + Vector3(0.0, 0.9, 0.0), 6, Color(0.24, 0.16, 0.34, 0.85), 1.0, 2.6)
			_claw_marks(on_it, RED, 2.6)
			fx.shake(0.3)
		"claws":
			_claw_marks(on_it, RED, 1.9)
		"rend":
			_claw_marks(on_it, AMBER, 2.4)
			fx.shake(0.18)
		"pounce":
			fx.skills.crack(foot + Vector3(0.0, 0.05, 0.0), Color("#ffae4a"), 0.6)
			_claw_marks(on_it, AMBER, 2.9)
			fx.puffs(foot + Vector3(0.0, 0.2, 0.0), 8, Color(0.80, 0.74, 0.66, 0.9), 1.0, 4.4)
			fx.shake(0.55)
		"spear":
			_spear = fx.him + Vector3(0.0, 1.05, 0.0)
			_since["spear"] = 0.0
			fx.shake(0.25)
		"burst":
			for k in 10:
				var a := k * TAU / 10.0
				fx.bit(FightFx.Lies.STREAK, FxSheet.STREAK, on_it, (_space.right * cos(a) + _space.up * sin(a)) * randf_range(5.0, 9.0),
					0.42, Vector2(0.24, 0.08), 0.09, 0.0, Color(GRAVE, 1.0), 2.0, 2.8)
			fx.spark(on_it, FxSheet.BURST_0, 2.4, Color(0.30, 0.78, 0.36, 0.95), 0.24)
			fx.spark(on_it, FxSheet.BURST_1, 1.4, Color(0.94, 1.0, 0.90, 1.0), 0.18)
			fx.puffs(foot + Vector3(0.0, 0.7, 0.0), 8, Color(0.42, 0.66, 0.42, 0.85), 1.1, 3.6)
		"reap":
			_since["reap"] = 0.0
			fx.shake(0.45)
			fx.flash(Color(0.75, 0.80, 1.0, 0.18), 0.35)
	if others > 0 and kind == "spear":
		_mark = fx.world.spot(at + 5.0)


## Four lines torn in the air, one just after the other.
func _claw_marks(at: Vector3, colour: Color, wide: float) -> void:
	var lean := randf_range(0.5, 1.0) * (1.0 if randf() < 0.5 else -1.0)
	var way := (_space.right * cos(lean) - _space.up * sin(lean))
	var off := (_space.right * sin(lean) + _space.up * cos(lean))
	for k in 4:
		var here := at + off * (k - 1.5) * 0.17 * wide * 0.6
		var long := wide * (1.0 - 0.13 * absf(k - 1.5))
		fx.bit(FightFx.Lies.STREAK, FxSheet.WEDGE, here + way * long * 0.5, way * 0.01, 0.30, Vector2(0.17, 0.05), 100.0 * long, 0.0,
			Color(colour.darkened(0.15), 1.0))
		fx.bit(FightFx.Lies.STREAK, FxSheet.STREAK, here + way * long * 0.46 + _space.toward * 0.02, way * 0.01, 0.22, Vector2(0.09, 0.02),
			90.0 * long, 0.0, Color(1.0, 0.97, 0.92, 1.0))


# ---------------------------------------------------------------- every frame

func paint(delta: float) -> void:
	_space = fx.space
	if Hero.path.is_empty():
		return
	_spin += delta
	_ember -= delta
	for id: String in _since:
		if _since[id] < LONG_AGO:
			_since[id] += delta
	for id: String in LASTING:
		var on := Hero.soul_hits > 0 if id == "souls" else Hero.active.has(id)
		_on[id] = move_toward(_on[id], 1.0 if on else 0.0, delta * 4.0)
	_paint_bolts(delta)
	match Hero.path:
		"frankenstein":
			if _on["bolt"] > 0.01:
				_charged(_on["bolt"])
			if _since["jolt"] < 0.7:
				_clap(_since["jolt"])
			if _on["jolt"] > 0.01:
				_stunned(_on["jolt"])
			if _on["heart"] > 0.01:
				_heart(_on["heart"])
		"vampire":
			if _since["bats"] < 0.75:
				_bats(_since["bats"])
			if _on["feast"] > 0.01:
				_feast(_on["feast"])
			if _on["mist"] > 0.01:
				_mist(_on["mist"])
		"werewolf":
			if _since["howl"] < 1.3:
				_howl(_since["howl"] - 0.35)
			if _on["howl"] > 0.01:
				_howling(_on["howl"])
			if _on["beast"] > 0.01:
				_beast(_on["beast"])
			if _since["moon"] < 2.4:
				_moon(_since["moon"])
		"necromancer":
			if _since["raise"] < 1.4:
				_raise(_since["raise"])
			if _since["spear"] < 0.55:
				_bone_spear(_since["spear"])
			if _on["rally"] > 0.01:
				_rally(_on["rally"])
			_graves()
		"reaper":
			if _since["reap"] < 0.55:
				_reap(_since["reap"])
			if _on["souls"] > 0.01:
				_souls(_on["souls"])
			if _on["door"] > 0.01:
				_door(_on["door"])
			if _on["toll"] > 0.01:
				_toll(_on["toll"])
	if _tolled < 1.0:
		_tolled += delta
		_bell_falls(_tolled)


func _embers(every: float, cell: int, colour: Color, out: float, up: float, size: float) -> void:
	if _ember > 0.0:
		return
	_ember = every / maxf(fx.full, 0.4)
	fx.bit(FightFx.Lies.FACING, cell, fx.him + _side(randf() * TAU, randf() * out) + Vector3(0.0, randf_range(0.1, 1.4), 0.0),
		Vector3(randf_range(-0.3, 0.3), up * randf_range(0.6, 1.2), 0.0), 0.7, Vector2(size, size * 0.3), 1.0, randf() * TAU, colour, 0.0,
		0.0, 2.0)


# -------------------------------------------------------------- frankenstein

## Three crooked pieces each, never the same twice.
func _paint_bolts(delta: float) -> void:
	for one: Array in _bolts.duplicate():
		one[2] = float(one[2]) + delta
		var t := float(one[2])
		if t < 0.0:
			continue
		if t > 0.20:
			_bolts.erase(one)
			continue
		_bolt(one[0], one[1], float(one[3]) + floorf(t * 30.0) * 3.0, 1.0 - t / 0.20, 0.5)


func _bolt(from: Vector3, to: Vector3, salt: float, seen: float, wide: float) -> void:
	var last := from
	var long := from.distance_to(to)
	for k in 3:
		var next := from.lerp(to, (k + 1) / 3.0)
		if k < 2:
			next += (_space.right * (FxSkills._chance(k, salt) - 0.5) + _space.up * (FxSkills._chance(k + 5.0, salt) - 0.5)) * long * 0.22
		_space.along(FxSheet.BOLT_0 + k % 2, last, next, wide * 1.5, Color(0.14, 0.52, 0.95, 0.85 * seen))
		_space.along(FxSheet.BOLT_0 + k % 2, last, next, wide, Color(0.94, 0.99, 1.0, seen))
		last = next
	_space.facing(FxSheet.GLOW, to, 1.7, 1.7, 0.0, Color(0.30, 0.75, 1.0, 0.8 * seen + LIGHT))
	_space.facing(FxSheet.GLINT, to + _space.toward * 0.2, 1.3, 1.3, salt, Color(1.0, 1.0, 1.0, seen))


func _charged(on: float) -> void:
	fx.tint(Color(0.30, 0.70, 1.0), 0.26 * on)
	_space.lying(FxSheet.RING, fx.him + Vector3(0.0, 0.05, 0.0), 2.0, 2.0, 0.0, Color(0.30, 0.75, 1.0, 0.85 * on))
	_space.facing(FxSheet.GLOW, fx.him + Vector3(0.0, 1.5, 0.0), 3.4, 3.4, 0.0, Color(0.16, 0.55, 1.0, 0.42 * on + LIGHT))
	for k in 4:
		var beat := floorf(fx.time * 11.0 + k * 0.37)
		if FxSkills._chance(beat, k) < 0.35:
			continue
		var a := FxSkills._chance(beat, 3.0 + k) * TAU
		var from := fx.him + _side(a, 0.35) + Vector3(0.0, 0.4 + 1.7 * FxSkills._chance(beat, 8.0 + k), 0.0)
		var to := from + _side(a + 0.8, 0.55) + Vector3(0.0, (FxSkills._chance(beat, 11.0 + k) - 0.5) * 1.1, 0.0)
		_space.along(FxSheet.BOLT_0 + k % 2, from, to, 0.36, Color(0.72, 0.94, 1.0, on))


func _clap(t: float) -> void:
	var s := t / 0.7
	var hands := fx.him + fx.ahead * 0.7 + Vector3(0.0, 1.2, 0.0)
	for k in 3:
		var w := clampf(s * 1.4 - k * 0.14, 0.0, 1.0)
		if w > 0.0 and w < 1.0:
			_space.facing(FxSheet.RING, hands + fx.ahead * 2.6 * w + _space.toward * 0.5, 0.6 + 3.4 * w, 0.6 + 3.4 * w, 0.0,
				Color(1.0, 0.84, 0.25, 1.0 - w))
	_space.facing(FxSheet.BURST_0, hands + _space.toward * 0.5, 1.8, 1.8, t * 3.0, Color(1.0, 0.90, 0.45, maxf(1.0 - s * 2.2, 0.0)))


## It cannot do a thing: rings of it round the one he fights, and stars over it.
func _stunned(on: float) -> void:
	var foe := fx.world.battle.in_reach()
	if foe == null:
		return
	var tall := FightFx.tall_of(foe)
	var middle := fx.world.spot(foe.at, 0.0, tall * 0.5)
	for k in 3:
		var salt := floorf(fx.time * 12.0) + k * 7.0
		var a := FxSkills._chance(salt, 1.0) * TAU
		var from := middle + _side(a, tall * 0.42) + Vector3(0.0, (FxSkills._chance(salt, 2.0) - 0.5) * tall, 0.0) + _space.toward * tall * 0.3
		var to := middle + _side(a + 1.3, tall * 0.46) + Vector3(0.0, (FxSkills._chance(salt, 3.0) - 0.5) * tall, 0.0) + _space.toward * tall * 0.3
		_space.along(FxSheet.BOLT_0 + k % 2, from, to, 0.42, Color(1.0, 0.92, 0.45, on))
	for k in 5:
		var a := fx.time * 4.0 + k * TAU / 5.0
		_space.facing(FxSheet.STAR5, middle + _side(a, 0.3 + tall * 0.25) + Vector3(0.0, tall * 0.62 + 0.15, 0.0), 0.34, 0.34, a,
			Color(1.0, 0.95, 0.60, on))


## It beats; and the road feels it.
func _heart(on: float) -> void:
	var beat := fposmod(fx.time * 1.7, 1.0)
	var thump := exp(-beat * 6.0) + 0.7 * exp(-fposmod(beat - 0.22, 1.0) * 7.0)
	fx.tint(Color(0.95, 0.25, 0.20), (0.18 + 0.16 * thump) * on)
	var heart := fx.him + Vector3(0.0, 1.25, 0.0)
	_space.facing(FxSheet.GLOW, heart, 2.6 + 1.4 * thump, 2.6 + 1.4 * thump, 0.0, Color(1.0, 0.18, 0.12, (0.5 + 0.35 * thump) * on + LIGHT))
	_space.lying(FxSheet.SHOCK, fx.him + Vector3(0.0, 0.05, 0.0), 1.2 + 3.6 * beat, 1.2 + 3.6 * beat, 0.0,
		Color(0.92, 0.28, 0.22, 0.85 * (1.0 - beat) * on))
	_embers(0.07, FxSheet.DOT, Color(1.0, 0.45, 0.30, 1.0), 0.7, 2.2, 0.13)


# ------------------------------------------------------------------ vampire

## One bat: two wings that beat, a body, and eyes.
func _bat(at: Vector3, size: float, salt: float, seen: float, dark: Color) -> void:
	var beat := sin(fx.time * 26.0 + salt * 6.0)
	for s: float in [-1.0, 1.0]:
		var out := (_space.right * s + _space.up * (0.15 + 0.75 * beat)) * size
		_space.put(FxSheet.WEDGE, at + out * 0.5, -out, (_space.up * -1.0 + _space.right * 0.2 * s) * size * 0.75, Color(dark, seen))
		_space.facing(FxSheet.DOT, at + _space.right * s * size * 0.07 + _space.up * size * 0.05 + _space.toward * 0.03, size * 0.10, size * 0.10,
			0.0, Color(1.0, 0.25, 0.30, seen))
	_space.facing(FxSheet.DISC, at, size * 0.30, size * 0.42, 0.0, Color(dark, seen))


func _bats(t: float) -> void:
	for k in 15:
		var late := FxSkills._chance(k, 1.0) * 0.14
		var s := smoothstep(0.0, 1.0, (t - late) / 0.30)
		var fan := _side(FxSkills._chance(k, 2.0) * TAU, 0.35 + 0.9 * FxSkills._chance(k, 3.0))
		var at := _from.lerp(fx.him, s) + fan * (0.5 + 0.8 * sin(s * PI))
		at.y += 0.5 + 1.3 * FxSkills._chance(k, 4.0)
		var out := maxf(t - 0.38, 0.0) / 0.37
		at += (fan * 2.6 + Vector3(0.0, 2.4 + FxSkills._chance(k, 5.0), 0.0)) * out
		_bat(at, 0.44 + 0.22 * FxSkills._chance(k, 6.0), k, minf(t * 14.0, 1.0) * (1.0 - out * out),
			Color("#2a1b3c") if k % 3 else Color("#4a2338"))


## Everything that is in the other comes over to him.
func _feast(on: float) -> void:
	fx.tint(Color(0.85, 0.10, 0.16), 0.30 * on)
	var heart := fx.him + Vector3(0.0, 1.1, 0.0)
	_space.lying(FxSheet.RING, fx.him + Vector3(0.0, 0.05, 0.0), 1.9, 1.9, 0.0, Color(0.80, 0.10, 0.18, 0.9 * on))
	_space.facing(FxSheet.GLOW, heart, 3.0, 3.0, 0.0, Color(0.95, 0.08, 0.14, 0.48 * on + LIGHT))
	var foe := fx.world.battle.in_reach()
	if foe == null:
		return
	var there := fx.world.spot(foe.at, 0.0, FightFx.tall_of(foe) * 0.55) + _space.toward * 0.6
	for k in 12:
		var t := fposmod(_spin * 1.5 + k / 12.0, 1.0)
		var bend := (_space.up * sin(k * 2.4) + _space.toward * cos(k * 2.4) * 0.6) * 0.75
		var here := there.lerp(heart, t) + bend * sin(t * PI)
		var was := there.lerp(heart, maxf(t - 0.12, 0.0)) + bend * sin(maxf(t - 0.12, 0.0) * PI)
		_space.along(FxSheet.STREAK, was, here, 0.22, Color(0.95, 0.12, 0.20, sin(t * PI) * on))
		if k % 3 == 0:
			_space.facing(FxSheet.DOT, here, 0.13, 0.13, 0.0, Color(1.0, 0.55, 0.50, sin(t * PI) * on))


func _mist(on: float) -> void:
	fx.tint(Color(0.42, 0.40, 0.85), 0.26 * on)
	for k in 12:
		var t := fposmod(_spin * (0.9 + 0.5 * FxSkills._chance(k, 1.0)) + FxSkills._chance(k, 2.0), 1.0)
		var at := fx.him - fx.ahead * (3.6 * t - 0.4) + Vector3(0.0, 0.25 + 0.9 * FxSkills._chance(k, 3.0), (FxSkills._chance(k, 4.0) - 0.5) * 1.3)
		var wide := 0.7 + 1.1 * t
		_space.facing(FxSheet.PUFF_0 + k % 2, at, wide, wide, k + t, Color(0.46, 0.44, 0.72, 0.55 * sin(t * PI) * on))
	for k in 4:
		var a := _spin * 3.2 + k * TAU / 4.0
		_bat(fx.him + _side(a, 1.05) + Vector3(0.0, 1.3 + 0.4 * sin(a * 1.7), 0.0), 0.34, k, on, Color("#35295a"))


# ----------------------------------------------------------------- werewolf

func _howl(t: float) -> void:
	if t < 0.0:
		return
	var mouth := fx.him + Vector3(0.0, 2.2, 0.0)
	for k in 5:
		var s := (t - k * 0.12) / 0.6
		if s <= 0.0 or s >= 1.0:
			continue
		var wide := 0.7 + 6.4 * (1.0 - (1.0 - s) * (1.0 - s))
		_space.facing(FxSheet.RING, mouth, wide, wide, 0.0, Color(0.93, 0.90, 0.78, 0.9 * (1.0 - s)))
		_space.lying(FxSheet.RING, fx.him + Vector3(0.0, 0.06, 0.0), wide * 1.2, wide * 1.2, 0.0, Color(1.0, 0.75, 0.35, 0.7 * (1.0 - s)))


func _howling(on: float) -> void:
	fx.tint(Color(0.95, 0.80, 0.50), 0.20 * on)
	_space.lying(FxSheet.RING, fx.him + Vector3(0.0, 0.05, 0.0), 1.9, 1.9, 0.0, Color(0.95, 0.85, 0.60, 0.85 * on))
	_embers(0.06, FxSheet.LEAF, Color(0.95, 0.75, 0.42, 1.0), 0.9, 2.4, 0.18)


## The air is hot where he stands.
func _beast(on: float) -> void:
	fx.tint(Color(1.0, 0.50, 0.14), 0.24 * on)
	var beat := 0.5 + 0.5 * sin(fx.time * 7.0)
	_space.facing(FxSheet.GLOW, fx.him + Vector3(0.0, 1.2, 0.0), 4.0, 4.0, 0.0, Color(1.0, 0.42, 0.08, (0.30 + 0.12 * beat) * on + LIGHT))
	_space.lying(FxSheet.RING, fx.him + Vector3(0.0, 0.05, 0.0), 2.5, 2.5, 0.0, Color(1.0, 0.55, 0.15, 0.9 * on))
	_embers(0.05, FxSheet.CHIP_0, Color(1.0, 0.62, 0.20, 1.0), 0.8, 2.8, 0.12)


## It stands behind him, far too large.
func _moon(t: float) -> void:
	var seen := smoothstep(0.0, 0.25, t) * (1.0 - smoothstep(1.7, 2.4, t))
	var at := fx.him + _space.up * (2.0 + 0.3 * t) - _space.toward * 1.6
	_space.facing(FxSheet.GLOW, at, 8.5, 8.5, 0.0, Color(0.85, 0.86, 0.62, 0.55 * seen + LIGHT))
	_space.facing(FxSheet.DISC, at, 4.3, 4.3, 0.0, Color(0.93, 0.92, 0.80, 0.96 * seen))
	for one: Array in [[-0.7, 0.5, 0.9], [0.6, -0.4, 1.2], [0.5, 0.9, 0.6], [-0.4, -0.9, 0.7]]:
		_space.facing(FxSheet.DISC, at + _space.right * float(one[0]) + _space.up * float(one[1]) + _space.toward * 0.02, one[2], one[2], 0.0,
			Color(0.80, 0.79, 0.68, 0.8 * seen))


# -------------------------------------------------------------- necromancer

## A circle with writing in it, and light out of the ground.
func _raise(t: float) -> void:
	var seen := smoothstep(0.0, 0.15, t) * (1.0 - smoothstep(0.9, 1.4, t))
	var foot := fx.him + Vector3(0.0, 0.05, 0.0)
	for k in 2:
		_space.lying(FxSheet.RING, foot, 5.0 - 1.5 * k, 5.0 - 1.5 * k, 0.0, Color(0.36, 0.86, 0.34, 0.95 * seen))
	for k in 9:
		var a := k * TAU / 9.0 + _spin * (0.8 if k % 2 == 0 else 0.8)
		var at := foot + _side(a, 2.05)
		_space.lying(FxSheet.SPARKLE if k % 3 else FxSheet.STAR5, at, 0.6, 0.6, a, Color(0.75, 1.0, 0.65, seen))
		var tall := 1.4 + 1.3 * FxSkills._chance(k, 2.0)
		_space.put(FxSheet.BEAM, at + Vector3(0.0, tall * 0.5, 0.0), Vector3(0.0, tall, 0.0), _space.right * 0.5, Color(0.30, 0.95, 0.35, 0.65 * seen + LIGHT))


func _bone_spear(t: float) -> void:
	var s := t / 0.55
	var from := _spear + _space.toward * 1.0  # Before them, not inside.
	var way := (_mark + Vector3(0.0, 0.9, 0.0) + _space.toward * 1.0 - from)
	way = way.normalized() * maxf(way.length() + 5.0, 10.0)  # Well past the number over the first of them.
	var gone := 1.0 - (1.0 - minf(s * 1.5, 1.0)) ** 2
	var tip := from + way * gone
	var tail := from + way * maxf(gone - 0.36, 0.0)
	var seen := 1.0 - smoothstep(0.55, 1.0, s)
	_space.along(FxSheet.STREAK, from, tip, 1.5, Color(0.35, 0.92, 0.35, 0.8 * seen + LIGHT))
	var on := way.normalized()
	var long := (tip - tail).length()
	var bone := Color(0.98, 0.94, 0.80, seen)
	var dark := Color(0.22, 0.17, 0.12, seen)
	if long > 0.6:
		var neck := tip - on * 0.75
		_space.along(FxSheet.DOT, tail, neck, 0.26, dark)
		_space.along(FxSheet.DOT, tail, neck, 0.15, bone)
		for k in 9:  # It was somebody's back.
			var at := tail.lerp(neck, k / 9.0)
			var r := 0.24 + 0.018 * k
			_space.facing(FxSheet.DISC, at, r + 0.12, r + 0.12, 0.0, dark)
			_space.facing(FxSheet.DISC, at, r, r, 0.0, bone)
		for k in 8:  # The point, in slices.
			var w := 0.62 * (1.0 - k / 8.0)
			var here := neck + on * (0.14 * k)
			_space.along(FxSheet.DOT, here, here + on * 0.15, w + 0.12, dark)
		for k in 8:
			var here := neck + on * (0.14 * k)
			_space.along(FxSheet.DOT, here, here + on * 0.15, 0.62 * (1.0 - k / 8.0), bone)
	for k in 3:  # what it goes through
		var at := from + way * (0.32 + 0.28 * k)
		var w := (gone - 0.32 - 0.28 * k) * 3.0
		if w > 0.0 and w < 1.0:
			_space.facing(FxSheet.RING, at + _space.toward * 0.4, 0.5 + 2.0 * w, 0.5 + 2.0 * w, 0.0, Color(0.80, 1.0, 0.70, 1.0 - w))


func _rally(on: float) -> void:
	fx.tint(Color(0.35, 0.90, 0.40), 0.22 * on)
	var beat := fposmod(fx.time * 2.5, 1.0)
	_space.lying(FxSheet.RING, fx.him + Vector3(0.0, 0.05, 0.0), 1.2 + 4.2 * beat, 1.2 + 4.2 * beat, 0.0,
		Color(0.45, 0.95, 0.40, 0.9 * (1.0 - beat) * on))
	_embers(0.06, FxSheet.FLAME, Color(0.40, 1.0, 0.45, 1.0), 1.6, 1.8, 0.22)


## A little light under each of those who follow him.
func _graves() -> void:
	var dance: float = _on["rally"]
	for at: Vector3 in fx.world.monsters.crew.spots():
		var foot := Vector3(at.x, 0.05, at.z)
		_space.lying(FxSheet.GLOW, foot, 1.5, 1.5, 0.0, Color(0.25, 0.85, 0.30, 0.55 + 0.30 * dance))
		_space.lying(FxSheet.RING, foot, 0.95 + 0.2 * dance * sin(fx.time * 14.0), 0.95, 0.0, Color(0.55, 1.0, 0.50, 0.35 + 0.55 * dance))


# ------------------------------------------------------------------- reaper

## One long stroke through all that is in front of him.
func _reap(t: float) -> void:
	var s := t / 0.55
	var middle := fx.him + fx.ahead * 0.9 + Vector3(0.0, 0.85, 0.0)
	var a := lerpf(1.9, -1.5, 1.0 - (1.0 - s) ** 3)
	for k in 7:
		var b := a + k * 0.27 * (1.0 - s * 0.4)
		var seen := (1.0 - k / 7.0) * (1.0 - s * s)
		var out := fx.ahead * cos(b) + fx.ahead.cross(Vector3.UP) * sin(b)
		var along := fx.ahead * -sin(b) + fx.ahead.cross(Vector3.UP) * cos(b)
		_space.put(FxSheet.SLASH, middle + out * 1.55, along * 2.3, -out * 1.5, Color(0.42, 0.38, 0.86, 0.85 * seen))
		_space.put(FxSheet.SLASH_THIN, middle + out * 1.70 + Vector3(0.0, 0.03, 0.0), along * 2.2, -out * 1.3, Color(0.90, 0.96, 1.0, seen))


## One small light for every blow that is left, going round the blade's end of him.
func _souls(on: float) -> void:
	var left := maxi(Hero.soul_hits, 1)
	for k in mini(left, 14):
		var a := _spin * 2.6 + k * TAU / mini(left, 14)
		var at := fx.him + _side(a, 0.95) + Vector3(0.0, 1.35 + 0.3 * sin(a * 2.0 + k), 0.0)
		var was := fx.him + _side(a - 0.55, 0.95) + Vector3(0.0, 1.35 + 0.3 * sin((a - 0.55) * 2.0 + k), 0.0)
		_space.along(FxSheet.STREAK, was, at, 0.26, Color(0.25, 0.80, 0.90, 0.9 * on))
		_space.facing(FxSheet.GLOW, at, 0.75, 0.75, 0.0, Color(0.20, 0.75, 0.90, 0.7 * on + LIGHT))
		_space.facing(FxSheet.DISC, at, 0.17, 0.17, 0.0, Color(0.92, 1.0, 1.0, on))


## It stands behind the one he fights, a hand's breadth open.
func _door(on: float) -> void:
	fx.tint(Color(0.70, 0.14, 0.22), 0.30 * on)
	var foe := fx.world.battle.in_reach()
	var at := (fx.world.spot(foe.at + 0.4 + FightFx.tall_of(foe) * 0.5) if foe != null else fx.him + fx.ahead * 3.2)
	at -= _space.toward * 0.6
	var wide := 1.9
	var tall := 3.5 * on
	var middle := at + Vector3(0.0, tall * 0.5, 0.0)
	_space.put(FxSheet.BEAM, middle, Vector3(0.0, tall * 1.25, 0.0), _space.right * wide * 1.9, Color(0.85, 0.10, 0.20, 0.65 * on))
	_space.put(FxSheet.BEAM, middle, Vector3(0.0, tall * 1.1, 0.0), _space.right * wide * 0.5, Color(1.0, 0.72, 0.66, 0.95 * on))
	for s: float in [-1.0, 1.0]:  # posts, the lintel, and the two leaves of it
		var foot := at + _space.right * s * wide * 0.55
		_space.put(FxSheet.DOT, foot + Vector3(0.0, tall * 0.5, 0.0), _space.right * 0.20, Vector3(0.0, -tall, 0.0), Color(0.15, 0.08, 0.14, on))
		var leaf := foot - _space.right * s * wide * 0.21 + _space.toward * 0.12
		_space.put(FxSheet.DOT, leaf + Vector3(0.0, tall * 0.48, 0.0), _space.right * wide * 0.34, Vector3(0.0, -tall * 0.95, 0.0),
			Color(0.24, 0.13, 0.20, 0.96 * on))
	_space.put(FxSheet.DOT, at + Vector3(0.0, tall, 0.0), _space.right * wide * 1.35, Vector3(0.0, -0.26, 0.0), Color(0.15, 0.08, 0.14, on))
	_space.lying(FxSheet.GLOW, at + Vector3(0.0, 0.05, 0.0) - fx.ahead * 0.8, 3.4, 2.4, 0.0, Color(0.95, 0.15, 0.20, 0.6 * on + LIGHT))


## The hours over his head, and how many of them are left.
func _toll(on: float) -> void:
	fx.tint(Color(0.85, 0.70, 0.35), 0.20 * on)
	var all := maxf(Hero.art("toll", "seconds"), 0.1)
	var left := clampf(float(Hero.active.get("toll", 0.0)) / all, 0.0, 1.0)
	var tick := 1.0 + 0.10 * exp(-fposmod(-left * all, 1.0) * 7.0)
	var at := fx.him + Vector3(0.0, 3.0, 0.0) - _space.toward * 0.3
	_space.facing(FxSheet.GLOW, at, 3.0, 3.0, 0.0, Color(0.95, 0.70, 0.20, 0.40 * on + LIGHT))
	_space.facing(FxSheet.CLOCK, at, 1.7 * tick, 1.7 * tick, 0.0, Color(0.98, 0.86, 0.52, on))
	var a := TAU * (1.0 - left)
	var way := _space.up * cos(a) + _space.right * sin(a)
	_space.facing(FxSheet.HAND, at + way * 0.34 + _space.toward * 0.05, 0.22, 0.70, a, Color(0.35, 0.10, 0.12, on))


## All of it at once, on whoever stands there.
func tolled(monster: Monster) -> void:
	_tolled = 0.0
	_mark = fx.world.spot(monster.at)
	fx.shake(0.6)
	fx.flash(Color(1.0, 0.88, 0.55, 0.26), 0.5)
	fx.skills.crack(_mark + Vector3(0.0, 0.05, 0.0), Color("#ffce6a"), 0.8)


func _bell_falls(t: float) -> void:
	for k in 4:
		var s := (t - k * 0.10) / 0.6
		if s > 0.0 and s < 1.0:
			_space.lying(FxSheet.RING, _mark + Vector3(0.0, 0.06 + 0.5 * k * (1.0 - s), 0.0), 1.0 + 6.5 * s, 1.0 + 6.5 * s, 0.0,
				Color(1.0, 0.82, 0.40, 0.95 * (1.0 - s)))
	var seen := 1.0 - smoothstep(0.1, 0.6, t)
	_space.put(FxSheet.BEAM, _mark + Vector3(0.0, 3.5, 0.0), Vector3(0.0, 8.0, 0.0), _space.right * 2.6, Color(1.0, 0.78, 0.32, 0.9 * seen + LIGHT))


func shift(by: float) -> void:
	var back := Vector3(-by, 0.0, 0.0)
	_from += back
	_mark += back
	_spear += back
	for one: Array in _bolts:
		one[0] = (one[0] as Vector3) + back
		one[1] = (one[1] as Vector3) + back
