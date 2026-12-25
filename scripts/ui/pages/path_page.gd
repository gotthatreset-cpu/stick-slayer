class_name PathPage
extends DockPage
## The five paths: which one he is on, and the 25 steps along it. They all have
## the same shape, a row for his gift and one for each of his four skills. Going
## over to another costs nothing, as every path keeps what he has learnt on it.

const HEAD := 62.0
const STRIP := 78.0  ## At least: it grows with its words.
const MOST := 104.0
const NAME_ROOM := 69.0  ## Across, for the name of a step on the narrowest phone.
const ROW := 62.0

var chosen: String = ""

var _choosing: bool = false
var _head: Control
var _other: Button
var _face: Button
var _cards: VBoxContainer
var _card_of: Dictionary = {}
var _board: Control
var _scroll: ScrollContainer
var _steps: Dictionary = {}  # "column row" -> DockButton
var _strip: Control
var _learn: Button


func build() -> void:
	_head = Control.new()
	_head.mouse_filter = Control.MOUSE_FILTER_PASS
	_head.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_head.draw.connect(_draw_head)
	add_child(_head)
	_other = button("Other paths", UiTheme.BUTTON, 112.0)
	_other.pressed.connect(func() -> void:
		AudioManager.click()
		_choosing = not _choosing
		refresh())
	_head.add_child(_other)
	_face = button("His looks", UiTheme.BUTTON, 104.0)
	_face.pressed.connect(func() -> void:
		AudioManager.click()
		Hero.path_face = not Hero.path_face
		EventBus.path_chosen.emit(Hero.path)
		refresh())
	_head.add_child(_face)
	_cards = list(HEAD + 6.0)
	for data: Dictionary in Content.paths:
		var card := Card.new()
		card.page = self
		card.data = data
		_cards.add_child(card)
		_card_of[data["id"]] = card
	foot(_cards)
	_scroll = UiTheme.scroller()
	_scroll.scroll_deadzone = 10
	_scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_scroll)
	_scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_scroll.offset_top = HEAD + 6.0
	_board = Control.new()
	_board.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_board.mouse_filter = Control.MOUSE_FILTER_PASS
	_board.draw.connect(_draw_board)
	_board.resized.connect(_lay)
	_scroll.add_child(_board)
	# The same 25 places for every path.
	for node: Dictionary in Content.paths[0]["nodes"]:
		var step := DockButton.new()
		var where := "%d %d" % [node["column"], node["row"]]
		step.draw.connect(_draw_step.bind(step, where))
		step.pushed.connect(_on_step.bind(where).unbind(1))
		_board.add_child(step)
		_steps[where] = step
	_strip = Control.new()
	_strip.mouse_filter = Control.MOUSE_FILTER_STOP
	_strip.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_strip.draw.connect(_draw_strip)
	add_child(_strip)
	_learn = button("Learn", UiTheme.ACCENT, 104.0)
	_learn.mouse_filter = Control.MOUSE_FILTER_STOP
	_learn.pressed.connect(_on_learn)
	_strip.add_child(_learn)
	resized.connect(_lay)
	EventBus.path_chosen.connect(_on_chosen)
	_lay()


func _exit_tree() -> void:
	if EventBus.path_chosen.is_connected(_on_chosen):
		EventBus.path_chosen.disconnect(_on_chosen)


func _on_chosen(_id: String) -> void:
	chosen = ""
	dirty = true


func _node(where: String) -> Dictionary:
	for node: Dictionary in Content.path(Hero.path).get("nodes", []):
		if "%d %d" % [node["column"], node["row"]] == where:
			return node
	return {}


