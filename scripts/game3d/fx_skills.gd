class_name FxSkills
extends RefCounted
## What surrounds him when he does something clever. His own body is HeroView's;
## this is the air, the ground and the light.
##
## Each skill has a burst (`_since` it was used) and, if it lasts, something that
## goes on for as long as it does (`_on`, which rises and sinks, so that nothing
## ever just appears). Worked out afresh every frame from those two numbers.
##
## Light alone is invisible on snow, so under every glow there is paint.

const LIGHT := FxBatch.LIGHT
const LONG_AGO := 99.0
const CRACKS := 2
const CRACK_SECONDS := 3.2

var fx: FightFx
var _space: FxSpace

var _since: Dictionary = {}
var _on: Dictionary = {}
var _colour: Dictionary = {}
var _rise: float = LONG_AGO
var _spin: float = 0.0
var _ember: float = 0.0
## Where the ground has been broken, and how long since.
var _crack_at: Array[Vector3] = []
var _crack_age := PackedFloat32Array()
var _crack_turn := PackedFloat32Array()
var _crack_ink := PackedColorArray()
var _crack_big := PackedFloat32Array()
var _next_crack: int = 0
## The colour of what Rewind gave back.
var _back := Color.WHITE


func _init(owner: FightFx) -> void:
	fx = owner
	for one: Dictionary in Content.skills:
		var id := String(one["id"])
		_since[id] = LONG_AGO
		_on[id] = 0.0
		_colour[id] = Color(String(one["colour"]))
	for _k in CRACKS:
		_crack_at.append(Vector3.ZERO)
		_crack_age.append(LONG_AGO)
		_crack_turn.append(0.0)
		_crack_ink.append(Color.WHITE)
		_crack_big.append(1.0)


func clear() -> void:
	for id: String in _since:
		_since[id] = LONG_AGO
		_on[id] = 0.0
	_rise = LONG_AGO
	_crack_age.fill(LONG_AGO)


func used(id: String) -> void:
	if not _since.has(id):
		return  # A path's: FxPaths has it.
	_since[id] = 0.0
	var colour: Color = _colour[id]
	var foot := fx.him + Vector3(0.0, 0.05, 0.0)
	fx.bit(FightFx.Lies.GROUND, FxSheet.SHOCK, foot, Vector3.ZERO, 0.45, Vector2(0.8, 4.2), 1.0, 0.0,
		Color(colour, 0.85))
	match id:
		"heavy":
			fx.spray(fx.him + Vector3(0.0, 1.2, 0.0), 8, Color(1.0, 0.45, 0.2, 1.0), 6.0, 0.12)
		"warcry":
			fx.shake(0.3)
			fx.flash(Color(1.0, 0.82, 0.4, 0.22), 0.5)
		"quickstep":
			fx.puffs(foot - fx.ahead * 0.5 + Vector3(0.0, 0.2, 0.0), 7, Color(0.88, 1.0, 0.98, 0.9), 0.8, 3.4)
		"fortune":
			fx.flash(Color(1.0, 0.88, 0.45, 0.20), 0.5)
		"rewind":
			_back = _colour.get(Hero.last_skill, Color.WHITE)


func ended(id: String) -> void:
	if id in ["storm", "quickstep"] and _colour.has(id):
		fx.puffs(fx.him + Vector3(0.0, 0.5, 0.0), 5, Color((_colour[id] as Color).lightened(0.6), 0.7), 0.8, 2.4)


func rise() -> void:
	_rise = 0.0


