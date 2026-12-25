class_name HeroBody
extends Node3D
## Him: a pose in, a man out. Used on the road (HeroView) and on the Looks page
## (LookMirror), so that both are the same person in the same clothes.
##
## He is rigid parts on a skeleton. All of them, and every piece of gear he has
## on, are put together into ONE mesh when he changes clothes (tools/blender/
## make_gear.py made the pieces), so he costs two draws whatever he wears: him,
## and the dark line round him. Bones have no parents: pose() works out where
## each one is from a HeroMoves pose, two-bone limbs and all.
##
## His own space: he stands at the origin and faces +X, his right hand is at +Z.

enum {
	HIPS, CHEST, HEAD, R_UPPER, R_FORE, R_HAND, L_UPPER, L_FORE, L_HAND,
	R_THIGH, R_SHIN, R_FOOT, L_THIGH, L_SHIN, L_FOOT, WEAPON, CAPE,
}
const CAPE_BONES := 5
const BONES := CAPE + CAPE_BONES

# --- his measurements in metres. The same numbers are in gear_shapes.py.
const TORSO := 0.480
const NECK := 0.330
const SHOULDER := 0.245
const HIP := 0.115
const UPPER_ARM := 0.270
const FOREARM := 0.260
const THIGH := 0.360
const SHIN := 0.340
const ANKLE := 0.100
const TOE := 0.130
const HIP_UP := THIGH + SHIN + ANKLE
const CAPE_LONG := 1.06

const HERE := "res://assets/models/hero/"
const GEAR := "res://assets/models/gear/"
## How far up from his fist each weapon reaches, and the colour it leaves in the air.
const REACHES: Array[float] = [1.04, 1.12, 1.16, 1.50, 1.36, 1.42, 1.50, 1.62]
const TRAILS: Array[Color] = [
	Color("#ffe9b8"), Color("#e8e2d4"), Color("#bfe0ff"), Color("#7fe3ff"), Color("#ff9a5a"),
	Color("#a9a4ff"), Color("#ff6a2c"), Color("#ffd23e")]

## His head, and whatever is on it, this much larger than life.
const HEADY := 1.14

## Who he becomes on a path (tools/blender/make_characters.py): how large he is, how
## large his head is on that, how far what he hits with reaches, and its colour.
const PATHS := "res://assets/models/paths/"
const FORMS: Dictionary = {
	"frankenstein": {"size": 1.24, "heady": 0.94, "reach": 0.34, "trail": Color("#7fe0ff"), "ring": Color("#6fe6ff")},
	"vampire": {"size": 1.03, "heady": 1.08, "reach": 0.62, "trail": Color("#ff3048"), "ring": Color(0, 0, 0, 0)},
	"werewolf": {"size": 1.06, "heady": 1.08, "reach": 0.55, "trail": Color("#ffb45a"), "ring": Color(0, 0, 0, 0)},
	"werewolf_beast": {"size": 1.34, "heady": 1.06, "reach": 0.66, "trail": Color("#ffd08a"), "ring": Color(0, 0, 0, 0)},
	"necromancer": {"size": 1.04, "heady": 1.06, "reach": 1.42, "trail": Color("#7dff6a"), "ring": Color(0, 0, 0, 0)},
	"reaper": {"size": 1.10, "heady": 1.05, "reach": 1.40, "trail": Color("#a8dcff"), "ring": Color(0, 0, 0, 0)},
}

## Marks in a corner's UV, for the shader: x is how much of the dye it takes (the
## cloth of his own clothes), y how much it heats up with Heavy Hands.
const PLAIN := Vector2(0.0, 0.0)
const HOT := Vector2(0.0, 1.0)

static var _pieces: Dictionary = {}

