class_name HeroView
extends Node3D
## Him on the road: running, swinging, showing off.
##
## This decides WHAT he is doing and how far through it he is; HeroMoves has the
## poses, HeroBody is the man himself, HeroInk the light and dust round him.
##
## BLOWS LAND WHEN THE BATTLE SAYS SO. EventBus.hero_attacked comes at the very
## moment of one, so the frame it arrives in shows the blade where it hits. His
## own swings are known beforehand (Battle.until_blow) and are wound up to meet
## it; a tap is not, so the arc it would have taken is drawn behind the blade.

var world: GameWorld
var body: HeroBody
var ink: HeroInk

enum { NOTHING, WIND, STRIKE, FOLLOW }

## A great blow is seen this long before a small one may cut it off.
const LOCK_TITAN := 0.24
const SAMPLES := 64
const GHOSTS := 3

# --- what his arms are at
var _part: int = NOTHING
var _swing: int = HeroMoves.CHOP
var _turn: int = 0  ## how far along HeroMoves.CHAIN
var _jab: int = 0
## Whether this blow is one of the great ones: Titan Strike, or a path's own.
var _grand: bool = false
## What he is on his path (PathMoves.STYLES), or empty for himself; which of a path's
## blows comes next, and the leap he is in the middle of.
var _style: Dictionary = {}
var _dressed_as: String = ""
var _blow_turn: int = 0
var _leap: String = ""
var _t: float = 0.0
var _for: float = 0.1
var _from := HeroMoves.blank()
var _to := HeroMoves.blank()
var _act := HeroMoves.blank()
## How much of him is at it, 0 to 1.
var _busy: float = 0.0
## Whole turns added to the angles of this swing, so that it starts near where
## the last one left the blade.
var _shift := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
const TURNING: Array[int] = [HeroMoves.WP, HeroMoves.WY, HeroMoves.WT, HeroMoves.SPIN]
## How thick and fast the blows come: grows with each, fades by itself.
var _beat: float = 0.0

# --- running
var _at: float = 0.0
var _speed: float = 0.0
var _phase: float = 0.0
## 0 running, 1 on his guard.
var _set_to: float = 1.0
var _was_running: bool = false
var _clock: float = 0.0

# --- everything else
var _gesture: Array[Array] = []
var _gesture_at: float = 0.0
var _gesture_on: float = 0.0
var _storm: float = 0.0
var _whirl: float = 0.0
var _heat: float = 0.0
var _halo := Color(0, 0, 0, 0)
var _warm: float = 0.0
var _pop: float = 0.0
var _twinkle: float = 0.0
var _spark: float = 0.0

# --- poses made every frame
var _run := HeroMoves.blank()
var _guard := HeroMoves.blank()
var _pose := HeroMoves.blank()
var _last := HeroMoves.blank()
var _between := HeroMoves.blank()
var _between_gesture := HeroMoves.blank()

# --- the trail: a ring of places the blade has been
var _tips := PackedVector3Array()
var _roots := PackedVector3Array()
var _when := PackedFloat32Array()
var _inks := PackedColorArray()
## The same for his other hand, when both strike at once.
var _tips_2 := PackedVector3Array()
var _roots_2 := PackedVector3Array()
var _both := PackedByteArray()
var _bands := PackedByteArray()
var _head: int = 0

# --- after-images
var _ghosts: Array[Skeleton3D] = []
var _ghost_paint: Array[ShaderMaterial] = []
var _ghost_spot := PackedVector3Array()
var _ghost_next: int = 0
var _ghost_wait: float = 0.0
var _ghost_age := PackedFloat32Array()


## The light on him while something lasts, for want of anything stronger.
const HALOES: Dictionary = {
	"quickstep": Color(0.25, 1.0, 0.90, 0.45), "bolt": Color(0.35, 0.80, 1.0, 0.65), "heart": Color(1.0, 0.25, 0.18, 0.65),
	"feast": Color(1.0, 0.14, 0.22, 0.6), "mist": Color(0.50, 0.48, 1.0, 0.6), "beast": Color(1.0, 0.50, 0.12, 0.5),
	"howl": Color(1.0, 0.85, 0.50, 0.45), "rally": Color(0.40, 1.0, 0.40, 0.5), "door": Color(0.95, 0.15, 0.25, 0.6),
	"toll": Color(1.0, 0.80, 0.40, 0.5),
}
## How much further some of them get with a step than others their size.
const STRIDES: Dictionary = {"frankenstein": 1.10, "werewolf_beast": 1.75, "vampire": 1.10}
var _large: float = 1.0


func setup(new_world: GameWorld) -> void:
	world = new_world


func _ready() -> void:
	body = HeroBody.new()
	body.name = "Body"
	add_child(body)
	ink = HeroInk.new()
	ink.name = "Ink"
	add_child(ink)
	_tips.resize(SAMPLES)
	_roots.resize(SAMPLES)
	_when.resize(SAMPLES)
	_inks.resize(SAMPLES)
	_tips_2.resize(SAMPLES)
	_roots_2.resize(SAMPLES)
	_both.resize(SAMPLES)
	_bands.resize(SAMPLES)
	_when.fill(-9.0)
	_make_ghosts()
	for one: Array in _wires():
		(one[0] as Signal).connect(one[1])
	_dress()
	_large = body.large
	if world != null:
		_at = world.battle.at


func _exit_tree() -> void:
	for one: Array in _wires():
		if (one[0] as Signal).is_connected(one[1]):
			(one[0] as Signal).disconnect(one[1])


func _wires() -> Array[Array]:
	return [
		[EventBus.hero_attacked, _on_attacked],
		[EventBus.skill_used, _on_skill_used],
		[EventBus.skill_ended, _on_skill_ended],
		[EventBus.boss_beaten, _on_boss_beaten],
		[EventBus.boss_escaped, _on_boss_escaped],
		[EventBus.level_up, _on_level_up],
		[EventBus.gear_bought, _on_gear_bought],
		[EventBus.stats_changed, _on_clothes],
		[EventBus.cosmetic_equipped, _on_cosmetic],
		[EventBus.world_entered, _on_world_entered],
		[EventBus.save_loaded, _on_save_loaded],
		[EventBus.path_did, _on_path_did],
		[EventBus.path_chosen, _on_path_chosen],
	]