func paint(delta: float) -> void:
	_space = fx.space
	_spin += delta
	for id: String in _since:
		if _since[id] < LONG_AGO:
			_since[id] += delta
	_last("storm", Hero.active.has("storm"), delta)
	_last("warcry", Hero.active.has("warcry"), delta)
	_last("quickstep", Hero.active.has("quickstep"), delta)
	_last("fortune", Hero.active.has("fortune"), delta)
	_last("heavy", Hero.heavy_hits > 0, delta)
	_last("titan", Hero.titan_hits > 0, delta)
	_ember -= delta

	_paint_cracks(delta)
	if _on["warcry"] > 0.01:
		_warcry(_on["warcry"])
	if _since["warcry"] < 0.9:
		_shout(_since["warcry"])
	if _on["quickstep"] > 0.01:
		_quickstep(_on["quickstep"])
	if _on["heavy"] > 0.01:
		_heavy(_on["heavy"])
	if _since["flurry"] < 0.6:
		_flurry(_since["flurry"])
	if _on["storm"] > 0.01:
		_storm(_on["storm"])
	if _on["titan"] > 0.01:
		_titan(_on["titan"])
	if _since["breath"] < 1.5:
		_breath(_since["breath"])
	if _on["fortune"] > 0.01:
		_fortune(_on["fortune"])
	if _since["rewind"] < 1.3:
		_rewind(_since["rewind"])
	if _rise < 1.2:
		_rise += delta
		_rising(_rise)


func _last(id: String, on: bool, delta: float) -> void:
	_on[id] = move_toward(_on[id], 1.0 if on else 0.0, delta * 4.0)


static func _chance(k: float, salt: float) -> float:
	return fposmod(sin(k * 12.9898 + salt * 78.233) * 43758.5453, 1.0)


## A place round him: `a` the way round, `out` metres off, `over` the ground.
func _round(a: float, out: float, over: float) -> Vector3:
	return fx.him + Vector3(cos(a) * out, over, sin(a) * out)


# ------------------------------------------------------------------- the nine

## Five blades of it, one after another, out of his hand and into the next one.
func _flurry(t: float) -> void:
	var colour: Color = _colour["flurry"]
	for k in 5:
		var s := (t - k * 0.06) / 0.30
		if s <= 0.0 or s >= 1.0:
			continue
		var fan := (k - 2) * 0.34
		var at := fx.him + fx.ahead * lerpf(0.4, 2.3, s) + _space.up * fan * 0.8 \
			+ Vector3(0.0, 1.0, 0.0) + _space.toward * 0.5
		var turn := PI * 0.5 + fan * 0.9 - 0.5
		var seen := sin(s * PI)
		_space.facing(FxSheet.SLASH, at, 1.9, 1.05, turn, Color(colour.darkened(0.12), 0.95 * seen))
		_space.facing(FxSheet.SLASH_THIN, at, 1.8, 0.95, turn, Color(1.0, 0.97, 0.85, seen))
	var glow := (1.0 - t / 0.6)
	_space.facing(FxSheet.GLOW, fx.him + Vector3(0.0, 1.0, 0.0), 3.2, 3.2, 0.0,
		Color(1.0, 0.5, 0.15, 0.75 * glow + LIGHT))


## A flame over him for every heavy blow that is left, and heat off his hands.
func _heavy(on: float) -> void:
	var left := Hero.heavy_hits
	var head := fx.him + Vector3(0.0, 2.35, 0.0)
	_space.lying(FxSheet.RING, fx.him + Vector3(0.0, 0.05, 0.0), 1.9, 1.9, 0.0, Color(0.93, 0.25, 0.15, 0.75 * on))
	_space.facing(FxSheet.GLOW, fx.him + Vector3(0.0, 1.0, 0.0), 2.6, 2.6, 0.0,
		Color(1.0, 0.22, 0.08, (0.55 + 0.12 * sin(fx.time * 9.0)) * on + LIGHT))
	for k in left:
		var a := (k - (left - 1) * 0.5) * 0.34
		var lick := 1.0 + 0.14 * sin(fx.time * 14.0 + k * 1.9)
		var at := head + _space.right * sin(a) * 1.5 + _space.up * (cos(a) - 1.0) * 0.8
		_space.facing(FxSheet.FLAME, at, 0.36, 0.52 * lick, 0.06 * sin(fx.time * 8.0 + k),
			Color(0.90, 0.20, 0.10, on))
		_space.facing(FxSheet.FLAME, at - _space.up * 0.05, 0.20, 0.32 * lick, 0.0, Color(1.0, 0.82, 0.30, on))
	if _ember <= 0.0:
		_ember = 0.07
		fx.bit(FightFx.Lies.FACING, FxSheet.CHIP_0, _round(randf() * TAU, randf_range(0.2, 0.7), 0.5),
			Vector3(0.0, randf_range(1.2, 2.6), 0.0), 0.55, Vector2(0.15, 0.03), 1.0, randf() * TAU,
			Color(1.0, 0.45, 0.12, 1.0), -2.0)


