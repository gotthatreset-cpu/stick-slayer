extends "res://tools/playthrough.gd"
## A save from the far end of the game, as a locked text file, for trying things
## there without the ten thousand hours.
##
##   godot --headless --path . res://scenes/test/make_endgame.tscn -- out=FILE.txt clan=clan_10000.json [play=20] [until=42]
##
## clan    what clan_years.gd keeps after 10,000 hours
## play    minutes he then plays on by himself, in world 36, so that his gear,
##         his gold and what he earns are what they would be
## until   or until he is past the middle of this world

const WORLDS := 35


func _ready() -> void:
	SaveManager.use_scratch_folder()
	SaveManager.autosave_enabled = false
	AudioManager.enabled = false
	Achievements.auto_check = false
	SaveManager.wipe()
	for arg: String in OS.get_cmdline_user_args():
		_o[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	_make_clan()
	_make_hero()
	print("hero after %d ms" % Time.get_ticks_msec())
	_make_automator()
	print("automator after %d ms" % Time.get_ticks_msec())
	_play_on(float(_opt("play", "20")) * 60.0)
	_dress()
	_remember_better_days()
	Hero.stardust = 5000
	Hero.energy = Hero.stat("energy_max")
	Hero.mana = Hero.stat("mana_max")
	Hero.counters["made"] = 1.0  # Not one for the leaderboard.
	SaveManager.save_game()
	var wrong := SaveFile.write(String(_o["out"]), SaveFile.lock(SaveManager.save_text(SaveManager.slot)))
	print("written %s" % ("well" if wrong.is_empty() else wrong))
	_check(String(_o["out"]))


func _make_clan() -> void:
	var clan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(String(_o["clan"])))
	# Its times are from another clock.
	clan.merge({"title": "The Last Vigil", "hunts": [], "war": {}, "posts": {}, "contracts": [], "news": [], "tries": 3, "next_try": 0.0}, true)
	Clan.from_dict(clan)


func _make_hero() -> void:
	Hero.play_time = 10000.0 * 3600.0
	Hero.counters = {
		"kills": 24.0e6, "bosses": 410000.0, "elites": 900000.0, "crits": 60.0e6, "clicks": 30.0e6,
		"best_stage": 100.0, "ascensions": 900.0, "transcensions": 60.0, "spirits_raised": 400000.0,
		"gear_bought": 90000.0, "gear_levels": 9.0e6, "treasures": 480000.0, "skills": 5.0e6,
		"bosses_escaped": 21000.0, "gold": 1.0e90, "most_crowns": float(WORLDS),
		"clan_dug": 55.0, "clan_hunts": 12000.0, "clan_contracts": 20000.0, "clan_gods": 107.0,
		"clan_wars": 1101.0, "clan_built": 800.0, "clan_league": float(Clan.league), "clan_trained": 15000.0,
	}
	for kind: String in Content.monsters:
		Hero.counters["kills_" + kind] = 500000.0
	for tip: Dictionary in FirstSteps.TIPS:
		Hero.counters["tip_" + String(tip["id"])] = 1.0
	Hero.level = 640
	# What all he has ever done comes to in Suns, shared out among the elders.
	Hero.crowns = WORLDS
	Hero.deepest = WORLDS * Hero.STAGES
	var ever := Hero.suns_for(Hero.embers_for())
	Hero.suns = ever
	Hero.counters["suns"] = float(ever)
	print("%d Suns in all" % ever)
	while Hero.suns > 0:
		var rose := false
		for id: String in ["weaver", "road", "flame", "tide", "moon", "mountain"]:
			rose = Hero.raise_spirit(id) or rose
		if not rose:
			break
	# And the Embers of the last time he ascended among the guardians.
	Hero.embers = Hero.embers_for(Hero.deepest - 100)
	Hero.embers_ever = Hero.embers * 1.5
	for one: Dictionary in Content.guardians:
		while one.has("most") and Hero.raise_spirit(one["id"]):
			pass
	for id: String in ["fox", "cat", "owl"]:
		while Hero.spirit_cost(id) < Hero.embers * 0.01 and Hero.raise_spirit(id):
			pass
	var purse := Hero.embers
	for id: String in ["bear", "magpie", "ram", "mouse"]:
		Hero.embers = purse * 0.23  # The rest is for the player to try.
		Hero.raise_spirit(id, 0)
	Hero.embers = purse * 0.08
	print("guardians after %d ms: %s" % [Time.get_ticks_msec(), Hero.guardians])
	Hero.enter_world(WORLDS + 1)