# ------------------------------------------------------------------ the blows

func _on_attacked(kind: String) -> void:
	_beat += 1.0
	if kind == "storm":
		_whirl += 0.9  # each hit kicks the whirl on
		return
	if _part == FOLLOW and _grand and _t < LOCK_TITAN and kind in ["attack", "click", "flurry"]:
		return
	if not _gesture.is_empty() and _gesture != HeroMoves.SLUMP and _gesture_at > 0.34:
		_gesture = []
	match kind:
		"titan":
			_land(_titan(), _swing == _titan() and _part in [WIND, STRIKE], true)
			_slam(Color("#c78bff"))
		"flurry":
			_jab = (_jab + 1) % HeroMoves.JABS.size()
			if _style.is_empty():
				_land(HeroMoves.JAB + _jab, false)
			else:
				_land(_own(_style["jabs"], _jab), false)
			_stab()
		"click":
			_land(_quick(), false)
		"attack":
			if _part in [WIND, STRIKE]:
				_land(_swing, true)
			else:
				_land(_quick(), false)
		_:
			_path_blow(kind)


## A blow that only his path knows.
func _path_blow(kind: String) -> void:
	if not PathMoves.BLOWS.has(kind) or _style.is_empty():
		_land(_quick(), false)
		return
	_blow_turn += 1
	var which := _own(PathMoves.BLOWS[kind], _blow_turn)
	var great := kind in ["slam", "quake", "pounce", "reap", "bats"]
	_land(which, _swing == which and _part in [WIND, STRIKE], great)
	match kind:
		"slam", "quake":
			_slam(Color("#7fe0ff"))
		"pounce":
			_slam(Color("#ffb45a"))
		"spear":
			_stab()


## One of a row of PathMoves' swings, by its number among all of them.
func _own(row: Array, turn: int) -> int:
	return HeroMoves.PATHS_FROM + int(row[turn % row.size()])


func _titan() -> int:
	return HeroMoves.TITAN if _style.is_empty() else HeroMoves.PATHS_FROM + int(_style["titan"])


func _bare() -> bool:
	return bool(_style.get("bare", false))


## "r", "l" or "b": the hand or hands of a swing without a weapon.
func _hand() -> String:
	return PathMoves.hand_of(_swing - HeroMoves.PATHS_FROM) if _swing >= HeroMoves.PATHS_FROM else "b"


## The end of what he hits with, `share` of the way along, in his own space.
func _point(pose: PackedFloat32Array, share: float = 1.0) -> Transform3D:
	var held: Transform3D
	if _bare():
		held = HeroBody.hand_at(pose, _hand() == "l")
		if _hand() == "b":
			held.origin = (held.origin + HeroBody.hand_at(pose, true).origin) * 0.5
	else:
		held = HeroBody.weapon_at(pose)
	held.origin += held.basis.y * body.reach * share
	return held


## A quick cut from wherever the blade happens to be, back across him.
func _quick() -> int:
	if _bare():
		_blow_turn += 1
		return _own(_style["quick"], _blow_turn)
	var to_left := wrapf(body.now[HeroMoves.WY] + body.now[HeroMoves.SPIN], -180.0, 180.0)
	if not _style.is_empty():
		return _own(_style["quick"], 0 if to_left < 4.0 else 1)
	return HeroMoves.CUT_LEFT if to_left < 4.0 else HeroMoves.CUT_RIGHT


## The blade is where it hits, now.
func _land(which: int, expected: bool, great: bool = false) -> void:
	_grand = great
	if not expected:
		_aim(which)
		# Nobody saw this one coming: lay the arc it took behind it.
		_key(which, 0, _from)
		_key(which, 1, _to)
		_lay_trail(_from, _to, 9, 0.0)
	_key(which, 1, _act)
	_busy = 1.0
	_begin(FOLLOW, which, _follow_time(which))


func _follow_time(which: int) -> float:
	if _grand:
		return 0.42 if _swing == _titan() else 0.34
	if which >= HeroMoves.JAB and which < HeroMoves.PATHS_FROM:
		return 0.06
	if which >= HeroMoves.PATHS_FROM and which - HeroMoves.PATHS_FROM in _style.get("jabs", []):
		return 0.07
	return clampf(Hero.attack_seconds() * 0.30, 0.05, 0.17 if which < HeroMoves.CUT_LEFT else 0.13)


## Find the whole turns that start `which` from near where the blade is.
func _aim(which: int) -> void:
	var wound := HeroMoves.swing(which, 0)
	for i in TURNING.size():
		var here := body.now[TURNING[i]]
		_shift[i] = 360.0 * roundf((here - wound[TURNING[i]]) / 360.0)
	_swing = which


func _key(which: int, part: int, into: PackedFloat32Array) -> void:
	var key := HeroMoves.swing(which, part)
	for i in HeroMoves.COUNT:
		into[i] = key[i]
	for i in TURNING.size():
		into[TURNING[i]] += _shift[i]


func _begin(part: int, which: int, seconds: float) -> void:
	# A packed array passed to a function can be written to, so _from is filled
	# rather than swapped.
	for i in HeroMoves.COUNT:
		_from[i] = _act[i]
	_part = part
	_swing = which
	_t = 0.0
	_for = maxf(seconds, 0.001)
	_key(which, part - WIND, _to)