## Knives and wind, round and round him.
func _storm(on: float) -> void:
	var colour: Color = _colour["storm"]
	var middle := fx.him + fx.ahead * 0.55
	var turn := -_spin * 11.0
	# The wind: crescents lying flat at three heights, each its own way round.
	for k in 5:
		var over := 0.25 + k * 0.42
		var a := turn * (1.0 - k * 0.07) + k * 2.4
		var wide := (3.2 + 0.35 * sin(k * 2.1)) * on
		var out := Vector3(cos(a), 0.0, sin(a))
		_space.put(FxSheet.SLASH, middle + out * wide * 0.28 + Vector3(0.0, over, 0.0),
			Vector3(-sin(a), 0.0, cos(a)) * wide, -out * wide * 0.5,
			Color(colour.darkened(0.06).lerp(Color.WHITE, 0.25 * (k % 2)), 0.80 * on))
	for k in 7:
		var a := turn + k * TAU / 7.0
		var out := (1.55 + 0.16 * sin(k * 3.0 + _spin * 5.0)) * on
		var at := middle + Vector3(cos(a) * out, 0.95 + 0.45 * sin(k * 2.3), sin(a) * out)
		var way := Vector3(sin(a), 0.0, -cos(a))
		_space.along(FxSheet.STREAK, at - way * 1.1 + Vector3(cos(a), 0.0, sin(a)) * -0.28, at, 0.24,
			Color(0.75, 0.95, 1.0, 0.85 * on))
		# The knife itself, its back to the outside.
		_space.put(FxSheet.BLADE, at, way * 0.95, -Vector3(cos(a), 0.25, sin(a)) * 0.95,
			Color(0.90, 0.98, 1.0, on))
	_space.lying(FxSheet.SHOCK, middle + Vector3(0.0, 0.05, 0.0), 4.0 * on, 4.0 * on, 0.0, Color(colour, 0.55 * on))
	_space.facing(FxSheet.GLOW, middle + Vector3(0.0, 0.9, 0.0), 4.2, 3.4, 0.0, Color(0.1, 0.55, 0.85, 0.42 * on + LIGHT))
	if _ember <= 0.0:
		_ember = 0.05
		var a := randf() * TAU
		fx.bit(FightFx.Lies.FACING, FxSheet.LEAF, middle + Vector3(cos(a) * 1.5, 0.2, sin(a) * 1.5),
			Vector3(sin(a) * 6.0, randf_range(1.0, 3.0), -cos(a) * 6.0), 0.5, Vector2(0.24, 0.14), 1.0, a,
			Color(0.72, 0.92, 0.98, 1.0), 0.0, 2.0, 9.0)


