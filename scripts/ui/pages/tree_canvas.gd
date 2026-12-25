class_name TreeCanvas
extends Control
## The skill tree as a constellation that can be dragged about, pinched and
## wheeled. It shows and it says what was tapped; TreePage does the rest.
##
## Nearly all of it is drawn once, at one size, and then only moved and scaled:
## dragging costs nothing. What pulses is a layer whose brightness changes.

signal picked(id: String)
## It looks somewhere else, or from nearer or further.
signal moved

## How long one step of tree.json is on the drawing, before zooming.
const STEP := 100.0
const SMALL := 35.0
const BIG := 47.0
## The gates of the paths, with a portrait in each.
const GATE := 92.0
## And how much of the portrait.
const FACE := Rect2(0.2, 0.02, 0.6, 0.6)
const NEAREST := 1.25
## Further away than this a tap on a star only goes there: it is too small to
## have been meant.
const TOO_FAR := 0.22
## A finger may wander this far and still have meant to tap.
const WANDER := 10.0

var book := TreeBook.new()
var chosen: String = ""
## The way to the chosen node, through the ones he lacks.
var way: Array[String] = []
var zoom: float = 0.62
## The stars of the plan he follows, each with its place in it, from 1.
var plan: Dictionary = {}

var _look_at := Vector2.ZERO
var _sky: Node2D
var _links: Node2D
var _halos: Node2D
var _nodes: Node2D
var _route: Node2D
var _glow: GradientTexture2D
var _clock: float = 0.0
var _glide := Vector2.ZERO
var _flight: Tween
var _dragging: bool = false
var _moved: float = 0.0
var _fingers: Dictionary = {}  # index -> where
var _spread: float = 0.0


func _init() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	_glow = GradientTexture2D.new()
	_glow.fill = GradientTexture2D.FILL_RADIAL
	_glow.fill_from = Vector2(0.5, 0.5)
	_glow.fill_to = Vector2(0.5, 0.0)
	_glow.width = 64
	_glow.height = 64
	_glow.gradient = Gradient.new()
	_glow.gradient.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	_glow.gradient.colors = PackedColorArray([
		Color(1, 1, 1, 1), Color(1, 1, 1, 0.42), Color(1, 1, 1, 0)])
	_sky = _layer(_draw_sky)
	_links = _layer(_draw_links)
	_halos = _layer(_draw_halos)
	_route = _layer(_draw_route)
	_nodes = _layer(_draw_nodes)


func _layer(how: Callable) -> Node2D:
	var made := Node2D.new()
	made.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	made.draw.connect(how)
	add_child(made)
	return made


func _ready() -> void:
	resized.connect(_place)
	_place()


static func spot(id: String) -> Vector2:
	var data := Content.tree_node(id)
	return Vector2(float(data["x"]), float(data["y"])) * STEP


## The other tree, seen from where he left it.
func open_book(which: TreeBook, where: Vector2, how_near: float) -> void:
	book = which
	chosen = ""
	way.clear()
	_glide = Vector2.ZERO
	if _flight != null:
		_flight.kill()
	_look_at = where
	zoom = how_near
	_place()
	redraw()


func looks_at() -> Vector2:
	return _look_at


## Something has been learnt, or forgotten.
func redraw() -> void:
	for one: Node2D in [_links, _halos, _route, _nodes]:
		one.queue_redraw()


func choose(id: String, through: Array[String]) -> void:
	chosen = id
	way = through
	_route.queue_redraw()


# ------------------------------------------------------------------- moving

func furthest() -> float:
	return minf(size.x, size.y) / (STEP * book.reach() * 2.06)


func fly_to(where: Vector2, to_zoom: float = -1.0) -> void:
	if _flight != null:
		_flight.kill()
	_glide = Vector2.ZERO
	var goal := clampf(to_zoom if to_zoom > 0.0 else zoom, furthest(), NEAREST)
	_flight = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_flight.tween_method(_look, _look_at, where, 0.45)
	_flight.tween_method(_zoom_to, zoom, goal, 0.45)


## There, at once; nearer if it was further off than `least`.
func look_from(where: Vector2, least: float = -1.0) -> void:
	if _flight != null:
		_flight.kill()
	_glide = Vector2.ZERO
	zoom = maxf(zoom, least)
	_look(where)