## Between blows: wind up for the next in time to meet it.
func _swing_on(delta: float) -> void:
	var until := world.battle.until_blow()
	var every := Hero.attack_seconds()
	var titan := Hero.titan_hits > 0
	var strike := 0.11 if titan else clampf(every * 0.22, 0.03, 0.10)
	var wind := 0.30 if titan else clampf(every * 0.48, 0.02, 0.26)
	_t += delta
	match _part:
		NOTHING, FOLLOW:
			if _part == FOLLOW and _t < _for:
				pass
			elif until < wind + strike:
				_grand = titan
				var next := _titan() if titan else _next_swing(every)
				if _busy <= 0.01:
					for i in HeroMoves.COUNT:
						_act[i] = body.now[i]
				_aim(next)
				if until > strike + 0.02:
					_begin(WIND, next, until - strike)
				else:
					_begin(STRIKE, next, until)
				_busy = 1.0
			elif _part == FOLLOW:
				_part = NOTHING
				_unwind()
		WIND:
			if titan and _swing != _titan():
				_grand = true
				_aim(_titan())
				_begin(WIND, _titan(), maxf(until - strike, 0.04))
			elif until <= strike:
				_begin(STRIKE, _swing, until)
			elif until > 0.9:
				_part = NOTHING  # whoever it was for is gone
				_unwind()
		STRIKE:
			if _t > _for + 0.15:
				_begin(FOLLOW, _swing, _follow_time(_swing))
	if _part == NOTHING:
		_busy = maxf(_busy - delta / 0.20, 0.0)
		return
	var share := clampf(_t / _for, 0.0, 1.0)
	match _part:
		WIND:
			share = 1.0 - (1.0 - share) * (1.0 - share) if _grand \
				else smoothstep(0.0, 1.0, share)
		STRIKE:
			share = share * share
		FOLLOW:
			if _grand:
				share = minf(share * 3.0, 1.0)
			else:
				share = 1.0 - pow(1.0 - share, 2.2)
	HeroMoves.mix(_from, _to, share, _act)


func _next_swing(every: float) -> int:
	if every < 0.24:
		return _quick()  # no room for the grand ones: back and forth
	if not _style.is_empty():
		_turn += 1
		if body.form == "frankenstein" and world.battle.arts.to_slam() >= 1.0:
			return HeroMoves.PATHS_FROM + PathMoves.HAMMER
		return _own(_style["chain"], _turn)
	_turn = (_turn + 1) % HeroMoves.CHAIN.size()
	return HeroMoves.CHAIN[_turn]


## Take the whole turns out of a finished swing, or he would spin back.
func _unwind() -> void:
	for i in TURNING:
		_act[i] -= 360.0 * roundf((_act[i] - _guard[i]) / 360.0)


# ----------------------------------------------------------------- every frame

func _process(delta: float) -> void:
	if world == null:
		return
	_clock += delta
	var battle := world.battle
	var moved := battle.at - _at
	_at = battle.at
	if absf(moved) > 6.0:
		moved = 0.0
		_when.fill(-9.0)
	var pace := moved / maxf(delta, 0.001)
	_speed = lerpf(_speed, pace, 1.0 - exp(-14.0 * delta))
	position = world.spot(_at)
	rotation.y = Road.heading(_at)
	_beat *= exp(-4.0 * delta)
	var flurry := smoothstep(1.6, 3.4, _beat)

	# Legs: round by the road he has covered, so a foot that is down stays put.
	var running := battle.running and battle.winded <= 0.0
	var steps := floorf(_phase * 2.0)
	if running:
		_phase += moved / (HeroMoves.stride(_speed) * body.large * float(STRIDES.get(body.form, 1.0)))
		if _set_to < 0.5 and floorf(_phase * 2.0) != steps:
			_footfall()
	elif _was_running and _speed > 4.0:
		_skid()
	_was_running = running
	_set_to = move_toward(_set_to, 0.0 if running else 1.0, delta / 0.11)
	HeroMoves.run(fposmod(_phase, 1.0), maxf(_speed, 4.0), _run)
	if _style.is_empty():
		HeroMoves.guard(_clock, _guard)
	else:
		PathMoves.run(body.form, fposmod(_phase, 1.0), maxf(_speed, 4.0), _clock, _run)
		PathMoves.guard(body.form, _clock, _guard)
	HeroMoves.mix(_run, _guard, smoothstep(0.0, 1.0, _set_to), _pose)

	_swing_on(delta)
	_put_on(_act, smoothstep(0.0, 1.0, _busy))
	_leap_on()
	_storm_on(delta)
	_gesture_on_him(delta)

	# His body is heavier than his arms: it lags, the more the faster he hits.
	var heavy := 1.0 - exp(-delta * lerpf(48.0, 20.0, flurry))
	for i in [HeroMoves.HX, HeroMoves.HY, HeroMoves.HZ, HeroMoves.HYAW, HeroMoves.YAW,
			HeroMoves.LEAN, HeroMoves.ROLL, HeroMoves.NOD, HeroMoves.LOOK]:
		_pose[i] = lerpf(_last[i], _pose[i], heavy)
	if Hero.heavy_hits > 0:
		_pose[HeroMoves.FISTS] *= 1.45
		_pose[HeroMoves.GROW] *= 1.28
	_pop = maxf(_pop - delta * 3.0, 0.0)
	_large = lerpf(_large, body.large, 1.0 - exp(-10.0 * delta))
	scale = Vector3.ONE * _large * (1.0 + 0.10 * sin(_pop * PI))

	var ahead := global_basis.x.normalized()
	var wind := -ahead * (_speed * 0.8 + 0.7) + Vector3(0.0, 0.0, 0.5 * sin(_clock * 0.7))
	body.stand(_pose, delta, wind)

	ink.begin(delta)
	if _busy > 0.0 or _storm > 0.0 or (_gesture_on > 0.0 and not _bare()):
		_lay_trail(_last, _pose, 0, delta)
	for i in HeroMoves.COUNT:
		_last[i] = _pose[i]
	_draw_trail()
	_draw_looks(delta)
	ink.finish()
	_ghost_on(delta)