## It gathers over him until the blow: rays, and everything drawn in to it.
func _titan(on: float) -> void:
	var colour: Color = _colour["titan"]
	var heart := fx.him + Vector3(0.0, 2.15, 0.0) + fx.ahead * 0.25
	var beat := 1.0 + 0.10 * sin(fx.time * 13.0)
	_space.lying(FxSheet.RING, fx.him + Vector3(0.0, 0.06, 0.0), 2.6 * beat, 2.6 * beat, 0.0,
		Color(colour.darkened(0.15), 0.9 * on))
	_space.facing(FxSheet.GLOW, heart, 3.8 * beat, 3.8 * beat, 0.0, Color(0.50, 0.16, 0.92, 0.85 * on))
	_space.facing(FxSheet.GLOW, heart, 3.0 * beat, 3.0 * beat, 0.0, Color(0.45, 0.12, 0.95, 0.7 * on + LIGHT))
	for k in 7:
		var a := k * TAU / 7.0 + _spin * 0.9
		var long := (1.1 + 0.7 * _chance(k, 3.0)) * beat * on
		_space.along(FxSheet.WEDGE, heart, heart + (_space.right * cos(a) + _space.up * sin(a)) * long, 0.5,
			Color(0.88, 0.70, 1.0, 0.8 * on))
	for k in 12:
		var t := fposmod(_spin * 1.5 + _chance(k, 1.0), 1.0)
		var a := _chance(k, 2.0) * TAU + t * 1.8
		var way := _space.right * cos(a) + _space.up * sin(a)
		var out := (1.0 - t) * 2.3
		_space.along(FxSheet.STREAK, heart + way * (out + 0.45 * (1.0 - t)), heart + way * out, 0.13,
			Color(0.80, 0.45, 1.0, on * t))
	for k in 2:
		var step := floorf(fx.time * 12.0) + k * 7.0
		var a := _chance(step, 4.0) * TAU
		_space.along(FxSheet.BOLT_0 + k, heart, heart + (_space.right * cos(a) + _space.up * sin(a)) * 1.25, 0.42,
			Color(0.97, 0.90, 1.0, on))
	_space.facing(FxSheet.DISC, heart, 0.66 * beat, 0.66 * beat, 0.0, Color(0.42, 0.12, 0.78, on))
	_space.facing(FxSheet.DISC, heart, 0.50 * beat, 0.50 * beat, 0.0, Color(colour.lightened(0.25), on))
	_space.facing(FxSheet.GLINT, heart, 1.5 * beat, 1.5 * beat, _spin * 2.0, Color(1.0, 1.0, 1.0, on))


## And lets go. FightFx calls this for the blow itself.
func titan_lands(monster: Monster) -> void:
	var foot := fx.world.spot(monster.at - 0.3, 0.0, 0.05)
	var at := fx.contact(monster)
	fx.shake(0.75)
	fx.flash(Color(0.86, 0.70, 1.0, 0.32), 0.5)
	crack(foot, Color(0.62, 0.22, 1.0), 1.0)
	for k in 3:
		fx.bit(FightFx.Lies.GROUND, FxSheet.SHOCK, foot + Vector3(0.0, 0.02 * k, 0.0), Vector3.ZERO,
			0.45 + 0.18 * k, Vector2(1.0, 7.0 + 3.0 * k), 1.0, 0.0,
			[Color(1.0, 1.0, 1.0, 0.95), Color(0.75, 0.42, 1.0, 0.9), Color(0.55, 0.25, 0.9, 0.6)][k])
	fx.bit(FightFx.Lies.FACING, FxSheet.BURST_0, at, Vector3.ZERO, 0.26, Vector2(2.6, 4.6), 1.0, randf() * TAU,
		Color(0.60, 0.25, 0.95, 0.95))
	fx.bit(FightFx.Lies.FACING, FxSheet.BURST_1, at + _space.toward * 0.03, Vector3.ZERO, 0.20, Vector2(1.6, 2.8), 1.0,
		randf() * TAU, Color(1.0, 0.97, 1.0, 1.0))
	# A column of it, as tall as the window.
	var foot_high := foot + Vector3(0.0, 4.5, 0.0)
	fx.bit(FightFx.Lies.FACING, FxSheet.BEAM, foot_high, Vector3.ZERO, 0.34, Vector2(9.0, 10.0), 0.16, PI * 0.5,
		Color(0.72, 0.35, 1.0, 0.9 + LIGHT))
	for k in 14:
		var a := k * TAU / 14.0 + randf() * 0.3
		fx.bit(FightFx.Lies.STREAK, FxSheet.STREAK, at, (_space.right * cos(a) + _space.up * sin(a)) * randf_range(8.0, 12.0),
			randf_range(0.35, 0.55), Vector2(0.26, 0.08), 0.09, 0.0, Color(0.85, 0.55, 1.0, 1.0), 3.0, 2.8)
	for _k in roundi(18 * fx.full):
		var a := randf() * TAU
		fx.chips.add(foot + Vector3(cos(a), 0.2, sin(a)) * 0.5,
			Vector3(cos(a) * randf_range(1.0, 4.0), randf_range(4.0, 8.0), sin(a) * randf_range(1.0, 4.0)),
			randf_range(0.2, 0.38) * fx.small, randf_range(0.9, 1.4), Color("#8d7560").lightened(randf() * 0.3))
	fx.puffs(foot + Vector3(0.0, 0.25, 0.0), 10, Color(0.94, 0.89, 0.96, 0.92), 1.2, 5.5)


