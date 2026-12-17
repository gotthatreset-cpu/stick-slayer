class_name MonsterBody
extends Node3D
## One monster standing on the road, moved by hand: it idles, flinches, hits out.
## MonsterView owns these and uses them again. It only shows; it decides nothing.

const SHADER: Shader = preload("res://resources/shaders/monster.gdshader")
const GOLD := Color("#ffc93a")
const RAGE := Color("#ff3b1f")
## A boss comes down when he is this near, and takes this long to fall.
const DROP_AT := 9.5
const DROP_TIME := 0.42
const DROP_FROM := 9.0
const POP_TIME := 0.38
const LEAVE_TIME := 0.25
## Ordinary ones are drawn a little larger than the fight counts them, so that
## they read at phone size from up where the camera is.
const COMMON_LOOK := 1.2
## Winding up, the blow itself, and getting back.
const WIND := 0.34
const BLOW := 0.12
const BACK := 0.40

static var _plain: ShaderMaterial

var one: Monster
var model: MonsterModels.Model
var material: ShaderMaterial
## What is left of it on the bar, with the pale part that drains after it.
var ghost: float = 1.0
var last_crit: bool = false
## Seconds since it was sent off without having been beaten; under 0 if it was not.
var leaving: float = -1.0
## It hit the road in this very step.
var landed_now: bool = false

var _lift := Node3D.new()
var _nodes: Array[MeshInstance3D] = []
var _shade := MeshInstance3D.new()
var _crown: MeshInstance3D
var _move: String = ""
var _face: String = ""
var _clock: float = 0.0
var _age: float = 0.0
## Seconds of falling; under 0 while it waits in the sky.
var _drop: float = -1.0
var _landed: bool = true
# Two springs: how far it has been knocked back, and how squashed it is.
var _push: float = 0.0
var _push_v: float = 0.0
var _squash: float = 0.0
var _squash_v: float = 0.0
var _hurt: float = 0.0
var _flash: float = 0.0
var _shown_flash: float = 0.0
var _blink: float = 2.0
var _act: float = -1.0
var _next_act: float = 2.0
var _raging: bool = false


## For crowns and chips, which do nothing special.
static func plain_material() -> ShaderMaterial:
	if _plain == null:
		_plain = ShaderMaterial.new()
		_plain.shader = SHADER
	return _plain


## Made once for a kind, and worn by one monster after another.
func build(new_model: MonsterModels.Model) -> void:
	model = new_model
	_move = String(Content.monster(model.kind).get("move", "hop"))
	material = ShaderMaterial.new()
	material.shader = SHADER
	add_child(_lift)
	for piece: MonsterModels.Piece in model.pieces:
		var node := MeshInstance3D.new()
		node.material_override = material
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.position = piece.offset
		(_lift if piece.parent < 0 else _nodes[piece.parent]).add_child(node)
		_nodes.append(node)
	# One shadow for all the pieces of it, rather than one each.
	_shade.mesh = model.whole
	_shade.material_override = plain_material()
	_shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	_nodes[0].add_child(_shade)


func wear(new_one: Monster, crown: Mesh) -> void:
	one = new_one
	ghost = one.share()
	last_crit = false
	leaving = -1.0
	landed_now = false
	visible = true
	_clock = one.dice * 20.0
	_age = 0.0
	_push = 0.0
	_push_v = 0.0
	_squash = 0.0
	_squash_v = 0.0
	_hurt = 0.0
	_flash = 0.0
	_shown_flash = 0.0
	_act = -1.0
	_raging = false
	_next_act = 1.0 + one.dice * 2.0
	_drop = -1.0 if one.boss else DROP_TIME
	_landed = not one.boss
	_lift.transform = Transform3D.IDENTITY
	material.set_shader_parameter("flash", 0.0)
	material.set_shader_parameter("gone", 0.0)
	material.set_shader_parameter("tint", model.paint)
	material.set_shader_parameter("rim",
		Color(GOLD, 1.5) if one.elite or one.treasure else Color(0.0, 0.0, 0.0, 0.0))
	if one.elite and crown != null:
		if _crown == null:
			_crown = MeshInstance3D.new()
			_crown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_crown.material_override = plain_material()
			_nodes[model.top_piece].add_child(_crown)
		_crown.mesh = crown
		_crown.position = model.top
		_crown.rotation.z = 0.14
		_crown.scale = Vector3.ONE * clampf(model.head / 0.33, 0.75, 1.25)
	if _crown != null:
		_crown.visible = one.elite
	_wear_face("calm")


## How high over the road the bar over its head goes.
func top() -> float:
	return (model.height + (0.16 if one.elite else 0.0)) * looks()


## How much larger than its model it is drawn.
func looks() -> float:
	return one.size * (1.0 if one.boss else COMMON_LOOK)


