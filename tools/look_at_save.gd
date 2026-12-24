extends "res://tools/try_automator.gd"
## Takes in a save from a text file and photographs every page of it in the running game.
##
##   godot --path . res://scenes/test/look_at_save.tscn -- FOLDER size=390x844 file=FILE.txt [--touch-preview]


func _go() -> void:
	var file := ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("file="):
			file = arg.trim_prefix("file=")
	for index in SaveManager.SLOT_COUNT:
		SaveManager.erase_slot(index)
	var found := SaveFile.read(file)
	_ok(found.has("save") and SaveManager.take_in(String(found.get("save", ""))) == 0, "it is taken in")
	get_tree().root.add_child((load("res://scenes/game/game.tscn") as PackedScene).instantiate())
	await _rest(3.5)
	await _shot("fight")
	for page: String in ["gear", "tree", "skills", "worlds", "clan", "bazaar", "looks", "deeds", "stats"]:
		if not _panels().is_open(page):
			await _touch(_panels()._tabs[page], page)
		await _rest(0.5)
		await _shot(page)
	var from := Hero.stage + (Hero.world - 1) * 100
	Engine.time_scale = 4.0
	await _rest(40.0)
	Engine.time_scale = 1.0
	_ok(Hero.stage + (Hero.world - 1) * 100 > from, "he goes on: stage %d after %d" % [Hero.stage + (Hero.world - 1) * 100, from])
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
