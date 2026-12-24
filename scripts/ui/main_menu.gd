extends Control
## The main menu, and the game's actual entry point.
##
## Expected children (see main_menu.tscn):
##   Background        ColorRect
##   Layout            VBoxContainer   (buttons built here)
##   SettingsHost      VBoxContainer   (the settings page, hidden)
##   SlotsHost         VBoxContainer   (the saves, hidden)
##
## The fight going on behind it is MenuBackdrop, and the name of the game a
## picture. Both are looked for rather than preloaded: without them there is
## still a menu.

const LOGO_PATH := "res://assets/sprites/logo.png"
const BACKDROP_PATH := "res://scripts/ui/menu_backdrop.gd"
const WORLD_SCENE := "res://scenes/game/game.tscn"

var _layout: VBoxContainer
var _logo: TextureRect
var _clock: float = 0.0
## Behind the settings and the saves, which are lists and need a page.
var _page: Panel
var _settings_host: VBoxContainer
var _settings: SettingsPanel
var _slots_host: VBoxContainer
var _slots: SaveSlotsPanel
var _slots_words: Label
var _continue_label: Label


func _ready() -> void:
	_add_backdrop()
	_page = Panel.new()
	_page.name = "Page"
	add_child(_page)
	move_child(_page, get_node("Layout").get_index())
	_logo = TextureRect.new()
	_logo.texture = load(LOGO_PATH if ResourceLoader.exists(LOGO_PATH) else "res://icon.png")
	_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_logo.name = "Logo"
	add_child(_logo)
	move_child(_logo, _page.get_index() + 1)
	_layout = get_node_or_null("Layout") as VBoxContainer
	_settings_host = get_node_or_null("SettingsHost") as VBoxContainer
	_slots_host = get_node_or_null("SlotsHost") as VBoxContainer
	if _layout == null or _settings_host == null or _slots_host == null:
		push_error("MainMenu expects 'Layout', 'SettingsHost' and 'SlotsHost'.")
		return

	# The menu is the first thing that runs, so it is where the cursor comes
	# back from whatever the last scene did with it.
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Hero.ui_blocking = false
	get_tree().paused = false

	AudioManager.set_music_mood("calm")

	_build_menu()
	_build_settings()
	_build_slots()
	_show_menu()

	get_viewport().size_changed.connect(_layout_pages)
	Platform.safe_area_changed.connect(_on_safe_area_changed)
	_layout_pages()