## `pose` over what he was doing, as far as `share`. Running, he keeps his legs.
func _put_on(pose: PackedFloat32Array, share: float) -> void:
	if share <= 0.0:
		return
	var legs := share * smoothstep(0.0, 1.0, _set_to)
	for i in HeroMoves.COUNT:
		var much := share
		if i <= HeroMoves.HYAW or (i >= HeroMoves.RFX and i <= HeroMoves.LFP):
			much = legs
		elif i == HeroMoves.SPIN:
			much = 1.0 if share > 0.5 else 0.0
		_pose[i] += (pose[i] - _pose[i]) * much


# ----------------------------------------------------------------- the trail

## Where the blade went from one pose to another, in `steps`, or as many as the
## way is long.
func _lay_trail(a: PackedFloat32Array, b: PackedFloat32Array, steps: int, delta: float) -> void:
	var bare := _bare()
	var turn := absf(b[HeroMoves.SPIN] - a[HeroMoves.SPIN])
	if bare:
		var most := 0.0
		for left: bool in [false, true]:
			var from := HeroBody.hand_at(a, left)
			var to := HeroBody.hand_at(b, left)
			most = maxf(most, (to.origin + to.basis.y * body.reach).distance_to(from.origin + from.basis.y * body.reach))
		turn += rad_to_deg(most)
	else:
		turn += absf(b[HeroMoves.WP] - a[HeroMoves.WP]) + absf(b[HeroMoves.WY] - a[HeroMoves.WY])
	if turn > 700.0:
		return
	var many := steps if steps > 0 else clampi(ceili(turn / 13.0), 1, 12)
	var quick := 1.0
	if steps == 0:
		quick = smoothstep(280.0, 900.0, turn / maxf(delta, 0.001))
		var jab := a[HeroMoves.RX] != b[HeroMoves.RX] and _swing >= HeroMoves.JAB and _swing < HeroMoves.PATHS_FROM
		if quick <= 0.0 or jab:
			return
	var colour := body.trail_colour
	var inner := 0.26
	var strong := 1.0
	if _storm > 0.5:
		inner = 0.30
		strong = 0.95
	elif Hero.heavy_hits > 0:
		colour = Color("#ff6a1e")
		inner = 0.22
	elif _swing in [HeroMoves.CUT_LEFT, HeroMoves.CUT_RIGHT]:
		colour = colour.lerp(Color.WHITE, 0.35)
		inner = 0.48
	elif _grand:
		inner = 0.15
	if bare:
		inner = 0.10
	elif not _style.is_empty():
		inner = maxf(inner, 0.62 if body.form == "reaper" else 0.50)
	var hand := "b" if _storm > 0.5 else _hand()
	var bands := int(_style.get("bands", 1)) if bare else 1
	var place := global_transform
	for k in many:
		var share := float(k + 1) / many
		HeroMoves.mix(a, b, share, _between)
		var held := place * (HeroBody.hand_at(_between, hand == "l") if bare else HeroBody.weapon_at(_between))
		var up := held.basis.y * _between[HeroMoves.GROW]
		_head = (_head + 1) % SAMPLES
		_tips[_head] = held.origin + up * body.reach
		_roots[_head] = held.origin + up * body.reach * inner
		_when[_head] = _clock - delta * (1.0 - share)
		_inks[_head] = Color(colour, strong * quick)
		_bands[_head] = bands
		_both[_head] = 1 if bare and hand == "b" else 0
		if _both[_head] == 1:
			var other := place * HeroBody.hand_at(_between, true)
			_tips_2[_head] = other.origin + other.basis.y * body.reach
			_roots_2[_head] = other.origin + other.basis.y * body.reach * inner


func _draw_trail() -> void:
	var life := 0.17
	if _storm > 0.5:
		life = 0.26
	elif _grand:
		life = 0.24
	for k in SAMPLES - 1:
		var i := (_head - k + SAMPLES) % SAMPLES
		var j := (i - 1 + SAMPLES) % SAMPLES
		var young := 1.0 - (_clock - _when[i]) / life
		var old := 1.0 - (_clock - _when[j]) / life
		if young <= 0.0 or old <= 0.0:
			break
		if _when[i] - _when[j] > 0.05 or _tips[i].distance_squared_to(_tips[j]) > 2.2:
			continue
		_strip(_roots[i], _tips[i], _roots[j], _tips[j], _inks[i], _inks[j], young, old, _bands[i])
		if _both[i] == 1 and _both[j] == 1:
			_strip(_roots_2[i], _tips_2[i], _roots_2[j], _tips_2[j], _inks[i], _inks[j], young, old, _bands[i])


## One piece of a trail. A blade's thins towards its edge as it fades, white where the
## blade is; what claws leave is as many lines as there are claws.
func _strip(root_i: Vector3, tip_i: Vector3, root_j: Vector3, tip_j: Vector3, at_i: Color, at_j: Color,
		young: float, old: float, bands: int) -> void:
	var full_i := Color(at_i, at_i.a * sqrt(young))
	var full_j := Color(at_j, at_j.a * sqrt(old))
	if bands > 1:
		var wide := 0.62 / bands
		for k in bands:
			var low := (k + 0.5) / bands
			var light_i := Color(at_i.lerp(Color.WHITE, 0.75 * young), full_i.a)
			var light_j := Color(at_j.lerp(Color.WHITE, 0.75 * old), full_j.a)
			ink.quad(root_i.lerp(tip_i, low - wide * 0.5 * young), root_i.lerp(tip_i, low + wide * 0.5 * young),
				root_j.lerp(tip_j, low + wide * 0.5 * old), root_j.lerp(tip_j, low - wide * 0.5 * old),
				full_i, light_i, light_j, full_j)
		return
	var a := root_i.lerp(tip_i, 0.75 * (1.0 - young))
	var b := root_j.lerp(tip_j, 0.75 * (1.0 - old))
	var mid_a := a.lerp(tip_i, 0.60)
	var mid_b := b.lerp(tip_j, 0.60)
	ink.quad(a, mid_a, mid_b, b, Color(at_i, 0.0), full_i, full_j, Color(at_j, 0.0))
	ink.quad(mid_a, tip_i, tip_j, mid_b, full_i,
		Color(at_i.lerp(Color.WHITE, 0.85), full_i.a), Color(at_j.lerp(Color.WHITE, 0.85), full_j.a), full_j)