func _look(where: Vector2) -> void:
	_look_at = where
	_place()


func _zoom_to(amount: float) -> void:
	zoom = amount
	_place()


func zoom_by(factor: float, about := Vector2(-1.0, -1.0)) -> void:
	if _flight != null:
		_flight.kill()
	var hold := size * 0.5 if about.x < 0.0 else about
	var under := _look_at + (hold - size * 0.5) / zoom
	zoom = clampf(zoom * factor, furthest(), NEAREST)
	_look_at = under - (hold - size * 0.5) / zoom
	_place()


func _place() -> void:
	if size.x < 8.0:
		return
	zoom = maxf(zoom, furthest())
	_look_at = _look_at.limit_length(book.reach() * STEP)
	for one: Node2D in [_links, _halos, _route, _nodes]:
		one.position = size * 0.5 - _look_at * zoom
		one.scale = Vector2(zoom, zoom)
	# The stars are further off, and move less.
	_sky.position = size * 0.5 - _look_at * zoom * 0.10
	_sky.scale = Vector2.ONE * lerpf(1.0, zoom, 0.3)
	moved.emit()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_clock += delta
	_halos.modulate.a = 0.62 + 0.38 * sin(_clock * 3.6)
	if not _dragging and _glide.length() > 6.0:
		_glide *= exp(-delta * 5.0)
		_look(_look_at - _glide * delta / zoom)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_fingers[event.index] = event.position
		else:
			_fingers.erase(event.index)
		_spread = _apart()
		if _fingers.size() >= 2:
			_dragging = false
		return
	if event is InputEventScreenDrag:
		_fingers[event.index] = event.position
		if _fingers.size() >= 2:
			var now := _apart()
			if _spread > 1.0:
				zoom_by(now / _spread, _between())
			_spread = now
			_moved = WANDER * 2.0
		return
	if event is InputEventMagnifyGesture:
		zoom_by(event.factor, event.position)
	elif event is InputEventPanGesture:
		_look(_look_at + event.delta * 12.0 / zoom)
	elif event is InputEventMouseButton:
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP:
				if event.pressed:
					zoom_by(1.12, event.position)
			MOUSE_BUTTON_WHEEL_DOWN:
				if event.pressed:
					zoom_by(1.0 / 1.12, event.position)
			MOUSE_BUTTON_LEFT:
				if event.pressed:
					_dragging = _fingers.size() < 2
					_moved = 0.0
					_glide = Vector2.ZERO
					if _flight != null:
						_flight.kill()
				else:
					_dragging = false
					if _moved < WANDER:
						_glide = Vector2.ZERO
						var where: Vector2 = _look_at + (event.position - size * 0.5) / zoom
						if zoom < TOO_FAR:
							fly_to(where, 0.5)
						else:
							picked.emit(_under(event.position))
		accept_event()
	elif event is InputEventMouseMotion and _dragging:
		_moved += event.relative.length()
		if _moved >= WANDER:
			_glide = _glide.lerp(event.relative / maxf(get_process_delta_time(), 0.004), 0.4)
			_look(_look_at - event.relative / zoom)


func _apart() -> float:
	var all := _fingers.values()
	return (all[0] as Vector2).distance_to(all[1]) if all.size() >= 2 else 0.0


func _between() -> Vector2:
	var all := _fingers.values()
	return ((all[0] as Vector2) + (all[1] as Vector2)) * 0.5


func looking_at() -> Rect2:
	return Rect2(_look_at - size * 0.5 / zoom, size / zoom)


## Who is under a finger. Generous: the nearest within reach, and reach is
## never less than a fingertip.
func _under(at: Vector2) -> String:
	var where := _look_at + (at - size * 0.5) / zoom
	var found := ""
	var least := maxf(54.0, 24.0 / zoom)
	for data: Dictionary in book.nodes():
		var far := where.distance_to(Vector2(float(data["x"]), float(data["y"])) * STEP)
		if data.has("gate"):
			far = maxf(far - GATE + BIG, 0.0)
		if far < least:
			least = far
			found = String(data["id"])
	return found


# ------------------------------------------------------------------ drawing