## The road breaks, and light comes up through it.
func crack(foot: Vector3, ink: Color, big: float) -> void:
	_crack_at[_next_crack] = foot
	_crack_age[_next_crack] = 0.0
	_crack_turn[_next_crack] = randf_range(-0.5, 0.5)
	_crack_ink[_next_crack] = ink
	_crack_big[_next_crack] = big
	_next_crack = (_next_crack + 1) % CRACKS


## The picture is half a star of cracks, so there are two of it, back to back.
func _paint_cracks(delta: float) -> void:
	for k in CRACKS:
		if _crack_age[k] >= CRACK_SECONDS:
			continue
		_crack_age[k] += delta
		var t := _crack_age[k] / CRACK_SECONDS
		var opens := 1.0 - exp(-_crack_age[k] * 16.0)
		var seen := 1.0 - smoothstep(0.55, 1.0, t)
		var a := _crack_turn[k]
		var long := 5.6 * opens * _crack_big[k]
		var ink := _crack_ink[k]
		var deep := long * 0.42
		for half: float in [1.0, -1.0]:
			var across := Vector3(cos(a), 0.0, sin(a)) * long * half
			var down := Vector3(-sin(a), 0.0, cos(a)) * deep * half
			var at := _crack_at[k] + down * 0.49
			_space.put(FxSheet.CRACK_GLOW, at, across, down,
				Color(ink, 0.95 * seen * (1.0 - t * 0.6)))
			_space.put(FxSheet.CRACK, at + Vector3(0.0, 0.01, 0.0), across, down, Color(ink.darkened(0.80), 0.95 * seen))
			_space.put(FxSheet.CRACK, at + Vector3(0.0, 0.015, 0.0), across * 0.985, down * 0.985,
				Color(ink.lightened(0.30), maxf(1.0 - t * 2.6, 0.0) + LIGHT))


## A ring of it goes out from his mouth, and again, and again.
func _shout(t: float) -> void:
	var colour: Color = _colour["warcry"]
	var mouth := fx.him + Vector3(0.0, 1.55, 0.0)
	for k in 4:
		var s := (t - k * 0.11) / 0.55
		if s <= 0.0 or s >= 1.0:
			continue
		var wide := 1.0 + 7.5 * (1.0 - (1.0 - s) * (1.0 - s))
		var seen := 1.0 - s
		_space.lying(FxSheet.RING, mouth - Vector3(0.0, 0.9 * s, 0.0), wide, wide, 0.0, Color(colour, 0.95 * seen))
		# And the same, drawn the way a shout is drawn: bows before his mouth.
		for way: float in [-0.42, 0.0, 0.42]:
			var dir := (fx.ahead + _space.up * way).normalized()
			var flat := atan2(-dir.dot(_space.up), dir.dot(_space.right))
			_space.facing(FxSheet.ARC, mouth + dir * (0.7 + 2.9 * s) + _space.toward * 0.6, 0.7 + s, 1.3 + 1.6 * s,
				flat, Color(1.0, 0.70, 0.10, seen))


