class_name LandWeather
extends CanvasLayer
## What is in the air: rain, snow, ice dust, blown grit, pollen, and what the
## kind of world adds. Only to look at.
##
## Everything that falls is one mesh of little squares moved about by
## weather.gdshader, so a sheet of it is one draw call and no work each frame,
## it is already falling on the first frame, and it fills any shape of screen.
## No land has more than three sheets, and no world adds more than two.

## The area the counts below are for, in pixels of a phone's screen.
const REFERENCE_AREA := 500.0 * 900.0
## Squares in the mesh: the most any one sheet can show. A wide desktop window
## has three times the area and does not need three times everything.
const MOST := 640
## Seconds to fade from one zone's weather into the next.
const FADE_SECONDS := 1.6

## The sheets of each zone, farthest first.
##   count    on an upright phone, at full detail
##   shape    as weather.gdshader numbers them
##   size     the farthest and the nearest, in pixels
##   stretch  how many times longer than wide
##   fall     pixels a second, of the nearest
##   wind     how much of that a gust adds to
const FLAKE := 0
const STREAK := 1
const GLITTER := 2
const PETAL := 3
const MOTE := 4
const SHEETS: Dictionary = {
	"meadow": [
		{"count": 38, "shape": MOTE, "colour": Color(1.0, 0.95, 0.70, 0.78),
			"size": Vector2(5, 12), "fall": Vector2(13, -7), "sway": 30.0},
		{"count": 5, "shape": PETAL, "colour": Color(1.0, 0.90, 0.92, 0.92),
			"size": Vector2(6, 11), "fall": Vector2(38, 30), "sway": 34.0, "spin": 1.5},
	],
	"forest": [
		{"count": 130, "shape": STREAK, "colour": Color(0.80, 0.90, 0.95, 0.54),
			"size": Vector2(1.6, 2.6), "stretch": 26.0, "fall": Vector2(-190, 1020)},
		{"count": 34, "shape": STREAK, "colour": Color(0.88, 0.95, 1.0, 0.42),
			"size": Vector2(1.8, 3.4), "stretch": 40.0, "fall": Vector2(-230, 1420)},
	],
	"cliffs": [
		{"count": 15, "shape": STREAK, "colour": Color(1.0, 0.92, 0.76, 0.26),
			"size": Vector2(2.0, 3.4), "stretch": 56.0, "fall": Vector2(-340, 74)},
		{"count": 30, "shape": FLAKE, "colour": Color(0.93, 0.83, 0.66, 0.62),
			"size": Vector2(2.2, 5.0), "fall": Vector2(-210, 46), "sway": 16.0, "spin": 3.0},
	],
	"snowline": [
		{"count": 95, "shape": FLAKE, "colour": Color(1.0, 1.0, 1.0, 0.94),
			"size": Vector2(3.4, 11.5), "fall": Vector2(-34, 92), "sway": 26.0, "spin": 0.9},
	],
	"glacier": [
		{"count": 90, "shape": GLITTER, "colour": Color(0.92, 1.0, 1.0, 1.0),
			"size": Vector2(6, 17), "fall": Vector2(-16, 24), "sway": 12.0, "twinkle": 1.0},
		{"count": 22, "shape": FLAKE, "colour": Color(1.0, 1.0, 1.0, 0.75),
			"size": Vector2(2.4, 5.5), "fall": Vector2(-40, 60), "sway": 18.0, "spin": 1.0},
	],
	"storm": [
		{"count": 85, "shape": STREAK, "colour": Color(0.90, 0.94, 1.0, 0.80),
			"size": Vector2(2.6, 5.4), "stretch": 6.5, "fall": Vector2(-980, 360)},
		{"count": 44, "shape": FLAKE, "colour": Color(0.95, 0.97, 1.0, 0.88),
			"size": Vector2(3.0, 9.5), "fall": Vector2(-640, 270), "sway": 22.0, "spin": 2.4},
		{"count": 13, "shape": STREAK, "colour": Color(0.78, 0.85, 0.95, 0.26),
			"size": Vector2(2.4, 4.4), "stretch": 84.0, "fall": Vector2(-1700, 400)},
	],
	"clouds": [
		{"count": 30, "shape": MOTE, "colour": Color(1.0, 0.93, 0.74, 0.78),
			"size": Vector2(5, 12), "fall": Vector2(-11, -6), "sway": 34.0},
	],
	"space": [
		{"count": 26, "shape": MOTE, "colour": Color(0.72, 0.78, 1.0, 0.55),
			"size": Vector2(3.0, 7.0), "fall": Vector2(-7, 3), "sway": 8.0},
	],
}

