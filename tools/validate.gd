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
	_check_energy()
	_check_rush()
	_check_line()
	_check_unlocks()
	_check_board()
	_check_worlds()
	_check_paths()
	_check_path_skills()
	_check_traits()
	_check_artifacts()
	_check_trials()
	_check_planner()
	_check_ways_saved()
	_check_rebirth()
	_check_many()
	_check_far()
	_check_clan()
	_check_bazaar()
	_check_saving()
	_check_late_income()
	_check_save_file()
	_check_account()
	_check_numbers()
	_check_time()
	_check_figures()
	_check_settings()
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
	_ok(Content.tree.size() > 700, "it is a very large tree (%d)" % Content.tree.size())
	var drawn: Array[String] = []
	for node: Dictionary in Content.tree:
		if not TreeIcons.has(String(node["icon"])):
			drawn.append(String(node["icon"]))
	_ok(drawn.is_empty(), "with a picture for each (%s)" % [drawn])
	for skill: Dictionary in Content.skills:
		_ok(skill.get("known", false) or taught.has(skill["id"]), "%s can be learnt" % skill["name"])
	_ok(not Hero.can_buy_node("blade_1a"), "nothing to spend at level 1")
	Hero.level = 3000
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
	_ok(_battle.needed() == 1 and _battle.monsters[0].boss and not _battle.monsters[1].boss, "every fifth stage is one boss")
	Hero.gear.clear()
	var lost := [0]
	var count := func(_stage: int) -> void: lost[0] += 1
	EventBus.boss_escaped.connect(count)
	_run(50.0)
	EventBus.boss_escaped.disconnect(count)
	_ok(lost[0] == 1 and Hero.stage == 4, "too weak, the boss gets away and he is back at stage 4")
	_ok(not Hero.auto_advance, "and does not run straight back into it")
	# Whoever only ever tries again must get there too, if slowly.
	_fresh(5)
	Hero.buy_offer(0)
	var tries := 0
	while Hero.best_stage == 5 and tries < 40:
		tries += 1
		_battle.set_auto_advance(true)
		_run(36.0)
		while Hero.gold >= Hero.offer_cost():
			Hero.buy_offer(0)
		for slot_id: String in Hero.gear:
			while Hero.level_gear(slot_id):
				pass
	_ok(Hero.best_stage > 5, "trying again and again gets him there in the end (%d times)" % tries)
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
	_ok(_battle.why_not("storm") == "energy" and _battle.why_not("warcry") == "mana", "each wants its own fuel")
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
	print("\n-- the automator --")
	_fresh()
	_run(10.0)
	_ok(Hero.gear.is_empty() and Hero.counter_of("skills") <= 0 and Automator.points() == 0, "nothing by itself before it is learnt")
	Hero.nodes[StatWords.teacher("autopilot")] = 1
	Hero.recompute()
	_ok(Automator.points() == 6, "learning it brings six points")
	_ok(not Automator.add_line("always", "flurry"), "no order he has not got")
	_ok(not Automator.buy("au_hands_1") and Automator.buy("au_hands_0") and Automator.buy("au_hands_1"), "its tree is walked from the middle")
	_ok(Automator.buy("au_road_0") and Automator.points() == 3 and Hero.skill_points() < 1, "with its own points")
	var energy := Hero.energy
	_run(20.0)
	_ok(Hero.counter_of("clicks") <= 0.0 and Hero.energy < energy and Hero.energy >= 19.0, "the first plan taps, and leaves some energy (%d)" % Hero.energy)
	Automator.move_line(0, 1)
	_ok(Automator.add_line("always", "buy_new") and Automator.add_line("every_10", "flurry"), "lines are added")
	_run(5.0)
	_ok(Hero.gear.size() > 0, "while one rests, those beneath it have their turn")
	Hero.gear.clear()
	Hero.gear_count = 0
	Hero.counters.erase("skills")
	Hero.gold = 0.0
	Hero.energy = 0.0
	Automator.move_line(1, -1)
	Automator.move_line(2, -1)
	_ok(Automator.lines().map(func(l: Dictionary) -> String: return l["order"]) == ["buy_new", "flurry", "tap"], "and moved")
	Hero.mana = 100.0
	_run(0.5)
	_ok(Hero.gear.size() == 1, "what stands first goes first")
	_run(9.0)
	_ok(Hero.counter_of("skills") == 1.0, "every 10 seconds is every 10 seconds (%d)" % Hero.counter_of("skills"))
	_run(60.0)
	_ok(absf(Hero.counter_of("skills") - 7.0) <= 1.0, "and goes on (%d)" % Hero.counter_of("skills"))
	Automator.add_line("every_10", "heavy")
	_ok(Automator.lines().size() == 4 and not Automator.add_line("always", "tap"), "four lines to begin with")
	Automator.choose_plan(1)
	_ok(Automator.active == 0, "and one plan")
	Automator.switch(false)
	var skills := Hero.counter_of("skills")
	_run(25.0)
	_ok(Hero.counter_of("skills") == skills and not Automator.minds("flurry"), "switched off, he does nothing")
	Automator.switch(true)
	Automator.drop_line(3)
	_ok(Automator.lines().size() == 3, "a line can go")
	# Everything there is, at least once.
	_check_automator_tree()
	Hero.level = 2000
	for node: Dictionary in Content.tree:
		Hero.nodes[node["id"]] = 1
	Hero.recompute()
	_ok(int(Hero.stat("auto_points")) == 42, "the great tree has 42 points for it (%d)" % int(Hero.stat("auto_points")))
	var odd: Array[String] = []
	for omen: Dictionary in Content.automator["omens"]:
		for order: Dictionary in Content.automator["orders"]:
			Automator.plans = [[{"omen": omen["id"], "order": order["id"]}], [{"omen": "always", "order": "tap"}], []]
			Automator.active = 0
			Hero.energy = Hero.stat("energy_max")
			_run(0.3)
		if omen["id"] in ["foe_fresh", "always"] and not Automator.holds(omen["id"], _battle) and _battle.in_reach() != null:
			odd.append(omen["id"])
	_ok(odd.is_empty(), "every omen with every order")
	_fresh(5)
	_teach_all()
	Hero.gear["weapon"] = {"slot": "weapon", "name": "x", "rank": 0, "look": 0, "level": 0, "damage": 0.001, "cost": 1e30}
	Hero.nodes = {StatWords.teacher("autopilot"): 1}
	Hero.recompute()
	Automator.plans = [[{"omen": "escaped", "order": "push"}, {"omen": "escaped", "order": "plan"}], [{"omen": "boss_late", "order": "plan"}], []]
	Hero.gear_count = 60
	_run(45.0)
	_ok(not Hero.auto_advance and Hero.stage == 4 and Automator.active == 1, "a boss got away: over to the other plan")
	_run(45.0)
	Automator.choose_plan(0)
	_run(1.0)
	_ok(Hero.auto_advance and Hero.stage == 5, "and half a minute later on to it again")
	_run(27.0)
	_ok(Automator.active == 0 and _battle.boss_clock > 0.0, "and there it stands once more")
	Hero.best_stage = 100
	Hero.stage = 100
	Hero.crowns = 1
	Automator.plans[0] = [{"omen": "always", "order": "world"}]
	_run(1.0)
	_ok(Hero.world == 2 and Hero.stage == 1, "on to the next world")


func _teach_all() -> void:
	for node: Dictionary in Content.automator["nodes"]:
		Automator.nodes[node["id"]] = 1
	Automator._count()


func _check_automator_tree() -> void:
	var lonely: Array[String] = []
	var undrawn: Array[String] = []
	for node: Dictionary in Content.automator["nodes"]:
		for next: String in node["links"]:
			if not (Content.tree_node(next)["links"] as Array).has(node["id"]):
				lonely.append(node["id"])
	for one: Dictionary in Content.automator["nodes"] + Content.automator["omens"] + Content.automator["orders"]:
		if TreeCanvas.picture(one) == null:
			undrawn.append(one["id"])
	_ok(lonely.is_empty() and undrawn.is_empty(), "its tree holds together, with a picture for each (%s %s)" % [lonely, undrawn])
	Automator.bought = 100
	var going := true
	while going:
		going = false
		for node: Dictionary in Content.automator["nodes"]:
			going = Automator.buy(node["id"]) or going
	_ok(Automator.nodes.size() == Content.automator["nodes"].size(), "every node of it can be had")
	var lacking: Array[String] = []
	for part: String in ["omen", "order"]:
		for one: Dictionary in Content.automator[part + "s"]:
			if not one.has("path") and not Automator.owns(part, one["id"]):
				lacking.append(one["id"])
	_ok(lacking.is_empty(), "and with it every omen and order (%s)" % [lacking])
	_ok(Automator.most_lines() == 12 and Automator.most_plans() == 3, "twelve lines, three plans")


