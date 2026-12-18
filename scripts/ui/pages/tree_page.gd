class_name TreePage
extends DockPage
## The skill tree. One tap chooses a node and says what it does; learning takes
## the button, or a second tap on the same node. Nothing is learnt by accident.

const STRIP := 78.0

var _canvas: TreeCanvas
var _points: Control
var _strip: Control
var _learn: Button
var _tools: Array[DockButton] = []
var _seen_nodes: int = -1
var _seen_points: int = -1
var _map: Control
var _seen_once: bool = false


func build() -> void:
	clip_contents = false  # The sky goes to the edges of the dock.
	_canvas = TreeCanvas.new()
	_canvas.picked.connect(_on_picked)
	add_child(_canvas)
	_points = Control.new()
	_points.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_points.draw.connect(_draw_points)
	add_child(_points)
	for which: String in ["next", "all", "more", "less"]:
		var tool := DockButton.new()
		tool.repeats = which in ["more", "less"]
		tool.mouse_filter = Control.MOUSE_FILTER_STOP
		tool.draw.connect(_draw_tool.bind(tool, which))
		tool.pushed.connect(_on_tool.bind(which).unbind(1))
		add_child(tool)
		_tools.append(tool)
	_map = Control.new()
	_map.mouse_filter = Control.MOUSE_FILTER_STOP
	_map.draw.connect(_draw_map)
	_map.gui_input.connect(_on_map)
	add_child(_map)
	_canvas.moved.connect(_map.queue_redraw)
	_strip = Control.new()
	_strip.mouse_filter = Control.MOUSE_FILTER_STOP
	_strip.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_strip.draw.connect(_draw_strip)
	_strip.hide()
	add_child(_strip)
	_learn = button("Learn", UiTheme.ACCENT, 104.0)
	_learn.mouse_filter = Control.MOUSE_FILTER_STOP
	_learn.pressed.connect(_on_learn)
	_strip.add_child(_learn)
	resized.connect(_lay)
	EventBus.node_bought.connect(_on_node_bought)
	_lay()


func _exit_tree() -> void:
	if EventBus.node_bought.is_connected(_on_node_bought):
		EventBus.node_bought.disconnect(_on_node_bought)


func _lay() -> void:
	if _learn == null or size.x < 8.0:
		return
	_canvas.position = Vector2(-PanelHost.MARGIN, -8.0)
	_canvas.size = size + Vector2(PanelHost.MARGIN * 2.0, 14.0)
	_points.position = Vector2(0.0, 2.0)
	_points.size = Vector2(230.0, 34.0)
	for i in 2:
		_tools[i].size = Vector2(112.0 if i == 0 else 48.0, 44.0)
	_tools[0].position = Vector2(size.x - 166.0, 0.0)
	_tools[1].position = Vector2(size.x - 48.0, 0.0)
	for i in [2, 3]:
		_tools[i].size = Vector2(48.0, 44.0)
		_tools[i].position = Vector2(size.x - 48.0, 50.0 * (i - 1))
	var across := 132.0 if roomy() else 84.0
	_map.size = Vector2(across, across)
	_map.position = Vector2(0.0, 42.0)
	_strip.size = Vector2(size.x, STRIP)
	_strip.position = Vector2(0.0, size.y - STRIP)
	_learn.size = Vector2(112.0, 50.0)
	_learn.position = Vector2(size.x - 122.0, (STRIP - 4.0 - 50.0) * 0.5)


func shown() -> void:
	if not _seen_once:
		# Where he learnt something last; after that, wherever he left it.
		_seen_once = true
		_canvas.zoom = 0.60
		_canvas.fly_to(Vector2.ZERO if Hero.nodes.size() < 4
			else TreeCanvas.spot(String(Hero.nodes.keys().back())))