func _draw() -> void:
	var top := Color("#130e0f")
	var low := Color("#322527")
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0.0), size, Vector2(0.0, size.y)]),
		PackedColorArray([top, top, low, low]))


func _draw_sky() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for _i in 760:
		var at := Vector2(rng.randf_range(-1250, 1250), rng.randf_range(-1300, 1300))
		var r := rng.randf_range(1.0, 2.8)
		_sky.draw_rect(Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0),
			Color(1.0, 0.97, 0.9).lerp(Color(0.7, 0.8, 1.0), rng.randf()) * Color(1, 1, 1, rng.randf_range(0.3, 0.95)))


## How large a node is, from its middle.
static func radius(data: Dictionary) -> float:
	return GATE if data.has("gate") else BIG if data["big"] else SMALL


## Their names and colours, which way from the middle each of them lies, where its
## mist is and where its name.
func _arms() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if not book.auto:
		for arm: Dictionary in Content.tree_arms:
			found.append({"name": String(arm["name"]).to_upper(), "colour": Color(String(arm["colour"])),
				"turn": deg_to_rad(float(arm["turn"])), "at": Vector2(float(arm["x"]), float(arm["y"])) * STEP,
				"mist": Vector2(float(arm["mist"][0]), float(arm["mist"][1])) * STEP})
		return found
	var seen := {}
	for data: Dictionary in book.nodes():
		var arm := String(data["arm"])
		if arm.is_empty() or seen.has(arm):
			continue
		seen[arm] = true
		var out := Vector2.from_angle(deg_to_rad(60.0 * found.size() - 60.0))
		found.append({"name": arm.to_upper(), "colour": Color(String(data["colour"])), "turn": out.angle(),
			"at": out * 1010.0, "mist": out * 420.0})
	return found


## A line of large letters round `at`, along the way `turn` or across it, never on its head.
func _words(words: String, at: Vector2, lean: float, letters: int, colour: Color) -> void:
	if absf(wrapf(lean, -PI, PI)) > PI * 0.5 + 0.01:
		lean += PI
	_links.draw_set_transform(at, lean)
	var wide := UiTheme.heavy.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, letters).x
	_links.draw_string(UiTheme.heavy, Vector2(-wide * 0.5, letters * 0.35), words, HORIZONTAL_ALIGNMENT_LEFT, -1.0,
		letters, colour)
	_links.draw_set_transform(Vector2.ZERO)


## The lanes of the five paths: a long glow under each, and its name beyond the tip.
func _draw_lanes() -> void:
	if book.auto or not Hero.path_is_open():
		return
	for path: Dictionary in Content.paths:
		var turn := deg_to_rad(float(path["turn"]))
		var tip := float(path["tip"]) * STEP
		var colour := Color(String(path["colour"]))
		var on: bool = Hero.path == path["id"]
		_links.draw_set_transform(Vector2.ZERO, turn)
		_links.draw_texture_rect(_glow, Rect2(60.0, -330.0, tip + 240.0, 660.0), false, Color(colour, 0.55 if on else 0.30))
		_links.draw_set_transform(Vector2.ZERO)
		_words(String(path["name"]).to_upper(), Vector2.from_angle(turn) * (tip + 130.0 + String(path["name"]).length() * 34.0),
			turn, 96, Color(colour.lightened(0.35), 0.95 if on else 0.75))


func _draw_links() -> void:
	var font := UiTheme.heavy
	# A mist of its colour behind each constellation, and its name under it.
	for arm: Dictionary in _arms():
		var r := 700.0 if book.auto else 1500.0
		_links.draw_texture_rect(_glow, Rect2(arm["mist"] - Vector2(r, r), Vector2(r, r) * 2.0), false,
			Color(arm["colour"], 0.20))
	_draw_lanes()
	for group: Dictionary in book.groups():
		var at := Vector2(float(group["x"]), float(group["y"])) * STEP
		var colour := Color(String(group["colour"]))
		var legend := bool(group.get("legend", false))
		var r := 560.0
		_links.draw_texture_rect(_glow, Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0), false,
			Color(colour, 0.34))
		var words := String(group["name"])
		var letters := 84 if legend else 58
		var wide := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, letters).x
		_links.draw_string(font, at + Vector2(-wide * 0.5, 190.0 if legend else 400.0), words,
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, letters, Color(colour.lightened(0.35), 0.80))
	for arm: Dictionary in _arms():
		# Outside the straight side of the hexagon, and along it.
		_words(arm["name"], arm["at"], float(arm["turn"]) + PI * 0.5, 120, Color(arm["colour"], 0.80))
	for data: Dictionary in book.nodes():
		var id := String(data["id"])
		var from := spot(id)
		var colour := Color(String(data["colour"]))
		for next: String in data["links"]:
			if next < id:
				continue  # Once each.
			_join(from, spot(next), colour, Color(String(Content.tree_node(next)["colour"])),
				(int(book.has(id)) + int(book.has(next))) if not book.asleep(data) else mini(int(book.has(id)) + int(book.has(next)), 1))
		if bool(data.get("start", false)):
			_join(Vector2.ZERO, from, colour, colour, 2 if book.has(id) else 1)


