class_name FxLoot
extends RefCounted
## What they leave behind: coins that burst out, bounce on the road and fly to
## his purse; gems from chests and bosses; experience, as motes that go to him;
## Stardust. Nothing here is worth anything: Hero had it all the moment the
## monster died. `fx` owns it and calls step() and paint().

const FLIGHTS := 110
const MOTES := 48
const GEMS: Array[Color] = [Color("#ff4f6d"), Color("#4fe08a"), Color("#56b4ff")]

enum Kind { COIN, GEM, DUST }

var fx: FightFx
var coins: FxSolids
var gems: FxSolids

## Flat ones on their way to a counter.
var _f_from := PackedVector2Array()
var _f_bend := PackedVector2Array()
var _f_age := PackedFloat32Array()
var _f_life := PackedFloat32Array()
var _f_size := PackedFloat32Array()
var _f_kind := PackedInt32Array()
var _flying: int = 0
## Little rings where one has gone in.
var _pop := PackedFloat32Array([9.0, 9.0, 9.0, 9.0, 9.0, 9.0])
var _pop_kind := PackedInt32Array([0, 0, 0, 0, 0, 0])
var _next_pop: int = 0

var _m_at := PackedVector3Array()
var _m_way := PackedVector3Array()
var _m_age := PackedFloat32Array()
var _motes: int = 0

## Deaths a second, lately: with more of them, each gives fewer coins.
var _deaths: float = 0.0
var _purse := Vector2.ZERO
var _dusts := Vector2.ZERO


func _init(owner: FightFx) -> void:
	fx = owner
	coins = FxSolids.new(FxSolids.coin(), 70, true)
	coins.shrinks = false
	gems = FxSolids.new(FxSolids.gem(), 20, true)
	gems.shrinks = false
	for list: Variant in [_f_from, _f_bend, _f_age, _f_life, _f_size, _f_kind]:
		list.resize(FLIGHTS)
	for list: Variant in [_m_at, _m_way, _m_age]:
		list.resize(MOTES)


func clear() -> void:
	coins.clear()
	gems.clear()
	_flying = 0
	_motes = 0


func count() -> int:
	return coins.count() + gems.count() + _flying + _motes


func spill(monster: Monster, at: Vector3) -> void:
	_deaths += 1.0
	var many := 4
	var stones := 0
	if monster.boss:
		many = 25
		stones = 5
	elif monster.treasure:
		many = 18
		stones = 3
	elif monster.elite:
		many = 9
	if Hero.active.has("fortune"):
		many = roundi(many * 1.5)
	# Five a second is a stream already.
	many = maxi(roundi(many * clampf(4.0 / maxf(_deaths, 1.0), 0.4, 1.0)), 2)
	var fountain := monster.boss or monster.treasure
	for k in many:
		var a := randf() * TAU
		var out := randf_range(0.8, 2.6) * (1.25 if fountain else 1.0)
		var up := randf_range(5.0, 8.6) if fountain else randf_range(3.4, 5.4)
		# They run on with him a little, or he would leave them standing.
		coins.add(at + Vector3(cos(a), 0.0, sin(a)) * 0.2,
			Vector3(cos(a) * out + 1.2, up, sin(a) * out),
			randf_range(0.30, 0.36) * fx.small, randf_range(0.62, 0.95) + k * (0.02 if fountain else 0.03))
	for k in stones:
		var a := randf() * TAU
		gems.add(at, Vector3(cos(a) * 1.8 + 1.0, randf_range(6.0, 8.0), sin(a) * 1.8),
			0.36 * fx.small, randf_range(1.0, 1.3), GEMS[k % 3])


func learn_from(monster: Monster, at: Vector3) -> void:
	var many := 10 if monster.boss else 5 if monster.elite else 2 if _deaths > 3.0 else 3
	for _k in many:
		if _motes >= MOTES:
			return
		_m_at[_motes] = at
		var a := randf() * TAU
		_m_way[_motes] = Vector3(cos(a) * 2.4, randf_range(1.5, 4.0), sin(a) * 2.4)
		_m_age[_motes] = randf_range(-0.12, 0.0)
		_motes += 1


## Stardust does not fall: it hangs in the air a moment, and goes.
func shed_dust(amount: int, at: Vector3) -> void:
	var from := fx.world.camera.unproject_position(at)
	for k in mini(2 + amount, 12):
		_fly(from + Vector2.from_angle(k * 2.4) * (14.0 + 5.0 * k) * fx.unit,
			34.0 * fx.unit, Kind.DUST, -0.35 - 0.06 * k)


func _fly(from: Vector2, size: float, kind: Kind, wait: float = 0.0) -> void:
	if _flying >= FLIGHTS:
		return
	var i := _flying
	_flying += 1
	_f_from[i] = from
	_f_bend[i] = Vector2(randf_range(-70.0, 130.0), randf_range(20.0, 90.0)) * fx.unit
	_f_age[i] = wait
	_f_life[i] = randf_range(0.42, 0.58)
	_f_size[i] = size
	_f_kind[i] = kind


## Where the counter of that name is, or the corner it would be in.
func _counter(group: String, otherwise: Vector2) -> Vector2:
	var box := fx.get_tree().get_first_node_in_group(group) as Control
	if box == null or not box.is_visible_in_tree():
		return otherwise
	return box.get_global_rect().get_center()