## The sun is behind him for as long as it lasts.
func _warcry(on: float) -> void:
	var colour: Color = _colour["warcry"]
	fx.tint(Color(1.0, 0.62, 0.12), 0.42 * on)
	var foot := fx.him + Vector3(0.0, 0.05, 0.0)
	for k in 12:
		var a := k * TAU / 12.0 + _spin * 0.5
		var long := 1.75 if k % 2 == 0 else 1.25
		var out := Vector3(cos(a), 0.0, sin(a))
		_space.put(FxSheet.WEDGE, foot + out * long * 0.5 * on, out * long * on, Vector3(-out.z, 0.0, out.x) * 0.55,
			Color(colour, 0.85 * on))
	_space.lying(FxSheet.RING, foot, 1.9, 1.9, 0.0, Color(1.0, 0.86, 0.40, 0.9 * on))
	_space.facing(FxSheet.GLOW, fx.him + Vector3(0.0, 1.0, 0.0), 3.6, 3.6, 0.0, Color(1.0, 0.55, 0.10, 0.45 * on + LIGHT))
	for k in 8:
		var t := fposmod(_spin * 0.8 + _chance(k, 6.0), 1.0)
		var at := _round(_chance(k, 7.0) * TAU + t, 0.75, 0.2 + t * 2.4)
		_space.along(FxSheet.STREAK, at - Vector3(0.0, 0.5, 0.0), at, 0.12, Color(1.0, 0.72, 0.15, on * sin(t * PI)))


## Two streams of green wind him in, and go into him.
func _breath(t: float) -> void:
	var colour: Color = _colour["breath"]
	var gathers := minf(t / 0.95, 1.0)
	for k in 45:
		var late := k / 45.0 * 0.5
		var s := (t - late) / 0.65
		if s <= 0.0 or s >= 1.0:
			continue
		var a := k * TAU / 3.0 + s * 5.2 + k * 0.05 + _spin * 2.0
		var out := lerpf(2.7, 0.15, s * s)
		var at := _round(a, out, lerpf(0.1, 1.5, s))
		var was := _round(a - 0.60, lerpf(2.7, 0.15, maxf(s - 0.07, 0.0) ** 2.0), lerpf(0.1, 1.5, s - 0.07))
		var seen := sin(s * PI)
		_space.along(FxSheet.STREAK, was, at, 0.42, Color(colour.darkened(0.10 if k % 2 == 0 else -0.25), seen))
		if k % 5 == 0:
			_space.facing(FxSheet.LEAF, at, 0.42, 0.42, a * 2.0, Color(0.62, 0.95, 0.45, seen))
	_space.facing(FxSheet.GLOW, fx.him + Vector3(0.0, 1.1, 0.0), 3.4, 3.8, 0.0,
		Color(0.30, 0.78, 0.22, 0.75 * gathers * (1.0 - smoothstep(0.9, 1.5, t))))
	_space.facing(FxSheet.GLOW, fx.him + Vector3(0.0, 1.1, 0.0), 1.5 + 2.4 * gathers, 1.5 + 2.4 * gathers, 0.0,
		Color(0.25, 0.95, 0.30, 0.65 * gathers * (1.0 - smoothstep(1.0, 1.5, t)) + LIGHT))
	if t > 0.85:
		# He has it: it shines out of him, and small plusses of it go up.
		var s := (t - 0.85) / 0.65
		_space.facing(FxSheet.RING, fx.him + Vector3(0.0, 1.1, 0.0) + _space.toward * 0.4, 0.8 + 3.0 * s, 0.8 + 3.0 * s, 0.0,
			Color(0.45, 0.88, 0.32, 0.95 * (1.0 - s)))
		for k in 5:
			var at := _round(k * 2.4, 0.75, 0.9 + s * (1.4 + 0.3 * k))
			var seen := (1.0 - s)
			for turned: float in [0.0, PI * 0.5]:
				_space.facing(FxSheet.DOT, at, 0.30, 0.10, turned, Color(0.30, 0.72, 0.22, seen))


