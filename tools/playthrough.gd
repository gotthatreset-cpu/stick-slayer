extends Node
## Plays the game without a screen, fast, and prints how long everything took.
##
##   godot --headless --path . res://scenes/test/playthrough.tscn -- \
##       [hours=6] [clicks=0|4|8] [worlds=1] [seed=4] [every=10] [tune=FILE.json] [skills=yes|no]
##
## clicks   taps a second while there is something to tap
## every    seconds between looks at the shop and the tree
## auto     yes: with the whole Automator from the start, and a plan of everything
## keep     FILE to write the hero to when the hours are over
## from     such a FILE to go on from, to try the far end without playing up to it
## path     one of the five, walked from the moment it opens
## artifacts=no  without them
## trials   yes: every challenge twice at the end, to see what medal it comes to
## log      FILE to write a line to every `beat` seconds (60), for tools/progress_graphs.py
## tune     a JSON object of balance.json numbers to try instead
##
## He buys the cheapest thing that helps, walks the tree towards skills first,
## and goes back to a boss when he is a fifth stronger than when he lost.

const STEP := 1.0 / 20.0

var _clock: float = 0.0
var _o: Dictionary = {}
var _rows: Array[Dictionary] = []
var _lost_at: float = 0.0


func _ready() -> void:
	SaveManager.use_scratch_folder()
	SaveManager.autosave_enabled = false
	AudioManager.enabled = false
	SaveManager.wipe()
	for arg: String in OS.get_cmdline_user_args():
		var parts := arg.split("=", true, 1)
		_o[parts[0]] = parts[1] if parts.size() > 1 else "yes"
	if _o.has("tune"):
		Content.balance.merge(JSON.parse_string(
			FileAccess.get_file_as_string(String(_o["tune"]))), true)
		Hero.reset_all()
	if _o.has("clan"):  # one that clan_years.gd has kept; it stays as it is
		Clan.from_dict(JSON.parse_string(FileAccess.get_file_as_string(String(_o["clan"]))))
	if _o.has("from"):
		Hero.from_dict(JSON.parse_string(FileAccess.get_file_as_string(String(_o["from"]))))
		_deep = Hero.deepest
	if _o.has("auto"):
		Hero.nodes[StatWords.teacher("autopilot")] = 1
		for data: Dictionary in Content.automator["nodes"]:
			Automator.nodes[data["id"]] = 1
		Hero.recompute()
		Automator._count()
		Automator.plans[0] = []
		for line: String in ["always:warcry", "cry_on:titan", "always:heavy", "always:flurry", "always:quickstep",
				"always:fortune", "energy_30:breath", "energy_90:storm", "always:rewind", "always:tap", "escaped:push"]:
			Automator.add_line(line.get_slice(":", 0), line.get_slice(":", 1))
	if _o.has("log"):
		_log = FileAccess.open(String(_o["log"]), FileAccess.WRITE)
		_log.store_line("seconds,world,stage,best,depth,level,nodes,pieces,log10_dps,log10_gold,log10_embers,suns,"
			+ "kills,ascensions,transcensions,energy,mana,lost")
	var battle := Battle.new()
	battle.set_physics_process(false)
	add_child(battle)
	battle.reseed(int(_opt("seed", "4")))
	Hero.set_process(false)
	EventBus.boss_escaped.connect(func(stage: int) -> void:
		_lost_at = Hero.damage_per_second()
		_row()["lost"] += 1
		_row()["stuck"] = stage)
	EventBus.level_up.connect(func(_l: int) -> void: _row()["levels"] += 1)
	EventBus.gear_levelled.connect(func(_s: String, _l: int) -> void: _row()["buys"] += 1)
	EventBus.gear_bought.connect(func(_s: String, _i: Dictionary) -> void: _row()["pieces"] += 1)
	var clicks := float(_opt("clicks", "4"))
	var every := float(_opt("every", "10"))
	var shop_at := 0.0
	var tap := 0.0
	_begin_row()
	while _clock < float(_opt("hours", "6")) * 3600.0:
		_clock += STEP
		Hero.play_time = _clock
		battle.step(STEP)
		if clicks > 0.0:
			tap += clicks * STEP
			while tap >= 1.0:
				tap -= 1.0
				battle.click()
		if _clock >= shop_at:
			shop_at = _clock + every
			_shop()
			if not Hero.auto_advance and Hero.damage_per_second() > _lost_at * 1.2:
				battle.set_auto_advance(true)
			if _opt("skills", "yes") == "yes" and battle.in_reach() != null:
				_use_skills(battle)
		if _log != null and _clock >= _log_at:
			_log_at = _clock + float(_opt("beat", "60"))
			_write_log()
		if _o.has("ascend"):
			_think()
			if Hero.crowns >= Hero.world:
				print("  world %2d  %9s  level %d" % [Hero.world, Num.format_duration(_clock), Hero.level])
				Hero.enter_world(Hero.world + 1)
				Hero.auto_advance = true
			continue
		var block := int((Hero.best_stage - 1) / 10)
		if block > int(_row()["block"]):
			_begin_row()
		if Hero.crowns >= Hero.world:
			_end_row()
			print("\nWORLD %d DONE in all %s, level %d, %d pieces" % [
				Hero.world, Num.format_duration(_clock), Hero.level, Hero.gear_count])
			if Hero.crowns >= int(_opt("worlds", "1")):
				break
			Hero.enter_world(Hero.world + 1)
			Hero.auto_advance = true
			_begin_row()
	if _o.has("trials"):
		for one: Dictionary in Content.trials:
			if _o["trials"] != "yes":  # that many times as tough, and nothing ends it but the clock
				one["foe"] = float(one["foe"]) * float(_o["trials"])
				one["medals"] = [one["seconds"], one["seconds"], one["seconds"]] if one["goal"] == "time" else [1, 2, 99999]
			var said := ""
			for with: float in [clicks, 0.0, 8.0]:
				Hero.medals.clear()
				battle.start_trial(String(one["id"]))
				var beat := 0.0
				while not battle.trial.over:
					battle.step(STEP)
					tap += with * STEP
					while tap >= 1.0:
						tap -= 1.0
						battle.click()
					beat -= STEP
					if beat <= 0.0:
						beat = 0.5
						_use_skills(battle)
				said += "  %d taps: %s medal %d" % [with, "%.1f s" % battle.trial.clock if battle.trial.by_time()
					else "%d" % battle.trial.kills, battle.trial.medal]
				battle.leave_trial()
			print("TRIAL %-8s %s" % [one["id"], said])
	if _o.has("keep"):
		FileAccess.open(String(_o["keep"]), FileAccess.WRITE).store_string(JSON.stringify(Hero.to_dict()))
	if _o.has("ascend"):
		get_tree().quit(0)
		return
	_report()
	get_tree().quit(0 if Hero.crowns >= int(_opt("worlds", "1")) else 1)


