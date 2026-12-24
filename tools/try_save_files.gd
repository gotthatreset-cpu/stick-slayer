extends "res://tools/try_automator.gd"
## Saves to a text file and back, by finger, from the title and from the pause menu.
##
##   godot --path . res://scenes/test/try_save_files.tscn -- FOLDER size=390x844 [--touch-preview] [--iphone-files] [clipboard]
##
## The window to choose a file is the system's own, so without --iphone-files its
## answer is given here instead. `clipboard` tries copy and paste for real, which
## takes what is on the clipboard: leave it out on a computer somebody uses.


func _slots_panel() -> SaveSlotsPanel:
	for one: Node in get_tree().root.find_children("*", "SaveSlotsPanel", true, false):
		if (one as Control).is_visible_in_tree():
			return one
	return null


func _named(words: String, nth: int = 0) -> Button:
	for one: Node in get_tree().root.find_children("*", "Button", true, false):
		var button := one as Button
		if button.is_visible_in_tree() and button.text.begins_with(words):
			if nth == 0:
				return button
			nth -= 1
	return null


func _press(words: String, nth: int = 0) -> void:
	await _touch(_named(words, nth), words)


func _go() -> void:
	for index in SaveManager.SLOT_COUNT:
		SaveManager.erase_slot(index)
	DirAccess.make_dir_recursive_absolute(SaveSlotsPanel.SHARED)
	for called: String in DirAccess.get_files_at(SaveSlotsPanel.SHARED):
		DirAccess.remove_absolute(SaveSlotsPanel.SHARED + "/" + called)
	var iphone := OS.get_cmdline_user_args().has("--iphone-files")
	Hero.level = 33
	Hero.gold = 777.0
	Hero.play_time = 4000.0
	SaveManager.save_game()
	var title := (load("res://scenes/ui/main_menu.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(title)
	get_tree().current_scene = title  # Going into the fight takes that one away, and not this.
	await _rest(2.5)
	await _press("Saves")
	await _shot("list")
	await _press("To file")
	_ok(_slots_panel().view == SaveSlotsPanel.View.OUT, "a page to write it")
	await _shot("out")
	var path := "user://try save.txt"
	if iphone:
		await _press("Save to a file")
		_ok(DirAccess.get_files_at(SaveSlotsPanel.SHARED).size() == 1, "it is in the folder Files shows")
	else:
		_ok(_named("Save to a file") != null, "a file can be chosen")
		_slots_panel()._on_where(true, [path], 0)
		_ok(SaveFile.read(path).has("save"), "it is written")
	_ok(_slots_panel()._said_well and not _slots_panel()._said.is_empty(), "and he is told so")
	await _shot("written")
	await _press("Back")
	_ok(_slots_panel().view == SaveSlotsPanel.View.LIST, "Back is the list")
	await _press("Erase")
	await _press("Sure?")
	_ok(not SaveManager.has_save(0) and Hero.level == 1, "it is erased")
	await _press("Load a save")
	await _shot("in")
	if iphone:
		await _press("save 1, world")
	else:
		_ok(_named("Choose a file") != null, "one can be chosen")
		_slots_panel()._on_which(true, [path], 0)
		await _rest(0.3)
	_ok(SaveManager.has_save(0) and Hero.level == 33 and Hero.gold == 777.0, "he is back")
	_ok(_named("Continue") != null and _slots_panel().view == SaveSlotsPanel.View.LIST, "in the list")
	await _shot("loaded")
	if OS.get_cmdline_user_args().has("clipboard") or OS.has_feature("mobile"):
		await _press("To file")
		await _press("Copy")
		await _press("Back")
		await _press("Load a save")
		await _press("Paste")
		_ok(SaveManager.slot_summary(1)["level"] == 33, "copied and pasted")
		SaveManager.erase_slot(1)
		_slots_panel().open_list()
	var spoiled := FileAccess.open("user://spoiled.txt", FileAccess.WRITE)
	spoiled.store_string("Dear diary")
	spoiled.close()
	await _press("Load a save")
	_slots_panel()._on_which(true, ["user://spoiled.txt"], 0)
	_ok(not _slots_panel()._said_well and not SaveManager.has_save(1), "a diary is not a save, and he is told")
	await _shot("wrong")
	await _press("Back")
	await _press("Back")
	_ok(_named("Continue") != null and _named("Settings") != null, "and out to the title")
	await _shot("title")
	await _press("Continue")
	for _i in 60:
		if get_tree().get_first_node_in_group("hud") == null or get_tree().get_first_node_in_group("curtain") != null:
			await _rest(0.25)
	await _rest(1.0)
	var menu := get_tree().get_first_node_in_group("pause_menu")
	menu.open()
	await _rest(0.5)
	await _press("Saves")
	await _shot("paused_list")
	Hero.gold = 888.0
	await _press("To file")
	_slots_panel()._on_where(true, [path], 0)
	_ok(JSON.parse_string(SaveFile.read(path)["save"])["hero"]["gold"] >= 888.0, "in a fight it is written as it is now")
	await _rest(0.3)
	await _press("Back")
	await _press("Load a save")
	_slots_panel()._on_which(true, [path], 0)
	await _rest(0.4)
	_ok(SaveManager.has_save(1) and SaveManager.slot == 0 and Hero.gold >= 888.0, "one comes in beside the one in play")
	await _shot("paused_loaded")
	for index in range(2, 5):
		SaveManager.take_in(SaveManager.save_text(0))
	await _press("Load a save")
	_ok(_named("Choose a file") == null, "all five taken: none is written over")
	await _shot("full")
	print("--- %d failed ---" % _failed)
	get_tree().quit(1 if _failed > 0 else 0)