var skeleton: Skeleton3D
var shape: MeshInstance3D
var paint: ShaderMaterial
var outline: ShaderMaterial
## Where everything is now, in his own space.
var bones: Array[Transform3D] = []
## The pose that was last put on him.
var now := HeroMoves.blank()
var reach: float = 1.0
var trail_colour := Color.WHITE
var ring_colour := Color(0, 0, 0, 0)
## Slot -> look, to dress him in something he does not have. For the title.
var pretend: Dictionary = {}
## A form to show whatever he is: one of FORMS, or "man" for himself.
var pretend_form: String = ""
## What he looks like now, one of FORMS or "", and how large that is.
var form: String = ""
var large: float = 1.0
var _heady: float = HEADY

var _wearing: String = "nothing yet"
var _rainbow: bool = false
# --- the cape: where its joints are, in the world, and where they were
var _cloth := PackedVector3Array()
var _cloth_was := PackedVector3Array()
var _caped: bool = false
var _flap: float = 0.0


func _init() -> void:
	# Something to swing from, should the first blow come before the first frame.
	HeroMoves.guard(0.0, now)


func _ready() -> void:
	skeleton = Skeleton3D.new()
	add_child(skeleton)
	var skin := Skin.new()
	for i in BONES:
		skeleton.add_bone("b%d" % i)
		var bind := Transform3D.IDENTITY
		if i >= CAPE:
			bind.origin.y = CAPE_LONG / CAPE_BONES * (i - CAPE)
		skin.add_bind(i, bind)
		bones.append(Transform3D.IDENTITY)
	paint = ShaderMaterial.new()
	paint.shader = load("res://resources/shaders/hero.gdshader") as Shader
	outline = ShaderMaterial.new()
	outline.shader = load("res://resources/shaders/hero_outline.gdshader") as Shader
	paint.next_pass = outline
	shape = MeshInstance3D.new()
	shape.skin = skin
	shape.material_override = paint
	# He flings his arms about; nobody should have to measure him for that.
	shape.custom_aabb = AABB(Vector3(-3.0, -1.0, -3.0), Vector3(6.0, 6.0, 6.0))
	skeleton.add_child(shape)
	shape.skeleton = shape.get_path_to(skeleton)
	_cloth.resize(CAPE_BONES + 1)
	_cloth_was.resize(CAPE_BONES + 1)
	dress()


## What the werewolf turns into, made ready a piece a frame: all of it at once is a
## twentieth of a second, in the middle of a fight.
const BEAST := PATHS + "werewolf_beast.glb"
var _ahead: Array = []
## Held, or it would be read from the disk again for every piece.
var _beast: PackedScene


func _look_ahead() -> void:
	if _pieces.has(BEAST + ":hips:false"):
		return
	ResourceLoader.load_threaded_request(BEAST)
	_ahead = [["hips", false], ["chest", false], ["head", false]]
	for part: String in ["upper_arm", "forearm", "hand", "thigh", "shin", "foot"]:
		_ahead.append_array([[part, false], [part, true]])


func _process(_delta: float) -> void:
	if not _ahead.is_empty() and ResourceLoader.load_threaded_get_status(BEAST) != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		if _beast == null:
			_beast = ResourceLoader.load_threaded_get(BEAST) as PackedScene
		var next: Array = _ahead.pop_back()
		_piece(BEAST, next[0], next[1])
	if _rainbow:
		paint.set_shader_parameter("skin", Cosmetics.outfit_colour())


# ------------------------------------------------------------------ clothes

