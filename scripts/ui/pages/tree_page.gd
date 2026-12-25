class_name TreePage
extends DockPage
## The skill tree. One tap chooses a node and says what it does; learning takes
## the button, or a second tap on the same node. Nothing is learnt by accident.
##
## Five of its branches are paths (Hero.path). Learning a gate turns him into whoever
## stands in it, and at the gates he has learnt he can change over for nothing.

const STRIP := 78.0  ## At least: on a path it grows with its words.
const MOST := 118.0
## From how near all six ways out of the middle are to be seen, across so much.
const HUB := 1290.0
const STRIP_WIDEST := 640.0

var book := TreeBook.new()
var _canvas: TreeCanvas
## Where he was looking in the other one, and from how near.
var _left: Array = [Vector2.ZERO, 0.42]
var _turn: DockButton
var _points: Control
var _strip: Control
var _learn: Button
var _tools: Array[DockButton] = []
var _seen: Array = []
var _seen_points: int = -1
var _map: Control
var _seen_once: bool = false
var _plan: DockButton
var _card: PlanCard
## A tap puts a star into his plan, or takes it out.
var planning: bool = false
var _bar: Control
var _done: Button
var _said: String = ""


func build() -> void:
	clip_contents = false  # The sky goes to the edges of the dock.
	_canvas = TreeCanvas.new()
	_canvas.picked.connect(_on_picked)
	add_child(_canvas)
	_points = Control.new()
	_points.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_points.draw.connect(_draw_points)
	add_child(_points)
	for which: String in ["next", "all", "more", "less", "full"]:
		var tool := DockButton.new()
		tool.repeats = which in ["more", "less"]
		tool.mouse_filter = Control.MOUSE_FILTER_STOP
		tool.draw.connect(_draw_tool.bind(tool, which))
		tool.pushed.connect(_on_tool.bind(which).unbind(1))
		add_child(tool)
		_tools.append(tool)
	_turn = DockButton.new()
	_turn.mouse_filter = Control.MOUSE_FILTER_STOP
	_turn.draw.connect(_draw_turn)
	_turn.pushed.connect(func(_again: bool) -> void:
		AudioManager.click()
		turn_to(not book.auto))
	add_child(_turn)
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
	_plan = DockButton.new()
	_plan.mouse_filter = Control.MOUSE_FILTER_STOP
	_plan.draw.connect(_draw_plan)
	_plan.pushed.connect(func(_again: bool) -> void:
		AudioManager.click()
		stop_planning()
		_card.open())
	add_child(_plan)
	_bar = Control.new()
	_bar.mouse_filter = Control.MOUSE_FILTER_STOP
	_bar.draw.connect(_draw_bar)
	_bar.hide()
	add_child(_bar)
	_done = button("Done", UiTheme.ACCENT, 96.0)
	_done.mouse_filter = Control.MOUSE_FILTER_STOP
	_done.pressed.connect(func() -> void:
		AudioManager.click()
		stop_planning())
	_bar.add_child(_done)
	_card = PlanCard.new()
	_card.tree = self
	_card.host = host
	add_child(_card)
	_card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_card.build()
	_card.built = true
	_card.hide()
	resized.connect(_lay)
	EventBus.node_bought.connect(_on_node_bought)
	EventBus.path_chosen.connect(_on_node_bought)
	_lay()


func _exit_tree() -> void:
	if EventBus.node_bought.is_connected(_on_node_bought):
		EventBus.node_bought.disconnect(_on_node_bought)
		EventBus.path_chosen.disconnect(_on_node_bought)


func _lay() -> void:
	if _learn == null or size.x < 8.0:
		return
	_canvas.position = Vector2(-PanelHost.MARGIN, -8.0)
	_canvas.size = size + Vector2(PanelHost.MARGIN * 2.0, 14.0)
	_points.position = Vector2(0.0, 2.0)
	_points.size = Vector2(260.0, 34.0)
	for i in 2:
		_tools[i].size = Vector2(112.0 if i == 0 else 48.0, 44.0)
	_tools[0].position = Vector2(size.x - 166.0, 0.0)
	_tools[1].position = Vector2(size.x - 48.0, 0.0)
	for i in [2, 3, 4]:
		_tools[i].size = Vector2(48.0, 44.0)
		_tools[i].position = Vector2(size.x - 48.0, 50.0 * (i - 1))
	var across := 132.0 if roomy() else 84.0
	_map.size = Vector2(across, across)
	_map.position = Vector2(0.0, 42.0)
	_turn.size = Vector2(maxf(across, 116.0), 44.0)
	_turn.position = Vector2(0.0, 42.0 + across + 8.0)
	_plan.size = _turn.size
	_plan.position = _turn.position + Vector2(0.0, 50.0 if _turn.visible else 0.0)
	var long := minf(size.x, STRIP_WIDEST)
	_bar.size = Vector2(long, 62.0)
	_bar.position = Vector2((size.x - long) * 0.5, size.y - 62.0)
	_done.size = Vector2(96.0, 46.0)
	_done.position = Vector2(long - 106.0, 6.0)
	_strip.size = Vector2(long, STRIP)
	_strip.size.y = _strip_tall()
	_strip.position = Vector2((size.x - long) * 0.5, size.y - _strip.size.y)
	_learn.size = Vector2(112.0, 50.0)
	_learn.position = Vector2(long - 122.0, (_strip.size.y - 4.0 - 50.0) * 0.5)
	_strip.queue_redraw()
	_tools[4].queue_redraw()