func _check_energy() -> void:
	print("\n-- energy --")
	_fresh(5)
	Hero.gear["weapon"] = {"slot": "weapon", "name": "x", "rank": 0, "look": 0, "level": 0, "damage": 0.001, "cost": 1.0}
	_run(6.0)
	_ok(_battle.in_reach() != null, "a boss stands before him")
	Hero.energy = 50.0
	_battle.click()
	_ok(is_equal_approx(Hero.energy, 49.0), "a tap takes energy (%s)" % Hero.energy)
	Hero.energy = 0.2
	var hp := _battle.in_reach().hp
	_battle.click()
	_ok(_battle.in_reach().hp == hp and is_equal_approx(Hero.energy, 0.2), "with none left it does nothing")
	var paid := {"energy": 0, "mana": 0}
	for skill: Dictionary in Content.skills:
		for fuel: String in paid:
			paid[fuel] += int(float(skill.get(fuel, 0.0)) > 0.0)
	var blows := 0
	for id: String in ["flurry", "heavy", "storm", "titan"]:
		blows += int(float(Content.skill(id).get("energy", 0.0)) > 0.0)
	_ok(paid["energy"] == 4 and blows == 4, "the four that are blows are paid for with energy")
	_ok(paid["mana"] == 5, "and the other five with mana")
	for node: Dictionary in Content.tree:
		if node["name"] == "Frugal Sins":
			Hero.nodes[node["id"]] = 1
	Hero.recompute()
	_ok(Hero.skill_cost("warcry", "mana") < Hero.skill_number("warcry", "mana"), "Frugal Sins makes skills cheaper")


func _check_rush() -> void:
	print("\n-- the rush --")
	_fresh(2)
	Hero.auto_advance = false
	Hero.gear["weapon"] = {"slot": "weapon", "name": "x", "rank": 0, "look": 0, "level": 0, "damage": 1e6, "cost": 1.0}
	Hero.recompute()
	_run(10.0)
	_ok(_battle.rush == 0.0, "without tapping he goes his own pace")
	var before := Hero.counter_of("kills")
	for _i in 300:
		if _i % 6 == 0:
			_battle.click()
		_battle.step(1.0 / 30.0)
	_ok(_battle.rush > 0.9, "one blow each and tapping, he storms along")
	_ok(Hero.counter_of("kills") - before > 15.0, "(%d monsters in ten seconds)" % (Hero.counter_of("kills") - before))
	_run(3.0)
	_ok(_battle.rush == 0.0, "and calms down when the tapping stops")
	_fresh(4)
	Hero.gear["weapon"] = {"slot": "weapon", "name": "x", "rank": 0, "look": 0, "level": 0, "damage": 1e6, "cost": 1.0}
	Hero.recompute()
	var good := true
	for _i in 900:
		_battle.step(1.0 / 30.0)
		var last := -INF
		var before_it := Hero.stage
		for one: Monster in _battle.monsters:
			good = good and one.at > last and one.stage >= Hero.stage and one.stage >= before_it \
				and one.boss == Hero.is_boss_stage(one.stage)
			last = one.at
			before_it = one.stage
	_ok(good and Hero.best_stage > 5, "those of the next stage stand in line behind this one's (%d)" % Hero.best_stage)


## Nobody may appear out of nothing in front of him: whoever is new stands at the
## far end of the line.
func _check_line() -> void:
	print("\n-- the line --")
	_fresh(3)
	Hero.gear["weapon"] = {"slot": "weapon", "name": "x", "rank": 0, "look": 0, "level": 0, "damage": 1e9, "cost": 1.0}
	Hero.recompute()
	var known := {}
	for one: Monster in _battle.monsters:
		known[one.id] = true
	var nearest := INF
	var boss_nearest := INF
	for i in 2400:
		if i % 4 == 0:
			_battle.click()
		_battle.step(1.0 / 30.0)
		for one: Monster in _battle.monsters:
			if not known.has(one.id):
				known[one.id] = true
				nearest = minf(nearest, one.at - _battle.at)
				if one.boss:
					boss_nearest = minf(boss_nearest, one.at - _battle.at)
	_ok(Hero.best_stage > 11 and nearest > 33.0, "new ones come in sight from afar, past bosses too (%.0f m)" % nearest)
	_ok(boss_nearest > 33.0, "and so does every boss (%.0f m)" % boss_nearest)
	Hero.auto_advance = false
	_battle.start_stage(5)
	_ok(_battle.monsters.size() == 1 and _battle.monsters[0].at - _battle.at > 25.0, "sent to a boss, he has a way to go")
	_battle.set_auto_advance(false)
	_battle.start_stage(3)
	var same := true
	for one: Monster in _battle.monsters:
		same = same and one.stage == 3
	_ok(same, "and while he stays on a stage, all of them are of it")
	var foe := Monster.new()
	foe.max_hp = 38000.0
	foe.hp = 12400.0
	_ok(HudBoss.health_words(foe) == "12.4K / 38.0K", "a boss's health is in numbers (%s)" % HudBoss.health_words(foe))
	foe.hp = 0.2
	_ok(HudBoss.health_words(foe).begins_with("1 /"), "and not 0 while it stands")


func _check_rebirth() -> void:
	print("\n-- ascending --")
	var odd: Array[String] = []
	for one: Dictionary in Content.guardians + Content.elders:
		if not Hero.BASE.has(one["stat"]) or not TreeIcons.has(String(one["icon"])) \
				or not String(one["words"]).contains("%s") or StatWords.spirit(String(one["id"]), 3).is_empty():
			odd.append(String(one["id"]))
	_ok(odd.is_empty() and Content.guardians.size() == 12 and Content.elders.size() == 6,
		"twelve guardians and six elders, each good for something (%s)" % [odd])
	_fresh(60)
	_ok(not Hero.can_ascend() and Hero.ascend() == 0.0, "not before a world is finished")
	Hero.deepest = 250
	Hero.crowns = 2
	Hero.level = 50
	Hero.stardust = 7
	Hero.gold = 1e9
	Hero.nodes["blade_1a"] = 1
	_ok(Hero.embers_for(300) > Hero.embers_for(200) * 2.0, "further on there are far more Embers")
	var won := Hero.ascend()
	_ok(won > 0.0 and Hero.embers == won, "ascending gives Embers (%d)" % won)
	_ok(Hero.world == 1 and Hero.stage == 1 and Hero.crowns == 0 and Hero.gold == 0.0 and Hero.gear.is_empty(),
		"and costs crowns, gold and gear")
	_ok(Hero.level == 50 and Hero.has_node_bought("blade_1a") and Hero.stardust == 7, "but not level, tree or Stardust")
	_ok(not Hero.can_ascend(), "nor can it be done twice in a row")
	var power := Hero.attack_damage()
	_ok(Hero.raise_spirit("bear") and Hero.attack_damage() > power * 1.2, "the bear makes him stronger")
	Hero.embers = 1e5
	var deal := Hero.spirit_many("bear", 0)
	_ok(int(deal["count"]) > 10 and Hero.raise_spirit("bear", int(deal["count"])) and Hero.embers >= 0.0,
		"as many as he can pay for is never more")
	Hero.embers = 1e12
	Hero.raise_spirit("ant", 0)
	_ok(Hero.spirit_level("ant") == 4 and is_inf(Hero.spirit_cost("ant")), "some have an end")
	print("\n-- transcending --")
	_ok(not Hero.can_transcend(), "not before he has gone far")
	Hero.deepest = 450
	Hero.embers_ever = 5000.0
	var due := Hero.suns_due()
	_ok(due > 0 and Hero.transcend() == due and Hero.suns == due, "it gives Suns (%d)" % due)
	_ok(Hero.embers == 0.0 and Hero.guardians.is_empty() and Hero.level == 50, "for Embers and guardians, not for his level")
	_ok(Hero.suns_due() == 0, "and the same Embers never count twice")
	var points := Hero.skill_points()
	Hero.suns = 10
	_ok(Hero.raise_spirit("weaver") and Hero.skill_points() > points, "the weaver gives points for the tree")
	Hero.embers = 33.0
	Hero.raise_spirit("magpie")
	var kept := JSON.stringify(Hero.to_dict())
	Hero.reset_all()
	_ok(Hero.suns == 0 and Hero.elders.is_empty(), "a new game has none of it")
	Hero.from_dict(JSON.parse_string(kept))
	_ok(Hero.suns == 9 and Hero.spirit_level("weaver") == 1 and Hero.spirit_level("magpie") == 1 and Hero.embers == 32.0,
		"a saved one keeps it")
	# Levels used to be cheaper. Whoever has them keeps them, and goes on at the
	# new pace from where he is, instead of waiting for worlds to come.
	Hero.from_dict({"level": 78, "xp": 10.0, "embers": 0.0, "crowns": 1})
	_ok(Hero.level == 78 and Hero.head_start > 10, "an old save keeps its levels (%d of them a head start)" % Hero.head_start)
	var next := Hero.xp_needed()
	Hero.from_dict(JSON.parse_string(JSON.stringify(Hero.to_dict())))
	_ok(Hero.xp_needed() == next and Hero.level == 78, "and is only converted once")
	Hero.reset_all()
	_ok(Hero.head_start == 0, "a new game starts without")
	Hero.from_dict({"crowns": 3, "world": 2, "level": 80})
	_ok(Hero.deepest == 300 and Hero.can_ascend(), "a save from before there was ascending can do it at once")