## Put on what he has bought, or the looks chosen over it. Cheap to call when
## nothing has changed.
func dress() -> void:
	var shape_of := _form_now()
	if not shape_of.is_empty():
		_become(shape_of)
		return
	form = ""
	large = 1.0
	_heady = HEADY
	var looks := {}
	for one: Dictionary in Content.slots:
		var slot := String(one["id"])
		looks[slot] = int(pretend[slot]) if pretend.has(slot) \
			else clampi(int(Hero.gear[slot].get("look", 0)), 0, 7) if Hero.gear.has(slot) else -1
	var hat := Cosmetics.hat_picture()
	var cloth := Cosmetics.cape_colours()
	var arms := Cosmetics.arm_colours()
	var costume := Cosmetics.wears_costume()
	var wanted := str(looks, hat, cloth, arms, costume)
	var weapon := int(looks["weapon"])
	var chosen := Cosmetics.trail_colour()
	trail_colour = chosen if chosen.a > 0.0 else TRAILS[maxi(weapon, 0)]
	paint.set_shader_parameter("skin", Cosmetics.outfit_colour())
	_rainbow = Cosmetics.outfit_is_rainbow()
	if wanted == _wearing:
		return
	_wearing = wanted
	reach = REACHES[weapon] if weapon >= 0 else 0.12
	ring_colour = Color(0, 0, 0, 0)

	var made := _Sewing.new()
	# Himself: his own clothes where they show, less of him where he is covered.
	var own := HERE + "body.glb"
	var armoured := int(looks["chest"]) >= 0 and not costume
	var covered := hat >= 0 and hat != HALO_HAT or hat < 0 and int(looks["helmet"]) >= 0
	var gloved := bool(arms["gloved"]) or int(looks["gloves"]) >= 0
	made.own(_piece(own, "hips"), HIPS)
	made.own(_piece(own, "chest_under" if armoured else "chest"), CHEST)
	made.own(_piece(own, "head_under" if covered else "head"), HEAD)
	for pair: Array in [
		["upper_arm_under" if armoured else "upper_arm", R_UPPER, L_UPPER],
		["forearm", R_FORE, L_FORE], ["" if gloved else "hand", R_HAND, L_HAND],
		["thigh", R_THIGH, L_THIGH], ["shin", R_SHIN, L_SHIN],
		["foot_under" if int(looks["boots"]) >= 0 else "foot", R_FOOT, L_FOOT]]:
		if not String(pair[0]).is_empty():
			made.own(_piece(own, pair[0]), pair[1])
			made.own(_piece(own, pair[0], true), pair[2])

	if weapon >= 0:
		made.add(_piece(GEAR + "weapon_%d.glb" % weapon, "weapon"), WEAPON, HOT)
	if hat >= 0:
		made.add(_piece(HERE + "hat_%d.glb" % hat, "head"), HEAD, PLAIN)
	elif int(looks["helmet"]) >= 0:
		made.add(_piece(GEAR + "helmet_%d.glb" % looks["helmet"], "head"), HEAD, PLAIN)
	if int(looks["chest"]) >= 0 and not costume:
		var from := GEAR + "chest_%d.glb" % looks["chest"]
		made.add(_piece(from, "chest"), CHEST, PLAIN)
		made.pair(from, "upper_arm", R_UPPER, L_UPPER, PLAIN)
	if int(looks["legs"]) >= 0 and not costume:
		var from := GEAR + "legs_%d.glb" % looks["legs"]
		made.pair(from, "thigh", R_THIGH, L_THIGH, PLAIN)
		made.pair(from, "shin", R_SHIN, L_SHIN, PLAIN)
	if bool(arms["gloved"]):
		made.pair(GEAR + "gloves_1.glb", "hand", R_HAND, L_HAND, HOT, arms["glove"], arms["glove"])
	elif int(looks["gloves"]) >= 0:
		made.pair(GEAR + "gloves_%d.glb" % looks["gloves"], "hand", R_HAND, L_HAND, HOT)
	if int(looks["boots"]) >= 0:
		var from := GEAR + "boots_%d.glb" % looks["boots"]
		made.add(_piece(from, "foot"), R_FOOT, PLAIN)
		if int(looks["boots"]) == 0:
			made.add(_piece(from, "left_foot"), L_FOOT, PLAIN)
		else:
			made.add(_piece(from, "foot", true), L_FOOT, PLAIN)
	if int(looks["ring"]) >= 0:
		made.add(_piece(GEAR + "ring_%d.glb" % looks["ring"], "left_hand", true), L_HAND, PLAIN)
		ring_colour = RINGS[int(looks["ring"])]
	_caped = true
	if not cloth.is_empty():
		made.add_cape(_piece(HERE + "cape.glb", "cape"), cloth[0], cloth[1])
	elif int(looks["cape"]) >= 0:
		made.add_cape(_piece(GEAR + "cape_%d.glb" % looks["cape"], "cape"))
	else:
		_caped = false
	shape.mesh = made.finish()


