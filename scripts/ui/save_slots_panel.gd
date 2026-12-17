class_name SaveSlotsPanel
extends VBoxContainer
## The save chooser: five slots, each either a game in progress or empty.
##
## Shared by the main menu (pick one and play) and the pause menu (switch
## saves mid-game, which saves the current one first).
##
## Every row is built from SaveManager.slot_summary(), which reads the file
## and pulls four numbers out WITHOUT loading it. Loading each slot to look at
## it would mean five full loads, five sets of signals, and four of them undone
## again - and any bug in that would quietly corrupt whichever one you were
## actually playing.

signal slot_chosen(index: int)

## Set false in the main menu, where there is nothing to go back to.
@export var show_current_marker: bool = true

var _confirming_erase: int = -1


func _ready() -> void:
	add_theme_constant_override("separation", 8)
	refresh()


func refresh() -> void:
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()

	for i: int in SaveManager.SLOT_COUNT:
		add_child(_build_row(i))


func _build_row(index: int) -> Control:
	var summary := SaveManager.slot_summary(index)
	var exists := bool(summary["exists"])
	var is_current := show_current_marker and index == SaveManager.slot

	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", _row_style(is_current, exists))

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	frame.add_child(row)
	var portrait := Platform.is_portrait()

	# --- left: where it had got to, and what is in it ---
	row.add_child(ZoneBadge.make(
		land_of(int(summary["world"]), int(summary["stage"])),
		Vector2(84.0, 74.0) if portrait else Vector2(116.0, 78.0), not exists))
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 0)
	row.add_child(column)

	var heading := HBoxContainer.new()
	heading.add_theme_constant_override("separation", 8)
	column.add_child(heading)
	var name_label := UiTheme.heading("Save %d" % (index + 1))
	name_label.add_theme_color_override(
		"font_color", UiTheme.ACCENT_GLOW if exists else UiTheme.TEXT_FAINT)
	heading.add_child(name_label)
	if is_current:
		var marker := UiTheme.small("in play")
		marker.add_theme_color_override("font_color", UiTheme.GOOD)
		marker.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		heading.add_child(marker)

	if exists:
		_line(column, "World %d, stage %d" % [summary["world"], summary["stage"]],
			UiTheme.TEXT)
		_line(column, "Level %d,  %s gold" % [
			summary["level"], Num.format(float(summary["gold"]))], UiTheme.TEXT_DIM)
		var played := "%s played" % Num.format_duration(float(summary["play_time"]))
		if int(summary["saved_unix"]) > 0:
			played += ", " + _ago(int(summary["saved_unix"]))
		_line(column, played, UiTheme.TEXT_FAINT)
	else:
		_line(column, "Nobody has been here yet.", UiTheme.TEXT_FAINT)

	# --- right: the buttons, stacked when the screen is upright ---
	var buttons: BoxContainer = VBoxContainer.new() if portrait \
		else HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 8)
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(buttons)

	var play := Button.new()
	play.text = "Continue" if exists else "New game"
	play.focus_mode = Control.FOCUS_NONE
	play.custom_minimum_size = Vector2(122.0 if portrait else 160.0, 48.0)
	if is_current or (exists and not show_current_marker):
		UiTheme.primary(play)
	play.pressed.connect(_on_play_pressed.bind(index))
	play.mouse_entered.connect(AudioManager.hover)
	buttons.add_child(play)

	# Nothing in it, nothing to erase.
	if not exists:
		return frame
	var erase := Button.new()
	erase.focus_mode = Control.FOCUS_NONE
	erase.custom_minimum_size = Vector2(122.0 if portrait else 120.0, 44.0)
	# Two-step delete, in place: the first press turns the button into the
	# confirmation. A modal dialog for this would be heavier than the action,
	# and an unguarded delete button next to "Continue" is a trap.
	if _confirming_erase == index:
		erase.text = "Sure?"
		UiTheme.danger(erase)
	else:
		erase.text = "Erase"
		UiTheme.give_icon(erase, UiIcons.of("erase"), 20)
		UiTheme.hug(erase)
	erase.pressed.connect(_on_erase_pressed.bind(index))
	buttons.add_child(erase)

	return frame


## The land a save is in. Hero.land_of() only knows about the world he is in.
static func land_of(world: int, stage: int) -> int:
	var order: Array = Content.balance.get("world_lands", [[0, 1, 2, 3, 4]])
	var lands: Array = order[(world - 1) % order.size()]
	@warning_ignore("integer_division")
	return int(lands[clampi((stage - 1) * lands.size() / Hero.STAGES, 0, lands.size() - 1)])


func _line(parent: Node, text: String, colour: Color) -> void:
	var label := UiTheme.small(text)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_color_override("font_color", colour)
	parent.add_child(label)


func _row_style(is_current: bool, exists: bool) -> StyleBox:
	var look := UiTheme.row_look(UiTheme.GOOD if is_current else UiTheme.BORDER_BRIGHT)
	if not exists and not is_current:
		look.face = UiTheme.PANEL.lerp(UiTheme.PANEL_RAISED, 0.4)
		look.rim = Color.TRANSPARENT
	return look.pad(12.0, 10.0)


# ------------------------------------------------------------------- actions

func _on_play_pressed(index: int) -> void:
	AudioManager.click()
	_confirming_erase = -1
	slot_chosen.emit(index)


func _on_erase_pressed(index: int) -> void:
	AudioManager.click()
	if _confirming_erase != index:
		_confirming_erase = index
		refresh()
		return
	_confirming_erase = -1
	SaveManager.erase_slot(index)
	refresh()


## "3 minutes ago", "yesterday", "12 Mar". Precise enough to tell two saves
## apart, which is the only thing this has to do.
static func _ago(unix: int) -> String:
	var seconds := int(Time.get_unix_time_from_system()) - unix
	if seconds < 90:
		return "just now"
	if seconds < 3600:
		return "%d minutes ago" % (seconds / 60)
	if seconds < 86400:
		var hours := seconds / 3600
		return "%d hour%s ago" % [hours, "" if hours == 1 else "s"]
	if seconds < 172800:
		return "yesterday"
	if seconds < 2592000:
		return "%d days ago" % (seconds / 86400)
	var when := Time.get_datetime_dict_from_unix_time(unix)
	return "%d/%d/%d" % [when["day"], when["month"], when["year"]]