func _make_automator() -> void:
	Hero.nodes[StatWords.teacher("autopilot")] = 1
	Automator.bought = 60
	Automator._count()
	var going := true
	while going:
		going = false
		for data: Dictionary in Content.automator["nodes"]:
			if not Automator.has(data["id"]) and Automator.buy(data["id"]):
				going = true
	Automator.plans = [[], [], []]
	var plans: Array = [
		["always:warcry", "cry_on:titan", "always:heavy", "always:flurry", "always:quickstep", "always:fortune",
			"energy_30:breath", "energy_90:storm", "always:buy_new", "always:level_cheap", "escaped:push", "always:tap"],
		["always:buy_new", "always:level_cheap", "always:tap"],
		["boss:warcry", "boss:titan", "boss:heavy", "always:tap"]]
	for which in 3:
		Automator.active = which
		for line: String in plans[which]:
			if not Automator.add_line(line.get_slice(":", 0), line.get_slice(":", 1)):
				print("  not in plan %d: %s" % [which + 1, line])
	Automator.active = 0


func _play_on(seconds: float) -> void:
	var battle := Battle.new()
	battle.set_physics_process(false)
	add_child(battle)
	battle.reseed(11)
	Hero.set_process(false)
	_shop()
	print("first shopping after %d ms, %d nodes" % [Time.get_ticks_msec(), Hero.nodes.size()])
	var next := 0.0
	var started := Time.get_ticks_msec()
	while _clock < seconds and Time.get_ticks_msec() - started < 80000:
		_clock += STEP
		Hero.play_time += STEP
		battle.step(STEP)
		if _clock >= next:
			next = _clock + 10.0
			_shop()
		if Hero.crowns >= Hero.world:
			print("  world %d done after %s, level %d" % [Hero.world, Num.format_duration(_clock), Hero.level])
			Hero.enter_world(Hero.world + 1)
			Hero.auto_advance = true
		if _o.has("until") and Hero.world >= int(_o["until"]) and Hero.best_stage >= 60:
			break
	print("played %s, world %d stage %d" % [Num.format_duration(_clock), Hero.world, Hero.best_stage])
	battle.free()


## Two deeds go by what he has at the moment. He will have done them long ago, in
## some easier world.
func _remember_better_days() -> void:
	Achievements.auto_check = true
	var slot_id: String = Hero.gear.keys()[0]
	var at := int(Hero.gear[slot_id]["level"])
	Hero.gear[slot_id]["level"] = 60
	Hero.level += 8
	for _i in 3:  # Some deeds count the others.
		Achievements.check_all()
	Hero.gear[slot_id]["level"] = at
	Hero.level -= 8
	Hero.recompute()


func _dress() -> void:
	Hero.stardust = 1000000
	for item: Dictionary in Cosmetics.items:
		if not Cosmetics.is_owned(item["id"]):
			Cosmetics.buy(item["id"])


## Read back as the game would, into an empty place, and told.
func _check(path: String) -> void:
	var found := SaveFile.read(path)
	SaveManager.erase_slot(SaveManager.slot)
	Clan.reset_all()
	if found.has("wrong") or SaveManager.take_in(found["save"]) < 0:
		print("FAIL: %s" % found.get("wrong", "not taken in"))
		get_tree().quit(1)
		return
	print("world %d stage %d, level %d, %s damage a second, %s gold, %d Crowns" % [Hero.world, Hero.stage, Hero.level,
		Num.format(Hero.damage_per_second()), Num.format(Hero.gold), Hero.crowns])
	print("nodes %d of %d, mastery %d, %d points left; Automator nodes %d of %d, %d left" % [Hero.nodes.size(), Content.tree.size(),
		int(Hero.nodes.get("mastery", 0)), Hero.skill_points(), Automator.nodes.size(), (Content.automator["nodes"] as Array).size(), Automator.points()])
	print("Embers %s, due %s; Suns %d, due %d; guardians %s; elders %s" % [Num.format(Hero.embers), Num.format(Hero.embers_for()),
		Hero.suns, Hero.suns_due(), Hero.guardians, Hero.elders])
	print("clan %d, league %d, %d members; looks %d of %d; deeds %d of %d; played %s; Stardust %d" % [Clan.level, Clan.league, Clan.members.size(),
		Cosmetics.owned_count(), Cosmetics.count(), Achievements.earned_count(), Achievements.count(), Num.format_duration(Hero.play_time), Hero.stardust])
	for one: Dictionary in Achievements.achievements:
		if not Achievements.is_earned(one["id"]):
			print("  not yet: %s (%s %s)" % [one["name"], one["stat"], one["at"]])
	get_tree().quit(0)
