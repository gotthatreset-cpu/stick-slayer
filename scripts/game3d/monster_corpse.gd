class_name MonsterCorpse
extends MeshInstance3D
## What is left of one: it goes over with weight, bounces, and lies on the road until
## he is well past. All of it is one mesh, "dead" in the .glb. Used again and again by
## MonsterView.

const LIES := 9.0
const FADES := 0.9
const GRAVITY := 21.0
## What it turns about as it goes over, by `fall` in data/monster_rigs.json.
const FALLS: Dictionary[String, Vector3] = {
	"back": Vector3(0.0, 0.0, -1.0), "side": Vector3(1.0, 0.0, 0.0),
	"flip": Vector3(1.0, 0.0, 0.0), "flat": Vector3.ZERO, "stay": Vector3.ZERO}

var material: ShaderMaterial
## Where along the road it fell.
var at: float = 0.0
var busy: bool = false
var boss: bool = false
## How hard it hit the road in this step, or 0.
var thud: float = 0.0

var _size: float = 1.0
var _axis := Vector3.ZERO
var _far: float = 0.0
var _flat: bool = false
var _corners: Array[Vector3] = []
var _ground := Vector3.ZERO
var _slide := Vector3.ZERO
var _over: float = 0.0
var _rise: float = 0.0
var _bounces: int = 0
var _yaw: float = 0.0
var _yaw_to: float = 0.0
var _time: float = 0.0
var _flight: float = 0.3
var _flash: float = 0.0
var _leaves: float = -1.0


func _init() -> void:
	material = ShaderMaterial.new()
	material.shader = MonsterBody.SHADER
	material_override = material
	visible = false


func start(body: MonsterBody, dice: float) -> void:
	var one := body.one
	var model := body.model
	mesh = model.dead
	at = one.at
	boss = one.boss
	busy = true
	visible = true
	_size = body.looks()
	_flat = model.fall == "flat"
	_axis = FALLS.get(model.fall, FALLS["back"])
	_far = PI if model.fall == "flip" else PI * 0.5
	if boss and _axis != Vector3.ZERO:
		_far += TAU
	_corners.clear()
	var box := mesh.get_aabb()
	for i in 8:
		_corners.append(box.get_endpoint(i))
	_ground = Road.spot(at)
	_yaw = body.rotation.y
	var way := -1.0 if dice < 0.6 else 1.0
	_yaw_to = _yaw
	if model.fall == "back":
		# Across the road rather than along it, so that we see who it was.
		_yaw_to += way * lerpf(0.75, 1.5, fposmod(dice * 7.0, 1.0))
	elif _axis != Vector3.ZERO:
		_yaw_to += lerpf(-0.5, 0.5, fposmod(dice * 7.0, 1.0))
	var hard := 1.35 if body.last_crit else 1.0
	_rise = (6.2 if boss else 3.6) * hard
	_flight = 2.0 * _rise / GRAVITY
	if model.fall == "stay":
		_slide = Vector3(0.6, 0.0, -1.2)
	elif boss:
		_slide = Vector3(2.6, 0.0, -2.8)
	else:
		# Off the line he runs on.
		_slide = Vector3(1.5 * hard, 0.0, way * lerpf(1.4, 2.8, fposmod(dice * 13.0, 1.0)))
	_over = 0.02
	_bounces = 0
	_time = 0.0
	_flash = 1.0
	_leaves = -1.0
	thud = 0.0
	material.set_shader_parameter("gone", 0.0)
	material.set_shader_parameter("tint", model.paint)
	_place(0.0)


## Make it go sooner: there are too many.
func hurry() -> void:
	if _leaves < 0.0:
		_leaves = 0.0


func leaving() -> bool:
	return _leaves >= 0.0


func step(delta: float, his_at: float) -> void:
	thud = 0.0
	_time += delta
	if _flash > 0.0:
		_flash = maxf(_flash - delta * 6.0, 0.0)
		material.set_shader_parameter("flash", _flash)
	if _time < 2.0:
		_tumble(delta)
	if _leaves < 0.0 and (_time > LIES or his_at - at > 14.0):
		_leaves = 0.0
	if _leaves >= 0.0:
		_leaves += delta
		material.set_shader_parameter("gone", minf(_leaves / FADES, 1.0))
		if _leaves >= FADES:
			busy = false
			visible = false


func _tumble(delta: float) -> void:
	if _bounces < 4:
		_rise -= GRAVITY * delta
		_over += _rise * delta
		_ground += _slide * delta * (1.0 if _bounces == 0 else 0.35)
		if _over <= 0.0:
			_over = 0.0
			thud = -_rise if _bounces < 2 else 0.0
			_rise *= -0.30
			_bounces += 1
	_place(minf(_time / _flight, 1.0))


func _place(s: float) -> void:
	# It rocks a little after it has come down.
	var after := maxf(_time - _flight, 0.0)
	var rock := sin(after * 19.0) * exp(-after * 6.0)
	var tall := 1.0
	var tilt := Basis.IDENTITY
	if _flat:
		tall = lerpf(1.15, 0.36, s) + rock * 0.16
	elif _axis == Vector3.ZERO:
		tall = 1.0 + rock * 0.14
	else:
		tilt = Basis(_axis, _far * s + rock * 0.16)
	var wide := 1.0 / sqrt(tall)
	var shape := Basis(Vector3.UP, lerpf(_yaw, _yaw_to, s)) * tilt \
		* Basis.from_scale(Vector3(wide, tall, wide) * _size)
	var low := 0.0
	for corner: Vector3 in _corners:
		low = minf(low, (shape * corner).y)
	# Heavy things settle in.
	transform = Transform3D(shape,
		_ground + Vector3(0.0, _over - low * lerpf(1.0, 0.86, s), 0.0))

## The world's middle moved `by` metres on (GameWorld.rebased): so does all
## that is remembered as a place rather than worked out each frame.
func shift(by: float) -> void:
	var back := Vector3(-by, 0.0, 0.0)
	_ground += back
	for i in _corners.size():
		_corners[i] += back
	position += back