## A jab leaves streaks straight ahead, not an arc.
func _stab() -> void:
	var held := global_transform * _point(_act, 0.0)
	for k in 2:
		var side := Vector3(0.0, randf_range(-0.16, 0.16), randf_range(-0.16, 0.16))
		ink.glint(held * Vector3(0.0, body.reach, 0.0) + side, held.basis.y * 2.0, 0.22, 0.16,
			body.trail_colour.lerp(Color.WHITE, 0.4))
	_stabs[_jab] = _clock
	_stab_at[_jab] = held


var _stabs := PackedFloat32Array([-9.0, -9.0, -9.0, -9.0, -9.0])
var _stab_at: Array[Transform3D] = [
	Transform3D.IDENTITY, Transform3D.IDENTITY, Transform3D.IDENTITY, Transform3D.IDENTITY,
	Transform3D.IDENTITY]


# ------------------------------------------------------------------- his feet

const DUST := Color(0.93, 0.89, 0.80, 0.50)


func _footfall() -> void:
	if body.form == "reaper":
		return  # His do not touch it.
	var side := 0.10 if int(floorf(_phase * 2.0)) % 2 == 0 else -0.10
	var back := -global_basis.x.normalized()
	ink.puff(global_transform * Vector3(0.18, 0.02, side), back * 1.2 + Vector3.UP * 0.5,
		(0.10 + 0.006 * _speed) * _large * _large, 0.34, DUST)


func _skid() -> void:
	var ahead := global_basis.x.normalized()
	for k in 3:
		ink.puff(global_transform * Vector3(0.45 + 0.1 * k, 0.02, -0.2 + 0.2 * k),
			ahead * (1.2 + 0.5 * k) + Vector3.UP * 0.5, 0.17, 0.42, DUST)


func _slam(hot: Color) -> void:
	var at := (global_transform * _point(_act, 1.3)).origin
	at.y = global_position.y + 0.06
	ink.wave(at, 2.5, 0.42, Color(hot, 0.95))
	ink.wave(at, 1.5, 0.30, Color(1.0, 1.0, 1.0, 0.95))
	for k in 9:
		var way := Vector3.RIGHT.rotated(Vector3.UP, k * TAU / 9.0 + randf() * 0.4)
		ink.puff(at + way * 0.4, way * 4.5 + Vector3.UP * 1.0, 0.26, 0.5, DUST)
		ink.glint(at + way * 0.3, way * 3.0 + Vector3.UP * 3.0, 0.24, 0.45, hot.lerp(Color.WHITE, randf() * 0.6))


# -------------------------------------------------------------------- skills

func _on_skill_used(id: String) -> void:
	var middle := global_transform * Vector3(0.0, 1.0, 0.0)
	match id:
		"warcry":
			_play(HeroMoves.SHOUT)
		"breath":
			_play(HeroMoves.BREATHE)
		"rewind":
			_play(HeroMoves.FLICK)
		"heavy":
			_burst(middle, Color("#ff7a2e"), 7)
		"titan":
			_burst(middle + Vector3.UP * 0.6, Color("#c78bff"), 8)
		"quickstep":
			_burst(middle, Color("#5ff0e0"), 7)
			_skid()
		"fortune":
			_burst(middle + Vector3.UP * 0.5, Color("#ffd84a"), 12)
		_:
			if PathMoves.gesture_of(id).is_empty() or _style.is_empty():
				return
			_play(PathMoves.gesture_of(id))
			_burst(middle, Color(String(Content.skill(id).get("colour", "#ffffff"))), 10)


func _on_skill_ended(_id: String) -> void:
	pass  # What lasts goes by Hero.active, and fades by itself.


func _on_boss_beaten(_stage: int, _first: bool) -> void:
	_play(HeroMoves.CHEER)
	_burst(global_transform * Vector3(0.0, 1.7, 0.0), Color("#ffe27a"), 10)


func _on_level_up(_level: int) -> void:
	if _gesture.is_empty():
		_play(HeroMoves.CHEER)
	ink.wave(global_transform * Vector3(0.0, 0.08, 0.0), 1.5, 0.5, Color(1.0, 0.92, 0.45, 0.9))
	_burst(global_transform * Vector3(0.0, 1.2, 0.0), Color("#fff2a0"), 8)


func _on_boss_escaped(_stage: int) -> void:
	_play(HeroMoves.SLUMP)
	_part = NOTHING
	_unwind()


func _on_gear_bought(_slot: String, _item: Dictionary) -> void:
	_dress()
	_pop = 1.0
	_burst(global_transform * Vector3(0.0, 1.1, 0.0), Color("#fff6d0"), 9)


func _on_clothes() -> void:
	_dress()


func _on_cosmetic(_slot: String, _id: String) -> void:
	_dress()


## Whatever he is now, and what that knows how to do.
func _dress() -> void:
	body.dress()
	if body.form == _dressed_as:
		return
	_dressed_as = body.form
	_style = PathMoves.STYLES.get(body.form.trim_suffix("_beast"), {})
	_part = NOTHING
	_busy = 0.0
	_swing = HeroMoves.CHOP if _style.is_empty() else HeroMoves.PATHS_FROM
	_when.fill(-9.0)


func _on_world_entered(_world: int) -> void:
	_at = world.battle.at
	_gesture = []
	_dress()


func _on_save_loaded(_was_backup: bool) -> void:
	_dress()
	_large = body.large


func _on_path_chosen(_id: String) -> void:
	_dress()
	_pop = 1.0
	_play(HeroMoves.CHEER if _style.is_empty() else PathMoves.CALL)
	_burst(global_transform * Vector3(0.0, 1.1, 0.0), body.trail_colour, 16)
	ink.wave(global_transform * Vector3(0.0, 0.08, 0.0), 3.0, 0.6, Color(body.trail_colour, 0.95))