func shown() -> void:
	plan_changed()
	if not _seen_once:
		# Where he learnt something last; after that, wherever he left it.
		_seen_once = true
		_canvas.zoom = 0.60
		if Hero.nodes.size() < 4:
			look_at_middle()
		else:
			_canvas.fly_to(TreeCanvas.spot(String(Hero.nodes.keys().back())))


## The middle, with everything that begins there.
func look_at_middle() -> void:
	_seen_once = true
	turn_to(false)
	_canvas.fly_to(Vector2.ZERO, minf(minf(size.x, size.y * 1.15) / HUB, 0.60))


## The gates of the five paths, from wherever he was looking.
func show_paths() -> void:
	look_at_middle()
	_choose("")


## To the Automator's tree, or back to the great one.
func turn_to(auto: bool) -> void:
	if auto == book.auto:
		return
	stop_planning()
	_choose("")
	var here := [_canvas.looks_at(), _canvas.zoom]
	book = TreeBook.of(auto)
	_canvas.open_book(book, _left[0], _left[1])
	_left = here
	_seen = []
	refresh()
	_turn.queue_redraw()


func refresh() -> void:
	if book.auto and not Hero.has_autopilot():
		turn_to(false)  # He has forgotten it.
		return
	if _turn.visible != Hero.has_autopilot():
		_turn.visible = Hero.has_autopilot()
		_lay()
	_plan.visible = Unlocks.has("planner") and not book.auto
	_plan.tell([Hero.plan_on, Hero.tree_plan, Planner.to_go()])
	_turn.tell([book.auto, TreeBook.of(not book.auto).points()])
	var points := book.points() + (0 if book.auto else Hero.path_points())
	var now := [book.mine().size(), book.nodes().size(), Hero.path, Hero.path_face]
	if now != _seen:
		_seen = now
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
	_seen_once = true
	turn_to(id.begins_with("au_"))
	_choose(id)
	_canvas.fly_to(TreeCanvas.spot(id) + Vector2(0.0, _strip_tall() * 0.5 / _canvas.zoom), 0.8)


# ------------------------------------------------------------------- planning

func start_planning() -> void:
	turn_to(false)
	_choose("")
	planning = true
	_said = ""
	_bar.show()
	plan_changed()


func stop_planning() -> void:
	planning = false
	_bar.hide()
	plan_changed()


func plan_changed() -> void:
	_canvas.plan.clear()
	if planning or Hero.plan_on:
		var order := Planner.current()
		for i in order.size():
			_canvas.plan[order[i]] = i + 1
	_canvas.redraw()
	_bar.queue_redraw()
	_plan.queue_redraw()


func _put_in_plan(id: String) -> void:
	var name_ := String(Content.tree_node(id)["name"])
	var by := Planner.toggle(id)
	if by == 0:
		AudioManager.play("nope", 0.6)
		_said = "He has %s already." % name_ if book.has(id) else "That one comes by itself, at the end."
	else:
		AudioManager.click()
		_said = ("+%d: %s" % [by, name_]) if by > 0 else ("%d out of the plan" % -by)
	plan_changed()


func _draw_bar() -> void:
	_bar.draw_style_box(PageArt.flat(Color("#171112"), 18.0), Rect2(Vector2.ZERO, _bar.size).grow(3.0))
	_bar.draw_style_box(PageArt.block(UiTheme.PANEL_RAISED, UiTheme.ACCENT, UiTheme.BACKDROP, 16.0, 4.0),
		Rect2(Vector2.ZERO, _bar.size))
	var across := _bar.size.x - 130.0
	PageArt.line(_bar, "Plan %d: %d stars to go" % [Hero.tree_plan + 1, Planner.to_go()], Rect2(14.0, 6.0, across, 24.0), 17,
		UiTheme.TEXT)
	PageArt.line(_bar, _said if not _said.is_empty() else "Tap a star to put it in, or to take it out.",
		Rect2(14.0, 31.0, across, 20.0), 14, UiTheme.ACCENT_GLOW, HORIZONTAL_ALIGNMENT_LEFT, false)