func refresh() -> void:
	var points := Hero.skill_points()
	if Hero.nodes.size() != _seen_nodes:
		_seen_nodes = Hero.nodes.size()
		_map.queue_redraw()
		_canvas.redraw()
		if not _canvas.chosen.is_empty():
			_canvas.choose(_canvas.chosen, way_to(_canvas.chosen))
	if points != _seen_points:
		_seen_points = points
		_canvas.redraw()
	_points.queue_redraw()
	_dress()


func go_to(id: String) -> void:
	_choose(id)
	_canvas.fly_to(TreeCanvas.spot(id) + Vector2(0.0, STRIP * 0.5 / _canvas.zoom), 0.8)


# ------------------------------------------------------------------ choosing

func _on_picked(id: String) -> void:
	if not id.is_empty() and id == _canvas.chosen and Hero.can_buy_node(id):
		_on_learn()
		return
	if not id.is_empty():
		AudioManager.click()
	_choose(id)


func _choose(id: String) -> void:
	var way: Array[String] = []
	if not id.is_empty():
		way = way_to(id)
	_canvas.choose(id, way)
	var was := _strip.visible
	_strip.visible = not id.is_empty()
	if _strip.visible and not was:
		_strip.position.y = size.y
		create_tween().tween_property(_strip, "position:y", size.y - STRIP, 0.16) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_dress()


## What he would have to learn to get to `id`, in order, `id` itself last and
## the one it starts from (already his) first if there is one.
static func way_to(id: String) -> Array[String]:
	var way: Array[String] = []
	var data := Content.tree_node(id)
	if data.is_empty() or Hero.has_node_bought(id) or String(data.get("needs", "")) == "all":
		return [id]
	var from := _ways()
	if not from.has(id):
		return [id]
	var at := id
	while not at.is_empty():
		way.append(at)
		at = String(from[at][0])
	way.reverse()
	return way


static var _from: Dictionary = {}
static var _from_key: int = 0


## For every node the one before it on the shortest way there from what he
## knows, and how many that way has. Worked out once for each thing he learns.
static func _ways() -> Dictionary:
	var key := Hero.nodes.hash()
	if key == _from_key and not _from.is_empty():
		return _from
	_from_key = key
	_from = {}
	var queue: Array[String] = []
	for id: String in Hero.nodes:
		_from[id] = ["", 0]
		queue.append(id)
	for node: Dictionary in Content.tree:
		if node.get("start", false) and not _from.has(node["id"]):
			_from[node["id"]] = ["", 1]
			queue.append(String(node["id"]))
	var next_one := 0
	while next_one < queue.size():
		var at := queue[next_one]
		next_one += 1
		for next: String in Content.tree_node(at)["links"]:
			if not _from.has(next):
				_from[next] = [at, int(_from[at][1]) + 1]
				queue.append(next)
	return _from


## Those on the way that he has not got.
func _missing() -> Array[String]:
	var lacking: Array[String] = []
	for id: String in _canvas.way:
		if not Hero.has_node_bought(id) or bool(Content.tree_node(id).get("repeats", false)):
			lacking.append(id)
	return lacking


func _on_learn() -> void:
	var id := _canvas.chosen
	var learnt := 0
	for step: String in _missing():
		if not Hero.buy_node(step):
			break
		learnt += 1
	if learnt == 0:
		return
	AudioManager.play("chime_good", 0.7)
	UiTheme.pop(_learn, 0.10)
	if bool(Content.tree_node(id)["big"]):
		EventBus.screen_flash_requested.emit(Color(Color(String(Content.tree_node(id)["colour"])), 0.18), 0.35)
	_seen_nodes = -1
	refresh()


func _on_node_bought(_id: String) -> void:
	_seen_nodes = -1
	dirty = true


# ------------------------------------------------------------------ the tools

func _on_tool(which: String) -> void:
	match which:
		"more":
			_canvas.zoom_by(1.2)
		"less":
			_canvas.zoom_by(1.0 / 1.2)
		"all":
			AudioManager.click()
			_choose("")
			if _canvas.zoom < _canvas.furthest() * 1.15:
				_canvas.fly_to(Vector2.ZERO, 0.60)
			else:
				_canvas.fly_to(Vector2.ZERO, 0.01)
		"next":
			AudioManager.click()
			var id := _next_big()
			if not id.is_empty():
				go_to(id)


