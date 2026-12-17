extends Node
## Plays the game without a screen, fast, and prints how long everything took.
##
##   godot --headless --path . res://scenes/test/playthrough.tscn -- \
##       [hours=6] [clicks=0|4|8] [worlds=1] [seed=4] [every=10] [tune=FILE.json] [skills=yes|no]
##
## clicks   taps a second while there is something to tap
## every    seconds between looks at the shop and the tree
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
				for one: Dictionary in Content.skills:
					if one["id"] in ["breath"] and Hero.energy > 50.0:
						continue
					if one["kind"] != "passive" and not Hero.active.has(one["id"]):
						if battle.why_not(String(one["id"])).is_empty():
							battle.use_skill(String(one["id"]))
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
	_report()
	get_tree().quit(0 if Hero.crowns >= int(_opt("worlds", "1")) else 1)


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
	while Hero.skill_points() > 0:
		var pick := ""
		for data: Dictionary in Content.tree:
			if Hero.can_buy_node(String(data["id"])):
				if pick.is_empty() or (data["big"] and not Content.tree_node(pick)["big"]):
					pick = String(data["id"])
		if pick.is_empty() or not Hero.buy_node(pick):
			break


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