## What he looks like: the character of his path, unless he would rather be a man in
## his gear; and the werewolf, for as long as it has him.
func _form_now() -> String:
	if pretend_form == "man" or not pretend.is_empty() and pretend_form.is_empty():
		return ""
	if not pretend_form.is_empty():
		return pretend_form
	if Hero.path.is_empty() or not Hero.path_face:
		return ""
	return "werewolf_beast" if Hero.path == "werewolf" and Hero.active.has("beast") else Hero.path


func _become(which: String) -> void:
	var how: Dictionary = FORMS[which]
	var chosen := Cosmetics.trail_colour()
	trail_colour = chosen if chosen.a > 0.0 else how["trail"]
	_rainbow = false
	if _wearing == which:
		return
	_wearing = which
	form = which
	if which == "werewolf":
		_look_ahead()
	large = float(how["size"])
	_heady = float(how["heady"])
	reach = float(how["reach"])
	ring_colour = how["ring"]
	var made := _Sewing.new()
	var from := PATHS + which + ".glb"
	made.add(_piece(from, "hips"), HIPS, PLAIN)
	made.add(_piece(from, "chest"), CHEST, PLAIN)
	made.add(_piece(from, "head"), HEAD, PLAIN)
	var uneven := which == "frankenstein"
	for pair: Array in [["upper_arm", R_UPPER, L_UPPER], ["forearm", R_FORE, L_FORE], ["hand", R_HAND, L_HAND],
			["thigh", R_THIGH, L_THIGH], ["shin", R_SHIN, L_SHIN], ["foot", R_FOOT, L_FOOT]]:
		var mark := HOT if pair[0] == "hand" else PLAIN
		made.add(_piece(from, pair[0]), pair[1], mark)
		made.add(_piece(from, ("left_" if uneven and pair[1] <= R_HAND else "") + String(pair[0]), true), pair[2], mark)
	_caped = which in ["vampire", "necromancer", "reaper"]
	if which in ["necromancer", "reaper"]:
		made.add(_piece(from, "weapon"), WEAPON, HOT)
	if _caped:
		made.add_cape(_piece(from, "cape"))
	shape.mesh = made.finish()


## The one hat that leaves his hair alone.
const HALO_HAT := 7
const RINGS: Array[Color] = [
	Color("#e8c67c"), Color("#ffb07a"), Color("#f4f8ff"), Color("#ffe07a"), Color("#ff5a74"),
	Color("#b9c4ff"), Color("#ff9a30"), Color("#fff2a8")]


## One mesh out of a file, as [points, normals, colours, corners], turned over
## for his left side if asked. Kept, because he changes clothes often.
static func _piece(path: String, called: String, left: bool = false) -> Array:
	var id := "%s:%s:%s" % [path, called, left]
	if _pieces.has(id):
		return _pieces[id]
	var found: Array = []
	var scene := load(path) as PackedScene
	if scene != null:
		var root := scene.instantiate()
		var node := root.find_child(called, true, false) as MeshInstance3D
		if node == null and root is MeshInstance3D:
			node = root as MeshInstance3D
		if node != null:
			var arrays := node.mesh.surface_get_arrays(0)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			var corners: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			if left:
				var over := Transform3D(Basis.from_scale(Vector3(1.0, 1.0, -1.0)), Vector3.ZERO)
				points = over * points
				normals = over * normals
				corners.reverse()  # Or he would be inside out.
			found = [points, normals, arrays[Mesh.ARRAY_COLOR], corners, _swell(points, normals)]
		root.free()
	if found.is_empty():
		push_error("HeroBody: no '%s' in %s" % [called, path])
	_pieces[id] = found
	return found