## What a kind of world adds, over any land's own.
const TOUCHES: Dictionary = {
	"leaves": [
		{"count": 22, "shape": PETAL, "colour": Color(0.46, 0.24, 0.12, 0.95),
			"size": Vector2(8, 15), "fall": Vector2(-60, 74), "sway": 44.0, "spin": 1.7},
		{"count": 14, "shape": PETAL, "colour": Color(0.36, 0.26, 0.16, 0.95),
			"size": Vector2(7, 13), "fall": Vector2(-72, 62), "sway": 50.0, "spin": 2.1},
	],
	"fireflies": [
		{"count": 34, "shape": MOTE, "colour": Color(0.55, 1.0, 0.78, 1.0),
			"size": Vector2(9, 19), "fall": Vector2(7, -6), "sway": 46.0, "twinkle": 0.85},
	],
	"petals": [
		{"count": 26, "shape": PETAL, "colour": Color(0.55, 0.06, 0.09, 0.95),
			"size": Vector2(7, 14), "fall": Vector2(-38, 46), "sway": 40.0, "spin": 1.5},
		{"count": 24, "shape": GLITTER, "colour": Color(1.0, 0.35, 0.28, 1.0),
			"size": Vector2(6, 14), "fall": Vector2(-6, 12), "sway": 14.0, "twinkle": 1.0},
	],
	"embers": [
		{"count": 32, "shape": MOTE, "colour": Color(1.0, 0.52, 0.18, 1.0),
			"size": Vector2(6, 14), "fall": Vector2(-26, -66), "sway": 30.0, "twinkle": 0.5},
		{"count": 24, "shape": FLAKE, "colour": Color(0.62, 0.56, 0.56, 0.75),
			"size": Vector2(3, 8), "fall": Vector2(-30, 40), "sway": 24.0, "spin": 1.1},
	],
}

## Both in screen pixels. The second is how far the ground has slid by.
var view_size: Vector2 = Vector2(500, 900)
var camera_at: Vector2 = Vector2.ZERO
## 0 still, 1 a gale: what the wind adds just now.
var gust: float = 0.0
## Metres a second he runs, and which way that is on the screen.
var speed: float = 0.0
var heading := Vector2(1.0, -0.6)
## Lines of wind going past when he runs flat out. Always there, mostly unseen.
var _rush: Sheet
const RUSH := {"count": 26, "shape": STREAK, "colour": Color(1.0, 1.0, 1.0, 0.30),
	"size": Vector2(1.6, 3.0), "stretch": 70.0, "fall": Vector2(0.001, 0.0)}

var _zone: int = -1
var _touch: String = ""
var _clock: float = 0.0
## What is up there, coming and going. Every one is made once, in _ready.
var _sheets: Array[Sheet] = []
var _started: bool = false


## One mesh, and the zone's sheet it is being at the moment.
class Sheet:
	extends Node2D

	var look: Dictionary = {}
	var zone: String = ""
	var leaving: bool = false
	var seen: float = 0.0
	var blown: Vector2 = Vector2.ZERO
	var mesh: ArrayMesh

	func _draw() -> void:
		# Its corners are only random numbers, so it has to be told where it is.
		RenderingServer.canvas_item_set_custom_rect(
			get_canvas_item(), true, Rect2(-1.0e6, -1.0e6, 2.0e6, 2.0e6))
		draw_mesh(mesh, null)

	func put(uniform: StringName, value: Variant) -> void:
		(material as ShaderMaterial).set_shader_parameter(uniform, value)

	func take(new_look: Dictionary, new_zone: String) -> void:
		look = new_look
		zone = new_zone
		leaving = false
		seen = 0.0
		var fall: Vector2 = look["fall"]
		put(&"shape", look["shape"])
		put(&"tint", look["colour"])
		put(&"size", look["size"])
		put(&"stretch", look.get("stretch", 1.0))
		put(&"sway", look.get("sway", 0.0))
		put(&"spin", look.get("spin", 0.0))
		put(&"twinkle", look.get("twinkle", 0.0))
		put(&"heading", fall.normalized())


