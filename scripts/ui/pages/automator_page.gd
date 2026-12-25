class_name AutomatorPage
extends DockPage
## The Automator: its switch, its plans, and the lines of the one it follows.
## Every line can be moved up or down, and both halves of it pressed to choose
## another. Lies in SkillsPage, as its second view.

const LINE_TALL := 62.0

var battle: Battle
var _head: Control
var _switch: CheckButton
var _plans: Array[DockButton] = []
var _tree: DockButton
var _column: VBoxContainer
var _cards: Array[LineCard] = []
var _add: DockButton
var _note: Control
var _picker: Picker
var _look: float = 0.0


func build() -> void:
	_column = list()
	_head = _part(66.0, _draw_head)
	_switch = CheckButton.new()
	_switch.focus_mode = Control.FOCUS_NONE
	_switch.mouse_filter = Control.MOUSE_FILTER_PASS
	_switch.size = Vector2(72.0, 48.0)
	_switch.toggled.connect(func(on: bool) -> void:
		AudioManager.click()
		Automator.switch(on))
	_head.add_child(_switch)
	_head.resized.connect(func() -> void: _switch.position = Vector2(_head.size.x - 80.0, 8.0))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	_column.add_child(row)
	for i in Automator.PLANS:
		var one := _press(row, 58.0, _draw_plan.bind(i), _on_plan.bind(i))
		_plans.append(one)
	_tree = _press(row, 0.0, _draw_tree, func() -> void: _to_tree(""))
	_tree.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_add = _press(_column, 0.0, _draw_add, _on_add)
	_note = _part(64.0, _draw_note)
	foot(_column)
	_picker = Picker.new()
	_picker.page = self
	_picker.hide()
	add_child(_picker)
	_picker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	EventBus.automator_changed.connect(_on_changed)
	EventBus.automator_did.connect(_on_did)


func _exit_tree() -> void:
	if built:
		EventBus.automator_changed.disconnect(_on_changed)
		EventBus.automator_did.disconnect(_on_did)


func _part(tall: float, how: Callable) -> Control:
	var made := Control.new()
	made.custom_minimum_size = Vector2(0.0, tall)
	made.mouse_filter = Control.MOUSE_FILTER_PASS
	made.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	made.draw.connect(how)
	_column.add_child(made)
	return made


func _press(where: Node, across: float, how: Callable, what: Callable) -> DockButton:
	var made := DockButton.new()
	made.custom_minimum_size = Vector2(across, 48.0)
	made.draw.connect(how)
	made.pushed.connect(func(_again: bool) -> void:
		AudioManager.click()
		what.call())
	where.add_child(made)
	return made


func _to_tree(id: String) -> void:
	_picker.hide()
	host.show_auto_tree(id)


func _on_changed() -> void:
	if is_visible_in_tree():
		refresh()


func _on_did(index: int) -> void:
	if index < _cards.size() and is_visible_in_tree():
		_cards[index].lit = 1.0


func refresh() -> void:
	if battle == null:
		battle = get_tree().get_first_node_in_group("battle") as Battle
	_switch.set_pressed_no_signal(Automator.on)
	var lines := Automator.lines()
	while _cards.size() < lines.size():
		var card := LineCard.new()
		card.page = self
		card.index = _cards.size()
		_column.add_child(card)
		_column.move_child(card, 2 + _cards.size())
		_cards.append(card)
	for i in _cards.size():
		_cards[i].visible = i < lines.size()
		_cards[i].refresh()
	for one: Control in [_head, _tree, _add, _note]:
		one.queue_redraw()
	for i in _plans.size():
		_plans[i].visible = i < Automator.most_plans()
	for one: DockButton in _plans:
		one.queue_redraw()


## Which of its lines could go now is worth seeing; not at sixty a second.
func _process(delta: float) -> void:
	if not is_visible_in_tree() or battle == null:
		return
	_look -= delta
	if _look > 0.0:
		return
	_look = 0.2
	for card: LineCard in _cards:
		if card.visible:
			card.refresh()