## A far world is a smaller step than a near one, but always a step, and pays no less.
func _check_far() -> void:
	_fresh(1)
	var from := int(Content.number("far_from", 0.0))
	var hp: Array[float] = []
	var pay: Array[float] = []
	var foe := Monster.new()
	foe.stage = 50
	for w in range(from - 1, from + 4):
		Hero.world = w
		hp.append(_battle.stage_hp(50))
		pay.append(_battle._gold_for(foe))
	_ok(is_equal_approx(hp[1] / hp[0], Content.number("world_hp", 0.0))
		and is_equal_approx(hp[2] / hp[1], Content.number("far_hp", 0.0))
		and hp[4] > hp[3] and hp[3] > hp[2], "far worlds grow by %d, not %d" % [roundi(hp[2] / hp[1]), roundi(hp[1] / hp[0])])
	_ok(absf(pay[2] / pay[1] - pay[1] / pay[0]) < 0.01, "and pay as they always did")
	_fresh(1)


## "Max" far on: tens of thousands of levels with one press, for the right price.
func _check_many() -> void:
	_fresh(1)
	Hero.embers = 5.0e8
	var step_by_step := 0
	var paid := 0.0
	while paid + Hero.spirit_cost("bear", step_by_step) <= Hero.embers:
		paid += Hero.spirit_cost("bear", step_by_step)
		step_by_step += 1
	var deal := Hero.spirit_many("bear", 0)
	_ok(absf(int(deal["count"]) - step_by_step) <= step_by_step * 0.001 + 1.0 and step_by_step > 2000,
		"Max adds up as if paid one by one (%d, %d)" % [deal["count"], step_by_step])
	Hero.embers = 1.0e14
	_ok(Hero.raise_spirit("bear", 0) and Hero.embers >= 0.0
		and Hero.embers < Hero.spirit_cost("bear") * 2.0, "one press of Max spends it all (level %d)" % Hero.spirit_level("bear"))


func _check_clan() -> void:
	print("\n-- clan --")
	_fresh(1)
	Clan.clock = 1.0e9
	Clan.reseed(5)
	_ok(not Clan.found("The Early", 0) and Clan.waiting() == 0, "no clan before the first world is done")
	Hero.crowns = 1
	Hero.counters["most_crowns"] = 1.0
	_ok(Clan.waiting() == 1 and Clan.found("The Tested", 2), "then he can raise a banner")
	_ok(Clan.members.size() == 2 and Clan.contracts.size() == 3 and Clan.marks > 0.0, "two dead, three contracts and some Marks to begin with")
	for one: Dictionary in Clan.data["rooms"]:
		_ok(not one.has("stat") or Hero.BASE.has(one["stat"]), "%s helps something there is" % one["name"])
	for one: Dictionary in Clan.data["gods"]:
		_ok(Content.monsters.has(one["kind"]) and MonsterView.portrait(one["kind"]) != null, "%s has a face" % one["name"])
	for one: Dictionary in Clan.data["contracts"]:
		_ok(String(one["stat"]) in Achievements.known_stats() and not Clan.contract_words({"what": one["stat"], "need": 3.0}).contains("%"),
			"contract '%s' can be counted" % one["stat"])
	# --- people
	Clan.marks = 1.0e6
	Clan.dig()
	_ok(Clan.members.size() == 3 and Clan.dig().is_empty(), "three places, and no fourth without the Barrows")
	var one := Clan.members[0]
	var was := Clan.strength(one)
	Clan.train(one["uid"], 0)
	_ok(one["level"] == Clan.most_training() and Clan.strength(one) > was and not Clan.train(one["uid"]), "trained as far as the clan allows, and stronger for it")
	# --- hunts
	_ok(Clan.send("grave") and not Clan.send("grave"), "a party goes out once")
	_ok(Clan.is_away(Clan.hunts[0]["who"][0]) and Clan.welcome("grave").is_empty(), "it is away, and brings nothing yet")
	Clan.clock += 899.0
	_ok(Clan.welcome("grave").is_empty(), "nor a second too soon")
	Clan.clock += 2.0
	var bones := Clan.bones
	var brought := Clan.welcome("grave")
	_ok(float(brought.get("bones", 0.0)) > 0.0 and is_equal_approx(Clan.bones, bones + float(brought["bones"])) and Clan.hunts.is_empty(), "then it is back with Bones")
	Clan.send("grave")
	Clan.clock -= 5.0e8
	Clan.look()
	Clan.clock += 1000.0
	_ok(not Clan.welcome("grave").is_empty(), "a clock set back does not keep them out for years")
	# --- contracts
	Clan.contracts[0]["opens"] = 0.0
	var asked := Clan.contracts[0]
	_ok(Clan.contract_has(asked) == 0.0 and not Clan.finish_contract(0), "a contract begins at nothing")
	Hero.bump(asked["what"], asked["need"])
	_ok(Clan.finish_contract(0) and Clan.contracts[0]["opens"] > Clan.now() and not Clan.finish_contract(0), "is paid once, and the next takes a while")
	# --- hall
	Clan.level = 20
	Clan.bones = 1.0e30
	var hit := Hero.stat("damage")
	_ok(Clan.build("forge") and is_equal_approx(Hero.stat("damage"), hit * 1.04), "the Forge is damage at once")
	for _i in 30:
		Clan.build("barracks")
	_ok(Clan.places() == 12, "twelve places at most (%d)" % Clan.places())
	while Clan.build("vault"):
		pass
	_ok(Clan.room_level("vault") == 20, "no room outgrows the clan (%d)" % Clan.room_level("vault"))
	# --- god
	Clan.tries = 3
	var hp := Clan.god_hp
	_ok(Clan.wake_god() and not Clan.wake_god() and Clan.tries == 2, "the god wakes once at a time")
	Clan._fight_on(1.0)
	var alone := hp - Clan.god_hp
	_ok(alone > 0.0 and Clan.strike_god() > 0.0 and Clan.god_hp < hp - alone, "the clan hurts it, and so does a tap")
	Clan.god_hp = 1.0
	hit = Hero.stat("damage")
	Clan.strike_god()
	_ok(Clan.god == 2 and Clan.fight == 0.0 and Clan.god_hp == Clan.god_full() and Hero.stat("damage") > hit, "it falls, the next is there, and he is stronger")
	Clan.tries = 0
	Clan.next_try = Clan.now() + 10.0
	Clan.clock += 9.0
	Clan.look()
	_ok(Clan.tries == 0 and not Clan.wake_god(), "without a try left it sleeps on")
	Clan.clock += 1.0 + Clan.number("god_wait") * 5.0
	Clan.look()
	_ok(Clan.tries == 3, "tries come back by themselves, three at most")
	# --- war
	_ok(Clan.declare_war() and not Clan.declare_war() and Clan.posts.size() == Clan.members.size(), "war, one at a time, and everyone has a post")
	Clan.war["fronts"] = [1.0, 1.0, 1.0e9]
	Clan.post_all()
	_ok(Clan.fronts_won() == 2, "they are posted where it can be won")
	Hero.bump("bosses", 10.0)
	_ok(is_equal_approx(Clan.war_spirit(), 1.1), "bosses he kills help them")
	# --- saving, half way through everything
	Clan.send("smoke")
	var kept := JSON.stringify(Clan.to_dict())
	Clan.reset_all()
	_ok(not Clan.founded and Clan.members.is_empty() and Clan.to_dict().is_empty(), "a new game has no clan")
	Clan.from_dict(JSON.parse_string(kept))
	var again := JSON.stringify(Clan.to_dict())
	_ok(JSON.parse_string(again) == JSON.parse_string(kept), "all of it is saved")
	Clan.clock += Clan.number("war_seconds") + 1.0
	Clan.look()
	_ok(Clan.war.is_empty() and Clan.league == 2 and Hero.counter_of("clan_wars") == 1.0, "the war is won while nobody looks")
	Clan.declare_war()
	Clan.war["fronts"] = [1.0e9, 1.0e9, 1.0e9]
	Clan.clock += Clan.number("war_seconds") + 1.0
	Clan.look()
	_ok(Clan.league == 1 and Clan.war.is_empty(), "and one can be lost")
	Hero.crowns = 4
	Hero.deepest = 400
	Hero.ascend()
	Hero.deepest = 400
	Hero.embers_ever = 1.0e6
	Hero.transcend()
	_ok(Hero.counter_of("transcensions") == 1.0 and Clan.founded and Clan.members.size() == 3, "ascending and transcending leave the clan alone")
	Clan.from_dict({"title": "x", "members": 3, "hunts": [4, {"id": "no"}], "rooms": [], "war": 1, "god": -4, "level": 900, "posts": "?"})
	_ok(Clan.level == 100 and Clan.god == 1 and Clan.contracts.size() == 3, "a broken save does not break it")
	Clan.clock = -1.0
	_fresh(1)
	_ok(not Clan.founded, "starting over is starting over")