## Which way each corner goes when he is blown up for the line round him. Flat
## faces share no corners, so their own normals would tear him open.
static func _swell(points: PackedVector3Array, normals: PackedVector3Array) -> PackedFloat32Array:
	var sums := {}
	for i in points.size():
		var at := points[i].snappedf(0.002)
		sums[at] = (sums.get(at, Vector3.ZERO) as Vector3) + normals[i]
	var out := PackedFloat32Array()
	out.resize(points.size() * 4)
	for i in points.size():
		var way := (sums[points[i].snappedf(0.002)] as Vector3).normalized()
		out[i * 4] = way.x
		out[i * 4 + 1] = way.y
		out[i * 4 + 2] = way.z
		out[i * 4 + 3] = 1.0
	return out


## Sews pieces into one mesh.
class _Sewing:
	extends RefCounted

	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colours := PackedColorArray()
	var marks := PackedVector2Array()
	var tangents := PackedFloat32Array()
	var corners := PackedInt32Array()
	var which := PackedInt32Array()
	var weights := PackedFloat32Array()

	func pair(
		path: String, called: String, right: int, left: int, mark: Vector2,
		dye := Color(0, 0, 0, 0), lining := Color(0, 0, 0, 0)
	) -> void:
		add(HeroBody._piece(path, called), right, mark, dye, lining)
		add(HeroBody._piece(path, called, true), left, mark, dye, lining)

	## A piece of himself. Its greys are cloth and take the dye; skin, hair and
	## leather keep their colours. His hands heat up.
	func own(piece: Array, bone: int) -> void:
		var first := points.size()
		add(piece, bone, HOT if bone == R_HAND or bone == L_HAND else PLAIN)
		for i in range(first, points.size()):
			var c := colours[i]
			if absf(c.r - c.g) < 0.004 and absf(c.g - c.b) < 0.004:
				marks[i].x = 1.0

	func add(
		piece: Array, bone: int, mark: Vector2,
		dye := Color(0, 0, 0, 0), lining := Color(0, 0, 0, 0)
	) -> void:
		if piece.is_empty():
			return
		var count := (piece[0] as PackedVector3Array).size()
		_lay(piece, count, mark, dye, lining)
		var mine := PackedInt32Array()
		mine.resize(count * 4)
		mine.fill(bone)
		which.append_array(mine)
		var full := PackedFloat32Array()
		full.resize(count * 4)
		for i in count:
			full[i * 4] = 1.0
		weights.append_array(full)

	## Cloth bends, so each corner hangs between two bones.
	func add_cape(piece: Array, dye := Color(0, 0, 0, 0), lining := Color(0, 0, 0, 0)) -> void:
		if piece.is_empty():
			return
		var cloth: PackedVector3Array = piece[0]
		_lay(piece, cloth.size(), PLAIN, dye, lining)
		for point: Vector3 in cloth:
			var down := clampf(-point.y / CAPE_LONG * CAPE_BONES - 0.5, 0.0, CAPE_BONES - 1.001)
			var first := int(down)
			which.append_array([CAPE + first, CAPE + first + 1, 0, 0])
			weights.append_array([1.0 - (down - first), down - first, 0.0, 0.0])

	func _lay(piece: Array, count: int, mark: Vector2, dye: Color, lining: Color) -> void:
		var first := points.size()
		points.append_array(piece[0])
		normals.append_array(piece[1])
		tangents.append_array(piece[4])
		if dye.a > 0.0:
			# White takes the colour, grey the colour of the lining.
			var light := dye.srgb_to_linear()
			var dark := lining.srgb_to_linear()
			for old: Color in piece[2]:
				var white := smoothstep(0.35, 0.60, old.r)
				var shade := lerpf(1.0, 0.82, clampf((0.95 - old.r) * 4.0, 0.0, 1.0) * white)
				colours.append(dark.lerp(light, white) * Color(shade, shade, shade))
		else:
			colours.append_array(piece[2])
		var same := PackedVector2Array()
		same.resize(count)
		same.fill(mark)
		marks.append_array(same)
		for corner: int in piece[3]:
			corners.append(first + corner)

	func finish() -> ArrayMesh:
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = points
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_TANGENT] = tangents
		arrays[Mesh.ARRAY_COLOR] = colours
		arrays[Mesh.ARRAY_TEX_UV] = marks
		arrays[Mesh.ARRAY_INDEX] = corners
		arrays[Mesh.ARRAY_BONES] = which
		arrays[Mesh.ARRAY_WEIGHTS] = weights
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		return mesh


