class_name SettingsPanel
extends VBoxContainer
## The options UI, built entirely in code.
##
## Used by both the pause menu and the main menu, which is why it is a plain
## VBoxContainer rather than its own screen: whoever shows it decides where it
## sits and what is behind it.
##
## Every control writes straight through to Settings and Settings saves
## immediately, so there is no Apply button and no way to lose a change by
## closing the window. The only thing that needs confirming is a rebind, and
## that confirms itself by waiting for a key.
##
## KEY REBINDING
##
## Clicking a binding puts the panel in capture mode: the next key or mouse
## button pressed becomes the binding. Escape cancels. A key already used by
## another action is refused and says which one has it, rather than silently
## stealing it and leaving the player without a way to pause.

const ROW_HEIGHT := 46.0
## A row is a label, a gap of 12 and a control, and has to fit the pause
## panel on an upright phone: 416 units.
const LABEL_WIDTH := 240.0
const CONTROL_WIDTH := 300.0
const NARROW_LABEL_WIDTH := 140.0
const NARROW_CONTROL_WIDTH := 250.0

const KEY_NAMES := {
	"attack": "Hit harder", "pause": "Pause", "auto_advance": "Go on by himself, or stay",
	"automator": "Automator on or off",
	"open_gear": "Gear", "open_tree": "The tree", "open_skills": "Skills",
	"open_worlds": "Worlds", "open_bazaar": "The bazaar",
}

## The action currently waiting for a key, or "" when not capturing.
var _capturing: String = ""
var _capture_button: Button
var _binding_buttons: Dictionary = {}  # action -> Button
var _conflict_label: Label

signal closed
## To the account page, wherever that is from here.
signal want_account
## In the game only: "looks" or "stats", as a page beside this one.
signal want_page(which: String)

## Whether there is a hero behind this, to dress and to count.
var in_game: bool = false


func _ready() -> void:
	add_theme_constant_override("separation", 4)
	_build()
	Settings.bindings_changed.connect(_refresh_bindings)
	Account.changed.connect(_on_account_changed)


func _exit_tree() -> void:
	if Account.changed.is_connected(_on_account_changed):
		Account.changed.disconnect(_on_account_changed)
	if Settings.bindings_changed.is_connected(_refresh_bindings):
		Settings.bindings_changed.disconnect(_refresh_bindings)


# ------------------------------------------------------------ key capture

func _input(event: InputEvent) -> void:
	if _capturing.is_empty():
		return
	if not event.is_pressed() or event.is_echo():
		return
	if not (event is InputEventKey or event is InputEventMouseButton):
		return

	get_viewport().set_input_as_handled()

	# Escape cancels rather than binding - otherwise the first thing anyone
	# does is accidentally bind Escape and lose the pause menu.
	if event is InputEventKey \
			and (event as InputEventKey).physical_keycode == KEY_ESCAPE:
		_end_capture("")
		return

	var action := _capturing
	var clash := Settings.conflicting_action(action, event)
	if not clash.is_empty():
		_end_capture("%s is already used by %s" % [
			Settings.binding_text(clash), _action_label(clash)
		])
		return

	Settings.rebind(action, event)
	_end_capture("")


func _begin_capture(action: String, button: Button) -> void:
	_capturing = action
	_capture_button = button
	button.text = "Press a key..."
	if _conflict_label != null:
		_conflict_label.text = "Escape to cancel."


func _end_capture(message: String) -> void:
	_capturing = ""
	_capture_button = null
	if _conflict_label != null:
		_conflict_label.text = message
	_refresh_bindings()


func is_capturing() -> bool:
	return not _capturing.is_empty()


# ------------------------------------------------------------------- building

