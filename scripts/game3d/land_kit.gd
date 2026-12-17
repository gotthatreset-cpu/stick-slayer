class_name LandKit
extends RefCounted
## One land's models, and where everything stands on each of its tiles. Made by
## tools/blender/make_land.py: a .glb with a mesh for every name, and a .json.
##
## Fetched on a thread, well before he gets there; `ready()` says when.

const MODELS := "res://assets/models/lands/%s.glb"
const PLACES := "res://data/lands/%s.json"
## Numbers to one thing in a MultiMesh's buffer.
const STRIDE := 12


## One kind of thing that stands about in numbers.
class Kind:
	var id: String
	var mesh: Mesh
	var sway: float
	var shadow: bool
	## Left out, mostly, when Quality is low.
	var thin: bool
	## For each tile its things, ready for a MultiMesh, counted from the tile's
	## own beginning.
	var places: Dictionary[String, PackedFloat32Array] = {}
	## The most there can be on one tile.
	var most: int = 0


var id: String
var kinds: Array[Kind] = []
var tiles: Dictionary[String, Mesh] = {}
## tile -> [[x, side, up, colour], ...]: what shines.
var lamps: Dictionary = {}
var _path: String
var _asked: bool = false
var _done: bool = false
## The unpacking, on a thread of its own, once the file is in.
var _task: int = -1


static func of(land: String) -> LandKit:
	var kit := LandKit.new()
	kit.id = land
	kit._path = MODELS % land
	return kit


## Start fetching. Harmless to call again.
func ask() -> void:
	if not _asked:
		_asked = ResourceLoader.load_threaded_request(_path) == OK


func ready() -> bool:
	if _done:
		return true
	ask()
	if ResourceLoader.load_threaded_get_status(_path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		return false
	if _task < 0:
		_task = WorkerThreadPool.add_task(_unpack)
		return false
	if not WorkerThreadPool.is_task_completed(_task):
		return false
	finish()
	return true


## Now, however long it takes: for the very first land.
func finish() -> void:
	if _done:
		return
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
	else:
		ask()
		_unpack()
	_done = true


func _unpack() -> void:
	var meshes := meshes_in(ResourceLoader.load_threaded_get(_path) as PackedScene)
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PLACES % id))
	lamps = data["lamps"]
	var laid: Dictionary = data["tiles"]
	for tile: String in laid:
		tiles[tile] = meshes["tile_" + tile]
	for name: String in data["kinds"]:
		var about: Dictionary = data["kinds"][name]
		var kind := Kind.new()
		kind.id = name
		kind.mesh = meshes[name]
		kind.sway = float(about.get("sway", 0.0))
		kind.shadow = bool(about.get("shadow", true))
		kind.thin = bool(about.get("thin", false))
		for tile: String in laid:
			var put: Array = (laid[tile] as Dictionary).get(name, [])
			kind.places[tile] = _buffer(put)
			@warning_ignore("integer_division")
			kind.most = maxi(kind.most, put.size() / 5)
		kinds.append(kind)


static func meshes_in(scene: PackedScene) -> Dictionary[String, Mesh]:
	var found: Dictionary[String, Mesh] = {}
	var root := scene.instantiate()
	for child: Node in root.find_children("*", "MeshInstance3D", true, false) + [root]:
		if child is MeshInstance3D:
			found[String(child.name)] = (child as MeshInstance3D).mesh
	root.free()
	return found


## x, side, up, turn and size, as the three rows of a transform.
static func _buffer(put: Array) -> PackedFloat32Array:
	var rows := PackedFloat32Array()
	@warning_ignore("integer_division")
	var count := put.size() / 5
	rows.resize(count * STRIDE)
	for i in count:
		write(rows, i, Vector3(put[i * 5], put[i * 5 + 2], put[i * 5 + 1]), put[i * 5 + 3], put[i * 5 + 4])
	return rows


static func write(rows: PackedFloat32Array, i: int, at: Vector3, turn: float, size: float) -> void:
	var c := cos(turn) * size
	var s := sin(turn) * size
	var k := i * STRIDE
	rows[k] = c
	rows[k + 2] = s
	rows[k + 3] = at.x
	rows[k + 5] = size
	rows[k + 7] = at.y
	rows[k + 8] = -s
	rows[k + 10] = c
	rows[k + 11] = at.z
