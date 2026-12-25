extends Node
## Automator - what he does by himself. Autoloaded as "Automator", before Hero,
## who saves it along with everything else.
##
## A PLAN is a list of lines. A line is an OMEN, which says when, and an ORDER,
## which says what. Ten times a second he goes down the list, and does the first
## one whose omen holds and whose order can be carried out: what stands higher
## comes first, and a line that is always ready lets nobody through beneath it.
##
## Omens, orders and longer lists are bought in a tree of their own (data/
## automator.json) with points of their own. All of it stays when he ascends.

const BEAT := 0.1
const PLANS := 3
## Seconds an order needs before it can be given again. Skills have their own.
const REST := {"buy_new": 0.5, "level_cheap": 0.5, "level_new": 0.5, "world": 5.0, "plan": 5.0}
## He stays this long where a boss has thrown him back to, before he is sent on.
const PUSH_AFTER := 30.0
## What the order to tap leaves the player, of all his energy.
const LEAVES := 0.2

var on: bool = true
## Three lists of {"omen": id, "order": id}.
var plans: Array[Array] = [[], [], []]
var active: int = 0
## Node id -> 1, as in Hero.nodes; and those among them that were a present.
var nodes: Dictionary = {}
var gifts: Dictionary = {}
## Points from the Bazaar.
var bought: int = 0

# --- for the moment ---
var _beat: float = 0.0
## Order id -> seconds until it can be given again.
var _rests: Dictionary = {}
## The same for the lines of the active plan whose omen is a length of time.
var _waits: Array[float] = []


func _ready() -> void:
	reset_all()


# ------------------------------------------------------------------ his tree

## All the points there have been. Hero.stat() has those from the great tree.
func points_ever() -> int:
	return int(Hero.stat("auto_points")) + bought


func points() -> int:
	return maxi(points_ever() - (nodes.size() - gifts.size()), 0) if Hero.has_autopilot() else 0


func has(id: String) -> bool:
	return nodes.has(id)


func can_reach(id: String) -> bool:
	var data := Content.tree_node(id)
	if data.is_empty() or not Hero.has_autopilot():
		return false
	if data.get("start", false):
		return true
	for next: String in data["links"]:
		if nodes.has(next):
			return true
	return false


func can_buy(id: String) -> bool:
	return points() > 0 and not nodes.has(id) and can_reach(id)


func buy(id: String) -> bool:
	if not can_buy(id):
		return false
	nodes[id] = 1
	_count()
	EventBus.node_bought.emit(id)
	return true


var _have: Dictionary = {}  # "omen always" -> true
var _sums: Dictionary = {}


func _count() -> void:
	var free: Dictionary = Content.automator["free"]
	_have = {}
	for id: String in free["omens"]:
		_have["omen " + id] = true
	for id: String in free["orders"]:
		_have["order " + id] = true
	_sums = {"lines": int(free["lines"]), "plans": int(free["plans"]), "hands": int(free["hands"])}
	for id: String in nodes:
		for effect: Dictionary in Content.tree_node(id)["effects"]:
			if effect["op"] == "add":
				_sums[effect["stat"]] = int(_sums[effect["stat"]]) + int(effect["value"])
			else:
				_have["%s %s" % [effect["op"], effect["stat"]]] = true


## Whether an "omen" or an "order" is his.
func owns(what: String, id: String) -> bool:
	if what == "order" and Content.line_part("order", id).has("path"):
		return Hero.ever_learnt(id)  # Whoever learns a skill of a path can plan with it.
	return _have.has(what + " " + id)


func most_lines() -> int:
	return int(_sums["lines"])


func most_plans() -> int:
	return int(_sums["plans"])


## The node that has it, or "" if it needs none.
func teacher(what: String, id: String) -> String:
	for data: Dictionary in Content.automator["nodes"]:
		var effect: Dictionary = data["effects"][0]
		if effect["op"] == what and effect["stat"] == id:
			return String(data["id"])
	return ""


# ----------------------------------------------------------------- his plans

func lines(which: int = -1) -> Array:
	return plans[active if which < 0 else which]


## Does he look after this skill, or whatever the order is, himself?
func minds(order: String) -> bool:
	return on and Hero.has_autopilot() and lines().any(
		func(line: Dictionary) -> bool: return line["order"] == order)


func switch(to: bool) -> void:
	on = to
	_changed()


func choose_plan(which: int) -> void:
	if which < 0 or which >= most_plans() or which == active:
		return
	active = which
	_changed()


## At the end of the plan, or before line `at`.
func add_line(omen: String, order: String, at: int = -1) -> bool:
	if lines().size() >= most_lines() or not owns("omen", omen) or not owns("order", order):
		return false
	lines().insert(at if at >= 0 and at <= lines().size() else lines().size(), {"omen": omen, "order": order})
	_changed()
	return true


## Where a new line does some good: over the one at the end that always taps, as
## what lies under that has hardly ever a turn.
func good_place() -> int:
	var last: Dictionary = {} if lines().is_empty() else lines().back()
	return lines().size() - int(last.get("omen", "") == "always" and last.get("order", "") == "tap")