func _lay() -> void:
	if _learn == null or size.x < 8.0:
		return
	_head.size = Vector2(size.x, HEAD)
	_other.size = Vector2(112.0, 48.0)
	_other.position = Vector2(size.x - 114.0, 5.0)
	_face.size = Vector2(104.0, 48.0)
	_face.position = Vector2(size.x - 224.0, 5.0)
	_board.custom_minimum_size = Vector2(0.0, ROW * 6.0 + (_strip_tall() if not chosen.is_empty() else 0.0))
	var across := _board.size.x
	var first := 118.0
	var each := (across - first - 6.0) / 4.0
	for where: String in _steps:
		var column := where.get_slice(" ", 0).to_int()
		var row := where.get_slice(" ", 1).to_int()
		var step: DockButton = _steps[where]
		if row == 5:  # The last of all has the foot of the board to itself.
			step.position = Vector2(first + 6.0, ROW * 5.0 + 3.0)
			step.size = Vector2(across - first - 6.0, ROW - 8.0)
		elif row == 0:
			step.position = Vector2(0.0, ROW * column + 3.0)
			step.size = Vector2(first, ROW - 8.0)
		else:
			step.position = Vector2(first + 6.0 + each * (row - 1) + 3.0, ROW * column + 3.0)
			step.size = Vector2(each - 6.0, ROW - 8.0)
	var tall := _strip_tall()
	_strip.size = Vector2(size.x, tall)
	_strip.position = Vector2(0.0, size.y - tall)
	_learn.size = Vector2(112.0, 50.0)
	_learn.position = Vector2(size.x - 122.0, (tall - 4.0 - 50.0) * 0.5)


func refresh() -> void:
	var none := Hero.path.is_empty()
	var picking := none or _choosing
	(_cards.get_parent() as Control).visible = picking
	_scroll.visible = not picking
	_other.visible = not none
	_other.text = "Back" if _choosing else "Other paths"
	_face.visible = not none and not _choosing
	_face.text = "In his gear" if Hero.path_face else "As he is"
	_strip.visible = not picking and not chosen.is_empty()
	_head.queue_redraw()
	if picking:
		for id: String in _card_of:
			(_card_of[id] as Card).refresh()
		return
	_lay()
	_board.queue_redraw()
	for where: String in _steps:
		(_steps[where] as DockButton).queue_redraw()
	if _strip.visible:
		var node := _node(chosen)
		_learn.visible = not Hero.has_step(node["id"])
		_learn.disabled = Hero.path_points() <= 0 or not Hero.can_step(node["id"])
		_strip.queue_redraw()


func choose(id: String) -> void:
	if id == Hero.path or Hero.choose_path(id):
		_choosing = false
		AudioManager.play("chime_great", 0.8)
		EventBus.screen_flash_requested.emit(Color(Color(String(Content.path(id)["colour"])), 0.25), 0.4)
		if Hero.path_steps(id) == 0:
			chosen = "1 0"  # What there is to begin with.
		refresh()


func _on_step(where: String) -> void:
	var node := _node(where)
	if node.is_empty():
		return
	if where == chosen and Hero.path_points() > 0 and Hero.can_step(node["id"]):
		_on_learn()
		return
	AudioManager.click()
	chosen = where
	refresh()
	_into_sight.call_deferred(_steps[where])


## Clear of the strip, which lies over the foot of the board.
func _into_sight(step: DockButton) -> void:
	await get_tree().process_frame  # The board has just grown by the strip.
	var room := _scroll.size.y - _strip.size.y - 6.0
	var low := step.position.y + step.size.y
	_scroll.scroll_vertical = clampi(_scroll.scroll_vertical, ceili(low - room), floori(maxf(step.position.y - 4.0, 0.0)))


func _on_learn() -> void:
	var node := _node(chosen)
	if node.is_empty() or not Hero.buy_step(node["id"]):
		return
	AudioManager.play("chime_good", 0.7)
	UiTheme.pop(_steps[chosen], 0.12)
	if node["big"]:
		EventBus.screen_flash_requested.emit(Color(Color(String(node["colour"])), 0.18), 0.35)
	refresh()


# --------------------------------------------------------------------- drawn

func _draw_head() -> void:
	var data := Content.path(Hero.path)
	if data.is_empty() or _choosing:
		_head.draw_style_box(PageArt.flat(Color(UiTheme.BACKDROP, 0.7), 14.0), Rect2(0.0, 0.0, size.x, HEAD - 4.0))
		PageArt.lines(_head, "Five paths, equally long and equally strong. He can go over to another whenever he likes, "
			+ "and keeps what he has learnt on each.", Rect2(12.0, 3.0, size.x - 24.0 - (118.0 if _other.visible else 0.0),
			HEAD - 10.0), 14, UiTheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, false, true)
		return
	var colour := Color(String(data["colour"]))
	PageArt.plate(_head, PathIcons.of("path_" + Hero.path), Rect2(0.0, 1.0, 56.0, 56.0), colour)
	var room := _face.position.x - 74.0
	PageArt.line(_head, String(data["name"]), Rect2(66.0, 3.0, room, 26.0), 20, UiTheme.TEXT)
	var points := Hero.path_points()
	var words := "%d step%s to take" % [points, "" if points == 1 else "s"]
	if points == 0:
		var every := int(Content.path_rules["levels_a_point"])
		words = "All 25 steps taken" if Hero.path_steps(Hero.path) >= 25 else "Next step at level %d" % (
			int(Content.path_rules["opens_at"]) + every * Hero.path_points_ever())
	PageArt.line(_head, words, Rect2(66.0, 31.0, room, 20.0), 14,
		UiTheme.ACCENT_GLOW if points > 0 else UiTheme.TEXT_DIM)


