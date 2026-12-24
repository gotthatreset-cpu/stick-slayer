class_name WelcomeBack
extends Control
## "While you were away": what he earned, and why it is not more than it is.
## The game goes on behind it. A tap anywhere puts it away.

var _earned: Dictionary
var _card: PanelContainer
var _dim: ColorRect
var _gold: Label
var _xp: Label
var _clock: float = 0.0


func _init(earned: Dictionary) -> void:
	_earned = earned
	name = "WelcomeBack"
	mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UiTheme.theme
	_dim = ColorRect.new()
	_dim.color = Color(UiTheme.BACKDROP, 0.62)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dim)

	_card = PanelContainer.new()
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_theme_stylebox_override("panel", UiTheme.panel_look(26.0, 22.0))
	add_child(_card)
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 12)
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(page)

	var top := UiTheme.page_title("Welcome back", "away")
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	page.add_child(top)
	var away := int(_earned.get("seconds", 0))
	page.add_child(_line("He kept at it for %s without you." % _time_words(away),
		UiTheme.TEXT))

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	page.add_child(row)
	_gold = _figure(row, "gold", "gold", UiTheme.ACCENT_GLOW)
	_xp = _figure(row, "level", "experience", Color("#8df0d4"))

	var why := "Half pace while you are gone."
	if bool(_earned.get("capped", false)):
		why = "Half pace while you are gone, and after eight hours even he has to sleep."
	page.add_child(_line(why, UiTheme.TEXT_DIM))

	var thanks := Button.new()
	thanks.text = "Onward"
	thanks.focus_mode = Control.FOCUS_NONE
	thanks.custom_minimum_size = Vector2(0.0, 60.0)
	thanks.add_theme_font_size_override("font_size", 22)
	UiTheme.primary(thanks)
	thanks.pressed.connect(close)
	page.add_child(thanks)

	get_viewport().size_changed.connect(_place)
	_place()
	_place.call_deferred()
	UiTheme.arrive(_card, _dim)


func _place() -> void:
	var view := get_viewport_rect().size
	var wide := minf(440.0, view.x - 36.0)
	_card.size = Vector2(wide, 0.0)
	var safe := Layout.safe(view)
	_card.position = (safe.get_center() - _card.size * 0.5).round()
	_card.pivot_offset = _card.size * 0.5


func _line(text: String, colour: Color) -> Label:
	var label := UiTheme.body(text)
	label.add_theme_color_override("font_color", colour)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _figure(row: Container, icon: String, what: String, colour: Color) -> Label:
	var box := PanelContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_stylebox_override("panel", UiTheme.row_look(colour))
	row.add_child(box)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 0)
	box.add_child(column)
	var picture := UiIcons.image(icon, 46.0)
	picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(picture)
	var number := UiTheme.embolden(_line("", colour))
	number.add_theme_font_size_override("font_size", 25)
	number.autowrap_mode = TextServer.AUTOWRAP_OFF
	number.clip_text = true
	column.add_child(number)
	column.add_child(_line(what, UiTheme.TEXT_DIM))
	return number


static func _time_words(seconds: int) -> String:
	@warning_ignore("integer_division")
	var minutes := maxi(seconds / 60, 1)
	if minutes < 60:
		return "%d minute%s" % [minutes, "" if minutes == 1 else "s"]
	@warning_ignore("integer_division")
	var hours := minutes / 60
	if hours < 48:
		var rest := minutes % 60
		return "%d hour%s%s" % [hours, "" if hours == 1 else "s",
			"" if rest == 0 or hours > 9 else " and %d minute%s" % [rest, "" if rest == 1 else "s"]]
	@warning_ignore("integer_division")
	return "%d days" % (hours / 24)


## The figures run up, because that is the nice part.
func _process(delta: float) -> void:
	if _clock > 1.3:
		return
	_clock += delta
	var way := 1.0 - pow(1.0 - clampf((_clock - 0.2) / 1.0, 0.0, 1.0), 3.0)
	_gold.text = "+" + Num.format(float(_earned.get("gold", 0.0)) * way)
	_xp.text = "+" + Num.format(float(_earned.get("xp", 0.0)) * way)


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == KEY_ESCAPE and _clock > 0.5:
		get_viewport().set_input_as_handled()
		close()


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed:
		accept_event()
		if _clock > 0.5:
			close()


func close() -> void:
	if not is_inside_tree() or is_queued_for_deletion():
		return
	AudioManager.click()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.16)
	tween.tween_callback(queue_free)