func _check_unlocks() -> void:
	print("\n-- what is not shown yet --")
	_fresh(1)
	Hero.counters.clear()
	Hero.stardust = 0
	Hero.level = 1
	Hero.nodes.clear()
	Unlocks.look_over()
	for id: String in ["tree", "skills", "worlds", "clan", "mana", "board", "ascension", "transcension", "bazaar"]:
		_ok(not Unlocks.has(id), "a new hero has no %s" % id)
	_ok(Unlocks.has("gear") and Unlocks.check().is_empty(), "but gear, and nothing is said")
	Hero.level = 2
	_ok(Unlocks.check() == ["tree"] and Unlocks.check().is_empty(), "a level opens the tree, and it is said once")
	Hero.level = 1
	_ok(Unlocks.has("tree"), "what is open stays open")
	Hero.stardust = 5
	_ok(Unlocks.check().has("bazaar"), "Stardust opens the Bazaar")
	Hero.crowns = 1
	var fresh := Unlocks.check()
	_ok(fresh.has("worlds") and fresh.has("clan") and not fresh.has("transcension"), "a world done opens three things: %s" % [fresh])
	Hero.counters.erase("open_worlds")
	Hero.counters.erase(Unlocks.LOOKED)
	_ok(Unlocks.check().is_empty() and Unlocks.has("worlds"), "a save from before hears nothing of what it had")
	for one: Dictionary in Unlocks.ALL:
		_ok(TreeIcons.of(one["icon"]) != null, "%s has a picture" % one["name"])


func _check_board() -> void:
	print("\n-- the leaderboard --")
	for good: String in ["Bob", "Old Bones", "Ștefan_7", "a.b-c"]:
		_ok(Board.look_over(good).is_empty(), "'%s' is a name" % good)
	for bad: String in ["", "ab", "  a  ", "12345678901234567", "<b>x</b>", "Bob\nBob"]:
		_ok(not Board.look_over(bad).is_empty(), "'%s' is none" % bad.c_escape())
	_ok(Board.where(1) == "World 1, stage 1" and Board.where(100) == "World 1, stage 100"
		and Board.where(4160) == "World 42, stage 60", "a depth in words")
	_fresh(1)
	Hero.counters.clear()
	Hero.play_time = 60.0
	Hero.deepest = 150
	_ok(Board._score()["depth"] == 150, "his furthest is his score")
	Hero.ascend()
	_ok(Hero.deepest < 150 and Board._score()["depth"] == 150, "and ascending takes nothing from it")
	Hero.play_time = 36.0e6
	_ok(Board._score()["depth"] == 1, "ten thousand hours since the first day there was: not on the list")
	Hero.play_time = 60.0
	Hero.counters["made"] = 1.0
	_ok(Board._score()["depth"] == 1, "nor one out of the workshop")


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


## Five ways through the game, and none of them the clever one.
func _check_paths() -> void:
	print("\n-- the five paths --")
	_ok(Content.paths.size() == 5, "there are five")
	var first: Dictionary = Content.paths[0]
	for one: Dictionary in Content.paths:
		var id := String(one["id"])
		var plan := func(n: Dictionary) -> Array: return [n["id"].substr(8), n["big"], n["links"].map(func(o: String) -> String: return o.substr(8))]
		var shape: Array = one["nodes"].map(plan)
		_ok(one["nodes"].size() == 26 and one["skills"].size() == 4
			and shape == first["nodes"].map(plan),
			"%s has a gate and 25 steps in the same places, and four skills" % one["name"])
		_ok(ResourceLoader.exists("res://assets/models/paths/%s.glb" % id) and PathIcons.portrait(id) != null
			and PathMoves.STYLES.has(id) and HeroBody.FORMS.has(id), "%s has a body, a portrait and ways of his own" % one["name"])
		for skill: Dictionary in one["skills"]:
			_ok(PathIcons.has(skill["id"]) and SoundBank.SOUNDS.has("skill_" + skill["id"])
				and ResourceLoader.exists("res://assets/audio/sfx/skill_%s.ogg" % skill["id"]), "%s has a picture and a sound" % skill["name"])
	_fresh(3)
	Hero.level = 9
	_ok(not Hero.path_is_open() and not Hero.can_buy_node("pa_reap_gate") and Hero.path_points_ever() == 0, "no path before level 10")
	Hero.level = 10
	var before := Hero.skill_points()
	_ok(before == 9 and Hero.path_points() == 2 and Hero.can_buy_node("pa_reap_gate") and not Hero.can_buy_node("pa_reap_10"), "at level 10 the gates open, and bring two points")
	_ok(not Hero.choose_path("reaper") and not Hero.choose_path("butcher"), "nobody walks where he has not learnt the gate")
	_ok(Hero.buy_node("pa_reap_gate") and Hero.path == "reaper" and Hero.skill_points() == before and Hero.path_points() == 1, "the gate turns him into the reaper, for one of them")
	_ok(Hero.buy_node("pa_reap_10") and Hero.known_arts() == ["reap"] and not Hero.buy_node("pa_reap_10"), "behind it lies his first skill")
	_ok(not Hero.can_buy_node("pa_reap_20") and not Hero.can_buy_node("pa_vamp_10"), "the second is further on, and others' behind their gates")
	_ok(Hero.path_points() == 0 and Hero.skill_points() == before, "which leaves the others alone")
	var harder := Hero.stat("crit_chance")
	_ok(Hero.buy_node("pa_vamp_gate") and Hero.path == "reaper" and Hero.stat("crit_chance") == harder, "another gate alone does not turn him")
	_ok(Hero.skill_points() == before - 1, "and past their own points the paths take any")
	_ok(Hero.choose_path("vampire") and Hero.known_arts().is_empty() and Hero.stat("crit_chance") < harder, "but now he can go over, and leaves the reaper's gifts")
	_ok(Hero.choose_path("reaper") and Hero.known_arts() == ["reap"], "and back, and has them again")
	Hero.level = 82
	_ok(Hero.path_points_ever() == 26, "by level 82 they have brought enough for a whole path")
	Hero.level = 400
	for id: String in ["frankenstein", "vampire", "werewolf", "necromancer", "reaper"]:
		_walk_all(id)
		_ok(Hero.path == id and Hero.path_steps(id) == 25 and Hero.known_arts().size() == 4, "every step of %s can be learnt" % id)
	Hero.choose_path("vampire")
	_ok(Hero.path_steps("reaper") == 25 and Hero.path_steps("vampire") == 25, "and what he learnt on each stays learnt")
	Hero.active["feast"] = 5.0
	Hero.choose_path("werewolf")
	_ok(not Hero.active.has("feast") and _battle.why_not("feast") != "", "but it is of no use on another path")
	Hero.choose_path("")
	_ok(Hero.known_arts().is_empty() and Hero.path_sums().is_empty(), "and off them all he is who he was")
	Hero.choose_path("werewolf")
	Hero.forget_tree()
	_ok(Hero.path.is_empty() and Hero.nodes.is_empty() and Hero.skill_points() == 399 and Hero.path_points() == 26, "forgetting the tree takes him off his path, and gives every point back")
	# What a step does has to fit on the strip, on the narrowest phone, with the button beside it.
	var cut: Array[String] = []
	for data: Dictionary in Content.paths:
		for node: Dictionary in data["nodes"]:
			var needs := PageArt.tall(TreePage.step_words(node), 268.0, 12)
			if needs > TreePage.MOST - 36.0 - 18.0 + 1.0:
				cut.append("%s %d px" % [node["name"], needs])
			if TreeCanvas.picture(node) == null:
				cut.append("%s has no picture" % node["name"])
	_ok(cut.is_empty(), "every step's words fit the strip %s" % [cut])
	# Nothing of a branch may lie on something else, or a finger takes the wrong one.
	var near: Array[String] = []
	for data: Dictionary in Content.whole_tree:
		if not data.has("path"):
			continue
		for other: Dictionary in Content.whole_tree:
			var far := Vector2(data["x"] - other["x"], data["y"] - other["y"]).length()
			if other != data and far < (2.4 if data.has("gate") and other.has("gate") else 1.5 if data.has("gate") else 1.3):
				near.append("%s %s" % [data["id"], other["id"]])
	_ok(near.is_empty(), "and every one has room about it %s" % [near.slice(0, 4)])