func _draw_plan() -> void:
	var colour := UiTheme.ACCENT if Hero.plan_on else UiTheme.BUTTON
	_plan.face(colour, colour.lightened(0.28), colour.darkened(0.5), 12.0, 4.0)
	var down := 4.0 * _plan.sunk()
	TreeIcons.paint(_plan, "plan", Rect2(5.0, 5.0 + down, 30.0, 30.0))
	var words := "Plan" if not Hero.plan_on else "Plan: %d" % Planner.to_go()
	PageArt.line(_plan, words, Rect2(37.0, down, _plan.size.x - 42.0, 40.0), 15, UiTheme.INK if Hero.plan_on else Color.WHITE)


# ------------------------------------------------------------------ choosing

func _on_picked(id: String) -> void:
	if planning:
		if not id.is_empty():
			_put_in_plan(id)
		return
	if not id.is_empty() and id == _canvas.chosen and book.can_buy(id):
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
	_lay()
	if _strip.visible and not was:
		_strip.position.y = size.y
		create_tween().tween_property(_strip, "position:y", size.y - _strip.size.y, 0.16) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_dress()


## What he would have to learn to get to `id`, in order, `id` itself last and
## the one it starts from (already his) first if there is one.
func way_to(id: String) -> Array[String]:
	var way: Array[String] = []
	var data := Content.tree_node(id)
	if data.is_empty() or book.has(id) or String(data.get("needs", "")) == "all":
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


var _from: Dictionary = {}
var _from_key: int = 0


## For every node the one before it on the shortest way there from what he
## knows, and how many that way has. Worked out once for each thing he learns.
func _ways() -> Dictionary:
	var key := book.mine().hash() + int(book.auto) + 2 * int(Hero.path_is_open())
	if key == _from_key and not _from.is_empty():
		return _from
	_from_key = key
	_from = {}
	var queue: Array[String] = []
	for id: String in book.mine():
		_from[id] = ["", 0]
		queue.append(id)
	for node: Dictionary in book.nodes():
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
		if not book.has(id) or bool(Content.tree_node(id).get("repeats", false)):
			lacking.append(id)
	return lacking


func _on_learn() -> void:
	var id := _canvas.chosen
	var gate: String = Content.tree_node(id).get("path", "") if Content.tree_node(id).has("gate") else ""
	if not gate.is_empty() and book.has(id):
		_on_gate(gate)
		return
	var learnt := 0
	for step: String in _missing():
		if not book.buy(step):
			break
		learnt += 1
		if Content.tree_node(step).has("gate"):
			gate = Content.tree_node(step)["path"]
	if learnt == 0:
		return
	if not gate.is_empty():
		Hero.choose_path(gate)  # Whoever takes a path means to walk on it.
		_changed_over()
	AudioManager.play("chime_good", 0.7)
	UiTheme.pop(_learn, 0.10)
	if bool(Content.tree_node(id)["big"]):
		EventBus.screen_flash_requested.emit(Color(Color(String(Content.tree_node(id)["colour"])), 0.18), 0.35)
	_seen = []
	refresh()


## At a gate he has learnt: over to that path, or, on it already, into his own gear and out of it.
func _on_gate(which: String) -> void:
	if Hero.choose_path(which):
		Hero.path_face = true
		_changed_over()
	else:
		AudioManager.click()
		Hero.path_face = not Hero.path_face
		EventBus.path_chosen.emit(which)
	refresh()


func _changed_over() -> void:
	AudioManager.play("chime_great", 0.8)
	EventBus.screen_flash_requested.emit(Color(Color(String(Content.path(Hero.path)["colour"])), 0.25), 0.4)


func _on_node_bought(_id: String) -> void:
	_seen = []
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
		"full":
			AudioManager.click()
			host.set_full(not host.full)
		"next":
			AudioManager.click()
			var id := _next_big()
			if not id.is_empty():
				go_to(id)


## Straight to the big one that is nearest.
func look_for_big() -> void:
	_on_tool("next")


