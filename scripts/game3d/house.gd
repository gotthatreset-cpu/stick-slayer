class_name House
extends RefCounted
## The one material everything solid is made of: vertex colours, flat faces,
## one sun. resources/shaders/house.gdshader. Sharing it is what keeps the whole
## picture to a few dozen draw calls.

static var _plain: ShaderMaterial


static func material() -> ShaderMaterial:
	if _plain == null:
		_plain = ShaderMaterial.new()
		_plain.shader = load("res://resources/shaders/house.gdshader") as Shader
	return _plain


## One of its own, for something that flashes, fades or changes colour.
static func own_material() -> ShaderMaterial:
	return material().duplicate() as ShaderMaterial


## A model from a .glb, dressed in the house material. `with` is one from
## own_material(), or nothing for the shared one.
static func model(path: String, with: ShaderMaterial = null) -> Node3D:
	var scene := load(path) as PackedScene
	if scene == null:
		return null
	var thing := scene.instantiate() as Node3D
	dress(thing, with if with != null else material())
	return thing


static func dress(thing: Node, with: Material) -> void:
	if thing is MeshInstance3D:
		var shape := thing as MeshInstance3D
		for i in shape.mesh.get_surface_count():
			shape.set_surface_override_material(i, with)
	for child: Node in thing.get_children():
		dress(child, with)
