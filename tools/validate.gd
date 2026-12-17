extends Node
## Checks the rules of the game without a screen.
##
##   godot --headless --path . res://scenes/test/validate.tscn

var _checks: int = 0
var _failed: int = 0
var _battle: Battle


func _ready() -> void:
	SaveManager.use_scratch_folder()
	SaveManager.autosave_enabled = false
	Achievements.auto_check = false
	AudioManager.enabled = false
	SaveManager.wipe()
	_battle = Battle.new()
	_battle.set_physics_process(false)
	add_child(_battle)
	_battle.reseed(7)
	_check_data()
	_check_tree()
	_check_fight()
	_check_boss()
	_check_gear()
	_check_skills()
	_check_autopilot()
	_check_worlds()
	_check_bazaar()
	_check_saving()
	_check_numbers()
	_check_signals()
	SaveManager.wipe()
	print("--- %d checks, %d failed ---" % [_checks, _failed])
	get_tree().quit(1 if _failed > 0 else 0)


func _ok(good: bool, what: String) -> void:
	_checks += 1
	if not good:
		_failed += 1
	print("  [%s] %s" % ["ok" if good else "FAIL", what])


func _fresh(stage: int = 1) -> void:
	Hero.reset_all()
	Hero.best_stage = stage
	_battle.at = 0.0
	_battle.start_stage(stage)


func _run(seconds: float) -> void:
	for _i in int(seconds * 30.0):
		_battle.step(1.0 / 30.0)


# --------------------------------------------------------------------- data

func _check_data() -> void:
	print("\n-- data --")
	_ok(Content.load_errors().is_empty(), "every file loads (%s)" % Content.load_errors())
	_ok(ZoneManager.load_errors().is_empty(), "and the lands")
	_ok(Achievements.load_errors().is_empty(), "and the deeds %s" % [Achievements.load_errors()])
	var lost: Array[String] = []
	for i in ZoneManager.zone_count():
		var here: Dictionary = Content.lands.get(ZoneManager.zone(i)["id"], {})
		for kind: String in (here.get("monsters", []) as Array) + (here.get("bosses", []) as Array):
			if Content.monster(kind).is_empty():
				lost.append(kind)
		if (here.get("monsters", []) as Array).size() < 2 or (here.get("bosses", []) as Array).is_empty():
			lost.append(String(ZoneManager.zone(i)["id"]))
	_ok(lost.is_empty(), "every land has its monsters and bosses (%s)" % [lost])
	var odd: Array[String] = []
	for slot: Dictionary in Content.slots:
		for id: String in slot["bonuses"]:
			if Content.bonus(id).is_empty() or not Hero.BASE.has(id):
				odd.append(id)
	for node: Dictionary in Content.tree:
		for effect: Dictionary in node["effects"]:
			if effect["op"] == "skill":
				if Content.skill(effect["stat"]).is_empty():
					odd.append(String(effect["stat"]))
			elif not Hero.BASE.has(effect["stat"]):
				odd.append(String(effect["stat"]))
	_ok(odd.is_empty(), "every bonus and node names a real number (%s)" % [odd])
	var deeds: Array[String] = []
	var known := Achievements.known_stats()
	for deed: Dictionary in Achievements.achievements:
		var stat := String(deed["stat"])
		if not known.has(stat) and not stat.begins_with("kills_") and not stat.begins_with("tip_"):
			deeds.append(stat)
	_ok(deeds.is_empty(), "every deed counts something that is counted (%s)" % [deeds])