## The big one nearest to what he knows; asked again, the one after it.
func _next_big() -> String:
	var all: Array[Array] = []
	var ways := _ways()
	for data: Dictionary in book.nodes():
		var id := String(data["id"])
		if not data["big"] or book.has(id) or data.get("repeats", false):
			continue
		if data.has("path") and (book.asleep(data) if not Hero.path.is_empty() else not data.has("gate")):
			continue  # Of the paths his own; and as long as he has none, the gates.
		all.append([int(ways[id][1]), id])
	if all.is_empty():
		return "" if book.auto else "mastery"
	all.sort()
	for i in all.size():
		if all[i][1] == _canvas.chosen:
			return all[(i + 1) % mini(all.size(), 8)][1]
	return all[0][1]


## All of it, very small, with a frame round what he is looking at.
func _draw_map() -> void:
	var across := _map.size.x
	_map.draw_style_box(PageArt.flat(Color("#171112", 0.88), 14.0, UiTheme.BORDER, 2),
		Rect2(Vector2.ZERO, _map.size))
	var middle := _map.size * 0.5
	var step := (across - 10.0) * 0.5 / book.reach()
	for data: Dictionary in book.nodes():
		var mine := book.has(String(data["id"]))
		var r := (1.5 if data["big"] else 0.9) * (2.4 if book.auto else 1.0) * across / 100.0 * (1.35 if mine else 1.0)
		var colour := Color(String(data["colour"]))
		if data.has("gate"):
			r *= 2.2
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
	var step := (_map.size.x - 10.0) * 0.5 / book.reach()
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
		"full":
			# Four corners: outwards to have the whole screen, inwards to give it back.
			for k in 4:
				var out := Vector2(1.0 if k % 2 == 0 else -1.0, 1.0 if k < 2 else -1.0)
				var tip := middle + out * (10.0 if not host.full else 3.5)
				var back := -out if not host.full else out
				tool.draw_polyline(PackedVector2Array([tip + Vector2(back.x * 6.5, 0.0), tip,
					tip + Vector2(0.0, back.y * 6.5)]), white if not host.full else UiTheme.ACCENT_GLOW, 3.5, true)
		_:
			tool.draw_rect(Rect2(middle - Vector2(9.0, 2.5), Vector2(18.0, 5.0)), white)
			if which == "more":
				tool.draw_rect(Rect2(middle - Vector2(2.5, 9.0), Vector2(5.0, 18.0)), white)