## Him on a path, with all of its steps, learnt one after the other.
func _walk_all(id: String) -> void:
	for _round in 26:
		for node: Dictionary in Content.path(id)["nodes"]:
			Hero.buy_node(node["id"])
	Hero.choose_path(id)


## Each does what it says: more damage in the time it lasts than without it, or
## what it is for.
func _check_path_skills() -> void:
	print("\n-- the skills of the paths --")
	for one: Dictionary in Content.paths:
		for skill: Dictionary in one["skills"]:
			var id := String(skill["id"])
			var without := _done_with(one["id"], "")
			var with := _done_with(one["id"], id)
			_ok(with[1] and with[0] > without[0] * 1.02, "%s: %s of %s" % [skill["name"], Num.format(with[0]), Num.format(without[0])])
	_fresh(5)
	Hero.level = 82
	_walk_all("werewolf")
	_battle.arts._anger(1e6)
	_ok(Hero.active.has("beast"), "a full rage turns him")
	_run(60.0)
	Hero.active.erase("beast")
	_battle.arts.use("moon")
	_ok(Hero.active.has("beast"), "and so does the moon")
	_fresh(5)
	Hero.level = 82
	_walk_all("necromancer")
	Hero.gear["weapon"] = {"slot": "weapon", "name": "x", "rank": 0, "look": 0, "level": 0, "damage": 1e5, "cost": 1.0}
	Hero.recompute()
	_run(15.0)
	_ok(_battle.arts.raised.size() > 0, "the slain get up for him")
	Hero.choose_path("")
	_battle.step(0.1)
	_ok(_battle.arts.raised.is_empty(), "and lie down when he leaves the path")


## Damage in twenty seconds on monsters that do not die.
func _done_with(path: String, id: String) -> Array:
	_fresh(5)
	_battle.reseed(11)
	seed(11)
	Hero.level = 82
	_walk_all(path)
	var done := [0.0]
	var count := func(_m: Monster, amount: float, _k: String, _c: bool) -> void: done[0] += amount
	for foe: Monster in _battle.monsters:
		foe.max_hp = 1e12
		foe.hp = 1e12
	_run(4.0)
	if path == "necromancer":
		for k in 3:
			_battle.arts._raise("slime", 9)
	EventBus.monster_hit.connect(count)
	Hero.energy = Hero.stat("energy_max")
	Hero.mana = Hero.stat("mana_max")
	var used := id.is_empty() or _battle.use_skill(id)
	for _i in 600:
		Hero.energy = Hero.stat("energy_max")
		_battle.step(1.0 / 30.0)
	EventBus.monster_hit.disconnect(count)
	return [done[0], used]


func _check_traits() -> void:
	print("\n-- what the worlds are like --")
	_fresh()
	_ok(Hero.world_traits(1).is_empty(), "the first world is as it always was")
	var names := {}
	for w in range(2, 14):
		var found := Hero.world_traits(w)
		names[found[0]["id"]] = true
		if found.size() != 1:
			names.clear()
	_ok(names.size() == Content.traits["traits"].size(), "each of the next twelve is different")
	var good := true
	for w in range(14, 200):
		var found := Hero.world_traits(w)
		good = good and found.size() == 2 and found[0]["id"] != found[1]["id"]
	_ok(good, "and from the fourteenth on it is two different things at once")
	for one: Dictionary in Content.traits["traits"]:
		_ok(TreeIcons.has(one["icon"]) and not one["effects"].is_empty(), "%s has a picture and does something" % one["name"])
	Hero.crowns = 5
	Hero.world = 3
	Hero.recompute()
	var rich := Hero.stat("gold")
	Hero.world = 1
	Hero.recompute()
	_ok(rich > Hero.stat("gold") * 1.4, "there is gold in the ground of the third")


func _check_artifacts() -> void:
	print("\n-- artifacts --")
	_fresh()
	_ok(not Hero.raise_artifact("candle"), "nothing without shards")
	Hero.gain_shards(100000)
	var before := Hero.attack_damage()
	var cost := Hero.artifact_cost("candle")
	_ok(Hero.raise_artifact("candle") and Hero.shards == 100000 - int(cost), "one is made for %d" % cost)
	_ok(Hero.worn == ["candle"] and Hero.attack_damage() > before * 1.05, "and worn at once")
	_ok(Hero.artifact_cost("skull") > cost, "the next is dearer")
	_ok(not Hero.raise_artifact("nonsense"), "there is no artifact called nonsense")
	for one: Dictionary in Content.artifacts:
		if one["id"] != "candle":
			Hero.raise_artifact(one["id"])
		_ok(PathIcons.has("art_" + one["id"]) and not one["effects"].is_empty(), "%s has a picture and does something" % one["name"])
	_ok(Hero.artifacts.size() == Content.artifacts.size() and Hero.worn.size() == 3, "he wears three of them")
	Hero.wear_artifact("sand")
	_ok(Hero.worn.size() == 3 and Hero.worn.has("sand") and not Hero.worn.has("candle"), "a fourth takes the place of the first")
	Hero.wear_artifact("sand")
	_ok(not Hero.worn.has("sand"), "and comes off again")
	for one: Dictionary in Content.artifacts:
		if int(one["most"]) > 0:
			for _i in 60:
				Hero.raise_artifact(one["id"])
			_ok(Hero.artifacts[one["id"]] == int(one["most"]) and Hero.artifact_cost(one["id"]) == INF, "%s stops at %d" % [one["name"], one["most"]])
	Hero.crowns = 3
	Hero.deepest = 350
	var kept := JSON.stringify([Hero.artifacts, Hero.shards, Hero.worn])
	Hero.enter_world(2)
	_ok(JSON.stringify([Hero.artifacts, Hero.shards, Hero.worn]) == kept, "another world takes none of it")
	Hero.ascend()
	_ok(JSON.stringify([Hero.artifacts, Hero.shards, Hero.worn]) == kept, "nor does ascending")
	# A boss leaves them once for every place.
	_fresh(5)
	Hero.gear["weapon"] = {"slot": "weapon", "name": "x", "rank": 0, "look": 0, "level": 0, "damage": 1e30, "cost": 1.0}
	Hero.recompute()
	_run(8.0)
	var got := Hero.shards
	_battle.start_stage(5)
	_run(8.0)
	_ok(got > 0 and Hero.best_stage > 5, "the first boss leaves shards (%d)" % got)
	Hero.auto_advance = false
	_battle.start_stage(5)
	var now := Hero.shards
	_run(8.0)
	_ok(Hero.shards == now, "but not a second time")