func _check_tree() -> void:
	print("\n-- the tree --")
	_fresh()
	var lonely: Array[String] = []
	var taught := {}
	for node: Dictionary in Content.tree:
		for next: String in node["links"]:
			if not (Content.tree_node(next)["links"] as Array).has(node["id"]):
				lonely.append(String(node["id"]))
		for effect: Dictionary in node["effects"]:
			if effect["op"] == "skill":
				taught[effect["stat"]] = true
	_ok(lonely.is_empty(), "links go both ways")
	for skill: Dictionary in Content.skills:
		_ok(skill.get("known", false) or taught.has(skill["id"]), "%s can be learnt" % skill["name"])
	_ok(not Hero.can_buy_node("blade_1a"), "nothing to spend at level 1")
	Hero.level = 400
	var bought := 0
	var going := true
	while going:
		going = false
		for node: Dictionary in Content.tree:
			if not node.get("repeats", false) and Hero.buy_node(String(node["id"])):
				bought += 1
				going = true
	_ok(bought == Content.tree.size() - 1, "every node can be reached (%d)" % bought)
	_ok(Hero.tree_done() and Hero.buy_node("mastery") and Hero.buy_node("mastery"),
		"then Mastery, more than once")
	_ok(Hero.known_skills().size() == Content.skills.size(), "and every skill is known")
	var points := Hero.skill_points()
	Hero.forget_tree()
	_ok(Hero.skill_points() == points + bought + 2, "forgetting gives all of it back")


# -------------------------------------------------------------------- fight

func _check_fight() -> void:
	print("\n-- the fight --")
	_fresh()
	_ok(_battle.monsters.size() == Battle.AHEAD, "monsters stand ahead of him")
	_run(30.0)
	_ok(Hero.counter_of("kills") > 0, "he fights by himself (%d)" % Hero.counter_of("kills"))
	_ok(Hero.gold > 0.0 and Hero.xp > 0.0, "and is paid for it")
	_fresh()
	for _i in 300:
		_battle.click()
		_battle.step(1.0 / 30.0)
	var tapped := Hero.counter_of("clicks")
	_ok(tapped > 100 and tapped <= Battle.MOST_CLICKS * 11.0,
		"thirty taps a second count as %d in ten seconds" % tapped)
	var best := Hero.best_stage
	Hero.gold = 1e6
	for _i in 4:
		Hero.gold = 1e9
		Hero.buy_offer(0)
	_run(60.0)
	_ok(Hero.best_stage > best, "stages open as he clears them (%d)" % Hero.best_stage)
	_battle.go_to_stage(1)
	_ok(Hero.stage == 1 and not Hero.auto_advance, "he stays where he is sent")
	_run(20.0)
	_ok(Hero.stage == 1, "and goes on staying there")
	_battle.set_auto_advance(true)
	_ok(Hero.stage == Hero.best_stage, "until he is let go")
	var was := _battle.at
	_run(1.0)
	_ok(_battle.at >= was, "he never runs backwards")


func _check_boss() -> void:
	print("\n-- bosses --")
	_fresh(5)
	_ok(_battle.monsters.size() == 1 and _battle.monsters[0].boss, "every fifth stage is one boss")
	Hero.gear.clear()
	var lost := [0]
	var count := func(_stage: int) -> void: lost[0] += 1
	EventBus.boss_escaped.connect(count)
	_run(50.0)
	EventBus.boss_escaped.disconnect(count)
	_ok(lost[0] == 1 and Hero.stage == 4, "too weak, the boss gets away and he is back at stage 4")
	_ok(not Hero.auto_advance, "and does not run straight back into it")
	_fresh(5)
	Hero.gold = 1e12
	for _i in 8:
		Hero.buy_offer(0)
	var dust := Hero.stardust
	_run(20.0)
	_ok(Hero.best_stage > 5 and Hero.stardust > dust, "strong enough, it falls and leaves Stardust")
	dust = Hero.stardust
	_battle.go_to_stage(5)
	_run(12.0)
	_ok(Hero.stardust == dust, "but only the first time")