func step(delta: float) -> void:
	_deaths = maxf(_deaths - _deaths * delta, 0.0)
	coins.step(delta)
	gems.step(delta)
	if coins.landed > 0:
		AudioManager.play("coin_drop")
	var camera := fx.world.camera
	var metre := fx.metre
	for one: Vector4 in coins.ended:
		_fly(camera.unproject_position(Vector3(one.x, one.y, one.z)), one.w * metre, Kind.COIN)
	for one: Vector4 in gems.ended:
		_fly(camera.unproject_position(Vector3(one.x, one.y, one.z)), one.w * metre, Kind.GEM)


func paint(delta: float, space: FxSpace, batch: FxBatch) -> void:
	_paint_motes(delta, space)
	var safe := Layout.safe(fx.view)
	_purse = _counter("gold_counter", safe.position + Vector2(40.0, 40.0))
	_dusts = _counter("stardust_counter", safe.position + Vector2(40.0, 70.0))
	var i := 0
	while i < _flying:
		_f_age[i] += delta
		var kind := _f_kind[i]
		var t := _f_age[i] / _f_life[i]
		if t >= 1.0:
			_arrive(kind)
			_flying -= 1
			_f_from[i] = _f_from[_flying]
			_f_bend[i] = _f_bend[_flying]
			_f_age[i] = _f_age[_flying]
			_f_life[i] = _f_life[_flying]
			_f_size[i] = _f_size[_flying]
			_f_kind[i] = _f_kind[_flying]
			continue
		var from := _f_from[i]
		var to := _dusts if kind == Kind.DUST else _purse
		var waiting := maxf(-t, 0.0)
		t = maxf(t, 0.0)
		var go := t * t * (1.6 - 0.6 * t)
		var at := from.lerp(to, go) + _f_bend[i] * sin(t * PI) * (1.0 - t * 0.5)
		var size := lerpf(_f_size[i] * 1.12, 20.0 * fx.unit, go)
		match kind:
			Kind.COIN:
				batch.sprite(FxSheet.COIN_0 + int(_f_age[i] * 22.0 + i) % 8, at, size, size, 0.0, Color.WHITE)
			Kind.GEM:
				batch.sprite(FxSheet.GEM_RED + i % 3, at, size, size, t * 5.0, Color.WHITE)
			Kind.DUST:
				at.y -= 26.0 * fx.unit * (1.0 - minf(waiting * 2.0, 1.0))
				var lit := 0.75 + 0.25 * sin(fx.time * 9.0 + i * 2.0)
				batch.sprite(FxSheet.GLOW, at, size * 2.6, size * 2.6, 0.0,
					Color(0.72, 0.45, 1.0, 0.8 * lit + FxBatch.LIGHT))
				batch.sprite(FxSheet.STARDUST, at, size, size, sin(fx.time * 3.0 + i) * 0.3, Color.WHITE)
		i += 1
	for k in _pop.size():
		if _pop[k] < 0.24:
			_pop[k] += delta
			var s := _pop[k] / 0.24
			var gold := _pop_kind[k] != Kind.DUST
			var wide := (18.0 + 30.0 * s) * fx.unit
			batch.sprite(FxSheet.RING, _purse if gold else _dusts, wide, wide, 0.0,
				Color(1.0, 0.9, 0.5, 1.0 - s) if gold else Color(0.85, 0.7, 1.0, 1.0 - s))


func _arrive(kind: int) -> void:
	_pop[_next_pop] = 0.0
	_pop_kind[_next_pop] = kind
	_next_pop = (_next_pop + 1) % _pop.size()
	if kind == Kind.COIN:
		AudioManager.coin()
	elif kind == Kind.GEM:
		AudioManager.play("gem_ping", 1.0, 1.0 + 0.12 * randi_range(0, 2))
	# The counter may want to jump for joy. It need not.
	var box := fx.get_tree().get_first_node_in_group(
		"stardust_counter" if kind == Kind.DUST else "gold_counter")
	if box != null and box.has_method("bump"):
		box.call("bump")


func _paint_motes(delta: float, space: FxSpace) -> void:
	var him := fx.him + Vector3(0.0, 1.0, 0.0)
	var i := 0
	while i < _motes:
		_m_age[i] += delta
		var t := _m_age[i]
		var gap := him - _m_at[i]
		if t > 0.25 and gap.length_squared() < 0.16 or t > 1.6:
			fx.spark(him, FxSheet.GLINT, 0.5, Color(0.6, 0.68, 1.0, 0.9 + FxBatch.LIGHT), 0.16)
			AudioManager.play("xp_blip")
			_motes -= 1
			_m_at[i] = _m_at[_motes]
			_m_way[i] = _m_way[_motes]
			_m_age[i] = _m_age[_motes]
			continue
		# Out first, then drawn to him harder and harder.
		var pull := clampf((t - 0.12) * 2.6, 0.0, 1.0)
		_m_way[i] = _m_way[i].lerp(gap.normalized() * (7.0 + 14.0 * t), minf(delta * 14.0 * pull, 1.0))
		_m_at[i] += _m_way[i] * delta
		var at := _m_at[i]
		space.along(FxSheet.STREAK, at - _m_way[i] * 0.05, at, 0.13, Color(0.45, 0.5, 1.0, 0.75))
		space.facing(FxSheet.GLOW, at, 0.62, 0.62, 0.0, Color(0.42, 0.48, 1.0, 0.8 + FxBatch.LIGHT))
		space.facing(FxSheet.MOTE, at, 0.26, 0.26, t * 4.0 + i, Color.WHITE)
		i += 1

## The world's middle moved `by` metres on (GameWorld.rebased): so does all
## that is remembered as a place rather than worked out each frame.
func shift(by: float) -> void:
	var back := Vector3(-by, 0.0, 0.0)
	for i in _m_at.size():
		_m_at[i] += back
	coins.shift(by)
	gems.shift(by)