func _check_trials() -> void:
	print("\n-- challenges --")
	_fresh(12)
	Hero.level = 60
	Hero.recompute()
	_ok(not Trial.is_open(), "none to begin with")
	Hero.best_stage = 30
	_battle.start_stage(12)
	_ok(Trial.is_open(), "past stage 25 there are")
	for one: Dictionary in Content.trials:
		_battle.start_trial(one["id"])
		_ok(_battle.trial != null and _battle.trial.id == one["id"], "%s begins" % one["name"])
		if _battle.trial.no == "skills":
			Hero.nodes[StatWords.teacher("flurry")] = 1
			Hero.recompute()
			_ok(_battle.why_not("flurry") != "", "  and has no skills in it")
		if _battle.trial.no == "taps":
			_battle.click()
			_ok(_battle.monsters.is_empty() or _battle.monsters[0].hp == _battle.monsters[0].max_hp, "  and no taps")
		var gold := Hero.gold
		_run(float(one["seconds"]) + Trial.READY + 1.0)
		_ok(_battle.trial.over and Hero.gold == gold, "  and ends, and pays no gold")
	_battle.leave_trial()
	_ok(_battle.trial == null and Hero.stage == 12 and not _battle.monsters.is_empty(), "he is back where he was")
	# Won: by hand, all three at once.
	Hero.medals.clear()
	Hero.shards = 0
	var dust := Hero.stardust
	_battle.start_trial("heads")
	_run(Trial.READY + 0.2)
	for _i in _battle.trial.takes(3):
		_battle.trial.fell()
	_ok(_battle.trial.over and _battle.trial.medal == 3 and Hero.medals["heads"] == 3, "sixty of them are gold")
	_ok(Hero.shards == 10 and Hero.stardust >= dust + 5, "which pays all three")
	_ok(Trial.rank_of("heads") == 1 and Trial.has_at("heads") == 0, "and opens the next rank")
	var easy := _battle.trial._strength
	_battle.start_trial("heads")
	_battle.step(0.1)
	_ok(_battle.monsters[0].max_hp > easy * 3.0 * 1.15, "which is tougher")
	_battle.start_stage(7)
	_ok(_battle.trial == null and Hero.stage == 7, "going anywhere ends it")
	for id: String in ["", "frankenstein", "vampire", "werewolf", "necromancer", "reaper"]:
		var rules: Dictionary = Content.trial_rules["paths"].get(id, {})
		_ok(rules.has("tough") and rules.has("pace"), "'%s' is weighed" % id)
	Hero.energy = 33.0
	Hero.cooldowns = {"flurry": 4.0}
	_battle.start_trial("plain")
	_run(3.0)
	_battle.leave_trial()
	_ok(is_equal_approx(Hero.energy, 33.0) and Hero.cooldowns == {"flurry": 4.0}, "his fuel and his waiting times are as they were")
	Hero.medals.clear()


func _check_planner() -> void:
	print("\n-- plans for the tree --")
	_fresh()
	Hero.nodes.clear()
	for which: String in Planner.WANTS:
		var plan := Planner.ready_made(which)
		var have := {}
		var good := plan.size() > 20
		for id: String in plan:
			good = good and not have.has(id) and Planner._touches(id, have)
			have[id] = 1
		_ok(good, "'%s': %d stars, each next to one before" % [Planner.WANTS[which]["name"], plan.size()])
		_ok(Planner.from_text(Planner.as_text(plan)) == plan, "  the same after a trip as text (%d letters)" % Planner.as_text(plan).length())
	Hero.tree_plans = [Planner.ready_made("damage"), [], []]
	Hero.tree_plan = 0
	Hero.plan_on = true
	Hero.level = 21
	Hero.recompute()
	var points := Hero.skill_points()
	_ok(points > 10 and Planner.follow() and Hero.skill_points() == 0, "his points go into it (%d)" % points)
	_ok(Hero.nodes.keys() == Hero.tree_plans[0].slice(0, points), "in its order")
	_ok(not Planner.follow(), "and with none left nothing happens")
	Hero.plan_on = false
	Hero.level = 25
	_ok(not Planner.follow() and Hero.skill_points() > 0, "turned off, he keeps them")
	Hero.plan_on = true
	Hero.nodes.clear()
	Hero.recompute()
	_ok(Planner.follow() and Hero.skill_points() == 0, "after forgetting it begins again")
	Hero.nodes.clear()
	Hero.tree_plan = 1
	var far := "blade_legend"
	var added := Planner.toggle(far)
	_ok(added > 1 and Planner.current().back() == far, "a far star brings the way to it (%d)" % added)
	Planner.toggle(Planner.current()[0])
	_ok(Planner.current().is_empty(), "and without the first of them the rest go too")
	var one := Planner.as_text(Planner.ready_made("wealth"))
	for bad: String in ["", "hello", "STARS1:", "STARS1::", "STARS1:abc:9", "STARS1:!!!!:8", "STARS1:AAAA:-4", "STARS1:AAAA:99999999",
			one.left(one.length() - 9), one.replace("a", "b"), "STARS1:" + "A".repeat(30000) + ":8", "STARS1:////:4", "\n\n\t"]:
		var found := Planner.from_text(bad)
		var sane := true
		for id: String in found:
			sane = sane and not Content.tree_node(id).is_empty()
		_ok(sane and found.size() <= Content.tree.size(), "nonsense does no harm: %s" % bad.left(24).c_escape())
	_ok(Planner.from_text("Try this one!\n" + one + "\nBye") == Planner.from_text(one), "a plan is found in the middle of a message")
	# With a path in it: its own points go along it at once, the rest wait their turn.
	_fresh()
	Hero.nodes.clear()
	Hero.level = 16
	Hero.tree_plan = 0
	Hero.tree_plans = [Planner.ready_made("damage").slice(0, 40) + ["pa_were_gate", "pa_were_10", "pa_were_11", "pa_were_13", "pa_were_01"], [], []]
	Hero.recompute()
	_ok(Hero.path_points() == 4 and Planner.follow() and Hero.path == "werewolf" and Hero.path_steps("werewolf") == 3
		and Hero.skill_points() == 0 and Hero.path_points() == 0, "a plan can lead along a path")
	Hero.choose_path("")
	Hero.nodes.clear()
	Hero.tree_plans = [[], [], []]
	Hero.tree_plan = 0


