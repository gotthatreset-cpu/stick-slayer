class_name FxSolids
extends MultiMeshInstance3D
## Small solid things that fly, tumble, bounce on the road and are gone: coins,
## gems, chips of whatever was hit. One kind to a node, one draw call to a kind.

const GRAVITY := 15.0
const FLOATS := 16

var most: int = 0
## Places and sizes of those whose time was up in the last step(), for whoever
## wants to do something with them next.
var ended: Array[Vector4] = []
## Touched the ground for the first time in the last step().
var landed: int = 0
## Those that shrink away at the end. Coins do not: they fly on, flat.
var shrinks: bool = true
## They come to rest on one another, each at its own height and place, and stay
## until they are told to go: lie_at(), hop() and burst().
var heaps: bool = false

var _floor := PackedFloat32Array()
var _home := PackedVector3Array()
var _live: int = 0
var _at := PackedVector3Array()
var _way := PackedVector3Array()
var _axis := PackedVector3Array()
var _turn := PackedFloat32Array()
var _spin := PackedFloat32Array()
var _size := PackedFloat32Array()
var _age := PackedFloat32Array()
var _life := PackedFloat32Array()
var _colour := PackedColorArray()
var _hops := PackedInt32Array()
var _buffer := PackedFloat32Array()


func _init(shape: Mesh, how_many: int, shadows: bool) -> void:
	most = how_many
	for list: Variant in [_at, _way, _axis, _turn, _spin, _size, _age, _life, _colour, _hops, _floor, _home]:
		list.resize(most)
	_buffer.resize(most * FLOATS)
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = shape
	multimesh.instance_count = most
	multimesh.visible_instance_count = 0
	# With a little light of their own: they are small, and have to be seen.
	var paint := House.own_material()
	paint.set_shader_parameter("glow", 0.35)
	material_override = paint
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows \
		else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-1e7, -100.0, -1e4), Vector3(2e7, 400.0, 2e4))


func count() -> int:
	return _live


func clear() -> void:
	_live = 0


## `colour` is what it looks like on a screen; the house paint wants it linear.
func add(at: Vector3, way: Vector3, size: float, life: float, colour := Color.WHITE) -> void:
	if _live >= most:
		return
	var i := _live
	_live += 1
	_at[i] = at
	_way[i] = way
	_axis[i] = Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5).normalized()
	_turn[i] = randf() * TAU
	_spin[i] = randf_range(7.0, 16.0)
	_size[i] = size
	_age[i] = 0.0
	_life[i] = life
	_colour[i] = colour.srgb_to_linear()
	_hops[i] = 0
	_floor[i] = 0.0


## The one just added is to end up here, this high above the road.
func lie_at(place: Vector3, high: float) -> void:
	_home[_live - 1] = place
	_floor[_live - 1] = high


## All those that lie still jump, each a little differently.
func hop(up: float) -> void:
	for i in _live:
		if _hops[i] > 0 and _way[i].y < 0.5 and _age[i] < _life[i] - 2.0:
			_way[i].y = up * randf_range(0.45, 1.0)
			_spin[i] = randf_range(4.0, 12.0) * (1.0 if i % 2 == 0 else -1.0)


## Up and apart, and gone after so many seconds.
func burst(soonest: float, latest: float) -> void:
	for i in _live:
		var a := randf() * TAU
		_way[i] = Vector3(cos(a) * randf_range(0.4, 2.2), randf_range(4.5, 8.5), sin(a) * randf_range(0.4, 2.2))
		_spin[i] = randf_range(8.0, 18.0)
		_age[i] = 0.0
		_life[i] = randf_range(soonest, latest)
		_floor[i] = 0.0


func step(delta: float) -> void:
	ended.clear()
	landed = 0
	var i := 0
	while i < _live:
		_age[i] += delta
		if _age[i] >= _life[i]:
			ended.append(Vector4(_at[i].x, _at[i].y, _at[i].z, _size[i]))
			_live -= 1
			_at[i] = _at[_live]
			_way[i] = _way[_live]
			_axis[i] = _axis[_live]
			_turn[i] = _turn[_live]
			_spin[i] = _spin[_live]
			_size[i] = _size[_live]
			_age[i] = _age[_live]
			_life[i] = _life[_live]
			_colour[i] = _colour[_live]
			_hops[i] = _hops[_live]
			_floor[i] = _floor[_live]
			_home[i] = _home[_live]
			continue
		var way := _way[i]
		way.y -= GRAVITY * delta
		var at := _at[i] + way * delta
		var rest := _size[i] * (0.20 if heaps else 0.42) + _floor[i]
		if at.y < rest and way.y < 0.0:
			at.y = rest
			if _hops[i] == 0:
				landed += 1
			_hops[i] += 1
			way = Vector3(way.x * 0.55, -way.y * 0.46 if way.y < -1.0 else 0.0, way.z * 0.55)
			_spin[i] *= 0.5
			if heaps and _life[i] > 100.0:
				way.x = (_home[i].x - at.x) * 4.0
				way.z = (_home[i].z - at.z) * 4.0
				if way.y == 0.0:
					way = Vector3.ZERO
					_spin[i] = 0.0
		_at[i] = at
		_way[i] = way
		_turn[i] += _spin[i] * delta
		var size := _size[i]
		if shrinks:
			size *= minf((_life[i] - _age[i]) * 5.0, 1.0)
		var b := Basis(_axis[i], _turn[i])
		var k := i * FLOATS
		_buffer[k] = b.x.x * size
		_buffer[k + 1] = b.y.x * size
		_buffer[k + 2] = b.z.x * size
		_buffer[k + 3] = at.x
		_buffer[k + 4] = b.x.y * size
		_buffer[k + 5] = b.y.y * size
		_buffer[k + 6] = b.z.y * size
		_buffer[k + 7] = at.y
		_buffer[k + 8] = b.x.z * size
		_buffer[k + 9] = b.y.z * size
		_buffer[k + 10] = b.z.z * size
		_buffer[k + 11] = at.z
		var colour := _colour[i]
		_buffer[k + 12] = colour.r
		_buffer[k + 13] = colour.g
		_buffer[k + 14] = colour.b
		_buffer[k + 15] = 1.0
		i += 1
	if _live > 0:
		multimesh.buffer = _buffer
	if multimesh.visible_instance_count != _live:
		multimesh.visible_instance_count = _live