## The fight behind the words. Flat or solid, it goes in right over the
## plain colour, which is in the way of anything solid.
func _add_backdrop() -> void:
	var plain := get_node_or_null("Background") as ColorRect
	if plain != null:
		plain.color = UiTheme.BACKDROP
	if not ResourceLoader.exists(BACKDROP_PATH):
		return
	var scene: Node = (load(BACKDROP_PATH) as GDScript).new()
	scene.name = "Backdrop"
	add_child(scene)
	move_child(scene, 1)
	if scene is Control:
		(scene as Control).set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		(scene as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	elif scene is Node3D and plain != null:
		plain.visible = false


func _exit_tree() -> void:
	if Platform.safe_area_changed.is_connected(_on_safe_area_changed):
		Platform.safe_area_changed.disconnect(_on_safe_area_changed)


func _on_safe_area_changed(_area: Rect2i) -> void:
	_layout_pages()


## Upright, the buttons are centred along the bottom, in reach of a thumb and
## clear of the scene above. In landscape they stay where the .tscn puts them.
func _layout_pages() -> void:
	# The lists sit right over the scene, so it dims to let them be read.
	_logo.visible = _layout.visible
	_page.visible = not _layout.visible
	var portrait := Platform.is_portrait()
	var view := get_viewport_rect().size
	var shape := _logo.texture.get_size()
	var square := shape.x < shape.y * 1.3  # Only the icon, for want of a logo.
	if portrait:
		# Pinned by its bottom edge and left to grow upward. Measuring the
		# height to position it does not work on the first pass: the wrapped
		# subtitle has no width yet and claims to be a screen tall.
		var half := minf(view.x - 44.0, 440.0) * 0.5
		_layout.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
		_layout.grow_vertical = Control.GROW_DIRECTION_BEGIN
		_layout.offset_left = -half
		_layout.offset_right = half
		_layout.offset_bottom = -Platform.inset_bottom() - 16.0
		_layout.offset_top = _layout.offset_bottom
		var wide := minf(view.x - 32.0, 560.0) * (0.5 if square else 1.0)
		_logo.size = Vector2(wide, wide * shape.y / shape.x)
		_logo.position = Vector2(
			(view.x - wide) * 0.5, Platform.inset_top() + view.y * 0.035)
	else:
		var wide := clampf(view.x * 0.38, 420.0, 640.0) * (0.5 if square else 1.0)
		_logo.size = Vector2(wide, wide * shape.y / shape.x)
		_logo.position = Vector2(Platform.inset_left() + view.x * 0.045, view.y * 0.07)
		_layout.set_anchors_preset(Control.PRESET_TOP_LEFT)
		_layout.grow_vertical = Control.GROW_DIRECTION_END
		_layout.position = Vector2(
			maxf(_logo.position.x + wide * 0.5 - 190.0, Platform.inset_left() + 40.0),
			_logo.position.y + _logo.size.y + 26.0)
		_layout.size = Vector2(380.0, 0.0)
	_logo.pivot_offset = _logo.size * 0.5
	# As tall as what is on it, and no taller than the screen.
	Platform.fit(_settings_host, Vector2(
		720.0, _settings.get_combined_minimum_size().y + 150.0), 30.0)
	Platform.fit(_slots_host, Vector2(
		820.0, _slots.get_combined_minimum_size().y + 172.0), 30.0)
	var host := _slots_host if _slots_host.visible else _settings_host
	_page.position = host.position - Vector2(20.0, 18.0)
	_page.size = host.size + Vector2(40.0, 40.0)


## The name of the game breathes, barely. Everything else that moves is the
## scene behind it.
func _process(delta: float) -> void:
	_clock += delta
	if _logo.visible:
		_logo.scale = Vector2.ONE * (1.0 + 0.008 * sin(_clock * 1.7))
		_logo.rotation = 0.006 * sin(_clock * 1.1)


## Esc, or Back on Android: from a page to the menu, and from there, on a
## tablet or phone, out of the game. A keyboard key too many ends nothing.
func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo or key.keycode != KEY_ESCAPE:
		return
	if not _layout.visible:
		if _settings == null or not _settings.is_capturing():
			_show_menu()
			get_viewport().set_input_as_handled()
	elif Platform.is_handheld():
		get_tree().quit()


# -------------------------------------------------------------------- pages

func _show_menu() -> void:
	_layout.visible = true
	_settings_host.visible = false
	_slots_host.visible = false
	_refresh_continue()
	_layout_pages()


func _show_settings() -> void:
	_layout.visible = false
	_settings_host.visible = true
	_slots_host.visible = false
	_layout_pages()
	_turn_to(_settings_host)


func _show_slots(words: String = "Five games side by side. Pick one to play it.") -> void:
	_slots_words.text = words
	_layout.visible = false
	_settings_host.visible = false
	_slots_host.visible = true
	if _slots != null:
		_slots.refresh()
	_layout_pages()
	# And again once its words have been given a width to wrap in.
	get_tree().process_frame.connect(_layout_pages, CONNECT_ONE_SHOT)
	_turn_to(_slots_host)


func _turn_to(host: Control) -> void:
	UiTheme.arrive(_page)
	host.modulate.a = 0.0
	host.create_tween().tween_property(host, "modulate:a", 1.0, 0.18)


## The line under Continue says what it goes back to, which is a better reason
## to press it than the word.
func _refresh_continue() -> void:
	if _continue_label != null:
		_continue_label.text = "World %d, stage %d,  level %d" % [
			Hero.world, Hero.stage, Hero.level]
		_continue_label.visible = _has_progress()


func _has_progress() -> bool:
	return SaveManager.has_save() or Hero.play_time > 0.0


func _build_menu() -> void:
	for child: Node in _layout.get_children():
		_layout.remove_child(child)
		child.queue_free()

	# One gold button, and what it would be going back to.
	_continue_label = null
	if _has_progress():
		_button(_layout, "Continue", "play", _start_game, true)
		_continue_label = _over_the_scene("", UiTheme.TEXT)
		_layout.add_child(_continue_label)
		_button(_layout, "New game", "flag", _new_game)
	else:
		_button(_layout, "Play", "play", _start_game, true)

	# These two share a line, so that the fight above keeps its room.
	var pair := HBoxContainer.new()
	pair.add_theme_constant_override("separation", 10)
	_layout.add_child(pair)
	_button(pair, "Saves", "saves", _show_slots)
	_button(pair, "Settings", "settings", _show_settings)
	# Apps on a phone are not meant to close themselves.
	if not Platform.is_handheld():
		_button(_layout, "Quit", "leave", func() -> void: get_tree().quit())


## A line of words with no panel under it.
func _over_the_scene(text: String, colour: Color) -> Label:
	var label := UiTheme.small(text)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", colour)
	label.add_theme_color_override("font_outline_color", Color(UiTheme.BACKDROP, 0.9))
	label.add_theme_font_size_override("font_size", 17)
	label.add_theme_font_override("font", UiTheme.heavy)
	label.add_theme_constant_override("outline_size", 7)
	return label


func _build_settings() -> void:
	for child: Node in _settings_host.get_children():
		child.queue_free()

	_settings_host.add_child(UiTheme.page_title("Settings", "settings"))

	var scroll := UiTheme.scroller()
	_settings_host.add_child(scroll)

	_settings = SettingsPanel.new()
	_settings.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_settings)

	_button(_settings_host, "Back", "back", _show_menu)


