extends CanvasLayer
## The pause menu. Esc opens it, Esc closes it. The only thing that stops the
## game: panels never do.
##
## Built in code except for the dim and the panel frame. The menu itself, the
## settings (the same SettingsPanel the main menu uses) with his looks and his
## numbers behind them, and the saves. While it is open Hero.ui_blocking is set and the tree is paused, and
## only what paused may unpause.

const GAME_SCENE := "res://scenes/game/game.tscn"
const MENU_SCENE := "res://scenes/ui/main_menu.tscn"
const ACTION_PAUSE := "pause"

var _dim: ColorRect
var _panel: PanelContainer
var _menu_page: VBoxContainer
var _settings_page: VBoxContainer
var _settings: SettingsPanel
var _slots_page: VBoxContainer
var _slots: SaveSlotsPanel
var _slots_words: Label
## "looks" and "stats" -> the page round a DockPage, made when first asked for.
var _hero_pages: Dictionary = {}

var _open: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 8  # Over everything.
	add_to_group("pause_menu")

	_dim = get_node_or_null("Dim") as ColorRect
	_panel = get_node_or_null("Panel") as PanelContainer
	if _panel == null:
		push_error("PauseMenu expects a 'Panel' PanelContainer.")
		return

	var layout := _panel.get_node_or_null("Layout") as VBoxContainer
	if layout == null:
		push_error("PauseMenu expects 'Panel/Layout'.")
		return

	UiTheme.apply_to(self)
	_build_menu_page(layout)
	_build_settings_page(layout)
	_build_slots_page(layout)
	_show_menu()
	get_viewport().size_changed.connect(_layout_panel)
	Platform.safe_area_changed.connect(_on_safe_area_changed)
	visible = false


func _exit_tree() -> void:
	if Platform.safe_area_changed.is_connected(_on_safe_area_changed):
		Platform.safe_area_changed.disconnect(_on_safe_area_changed)


func _on_safe_area_changed(_area: Rect2i) -> void:
	_layout_panel()


## The button list is only as tall as its buttons; the scrolling pages take
## whatever the screen can give them.
func _layout_panel() -> void:
	var tall := _panel.get_combined_minimum_size().y
	if _settings_page.visible:
		tall = _settings.get_combined_minimum_size().y + 172.0
	elif not _hero_page_up().is_empty():
		tall = 1100.0
	elif _slots_page.visible:
		tall = _slots.get_combined_minimum_size().y + 206.0
	Platform.fit(_panel, Vector2(460.0 if _menu_page.visible else 780.0 if _settings_page.visible
		else 560.0 if not _hero_page_up().is_empty() else 880.0, tall))


# ------------------------------------------------------------------ open/close

func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(ACTION_PAUSE):
		return
	# While the settings panel is waiting for a key, Esc belongs to it.
	if _open and _settings != null and _settings.is_capturing():
		return
	# If something else already owns the screen, Esc is its way out: leave the
	# event alone rather than trap the player in a menu neither will close.
	if not _open and Hero.ui_blocking:
		return
	get_viewport().set_input_as_handled()
	if _open:
		if _slots_page.visible:
			_back_from_slots()
		elif not _hero_page_up().is_empty():
			_show_settings()
		elif not _menu_page.visible:
			_show_menu()
		else:
			close()
	else:
		open()


func open() -> void:
	if _open or Hero.ui_blocking:
		return
	_open = true
	visible = true
	_show_menu()
	Hero.ui_blocking = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = true
	AudioManager.click()

	UiTheme.arrive(_panel, _dim)


func close() -> void:
	if not _open:
		return
	_open = false
	visible = false
	Hero.ui_blocking = false
	get_tree().paused = false
	AudioManager.click()


func is_open() -> bool:
	return _open


# -------------------------------------------------------------------- pages

func _show_menu() -> void:
	_hide_hero_pages()
	_menu_page.visible = true
	_settings_page.visible = false
	_slots_page.visible = false
	_layout_panel()


