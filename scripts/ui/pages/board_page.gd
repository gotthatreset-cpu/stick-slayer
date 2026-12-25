class_name BoardPage
extends DockPage
## The leaderboard: everybody who has an account and a name, the furthest first.
## Board knows; this shows it, and says what is missing when it cannot.

const TALL := 52.0
const HEAD := 66.0

var _head: Control
var _act: Button
var _column: VBoxContainer
var _say: Label
var _more: Button
var _rows: Array[Row] = []


func build() -> void:
	_head = Control.new()
	_head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_head.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_head.draw.connect(_draw_head)
	add_child(_head)
	_act = button("", UiTheme.ACCENT)
	_act.mouse_filter = Control.MOUSE_FILTER_STOP
	_act.pressed.connect(_to_account)
	add_child(_act)
	_column = list(HEAD + 8.0, 5)
	_say = UiTheme.body("")
	_say.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_say.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_say.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_column.add_child(_say)
	_more = button("Further down")
	_more.pressed.connect(func() -> void:
		AudioManager.click()
		Board.look(true))
	_column.add_child(_more)
	foot(_column)
	resized.connect(_lay)
	Board.changed.connect(_on_changed)
	Account.changed.connect(_on_changed)
	_lay()


func _exit_tree() -> void:
	for one: Signal in [Board.changed, Account.changed]:
		if one.is_connected(_on_changed):
			one.disconnect(_on_changed)


func _on_changed() -> void:
	if is_visible_in_tree():
		refresh()
	else:
		dirty = true


func _lay() -> void:
	_head.size = Vector2(size.x, HEAD)
	_act.size = Vector2(134.0, 48.0)
	_act.position = Vector2(size.x - 144.0, 7.0)


func shown() -> void:
	Board.look()
	(_column.get_parent() as ScrollContainer).scroll_vertical = 0


## A name is chosen on the account page, which is on the title.
func _to_account() -> void:
	AudioManager.click()
	(get_tree().get_first_node_in_group("pause_menu") as Node).call("_to_account")


func refresh() -> void:
	_act.visible = not Account.is_in() or Board.known and Board.title.is_empty()
	_act.text = "Choose a name" if Account.is_in() else "Log in"
	_head.queue_redraw()
	var words := ""
	if not Account.is_in():
		words = "Every player with an account is on it. Log in or make an account, and choose a name for yourself."
	elif Board.rows.is_empty():
		match Board.state:
			Board.State.BUSY, Board.State.IDLE:
				words = "Asking who has come how far..."
			Board.State.OFFLINE:
				words = "No connection. Look again in a moment."
			Board.State.SHUT:
				words = "The leaderboard is not open yet. Come back later."
			_:
				words = "Nobody is on it yet. Be the first."
	_say.text = words
	_say.visible = not words.is_empty()
	var many := Board.rows.size() if Account.is_in() else 0
	while _rows.size() < many:
		var row := Row.new()
		_column.add_child(row)
		_column.move_child(row, _rows.size() + 1)
		_rows.append(row)
	for i in _rows.size():
		_rows[i].visible = i < many
		if i < many:
			_rows[i].tell(i + 1, Board.rows[i])
	_more.visible = many > 0 and Board.more
	_more.disabled = Board.state == Board.State.BUSY


func _draw_head() -> void:
	_head.draw_style_box(PageArt.block(UiTheme.PANEL_RAISED.lerp(UiTheme.ACCENT, 0.10), UiTheme.ACCENT_DIM, Color("#201819")),
		Rect2(Vector2.ZERO, _head.size))
	TreeIcons.paint(_head, "crown", Rect2(8.0, 7.0, 48.0, 48.0))
	var across := _head.size.x - 66.0 - (152.0 if _act.visible else 10.0)
	var called := Board.title if Account.is_in() and not Board.title.is_empty() else "Leaderboard"
	var words := "The furthest anybody has come."
	if Account.is_in() and not Board.title.is_empty():
		words = Board.where(Hero.furthest())
		if Board.place > 0:
			words = "Number %d, at %s" % [Board.place, Board.where(int(Board._mine.get("depth", 1))).to_lower()]
	PageArt.line(_head, called, Rect2(64.0, 8.0, across, 26.0), 20, UiTheme.TEXT)
	PageArt.line(_head, words, Rect2(64.0, 33.0, across, 20.0), 14, UiTheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, false)


class Row:
	extends Control

	const MEDALS: Array[Color] = [Color("#ffce4a"), Color("#c8d2dc"), Color("#d0884c")]

	var _place: int = 0
	var _card: Dictionary = {}

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_PASS
		custom_minimum_size = Vector2(0.0, TALL)

	func tell(place: int, card: Dictionary) -> void:
		if place != _place or card != _card:
			_place = place
			_card = card
			queue_redraw()

	func _draw() -> void:
		var mine: bool = _card["who"] == Account.uid
		var top := _place <= MEDALS.size()
		var colour := MEDALS[_place - 1] if top else UiTheme.BORDER_BRIGHT
		draw_style_box(PageArt.flat(UiTheme.PANEL_RAISED.lerp(UiTheme.ACCENT, 0.22) if mine
			else UiTheme.PANEL.lightened(0.04), 12.0, UiTheme.ACCENT if mine else UiTheme.BORDER, 2),
			Rect2(Vector2.ZERO, size))
		var middle := Vector2(30.0, size.y * 0.5)
		if top:
			draw_circle(middle, 18.0, colour.darkened(0.35), true, -1.0, true)
			draw_circle(middle, 15.0, colour, true, -1.0, true)
		PageArt.line(self, str(_place), Rect2(8.0, 0.0, 44.0, size.y), 18 if top else 16,
			UiTheme.INK if top else UiTheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER)
		var far := Board.where(int(_card["depth"]))
		var wide := PageArt.width(far, 15)
		var left := 60.0
		var path := String(_card.get("path", ""))
		if not path.is_empty():
			PathIcons.paint(self, "path_" + path, Rect2(56.0, size.y * 0.5 - 16.0, 32.0, 32.0))
			left = 94.0
		PageArt.line(self, String(_card["name"]), Rect2(left, 0.0, size.x - left - 120.0 - 22.0, size.y), 18,
			UiTheme.ACCENT_GLOW if mine else UiTheme.TEXT)
		var from := size.x - 12.0 - maxf(wide, 120.0)
		PageArt.line(self, far, Rect2(from, 5.0, maxf(wide, 120.0), 23.0), 15, UiTheme.TEXT, HORIZONTAL_ALIGNMENT_RIGHT)
		PageArt.line(self, "level %d" % int(_card["level"]), Rect2(from, 26.0, maxf(wide, 120.0), 18.0), 13,
			UiTheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_RIGHT, false)