## `lit` is how many of its two ends are learnt.
func _join(a: Vector2, b: Vector2, one: Color, other: Color, lit: int) -> void:
	var colour := one.lerp(other, 0.5)
	match lit:
		2:
			_links.draw_line(a, b, Color(colour, 0.30), 22.0)
			_links.draw_line(a, b, colour.lightened(0.45), 7.0)
		1:
			_links.draw_line(a, b, Color(colour, 0.55), 5.0)
		_:
			_links.draw_line(a, b, Color(0.65, 0.62, 0.57, 0.20), 4.0)


func _draw_halos() -> void:
	for data: Dictionary in book.nodes():
		var id := String(data["id"])
		if book.has(id) and not data.get("repeats", false) or not book.can_reach(id):
			continue
		var r := radius(data) * (2.1 if not data.has("gate") else 1.6)
		_halos.draw_texture_rect(_glow, Rect2(spot(id) - Vector2(r, r), Vector2(r, r) * 2.0), false,
			Color(Color(String(data["colour"])).lightened(0.2), 0.95))


func _draw_route() -> void:
	if chosen.is_empty():
		return
	var last := spot(chosen)
	for i in range(way.size() - 1, -1, -1):
		var at := spot(way[i])
		if at != last:
			_route.draw_dashed_line(last, at, UiTheme.ACCENT_GLOW, 7.0, 16.0)
		last = at
	var r := radius(Content.tree_node(chosen)) + 13.0
	_route.draw_arc(spot(chosen), r, 0.0, TAU, 48, Color.WHITE, 6.0, true)


func _draw_nodes() -> void:
	# All the plates, then all the pictures, so that they go out in few batches.
	for data: Dictionary in book.nodes():
		var id := String(data["id"])
		var at := spot(id)
		var colour := Color(String(data["colour"]))
		if bool(data.get("repeats", false)) and book.done():
			colour = UiTheme.ACCENT
		if data.has("gate"):
			_draw_gate(data)
			continue
		var big := bool(data["big"])
		var r := (BIG if big else SMALL) * 1.10
		var mine := book.has(id)
		if mine and book.asleep(data):
			TreeIcons.paint(_nodes, "plate_big" if big else "plate", Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0),
				colour.darkened(0.12))
			continue
		var near := book.can_reach(id)
		if mine:
			_nodes.draw_texture_rect(_glow, Rect2(at - Vector2(r, r) * 1.7, Vector2(r, r) * 3.4), false,
				Color(colour, 0.55))
			TreeIcons.paint(_nodes, "plate_big" if big else "plate", Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0),
				colour.lightened(0.30))
		else:
			TreeIcons.paint(_nodes, "plate_big" if big else "plate", Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0),
				colour.darkened(0.25) if near else Color("#57494b").lerp(colour, 0.18))
	for data: Dictionary in book.nodes():
		var id := String(data["id"])
		if data.has("gate"):
			continue
		var lit := book.has(id) or book.can_reach(id)
		var r := (BIG if data["big"] else SMALL) * 0.72
		if picture(data) != TreeIcons.of(String(data["icon"])):
			r *= 0.84  # The HUD's pictures of skills fill their tile to the edge.
		PageArt.picture(_nodes, picture(data), Rect2(spot(id) - Vector2(r, r), Vector2(r, r) * 2.0),
			Color.WHITE if lit else Color(0.62, 0.59, 0.55, 0.80))
		if data.has("tag"):
			_draw_tag(String(data["tag"]), spot(id) + Vector2(0.0, BIG if data["big"] else SMALL), lit)
	_draw_plan()


