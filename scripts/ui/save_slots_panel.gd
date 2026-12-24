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
## It is another height now.
signal grew
## A save has come in from a file.
signal taken_in

enum View {LIST, OUT, IN}

## Set false in the main menu, where there is nothing to go back to.
@export var show_current_marker: bool = true

## An iPhone gives a game no window to choose a file in, but shows this folder of
## it in Files, under "On My iPhone".
const SHARED := "user://Save files"

var view: View = View.LIST
## The one being written to a file.
var _out: int = 0
var _said: String = ""
var _said_well: bool = true
var _confirming_erase: int = -1


func _ready() -> void:
	add_theme_constant_override("separation", 8)
	refresh()


## Back to the list, as when it is opened.
func open_list() -> void:
	view = View.LIST
	_said = ""
	_confirming_erase = -1
	refresh()


## For the Back button under it, and Esc: from the pages about files to the list.
## False if it is on the list already.
func step_back() -> bool:
	if view == View.LIST:
		return false
	open_list()
	return true


func refresh() -> void:
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	match view:
		View.LIST:
			_say()
			for i: int in SaveManager.SLOT_COUNT:
				add_child(_build_row(i))
			_wide("Load a save from a file", "cache", _show.bind(View.IN))
		View.OUT:
			_build_out()
		View.IN:
			_build_in()
	grew.emit()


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
	var out := Button.new()
	out.text = "To file"
	out.focus_mode = Control.FOCUS_NONE
	out.custom_minimum_size = Vector2(122.0 if portrait else 110.0, 44.0)
	out.pressed.connect(func() -> void:
		AudioManager.click()
		_out = index
		_show(View.OUT))
	buttons.add_child(out)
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


# --------------------------------------------------------------------- files

func _show(which: View) -> void:
	view = which
	_said = ""
	_confirming_erase = -1
	refresh()


func _build_out() -> void:
	add_child(UiTheme.heading("Save %d as a text file" % (_out + 1)))
	_words("Everything in this save, locked in a small text file. Keep it somewhere safe, or load it on another device.")
	_say()
	if Platform.has_file_window():
		_wide("Save to a file", "saves", _ask_where, true)
	elif Platform.shares_folder():
		_wide("Save to a file", "saves", _write_shared, true)
		_words("It goes to the Files app: On My iPhone, Stick Slayer, Save files.")
	_wide("Copy it as text", "saves", _copy)


func _build_in() -> void:
	add_child(UiTheme.heading("Load a save from a file"))
	var to := SaveManager.empty_slot()
	if to < 0:
		_words("All five saves are taken. Erase one first: a save from a file never takes the place of another.")
		_say()
		return
	_words("It becomes Save %d, which is empty. The others stay as they are." % (to + 1))
	_say()
	if Platform.has_file_window():
		_wide("Choose a file", "cache", _ask_which, true)
	elif Platform.shares_folder():
		var files := _shared_files()
		for called: String in files:
			_wide(called.trim_suffix(".txt").trim_prefix("Stick Slayer "), "cache", _load.bind(SHARED + "/" + called))
		_words("Put more of them in the Files app, in On My iPhone, Stick Slayer, Save files." if not files.is_empty()
			else "Put the file in the Files app, in On My iPhone, Stick Slayer, Save files, and come back here.")
	_wide("Paste copied text", "saves", _paste)


## The newest first, and no more than can be looked over.
func _shared_files() -> Array[String]:
	DirAccess.make_dir_recursive_absolute(SHARED)
	var found: Array[String] = []
	for called: String in DirAccess.get_files_at(SHARED):
		if called.get_extension().to_lower() == "txt":
			found.append(called)
	found.sort_custom(func(a: String, b: String) -> bool:
		return FileAccess.get_modified_time(SHARED + "/" + a) > FileAccess.get_modified_time(SHARED + "/" + b))
	return found.slice(0, 12)


func _locked() -> String:
	if _out == SaveManager.slot and Account.is_playing():
		SaveManager.save_game()
	return SaveFile.lock(SaveManager.save_text(_out))


func _ask_where() -> void:
	_ask(DisplayServer.FILE_DIALOG_MODE_SAVE_FILE, "Save to a file", SaveFile.name_for(_out), _on_where)


func _ask_which() -> void:
	_ask(DisplayServer.FILE_DIALOG_MODE_OPEN_FILE, "Load a save", "", _on_which)


func _ask(mode: DisplayServer.FileDialogMode, title: String, called: String, then: Callable) -> void:
	# Where a file from a mail or a chat ends up too.
	var how := DisplayServer.file_dialog_show(title, OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS),
		called, false, mode, ["*.txt;Text file;text/plain"], then, get_window().get_window_id())
	if how != OK:
		_tell("The window to choose a file did not open. Use the text instead.", false)


func _on_where(chosen: bool, paths: PackedStringArray, _filter: int) -> void:
	if not chosen or paths.is_empty():
		return
	var path := paths[0]
	# Android gives an address, which is not to be touched.
	if not path.contains("://") and path.get_extension().to_lower() != "txt":
		path += ".txt"
	_wrote(SaveFile.write(path, _locked()))


func _on_which(chosen: bool, paths: PackedStringArray, _filter: int) -> void:
	if chosen and not paths.is_empty():
		_load(paths[0])


func _write_shared() -> void:
	DirAccess.make_dir_recursive_absolute(SHARED)
	_wrote(SaveFile.write(SHARED + "/" + SaveFile.name_for(_out), _locked()))


func _wrote(wrong: String) -> void:
	_tell("Save %d is in the file." % (_out + 1) if wrong.is_empty() else wrong, wrong.is_empty())


func _copy() -> void:
	DisplayServer.clipboard_set(_locked())
	_tell("Copied. Paste it into a note or a message to yourself, all of it.", true)


func _paste() -> void:
	_take(SaveFile.unlock(DisplayServer.clipboard_get()))


func _load(path: String) -> void:
	_take(SaveFile.read(path))


func _take(found: Dictionary) -> void:
	if found.has("wrong"):
		_tell(String(found["wrong"]), false)
		return
	if Account.is_playing():
		SaveManager.save_game()
	var to := SaveManager.take_in(String(found["save"]))
	if to < 0:
		_tell("That save cannot be read by this version of the game.", false)
		return
	view = View.LIST
	_tell("Loaded: it is Save %d now." % (to + 1), true)
	taken_in.emit()
	Account.sync()


func _tell(words: String, well: bool) -> void:
	_said = words
	_said_well = well
	refresh()


func _say() -> void:
	if not _said.is_empty():
		_words(_said, UiTheme.GOOD if _said_well else UiTheme.BAD)


func _words(text: String, colour: Color = UiTheme.TEXT_DIM) -> void:
	var label := UiTheme.body(text)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_color_override("font_color", colour)
	add_child(label)


func _wide(text: String, icon: String, action: Callable, main: bool = false) -> void:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.clip_text = false
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	button.custom_minimum_size = Vector2(0.0, 54.0)
	if main:
		UiTheme.primary(button)
	UiTheme.give_icon(button, UiIcons.of(icon), 26)
	UiTheme.hug(button)
	button.pressed.connect(func() -> void:
		AudioManager.click()
		action.call())
	button.mouse_entered.connect(AudioManager.hover)
	add_child(button)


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
	_said = ""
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