## The air is too slow for him.
func _quickstep(on: float) -> void:
	var colour: Color = _colour["quickstep"]
	fx.tint(Color(0.25, 0.85, 0.80), 0.24 * on)
	var running := 1.0 if fx.world.battle.running else 0.45
	for k in 20:
		var t := fposmod(_spin * (1.6 + _chance(k, 1.0)) + _chance(k, 2.0), 1.0)
		var side := (_chance(k, 3.0) - 0.5) * 5.0
		var over := 0.15 + 2.0 * _chance(k, 4.0)
		var at := fx.him + fx.ahead * lerpf(5.0, -5.5, t) + Vector3(0.0, over, side)
		var long := 1.4 + 1.5 * _chance(k, 5.0)
		var seen := sin(t * PI) * on * running
		_space.along(FxSheet.STREAK, at + fx.ahead * long, at, 0.24, Color(
			Color.WHITE if k % 3 == 0 else colour.darkened(0.15 * (k % 2)), seen))
	# What curls up at his heels.
	for k in 3:
		var t := fposmod(_spin * 2.2 + k / 3.0, 1.0)
		var at := fx.him - fx.ahead * (0.3 + 1.5 * t) + Vector3(0.0, 0.35 + 0.15 * k, 0.0)
		var flat := atan2(-fx.ahead.dot(_space.up), fx.ahead.dot(_space.right))
		_space.facing(FxSheet.SWIRL, at, 1.5 + t * 0.5, 0.9, flat, Color(0.90, 1.0, 0.98, 0.95 * sin(t * PI) * on))
	_space.lying(FxSheet.RING, fx.him + Vector3(0.0, 0.05, 0.0), 1.6, 1.6, 0.0, Color(colour, 0.9 * on))


## It rains money, and everything worth hitting glitters.
func _fortune(on: float) -> void:
	fx.tint(Color(1.0, 0.80, 0.22), 0.30 * on)
	for k in 26:
		var slow := 0.55 + 0.35 * _chance(k, 1.0)
		var fall := _spin * slow + _chance(k, 2.0)
		var t := fposmod(fall, 1.0)
		var turn := floorf(fall)
		# Fixed to the road, so that he runs through it and not it with him.
		var cell := floorf(fx.him.x / 14.0)
		var x := (cell + _chance(k, 3.0 + turn)) * 14.0
		if x < fx.him.x - 4.5:
			x += 14.0
		var at := fx.world.spot(x, (_chance(k, 5.0 + turn) - 0.5) * 6.5, 0.0)
		var over := 7.5 * (1.0 - t / 0.88)
		if over > 0.0:
			var seen := on * minf(t * 6.0, 1.0)
			at.y = over + 0.15
			_space.along(FxSheet.STREAK, at + Vector3(0.0, 1.0, 0.0), at, 0.16, Color(1.0, 0.80, 0.25, 0.75 * seen))
			_space.facing(FxSheet.COIN_0 + int(_spin * 18.0 + k) % 8, at, 0.36, 0.36, 0.0, Color(1.0, 1.0, 1.0, seen))
		else:
			at.y = 0.15
			var s := (t - 0.88) / 0.12
			_space.lying(FxSheet.RING, at, 0.3 + s * 0.8, 0.3 + s * 0.8, 0.0, Color(1.0, 0.85, 0.3, (1.0 - s) * on))
	for one: Monster in fx.world.battle.monsters:
		var tall := FightFx.tall_of(one)
		for k in 3:
			var beat := fx.time * 1.7 + k * 0.37 + one.dice
			var t := fposmod(beat, 1.0)
			var salt := floorf(beat) + k * 5.0
			var at := fx.world.spot(one.at, 0.0, tall * (0.25 + 0.7 * _chance(salt, 1.0))) \
				+ _space.right * (_chance(salt, 2.0) - 0.5) * tall * 0.8 + _space.toward * tall * 0.6
			var size := 0.9 * sin(t * PI) * on
			_space.facing(FxSheet.GLINT, at, size * 1.3, size * 1.3, t * 0.8, Color(1.0, 0.75, 0.1, on))
			_space.facing(FxSheet.SPARKLE, at, size * 1.5, size * 1.5, t * 0.8, Color(1.0, 1.0, 0.9, on))


