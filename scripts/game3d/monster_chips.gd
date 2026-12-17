class_name MonsterChips
extends MultiMeshInstance3D
## Bits that fly off the monsters and bounce on the road. One pool, one draw call.

const MOST := 72
const GRAVITY := 13.0

var _at: PackedVector3Array = []
var _to: PackedVector3Array = []
var _age: PackedFloat32Array = []
var _size: PackedFloat32Array = []
var _next: int = 0
var _flying: bool = false
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	var points: PackedVector3Array = [
		Vector3(0.0, 0.09, 0.0), Vector3(0.08, -0.04, 0.05), Vector3(-0.08, -0.04, 0.05),
		Vector3(0.0, -0.04, -0.09)]
	var corners: PackedInt32Array = [0, 1, 2, 0, 3, 1, 0, 2, 3, 1, 3, 2]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_color(Color.WHITE)
	for k in range(0, corners.size(), 3):
		# Godot's fronts go round with the clock.
		for i: int in [0, 2, 1]:
			tool.add_vertex(points[corners[k + i]])
	tool.generate_normals()
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = tool.commit()
	multimesh.instance_count = MOST
	material_override = MonsterBody.plain_material()
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# They are wherever he is, which is nowhere near where this node is.
	custom_aabb = AABB(Vector3(-1e6, -1e3, -1e3), Vector3(2e6, 2e3, 2e3))
	_at.resize(MOST)
	_to.resize(MOST)
	_age.resize(MOST)
	_size.resize(MOST)
	_age.fill(9.0)
	for i in MOST:
		multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
		multimesh.set_instance_color(i, Color.WHITE)


func burst(from: Vector3, count: int, colour: Color, speed: float, size: float) -> void:
	_flying = true
	for _i in count:
		var i := _next
		_next = (_next + 1) % MOST
		var way := _rng.randf() * TAU
		var out := Vector3(cos(way), 0.0, sin(way))
		_at[i] = from + out * 0.25 * size
		_to[i] = (out + Vector3(0.0, _rng.randf_range(0.7, 1.6), 0.0)) \
			* speed * _rng.randf_range(0.45, 1.0)
		_age[i] = 0.0
		_size[i] = size * _rng.randf_range(0.8, 1.9)
		multimesh.set_instance_color(i,
			colour.lightened(_rng.randf() * 0.35).darkened(_rng.randf() * 0.15).srgb_to_linear())


func _process(delta: float) -> void:
	if not _flying:
		return
	_flying = false
	for i in MOST:
		if _age[i] > 1.0:
			continue
		_age[i] += delta * 1.25
		var size := 0.0
		if _age[i] <= 1.0:
			_flying = true
			_to[i].y -= GRAVITY * delta
			_at[i] += _to[i] * delta
			if _at[i].y < 0.04:
				_at[i].y = 0.04
				_to[i] *= Vector3(0.5, -0.35, 0.5)
			size = _size[i] * (1.0 - _age[i] * _age[i] * _age[i])
		var spin := Basis.from_euler(Vector3(i + _age[i] * 9.0, i * 2.0, _age[i] * 7.0))
		multimesh.set_instance_transform(i, Transform3D(spin.scaled(Vector3.ONE * size), _at[i]))

## The world's middle moved `by` metres on (GameWorld.rebased): so does all
## that is remembered as a place rather than worked out each frame.
func shift(by: float) -> void:
	var back := Vector3(-by, 0.0, 0.0)
	for i in _at.size():
		_at[i] += back