# -------------------------------------------------------------------- pressed

func _on_plan(which: int) -> void:
	if which >= Automator.most_plans():
		_to_tree("au_road_%d" % (4 if which == 1 else 6))
		return
	Automator.choose_plan(which)


func _on_add() -> void:
	if Automator.lines().size() >= Automator.most_lines():
		for data: Dictionary in Content.automator["nodes"]:
			if data["effects"][0]["stat"] == "lines" and not Automator.has(data["id"]):
				_to_tree(data["id"])
				return
		return
	_picker.ask("omen", -1)


func pick(part: String, index: int) -> void:
	AudioManager.click()
	_picker.ask(part, index)


# --------------------------------------------------------------------- drawn

func _draw_head() -> void:
	var accent := UiTheme.ACCENT if Automator.on else UiTheme.BORDER_BRIGHT
	_head.draw_style_box(PageArt.block(UiTheme.PANEL_RAISED.lerp(accent, 0.12), accent, Color("#201819")),
		Rect2(Vector2.ZERO, _head.size))
	PageArt.plate(_head, PageArt.skill("autopilot"), Rect2(8.0, 8.0, 46.0, 46.0), accent)
	var across := _head.size.x - 62.0 - 86.0
	PageArt.line(_head, "Automator", Rect2(62.0, 6.0, across, 24.0), 18, UiTheme.TEXT)
	var words := "He follows the plan." if Automator.on else "He waits for you."
	if not Platform.is_handheld():
		words += " (%s)" % Settings.binding_text("automator")
	PageArt.line(_head, words, Rect2(62.0, 31.0, across, 20.0), 14,
		UiTheme.GOOD if Automator.on else UiTheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, false)


func _draw_plan(which: int) -> void:
	var button := _plans[which]
	var open := which < Automator.most_plans()
	var here := which == Automator.active
	var colour := UiTheme.ACCENT if here else UiTheme.BUTTON if open else UiTheme.PANEL.lightened(0.03)
	var room := button.face(colour, colour.lightened(0.28), colour.darkened(0.5), 12.0, 4.0)
	if not open:
		TreeIcons.paint(button, "lock", Rect2(room.get_center() - Vector2(14.0, 14.0), Vector2(28.0, 28.0)))
		return
	PageArt.line(button, "Plan %d" % (which + 1), room.grow(-3.0), 15, UiTheme.INK if here else Color.WHITE,
		HORIZONTAL_ALIGNMENT_CENTER)


func _draw_tree() -> void:
	var points := Automator.points()
	var colour := UiTheme.ACCENT if points > 0 else UiTheme.BUTTON
	var room := _tree.face(colour, colour.lightened(0.28), colour.darkened(0.5), 12.0, 4.0)
	TreeIcons.paint(_tree, "tab_tree", Rect2(8.0, room.position.y + 7.0, 30.0, 30.0))
	var words := "Its tree"
	if points > 0:
		words = "%d point%s for its tree" % [points, "" if points == 1 else "s"]
		if PageArt.width(words, 15) > room.size.x - 48.0:
			words = "Its tree: %d" % points
	PageArt.line(_tree, words, Rect2(42.0, room.position.y, room.size.x - 48.0, room.size.y), 15,
		UiTheme.INK if points > 0 else Color.WHITE)


func _draw_add() -> void:
	var many := Automator.lines().size()
	var most := Automator.most_lines()
	var full := many >= most
	_add.disabled = full and most >= 12
	var room := _add.face(UiTheme.PANEL.lightened(0.05), UiTheme.BORDER_BRIGHT if not full else UiTheme.BORDER,
		Color("#201819"), 12.0, 4.0)
	var words := "+  Add a line   (%d of %d)" % [many, most]
	if full:
		words = "All %d lines are taken" % most if _add.disabled else "All %d lines are taken. More in its tree" % most
	PageArt.line(_add, words, room.grow(-8.0), 16, UiTheme.TEXT if not full else UiTheme.TEXT_DIM,
		HORIZONTAL_ALIGNMENT_CENTER)


