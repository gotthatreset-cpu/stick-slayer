class_name FxSpace
extends MultiMeshInstance3D
## FxBatch, standing in the world: hundreds of flat pictures at any angle, in one
## draw call. Off the same sheet, with the same trick for light (FxBatch.LIGHT).
##
## begin(), then pictures, then finish(). `across` and `down` are the edges of
## the picture in metres: facing() and lying() give the two that are wanted most.

const PAINT: Shader = preload("res://resources/shaders/fx_space.gdshader")
const FLOATS := 20

var most: int = 0
## The camera's, for whatever faces it. Set by FightFx every frame.
var right := Vector3.RIGHT
var up := Vector3.UP
var toward := Vector3.BACK

var _buffer := PackedFloat32Array()
var _used: int = 0

static var _cells := PackedFloat32Array()


func _init(most_pictures: int) -> void:
	most = most_pictures
	if _cells.is_empty():
		for place: Rect2 in FxSheet.PLACES:
			_cells.append_array([place.position.x, place.position.y, place.size.x, place.size.y])
	var square := QuadMesh.new()
	var paint := ShaderMaterial.new()
	paint.shader = PAINT
	paint.set_shader_parameter("sheet", FxSheet.SHEET)
	paint.render_priority = 10
	square.material = paint
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = square
	multimesh.instance_count = most
	multimesh.visible_instance_count = 0
	_buffer.resize(most * FLOATS)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# It is wherever the fight is, and the fight goes on for miles.
	custom_aabb = AABB(Vector3(-1e7, -100.0, -1e4), Vector3(2e7, 400.0, 2e4))


func begin() -> void:
	_used = 0


func finish() -> void:
	if _used > 0:
		multimesh.buffer = _buffer
	if multimesh.visible_instance_count != _used:
		multimesh.visible_instance_count = _used


func count() -> int:
	return _used


## One picture, its middle at `at`.
func put(cell: int, at: Vector3, across: Vector3, down: Vector3, colour: Color) -> void:
	if _used >= most:
		return
	var i := _used * FLOATS
	_used += 1
	var b := _buffer
	b[i] = across.x
	b[i + 1] = -down.x
	b[i + 3] = at.x
	b[i + 4] = across.y
	b[i + 5] = -down.y
	b[i + 7] = at.y
	b[i + 8] = across.z
	b[i + 9] = -down.z
	b[i + 10] = 1.0
	b[i + 11] = at.z
	b[i + 12] = colour.r
	b[i + 13] = colour.g
	b[i + 14] = colour.b
	b[i + 15] = colour.a
	var c := cell * 4
	b[i + 16] = _cells[c]
	b[i + 17] = _cells[c + 1]
	b[i + 18] = _cells[c + 2]
	b[i + 19] = _cells[c + 3]


## Looking at the camera, turned by `turn` the way a clock goes.
func facing(cell: int, at: Vector3, wide: float, tall: float, turn: float, colour: Color) -> void:
	var c := cos(turn)
	var s := sin(turn)
	put(cell, at, (right * c - up * s) * wide, (-up * c - right * s) * tall, colour)


## Flat on the ground.
func lying(cell: int, at: Vector3, wide: float, deep: float, turn: float, colour: Color) -> void:
	var c := cos(turn)
	var s := sin(turn)
	put(cell, at, Vector3(c * wide, 0.0, s * wide), Vector3(-s * deep, 0.0, c * deep), colour)


## From one place to another, as wide as it looks to the camera: streaks, rays.
func along(cell: int, from: Vector3, to: Vector3, wide: float, colour: Color) -> void:
	var way := to - from
	var side := way.cross(toward)
	if side.length_squared() < 1e-9:
		return
	put(cell, (from + to) * 0.5, way, side.normalized() * wide, colour)