func _build_slots() -> void:
	for child: Node in _slots_host.get_children():
		child.queue_free()

	_slots_host.add_child(UiTheme.page_title("Saves", "saves"))
	_slots_words = UiTheme.body("")
	_slots_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_slots_host.add_child(_slots_words)

	var scroll := UiTheme.scroller()
	_slots_host.add_child(scroll)

	_slots = SaveSlotsPanel.new()
	_slots.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_slots.slot_chosen.connect(_on_slot_chosen)
	scroll.add_child(_slots)

	_button(_slots_host, "Back", "back", _show_menu)


## Picking a slot in the main menu loads it and starts playing it. There is
## nothing in progress to save here, which is why save_current is false.
func _on_slot_chosen(index: int) -> void:
	SaveManager.use_slot(index, false)
	_build_menu()
	_start_game()


func _button(
	parent: Node, text: String, icon: String, action: Callable, main: bool = false
) -> void:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var tall := 60.0 if Platform.is_handheld() else 54.0
	button.custom_minimum_size = Vector2(0.0, tall + (14.0 if main else 0.0))
	button.add_theme_font_size_override("font_size", 26 if main else 19)
	if main:
		UiTheme.primary(button)
	UiTheme.give_icon(button, UiIcons.of(icon), 32 if main else 26)
	UiTheme.hug(button)
	button.pressed.connect(func() -> void:
		AudioManager.click()
		action.call()
	)
	button.mouse_entered.connect(AudioManager.hover)
	parent.add_child(button)


# ------------------------------------------------------------------- actions

func _start_game() -> void:
	var go := func() -> void: get_tree().change_scene_to_file(WORLD_SCENE)
	if not Platform.is_handheld():
		go.call()
	elif get_tree().get_first_node_in_group("curtain") == null:  # Pressed once is enough.
		Curtain.over(get_tree(), go)


## A new game goes into the first empty save. It never takes the place of one
## that is there: with all five taken, the player decides which can go.
func _new_game() -> void:
	for index in SaveManager.SLOT_COUNT:
		if not SaveManager.has_save(index) and (index != SaveManager.slot or Hero.play_time <= 0.0):
			SaveManager.use_slot(index)
			_start_game()
			return
	_show_slots("All five are taken. Erase one, and begin again there.")