## The clock goes the wrong way, and he has it back.
func _rewind(t: float) -> void:
	var colour: Color = _colour["rewind"]
	var seen := smoothstep(0.0, 0.14, t) * (1.0 - smoothstep(0.95, 1.3, t))
	var size := 3.3 * (1.0 + 0.25 * exp(-t * 14.0)) * (1.0 + 0.4 * smoothstep(0.95, 1.3, t))
	var heart := fx.him + Vector3(0.0, 2.05, 0.0) - _space.toward * 0.35
	_space.facing(FxSheet.GLOW, heart, size * 1.6, size * 1.6, 0.0, Color(0.35, 0.38, 1.0, 0.6 * seen + LIGHT))
	_space.facing(FxSheet.DISC, heart, size * 0.98, size * 0.98, 0.0, Color(0.20, 0.17, 0.50, 0.55 * seen))
	_space.facing(FxSheet.CLOCK, heart, size, size, 0.0, Color(colour.lightened(0.25), seen))
	# Slowly, then all in a rush, then still.
	var gone := smoothstep(0.1, 0.95, t)
	for hand: Array in [[-TAU * 3.0, 0.40, 0.30, Color.WHITE], [-TAU * 0.25, 0.27, 0.36, Color("#ffe9a8")]]:
		var a := 0.6 + float(hand[0]) * gone
		var long := size * float(hand[1])
		# A ghost or two of where it was: that is what shows which way it turns.
		for k in 3:
			var b := a + k * 0.26 * sin(gone * PI)
			var way := _space.up * cos(b) + _space.right * sin(b)
			var shade: Color = hand[3]
			_space.facing(FxSheet.HAND, heart + way * long * 0.5, float(hand[2]), long, b,
				Color(shade, seen * [1.0, 0.35, 0.15][k]))
	for k in 12:
		var s := fposmod(t * 1.5 + _chance(k, 1.0), 1.0)
		var a := _chance(k, 2.0) * TAU - s * 2.2
		var out := lerpf(2.6, 1.9, s)
		var way := _space.right * cos(a) + _space.up * sin(a)
		var along := _space.right * sin(a) - _space.up * cos(a)
		_space.along(FxSheet.STREAK, heart + way * out - along * 0.7, heart + way * out, 0.14,
			Color(colour, 0.9 * seen * sin(s * PI)))
	if t > 0.92:
		var s := (t - 0.92) / 0.38
		_space.facing(FxSheet.RING, heart + _space.toward * 1.2, 1.0 + 4.2 * s, 1.0 + 4.2 * s, 0.0, Color(_back, 1.0 - s))


## Another level: a pillar of gold, and stars going up it.
func _rising(t: float) -> void:
	var seen := smoothstep(0.0, 0.08, t) * (1.0 - smoothstep(0.65, 1.2, t))
	var foot := fx.him + Vector3(0.0, 0.05, 0.0)
	var wide := 1.4 * (0.7 + 0.5 * exp(-t * 5.0))
	_space.put(FxSheet.BEAM, foot + Vector3(0.0, 2.6, 0.0), Vector3(0.0, 5.4, 0.0), _space.right * wide * 1.7,
		Color(1.0, 0.72, 0.15, 0.85 * seen + LIGHT))
	_space.put(FxSheet.BEAM, foot + Vector3(0.0, 2.6, 0.0), Vector3(0.0, 5.4, 0.0), _space.right * wide * 1.3,
		Color(1.0, 0.86, 0.35, 0.62 * seen))
	for k in 2:
		var s := clampf((t - k * 0.14) / 0.6, 0.0, 1.0)
		_space.lying(FxSheet.SHOCK, foot, 1.0 + 5.0 * s, 1.0 + 5.0 * s, 0.0, Color(1.0, 0.82, 0.28, 0.95 * (1.0 - s)))
	for k in 11:
		var s := (t - 0.03 * k) / 0.85
		if s <= 0.0 or s >= 1.0:
			continue
		var at := _round(k * 2.4 + s * 2.5, 0.95 - 0.35 * s, 0.1 + 3.6 * (1.0 - (1.0 - s) * (1.0 - s)))
		var size := 0.46 * sin(minf(s * 1.6, 1.0) * PI * 0.5) * (1.0 - smoothstep(0.7, 1.0, s))
		_space.facing(FxSheet.STAR5, at, size, size, s * 3.0 + k, Color.WHITE)

## The world's middle moved `by` metres on (GameWorld.rebased): so does all
## that is remembered as a place rather than worked out each frame.
func shift(by: float) -> void:
	var back := Vector3(-by, 0.0, 0.0)
	for i in _crack_at.size():
		_crack_at[i] += back