func hit(crit: bool) -> void:
	last_crit = crit
	if not _landed:
		_drop = DROP_TIME
	var weight := 0.45 if one.boss else 1.0
	_push_v = minf(_push_v + (6.5 if crit else 3.2) * weight, 8.0)
	_squash_v = clampf(_squash_v - (11.0 if crit else 6.0) * weight, -14.0, 14.0)
	_hurt = maxf(_hurt, 0.42 if crit else 0.2)
	# In a storm of blows it flickers, and does not stay white.
	if _flash < 0.3:
		_flash = 1.0 if crit else 0.62


## Moves everything. `turn` is towards the camera, `near` how far off he still is,
## `fighting` whether it is this one's turn.
func step(delta: float, turn: float, near: float, fighting: bool) -> void:
	position = Road.spot(one.at)
	rotation.y = Road.heading(one.at) + turn
	_age += delta
	landed_now = false
	if leaving >= 0.0:
		leaving += delta
		material.set_shader_parameter("gone", minf(leaving / LEAVE_TIME, 1.0))
	var high := 0.0
	if not _landed:
		high = _fall(delta, near)
		if not visible:
			return
	var rage := one.boss and one.share() < 0.3
	if rage and not _raging:
		_act = 0.0  # He says so.
	_raging = rage
	_clock += delta * (1.7 if rage else 1.0)
	_spring(delta)
	_act_out(delta, fighting)

	var blow := _blow()
	var pop := 1.0
	if _age < POP_TIME and not one.boss:
		var s := _age / POP_TIME - 1.0
		pop = maxf(1.0 + s * s * (2.7 * s + 1.7), 0.01)
	var body := _nodes[0]
	_idle(body)
	_lift.position.y += high
	var tall := clampf(1.0 + _squash, 0.55, 1.35)
	var wide := 1.0 / sqrt(tall)
	body.scale *= Vector3(wide, tall, wide)
	body.rotation.z += blow * 0.20 - _push * 0.55
	_lift.position.x = _push - blow * (0.62 if one.boss else 0.42)
	_lift.scale = Vector3.ONE * looks() * pop
	if rage:
		_lift.position.z += sin(_age * 47.0) * 0.018
	for i in range(1, _nodes.size()):
		_move_piece(i, blow)
	_dress(delta)


## Out of the sky, and down with a thud. How high he still is.
func _fall(delta: float, near: float) -> float:
	if _drop < 0.0:
		visible = near < DROP_AT
		if not visible:
			return 0.0
		_drop = 0.0
	visible = true
	_drop += delta
	var s := minf(_drop / DROP_TIME, 1.0)
	if s < 1.0:
		return DROP_FROM * (1.0 - s * s)
	_landed = true
	landed_now = true
	_squash_v = -13.0
	_act = WIND * 0.5
	return 0.0


# ------------------------------------------------------------------- feeling

func _spring(delta: float) -> void:
	var left := minf(delta, 0.1)
	while left > 0.0:
		var d := minf(left, 0.012)
		left -= d
		_push_v += (-_push * 330.0 - _push_v * 24.0) * d
		_push += _push_v * d
		_squash_v += (-_squash * 420.0 - _squash_v * 17.0) * d
		_squash += _squash_v * d


## Every few seconds it has a go at him. For show: nothing here can hurt.
func _act_out(delta: float, fighting: bool) -> void:
	if _act >= 0.0:
		_act += delta
		if _act > WIND + BLOW + BACK:
			_act = -1.0
			_next_act = lerpf(1.6, 3.4, fposmod(_clock * 0.37, 1.0)) * (0.55 if _raging else 1.0)
	elif fighting:
		_next_act -= delta
		if _next_act <= 0.0:
			_act = 0.0


## Under 0 he draws back, 1 is the blow landing.
func _blow() -> float:
	if _act < 0.0:
		return 0.0
	if _act < WIND:
		return -0.45 * sin(_act / WIND * PI * 0.5)
	if _act < WIND + BLOW:
		return lerpf(-0.45, 1.0, (_act - WIND) / BLOW)
	return 1.0 - smoothstep(0.0, 1.0, (_act - WIND - BLOW) / BACK)


func _dress(delta: float) -> void:
	_hurt = maxf(_hurt - delta, 0.0)
	_blink -= delta
	if _blink < -0.13:
		_blink = 1.2 + 3.0 * fposmod(_clock * 0.731, 1.0)
	var roaring := one.boss and _act >= WIND * 0.4 and _act < WIND + BLOW + BACK * 0.6
	_wear_face("roar" if roaring else "hurt" if _hurt > 0.0
		else "blink" if _blink < 0.0 else "calm")
	_flash = maxf(_flash - delta * 7.5, 0.0)
	if _flash != _shown_flash:
		_shown_flash = _flash
		material.set_shader_parameter("flash", _flash)
	if _raging:
		var beat := 0.5 + 0.5 * sin(_age * 7.0)
		material.set_shader_parameter("rim", Color(RAGE, 1.0 + beat * 1.6))
		material.set_shader_parameter("tint", Color(1.0, 0.86 - beat * 0.14, 0.82 - beat * 0.16))