func _draw_board() -> void:
	var data := Content.path(Hero.path)
	if data.is_empty():
		return
	var colour := Color(String(data["colour"]))
	# His gift, at the head of its row: there from the start.
	var box := Rect2(0.0, 3.0, 118.0, ROW - 8.0)
	_board.draw_style_box(PageArt.block(colour.darkened(0.5), colour.lightened(0.1), colour.darkened(0.75), 12.0, 4.0), box)
	PathIcons.paint(_board, "path_" + Hero.path, Rect2(4.0, 6.0, 44.0, 44.0))
	PageArt.lines(_board, String(data["gift"]), Rect2(50.0, 5.0, 64.0, ROW - 16.0), 14, UiTheme.TEXT,
		HORIZONTAL_ALIGNMENT_LEFT, true, true)
	for column in 5:
		var y := ROW * (column + 0.5) - 1.0
		_board.draw_line(Vector2(110.0, y), Vector2(_board.size.x - 20.0, y), Color(colour.darkened(0.35), 0.9), 5.0)
	var left := ROW * 5.0 + 3.0
	PageArt.lines(_board, "%d of 25" % Hero.path_steps(Hero.path), Rect2(4.0, left, 108.0, ROW - 8.0), 15,
		UiTheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER, true, true)


func _draw_step(step: DockButton, where: String) -> void:
	var node := _node(where)
	if node.is_empty():
		return
	var colour := Color(String(node["colour"]))
	var mine := Hero.has_step(node["id"])
	var can := Hero.can_step(node["id"])
	var ready := can and Hero.path_points() > 0
	var face := colour.darkened(0.30) if mine else UiTheme.PANEL_RAISED if can else UiTheme.PANEL.darkened(0.08)
	var rim := colour.lightened(0.35) if mine else UiTheme.ACCENT if ready else UiTheme.BORDER_BRIGHT if can else UiTheme.BORDER
	var room := step.face(face, rim, face.darkened(0.55), 12.0, 4.0)
	var ink := UiTheme.TEXT if mine or can else UiTheme.TEXT_FAINT
	if node["big"] and int(node["row"]) == 0:
		var side := room.size.y - 8.0
		PathIcons.paint(step, String(node["icon"]), Rect2(4.0, room.position.y + 4.0, side, side),
			Color.WHITE if mine or can else Color(0.55, 0.5, 0.5))
		PageArt.lines(step, String(node["name"]), Rect2(side + 7.0, room.position.y + 2.0, room.size.x - side - 11.0,
			room.size.y - 4.0), 14, ink, HORIZONTAL_ALIGNMENT_LEFT, true, true)
	else:
		PageArt.lines(step, String(node["name"]), Rect2(5.0, room.position.y + 2.0, room.size.x - 10.0, room.size.y - 4.0),
			13 if node["row"] != 5 else 16, ink, HORIZONTAL_ALIGNMENT_CENTER, true, true)
	if where == chosen:
		step.draw_style_box(PageArt.flat(Color.TRANSPARENT, 13.0, Color.WHITE, 3), Rect2(Vector2.ZERO, step.size).grow(1.0))


static func step_words(node: Dictionary) -> String:
	return StatWords.skill(String(node["icon"])) if node["big"] and int(node["row"]) == 0 else String(node["blurb"])


func _why_not(node: Dictionary) -> String:
	if Hero.has_step(node["id"]) or Hero.can_step(node["id"]):
		return ""
	var lacking := int(node["after"]) - Hero.path_steps(Hero.path)
	return "Opens after %d more step%s." % [lacking, "" if lacking == 1 else "s"] if lacking > 0 \
		else "Take the one before it first."