func _show_settings() -> void:
	_hide_hero_pages()
	if _settings_new != Unlocks.has("looks"):
		_settings_new = Unlocks.has("looks")
		_settings._build()
	_menu_page.visible = false
	_settings_page.visible = true
	_slots_page.visible = false
	_layout_panel()


var _settings_new: bool = false


func _hide_hero_pages() -> void:
	for which: String in _hero_pages:
		(_hero_pages[which][0] as Control).visible = false


## Which of the two is up, or "".
func _hero_page_up() -> String:
	for which: String in _hero_pages:
		if (_hero_pages[which][0] as Control).visible:
			return which
	return ""


## His looks or his numbers: the pages of the dock, in this panel.
func show_hero(which: String) -> void:
	if not _hero_pages.has(which):
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 8)
		box.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_settings_page.get_parent().add_child(box)
		box.add_child(UiTheme.page_title("Looks" if which == "looks" else "Stats", "level"))
		var made: DockPage = LooksPage.new() if which == "looks" else StatsPage.new()
		made.size_flags_vertical = Control.SIZE_EXPAND_FILL
		made.custom_minimum_size = Vector2(0.0, 300.0)
		box.add_child(made)
		made.build()
		made.built = true
		_button(box, "Back", "back", _show_settings)
		UiTheme.apply_to(self)
		_hero_pages[which] = [box, made]
	_menu_page.visible = false
	_settings_page.visible = false
	_slots_page.visible = false
	_hide_hero_pages()
	(_hero_pages[which][0] as Control).visible = true
	_layout_again()
	var page: DockPage = _hero_pages[which][1]
	page.refresh()
	page.shown()


func _show_slots() -> void:
	_hide_hero_pages()
	_menu_page.visible = false
	_settings_page.visible = false
	_slots_page.visible = true
	if _slots != null:
		_slots.open_list()
	_layout_again()


func _build_menu_page(layout: VBoxContainer) -> void:
	_menu_page = VBoxContainer.new()
	_menu_page.name = "MenuPage"
	_menu_page.add_theme_constant_override("separation", 10)
	layout.add_child(_menu_page)

	_menu_page.add_child(UiTheme.page_title("Paused", "pause"))

	# Where he is, as a picture and a few figures.
	var here := HBoxContainer.new()
	here.add_theme_constant_override("separation", 14)
	_menu_page.add_child(here)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 0)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	here.add_child(words)
	var zone_label := UiTheme.heading("")
	words.add_child(zone_label)
	var where := UiTheme.body("")
	words.add_child(where)
	var how := UiTheme.small("")
	words.add_child(how)
	var online := UiTheme.small("")
	words.add_child(online)
	# Filled on open rather than once, so it is current.
	_menu_page.visibility_changed.connect(func() -> void:
		if _menu_page.visible:
			for old: Node in here.get_children():
				if old is ZoneBadge:
					here.remove_child(old)
					old.queue_free()
			var badge := ZoneBadge.make(Hero.land_of(), Vector2(116.0, 80.0))
			here.add_child(badge)
			here.move_child(badge, 0)
			zone_label.text = ZoneManager.zone_name(Hero.land_of())
			where.text = "World %d, stage %d" % [Hero.world, Hero.stage]
			how.text = "Level %d,  %s gold,  %s played" % [Hero.level,
				Num.format(Hero.gold), Num.format_duration(Hero.play_time)]
			online.visible = Account.is_in()
			online.text = Account.words()
	)

	_button(_menu_page, "Resume", "play", close, true)
	var pair := HBoxContainer.new()
	pair.add_theme_constant_override("separation", 10)
	_menu_page.add_child(pair)
	_button(pair, "Settings", "settings", _show_settings)
	_button(pair, "Saves", "saves", _show_slots)
	if Account.available():
		var account := _button(_menu_page, "Log in", "lock", _to_account)
		_menu_page.visibility_changed.connect(func() -> void:
			account.text = "Account" if Account.is_in() else "Log in"
			account.icon = UiIcons.of("away" if Account.is_in() else "lock"))
	_button(_menu_page, "Main menu", "home", _to_title)
	# Phones have no desktop, and apps there are not meant to close themselves.
	if not Platform.is_handheld():
		_button(_menu_page, "Save and quit", "leave", func() -> void:
			SaveManager.save_game()
			Account.leave()
		)