func _on_path_did(what: String, about: Dictionary) -> void:
	match what:
		"beast":
			_dress()
			_pop = 1.0
			var colour := Color("#ffd27a") if about["on"] else Color("#b8a08a")
			_burst(global_transform * Vector3(0.0, 1.0, 0.0), colour, 18 if about["on"] else 8)
			ink.wave(global_transform * Vector3(0.0, 0.08, 0.0), 3.2, 0.5, Color(colour, 0.95))
			for k in 8:
				var way := Vector3(cos(k * TAU / 8.0), 0.0, sin(k * TAU / 8.0))
				ink.puff(global_transform * (way * 0.3 + Vector3(0.0, 0.7, 0.0)), way * 2.4 + Vector3.UP, 0.42, 0.55,
					Color(0.42, 0.38, 0.44, 0.75))
			if about["on"]:
				_play(PathMoves.HOWL)
		"strike":
			if _gesture.is_empty() and _part == NOTHING:
				pass  # They do it by themselves.


## In the middle of a leap (Battle has him on his way there already): a swarm of bats
## has no arms and legs, and a wolf has all four in the air.
func _leap_on() -> void:
	var now := world.battle.arts.dash
	if now != _leap:
		_leap = now
		if now == "pounce":
			_when.fill(-9.0)
	body.shape.visible = _leap != "bats"
	if _leap == "pounce":
		var key := HeroMoves.swing(HeroMoves.PATHS_FROM + PathMoves.LEAP, 0)
		for i in HeroMoves.COUNT:
			_pose[i] = key[i]
			_act[i] = key[i]
		_part = NOTHING
		_busy = 1.0




func _burst(at: Vector3, colour: Color, many: int) -> void:
	for k in many:
		var a := k * TAU / many + randf() * 0.5
		var way := Vector3(cos(a), randf_range(0.2, 1.0), sin(a))
		ink.glint(at + way * 0.3, way * randf_range(1.4, 2.6), randf_range(0.16, 0.28),
			randf_range(0.4, 0.7), colour.lerp(Color.WHITE, randf() * 0.5))


func _play(gesture: Array[Array]) -> void:
	_gesture = gesture
	_gesture_at = 0.0


func _gesture_on_him(delta: float) -> void:
	if _gesture.is_empty():
		_gesture_on = maxf(_gesture_on - delta / 0.10, 0.0)
		if _gesture_on > 0.0:
			_put_on(_between_gesture, smoothstep(0.0, 1.0, _gesture_on))
		return
	_gesture_at += delta
	_gesture_on = minf(_gesture_on + delta / 0.07, 1.0)
	HeroMoves.gesture(_gesture, _gesture_at, _between_gesture)
	_put_on(_between_gesture, smoothstep(0.0, 1.0, _gesture_on))
	if _gesture_at >= HeroMoves.length(_gesture) - 0.10:
		_gesture = []


## Round and round with the blade held out. On the run he keeps his feet under
## him and whirls it over his head instead.
func _storm_on(delta: float) -> void:
	var on := Hero.active.has("storm") and not (_grand and _part == FOLLOW)
	_storm = move_toward(_storm, 1.0 if on else 0.0, delta / 0.14)
	if _storm <= 0.0:
		_whirl = 0.0
		return
	_whirl += delta * 13.0
	var angle := rad_to_deg(_whirl)
	var still := smoothstep(0.0, 1.0, _set_to) if not _bare() else 1.0
	var share := smoothstep(0.0, 1.0, _storm)
	var over := {
		HeroMoves.YAW: 0.0, HeroMoves.LEAN: lerpf(22.0, 4.0, still), HeroMoves.LOOK: 0.0,
		HeroMoves.HYAW: 0.0, HeroMoves.HY: -0.09,
		HeroMoves.RX: lerpf(0.06, 0.12, still), HeroMoves.RY: lerpf(0.50, -0.02, still),
		HeroMoves.RZ: lerpf(0.20, 0.64, still),
		HeroMoves.LX: -0.06, HeroMoves.LY: -0.06, HeroMoves.LZ: -0.60,
		HeroMoves.WP: lerpf(8.0, 3.0, still), HeroMoves.WT: 90.0,
		HeroMoves.GROW: 1.15,
	}
	for i: int in over:
		_pose[i] = lerpf(_pose[i], over[i], share)
	if still > 0.5:
		_pose[HeroMoves.SPIN] = angle
		_pose[HeroMoves.WY] = -90.0
		if _set_to < 0.5:
			return
		_pose[HeroMoves.RFX] = 0.12
		_pose[HeroMoves.LFX] = -0.10
		_pose[HeroMoves.RFP] = 24.0
		_pose[HeroMoves.LFP] = 24.0
	else:
		_pose[HeroMoves.SPIN] = 0.0
		_pose[HeroMoves.WY] = angle