## The way over to the other tree, and how many points wait there.
func _draw_turn() -> void:
	_turn.face(UiTheme.BUTTON, UiTheme.BUTTON.lightened(0.28), UiTheme.BUTTON.darkened(0.5), 12.0, 4.0)
	var down := 4.0 * _turn.sunk()
	TreeIcons.paint(_turn, "tab_tree" if book.auto else "autopilot", Rect2(5.0, 5.0 + down, 30.0, 30.0))
	PageArt.line(_turn, "Skill tree" if book.auto else "Automator", Rect2(37.0, down, _turn.size.x - 42.0, 40.0), 15,
		Color.WHITE)
	var waiting := TreeBook.of(not book.auto).points()
	if waiting > 0:
		var at := Vector2(_turn.size.x - 6.0, 4.0)
		_turn.draw_circle(at, 11.0, UiTheme.BACKDROP, true, -1.0, true)
		_turn.draw_circle(at, 9.5, UiTheme.ACCENT, true, -1.0, true)
		PageArt.line(_turn, str(mini(waiting, 99)), Rect2(at - Vector2(9.0, 9.0), Vector2(18.0, 18.0)), 13,
			UiTheme.INK, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_points() -> void:
	var points := book.points() + (0 if book.auto else Hero.path_points())
	var words := book.points_words()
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
	if not is_equal_approx(_strip.size.y, _strip_tall()):
		_lay()
	var data := Content.tree_node(id)
	var again := bool(data.get("repeats", false))
	var lacking := _missing().size()
	_learn.visible = again or not book.has(id)
	_learn.text = "Learn"
	if lacking > 1:
		_learn.text = "Learn %d" % lacking
	_learn.disabled = not (book.can_buy(id) or (
		not again and lacking <= book.points_for(id) and lacking > 0))
	if data.has("gate"):
		_learn.visible = true
		if book.has(id):
			_learn.disabled = false
			_learn.text = "Change" if Hero.path != data["path"] else "Own gear" if Hero.path_face else "His looks"
		else:
			_learn.text = "Become"
	_strip.queue_redraw()


## What a node on a path does: of a skill, all there is to say.
static func step_words(data: Dictionary) -> String:
	return StatWords.skill(String(data["icon"]).trim_prefix("skill:")) \
		if data["big"] and String(data["icon"]).begins_with("skill:") else String(data["blurb"])


## And what there is to know about it besides.
func _note(data: Dictionary) -> String:
	if data.has("gate"):
		if not book.has(data["id"]) and book.points_for(data["id"]) == 0:
			return book.next_point()
		return "The path of %s." % Content.path(data["path"])["art"] if not book.has(data["id"]) \
			else "This is what he is now." if Hero.path == data["path"] else "He knows this one. Changing over costs nothing."
	if book.has(data["id"]):
		return "" if not book.asleep(data) else "Works only while he is a %s." % _who(data)
	if book.points_for(data["id"]) == 0:
		return book.next_point()
	return "" if Hero.path.is_empty() or not book.asleep(data) else "Works only while he is a %s." % _who(data)


static func _who(data: Dictionary) -> String:
	return String(Content.path(data["path"])["name"])


func _strip_tall() -> float:
	var data := Content.tree_node(_canvas.chosen)
	if not data.has("path"):
		return STRIP
	var across := minf(size.x, STRIP_WIDEST) - 76.0 - 130.0
	return clampf(38.0 + PageArt.tall(step_words(data), across, 14) + (0.0 if _note(data).is_empty() else 19.0), STRIP, MOST)


func _draw_path_strip(data: Dictionary, across: float) -> void:
	var note := _note(data)
	PageArt.lines(_strip, step_words(data), Rect2(76.0, 29.0, across, _strip.size.y - 36.0 - (0.0 if note.is_empty() else 18.0)),
		14, UiTheme.TEXT_DIM)
	if not note.is_empty():
		PageArt.line(_strip, note, Rect2(76.0, _strip.size.y - 27.0, across, 18.0), 14, UiTheme.ACCENT_GLOW,
			HORIZONTAL_ALIGNMENT_LEFT, false)
	if not _learn.visible:
		PageArt.tag(_strip, "Learnt", Vector2(_strip.size.x - 12.0, 26.0), 15, UiTheme.GOOD, UiTheme.INK, true)


func _draw_strip() -> void:
	var id := _canvas.chosen
	if id.is_empty():
		return
	var data := Content.tree_node(id)
	var colour := Color(String(data["colour"]))
	var mine := book.has(id)
	_strip.draw_style_box(PageArt.flat(Color("#171112"), 18.0), Rect2(Vector2.ZERO, _strip.size).grow(3.0))
	_strip.draw_style_box(PageArt.block(UiTheme.PANEL_RAISED, colour, UiTheme.BACKDROP, 16.0, 4.0),
		Rect2(Vector2.ZERO, _strip.size))
	PageArt.plate(_strip, TreeCanvas.picture(data), Rect2(10.0, 9.0, 56.0, 56.0), colour)
	var across := _strip.size.x - 76.0 - (130.0 if _learn.visible else 96.0)
	var title := String(data["name"])
	if int(book.mine().get(id, 0)) > 1:
		title += "  x%d" % int(book.mine()[id])
	PageArt.line(_strip, title, Rect2(76.0, 6.0, across, 24.0), 18, UiTheme.TEXT)
	if data.has("path"):
		_draw_path_strip(data, across)
		return
	var lines := [String(data["blurb"])]
	var lacking := _missing().size()
	if String(data.get("needs", "")) == "all" and not book.done():
		lines = ["+6% damage, as often as you like.",
			"Opens when the rest is learnt: %d to go." % _to_go()]
	elif not mine and book.points() == 0:
		lines.append(book.next_point())
	if lines.size() == 1:
		PageArt.lines(_strip, lines[0], Rect2(76.0, 30.0, across, 40.0), 15, UiTheme.TEXT_DIM)
	else:
		PageArt.line(_strip, lines[0], Rect2(76.0, 29.0, across, 20.0), 15, UiTheme.TEXT_DIM,
			HORIZONTAL_ALIGNMENT_LEFT, false)
		PageArt.line(_strip, lines[1], Rect2(76.0, 48.0, across, 19.0), 14, UiTheme.ACCENT_GLOW,
			HORIZONTAL_ALIGNMENT_LEFT, false)
	if not _learn.visible:
		PageArt.tag(_strip, "Learnt", Vector2(_strip.size.x - 12.0, 26.0), 15, UiTheme.GOOD, UiTheme.INK, true)


func _to_go() -> int:
	var count := 0
	for data: Dictionary in book.nodes():
		if not data.get("repeats", false) and not data.has("path") and not book.has(String(data["id"])):
			count += 1
	return count