func _strip_tall() -> float:
	var node := _node(chosen)
	if node.is_empty():
		return STRIP
	var across := size.x - 76.0 - 130.0
	return maxf(STRIP, 36.0 + PageArt.tall(step_words(node), across, 13) + (0.0 if _why_not(node).is_empty() else 18.0))


func _draw_strip() -> void:
	var node := _node(chosen)
	if node.is_empty():
		return
	var colour := Color(String(node["colour"]))
	_strip.draw_style_box(PageArt.flat(Color("#171112"), 18.0), Rect2(Vector2.ZERO, _strip.size).grow(3.0))
	_strip.draw_style_box(PageArt.block(UiTheme.PANEL_RAISED, colour, UiTheme.BACKDROP, 16.0, 4.0),
		Rect2(Vector2.ZERO, _strip.size))
	var icon := String(node["icon"])
	PageArt.plate(_strip, PathIcons.of(icon if PathIcons.has(icon) else "path_" + Hero.path), Rect2(10.0, 9.0, 56.0, 56.0), colour)
	var across := _strip.size.x - 76.0 - (130.0 if _learn.visible else 96.0)
	PageArt.line(_strip, String(node["name"]), Rect2(76.0, 6.0, across, 24.0), 18, UiTheme.TEXT)
	var why := _why_not(node)
	var under := 0.0 if why.is_empty() else 18.0
	PageArt.lines(_strip, step_words(node), Rect2(76.0, 29.0, across, _strip.size.y - 35.0 - under), 14, UiTheme.TEXT_DIM)
	if not why.is_empty():
		PageArt.line(_strip, why, Rect2(76.0, _strip.size.y - 27.0, across, 18.0), 14, UiTheme.ACCENT_GLOW, HORIZONTAL_ALIGNMENT_LEFT, false)
	if not _learn.visible:
		PageArt.tag(_strip, "Learnt", Vector2(_strip.size.x - 12.0, 26.0), 15, UiTheme.GOOD, UiTheme.INK, true)


## One of the five, to choose from.
class Card:
	extends Control

	const TALL := 128.0

	var page: PathPage
	var data: Dictionary = {}
	var _go: Button
	var _told: Array = []

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_PASS
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		custom_minimum_size = Vector2(0.0, TALL)
		_go = DockPage.button("Choose", UiTheme.ACCENT, 104.0)
		_go.pressed.connect(func() -> void: page.choose(String(data["id"])))
		add_child(_go)
		resized.connect(_lay)
		_lay()

	func _lay() -> void:
		_go.size = Vector2(108.0, 48.0)
		_go.position = Vector2(size.x - 120.0, 10.0)

	func refresh() -> void:
		var here: bool = Hero.path == data["id"]
		var now := [here, Hero.path_steps(data["id"])]
		if now == _told:
			return
		_told = now
		_go.text = "On it" if here else "Choose"
		UiTheme.tint(_go, UiTheme.BUTTON if here else UiTheme.ACCENT, 8.0, 6.0)
		queue_redraw()

	func _draw() -> void:
		var colour := Color(String(data["colour"]))
		var here: bool = Hero.path == data["id"]
		draw_style_box(PageArt.block(UiTheme.PANEL_RAISED.lerp(colour, 0.14), UiTheme.ACCENT if here else colour,
			Color("#201819")), Rect2(Vector2.ZERO, size))
		var box := Rect2(8.0, 7.0, 108.0, 108.0)
		draw_style_box(PageArt.flat(colour.darkened(0.62), 16.0, colour.darkened(0.15), 2), box)
		var him := PathIcons.portrait(String(data["id"]))
		PageArt.picture(self, him if him != null else PathIcons.of("path_" + String(data["id"])), box.grow(-3.0))
		var x := 126.0
		var across := size.x - x - 128.0
		PageArt.line(self, String(data["name"]), Rect2(x, 8.0, across, 28.0), 21, UiTheme.TEXT)
		PageArt.line(self, "Path of %s" % data["art"], Rect2(x, 35.0, across, 20.0), 14, colour.lightened(0.35))
		PageArt.lines(self, String(data["gift_words"]), Rect2(x, 60.0, size.x - x - 12.0, 58.0), 14, UiTheme.TEXT_DIM)