## All that a skill puts round him while it lasts.
func _draw_looks(delta: float) -> void:
	var feet := global_position
	var middle := feet + Vector3.UP * 0.95
	_spark -= delta
	var tick := _spark <= 0.0
	if tick:
		_spark = 0.045

	var wanted := Color(0, 0, 0, 0)
	if Hero.active.has("warcry"):
		wanted = Color(1.0, 0.42, 0.08, 0.75)
		_flames(feet, _warm)
		if tick:
			ink.glint(feet + Vector3(randf_range(-0.5, 0.5), randf_range(0.2, 1.6), randf_range(-0.5, 0.5)),
				Vector3(0.0, 2.4, 0.0), 0.11, 0.5, Color("#ffc24a"))
	_warm = move_toward(_warm, 1.0 if Hero.active.has("warcry") else 0.0, delta * 3.0)
	if Hero.active.has("fortune"):
		wanted = wanted.lerp(Color(1.0, 0.80, 0.20, 0.55 + 0.25 * sin(_clock * 5.0)), 0.6 if wanted.a > 0.0 else 1.0)
		if tick:
			var a := randf() * TAU
			ink.glint(feet + Vector3(cos(a) * 0.55, randf_range(0.1, 1.9), sin(a) * 0.55),
				Vector3(0.0, 1.5, 0.0), randf_range(0.12, 0.24), 0.6, Color("#ffe27a"))
	if wanted.a <= 0.0:
		for id: String in HALOES:
			if Hero.active.has(id):
				wanted = HALOES[id]
				break
	if Hero.soul_hits > 0:
		wanted = Color(0.40, 0.90, 1.0, 0.6)
	if Hero.titan_hits > 0:
		wanted = Color(0.75, 0.45, 1.0, 0.8)
		var held := global_transform * body.bones[HeroBody.R_HAND if _bare() else HeroBody.WEAPON]
		ink.glow(held * Vector3(0.0, body.reach * 0.6 if not _bare() else 0.0, 0.0), 0.55 + 0.08 * sin(_clock * 20.0), Color(0.78, 0.52, 1.0, 0.55))
		if tick:
			ink.glint(held * Vector3(0.0, body.reach * randf() if not _bare() else 0.0, 0.0), Vector3(0.0, 0.8, 0.0), 0.18, 0.4, Color("#e2c4ff"))
	_halo = _halo.lerp(wanted, 1.0 - exp(-8.0 * delta))
	body.halo(_halo)

	_heat = move_toward(_heat, 1.0 if Hero.heavy_hits > 0 else 0.0, delta * 6.0)
	body.heat(_heat)
	if _heat > 0.0:
		for bone: int in [HeroBody.R_HAND, HeroBody.L_HAND]:
			var hand := global_transform * body.bones[bone].origin
			ink.glow(hand, 0.34 * _heat, Color(1.0, 0.45, 0.10, 0.60))
			if tick:
				ink.glint(hand, Vector3(randf_range(-0.5, 0.5), 1.8, randf_range(-0.5, 0.5)), 0.12, 0.35, Color("#ffb04a"))

	if _storm > 0.0:
		_whirlwind(feet, smoothstep(0.0, 1.0, _storm))

	# What the gestures breathe, shout and flick.
	if _gesture == HeroMoves.SHOUT and _gesture_at > 0.26 and _gesture_at - delta <= 0.26:
		ink.wave(feet + Vector3.UP * 0.08, 3.2, 0.55, Color(1.0, 0.62, 0.18, 0.95))
		ink.wave(feet + Vector3.UP * 1.5, 1.9, 0.40, Color(1.0, 0.90, 0.55, 0.9))
		_burst(middle, Color("#ff9a3c"), 14)
	elif _gesture == HeroMoves.BREATHE and _gesture_at > 0.12:
		var drawn := clampf((_gesture_at - 0.12) / 0.46, 0.0, 1.0)
		if drawn < 1.0:
			for k in 9:
				var t := fposmod(drawn * 2.2 + k / 9.0, 1.0)
				var a := k * 2.4 + t * 2.0
				var from := middle + Vector3(cos(a), 0.25 * sin(k * 1.7), sin(a)) * lerpf(1.5, 0.15, t)
				var to := middle + Vector3(cos(a + 0.35), 0.25 * sin(k * 1.7), sin(a + 0.35)) * lerpf(1.15, 0.05, t)
				ink.streak(from, to, 0.20, Color(0.72, 1.0, 0.62, sin(t * PI)), Color(0.45, 1.0, 0.45, 0.1))
		elif _gesture_at - delta <= 0.58:
			ink.wave(feet + Vector3.UP * 0.08, 1.8, 0.5, Color(0.55, 1.0, 0.50, 0.9))
			_burst(middle, Color("#9cf77a"), 10)
	elif _gesture == HeroMoves.FLICK:
		# Over his head: from here his hand is behind him.
		_clock_face(global_transform * body.bones[HeroBody.HEAD].origin + Vector3.UP * 0.72, _gesture_at)

	# The streaks of a flurry.
	for k in _stabs.size():
		var age := (_clock - _stabs[k]) / 0.13
		if age < 1.0:
			var held := _stab_at[k]
			var colour := body.trail_colour
			var from := held * Vector3(0.0, 0.10 + 0.5 * age, 0.0)
			ink.streak(from, held * Vector3(0.0, body.reach * 1.25, 0.0), 0.30 * (1.0 - age),
				Color(colour.lerp(Color.WHITE, 0.55), 0.9 * (1.0 - age)), Color(colour, 0.0))

	# His ring catches the light now and then.
	_twinkle += delta
	if body.ring_colour.a > 0.0 and _twinkle > 1.6:
		_twinkle = 0.0
		ink.glint(global_transform * body.bones[HeroBody.L_HAND].origin, Vector3.ZERO, 0.22, 0.45, body.ring_colour)


## Tongues of fire standing round him, two deep.
func _flames(feet: Vector3, much: float) -> void:
	if much <= 0.0:
		return
	for k in 14:
		var a := k * TAU / 14.0 + _clock * 0.7
		var lick := 0.5 + 0.5 * sin(_clock * (8.0 + k % 3 * 2.5) + k * 2.4)
		lick = lerpf(0.10, 1.0, lick * lick)
		var way := Vector3(cos(a), 0.0, sin(a))
		var side := Vector3(-sin(a), 0.0, cos(a))
		var at := feet + way * 0.50 + Vector3.UP * 0.04
		var tip := at + way * 0.16 + side * 0.10 * sin(_clock * 7.0 + k) + Vector3.UP * (0.55 + 1.30 * lick) * much
		var red := Color(1.0, 0.36, 0.04, 0.80 * much)
		ink.triangle(at - side * 0.21, at + side * 0.21, tip, red, red, Color(1.0, 0.50, 0.08, 0.20))
		if k % 2 == 0:
			var gold := Color(1.0, 0.86, 0.25, 0.90 * much)
			ink.triangle(at - side * 0.11, at + side * 0.11, at.lerp(tip, 0.62), gold, gold, Color(1.0, 0.75, 0.2, 0.1))


