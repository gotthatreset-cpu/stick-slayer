extends Node
## The account pages with a finger and a keyboard, against Google's emulators
## (docs/ACCOUNTS.md), with a picture of each.
##
##   godot --path . res://scenes/test/try_account_screens.tscn -- FOLDER size=390x844 [--touch-preview]

const WORD := "made-up-word"

var _failed: int = 0
var _folder: String = ""
var _shots: int = 0


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	SaveManager.use_scratch_folder()
	SaveManager.wipe()
	AudioManager.enabled = false
	get_tree().auto_accept_quit = false
	_go.call_deferred()


## The PC's own pointer would pull a finger off a button.
func _input(event: InputEvent) -> void:
	if event is InputEventMouse and event.device != InputEvent.DEVICE_ID_EMULATION:
		get_viewport().set_input_as_handled()


## With part=close, the window is closed in the middle of a fight.
var _closing: bool = false
func _exit_tree() -> void:
	if _closing:
		var sent := float(Account._note(0).get("play", -1.0))
		_ok(sent > 10.0 and absf(sent - float(SaveManager.slot_summary(0)["play_time"])) < 1.0, "what he did is online when it is closed (%.0f s of %.0f)" % [sent, Hero.play_time])
		print("--- closed, %d failed ---" % _failed)


func _ok(good: bool, what: String) -> void:
	_failed += int(not good)
	print("  [%s] %s" % ["ok" if good else "FAIL", what])