func _check_gear() -> void:
	print("\n-- gear --")
	_fresh()
	_ok(Hero.offers.size() == 3 and Hero.offer_cost() == 0.0, "three on offer, the first for nothing")
	_ok(Hero.buy_offer(1) and Hero.gear.has("weapon"), "it is something to hit with")
	_ok(not Hero.buy_offer(0), "the second has to be paid for")
	var before := Hero.attack_damage()
	Hero.gold = 1e6
	_ok(Hero.level_gear("weapon", 10) and Hero.attack_damage() > before * 1.5, "ten levels are worth having")
	var deal := Hero.level_many("weapon", 0)
	_ok(deal["count"] > 0 and deal["cost"] <= Hero.gold, "as many as he can pay for is never more")
	for _i in 7:
		Hero.gold = 1e15
		Hero.buy_offer(0)
	_ok(Hero.gear.size() == 8, "eight pieces fill eight slots")
	var top := 0
	Hero.world = 1
	for _i in 60:
		Hero.gold = 1e60
		Hero.buy_offer(0)
		for item: Dictionary in Hero.gear.values():
			top = maxi(top, int(item["look"]))
	_ok(top == 7, "and the best looking are reached")


func _check_skills() -> void:
	print("\n-- skills --")
	_fresh(3)
	Hero.level = 200
	for node: Dictionary in Content.tree:
		Hero.nodes[node["id"]] = 1
	Hero.recompute()
	for skill: Dictionary in Content.skills:
		if skill["kind"] == "passive":
			continue
		var id := String(skill["id"])
		Hero.cooldowns.clear()
		Hero.energy = 100.0
		Hero.mana = 100.0
		_ok(_battle.use_skill(id), "%s works" % skill["name"])
		if id == "rewind":
			continue
		_ok(_battle.why_not(id) == "cooldown", "and then has to wait")
	Hero.cooldowns.clear()
	Hero.energy = 0.0
	Hero.mana = 0.0
	_ok(_battle.why_not("flurry") == "energy" and _battle.why_not("warcry") == "mana", "each wants its own fuel")
	_fresh(3)
	Hero.nodes["fist_3b"] = 1
	Hero.recompute()
	Hero.energy = 100.0
	_battle.use_skill("storm")
	_run(60.0)
	_ok(not Hero.active.has("storm"), "a storm blows itself out")
	for skill: Dictionary in Content.skills:
		Hero.active[skill["id"]] = 1.0
	_battle.step(1.5)
	_ok(Hero.active.size() <= 1, "and everything else runs out")


func _check_autopilot() -> void:
	print("\n-- autopilot --")
	_fresh()
	Hero.auto_gear = true
	_run(10.0)
	_ok(Hero.gear.is_empty(), "nothing by itself before it is learnt")
	for node: Dictionary in Content.tree:
		for effect: Dictionary in node["effects"]:
			if effect["stat"] == "autopilot":
				Hero.nodes[node["id"]] = 1
	Hero.recompute()
	Hero.auto_skills["flurry"] = true
	_run(30.0)
	_ok(not Hero.gear.is_empty() and Hero.counter_of("skills") > 0, "then it buys and uses skills")


func _check_worlds() -> void:
	print("\n-- worlds --")
	_fresh(100)
	Hero.level = 60
	Hero.nodes["blade_1a"] = 1
	Hero.stardust = 5
	Hero.recompute()
	Hero.enter_world(2)
	_ok(Hero.world == 1, "the next world is shut until this one is done")
	Hero.level = 60
	Hero.best_stage = 100
	_battle.start_stage(100)
	Hero.gear["weapon"] = {"slot": "weapon", "name": "x", "rank": 0, "look": 0, "level": 0, "damage": 1e30, "cost": 1.0}
	Hero.recompute()
	_run(20.0)
	_ok(Hero.crowns == 1, "the hundredth boss gives a Crown")
	_ok(Hero.stage == 100, "and the road waits there for him")
	var level := Hero.level
	Hero.enter_world(2)
	_ok(Hero.world == 2 and Hero.stage == 1 and Hero.gear.is_empty() and Hero.gold == 0.0, "the next starts with empty pockets")
	_ok(Hero.level == level and Hero.has_node_bought("blade_1a") and Hero.stardust >= 5, "but he is still who he was")
	for w in range(1, 9):
		Hero.crowns = w
		Hero.world = w
		var last := -1
		var good := true
		for s in range(1, 101):
			good = good and Hero.land_of(s) >= last
			last = Hero.land_of(s)
		_ok(good, "world %d goes through its lands in order" % w)


