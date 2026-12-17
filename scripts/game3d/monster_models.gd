class_name MonsterModels
extends RefCounted
## The shapes of the monsters, brought in before they are wanted and let go when
## their land is behind him. assets/models/monsters/*.glb and, for how the pieces
## move, data/monster_rigs.json; both are made by tools/blender/make_monsters.py.

const FOLDER := "res://assets/models/monsters/"
const RIGS := "res://data/monster_rigs.json"
const AXES: Dictionary[String, Vector3] = {
	# Over 0 is: forward and down; its top towards the camera; its front likewise.
	"nod": Vector3(0.0, 0.0, 1.0), "roll": Vector3(1.0, 0.0, 0.0),
	"turn": Vector3(0.0, 1.0, 0.0)}


class Piece:
	var name: String = ""
	## Index of the piece it hangs on, or -1 if it stands on the road by itself.
	var parent: int = -1
	var offset := Vector3.ZERO
	## Face -> Mesh. All of them have "calm".
	var faces: Dictionary[String, Mesh] = {}
	var move: String = ""
	var axis := Vector3(0.0, 0.0, 1.0)
	var amp: float = 0.0
	var speed: float = 1.0
	var phase: float = 0.0
	var strike: float = 0.0


class Model:
	var kind: String = ""
	var pieces: Array[Piece] = []
	## All of it in one: what casts the shadow, and what lies on the road after.
	var whole: Mesh
	var dead: Mesh
	var fall: String = "back"
	var height: float = 1.0
	## Where an elite's crown goes, and how wide his head is.
	var top_piece: int = 0
	var top := Vector3.ZERO
	var head: float = 0.35
	## A monster with no .glb yet is a ball of its own colour.
	var paint := Color.WHITE


static var _rigs: Dictionary = {}

var _held: Dictionary[String, Model] = {}
var _asked: Dictionary[String, bool] = {}


static func rigs() -> Dictionary:
	if _rigs.is_empty():
		var found: Variant = JSON.parse_string(FileAccess.get_file_as_string(RIGS))
		if found is Dictionary:
			_rigs = found
	return _rigs


static func _path(kind: String) -> String:
	return FOLDER + kind + ".glb"


## Have these ready, and no others.
func want(kinds: Array[String]) -> void:
	for kind: String in _asked.keys():
		if not kinds.has(kind):
			model(kind)
	for kind: String in _held.keys():
		if not kinds.has(kind):
			_held.erase(kind)
	for kind: String in kinds:
		if not _held.has(kind) and not _asked.has(kind) and ResourceLoader.exists(_path(kind)) \
				and ResourceLoader.load_threaded_request(_path(kind)) == OK:
			_asked[kind] = true


## Waits for it only if it was not asked for early enough.
func model(kind: String) -> Model:
	if _held.has(kind):
		return _held[kind]
	var scene: PackedScene
	if _asked.erase(kind):
		scene = ResourceLoader.load_threaded_get(_path(kind)) as PackedScene
	elif ResourceLoader.exists(_path(kind)):
		scene = load(_path(kind)) as PackedScene
	var made := _ball(kind) if scene == null else _read(kind, scene)
	_held[kind] = made
	return made


func _read(kind: String, scene: PackedScene) -> Model:
	var made := Model.new()
	made.kind = kind
	var rig: Dictionary = rigs().get(kind, {})
	var thing := scene.instantiate()
	var found: Dictionary[String, MeshInstance3D] = {}
	for node: Node in thing.find_children("*", "MeshInstance3D", true, false):
		found[String(node.name)] = node as MeshInstance3D
	var order: Dictionary = rig.get("pieces", {"body": {}})
	var index: Dictionary[String, int] = {}
	for id: String in order:
		if not found.has(id):
			continue
		var data: Dictionary = order[id]
		var piece := Piece.new()
		piece.name = id
		piece.parent = index.get(String(data.get("parent", "")), -1)
		piece.offset = found[id].position
		piece.faces["calm"] = found[id].mesh
		for face: String in ["blink", "hurt", "roar"]:
			if found.has(id + "__" + face):
				piece.faces[face] = found[id + "__" + face].mesh
		piece.move = String(data.get("move", ""))
		piece.axis = AXES.get(String(data.get("axis", "nod")), Vector3(0.0, 0.0, 1.0))
		piece.amp = float(data.get("amp", 0.0))
		piece.speed = float(data.get("speed", 1.0))
		piece.phase = float(data.get("phase", 0.0))
		piece.strike = deg_to_rad(float(data.get("strike", 0.0)))
		index[id] = made.pieces.size()
		made.pieces.append(piece)
	made.whole = found["whole"].mesh
	made.dead = found["dead"].mesh
	made.fall = String(rig.get("fall", "back"))
	made.height = float(rig.get("height", 1.0))
	made.head = float(rig.get("head", 0.35))
	var top: Array = rig.get("top", [])
	if top.size() == 4:
		made.top_piece = index.get(String(top[0]), 0)
		made.top = Vector3(float(top[1]), float(top[2]), float(top[3]))
	thing.free()
	return made


func _ball(kind: String) -> Model:
	var data := Content.monster(kind)
	var made := Model.new()
	made.kind = kind
	made.height = float(data.get("height", 1.0))
	made.paint = Color(String(data.get("colour", "#ffffff")))
	var ball := SphereMesh.new()
	ball.radius = made.height * 0.5
	ball.height = made.height
	ball.radial_segments = 8
	ball.rings = 4
	var arrays := ball.get_mesh_arrays()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i in points.size():
		points[i].y += ball.radius
	arrays[Mesh.ARRAY_VERTEX] = points
	var shape := ArrayMesh.new()
	shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var piece := Piece.new()
	piece.name = "body"
	piece.faces["calm"] = shape
	made.pieces.append(piece)
	made.whole = shape
	made.dead = shape
	made.top = Vector3(0.0, made.height, 0.0)
	return made