var _log: FileAccess
var _log_at: float = 0.0


func _write_log() -> void:
	var lost := 0
	for row: Dictionary in _rows:
		lost += int(row["lost"])
	_log.store_csv_line(PackedStringArray([_clock, Hero.world, Hero.stage, Hero.best_stage,
		(Hero.world - 1) * Hero.STAGES + Hero.best_stage, Hero.level, Hero.nodes.size(), Hero.gear_count,
		log(maxf(Hero.damage_per_second(), 1.0)) / log(10.0), log(maxf(Hero.gold, 1.0)) / log(10.0),
		log(maxf(Hero.embers, 1.0)) / log(10.0), Hero.suns, Hero.counter_of("kills"),
		Hero.counter_of("ascensions"), Hero.counter_of("transcensions"),
		Hero.energy / Hero.stat("energy_max"), Hero.mana / Hero.stat("mana_max"), lost]))


var _deep: int = 0
var _deep_at: float = 0.0
var _run_at: float = 0.0
var _hundred: String = "-"


## Goes back when it has got him nowhere for a while: ascend=MINUTES.
func _think() -> void:
	if Hero.deepest > _deep:
		if _deep < 100 and Hero.deepest >= 100:
			_hundred = Num.format_duration(_clock - _run_at)
		_deep = Hero.deepest
		_deep_at = _clock
	if _clock - _deep_at < float(_o["ascend"]) * 60.0 or not Hero.can_ascend():
		return
	var up := Hero.can_transcend() and Hero.suns_due() >= maxi(int(_opt("suns", "4")), int(counter("suns") * float(_opt("share", "0.25"))))
	var won := Hero.embers_for()
	var first := Hero.counter_of("ascensions")
	var said := "%9s  %s %2d: depth %4d after %8s (first hundred %8s)  level %3d  +%s Embers" % [
		Num.format_duration(_clock), "TRANSCEND" if up else "ascend", first + 1, Hero.deepest,
		Num.format_duration(_clock - _run_at), _hundred, Hero.level, Num.format(won)]
	if up:
		said += "  +%d Suns" % Hero.transcend()
	else:
		Hero.ascend()
	print(said)
	for id: String in ["road", "flame", "moon", "tide", "weaver", "mountain", "road", "flame", "tide", "moon"] \
			+ ["road", "flame", "tide", "road", "flame", "tide", "weaver", "weaver"]:
		Hero.raise_spirit(id)
	# The cheap helpers with a tenth of it each, the bear and the magpie with the rest.
	for one: Dictionary in Content.guardians:
		while Hero.spirit_cost(one["id"]) <= Hero.embers * 0.10:
			if not Hero.raise_spirit(one["id"]):
				break
	var going := true
	while going:
		going = false
		for id: String in ["bear", "magpie", "mouse", "ram"]:
			# A fiftieth more at a time: far on it is tens of thousands of levels.
			going = Hero.raise_spirit(id, 1 + floori(Hero.spirit_level(id) / 50.0)) \
				or Hero.raise_spirit(id) or going
	_deep = 0
	_deep_at = _clock
	_run_at = _clock
	_hundred = "-"