func _draw_note() -> void:
	var words := "From the top down: the first line whose time has come is carried out, and he looks again. " \
		+ "Put what matters most on top."
	if Automator.lines().is_empty():
		words = "An empty plan. A line says when, and what: \"Energy under 30%\", \"Second Breath\"."
	PageArt.lines(_note, words, Rect2(Vector2(10.0, 2.0), _note.size - Vector2(20.0, 4.0)), 14, UiTheme.TEXT_FAINT,
		HORIZONTAL_ALIGNMENT_CENTER)


## The picture of an omen or an order, with its tag on its foot.
static func paint_part(on: CanvasItem, data: Dictionary, box: Rect2, tint := Color.WHITE) -> void:
	PageArt.picture(on, TreeCanvas.picture(data), box, tint)
	if data.has("tag"):
		var wide := PageArt.width(String(data["tag"]), 11) + 8.0
		var plate := Rect2(box.get_center().x - wide * 0.5, box.end.y - 9.0, wide, 14.0)
		on.draw_style_box(PageArt.flat(Color("#171112"), 6.0), plate)
		PageArt.line(on, String(data["tag"]), plate, 11, UiTheme.ACCENT_GLOW * tint,
			HORIZONTAL_ALIGNMENT_CENTER, false)


# --------------------------------------------------------------------- a line