## Bands of cut air going round him, each with a blade at its head.
func _whirlwind(feet: Vector3, much: float) -> void:
	var cold := Color("#8fe6ff")
	for band in 3:
		var high := 0.25 + band * 0.62
		var wide := (0.95 + 0.22 * band) * (0.6 + 0.4 * much)
		var from := _whirl * (1.15 - 0.08 * band) + band * 1.9
		var last := Vector3.ZERO
		const PIECES := 10
		for k in PIECES + 1:
			var a := -(from - k * 0.29)
			var tilt := 0.10 * sin(a * 1.0 + band)
			var here := feet + Vector3(cos(a) * wide, high + tilt, sin(a) * wide)
			if k > 0:
				var strong := (1.0 - float(k - 1) / PIECES) * 0.85 * much
				var weak := (1.0 - float(k) / PIECES) * 0.85 * much
				var tall := 0.24 * (1.0 - float(k) / PIECES) + 0.02
				ink.quad(last, last + Vector3.UP * tall, here + Vector3.UP * tall, here,
					Color(cold, 0.0), Color(cold.lerp(Color.WHITE, 0.4), strong),
					Color(cold.lerp(Color.WHITE, 0.4), weak), Color(cold, 0.0))
			else:
				var ahead := Vector3(sin(a), 0.0, -cos(a))
				var out := Vector3(cos(a), 0.0, sin(a))
				var tip := here + ahead * 0.46
				var steel := Color(0.93, 0.98, 1.0, 0.95 * much)
				ink.triangle(here + out * 0.12, tip, here - out * 0.02, steel, steel, steel)
				ink.triangle(here - out * 0.12, tip, here - out * 0.02, Color(cold, 0.95 * much),
					Color(cold, 0.95 * much), Color(cold, 0.95 * much))
			last = here


## Two hands going backwards.
func _clock_face(at: Vector3, since: float) -> void:
	var much := sin(clampf(since / 0.52, 0.0, 1.0) * PI)
	var blue := Color(0.62, 0.68, 1.0, 0.9 * much)
	ink.glow(at, 0.42 * much, Color(0.55, 0.62, 1.0, 0.55 * much))
	for k in 12:
		var a := k * TAU / 12.0
		ink.disc(at + (ink._right * cos(a) + ink._up * sin(a)) * 0.36 * much, 0.036, blue, 5)
	var turn := since * 26.0
	for pair: Array in [[turn, 0.30], [turn * 0.4 + 1.0, 0.20]]:
		var way := ink._right * cos(pair[0]) + ink._up * sin(pair[0])
		ink.streak(at, at + way * float(pair[1]) * much, 0.09, Color(1.0, 1.0, 1.0, much), blue)


# --------------------------------------------------------------- after-images

func _make_ghosts() -> void:
	for k in GHOSTS:
		var bones := Skeleton3D.new()
		bones.top_level = true
		bones.visible = false
		for i in HeroBody.BONES:
			bones.add_bone("b%d" % i)
		add_child(bones)
		var shape := MeshInstance3D.new()
		shape.skin = body.shape.skin
		shape.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shape.custom_aabb = body.shape.custom_aabb
		var pale := ShaderMaterial.new()
		pale.shader = load("res://resources/shaders/hero_ghost.gdshader") as Shader
		shape.material_override = pale
		bones.add_child(shape)
		shape.skeleton = shape.get_path_to(bones)
		_ghosts.append(bones)
		_ghost_paint.append(pale)
	_ghost_spot.resize(GHOSTS)
	_ghost_age.resize(GHOSTS)
	_ghost_age.fill(9.0)
	# One is drawn at once, as good as unseen: the first ever costs 60 ms, and
	# that is better spent while the game opens than in the middle of a fight.
	(_ghosts[0].get_child(0) as MeshInstance3D).mesh = body.shape.mesh
	_ghost_age[0] = 0.19


func _ghost_on(delta: float) -> void:
	var on := Hero.active.has("quickstep") or Hero.active.has("mist") or _leap == "pounce"
	if on:
		var ink_of := Color(0.35, 1.0, 0.92) if Hero.active.has("quickstep") else Color(0.55, 0.50, 1.0) \
			if Hero.active.has("mist") else Color(1.0, 0.72, 0.35)
		for paint: ShaderMaterial in _ghost_paint:
			paint.set_shader_parameter("colour", ink_of)
	_ghost_wait -= delta
	if on and _ghost_wait <= 0.0:
		_ghost_wait = 0.055
		var k := _ghost_next
		_ghost_next = (k + 1) % GHOSTS
		var ghost := _ghosts[k]
		(ghost.get_child(0) as MeshInstance3D).mesh = body.shape.mesh
		ghost.global_transform = global_transform
		for i in HeroBody.BONES:
			ghost.set_bone_pose(i, body.bones[i])
		_ghost_age[k] = 0.0
	for k in GHOSTS:
		if _ghost_age[k] > 0.2:
			_ghosts[k].visible = false
			continue
		_ghost_age[k] += delta
		_ghosts[k].visible = true
		# Standing still they would be inside him, so they drift back.
		_ghosts[k].global_position -= global_basis.x.normalized() * delta * 6.5 * _set_to
		_ghost_paint[k].set_shader_parameter("left", clampf(1.0 - _ghost_age[k] / 0.2, 0.0, 1.0))

## The world's middle moved `by` metres on (GameWorld.rebased): so does all
## that is remembered as a place rather than worked out each frame.
func shift(by: float) -> void:
	var back := Vector3(-by, 0.0, 0.0)
	for i in _tips.size():
		_tips[i] += back
	for i in _roots.size():
		_roots[i] += back
	for i in SAMPLES:
		_tips_2[i] += back
		_roots_2[i] += back
	for i in _ghost_spot.size():
		_ghost_spot[i] += back
	ink.shift(by)