func _check_ways_saved() -> void:
	print("\n-- and all of that in a save --")
	_fresh(20)
	Hero.level = 50
	Hero.buy_node("pa_necr_gate")
	Hero.buy_node("pa_necr_10")
	Hero.buy_node("pa_vamp_gate")
	Hero.choose_path("vampire")
	Hero.path_gift = 3
	Hero.gain_shards(40)
	Hero.raise_artifact("bell")
	Hero.medals = {"heads": 4}
	Hero.tree_plans[1] = Planner.ready_made("tapping").slice(0, 30)
	Hero.tree_plan = 1
	Hero.path_face = false
	var was: Variant = JSON.parse_string(JSON.stringify(Hero.to_dict()))
	Hero.reset_all()
	_ok(Hero.path.is_empty() and Hero.artifacts.is_empty() and Hero.medals.is_empty(), "a new game has none of it")
	Hero.from_dict(was)
	var back: Variant = JSON.parse_string(JSON.stringify(Hero.to_dict()))
	for key: String in ["path", "nodes", "path_gift", "path_face", "shards", "artifacts", "worn", "medals", "tree_plans", "tree_plan", "plan_on"]:
		_ok(JSON.stringify(back[key]) == JSON.stringify(was[key]), "%s comes back" % key)
	Hero.from_dict({"level": 40})
	_ok(Hero.path.is_empty() and Hero.shards == 0 and Hero.tree_plans == [[], [], []], "a save from 1.7.0 has none, and loads")
	# 1.8.0 had a page for the paths, and a purse for each.
	var points := 0
	Hero.from_dict({"level": 40, "nodes": {"blade_1a": 1}})
	points = Hero.skill_points()
	Hero.from_dict({"level": 40, "nodes": {"blade_1a": 1}, "path": "reaper", "path_nodes": {"reaper": {"pa_reap_01": 1, "pa_reap_10": 1}}})
	_ok(Hero.path == "reaper" and Hero.path_steps("reaper") == 2 and Hero.known_arts() == ["reap"] and Hero.skill_points() == points and Hero.path_points() == 12 - 3,
		"what he learnt on the page of 1.8.0 is on the tree")
	var all := {}
	for data: Dictionary in Content.paths:
		all[data["id"]] = {}
		for node: Dictionary in data["nodes"].slice(1, 12):
			all[data["id"]][node["id"]] = 1
	Hero.from_dict({"level": 40, "nodes": {"blade_1a": 1}, "path": "vampire", "path_nodes": all})
	_ok(Hero.path == "vampire" and Hero.path_steps("reaper") == 11 and Hero.skill_points() == points and Hero.path_points() == 0, "on all five too, and he owes nothing for it (%d)" % Hero.skill_points())
	was = JSON.parse_string(JSON.stringify(Hero.to_dict()))
	Hero.from_dict(was)
	_ok(Hero.path_steps("necromancer") == 11 and Hero.skill_points() == points, "nor after the next save")
	Hero.from_dict({"level": 40, "path": "butcher", "path_nodes": {"reaper": {"pa_vamp_01": 1, "x": 2}, "y": [], "vampire": 3},
		"artifacts": {"nonsense": 4, "candle": -3, "bell": 2}, "worn": ["bell", "bell", 7, "candle"], "medals": {"nonsense": 50, "heads": -4},
		"tree_plans": [["x", 4, "blade_1a"], "no"], "tree_plan": 77, "shards": -5})
	_ok(Hero.path.is_empty() and Hero.nodes.is_empty() and Hero.artifacts == {"bell": 2} and Hero.worn == ["bell"]
		and Hero.medal_count() == 0 and Hero.tree_plans == [["blade_1a"], [], []] and Hero.tree_plan == 2 and Hero.shards == 0,
		"a damaged one does no harm")
	Hero.reset_all()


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
	Hero.nodes[StatWords.teacher("autopilot")] = 1
	Hero.recompute()
	Automator.buy("au_hands_0")
	Automator.add_line("every_10", "flurry")
	_run(5.0)
	var before := JSON.stringify(Hero.to_dict())
	_ok(SaveManager.save_game(), "the game saves")
	Hero.reset_all()
	SaveManager.last_save_unix = 0
	_ok(SaveManager.load_game(), "and loads")
	var after: Dictionary = Hero.to_dict()
	var was: Dictionary = JSON.parse_string(before)
	for key: String in ["level", "stage", "best_stage", "gear_count", "nodes", "automator"]:
		_ok(JSON.stringify(JSON.parse_string(JSON.stringify(after[key]))) == JSON.stringify(was[key]), "%s comes back" % key)
	_ok(Hero.gold >= 1.4e44, "large numbers too (%s)" % Num.format(Hero.gold))
	# From the days of the Autopilot.
	var old := {"level": 60, "nodes": {StatWords.teacher("autopilot"): 1}, "auto_gear": true,
		"auto_skills": {"flurry": true, "heavy": true, "storm": true, "titan": false, "breath": true, "warcry": true, "autopilot": true}}
	Hero.from_dict(old)
	_ok(Automator.lines().map(func(l: Dictionary) -> String: return l["omen"] + ":" + l["order"]) == [
		"always:buy_new", "always:level_cheap", "always:flurry", "always:heavy", "energy_50:storm", "always:warcry", "energy_30:breath"],
		"what the Autopilot did becomes a plan")
	_ok(Automator.points() == 6 and Automator.most_lines() == 7, "and costs him nothing")
	var kept: Variant = JSON.parse_string(JSON.stringify(Hero.to_dict()))
	Hero.from_dict(kept)
	_ok(Automator.points() == 6 and Automator.lines().size() == 7, "nor when it is saved")
	old["auto_skills"] = {}
	old["auto_gear"] = false
	Hero.from_dict(old)
	_ok(Automator.points() == 6 and Automator.gifts.is_empty() and Automator.lines().size() == 1, "one that was off starts afresh")
	Hero.from_dict({"nodes": {"au_hands_0": 1}, "automator": {"plans": [3, [{"omen": "x"}], "y"], "nodes": {"blade_1a": 1, "au_z": 2}, "active": 9, "bought": -4}})
	_ok(Hero.nodes.is_empty() and Automator.nodes.is_empty() and Automator.lines().is_empty() and Automator.active == 0, "a damaged plan does no harm")
	Hero.from_dict({"level": "x", "gear": [], "nodes": {"nonsense": 3}, "stage": 900, "world": 50})
	_ok(Hero.stage <= 100 and Hero.world == 1 and Hero.nodes.is_empty(), "a damaged save does no harm")


## The power goes right after two saves in a row: both files are there, and empty.
func _check_power_cut() -> void:
	SaveManager.wipe()
	Hero.level = 40
	SaveManager.save_game()
	Hero.level = 41
	SaveManager.save_game()
	SaveManager.save_game()
	for path: String in [SaveManager.save_path(), SaveManager.backup_path()]:
		FileAccess.open(path, FileAccess.WRITE).close()
	Hero.reset_all()
	_ok(SaveManager.load_game() and Hero.level == 40 and SaveManager.slot_summary(SaveManager.slot)["level"] == 40, "he survives a power cut, from an older copy")
	SaveManager.save_game()
	_ok(FileAccess.file_exists(SaveManager.older_path(0)) != FileAccess.file_exists(SaveManager.older_path(1)), "which is not written over while it is the only old one")
	SaveManager.erase_slot(SaveManager.slot)
	_ok(not SaveManager.has_save() and DirAccess.get_files_at(SaveManager.folder()).size() == 0, "erased is erased, all copies of it")


## Which of two saves is right, for every way they can differ.
## What a monster is worth in world 36 does not fit the small kind of number.
func _check_late_income() -> void:
	_fresh()
	Hero.gain_gold(1.0, "kill")
	for _i in 30:
		Hero.play_time += 1.0
		Hero.gain_gold(2.0e60, "kill")
		Hero._note(0.0, 3.0e60)
	var rate := Hero.income()
	_ok(is_finite(rate[1]) and rate[0] > 1.0e60 and rate[1] > 2.0e60, "income late in the game is a number")
	SaveManager.save_game()
	SaveManager.load_game()
	_ok(absf(Hero.income()[0] / rate[0] - 1.0) < 0.01, "and is kept")
	var broken := Hero.to_dict()
	broken["income"] = [INF, INF]
	Hero.from_dict(broken)
	_ok(Hero.income()[0] == 0.0 and Hero.income()[1] == 0.0, "an infinite one from an older save is dropped")
	SaveManager.wipe()


func _check_save_file() -> void:
	for index in SaveManager.SLOT_COUNT:
		SaveManager.erase_slot(index)
	Hero.level = 41
	Hero.gold = 1.5e44
	Hero.play_time = 5000.0
	SaveManager.save_game()
	var text := SaveManager.save_text(SaveManager.slot)
	var file := SaveFile.lock(text)
	_ok(SaveFile.unlock(file).get("save") == text, "a locked save opens again, the very same")
	_ok(file != SaveFile.lock(text), "and is locked another way every time")
	_ok(not file.contains("hero") and not file.contains("level"), "nobody can read it")
	_ok(SaveFile.unlock("\ufeff" + file.replace("\n", "\r\n") + "\r\n\r\nsent from his grave").get("save") == text, "it comes through a mail")
	_ok(SaveFile.unlock(file.replace("\n", " ")).get("save") == text, "and through a chat that drops the lines")
	var bad := 0
	var from := file.find(SaveFile.EDGE) + 6
	for at in range(from, file.length() - 8, 37):
		var other := "A" if file[at] != "A" else "B"
		if file[at] != "\n" and SaveFile.unlock(file.substr(0, at) + other + file.substr(at + 1)).has("save"):
			bad += 1
	_ok(bad == 0, "one letter changed, anywhere, and it stays shut")
	for wrong: String in ["", "hello", file.substr(0, file.length() / 2), SaveFile.TITLE + SaveFile.EDGE + "AAAA" + SaveFile.EDGE, SaveFile.TITLE + SaveFile.EDGE + "%%%%" + SaveFile.EDGE]:
		_ok(SaveFile.unlock(wrong).has("wrong"), "what is no save is refused: %s" % wrong.left(24).c_escape())
	var was := SaveManager.slot
	var to := SaveManager.take_in(text)
	_ok(to >= 0 and to != was and SaveManager.slot == was and SaveManager.slot_summary(to)["level"] == 41, "it goes into an empty one")
	for _i in SaveManager.SLOT_COUNT:
		to = SaveManager.take_in(text)
	_ok(to == -1 and SaveManager.empty_slot() == -1, "and into none if all are taken")
	SaveManager.erase_slot(was)
	_ok(Hero.level == 1 and SaveManager.take_in("{}") == -1 and SaveManager.take_in(text) == was and Hero.level == 41 and Hero.gold == 1.5e44,
		"into the one he is on, he has it at once")
	for index in SaveManager.SLOT_COUNT:
		SaveManager.erase_slot(index)