class LineCard:
	extends Control

	var page: AutomatorPage
	var index: int = 0
	## 1 when it has just been carried out, and fading.
	var lit: float = 0.0
	var _omen: DockButton
	var _order: DockButton
	var _up: DockButton
	var _down: DockButton
	var _told: Array = []
	var _holds: bool = false
	var _can: bool = false

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_PASS
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		custom_minimum_size = Vector2(0.0, AutomatorPage.LINE_TALL)
		_omen = _make(_draw_half.bind("omen"), func() -> void: page.pick("omen", index))
		_order = _make(_draw_half.bind("order"), func() -> void: page.pick("order", index))
		_up = _make(_draw_way.bind(-1), _move.bind(-1))
		_down = _make(_draw_way.bind(1), _move.bind(1))
		resized.connect(_lay)
		_lay()

	func _make(how: Callable, what: Callable) -> DockButton:
		var made := DockButton.new()
		made.draw.connect(how)
		made.pushed.connect(func(_again: bool) -> void: what.call())
		add_child(made)
		return made

	func _lay() -> void:
		var room := size.x - 24.0 - 80.0
		var tall := size.y - 12.0
		_omen.position = Vector2(24.0, 4.0)
		_omen.size = Vector2(room * 0.5 - 8.0, tall)
		_order.position = Vector2(24.0 + room * 0.5 + 4.0, 4.0)
		_order.size = Vector2(room * 0.5 - 8.0, tall)
		_up.position = Vector2(size.x - 80.0, 4.0)
		_down.position = Vector2(size.x - 42.0, 4.0)
		for one: DockButton in [_up, _down]:
			one.size = Vector2(38.0, tall)

	func _move(by: int) -> void:
		AudioManager.click()
		Automator.move_line(index, by)

	func line() -> Dictionary:
		var lines := Automator.lines()
		return lines[index] if index < lines.size() else {}

	func refresh() -> void:
		var now := line()
		if now.is_empty() or _omen == null:
			return
		var wait := ceili(Automator.waits(index))
		if page.battle != null:
			_holds = Automator.holds(now["omen"], page.battle) and wait == 0
			_can = Automator.can_do(now["order"], page.battle)
		var tell := [now["omen"], now["order"], _holds, _can, wait, Automator.on, index, Automator.lines().size(),
			Hero.known_skills().size()]
		if tell == _told:
			return
		_told = tell
		for one: CanvasItem in [self, _omen, _order, _up, _down]:
			one.queue_redraw()

	func _process(delta: float) -> void:
		if lit > 0.0:
			lit = maxf(lit - delta * 3.0, 0.0)
			queue_redraw()

	func _draw() -> void:
		var edge := UiTheme.BORDER.lerp(UiTheme.GOOD, lit)
		draw_style_box(PageArt.block(UiTheme.PANEL_RAISED.lerp(UiTheme.GOOD, lit * 0.25), edge, Color("#201819")),
			Rect2(Vector2.ZERO, size))
		PageArt.line(self, str(index + 1), Rect2(2.0, 4.0, 21.0, size.y - 12.0), 15, UiTheme.TEXT_DIM,
			HORIZONTAL_ALIGNMENT_CENTER)
		# From when to what.
		var at := Vector2(_order.position.x - 6.0, size.y * 0.5 - 2.0)
		draw_colored_polygon(PackedVector2Array([at + Vector2(-4.0, -7.0), at + Vector2(4.0, 0.0),
			at + Vector2(-4.0, 7.0)]), UiTheme.ACCENT if _holds else UiTheme.BORDER_BRIGHT)

	func _draw_half(what: String) -> void:
		var button := _omen if what == "omen" else _order
		var data := Content.line_part(what, String(line().get(what, "")))
		if data.is_empty():
			return
		var ready := (_holds if what == "omen" else _can) and Automator.on
		var colour := Color("#473a3c") if what == "omen" else UiTheme.BUTTON
		var room := button.face(colour, UiTheme.ACCENT if ready else colour.lightened(0.18), colour.darkened(0.5), 10.0, 3.0)
		var middle := room.get_center().y
		AutomatorPage.paint_part(button, data, Rect2(5.0, middle - 17.0, 32.0, 32.0))
		var words := String(data["name"])
		var tint := UiTheme.TEXT
		if what == "omen" and Automator.waits(index) > 0.0:
			words = "In %d s" % ceili(Automator.waits(index))
			tint = UiTheme.TEXT_DIM
		elif what == "order" and not Content.skill(data["id"]).is_empty() and not Hero.knows(data["id"]):
			tint = UiTheme.BAD  # He has yet to learn it.
		PageArt.lines(button, words, Rect2(42.0, middle - 19.0, room.size.x - 46.0, 38.0), 14, tint,
			HORIZONTAL_ALIGNMENT_LEFT, true, true)

	func _draw_way(way: int) -> void:
		var button := _up if way < 0 else _down
		var can := index + way >= 0 and index + way < Automator.lines().size()
		button.disabled = not can
		var middle := button.size * 0.5
		button.draw_polyline(PackedVector2Array([middle + Vector2(-8.0, -5.0 * way), middle + Vector2(0.0, 5.0 * way),
			middle + Vector2(8.0, -5.0 * way)]), UiTheme.ACCENT_GLOW if can else Color(UiTheme.BORDER, 0.8), 4.5, true)


# ------------------------------------------------------------------- choosing