func _wear_face(face: String) -> void:
	if face == _face:
		return
	_face = face
	for i in _nodes.size():
		var faces := model.pieces[i].faces
		var mesh: Mesh = faces.get(face, faces["calm"])
		if _nodes[i].mesh != mesh:
			_nodes[i].mesh = mesh


# -------------------------------------------------------------------- moving

## How it stands about, by `move` in data/monsters.json.
func _idle(body: MeshInstance3D) -> void:
	var t := _clock
	body.position = Vector3.ZERO
	body.rotation = Vector3.ZERO
	body.scale = Vector3.ONE
	_lift.position = Vector3.ZERO
	match _move:
		"hop":
			# Gathers itself, goes up, comes down and gives.
			var beat := fposmod(t / (1.5 if one.boss else 0.95), 1.0)
			if beat < 0.42:
				var s := sin(beat / 0.42 * PI)
				_lift.position.y = s * (0.20 if one.boss else 0.24)
				body.scale = Vector3(1.0 - s * 0.06, 1.0 + s * 0.12, 1.0 - s * 0.06)
			else:
				var down := (beat - 0.42) / 0.58
				var give := sin(down * TAU) * exp(-down * 2.6) * 0.30
				body.scale = Vector3(1.0 + give * 0.6, 1.0 - give, 1.0 + give * 0.6)
			body.rotation.x = sin(t * 2.1) * 0.05
		"float":
			_lift.position.y = sin(t * 2.4) * 0.09 + 0.04
			body.rotation = Vector3(
				sin(t * 1.5) * 0.09, sin(t * 0.9) * 0.10, sin(t * 2.4 + 0.8) * 0.05)
		"sway":
			var breath := sin(t * 4.0) * 0.03
			body.rotation.x = sin(t * 2.0) * 0.12
			body.rotation.z = breath
			body.scale = Vector3(1.0 - breath * 0.5, 1.0 + breath, 1.0 - breath * 0.5)
		"stomp":
			var tread := sin(t * 4.2)
			var sag := maxf(0.0, 1.0 - absf(tread) * 3.0) * 0.035
			body.rotation.x = tread * 0.07
			body.position.y = absf(tread) * 0.035
			body.scale = Vector3(1.0 + sag * 0.6, 1.0 - sag, 1.0 + sag * 0.6)
		"crawl":
			_lift.position.z = sin(t * 1.7) * 0.06
			body.rotation.y = sin(t * 3.4) * 0.10
			body.position.y = absf(sin(t * 6.8)) * 0.025
			body.rotation.z = sin(t * 3.4 + 1.0) * 0.035


func _move_piece(index: int, blow: float) -> void:
	var piece := model.pieces[index]
	var node := _nodes[index]
	var t := _clock * piece.speed + piece.phase * 2.0
	var amp := deg_to_rad(piece.amp)
	var angle := 0.0
	var at := piece.offset
	match piece.move:
		"swing":
			angle = amp * sin(t * PI)
		"flap":
			angle = amp * (sin(t * TAU * 1.1) + 0.2 + _hurt)
		"spin":
			angle = t * TAU * 0.25
		"shake":
			var fit := maxf(0.0, sin(t * 1.9)) + _hurt * 2.0
			angle = amp * sin(t * 46.0) * minf(fit, 1.0)
		"jaw":
			var wide := _face == "hurt" or _face == "roar"
			angle = amp * (1.0 if wide else maxf(0.0, sin(t * PI)) * 0.35)
		"lid":
			# It rattles; a blow makes it gape.
			var gape := pow(maxf(0.0, sin(t * 2.2)), 8.0) + _hurt * 3.0
			angle = amp * (0.2 + gape + 0.25 * sin(t * 40.0) * gape)
		"step":
			# `amp` is metres here, and in the next two.
			at.y += maxf(sin(t * TAU), 0.0) * piece.amp
			at.x += cos(t * TAU) * piece.amp * 0.35
		"bob":
			at.y += sin(t * PI) * piece.amp
			angle = sin(t * PI * 0.7) * 0.15
		"hop":
			at.y += absf(sin(t * PI)) * piece.amp
		"pulse":
			node.scale = Vector3.ONE * (1.0 + sin(t * TAU) * piece.amp + _hurt * 0.3)
	node.position = at
	node.rotation = piece.axis * angle
	if piece.strike != 0.0:
		# Up and back, then down in front of him.
		node.rotation.z += piece.strike * blow * (1.7 if blow < 0.0 else 0.45)