func _to_title() -> void:
	SaveManager.save_game()
	get_tree().paused = false
	Hero.ui_blocking = false
	Account.on_leaving_the_fight()
	get_tree().change_scene_to_file(MENU_SCENE)


## The account page is on the title: another device's save may take the place of
## this one there, and that must not happen under a fight.
func _to_account() -> void:
	Account.page_wanted = true
	_to_title()


func _build_settings_page(layout: VBoxContainer) -> void:
	_settings_page = VBoxContainer.new()
	_settings_page.name = "SettingsPage"
	_settings_page.add_theme_constant_override("separation", 8)
	_settings_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(_settings_page)

	_settings_page.add_child(UiTheme.page_title("Settings", "settings"))

	var scroll := UiTheme.scroller()
	_settings_page.add_child(scroll)

	_settings = SettingsPanel.new()
	_settings.in_game = true
	_settings.want_page.connect(show_hero)
	_settings.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_settings.want_account.connect(_to_account)
	scroll.add_child(_settings)

	_button(_settings_page, "Back", "back", _show_menu)


func _build_slots_page(layout: VBoxContainer) -> void:
	_slots_page = VBoxContainer.new()
	_slots_page.name = "SlotsPage"
	_slots_page.add_theme_constant_override("separation", 8)
	_slots_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(_slots_page)

	_slots_page.add_child(UiTheme.page_title("Saves", "saves"))
	_slots_words = UiTheme.body("The one you are playing is kept safe first.")
	_slots_page.add_child(_slots_words)

	var scroll := UiTheme.scroller()
	_slots_page.add_child(scroll)

	_slots = SaveSlotsPanel.new()
	_slots.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_slots.slot_chosen.connect(_on_slot_chosen)
	_slots.grew.connect(_on_slots_grew)
	scroll.add_child(_slots)

	_button(_slots_page, "Back", "back", _back_from_slots)


func _back_from_slots() -> void:
	if not _slots.step_back():
		_show_menu()


## Now, and once more when its words have been given a width to wrap in.
func _layout_again() -> void:
	_layout_panel()
	if not get_tree().process_frame.is_connected(_layout_panel):
		get_tree().process_frame.connect(_layout_panel, CONNECT_ONE_SHOT)


func _on_slots_grew() -> void:
	_slots_words.visible = _slots.view == SaveSlotsPanel.View.LIST
	if _slots_page != null and _slots_page.visible:
		_layout_again()


## Another save: the one in play is written first, then the whole scene is made
## again, as the road, the fight and the HUD all belong to the old one.
func _on_slot_chosen(index: int) -> void:
	if index == SaveManager.slot and SaveManager.has_save():
		_show_menu()
		return
	SaveManager.save_game()
	Account.on_leaving_the_fight()
	SaveManager.use_slot(index)
	Hero.ui_blocking = false
	get_tree().paused = false
	get_tree().change_scene_to_file(GAME_SCENE)


func _button(
	parent: Node, text: String, icon: String, action: Callable, main: bool = false
) -> Button:
	var button := Button.new()
	button.text = text
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if main:
		UiTheme.primary(button)
	UiTheme.give_icon(button, UiIcons.of(icon), 30 if main else 26)
	button.add_theme_font_size_override("font_size", 22 if main else 18)
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(
		0.0, (60.0 if Platform.is_handheld() else 52.0) + (8.0 if main else 0.0))
	UiTheme.hug(button)
	button.pressed.connect(func() -> void:
		AudioManager.click()
		action.call()
	)
	button.mouse_entered.connect(AudioManager.hover)
	parent.add_child(button)
	return button