# -------------------------------------------------------------------- bones

static func _turned(yaw: float, lean: float, roll: float) -> Basis:
	return Basis(Vector3.UP, deg_to_rad(yaw)) * Basis(Vector3.BACK, -deg_to_rad(lean)) \
		* Basis(Vector3.RIGHT, deg_to_rad(roll))


## Where the weapon is held, pointing up its blade, for any pose. The trail asks
## for places between two frames, so this does no more than it must.
static func weapon_at(pose: PackedFloat32Array) -> Transform3D:
	var chest := _turned(pose[HeroMoves.YAW], pose[HeroMoves.LEAN], pose[HeroMoves.ROLL])
	var middle := Vector3(pose[HeroMoves.HX], HIP_UP + pose[HeroMoves.HY], pose[HeroMoves.HZ]) \
		+ chest.y * TORSO
	var hand := middle + Vector3(pose[HeroMoves.RX], pose[HeroMoves.RY], pose[HeroMoves.RZ])
	var from := middle + chest.z * SHOULDER
	hand = from + (hand - from).limit_length((UPPER_ARM + FOREARM) * 0.99)
	var hold := Basis(Vector3.UP, deg_to_rad(pose[HeroMoves.WY])) \
		* Basis(Vector3.BACK, deg_to_rad(pose[HeroMoves.WP] - 90.0)) \
		* Basis(Vector3.UP, deg_to_rad(pose[HeroMoves.WT]))
	return whole(pose) * Transform3D(hold, hand)


## The same for a bare hand, right or left: from his fist, away from his shoulder.
static func hand_at(pose: PackedFloat32Array, left: bool) -> Transform3D:
	var chest := _turned(pose[HeroMoves.YAW], pose[HeroMoves.LEAN], pose[HeroMoves.ROLL])
	var middle := Vector3(pose[HeroMoves.HX], HIP_UP + pose[HeroMoves.HY], pose[HeroMoves.HZ]) + chest.y * TORSO
	var first := HeroMoves.LX if left else HeroMoves.RX
	var from := middle + chest.z * (-SHOULDER if left else SHOULDER)
	var hand := from + (middle + Vector3(pose[first], pose[first + 1], pose[first + 2]) - from).limit_length(
		(UPPER_ARM + FOREARM) * 0.99)
	var up := (hand - from).normalized()
	var side := up.cross(Vector3.UP if absf(up.y) < 0.9 else Vector3.RIGHT).normalized()
	return whole(pose) * Transform3D(Basis(side, up, side.cross(up)), hand)


## All of him, turned round and off the ground.
static func whole(pose: PackedFloat32Array) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(pose[HeroMoves.SPIN])),
		Vector3(0.0, pose[HeroMoves.LIFT], 0.0))


