extends "res://tools/try_automator.gd"
## Takes in a save from a text file and photographs every page of it in the running game.
##
##   godot --path . res://scenes/test/look_at_save.tscn -- FOLDER size=390x844 file=FILE.txt [path=reaper] [--touch-preview]


func _go() -> void:
	var file := ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("file="):
			file = arg.trim_prefix("file=")
	for index in SaveManager.SLOT_COUNT:
		SaveManager.erase_slot(index)
	var found := SaveFile.read(file)
	_ok(found.has("save") and SaveManager.take_in(String(found.get("save", ""))) == 0, "it is taken in")
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("path="):  # as far along it as he is allowed
			for _i in 26:
				for node: Dictionary in Content.path(arg.trim_prefix("path="))["nodes"]:
					Hero.buy_node(node["id"])
			Hero.choose_path(arg.trim_prefix("path="))
	get_tree().root.add_child((load("res://scenes/game/game.tscn") as PackedScene).instantiate())
	await _rest(3.5)
	await _shot("fight")
	for page: String in ["gear", "tree", "skills", "worlds", "clan", "deeds", "board", "bazaar"]:
		var hud := get_tree().get_first_node_in_group("hud") as Hud
		if not _panels().is_open(page):
			await _touch(_panels()._tabs.get(page, hud._bazaar), page)
		await _rest(0.5)
		await _shot(page)
	await _touch(_panels()._tabs["tree"], "the tree")
	var tree := _panels().page("tree") as TreePage
	await _touch(tree._tools[4], "the whole screen")
	_ok(_panels().full and tree.size.y > get_viewport().get_visible_rect().size.y * 0.8, "the tree has the whole screen")
	await _shot("tree_full")
	await _touch(tree._tools[4], "back")
	_ok(not _panels().full and _panels()._tabs["gear"].is_visible_in_tree(), "and gives it back")
	await _hero_pages()
	var from := Hero.stage + (Hero.world - 1) * 100
	Engine.time_scale = 4.0
	await _rest(40.0)
	Engine.time_scale = 1.0
	_ok(Hero.stage + (Hero.world - 1) * 100 > from or Hero.stage == 100, "he goes on: stage %d after %d" % [Hero.stage + (Hero.world - 1) * 100, from])
	_ok(is_finite(Hero.gold) and is_finite(Hero.income()[1]) and is_finite(Hero.damage_per_second()), "every number is one")
	await _shot("later")
	# Closed for a night, and opened again.
	SaveManager.save_game()
	var data: Dictionary = JSON.parse_string(SaveManager.save_text(0))
	data["saved_unix"] = int(data["saved_unix"]) - 9 * 3600
	SaveManager.put_text(0, JSON.stringify(data))
	var level := Hero.level
	SaveManager.reload()
	_ok(Hero.level >= level and Hero.level < level + 100 and float(SaveManager.last_offline.get("xp", 0.0)) > 0.0,
		"a night away pays: level %d to %d" % [level, Hero.level])
	print("--- %d failed ---" % _failed)
	get_tree().quit(1 if _failed > 0 else 0)


## His looks and his numbers, by way of the pause menu.
func _hero_pages() -> void:
	var hud := get_tree().get_first_node_in_group("hud") as Hud
	await _touch(hud._pause, "pause")
	await _touch(_words("Settings"), "Settings")
	await _shot("settings")
	for page: String in ["Looks", "Stats"]:
		await _touch(_words(page), page)
		var menu := get_tree().get_first_node_in_group("pause_menu")
		_ok(menu.call("_hero_page_up") == page.to_lower(), "%s is in the settings" % page)
		await _shot(page.to_lower())
		await _touch(_words("Back"), "Back")
	await _touch(_words("Back"), "Back")
	await _touch(_words("Resume"), "Resume")
	_ok(not get_tree().paused, "and on he goes")


func _words(words: String) -> Button:
	for one: Node in get_tree().root.find_children("*", "Button", true, false):
		if (one as Button).is_visible_in_tree() and (one as Button).text == words:
			return one as Button
	return null