## The big one nearest to what he knows; asked again, the one after it.
func _next_big() -> String:
	var all: Array[Array] = []
	var ways := _ways()
	for data: Dictionary in Content.tree:
		var id := String(data["id"])
		if not data["big"] or Hero.has_node_bought(id) or data.get("repeats", false):
			continue
		all.append([int(ways[id][1]), id])
	if all.is_empty():
		return "mastery"
	all.sort()
	for i in all.size():
		if all[i][1] == _canvas.chosen:
			return all[(i + 1) % mini(all.size(), 8)][1]
	return all[0][1]


## All of it, very small, with a frame round what he is looking at.
func _draw_map() -> void:
	var across := _map.size.x
	_map.draw_style_box(PageArt.flat(Color("#150d2e", 0.88), 14.0, UiTheme.BORDER, 2),
		Rect2(Vector2.ZERO, _map.size))
	var middle := _map.size * 0.5
	var step := (across - 10.0) * 0.5 / Content.tree_reach
	for data: Dictionary in Content.tree:
		var mine := Hero.has_node_bought(String(data["id"]))
		var r := (1.5 if data["big"] else 0.9) * across / 100.0 * (1.35 if mine else 1.0)
		var colour := Color(String(data["colour"]))
		_map.draw_rect(Rect2(middle + Vector2(float(data["x"]), float(data["y"])) * step - Vector2(r, r),
			Vector2(r, r) * 2.0), colour.lightened(0.45) if mine else Color(colour.darkened(0.15), 0.62))
	var seen := _canvas.looking_at()
	seen.position = middle + seen.position / TreeCanvas.STEP * step
	seen.size = seen.size / TreeCanvas.STEP * step
	seen = seen.intersection(Rect2(Vector2(2.0, 2.0), _map.size - Vector2(4.0, 4.0)))
	if seen.has_area():
		_map.draw_rect(seen, Color.WHITE, false, 2.0)


## Pressed, or a finger drawn over it: there he looks.
func _on_map(event: InputEvent) -> void:
	var press := event as InputEventMouseButton
	var drag := event as InputEventMouseMotion
	if not (press != null and press.pressed and press.button_index == MOUSE_BUTTON_LEFT
			or drag != null and drag.button_mask & MOUSE_BUTTON_MASK_LEFT):
		return
	_map.accept_event()
	var step := (_map.size.x - 10.0) * 0.5 / Content.tree_reach
	_canvas.look_from((event.position - _map.size * 0.5) / step * TreeCanvas.STEP, 0.42 if press != null else -1.0)


func _draw_tool(tool: DockButton, which: String) -> void:
	tool.face(UiTheme.BUTTON, UiTheme.BUTTON.lightened(0.28), UiTheme.BUTTON.darkened(0.5), 12.0, 4.0)
	var middle := Vector2(tool.size.x * 0.5, tool.size.y * 0.5 - 2.0 + 4.0 * tool.sunk())
	var white := Color.WHITE
	match which:
		"next":
			PageArt.line(tool, "Next big one", Rect2(6.0, middle.y - 12.0, tool.size.x - 12.0, 24.0), 15,
				white, HORIZONTAL_ALIGNMENT_CENTER)
		"all":
			for k in 6:
				tool.draw_circle(middle + Vector2.from_angle(TAU * k / 6.0 - PI * 0.5) * 11.0, 3.2, white, true, -1.0, true)
			tool.draw_circle(middle, 4.0, UiTheme.ACCENT_GLOW, true, -1.0, true)
		_:
			tool.draw_rect(Rect2(middle - Vector2(9.0, 2.5), Vector2(18.0, 5.0)), white)
			if which == "more":
				tool.draw_rect(Rect2(middle - Vector2(2.5, 9.0), Vector2(5.0, 18.0)), white)