func _ready() -> void:
	layer = -1
	var mesh := _build_mesh()
	var shader := load("res://resources/shaders/weather.gdshader") as Shader
	# Five coming and four going, and the wind of running.
	for i in 10:
		var one := Sheet.new()
		one.name = "Sheet%d" % i
		one.mesh = mesh
		one.material = ShaderMaterial.new()
		(one.material as ShaderMaterial).shader = shader
		one.visible = false
		add_child(one)
		if i < 9:
			_sheets.append(one)
		else:
			_rush = one
	_rush.take(RUSH, "rush")


## Two random numbers where the place would be and four where the colour would;
## the shader explains why.
static func _build_mesh() -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4711
	var points := PackedVector2Array()
	var corners := PackedVector2Array()
	var more := PackedColorArray()
	var order := PackedInt32Array()
	for i in MOST:
		var seed_ := Vector2(rng.randf(), rng.randf())
		var four := Color(
			rng.randf(), rng.randf(), rng.randf(), (i + 0.5) / float(MOST))
		for corner: Vector2 in [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN]:
			points.append(seed_)
			corners.append(corner)
			more.append(four)
		var first := i * 4
		order.append_array([first, first + 1, first + 2, first, first + 2, first + 3])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = corners
	arrays[Mesh.ARRAY_COLOR] = more
	arrays[Mesh.ARRAY_INDEX] = order
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(
		Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_FLAG_USE_2D_VERTICES)
	return mesh


## The air of this land, in this kind of world. Called every frame.
func take(zone: int, theme: Dictionary) -> void:
	var touch := String(theme.get("weather", ""))
	if zone == _zone and touch == _touch:
		return
	_zone = zone
	_touch = touch
	for one: Sheet in _sheets:
		one.leaving = one.leaving or one.seen > 0.0
	var id := String(ZoneManager.zone(zone)["id"])
	for look: Dictionary in SHEETS.get(id, []) + TOUCHES.get(touch, []):
		_spare_sheet().take(look, id)
	if not _started:
		# It has been snowing all along.
		_started = true
		for one: Sheet in _sheets:
			one.seen = 0.0 if one.look.is_empty() else 1.0


## One that is not in use, or the one nearest to being gone.
func _spare_sheet() -> Sheet:
	var best := _sheets[0]
	var least := INF
	for one: Sheet in _sheets:
		var busy := 0.0 if one.look.is_empty() else (one.seen if one.leaving else 10.0)
		if busy < least:
			least = busy
			best = one
	return best


## How many of one sheet there are, for this size of screen and setting.
func _count_of(look: Dictionary) -> int:
	return mini(roundi(float(look["count"]) * Settings.detail()
		* pow(view_size.x * view_size.y / REFERENCE_AREA, 0.85)), MOST)


func _process(delta: float) -> void:
	# Wrapped, because a float clock loses its small steps over a long session.
	_clock = fmod(_clock + delta, 3600.0)
	# Never quite steady.
	var breeze := 1.0 + 0.16 * sin(_clock * 0.7) + 0.10 * sin(_clock * 1.9) + gust * 0.9
	var larger := clampf(minf(view_size.x, view_size.y) / 640.0, 0.9, 1.35)
	for one: Sheet in _sheets:
		if one.look.is_empty():
			continue
		one.seen = move_toward(one.seen, 0.0 if one.leaving else 1.0, delta / FADE_SECONDS)
		if one.leaving and one.seen <= 0.0:
			one.look = {}
			one.visible = false
			continue
		one.visible = true
		var fall: Vector2 = one.look["fall"]
		one.blown += Vector2(fall.x * breeze, fall.y) * delta
		var size: Vector2 = one.look["size"]
		one.put(&"size", size * larger)
		one.put(&"view", view_size)
		one.put(&"camera", camera_at)
		one.put(&"blown", one.blown)
		one.put(&"clock", _clock)
		one.put(&"strength", one.seen)
		one.put(&"share", _count_of(one.look) / float(MOST))
	var rush := smoothstep(9.0, 20.0, speed) * (0.5 if LandAir.calm() else 1.0)
	_rush.visible = rush > 0.01
	if _rush.visible:
		_rush.put(&"heading", heading.normalized())
		_rush.put(&"view", view_size)
		_rush.put(&"camera", camera_at * 1.6)
		_rush.put(&"blown", Vector2.ZERO)
		_rush.put(&"clock", _clock)
		_rush.put(&"strength", rush)
		_rush.put(&"share", _count_of(RUSH) / float(MOST))
		_rush.put(&"size", (RUSH["size"] as Vector2) * larger)
