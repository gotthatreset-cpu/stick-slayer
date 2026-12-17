class_name HeroInk
extends MeshInstance3D
## Everything round him that is light or dust rather than solid: the trail of
## his weapon, sparks, puffs, flames, rings on the ground. One mesh, laid afresh
## every frame, so all of it is one draw.
##
## In the world, not in his own space: what he leaves behind stays behind.
## begin(), then shapes, then finish().

const MOST_GLINTS := 40
const MOST_PUFFS := 18
const MOST_RINGS := 4

var _mesh := ImmediateMesh.new()
var _open: bool = false
## The camera's right and up, for what must face it.
var _right := Vector3.RIGHT
var _up := Vector3.UP

# --- pools: what flies about by itself
var _glints: Array[Glint] = []
var _puffs: Array[Glint] = []
var _rings: Array[Glint] = []
var _next_glint: int = 0
var _next_puff: int = 0
var _next_ring: int = 0


class Glint:
	extends RefCounted
	var at := Vector3.ZERO
	var way := Vector3.ZERO
	var age: float = 9.0
	var life: float = 1.0
	var size: float = 0.1
	var colour := Color.WHITE
	var turn: float = 0.0


func _init() -> void:
	mesh = _mesh
	top_level = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 1000.0
	var ink := StandardMaterial3D.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.vertex_color_use_as_albedo = true
	ink.vertex_color_is_srgb = true
	ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ink.cull_mode = BaseMaterial3D.CULL_DISABLED
	ink.render_priority = 2
	material_override = ink
	for _i in MOST_GLINTS:
		_glints.append(Glint.new())
	for _i in MOST_PUFFS:
		_puffs.append(Glint.new())
	for _i in MOST_RINGS:
		_rings.append(Glint.new())


# -------------------------------------------------------------------- flying

func glint(at: Vector3, way: Vector3, size: float, life: float, colour: Color) -> void:
	_next_glint = (_next_glint + 1) % MOST_GLINTS
	_throw(_glints[_next_glint], at, way, size, life, colour)


func puff(at: Vector3, way: Vector3, size: float, life: float, colour: Color) -> void:
	_next_puff = (_next_puff + 1) % MOST_PUFFS
	_throw(_puffs[_next_puff], at, way, size, life, colour)


## A wave going out along the ground, or through the air at `at`.
func wave(at: Vector3, size: float, life: float, colour: Color) -> void:
	_next_ring = (_next_ring + 1) % MOST_RINGS
	_throw(_rings[_next_ring], at, Vector3.ZERO, size, life, colour)


func _throw(one: Glint, at: Vector3, way: Vector3, size: float, life: float, colour: Color) -> void:
	one.at = at
	one.way = way
	one.size = size
	one.life = life
	one.age = 0.0
	one.colour = colour
	one.turn = randf() * TAU


# ------------------------------------------------------------------- drawing

func begin(delta: float) -> void:
	_mesh.clear_surfaces()
	_open = false
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		_right = camera.global_basis.x
		_up = camera.global_basis.y
	for one: Glint in _rings:
		if one.age < one.life:
			one.age += delta
			var t := clampf(one.age / one.life, 0.0, 1.0)
			var out := 1.0 - (1.0 - t) * (1.0 - t)
			ring(one.at, one.size * (0.25 + 0.75 * out), one.size * 0.26 * (1.0 - t),
				Color(one.colour, one.colour.a * (1.0 - t)))
	for one: Glint in _puffs:
		if one.age < one.life:
			one.age += delta
			one.at += one.way * delta
			one.way *= exp(-5.0 * delta)
			var t := clampf(one.age / one.life, 0.0, 1.0)
			var big := one.size * (0.45 + 0.75 * sqrt(t))
			disc(one.at + Vector3.UP * big * 0.5, big, Color(one.colour, one.colour.a * (1.0 - t * t)), 9, one.turn,
				Color(one.colour, one.colour.a * 0.25 * (1.0 - t)))
	for one: Glint in _glints:
		if one.age < one.life:
			one.age += delta
			one.at += one.way * delta
			one.way.y -= 1.2 * delta
			var t := clampf(one.age / one.life, 0.0, 1.0)
			star(one.at, one.size * sin(sqrt(t) * PI), one.colour, one.turn * 0.15)


func finish() -> void:
	if _open:
		_mesh.surface_end()
		_open = false


func _corner(at: Vector3, colour: Color) -> void:
	if not _open:
		_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		_open = true
	_mesh.surface_set_color(colour)
	_mesh.surface_add_vertex(at)


func triangle(a: Vector3, b: Vector3, c: Vector3, at_a: Color, at_b: Color, at_c: Color) -> void:
	_corner(a, at_a)
	_corner(b, at_b)
	_corner(c, at_c)


func quad(
	a: Vector3, b: Vector3, c: Vector3, d: Vector3,
	at_a: Color, at_b: Color, at_c: Color, at_d: Color
) -> void:
	triangle(a, b, c, at_a, at_b, at_c)
	triangle(a, c, d, at_a, at_c, at_d)


## Facing the camera. `rim` is what its edge is; itself if not given.
func disc(at: Vector3, radius: float, colour: Color, sides: int = 8, turn: float = 0.0,
		rim := Color(0, 0, 0, -1)) -> void:
	var edge := colour if rim.a < 0.0 else rim
	var last := at + (_right * cos(turn) + _up * sin(turn)) * radius
	for k in range(1, sides + 1):
		var a := turn + k * TAU / sides
		var here := at + (_right * cos(a) + _up * sin(a)) * radius
		triangle(at, last, here, colour, edge, edge)
		last = here


func glow(at: Vector3, radius: float, colour: Color) -> void:
	disc(at, radius, colour, 10, 0.0, Color(colour, 0.0))


## Four long thin points, the shape a glint makes.
func star(at: Vector3, radius: float, colour: Color, turn: float = 0.0) -> void:
	for k in 4:
		var a := turn + k * PI * 0.5
		var way := _right * cos(a) + _up * sin(a)
		var side := (_up * cos(a) - _right * sin(a)) * radius * 0.20
		triangle(at + side, at + way * radius, at - side, colour, colour, colour)
	disc(at, radius * 0.26, colour.lerp(Color.WHITE, 0.7), 6, turn)


## Flat on the ground, soft inside and hard outside.
func ring(at: Vector3, radius: float, wide: float, colour: Color, sides: int = 22) -> void:
	var clear := Color(colour, 0.0)
	var last := Vector3(1.0, 0.0, 0.0)
	var within := maxf(radius - wide, 0.0)
	for k in range(1, sides + 1):
		var a := k * TAU / sides
		var way := Vector3(cos(a), 0.0, sin(a))
		quad(at + last * within, at + last * radius, at + way * radius, at + way * within,
			clear, colour, colour, clear)
		last = way


## A streak with a point at both ends, facing the camera.
func streak(from: Vector3, to: Vector3, wide: float, colour: Color, tail: Color) -> void:
	var along := to - from
	var view := _right.cross(_up)
	var side := along.cross(view).normalized() * wide * 0.5
	var middle := from + along * 0.68
	triangle(from, middle + side, middle - side, tail, colour, colour)
	triangle(to, middle + side, middle - side, colour, colour, colour)

## The world's middle moved `by` metres on (GameWorld.rebased): so does all
## that is remembered as a place rather than worked out each frame.
func shift(by: float) -> void:
	var back := Vector3(-by, 0.0, 0.0)
	for list: Array[Glint] in [_glints, _puffs, _rings]:
		for one: Glint in list:
			one.at += back