## `part` is "omen" or "order".
func change_line(index: int, part: String, id: String) -> bool:
	if index < 0 or index >= lines().size() or not owns(part, id):
		return false
	lines()[index][part] = id
	_changed()
	return true


func move_line(index: int, by: int) -> bool:
	var to := index + by
	if index < 0 or index >= lines().size() or to < 0 or to >= lines().size():
		return false
	var line: Dictionary = lines().pop_at(index)
	lines().insert(to, line)
	_changed()
	return true


func drop_line(index: int) -> void:
	if index >= 0 and index < lines().size():
		lines().remove_at(index)
		_changed()


func _changed() -> void:
	_waits.clear()
	EventBus.automator_changed.emit()
	EventBus.stats_changed.emit()


# ------------------------------------------------------------------- at work

## From the fight, every step of it.
func step(battle: Battle, delta: float) -> void:
	if not on or not Hero.has_autopilot():
		return
	for id: String in _rests.keys():
		_rests[id] = float(_rests[id]) - delta
		if float(_rests[id]) <= 0.0:
			_rests.erase(id)
	if Hero.auto_advance:
		_rests["push"] = PUSH_AFTER
	while _waits.size() < lines().size():
		_waits.append(0.0)
	for i in _waits.size():
		_waits[i] = maxf(_waits[i] - delta, 0.0)
	_beat -= delta
	if _beat > 0.0:
		return
	_beat = maxf(_beat + BEAT, 0.0)
	var list := lines()
	for i in list.size():
		var omen := String(list[i]["omen"])
		var order := String(list[i]["order"])
		if _waits[i] > 0.0 or not holds(omen, battle) or not can_do(order, battle):
			continue
		if omen.begins_with("every_"):
			_waits[i] = float(omen.trim_prefix("every_"))
		if order == "tap":
			_rests[order] = 1.0 / float(_sums["hands"]) - BEAT * 0.5
		elif REST.has(order):
			_rests[order] = REST[order]
		EventBus.automator_did.emit(i)
		_do(order, battle)
		return


## How long line `index` of the active plan still rests, for the page.
func waits(index: int) -> float:
	return _waits[index] if index < _waits.size() else 0.0


## Is it so now? A length of time is always so: the line itself does the waiting.
func holds(omen: String, battle: Battle) -> bool:
	var foe := battle.in_reach()
	var energy := Hero.energy / maxf(Hero.stat("energy_max"), 1.0)
	var mana := Hero.mana / maxf(Hero.stat("mana_max"), 1.0)
	match omen:
		"foe_fresh":
			return foe != null and foe.share() > 0.5
		"foe_weak":
			return foe != null and foe.share() < 0.5
		"energy_90":
			return energy > 0.9
		"energy_50":
			return energy > 0.5
		"energy_30":
			return energy < 0.3
		"energy_10":
			return energy < 0.1
		"mana_90":
			return mana > 0.9
		"mana_50":
			return mana > 0.5
		"boss":
			return foe != null and foe.boss
		"no_boss":
			return foe == null or not foe.boss
		"boss_late":
			return foe != null and foe.boss and battle.boss_clock > 0.0 and battle.boss_clock < 10.0
		"escaped":
			return not Hero.auto_advance and Hero.stage < Hero.best_stage
		"chest":
			return foe != null and foe.treasure
		"cry_off":
			return not Hero.active.has("warcry")
		"cry_on":
			return Hero.active.has("warcry")
		"storm_off":
			return not Hero.active.has("storm")
		"fortune_off":
			return not Hero.active.has("fortune")
	return true


## Whether the order can be carried out, and would not be thrown away.
func can_do(order: String, battle: Battle) -> bool:
	if _rests.has(order):
		return false
	if battle.trial != null and (battle.trial.over or order in ["push", "world"] \
			or order == "tap" and battle.trial.no == "taps"):
		return false
	match order:
		"tap":
			return battle.in_reach() != null \
				and Hero.energy - Hero.stat("tap_cost") >= Hero.stat("energy_max") * LEAVES
		"buy_new":
			return Hero.gold >= Hero.offer_cost()
		"level_cheap", "level_new":
			return not _to_level(order).is_empty()
		"push":
			return not Hero.auto_advance
		"world":
			return Hero.crowns >= Hero.world and Hero.stage >= Hero.STAGES
		"plan":
			return _next_plan() != active
	# The skills.
	if Hero.active.has(order) or not battle.why_not(order).is_empty():
		return false
	match order:
		"breath":
			var most := Hero.stat("energy_max")
			var gives := Hero.skill_number("breath", "power") + Hero.stat("breath_energy")
			return Hero.energy <= maxf(most - gives, most * 0.3)
		"rewind":
			return float(Hero.cooldowns.get(Hero.last_skill, 0.0)) >= 10.0
		"quickstep":
			return true
		"moon":
			return not Hero.active.has("beast") and battle.in_reach() != null
		"raise":
			return battle.arts.raised.size() < int(Hero.stat("dead_most"))
		"burst":
			return not battle.arts.raised.is_empty() and battle.in_reach() != null
		"bats", "pounce":
			return true
		"souls":
			return Hero.soul_hits <= 0 and battle.in_reach() != null
		"heavy":
			return Hero.heavy_hits <= 0 and battle.in_reach() != null
		"titan":
			return Hero.titan_hits <= 0 and battle.in_reach() != null
	return battle.in_reach() != null