# ------------------------------------------------------------------ the shapes
# One metre across, to be sized. Their colours are in the corners.

static func _face(tool: SurfaceTool, colour: Color, corners: Array[Vector3]) -> void:
	var normal := (corners[2] - corners[0]).cross(corners[1] - corners[0]).normalized()
	for k in range(1, corners.size() - 1):
		for at: Vector3 in [corners[0], corners[k], corners[k + 1]]:
			tool.set_color(colour.srgb_to_linear())
			tool.set_normal(normal)
			tool.add_vertex(at)


## Ten sides, a raised rim, and a four-pointed star in the middle of each face.
static func coin() -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rim := Color("#f0a01e")
	var bright := Color("#ffe98a")
	var gold := Color("#ffcb33")
	for k in 10:
		var a := k * TAU / 10.0
		var b := (k + 1) * TAU / 10.0
		var one := Vector3(cos(a), sin(a), 0.0)
		var two := Vector3(cos(b), sin(b), 0.0)
		var deep := Vector3(0.0, 0.0, 0.11)
		_face(tool, rim, [one * 0.5 - deep, one * 0.5 + deep, two * 0.5 + deep, two * 0.5 - deep])
		for side: float in [1.0, -1.0]:
			var lift := deep * side
			var outer: Array[Vector3] = [one * 0.5 + lift, one * 0.39 + lift, two * 0.39 + lift, two * 0.5 + lift]
			var sunk := lift * 0.6
			var inner: Array[Vector3] = [one * 0.39 + sunk, sunk, two * 0.39 + sunk]
			if side < 0.0:
				outer.reverse()
				inner.reverse()
			_face(tool, bright, outer)
			_face(tool, gold, inner)
	for side: float in [1.0, -1.0]:
		for k in 4:
			var a := k * TAU / 4.0
			var tip := Vector3(cos(a), sin(a), 0.0) * 0.30 + Vector3(0.0, 0.0, 0.07 * side)
			var top := Vector3(0.0, 0.0, 0.15 * side)
			var left := Vector3(cos(a - 0.785), sin(a - 0.785), 0.0) * 0.11 + Vector3(0.0, 0.0, 0.07 * side)
			var right := Vector3(cos(a + 0.785), sin(a + 0.785), 0.0) * 0.11 + Vector3(0.0, 0.0, 0.07 * side)
			var halves: Array = [[left, top, tip], [tip, top, right]]
			for half: Array in halves:
				var face: Array[Vector3] = []
				face.assign(half)
				if side < 0.0:
					face.reverse()
				_face(tool, bright, face)
	return tool.commit()


## A cut stone: white, with darker sides below, to be tinted.
static func gem() -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 6:
		var a := k * TAU / 6.0
		var b := (k + 1) * TAU / 6.0
		var one := Vector3(cos(a) * 0.5, 0.12, sin(a) * 0.5)
		var two := Vector3(cos(b) * 0.5, 0.12, sin(b) * 0.5)
		var one_in := Vector3(cos(a) * 0.28, 0.36, sin(a) * 0.28)
		var two_in := Vector3(cos(b) * 0.28, 0.36, sin(b) * 0.28)
		_face(tool, Color(0.95, 0.95, 0.95) if k % 2 == 0 else Color(0.78, 0.78, 0.78),
			[one, one_in, two_in, two])
		_face(tool, Color.WHITE, [one_in, Vector3(0.0, 0.36, 0.0), two_in])
		_face(tool, Color(0.62, 0.62, 0.62) if k % 2 == 0 else Color(0.45, 0.45, 0.45),
			[two, Vector3(0.0, -0.5, 0.0), one])
	return tool.commit()


## A splinter with four faces, to be tinted.
static func chip() -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var p: Array[Vector3] = [Vector3(0.5, -0.2, 0.1), Vector3(-0.35, -0.28, 0.32),
		Vector3(-0.2, -0.2, -0.42), Vector3(0.0, 0.45, 0.0)]
	_face(tool, Color.WHITE, [p[0], p[3], p[1]])
	_face(tool, Color(0.85, 0.85, 0.85), [p[1], p[3], p[2]])
	_face(tool, Color(0.7, 0.7, 0.7), [p[2], p[3], p[0]])
	_face(tool, Color(0.55, 0.55, 0.55), [p[0], p[1], p[2]])
	return tool.commit()

## The world's middle moved `by` metres on (GameWorld.rebased): so does all
## that is remembered as a place rather than worked out each frame.
func shift(by: float) -> void:
	var back := Vector3(-by, 0.0, 0.0)
	for i in _at.size():
		_at[i] += back
		_home[i] += back