## Stand like `pose`. `wind` is the air going past him, in metres a second, in
## the world.
func stand(pose: PackedFloat32Array, delta: float, wind: Vector3) -> void:
	for i in HeroMoves.COUNT:
		now[i] = pose[i]
	var all := whole(pose)
	var hip := Vector3(pose[HeroMoves.HX], HIP_UP + pose[HeroMoves.HY], pose[HeroMoves.HZ])
	var hips := _turned(pose[HeroMoves.HYAW], pose[HeroMoves.LEAN] * 0.25, 0.0)
	var chest := _turned(pose[HeroMoves.YAW], pose[HeroMoves.LEAN], pose[HeroMoves.ROLL])
	var middle := hip + chest.y * TORSO
	_bone(HIPS, all, hips, hip)
	_bone(CHEST, all, chest, hip)
	# His head follows half of what his back does.
	var head := _turned(pose[HeroMoves.YAW] * 0.5 + pose[HeroMoves.LOOK],
		pose[HeroMoves.LEAN] * 0.45 + pose[HeroMoves.NOD], 0.0)
	_bone(HEAD, all, head.scaled(Vector3.ONE * _heady),
		middle + (chest.y * 0.5 + head.y * 0.5) * (NECK + 0.012))

	var fists := pose[HeroMoves.FISTS]
	var weapon := weapon_at(pose)
	var right := all.affine_inverse() * weapon.origin
	_arm(all, middle + chest.z * SHOULDER, right, 1.0, R_UPPER, chest, fists)
	var grow := pose[HeroMoves.GROW]
	bones[WEAPON] = Transform3D(weapon.basis.scaled_local(Vector3.ONE * grow), weapon.origin)
	var left := middle + Vector3(pose[HeroMoves.LX], pose[HeroMoves.LY], pose[HeroMoves.LZ])
	var two := pose[HeroMoves.TWO]
	if two > 0.0:
		left = left.lerp(right - all.basis.inverse() * weapon.basis.y * (0.17 if form.is_empty() else 0.36), two)
	_arm(all, middle - chest.z * SHOULDER, left, -1.0, L_UPPER, chest, fists)

	_leg(all, hip + hips.z * HIP, HeroMoves.RFX, pose, R_THIGH, hips)
	_leg(all, hip - hips.z * HIP, HeroMoves.LFX, pose, L_THIGH, hips)
	if _caped:
		_hang(all, middle, chest, delta, wind)
	for i in (BONES if _caped else CAPE):
		skeleton.set_bone_pose(i, bones[i])


func _bone(bone: int, all: Transform3D, turn: Basis, at: Vector3) -> void:
	bones[bone] = all * Transform3D(turn, at)


## Where the middle joint of a limb goes. `pole` is the way it should point.
static func _bend(root: Vector3, end: Vector3, first: float, second: float, pole: Vector3) -> Vector3:
	var line := end - root
	var long := clampf(line.length(), absf(first - second) + 0.001, first + second - 0.001)
	var way := line.normalized()
	var along := (long * long + first * first - second * second) / (2.0 * long)
	var out := sqrt(maxf(first * first - along * along, 0.0))
	return root + way * along + (pole - way * pole.dot(way)).normalized() * out


## A bone hanging from `from` to `to`, its front towards `front`.
static func _along(from: Vector3, to: Vector3, front: Vector3) -> Basis:
	var up := (from - to).normalized()
	var ahead := (front - up * front.dot(up)).normalized()
	return Basis(ahead, up, ahead.cross(up))


func _arm(
	all: Transform3D, shoulder: Vector3, wanted: Vector3, side: float, first: int,
	chest: Basis, fists: float
) -> void:
	var hand := shoulder + (wanted - shoulder).limit_length((UPPER_ARM + FOREARM) * 0.99)
	# Elbows down, back and out; with his hand over his head, out and forward.
	var high := clampf((hand.y - shoulder.y) * 2.0, -1.0, 1.0)
	var pole := chest * Vector3(lerpf(-0.65, 0.25, maxf(high, 0.0)), -0.75, side * 0.65)
	var elbow := _bend(shoulder, hand, UPPER_ARM, FOREARM, pole)
	# The front of an arm is the side away from its elbow.
	_bone(first, all, _along(shoulder, elbow, -pole), shoulder)
	var fore := _along(elbow, hand, -pole)
	_bone(first + 1, all, fore, elbow)
	_bone(first + 2, all, fore.scaled_local(Vector3.ONE * fists), hand)