## Where a path begins: him, as he would be. A bright ring round the one he is.
func _draw_gate(data: Dictionary) -> void:
	var at := spot(data["id"])
	var colour := Color(String(data["colour"]))
	var on: bool = Hero.path == data["path"]
	var mine := book.has(data["id"])
	if on:
		_nodes.draw_texture_rect(_glow, Rect2(at - Vector2(GATE, GATE) * 2.0, Vector2(GATE, GATE) * 4.0), false, Color(colour, 0.8))
	_nodes.draw_circle(at, GATE + 7.0, Color("#171112"), true, -1.0, true)
	_nodes.draw_circle(at, GATE, UiTheme.ACCENT if on else colour.lightened(0.25) if mine else colour.darkened(0.1), true, -1.0, true)
	_nodes.draw_circle(at, GATE - 9.0, colour.darkened(0.62), true, -1.0, true)
	var him := PathIcons.portrait(data["path"])
	var r := (GATE - 9.0) * 0.86
	var light := Color(1.35, 1.35, 1.35) if mine or book.can_reach(data["id"]) else Color(0.75, 0.72, 0.68)
	if him != null:  # His head and shoulders: the rest is too small to be seen.
		var side := him.get_size() * Vector2(FACE.size.x, FACE.size.y)
		_nodes.draw_texture_rect_region(him, Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0),
			Rect2(him.get_size() * FACE.position, side), light)
	var words := String(data["name"])
	var wide := PageArt.width(words, 32) + 30.0
	var plate := Rect2(at.x - wide * 0.5, at.y + GATE - 24.0, wide, 44.0)
	_nodes.draw_style_box(PageArt.flat(Color("#171112"), 15.0, UiTheme.ACCENT if on else colour, 4), plate)
	PageArt.line(_nodes, words, plate, 32, UiTheme.ACCENT_GLOW if on else UiTheme.TEXT, HORIZONTAL_ALIGNMENT_CENTER, false)


## The plan: a ring round every star of it, and the next few numbered.
func _draw_plan() -> void:
	if book.auto:
		return
	var number := 0
	for id: String in plan:
		if book.has(id):
			continue
		number += 1
		var r := radius(Content.tree_node(id)) + 8.0
		_nodes.draw_arc(spot(id), r, 0.0, TAU, 28, UiTheme.ACCENT if number > 1 else Color.WHITE, 7.0, true)
		if number <= 99:
			var at := spot(id) + Vector2(r, -r) * 0.72
			_nodes.draw_circle(at, 19.0, Color("#171112"), true, -1.0, true)
			PageArt.line(_nodes, str(number), Rect2(at - Vector2(18.0, 18.0), Vector2(36.0, 36.0)), 22, UiTheme.ACCENT_GLOW,
				HORIZONTAL_ALIGNMENT_CENTER)


## A word or a number on the foot of a node, for those that share a picture.
func _draw_tag(words: String, at: Vector2, lit: bool) -> void:
	var wide := maxf(PageArt.width(words, 22) + 18.0, 34.0)
	var plate := Rect2(at.x - wide * 0.5, at.y - 17.0, wide, 30.0)
	_nodes.draw_style_box(PageArt.flat(Color("#171112"), 11.0), plate)
	PageArt.line(_nodes, words, plate, 22, UiTheme.ACCENT_GLOW if lit else UiTheme.TEXT_DIM,
		HORIZONTAL_ALIGNMENT_CENTER, false)


## A node that teaches a skill shows the skill.
static func picture(data: Dictionary) -> Texture2D:
	var icon := String(data["icon"])
	if icon.begins_with("gift_"):
		return PathIcons.of("path_" + icon.trim_prefix("gift_"))
	if icon.begins_with("skill:"):
		return PageArt.skill(icon.trim_prefix("skill:"))
	for effect: Dictionary in data.get("effects", []):
		if String(effect.get("op", "")) == "skill":
			return PageArt.skill(String(effect["stat"]))
	return TreeIcons.of(String(data["icon"]))
