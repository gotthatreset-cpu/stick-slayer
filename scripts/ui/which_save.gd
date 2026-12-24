class_name WhichSave
extends CanvasLayer
## A save went on here and on another device: which of them is he? Asked by
## Account, over whatever is on the screen, with the fight waiting behind it.

## "here", "online", "both" or "later".
signal chosen(which: String)

var _index: int
var _here: Dictionary
var _online: Dictionary
var _room: bool
var _was_paused: bool = false
var _card: PanelContainer
var _dim: ColorRect


func _init(index: int, here: Dictionary, online: Dictionary, room: bool) -> void:
	_index = index
	_here = here
	_online = online
	_room = room


func _ready() -> void:
	layer = 110
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("which_save")
	_was_paused = get_tree().paused
	get_tree().paused = true
	_dim = ColorRect.new()
	_dim.color = Color(UiTheme.BACKDROP, 0.82)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_dim)
	_card = PanelContainer.new()
	_card.add_theme_stylebox_override("panel", UiTheme.panel_look(22.0, 20.0))
	add_child(_card)
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 12)
	_card.add_child(page)
	page.add_child(UiTheme.page_title("Two of him", "saves"))
	page.add_child(_line("Save %d went on here and on another device. Which one goes on?" % (_index + 1), UiTheme.TEXT))
	var pair := HBoxContainer.new()
	pair.add_theme_constant_override("separation", 12)
	page.add_child(pair)
	_side(pair, "This device", _here, Num.format(float(_here["gold"])), int(_here["saved_unix"]), float(_here["play_time"]))
	_side(pair, "Online", _online, String(_online["gold"]), int(_online["saved"]), float(_online["play"]))
	if _room:
		_button(page, "Keep both", "both", true)
		page.add_child(_line("The one from this device moves to an empty save.", UiTheme.TEXT_DIM))
	var two := HBoxContainer.new()
	two.add_theme_constant_override("separation", 12)
	page.add_child(two)
	_button(two, "Only this device's", "here", false)
	_button(two, "Only the online one", "online", false)
	_button(page, "Ask me later", "later", false)
	UiTheme.apply_to(self)
	get_viewport().size_changed.connect(_place)
	_place()
	_place.call_deferred()
	UiTheme.arrive(_card, _dim)


func _place() -> void:
	Platform.fit(_card, Vector2(560.0, _card.get_combined_minimum_size().y))


func _line(text: String, colour: Color) -> Label:
	var label := UiTheme.body(text)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", colour)
	return label


func _side(pair: Container, called: String, about: Dictionary, gold: String, saved: int, play: float) -> void:
	var box := PanelContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_stylebox_override("panel", UiTheme.row_look(UiTheme.BORDER_BRIGHT))
	pair.add_child(box)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 2)
	box.add_child(column)
	var head := UiTheme.heading(called)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(head)
	column.add_child(_line("World %d, stage %d" % [int(about["world"]), int(about["stage"])], UiTheme.TEXT))
	column.add_child(_line("Level %d" % int(about["level"]), UiTheme.TEXT))
	column.add_child(_line("%s gold" % gold, UiTheme.TEXT_DIM))
	column.add_child(_line("%s played" % Num.format_duration(play), UiTheme.TEXT_DIM))
	column.add_child(_line(SaveSlotsPanel._ago(saved), UiTheme.TEXT_DIM))


func _button(parent: Node, text: String, which: String, main: bool) -> void:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size = Vector2(0.0, 54.0)
	button.add_theme_font_size_override("font_size", 19 if main else 17)
	if main:
		UiTheme.primary(button)
	button.pressed.connect(_choose.bind(which))
	parent.add_child(button)


## Esc, or Back on Android, puts it off.
func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null:
		return
	get_viewport().set_input_as_handled()
	if key.pressed and not key.echo and key.keycode == KEY_ESCAPE:
		_choose("later")


func _choose(which: String) -> void:
	if is_queued_for_deletion():
		return
	AudioManager.click()
	get_tree().paused = _was_paused
	queue_free()
	chosen.emit(which)