## All the omens, or all the orders, that he has, over the page; and at the end, if
## there are more, the way to where they are to be had.
class Picker:
	extends Control

	const HEAD := 50.0
	const TALL := 54.0

	var page: AutomatorPage
	var _part: String = "omen"
	## Which line it is for; -1 is a new one, and `_omen` what was chosen for it.
	var _index: int = -1
	var _omen: String = ""
	var _title: Control
	var _back: Button
	var _drop: Button
	var _scroll: ScrollContainer
	var _grid: GridContainer

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _ready() -> void:
		_title = Control.new()
		_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_title.draw.connect(_draw_title)
		add_child(_title)
		_back = DockPage.button("Back", UiTheme.BUTTON, 72.0)
		_back.pressed.connect(func() -> void:
			AudioManager.click()
			hide())
		add_child(_back)
		_drop = DockPage.button("Remove", UiTheme.BAD.darkened(0.35), 92.0)
		_drop.pressed.connect(func() -> void:
			AudioManager.click()
			hide()
			Automator.drop_line(_index))
		add_child(_drop)
		_scroll = UiTheme.scroller()
		_scroll.scroll_deadzone = 10
		add_child(_scroll)
		_grid = GridContainer.new()
		_grid.columns = 2
		_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_grid.add_theme_constant_override("h_separation", 6)
		_grid.add_theme_constant_override("v_separation", 6)
		_scroll.add_child(_grid)
		resized.connect(_lay)
		_lay()

	func _lay() -> void:
		_back.position = Vector2(0.0, 0.0)
		_back.size = Vector2(72.0, 44.0)
		_drop.size = Vector2(92.0, 44.0)
		_drop.position = Vector2(size.x - 92.0, 0.0)
		_title.position = Vector2(82.0, 0.0)
		_title.size = Vector2(maxf(size.x - 82.0 - (102.0 if _drop.visible else 0.0), 10.0), 44.0)
		_scroll.position = Vector2(0.0, HEAD)
		_scroll.size = Vector2(size.x, maxf(size.y - HEAD, 0.0))

	func ask(part: String, index: int) -> void:
		_part = part
		_index = index
		_drop.visible = index >= 0
		_lay()
		for old: Node in _grid.get_children():
			_grid.remove_child(old)
			old.queue_free()
		var now := String(Automator.lines()[index][part]) if index >= 0 else ""
		var more := ""
		for his: bool in [true]:
			for data: Dictionary in Content.automator[part + "s"]:
				if not Automator.owns(part, data["id"]):
					if more.is_empty():
						more = String(data["id"])
					continue
				var one := DockButton.new()
				one.custom_minimum_size = Vector2(0.0, TALL)
				one.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				one.tooltip_text = data["words"]
				one.draw.connect(_draw_choice.bind(one, data, his, data["id"] == now))
				one.pushed.connect(_on_choice.bind(String(data["id"]), his).unbind(1))
				_grid.add_child(one)
		if not more.is_empty():
			var lead := DockPage.button("More in its tree", UiTheme.BUTTON)
			lead.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			lead.custom_minimum_size = Vector2(0.0, TALL)
			lead.pressed.connect(_on_choice.bind(more, false))
			_grid.add_child(lead)
		_scroll.scroll_vertical = 0
		_title.queue_redraw()
		show()

	func _on_choice(id: String, his: bool) -> void:
		AudioManager.click()
		if not his:
			page._to_tree(Automator.teacher(_part, id))
			return
		if _index >= 0:
			hide()
			Automator.change_line(_index, _part, id)
		elif _part == "omen":
			_omen = id
			ask("order", -1)
		else:
			hide()
			Automator.add_line(_omen, id, Automator.good_place())

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), UiTheme.PANEL)

	func _draw_title() -> void:
		PageArt.line(_title, "When?" if _part == "omen" else "Do what?", Rect2(Vector2.ZERO, _title.size), 21, UiTheme.TEXT)

	func _draw_choice(button: DockButton, data: Dictionary, his: bool, chosen: bool) -> void:
		var colour := UiTheme.PANEL.lightened(0.02) if not his else Color("#473a3c") if _part == "omen" else UiTheme.BUTTON
		var room := button.face(colour, UiTheme.ACCENT if chosen else colour.lightened(0.18), colour.darkened(0.5), 12.0, 4.0)
		var middle := room.get_center().y
		AutomatorPage.paint_part(button, data, Rect2(6.0, middle - 18.0, 34.0, 34.0),
			Color.WHITE if his else Color(0.6, 0.57, 0.53, 0.8))
		PageArt.lines(button, String(data["name"]), Rect2(46.0, middle - 20.0,
			room.size.x - 50.0 - (22.0 if not his else 0.0), 40.0), 15, UiTheme.TEXT if his else UiTheme.TEXT_FAINT,
			HORIZONTAL_ALIGNMENT_LEFT, true, true)
		if not his:
			TreeIcons.paint(button, "lock", Rect2(room.size.x - 27.0, middle - 12.0, 24.0, 24.0))