func _do(order: String, battle: Battle) -> void:
	match order:
		"tap":
			battle.tap_for_him()
		"buy_new":
			Hero.buy_offer(maxi(GearSums.best_offer(), 0))
		"level_cheap", "level_new":
			Hero.level_gear(_to_level(order))
		"push":
			battle.set_auto_advance(true)
		"world":
			Hero.enter_world(Hero.world + 1)
			Hero.auto_advance = true
		"plan":
			choose_plan(_next_plan())
		_:
			battle.use_skill(order)


## The piece to level, or "": never with more than half his gold.
func _to_level(order: String) -> String:
	var found := ""
	var least := Hero.gold * 0.5
	var newest := -1
	for slot_id: String in Hero.gear:
		var price := Hero.level_cost(slot_id)
		if order == "level_cheap":
			if price <= least:
				least = price
				found = slot_id
		elif int(Hero.gear[slot_id].get("rank", 0)) > newest:
			newest = int(Hero.gear[slot_id].get("rank", 0))
			found = slot_id if price <= least else ""
	return found


func _next_plan() -> int:
	for step_ in range(1, most_plans()):
		var which := (active + step_) % most_plans()
		if not lines(which).is_empty():
			return which
	return active


# ------------------------------------------------------------------- saving

func reset_all() -> void:
	on = true
	active = 0
	plans = [[{"omen": "always", "order": "tap"}], [], []]
	nodes.clear()
	gifts.clear()
	bought = 0
	_rests.clear()
	_waits.clear()
	_count()


func to_dict() -> Dictionary:
	return {"on": on, "plans": plans, "active": active, "nodes": nodes, "gifts": gifts, "bought": bought}


## `saved` is all of Hero's, his tree already read.
func from_dict(saved: Dictionary) -> void:
	reset_all()
	var data: Variant = saved.get("automator")
	if typeof(data) != TYPE_DICTIONARY:
		_from_autopilot(saved)
		return
	on = bool(data.get("on", true))
	bought = maxi(int(data.get("bought", 0)), 0)
	for key: String in ["nodes", "gifts"]:
		var found: Variant = data.get(key)
		if typeof(found) != TYPE_DICTIONARY:
			continue
		for id: Variant in found:
			if id is String and id.begins_with("au_") and not Content.tree_node(id).is_empty():
				(nodes if key == "nodes" else gifts)[id] = 1
	for id: String in gifts.keys():
		if not nodes.has(id):
			gifts.erase(id)
	_count()
	var lists: Variant = data.get("plans")
	if typeof(lists) == TYPE_ARRAY:
		plans = [[], [], []]
		for i in mini((lists as Array).size(), most_plans()):
			if typeof(lists[i]) != TYPE_ARRAY:
				continue
			for line: Variant in lists[i]:
				if typeof(line) == TYPE_DICTIONARY and plans[i].size() < most_lines() \
						and owns("omen", str(line.get("omen"))) and owns("order", str(line.get("order"))):
					plans[i].append({"omen": str(line["omen"]), "order": str(line["order"])})
	active = clampi(int(data.get("active", 0)), 0, most_plans() - 1)


## A save from when it was the Autopilot (1.5.0 and older): a switch for every
## skill and one for gear. What was on goes on as it did, and what that needs is
## a present.
func _from_autopilot(saved: Dictionary) -> void:
	var was: Variant = saved.get("auto_skills")
	var list: Array = []
	if saved.get("auto_gear", false):
		list = [["always", "buy_new"], ["always", "level_cheap"]]
	if typeof(was) == TYPE_DICTIONARY:
		for skill: Dictionary in Content.skills:
			var id := String(skill["id"])
			if was.get(id, false) and skill["kind"] != "passive":
				list.append(["energy_30" if id == "breath" else "energy_50" if id == "storm" else "always", id])
	if list.is_empty() or not Hero.has_autopilot():
		return
	for pair: Array in list:
		for id: String in [teacher("omen", pair[0]), teacher("order", pair[1])]:
			if not id.is_empty():
				gifts[id] = 1
	for data: Dictionary in Content.automator["nodes"]:
		if data["effects"][0]["stat"] == "lines" and int(Content.automator["free"]["lines"]) \
				+ gifts.keys().filter(func(id: String) -> bool:
					return Content.tree_node(id)["effects"][0]["stat"] == "lines").size() < list.size():
			gifts[data["id"]] = 1
	nodes = gifts.duplicate()
	_count()
	plans[0] = list.map(func(pair: Array) -> Dictionary: return {"omen": pair[0], "order": pair[1]})