func _rest(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout


func _until(what: Callable, called: String) -> void:
	var end := Time.get_ticks_msec() + 15000
	while not what.call() and Time.get_ticks_msec() < end:
		await get_tree().process_frame
	_ok(what.call(), called)


func _shot(called: String) -> void:
	await _rest(0.4)
	await RenderingServer.frame_post_draw
	_shots += 1
	get_viewport().get_texture().get_image().save_png("%s/%02d_%s.png" % [_folder, _shots, called])


func _button(words: String) -> Button:
	for one: Node in get_tree().root.find_children("*", "Button", true, false):
		var button := one as Button
		if button.is_visible_in_tree() and button.text == words:
			return button
	return null


func _touch(what: Control, called: String) -> void:
	if what == null:
		_ok(false, "%s is on the screen" % called)
		return
	var up := what.get_parent()
	while up != null:
		if up is ScrollContainer:
			(up as ScrollContainer).ensure_control_visible(what)
			await get_tree().process_frame
			await get_tree().process_frame
		up = up.get_parent()
	var at := what.get_global_transform_with_canvas() * (what.size * 0.5)
	_ok(get_viewport().get_visible_rect().has_point(at), "%s is in reach" % called)
	for down: bool in [true, false]:
		var one := InputEventScreenTouch.new()
		one.position = get_viewport().get_final_transform() * at
		one.pressed = down
		Input.parse_input_event(one)
		await get_tree().process_frame
	await get_tree().process_frame


func _press(words: String) -> void:
	await _touch(_button(words), words)


func _type(field: LineEdit, text: String) -> void:
	await _touch(field, field.placeholder_text)
	_ok(field.has_focus(), "one can type in it")
	field.select_all()
	for letter: String in text:
		var key := InputEventKey.new()
		key.unicode = letter.unicode_at(0)
		key.pressed = true
		Input.parse_input_event(key)
		await get_tree().process_frame


func _page() -> AccountPanel:
	return get_tree().root.find_children("*", "AccountPanel", true, false)[0] as AccountPanel


func _title(device: String) -> void:
	SaveManager._dir = "user://screens_" + device
	SaveManager._ensure_dir()
	SaveManager.slot = 0
	SaveManager.reload()
	Account._turn += 1
	Account.uid = ""
	Account.email = ""
	Account._refresh = ""
	Account._token = ""
	Account.state = Account.State.OUT
	Account.start_again()
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")
	await _rest(1.2)


func _fighting() -> bool:
	return Account.is_playing() and get_tree().get_first_node_in_group("curtain") == null


func _go() -> void:
	get_parent().remove_child(self)
	(Engine.get_main_loop() as SceneTree).root.add_child(self)
	var args := OS.get_cmdline_user_args()
	_folder = args[0]
	for arg: String in args:
		if arg.begins_with("size="):
			var across := arg.trim_prefix("size=").split("x")
			get_window().size = Vector2i(int(across[0]), int(across[1]))
	for device: String in ["zero", "one", "two"]:
		var there := "user://screens_" + device
		for file: String in DirAccess.get_files_at(there) if DirAccess.dir_exists_absolute(there) else PackedStringArray():
			DirAccess.remove_absolute(there + "/" + file)
		if FileAccess.file_exists(there + ".login"):
			DirAccess.remove_absolute(there + ".login")
	var ann := "ann%d@example.com" % int(Time.get_unix_time_from_system() * 1000.0)
	Account.use_emulators("http://127.0.0.1:9099", "http://127.0.0.1:8085")

	await _title("zero")
	await _shot("title")
	# Looked for where most would look: in the settings, and in the game itself.
	await _press("Settings")
	await _shot("settings")
	await _press("Log in or make an account")
	_ok(_page().is_visible_in_tree(), "the settings lead to it")
	await _press("Back")
	await _press("Play")
	await _until(_fighting, "he plays, logged out")
	await _rest(1.0)
	await _pause()
	await _shot("paused_out")
	await _press("Log in")
	await _until(func() -> bool: return not Account.is_playing() and not get_tree().root.find_children("*", "AccountPanel", true, false).is_empty(), "back to the title")
	await _rest(0.6)
	_ok(_page().is_visible_in_tree() and not Account.page_wanted, "and the pause menu does")
	await _press("Back")
	await _title("one")
	await _press("Log in")
	await _shot("log_in")
	await _type(_page()._address, ann)
	await _type(_page()._password, WORD)
	await _press("Log in")
	await _until(func() -> bool: return not _page()._busy and _page()._say.visible, "told that it is wrong: %s" % _page()._say.text)
	await _shot("wrong")
	await _press("Make an account")
	_ok(_page()._address.text == ann, "the address need not be typed twice")
	await _type(_page()._password, WORD)
	await _type(_page()._again, WORD + "s")
	await _press("Make the account")
	_ok(_page()._say.visible, "told that they differ: %s" % _page()._say.text)
	await _shot("register")
	await _type(_page()._again, WORD)
	_ok(_page()._say.visible and not Account.is_in(), "without a name he is told: %s" % _page()._say.text)
	await _type(_page()._name, "Old Bones")
	await _press("Make the account")
	await _until(func() -> bool: return Account.is_in() and not Account.is_busy(), "registered")
	await _until(func() -> bool: return Board.title == "Old Bones", "and named")
	await _shot("named")
	await _shot("in")
	await _press("Back")
	await _press("Play")
	await _until(_fighting, "he plays")
	await _rest(7.0)
	Hero.level = 9
	Unlocks.check()
	Hero.counters["open_board"] = 1.0
	await _rest(1.0)
	var panels := get_tree().get_first_node_in_group("panels") as PanelHost
	panels.open("board")
	await _until(func() -> bool: return Board.state == Board.State.HERE and not Board.rows.is_empty(), "the leaderboard is there")
	_ok(Board.place > 0, "and this player is number %d" % Board.place)
	await _rest(0.6)
	await _shot("board")
	await _pause()
	await _shot("paused")
	await _press("Main menu")
	await _until(func() -> bool: return Account.state == Account.State.KEPT and not Account.is_playing() and not Account.is_busy(), "kept online on the way out")
	await _rest(0.6)
	await _shot("title_in")

	if args.has("part=close"):
		await _press("Continue")
		await _until(_fighting, "he plays again")
		await _rest(6.5)
		_closing = true
		get_tree().root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)
		await _rest(8.0)
		_ok(false, "the window closes")
		get_tree().quit(1)
		return

	await _title("two")
	_ok(_button("Play") != null, "another device, where nobody has played")
	await _press("Log in")
	await _type(_page()._address, ann)
	await _type(_page()._password, WORD)
	await _press("Log in")
	await _until(func() -> bool: return Account.is_in() and not Account.is_busy(), "logged in")
	await _press("Back")
	await _shot("other_title")
	await _press("Continue")
	await _until(_fighting, "he goes on")
	_ok(Hero.level >= 9, "where he was: level %d" % Hero.level)
	await _rest(6.5)
	# Meanwhile the first one went on too.
	var mine := SaveManager.save_text(0)
	var online: Dictionary = (await Account._store(HTTPClient.METHOD_GET, "/0"))["data"]
	online["fields"]["level"] = {"integerValue": "12"}
	online["fields"]["play"] = {"doubleValue": 700.0}
	await Account._store(HTTPClient.METHOD_PATCH, "/0", {"fields": online["fields"]})
	_ok(not mine.is_empty(), "both went on")
	Account._send_what_is_new()
	await _until(func() -> bool: return Account.asking, "he is asked in the middle of the fight")
	_ok(get_tree().paused, "which waits")
	await _shot("which")
	await _press("Keep both")
	await _until(func() -> bool: return not Account.is_busy(), "both are kept")
	_ok(SaveManager.has_save(0) and SaveManager.has_save(1) and SaveManager.slot == 1 and not get_tree().paused, "and the fight goes on")
	await _pause()
	await _press("Main menu")
	await _until(func() -> bool: return not Account.is_playing() and not Account.is_busy(), "out again")
	await _rest(0.6)
	await _press("Saves")
	await _shot("saves")
	await _press("Back")
	await _press("Account")
	await _press("Delete the account")
	await _shot("delete")
	await _type(_page()._password, WORD)
	await _press("Delete it for good")
	await _until(func() -> bool: return not Account.is_in(), "the account is gone")
	await _press("Back")
	_ok(_button("Continue") != null, "and he is still here")
	print("--- %d failed ---" % _failed)
	get_tree().quit(1 if _failed > 0 else 0)


func _pause() -> void:
	await _touch((get_tree().get_first_node_in_group("hud") as Hud)._pause, "the pause button")
	await _rest(0.4)