func _check_account() -> void:
	var nobody := {"exists": false, "play": 0.0, "level": 1}
	var here := func(play: float, level: int = 5) -> Dictionary: return {"exists": true, "play": play, "level": level}
	var note := func(rev: String, play: float, erased: bool = false) -> Dictionary: return {"rev": rev, "play": play, "erased": erased}
	var there := func(rev: String, play: float, erased: bool = false, build: int = Account.BUILD) -> Dictionary:
		return {"rev": rev, "play": play, "level": 6, "erased": erased, "build": build}
	for one: Array in [
		[nobody, {}, {}, "nothing", "nothing anywhere"],
		[here.call(50.0), {}, {}, "send", "a first save"],
		[nobody, {}, there.call("a", 50.0), "fetch", "a new device"],
		[here.call(50.0), note.call("a", 50.0), there.call("a", 50.0), "nothing", "the same on both"],
		[here.call(53.0), note.call("a", 50.0), there.call("a", 50.0), "nothing", "a few seconds more"],
		[here.call(90.0), note.call("a", 50.0), there.call("a", 50.0), "send", "played on here"],
		[here.call(50.0), note.call("a", 50.0), there.call("b", 80.0), "fetch", "played on elsewhere"],
		[here.call(90.0), note.call("a", 50.0), there.call("b", 80.0), "ask", "played on both"],
		[here.call(90.0), {}, there.call("b", 80.0), "ask", "two that never met"],
		[here.call(80.0, 6), {}, there.call("b", 80.0), "note", "the very same, never noted"],
		[here.call(20.0), note.call("a", 50.0, true), there.call("a", 50.0), "send", "erased and begun again here"],
		[here.call(20.0), note.call("a", 50.0), there.call("a", 50.0), "fetch", "the end of it lost with the power"],
		[here.call(20.0), note.call("a", 50.0), there.call("b", 80.0), "fetch", "and played on elsewhere"],
		[nobody, note.call("a", 50.0, true), there.call("a", 50.0), "erase_there", "erased here"],
		[nobody, note.call("a", 50.0, true), there.call("b", 80.0), "fetch", "erased here, played on elsewhere"],
		[nobody, note.call("a", 50.0), there.call("a", 50.0), "fetch", "missing here, but not erased"],
		[here.call(50.0), note.call("a", 50.0), there.call("b", 0.0, true), "erase_here", "erased elsewhere"],
		[here.call(90.0), note.call("a", 50.0), there.call("b", 0.0, true), "send", "erased elsewhere, played on here"],
		[nobody, {}, there.call("b", 0.0, true), "note", "erased before this device came"],
		[here.call(50.0), note.call("a", 50.0), there.call("b", 80.0, false, Account.BUILD + 1), "newer", "from a newer game"],
	]:
		_ok(Account.decide(one[0], one[1], one[2]) == one[3], "online, %s: %s" % [one[4], one[3]])
	_check_power_cut()
	var text := JSON.stringify({"version": Hero.SAVE_VERSION, "hero": Hero.to_dict()})
	_ok(Account.unpack(Account.pack(text)) == text and Account.unpack(PackedByteArray()).is_empty(), "a save survives the journey")
	var presets := ConfigFile.new()
	presets.load("res://export_presets.cfg")
	var version := String(presets.get_value("preset.3.options", "version/name", "0.0.0")).split(".")
	_ok(Account.BUILD == int(version[0]) * 10000 + int(version[1]) * 100 + int(version[2]), "Account.BUILD is the version %s" % ".".join(version))


func _check_numbers() -> void:
	print("\n-- numbers --")
	for pair: Array in [[0.0, 10], [999.0, 10], [12345.0, 10], [1e33, 10], [3.2e80, 12], [1e200, 12]]:
		_ok(Num.format(pair[0]).length() <= int(pair[1]), "%s is short" % Num.format(pair[0]))
	_fresh()
	Hero.crowns = 30
	Hero.enter_world(31)
	_ok(is_finite(_battle.stage_hp(100) * 1e6), "world 31 still fits in a number (%s)" % Num.format(_battle.stage_hp(100)))


## The title offers "Continue" to whoever has played, and only to them.
func _check_time() -> void:
	print("\n-- time played --")
	_fresh()
	var idle := Hero.play_time
	Hero.propagate_call("_process", [5.0])
	_ok(Hero.play_time == idle, "nothing counts on the title screen")
	SaveManager.erase_slot(SaveManager.slot) if SaveManager.has_method("erase_slot") else SaveManager.wipe()
	Hero.reset_all()
	SaveManager.autosave_enabled = true
	SaveManager._save_on_background()
	_ok(not SaveManager.has_save(), "leaving the title without having played saves nothing")
	SaveManager.autosave_enabled = false
	idle = Hero.play_time
	_battle._physics_process(1.0)
	_ok(is_equal_approx(Hero.play_time, idle + 1.0), "and a second on the road is a second")


## The figures of a fight are to be read, however many there are.
func _check_figures() -> void:
	print("\n-- the figures --")
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var clear := true
	var first := true
	var high := true
	for _i in 200:
		var boxes: Array[Rect2] = []
		var sinks: Array[bool] = []
		for k in rng.randi_range(2, 9):
			boxes.append(Rect2(rng.randf_range(80.0, 260.0), rng.randf_range(210.0, 420.0),
				rng.randf_range(40.0, 170.0), rng.randf_range(26.0, 60.0)))
			sinks.append(k % 4 == 3)
		var moved := FxNumbers.apart(boxes, sinks, 200.0)
		first = first and moved[0] == 0.0
		for a in boxes.size():
			var one := Rect2(boxes[a].position + Vector2(0.0, moved[a]), boxes[a].size)
			high = high and one.position.y >= 199.9
			for b in a:
				clear = clear and not one.intersects(Rect2(boxes[b].position + Vector2(0.0, moved[b]), boxes[b].size))
	_ok(clear, "no figure lies on another")
	_ok(first, "the most important one never moves")
	_ok(high, "and none goes up behind the stage strip")


## A phone's window is the phone's. "Put every setting back" once made an iPhone
## 1600 by 900, a wide strip at the top of a black screen.
func _check_settings() -> void:
	print("\n-- settings --")
	var window := get_window()
	var was := window.size
	var pretended := Platform.force_touch
	Platform.force_touch = true
	window.size = Vector2i(590, 1280)
	Settings.apply_all()  # What the button does, but for writing it down.
	_ok(window.size == Vector2i(590, 1280), "on a phone no setting touches the window (%s)" % window.size)
	_ok(not Platform.is_tablet() and window.content_scale_size == Platform.PORTRAIT_BASE, "a phone is laid out as a phone")
	for one: Array in [[Vector2i(1280, 800), Platform.TABLET_LANDSCAPE], [Vector2i(1200, 1920), Platform.TABLET_PORTRAIT], [Vector2i(1536, 2048), Platform.TABLET_PORTRAIT]]:
		window.size = one[0]
		Platform._apply_ui_scale()
		_ok(Platform.is_tablet() and window.content_scale_size == one[1], "and a tablet of %s as a tablet" % one[0])
	Platform.force_touch = false
	Settings.apply_all()
	_ok(window.size == Settings.current_resolution(), "on a PC they do (%s)" % window.size)
	Platform.force_touch = pretended
	window.size = was
	# A phone that cannot keep up gets a little less to draw, step by step.
	var steady := Steady.new()
	var asked := 0
	for _i in 60 * 40:
		asked += int(steady.tell(1.0 / 60.0))
	_ok(asked == 0, "a phone that keeps up is left alone")
	for _i in 6:
		asked += int(steady.tell(0.9))
	_ok(asked == 0, "and a phone call is no stutter")
	for _i in 35 * 9:
		asked += int(steady.tell(1.0 / 35.0))
	_ok(asked == 1, "one that stutters for eight seconds is helped once (%d)" % asked)
	steady.free()
	var full := Settings.detail()
	for _i in 9:
		Settings.ease_off()
	_ok(Settings.eased == 3 and Settings.detail() < full and Settings.quality == 2, "three times at most, and his own setting stays")
	Settings.eased = 0
	Settings.apply_quality()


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