func _draw_points() -> void:
	var points := Hero.skill_points()
	var words := "Next point at level %d" % (Hero.level + 1)
	if points > 0:
		words = "%d point%s to spend" % [points, "" if points == 1 else "s"]
	var wide := PageArt.width(words, 16) + 28.0
	_points.draw_style_box(PageArt.flat(UiTheme.ACCENT if points > 0 else Color(UiTheme.BACKDROP, 0.85), 17.0),
		Rect2(0.0, 0.0, wide, 34.0))
	PageArt.line(_points, words, Rect2(14.0, 0.0, wide - 24.0, 34.0), 16,
		UiTheme.INK if points > 0 else UiTheme.TEXT_DIM)


# ------------------------------------------------------------------ the strip

func _dress() -> void:
	var id := _canvas.chosen
	if id.is_empty():
		return
	var again := bool(Content.tree_node(id).get("repeats", false))
	var lacking := _missing().size()
	_learn.visible = again or not Hero.has_node_bought(id)
	_learn.text = "Learn"
	if lacking > 1:
		_learn.text = "Learn %d" % lacking
	_learn.disabled = not (Hero.can_buy_node(id) or (
		not again and lacking <= Hero.skill_points() and lacking > 0))
	_strip.queue_redraw()


func _draw_strip() -> void:
	var id := _canvas.chosen
	if id.is_empty():
		return
	var data := Content.tree_node(id)
	var colour := Color(String(data["colour"]))
	var mine := Hero.has_node_bought(id)
	_strip.draw_style_box(PageArt.flat(Color("#150d2e"), 18.0), Rect2(Vector2.ZERO, _strip.size).grow(3.0))
	_strip.draw_style_box(PageArt.block(UiTheme.PANEL_RAISED, colour, UiTheme.BACKDROP, 16.0, 4.0),
		Rect2(Vector2.ZERO, _strip.size))
	PageArt.plate(_strip, TreeCanvas.picture(data), Rect2(10.0, 9.0, 56.0, 56.0), colour)
	var across := size.x - 76.0 - (130.0 if _learn.visible else 96.0)
	var title := String(data["name"])
	if int(Hero.nodes.get(id, 0)) > 1:
		title += "  x%d" % int(Hero.nodes[id])
	PageArt.line(_strip, title, Rect2(76.0, 6.0, across, 24.0), 18, UiTheme.TEXT)
	var lines := [String(data["blurb"])]
	var lacking := _missing().size()
	if String(data.get("needs", "")) == "all" and not Hero.tree_done():
		lines = ["+6% damage, as often as you like.",
			"Opens when the rest is learnt: %d to go." % _left()]
	elif not mine and lacking > 1:
		lines.append("%d points to get here." % lacking)
	elif not mine and Hero.skill_points() == 0:
		lines.append("The next point comes at level %d." % (Hero.level + 1))
	if lines.size() == 1:
		PageArt.lines(_strip, lines[0], Rect2(76.0, 30.0, across, 40.0), 15, UiTheme.TEXT_DIM)
	else:
		PageArt.line(_strip, lines[0], Rect2(76.0, 29.0, across, 20.0), 15, UiTheme.TEXT_DIM,
			HORIZONTAL_ALIGNMENT_LEFT, false)
		PageArt.line(_strip, lines[1], Rect2(76.0, 48.0, across, 19.0), 14, UiTheme.ACCENT_GLOW,
			HORIZONTAL_ALIGNMENT_LEFT, false)
	if not _learn.visible:
		PageArt.tag(_strip, "Learnt", Vector2(size.x - 12.0, 26.0), 15, UiTheme.GOOD, UiTheme.INK, true)


func _left() -> int:
	var count := 0
	for data: Dictionary in Content.tree:
		if not data.get("repeats", false) and not Hero.has_node_bought(String(data["id"])):
			count += 1
	return count