func _check_bazaar() -> void:
	print("\n-- the bazaar --")
	_fresh()
	_ok(not Hero.buy_good("gold_potion"), "nothing without Stardust")
	Hero.stardust = 1000
	var gold := Hero.gold_mult()
	_ok(Hero.buy_good("gold_potion") and Hero.gold_mult() > gold * 1.9, "the brew doubles gold")
	_battle.step(0.1)
	Hero.potions["gold_potion"] = 0.05
	_battle.step(0.1)
	_ok(is_equal_approx(Hero.gold_mult(), gold), "until it wears off")
	Hero.buy_good("chests")
	_battle.start_stage(1)
	_ok(_battle.monsters[0].treasure and _battle.monsters[3].treasure, "a chest party is all chests")
	Hero.level = 10
	Hero.buy_node("blade_1a")
	Hero.buy_good("forget")
	_ok(Hero.nodes.is_empty(), "forgetting empties the tree")


func _check_saving() -> void:
	print("\n-- saving --")
	_fresh(12)
	Hero.level = 30
	Hero.gold = 1.5e44
	Hero.buy_offer(0)
	Hero.buy_node("blade_1a")
	Hero.auto_skills["flurry"] = true
	_run(5.0)
	var before := JSON.stringify(Hero.to_dict())
	_ok(SaveManager.save_game(), "the game saves")
	Hero.reset_all()
	SaveManager.last_save_unix = 0
	_ok(SaveManager.load_game(), "and loads")
	var after: Dictionary = Hero.to_dict()
	var was: Dictionary = JSON.parse_string(before)
	for key: String in ["level", "stage", "best_stage", "gear_count", "nodes", "auto_skills"]:
		_ok(JSON.stringify(JSON.parse_string(JSON.stringify(after[key]))) == JSON.stringify(was[key]), "%s comes back" % key)
	_ok(Hero.gold >= 1.4e44, "large numbers too (%s)" % Num.format(Hero.gold))
	Hero.from_dict({"level": "x", "gear": [], "nodes": {"nonsense": 3}, "stage": 900, "world": 50})
	_ok(Hero.stage <= 100 and Hero.world == 1 and Hero.nodes.is_empty(), "a damaged save does no harm")


func _check_numbers() -> void:
	print("\n-- numbers --")
	for pair: Array in [[0.0, 10], [999.0, 10], [12345.0, 10], [1e33, 10], [3.2e80, 12], [1e200, 12]]:
		_ok(Num.format(pair[0]).length() <= int(pair[1]), "%s is short" % Num.format(pair[0]))
	_fresh()
	Hero.crowns = 30
	Hero.enter_world(31)
	_ok(is_finite(_battle.stage_hp(100) * 1e6), "world 31 still fits in a number (%s)" % Num.format(_battle.stage_hp(100)))


## Every signal somebody waits for has to be sent by somebody.
func _check_signals() -> void:
	print("\n-- signals --")
	var code := ""
	for folder: String in ["res://autoload", "res://scripts"]:
		code += _all_code(folder)
	var silent: Array[String] = []
	for one: Dictionary in EventBus.get_script().get_script_signal_list():
		var called := String(one["name"])
		if code.contains("EventBus.%s.connect" % called) and not code.contains("EventBus.%s.emit" % called):
			silent.append(called)
	_ok(silent.is_empty(), "no one listens for a signal nobody sends (%s)" % [silent])


func _all_code(folder: String) -> String:
	var code := ""
	for file: String in DirAccess.get_files_at(folder):
		if file.ends_with(".gd"):
			code += FileAccess.get_file_as_string(folder + "/" + file)
	for next: String in DirAccess.get_directories_at(folder):
		code += _all_code(folder + "/" + next)
	return code