func counter(key: String) -> float:
	return Hero.counter_of(key)


func _use_skills(battle: Battle) -> void:
	for one: Dictionary in Content.skills:
		if one["id"] in ["breath"] and Hero.energy > 50.0:
			continue
		if one["kind"] != "passive" and not Hero.active.has(one["id"]):
			if battle.why_not(String(one["id"])).is_empty():
				battle.use_skill(String(one["id"]))
	for id: String in Hero.known_arts():
		if not Hero.active.has(id) and (id not in ["raise", "burst", "moon", "souls"] or Automator.can_do(id, battle)) \
				and (id != "burst" or battle.arts.raised.size() >= 3) and battle.why_not(id).is_empty():
			battle.use_skill(id)


func _opt(key: String, fallback: String) -> String:
	return String(_o.get(key, fallback))


func _row() -> Dictionary:
	return _rows.back()


func _begin_row() -> void:
	if not _rows.is_empty():
		_end_row()
	_rows.append({"world": Hero.world, "block": int((Hero.best_stage - 1) / 10),
		"from": _clock, "levels": 0, "buys": 0, "pieces": 0, "lost": 0, "stuck": 0})


func _end_row() -> void:
	if not _row().has("took"):
		_row()["took"] = _clock - float(_row()["from"])
		_row()["dps"] = Hero.damage_per_second()
		_row()["level"] = Hero.level


func _shop() -> void:
	while Hero.gold >= Hero.offer_cost():
		Hero.buy_offer(0)
	for _i in 200:
		var best := ""
		var price := Hero.gold
		for slot_id: String in Hero.gear:
			var cost := Hero.level_cost(slot_id)
			if cost <= price:
				price = cost
				best = slot_id
		# Save for the next piece once levels cost a good part of it.
		if best.is_empty() or price > Hero.offer_cost() * 0.4:
			break
		Hero.level_gear(best)
	if _o.has("path") and Hero.path_is_open():
		_along(String(_o["path"]))
	while Hero.skill_points() > 0:
		var pick := ""
		for data: Dictionary in Content.tree:
			if Hero.can_buy_node(String(data["id"])):
				if pick.is_empty() or (data["big"] and not Content.tree_node(pick)["big"]):
					pick = String(data["id"])
		if pick.is_empty() or not Hero.buy_node(pick):
			break
	if _opt("artifacts", "yes") == "yes":
		for id: String in ["candle", "bell", "hook"] if Hero.artifacts.size() < 3 else Hero.artifacts.keys():
			Hero.raise_artifact(id)


## Along his path with the points it brings, by the shortest way to each skill, and
## then the rest; "first=yes" puts all he has into it.
func _along(id: String) -> void:
	var pre := Hero.gate(id).trim_suffix("gate")
	var way: Array[String] = [pre + "gate"]
	for k in range(1, 5):
		for row: String in ["%d0", "%d1", "%d3", "0%d"]:
			way.append(pre + row % k)
	way.append(pre + "end")
	for k in range(1, 5):
		way.append_array([pre + "%d2" % k, pre + "%d4" % k])
	for one: String in way:
		while not Hero.has_node_bought(one) and (Hero.path_points() > 0 or _opt("first", "no") == "yes"):
			if not Hero.buy_node(one):
				return


func _report() -> void:
	_end_row()
	print(" world stages      from    took  levels  level  pieces  buys/min  lost (at)       dps")
	for row: Dictionary in _rows:
		print("  %3d  %3d-%3d  %8s  %5.1fm  %5d  %5d  %6d  %8.1f  %4d (%d)  %8s" % [
			row["world"], int(row["block"]) * 10 + 1, int(row["block"]) * 10 + 10,
			Num.format_duration(row["from"]), float(row["took"]) / 60.0, row["levels"],
			row["level"], row["pieces"], float(row["buys"]) / maxf(row["took"], 1.0) * 60.0,
			row["lost"], row["stuck"], Num.format(row["dps"])])
	print("TOTAL %s  world %d stage %d  level %d  stardust %d" % [
		Num.format_duration(_clock), Hero.world, Hero.best_stage, Hero.level, Hero.stardust])