func _build() -> void:
	for child: Node in get_children():
		child.queue_free()
	_binding_buttons.clear()

	if in_game:
		_heading("Him", "level")
		_build_hero_row()
	if Account.available():
		_heading("Account", "away")
		_build_account_row()
	_heading("Display", "screen")
	# A phone has one window, one size and no keyboard, so it is not offered
	# settings for them.
	if not Platform.is_handheld():
		_build_window_rows()
	_dropdown(
		"Picture quality", Settings.QUALITY_NAMES, Settings.quality,
		func(index: int) -> void:
			Settings.quality = index
			Settings.eased = 0  # He wants to see it.
			Settings.apply_quality()
			Settings.save_settings()
	)

	_heading("Sound", "sound")
	_volume("Everything", AudioManager.BUS_MASTER)
	_volume("Music", AudioManager.BUS_MUSIC)
	_volume("Effects", AudioManager.BUS_SFX)
	_volume("Ambience", AudioManager.BUS_AMBIENCE)

	_heading("The fight", "damage")
	_check("Damage numbers", Settings.show_damage_numbers,
		func(on: bool) -> void:
			Settings.show_damage_numbers = on
			Settings.changed.emit()
			Settings.save_settings()
	)
	_check("Less flashing and shaking", Settings.calm,
		func(on: bool) -> void:
			Settings.calm = on
			Settings.changed.emit()
			Settings.save_settings()
	)

	if not Platform.is_handheld():
		_build_control_rows()

	var reset_all := Button.new()
	reset_all.text = "Put every setting back"
	reset_all.focus_mode = Control.FOCUS_NONE
	reset_all.custom_minimum_size = Vector2(0.0, ROW_HEIGHT + 6.0)
	reset_all.pressed.connect(func() -> void:
		AudioManager.click()
		Settings.reset_to_defaults()
		_build()
	)
	add_child(reset_all)


func _build_hero_row() -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	add_child(row)
	for one: Array in [["looks", "Looks"], ["stats", "Stats"]]:
		if not Unlocks.has(one[0]):
			continue
		var go := Button.new()
		go.text = one[1]
		go.focus_mode = Control.FOCUS_NONE
		go.custom_minimum_size = Vector2(0.0, ROW_HEIGHT + 10.0)
		go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UiTheme.give_icon(go, TreeIcons.of("tab_" + String(one[0])), 32, false)
		UiTheme.hug(go)
		go.pressed.connect(func() -> void:
			AudioManager.click()
			want_page.emit(one[0]))
		row.add_child(go)


## Where most people look for it first.
func _build_account_row() -> void:
	var words := UiTheme.small(Account.words() if Account.is_in()
		else "Log in, and your saves follow you to every device.")
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(words)
	var go := Button.new()
	go.text = "Account" if Account.is_in() else "Log in or make an account"
	go.focus_mode = Control.FOCUS_NONE
	go.custom_minimum_size = Vector2(0.0, ROW_HEIGHT + 6.0)
	go.pressed.connect(func() -> void:
		AudioManager.click()
		want_account.emit())
	add_child(go)
	_account_words = words
	_account_button = go


var _account_words: Label
var _account_button: Button
func _on_account_changed() -> void:
	if is_instance_valid(_account_button):
		_account_words.text = Account.words() if Account.is_in() \
			else "Log in, and your saves follow you to every device."
		_account_button.text = "Account" if Account.is_in() else "Log in or make an account"


func _build_window_rows() -> void:
	_check("Fullscreen", Settings.fullscreen, func(on: bool) -> void:
		Settings.fullscreen = on
		Settings.apply_display()
		Settings.save_settings()
	)
	_dropdown(
		"Resolution", Settings.resolution_names(), Settings.resolution_index,
		func(index: int) -> void:
			Settings.resolution_index = index
			Settings.apply_display()
			Settings.save_settings()
	)
	_check("V-Sync", Settings.vsync, func(on: bool) -> void:
		Settings.vsync = on
		Settings.apply_display()
		Settings.save_settings()
	)


func _build_control_rows() -> void:
	_heading("Keys", "controls")
	_conflict_label = Label.new()
	_conflict_label.add_theme_font_size_override("font_size", UiTheme.FONT_SMALL)
	_conflict_label.add_theme_color_override("font_color", UiTheme.BAD)
	add_child(_conflict_label)

	for action: String in Settings.BINDABLE:
		_binding(action)

	var reset := Button.new()
	reset.text = "Reset all keys"
	reset.focus_mode = Control.FOCUS_NONE
	reset.custom_minimum_size = Vector2(0.0, ROW_HEIGHT)
	reset.pressed.connect(func() -> void:
		AudioManager.click()
		Settings.reset_all_bindings()
	)
	add_child(reset)