func _leg(
	all: Transform3D, hip: Vector3, foot: int, pose: PackedFloat32Array, first: int, hips: Basis
) -> void:
	var ball := Vector3(pose[foot], pose[foot + 1] + ANKLE, pose[foot + 2])
	var tilt := Basis(Vector3.UP, deg_to_rad(pose[HeroMoves.HYAW] * 0.4)) \
		* Basis(Vector3.BACK, -deg_to_rad(pose[foot + 3]))
	var ankle := ball - tilt.x * TOE
	ankle = hip + (ankle - hip).limit_length((THIGH + SHIN) * 0.995)
	var pole := hips * Vector3(1.0, 0.15, 0.10 * signf(pose[foot + 2]))
	var knee := _bend(hip, ankle, THIGH, SHIN, pole)
	_bone(first, all, _along(hip, knee, pole), hip)
	_bone(first + 1, all, _along(knee, ankle, pole), knee)
	_bone(first + 2, all, tilt, ankle)


## The cape is a chain hung from the back of his neck: it falls, the air drags
## it, and it may not go through him or through the road.
func _hang(all: Transform3D, middle: Vector3, chest: Basis, delta: float, wind: Vector3) -> void:
	var mine := global_transform
	var root := mine * (all * (middle + chest * Vector3(-0.085, 0.0, 0.0)))
	var back := mine.basis * (all.basis * -chest.x)
	var link := CAPE_LONG / CAPE_BONES
	_flap = fposmod(_flap + delta * (3.0 + wind.length() * 1.6), TAU * 50.0)
	if _cloth[0].distance_squared_to(root) > 9.0:
		for i in CAPE_BONES + 1:  # He was put somewhere else.
			_cloth[i] = root + Vector3.DOWN * link * i + back * 0.04 * i
			_cloth_was[i] = _cloth[i]
	var dt := clampf(delta, 0.001, 0.033)
	var step := root - _cloth[0]
	_cloth[0] = root
	_cloth_was[0] = root
	var right := back.cross(Vector3.UP)
	var blow := wind.length()
	var low := lerpf(0.60, 0.10, smoothstep(1.0, 12.0, blow))
	for i in range(1, CAPE_BONES + 1):
		# Mostly carried along with him; the air does the rest.
		var here := _cloth[i] + step * 0.86
		var was := _cloth_was[i] + step * 0.86
		var down := float(i) / CAPE_BONES
		var push := Vector3.DOWN * 19.0 + wind * 3.1 * (0.6 + 0.4 * down)
		push += Vector3.UP * sin(_flap - i * 1.15) * (1.0 + blow * 0.95) * down
		push += right * sin(_flap * 0.63 - i * 0.9) * (0.6 + blow * 0.35) * down
		var drag := exp(-5.0 * dt)
		_cloth_was[i] = here
		_cloth[i] = here + (here - was) * drag + push * dt * dt
	for _turn in 3:
		for i in range(1, CAPE_BONES + 1):
			var out := (_cloth[i] - root).dot(back)
			var least := 0.05 + 0.045 * i
			if out < least:
				_cloth[i] += back * (least - out)
			var gap := _cloth[i] - _cloth[i - 1]
			_cloth[i] = _cloth[i - 1] + gap.normalized() * link
			# Cloth this heavy never flies over his head.
			_cloth[i].y = clampf(_cloth[i].y, mine.origin.y + 0.06, root.y - link * i * low)
	var home := mine.affine_inverse()
	for i in CAPE_BONES:
		var a := home * _cloth[i]
		var b := home * _cloth[i + 1]
		bones[CAPE + i] = Transform3D(_along(a, b, all.basis * chest.x), a)


# -------------------------------------------------------------------- looks

## Something he is under: a colour along his edges. Clear for nothing.
func halo(colour: Color) -> void:
	paint.set_shader_parameter("halo", colour)


## How hot his hands and his weapon are, 0 to 1.
func heat(amount: float) -> void:
	paint.set_shader_parameter("heat", amount)