func _heading(text: String, icon: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.custom_minimum_size.y = 44.0
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	add_child(row)
	row.add_child(UiIcons.image(icon, 28.0))
	var label := UiTheme.heading(text)
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(label)
	var line := UiTheme.rule()
	line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(line)


func _control_width() -> float:
	return NARROW_CONTROL_WIDTH if Platform.is_portrait() else CONTROL_WIDTH


## One label-plus-control row. Returns the right-hand side to fill in.
func _row(text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.custom_minimum_size = Vector2(0.0, ROW_HEIGHT)
	add_child(row)

	var label := Label.new()
	label.text = text
	label.custom_minimum_size = Vector2(
		NARROW_LABEL_WIDTH if Platform.is_portrait() else LABEL_WIDTH, 0.0
	)
	# It takes up the slack, so that every control ends at the right edge.
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", UiTheme.TEXT)
	row.add_child(label)

	return row


func _check(text: String, value: bool, on_toggle: Callable) -> void:
	var row := _row(text)
	var box := CheckButton.new()
	box.button_pressed = value
	box.focus_mode = Control.FOCUS_NONE
	box.toggled.connect(func(pressed: bool) -> void:
		AudioManager.click()
		on_toggle.call(pressed)
	)
	row.add_child(box)


func _dropdown(
	text: String, options: Array, selected: int, on_select: Callable
) -> void:
	var row := _row(text)
	var menu := OptionButton.new()
	menu.focus_mode = Control.FOCUS_NONE
	menu.custom_minimum_size = Vector2(_control_width(), 0.0)
	for option: Variant in options:
		menu.add_item(String(option))
	menu.selected = clampi(selected, 0, options.size() - 1)
	menu.item_selected.connect(func(index: int) -> void:
		AudioManager.click()
		on_select.call(index)
	)
	row.add_child(menu)


func _slider(
	text: String, value: float, minimum: float, maximum: float, step: float,
	on_change: Callable, format: Callable
) -> void:
	var row := _row(text)

	var slider := HSlider.new()
	slider.min_value = minimum
	slider.max_value = maximum
	slider.step = step
	slider.value = value
	slider.focus_mode = Control.FOCUS_NONE
	slider.custom_minimum_size = Vector2(_control_width() - 70.0, 0.0)
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(slider)

	var readout := Label.new()
	readout.text = String(format.call(value))
	readout.custom_minimum_size = Vector2(62.0, 0.0)
	readout.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	readout.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	readout.add_theme_color_override("font_color", UiTheme.TEXT_DIM)
	row.add_child(readout)

	slider.value_changed.connect(func(new_value: float) -> void:
		readout.text = String(format.call(new_value))
		on_change.call(new_value)
	)


## A volume row. Reads the bus itself rather than the Settings field, so the
## slider cannot disagree with what you are hearing.
func _volume(text: String, bus_name: String) -> void:
	var on_change := func(value: float) -> void:
		AudioManager.set_bus_volume(bus_name, value)
		match bus_name:
			AudioManager.BUS_MASTER:
				Settings.volume_master = value
			AudioManager.BUS_MUSIC:
				Settings.volume_music = value
			AudioManager.BUS_SFX:
				Settings.volume_sfx = value
			AudioManager.BUS_AMBIENCE:
				Settings.volume_ambience = value
		Settings.save_settings()

	_slider(
		text, AudioManager.get_bus_volume(bus_name), 0.0, 1.0, 0.01, on_change,
		func(value: float) -> String: return "%d%%" % roundi(value * 100.0)
	)


func _binding(action: String) -> void:
	var row := _row(_action_label(action))

	var button := Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(_control_width() - 104.0, 0.0)
	button.text = Settings.binding_text(action)
	button.pressed.connect(func() -> void:
		AudioManager.click()
		_begin_capture(action, button)
	)
	row.add_child(button)
	_binding_buttons[action] = button

	var clear := Button.new()
	clear.text = "Default"
	clear.focus_mode = Control.FOCUS_NONE
	clear.custom_minimum_size = Vector2(92.0, 0.0)
	clear.pressed.connect(func() -> void:
		AudioManager.click()
		Settings.reset_binding(action)
	)
	row.add_child(clear)


func _refresh_bindings() -> void:
	for action: String in _binding_buttons:
		var button: Button = _binding_buttons[action]
		if is_instance_valid(button):
			button.text = Settings.binding_text(action)


## Action names are snake_case internally; the menu shows them as English.
static func _action_label(action: String) -> String:
	if action.begins_with("skill_"):
		var index := int(action.trim_prefix("skill_")) - 1
		if index >= 0 and index < Content.skills.size():
			return String(Content.skills[index]["name"]) if index < 9 else "Path skill %d" % (index - 8)
		return "Path skill %d" % (index - 8)
	return String(KEY_NAMES.get(action, action.capitalize()))
