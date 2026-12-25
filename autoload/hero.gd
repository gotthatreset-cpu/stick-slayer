extends Node
## Hero - who he is, what he wears, what he knows. Autoloaded as "Hero", after
## Content. The fight itself is scripts/battle/battle.gd, and reads from here.
##
## A world is one hundred stages. Gold and gear stay behind when he leaves one;
## his level, the tree, Stardust and what he looks like go with him.
##
## Once he has finished one he can ASCEND: back to the first world without his
## Crowns, and with Embers for how far he came. Guardians take those, and help
## him ever after. Further on he can TRANSCEND, which costs him Embers and
## guardians as well and gives Suns, for the elders. Those stay for good.

const SAVE_VERSION := 1
const STAGES := 100
const BOSS_EVERY := 5

# --- kept for good ---
var level: int = 1
var xp: float = 0.0
## Levels from the days when they were cheaper: his for good, but they do not
## count when the price of the next one is worked out. See _from_cheaper_days().
var head_start: int = 0
var stardust: int = 0
## Node id -> how many times bought. Only the last one can be had twice.
var nodes: Dictionary = {}
var crowns: int = 0  ## Worlds finished, each once.
var counters: Dictionary = {}
var play_time: float = 0.0
var auto_advance: bool = true
## Which of the five paths he is on, or "". What he has learnt of each is in `nodes`
## and stays there: between those whose gates he has learnt he can change his mind
## whenever he likes.
var path: String = ""
## Points for what he had learnt on more than one path in 1.8.0, where each had its own.
var path_gift: int = 0
## Whether he looks like it. If not, he is a man in the gear he has bought.
var path_face: bool = true
var shards: int = 0
var artifacts: Dictionary = {}  # id -> level
var worn: Array[String] = []
## Trial id -> medals won, all ranks added up: three to a rank.
var medals: Dictionary = {}
## Lists of nodes to learn, in order, and which of them he follows. See Planner.
var tree_plans: Array[Array] = [[], [], []]
var tree_plan: int = 0
var plan_on: bool = true

# --- kept until he ascends, or transcends ---
var deepest: int = 0  ## Stages behind him since he last ascended, worlds added up.
var embers: float = 0.0
var guardians: Dictionary = {}  ## Guardian id -> level.
var suns: int = 0
var elders: Dictionary = {}
## All the Embers there have ever been, which is what Suns are counted from.
var embers_ever: float = 0.0

# --- left behind with the world ---
var world: int = 1
var stage: int = 1
var best_stage: int = 1  ## The furthest stage open to him in this world.
var kills: int = 0  ## Towards clearing this stage.
var gold: float = 0.0
## Slot id -> {"name", "rank", "level", "damage", "cost", "bonus", "amount"}.
var gear: Dictionary = {}
var gear_count: int = 0  ## Pieces bought in this world: sets the next price.
var offers: Array[Dictionary] = []

# --- for the moment ---
var energy: float = 100.0
var mana: float = 100.0
## Skill id -> seconds left, of waiting and of working.
var cooldowns: Dictionary = {}
var active: Dictionary = {}
## Hits left with Heavy Hands and Titan Strike on them.
var heavy_hits: int = 0
var titan_hits: int = 0
var soul_hits: int = 0
## How angry the werewolf is, 0 to 100.
var rage: float = 0.0
var last_skill: String = ""
## Bazaar potion id -> seconds left.
var potions: Dictionary = {}
## How many more monsters will be chests, whatever the dice say.
var chest_party: int = 0
## A panel covers the game, or a cutscene holds it.
var ui_blocking: bool = false

var _stats: Dictionary = {}
## [when, gold, xp] each. Not a Vector3: that is made of small numbers, and what
## a monster is worth in world 33 is infinite to it.
var _income: Array[PackedFloat64Array] = []


func _ready() -> void:
	recompute()
	restock(true)


# ------------------------------------------------------------------- stats

## What each is before anything is bought. Everything that adds to one, adds;
## damage and gold are multipliers on what the gear gives.
const BASE := {
	"damage": 1.0, "click": 0.4, "crit_chance": 0.05, "crit_damage": 2.0,
	"haste": 1.0, "gold": 1.0, "xp": 1.0, "boss_damage": 1.0, "boss_time": 0.0,
	"energy_max": 100.0, "energy_hit": 1.0, "energy_regen": 0.5,
	"mana_max": 100.0, "mana_regen": 1.0, "run_speed": 1.0,
	"tap_cost": 1.0, "skill_cost": 1.0, "skill_free": 0.0,
	"rush_speed": 0.0, "rush_gain": 1.0, "double_hit": 0.0, "first_blow": 1.0,
	"finish": 0.0, "kills_less": 0.0, "boss_hp": 1.0, "boss_gold": 1.0,
	"elite_chance": 0.0, "more_dust": 0.0, "offline": 0.0,
	"points": 0.0, "auto_points": 0.0, "embers": 1.0, "guardian_cost": 1.0,
	"treasure_chance": 0.02, "treasure_gold": 1.0, "elite_gold": 1.0,
	"gear_cost": 1.0, "cooldown": 1.0,
	"flurry_hits": 0.0, "flurry_power": 1.0, "storm_power": 1.0, "heavy_hits": 0.0, "heavy_power": 0.0,
	"storm_rate": 0.0, "storm_cost": 0.0, "titan_power": 0.0,
	"cry_power": 0.0, "cry_time": 0.0, "breath_energy": 0.0,
	"fortune_time": 0.0, "fortune_power": 0.0, "quick_time": 0.0,
	"kill_energy": 0.0, "kill_mana": 0.0, "crit_mana": 0.0,
	"foe_hp": 1.0, "art_power": 1.0,
}


func stat(key: String) -> float:
	return float(_stats.get(key, BASE.get(key, 0.0)))


func recompute() -> void:
	var now := BASE.duplicate()
	var sums := tree_sums()
	for key: String in sums:
		now[key] = float(now.get(key, 0.0)) + (sums[key] as Vector2).x
	var way := path_sums()
	for key: String in way:
		now[key] = float(now.get(key, 0.0)) + (way[key] as Vector2).x
	for slot_id: String in gear:
		var item: Dictionary = gear[slot_id]
		var key := String(item.get("bonus", ""))
		if not key.is_empty():
			now[key] = float(now.get(key, 0.0)) + float(item["amount"])
	for key: String in sums:
		now[key] *= (sums[key] as Vector2).y
	for key: String in way:
		now[key] *= (way[key] as Vector2).y
	for id: String in guardians:
		_bless(now, Content.spirit(id), int(guardians[id]))
	for id: String in elders:
		_bless(now, Content.spirit(id), int(elders[id]))
	for one: Dictionary in world_traits():
		for effect: Dictionary in one["effects"]:
			_bless(now, effect, 1)
	for id: String in worn:
		for effect: Dictionary in Content.artifact(id)["effects"]:
			_bless(now, effect, int(artifacts.get(id, 0)))
	Clan.bless(now)
	now["damage"] *= 1.0 + 0.01 * medal_count()
	now["damage"] *= level_power()
	now["damage"] *= pow(Content.number("damage_per_crown", 1.5), crowns)
	now["crit_chance"] = clampf(now["crit_chance"], 0.0, 1.0)
	now["tap_cost"] = maxf(now["tap_cost"], 0.25)
	now["skill_cost"] = maxf(now["skill_cost"], 0.2)
	now["cooldown"] = maxf(now["cooldown"], 0.3)
	now["gear_cost"] = maxf(now["gear_cost"], 0.2)
	_stats = now
	energy = minf(energy, stat("energy_max"))
	mana = minf(mana, stat("mana_max"))
	EventBus.stats_changed.emit()


## What his levels do to his damage. Those of a head start are worth what they
## were when he got them.
func level_power() -> float:
	return pow(Content.number("damage_per_level", 1.03), level - 1 - head_start) * pow(1.02, head_start)


func _bless(now: Dictionary, spirit: Dictionary, many: int) -> void:
	if spirit.is_empty():
		return
	var key := String(spirit["stat"])
	var value := float(spirit["value"])
	match String(spirit["op"]):
		"own":
			now[key] *= 1.0 + value * many
		"mult":
			now[key] *= pow(value, many)
		_:
			now[key] += value * many


var _tree_is: int = 0
var _tree_sums: Dictionary = {}
var _taught: Dictionary = {}


## What the whole tree comes to, stat -> (what it adds, what it multiplies by).
## There are hundreds of nodes, so they are only gone through when one is new.
func tree_sums() -> Dictionary:
	var key := nodes.hash()
	if key == _tree_is and not _tree_sums.is_empty():
		return _tree_sums
	_tree_is = key
	_tree_sums = {"damage": Vector2(0.0, 1.0)}
	_taught.clear()
	for id: String in nodes:
		if id.begins_with("pa_"):
			continue  # Those are path_sums()'s.
		var bought := int(nodes[id])
		for effect: Dictionary in Content.tree_node(id).get("effects", []):
			var stat_ := String(effect["stat"])
			if not effect.has("value"):
				_taught[stat_] = true
				continue
			var sum: Vector2 = _tree_sums.get(stat_, Vector2(0.0, 1.0))
			if String(effect.get("op", "add")) == "mult":
				sum.y *= pow(float(effect["value"]), bought)
			else:
				sum.x += float(effect["value"]) * bought
			_tree_sums[stat_] = sum
	return _tree_sums


## What the things he wears add up to, before any multiplier.
func gear_damage() -> float:
	var sum := Content.number("bare_damage", 5.0)
	for slot_id: String in gear:
		sum += item_damage(gear[slot_id])
	return sum


## One ordinary swing, no luck involved.
func attack_damage() -> float:
	var sum := gear_damage() * stat("damage")
	if active.has("warcry"):
		sum *= skill_number("warcry", "power") + stat("cry_power")
	if path.is_empty():
		return sum
	for id: String in ["heart", "feast", "howl", "door"]:
		if active.has(id):
			sum *= art(id, "power")
	if active.has("beast"):
		sum *= stat("beast_power")
	if rage > 0.0:
		sum *= 1.0 + stat("rage_power") * rage / 100.0
	return sum


func click_damage() -> float:
	return attack_damage() * stat("click")


func attack_seconds() -> float:
	var haste := stat("haste")
	if active.has("quickstep"):
		haste *= skill_number("quickstep", "power")
	if active.has("mist"):
		haste *= art("mist", "power")
	if active.has("beast"):
		haste *= 1.25
	return Content.number("attack_seconds", 0.6) / maxf(haste, 0.1)


func run_speed() -> float:
	var speed := Content.number("run_speed", 6.0) * stat("run_speed")
	if active.has("quickstep"):
		speed *= skill_number("quickstep", "power")
	if active.has("mist"):
		speed *= art("mist", "power") + 0.6
	if active.has("beast"):
		speed *= 1.4
	return speed


func gold_mult() -> float:
	var sum := stat("gold")
	if active.has("fortune"):
		sum *= skill_number("fortune", "power") + stat("fortune_power")
	if potions.has("gold_potion"):
		sum *= 2.0
	return sum


func xp_mult() -> float:
	return stat("xp") * (2.0 if potions.has("xp_potion") else 1.0)


## A second of fighting without the player, luck included. For the panels.
func damage_per_second() -> float:
	var luck := 1.0 + stat("crit_chance") * (stat("crit_damage") - 1.0)
	return attack_damage() * luck / attack_seconds()


# ----------------------------------------------------------- gold and levels

func gain_gold(amount: float, source: String, at: float = 0.0) -> void:
	if amount <= 0.0:
		return
	gold += amount
	bump("gold", amount)
	if source in ["kill", "boss", "treasure"]:
		_note(amount, 0.0)
	EventBus.gold_gained.emit(amount, source, at)


func spend_gold(amount: float) -> bool:
	if gold < amount:
		return false
	gold -= amount
	return true


func xp_needed(for_level: int = -1) -> float:
	var l := (level if for_level < 0 else for_level) - head_start
	return floorf(Content.number("xp_first", 20.0)
		* pow(Content.number("xp_growth", 1.12), l - 1))


## A save from before levels were made dearer (1.3.0 and older). All the
## experience he has ever had is worth fewer levels now; he keeps those he has,
## and the next one costs what it would if he had only what they are worth.
func _from_cheaper_days(growth: float) -> void:
	var ever := 18.0 * (pow(growth, level - 1) - 1.0) / (growth - 1.0)
	var first := Content.number("xp_first", 20.0)
	var steep := Content.number("xp_growth", 1.12)
	var worth := floori(log(ever * (steep - 1.0) / first + 1.0) / log(steep)) + 1
	head_start = clampi(level - worth, 0, level - 1)
	xp = minf(xp, xp_needed() * 0.5)


func gain_xp(amount: float) -> void:
	if amount <= 0.0 or not is_finite(amount):  # Levels without end.
		return
	xp += amount
	_note(0.0, amount)
	EventBus.xp_gained.emit(amount)
	var rose := false
	while xp >= xp_needed():
		xp -= xp_needed()
		level += 1
		rose = true
		EventBus.level_up.emit(level)
	if rose:
		recompute()


func gain_stardust(amount: int, source: String, at: float = 0.0) -> void:
	if amount <= 0:
		return
	stardust += amount
	bump("stardust", amount)
	EventBus.stardust_gained.emit(amount, source, at)


func spend_stardust(amount: int) -> bool:
	if stardust < amount:
		return false
	stardust -= amount
	return true


func _note(some_gold: float, some_xp: float) -> void:
	_income.append(PackedFloat64Array([play_time, some_gold, some_xp]))
	while _income.size() > 600 or (not _income.is_empty() and _income[0][0] < play_time - 120.0):
		_income.pop_front()


## Gold and experience a second, over the last two minutes, or what `seconds` of
## that come to.
func income(seconds: float = 1.0) -> PackedFloat64Array:
	var rate := _remembered
	if _income.size() >= 2:
		rate = PackedFloat64Array([0.0, 0.0])
		var over := maxf(play_time - _income[0][0], 10.0)
		for one: PackedFloat64Array in _income:
			rate[0] += one[1] / over
			rate[1] += one[2] / over
	return PackedFloat64Array([rate[0] * seconds, rate[1] * seconds])


## What it was when the game was closed, until there is something newer.
var _remembered := PackedFloat64Array([0.0, 0.0])


func bump(counter: String, amount: float = 1.0) -> void:
	counters[counter] = counter_of(counter) + amount


func counter_of(counter: String) -> float:
	return float(counters.get(counter, 0.0))


# -------------------------------------------------------------------- gear

func item_damage(item: Dictionary) -> float:
	if item.is_empty():
		return 0.0
	var l := int(item["level"])
	var doubled: int = l / 10
	return float(item["damage"]) * (1.0 + l * Content.number("level_damage", 0.2)) \
		* pow(Content.number("tenth_level", 2.0), doubled)


## What the next level of the piece in `slot_id` costs.
func level_cost(slot_id: String, at_level: int = -1) -> float:
	var item: Dictionary = gear.get(slot_id, {})
	if item.is_empty():
		return INF
	var l := int(item["level"]) if at_level < 0 else at_level
	return ceilf(float(item["cost"]) * Content.number("level_cost", 0.3)
		* pow(Content.number("level_cost_growth", 1.13), l) * stat("gear_cost"))


## For `count` levels together; with 0, for as many as he can pay for.
## Returns {"count", "cost"}.
func level_many(slot_id: String, count: int) -> Dictionary:
	var item: Dictionary = gear.get(slot_id, {})
	if item.is_empty():
		return {"count": 0, "cost": INF}
	var total := 0.0
	var done := 0
	while done < (count if count > 0 else 1000):
		var next := level_cost(slot_id, int(item["level"]) + done)
		if count == 0 and total + next > gold:
			break
		total += next
		done += 1
	return {"count": done, "cost": total}


func level_gear(slot_id: String, count: int = 1) -> bool:
	var deal := level_many(slot_id, count)
	if int(deal["count"]) <= 0 or not spend_gold(float(deal["cost"])):
		return false
	gear[slot_id]["level"] = int(gear[slot_id]["level"]) + int(deal["count"])
	bump("gear_levels", int(deal["count"]))
	recompute()
	EventBus.gear_levelled.emit(slot_id, int(gear[slot_id]["level"]))
	return true


func offer_cost(_offer: Dictionary = {}) -> float:
	if gear_count == 0:
		return 0.0  # The first is a present.
	return ceilf(Content.number("gear_first_cost", 20.0)
		* pow(Content.number("gear_cost_growth", 3.0), gear_count - 1) * stat("gear_cost"))


## Buy one of the three on offer. It takes the place of what was in its slot.
func buy_offer(index: int) -> bool:
	if index < 0 or index >= offers.size() or not spend_gold(offer_cost()):
		return false
	var item: Dictionary = offers[index]
	item["cost"] = ceilf(Content.number("gear_first_cost", 20.0)
		* pow(Content.number("gear_cost_growth", 3.0), maxi(gear_count - 1, 0)))
	var slot_id := String(item["slot"])
	gear[slot_id] = item
	gear_count += 1
	bump("gear_bought")
	recompute()
	restock(true)
	EventBus.gear_bought.emit(slot_id, item)
	return true


## Three new things in the window. Empty slots come first, then the weakest.
func restock(force: bool = false) -> void:
	if not force and not offers.is_empty():
		return
	offers.clear()
	var wanted: Array[String] = []
	for one: Dictionary in Content.slots:
		wanted.append(String(one["id"]))
	# The first is always something to hit them with.
	if gear.is_empty() and not wanted.is_empty():
		for i in 3:
			offers.append(_make_item(wanted[0], i))
		EventBus.offers_changed.emit()
		return
	wanted.sort_custom(func(a: String, b: String) -> bool:
		return item_damage(gear.get(a, {})) < item_damage(gear.get(b, {})))
	for i in mini(3, wanted.size()):
		offers.append(_make_item(wanted[i], i))
	EventBus.offers_changed.emit()


func _make_item(slot_id: String, turn: int) -> Dictionary:
	var slot_data := Content.slot(slot_id)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([world, gear_count, slot_id, turn, crowns])
	var rank := gear_count
	var names: Array = slot_data.get("names", ["Thing"])
	# Better looking with every few pieces, and from the start in later worlds.
	@warning_ignore("integer_division")
	var look := mini(rank / 7 + world - 1, names.size() - 1)
	var item := {
		"slot": slot_id, "rank": rank, "level": 0, "cost": 0.0,
		"name": String(names[look]), "look": look,
		"damage": Content.number("gear_first_damage", 5.0)
			* pow(Content.number("gear_damage_growth", 2.5), rank),
	}
	var can: Array = slot_data.get("bonuses", [])
	if not can.is_empty():
		var bonus := Content.bonus(String(can[rng.randi() % can.size()]))
		item["bonus"] = String(bonus["id"])
		var reach: Array = bonus["amount"]
		item["amount"] = snappedf(rng.randf_range(float(reach[0]), float(reach[1])),
			float(bonus.get("step", 0.01)))
	return item


# -------------------------------------------------------------------- tree

## Those that may go anywhere. What a path costs beyond its own points comes from here.
func skill_points() -> int:
	var spent := 0
	for id: String in nodes:
		if not id.begins_with("pa_"):
			spent += int(nodes[id])
	return level - 1 + int(stat("points")) - spent - maxi(spent_on_paths() - path_points_ever() - path_gift, 0)


## Those that are good for the branches of the paths and nothing else, so that nobody
## does better by spending them elsewhere.
func path_points() -> int:
	return maxi(path_points_ever() + path_gift - spent_on_paths(), 0)


## What there is to pay for this one with.
func points_for(id: String) -> int:
	return skill_points() + (path_points() if id.begins_with("pa_") else 0)


func spent_on_paths() -> int:
	var spent := 0
	for id: String in nodes:
		spent += int(id.begins_with("pa_"))
	return spent


func has_node_bought(id: String) -> bool:
	return int(nodes.get(id, 0)) > 0


func can_reach(id: String) -> bool:
	var data := Content.tree_node(id)
	if data.is_empty():
		return false
	if data.get("start", false):
		return not data.has("gate") or path_is_open()
	if String(data.get("needs", "")) == "all":
		return tree_done()
	for next: String in data.get("links", []):
		if has_node_bought(next):
			return true
	return false


func can_buy_node(id: String) -> bool:
	var again := bool(Content.tree_node(id).get("repeats", false))
	return points_for(id) > 0 and can_reach(id) and (again or not has_node_bought(id))


func buy_node(id: String) -> bool:
	if not can_buy_node(id):
		return false
	nodes[id] = int(nodes.get(id, 0)) + 1
	recompute()
	EventBus.node_bought.emit(id)
	if path.is_empty() and Content.tree_node(id).has("gate"):
		choose_path(Content.tree_node(id)["path"])
	for effect: Dictionary in Content.tree_node(id).get("effects", []):
		if String(effect.get("op", "")) == "skill":
			EventBus.skill_unlocked.emit(String(effect["stat"]))
	return true


## All but the paths: nobody has to walk on five of them to have mastered it.
func tree_done() -> bool:
	for data: Dictionary in Content.tree:
		if not data.get("repeats", false) and not has_node_bought(String(data["id"])):
			return false
	return true


func forget_tree() -> void:
	choose_path("")
	nodes.clear()
	path_gift = 0
	active.clear()
	recompute()


func knows(id: String) -> bool:
	if bool(Content.skill(id).get("known", false)):
		return true
	tree_sums()
	return _taught.has(id) or _path_taught.has(id)


func known_skills() -> Array[String]:
	var mine: Array[String] = []
	for one: Dictionary in Content.skills:
		if knows(String(one["id"])):
			mine.append(String(one["id"]))
	return mine


## Those of his path that he has learnt.
func known_arts() -> Array[String]:
	var mine: Array[String] = []
	for one: Dictionary in Content.path(path).get("skills", []):
		if _path_taught.has(one["id"]):
			mine.append(String(one["id"]))
	return mine


## Whether he has learnt to follow a plan: see Automator.
func has_autopilot() -> bool:
	return knows("autopilot")


func skill_number(id: String, key: String) -> float:
	return float(Content.skill(id).get(key, 0.0))


## What it takes of "energy" or "mana" now.
func skill_cost(id: String, fuel: String) -> float:
	return roundf(skill_number(id, fuel) * stat("skill_cost"))


## A number of a path's skill with what its steps have added to it.
func art(id: String, key: String) -> float:
	return skill_number(id, key) + stat(id + "_" + key)


# --------------------------------------------------------------------- his path

## Five of the branches of the tree are paths. They bring points of their own, and
## take any other too; what lies on one counts only while he walks on it.
func path_is_open() -> bool:
	return level >= int(Content.path_rules["opens_at"]) or not path.is_empty()


## The points the paths bring with them: enough, in the end, for the whole of one.
func path_points_ever() -> int:
	if not path_is_open():
		return 0
	return mini(2 + floori(maxf(level - float(Content.path_rules["opens_at"]), 0.0)
		/ float(Content.path_rules["levels_a_point"])), 26)


static func gate(which: String) -> String:
	return "pa_%s_gate" % which.left(4)


func has_path(which: String) -> bool:
	return has_node_bought(gate(which))


## How far along it he is, the gate not counted: 25 is all.
func path_steps(which: String) -> int:
	var count := 0
	for data: Dictionary in Content.path(which).get("nodes", []):
		count += int(nodes.has(data["id"]) and not data.has("gate"))
	return count


## Onto a path, and so many steps along it, whatever that costs: for the tools.
func put_on_path(id: String, steps: int = 25) -> void:
	for data: Dictionary in Content.path(id).get("nodes", []).slice(0, steps + 1):
		nodes[data["id"]] = 1
	recompute()
	choose_path(id)


## Onto a path whose gate he has learnt, or "" off all of them. It costs nothing.
func choose_path(id: String) -> bool:
	if id == path or not id.is_empty() and not has_path(id):
		return false
	if not path.is_empty():
		for one: Dictionary in Content.path(path)["skills"]:
			active.erase(one["id"])
	active.erase("beast")
	path = id
	rage = 0.0
	soul_hits = 0
	bump("paths_taken")
	recompute()
	EventBus.path_chosen.emit(id)
	return true


var _path_is: int = 0
var _path_sums: Dictionary = {}
var _path_taught: Dictionary = {}


## What his path comes to, as tree_sums().
func path_sums() -> Dictionary:
	if path.is_empty():
		_path_taught = {}
		_path_is = 0
		return {}
	var key := hash([path, nodes.hash()])
	if key == _path_is:
		return _path_sums
	_path_is = key
	_path_sums = {}
	_path_taught = {}
	var effects: Array = Content.path(path)["base"].duplicate()
	for data: Dictionary in Content.path(path)["nodes"]:
		if nodes.has(data["id"]):
			effects.append_array(data["effects"])
	for effect: Dictionary in effects:
		var stat_ := String(effect["stat"])
		if effect["op"] == "skill":
			_path_taught[stat_] = true
			continue
		var sum: Vector2 = _path_sums.get(stat_, Vector2(0.0, 1.0))
		if effect["op"] == "mult":
			sum.y *= float(effect["value"])
		else:
			sum.x += float(effect["value"])
		_path_sums[stat_] = sum
	return _path_sums


## Whether he learnt this skill on any path, walking on it now or not.
func ever_learnt(id: String) -> bool:
	return has_node_bought(Content.teacher(id))


# ------------------------------------------------------ what the world is like

## None, one or two of data/traits.json, always the same for the same world.
func world_traits(which: int = -1) -> Array[Dictionary]:
	var w := world if which < 0 else which
	var all: Array = Content.traits["traits"]
	var found: Array[Dictionary] = []
	if w > 1:
		found.append(all[(w - 2) % all.size()])
	if w >= int(Content.traits["two_from"]):
		found.append(all[(w - 2 + int(Content.traits["second_step"])) % all.size()])
	return found


# ------------------------------------------------------------------- artifacts

func gain_shards(amount: int, at: float = 0.0) -> void:
	if amount <= 0:
		return
	shards += amount
	bump("shards", amount)
	EventBus.shards_gained.emit(amount, at)


## How many he can wear at once.
func most_worn() -> int:
	return int(Content.artifact_rules["worn"]) + int(counter_of("ascensions") > 0.0)


## What it costs to make `id`, or to make it better; INF if it is as good as can be.
func artifact_cost(id: String) -> float:
	var rules := Content.artifact_rules
	var l := int(artifacts.get(id, 0))
	if l == 0:
		return float(rules["make_first"]) + float(rules["make_more"]) * artifacts.size()
	var most := int(Content.artifact(id)["most"])
	return INF if most > 0 and l >= most else roundf(float(rules["level_first"]) * pow(l, float(rules["level_climb"])))


func raise_artifact(id: String) -> bool:
	if Content.artifact(id).is_empty() or shards < artifact_cost(id):
		return false
	shards -= int(artifact_cost(id))
	artifacts[id] = int(artifacts.get(id, 0)) + 1
	if artifacts[id] == 1 and worn.size() < most_worn():
		worn.append(id)
	recompute()
	EventBus.artifacts_changed.emit()
	return true


## On or off. With no room left the one he has worn longest makes way.
func wear_artifact(id: String) -> void:
	if worn.has(id):
		worn.erase(id)
	elif artifacts.has(id):
		while worn.size() >= most_worn():
			worn.pop_front()
		worn.append(id)
	recompute()
	EventBus.artifacts_changed.emit()


func medal_count() -> int:
	var sum := 0
	for id: String in medals:
		sum += int(medals[id])
	return sum


# ------------------------------------------------------------------- bazaar

## Some get dearer with every one he has had.
func good_cost(good: Dictionary) -> int:
	return int(good["cost"]) + int(good.get("climb", 0)) * (Automator.bought if good["id"] == "cog" else 0)


func buy_good(id: String) -> bool:
	for good: Dictionary in Content.bazaar:
		if good["id"] != id:
			continue
		if not spend_stardust(good_cost(good)):
			return false
		match id:
			"gold_potion", "xp_potion":
				potions[id] = float(potions.get(id, 0.0)) + float(good["seconds"])
			"hourglass":
				var rate := income(float(good["hours"]) * 3600.0)
				gain_gold(rate[0], "bazaar")
				gain_xp(rate[1])
			"chests":
				chest_party += int(good["count"])
			"forget":
				forget_tree()
			"cog":
				Automator.bought += 1
		EventBus.bazaar_bought.emit(id)
		EventBus.stats_changed.emit()
		return true
	return false


# --------------------------------------------------- ascending, transcending

## Embers for having come so far, to ascend with now or at `depth` stages.
func embers_for(depth: int = -1) -> float:
	var far := deepest if depth < 0 else depth
	if far < STAGES:
		return 0.0
	return floorf(Content.number("ember_first", 10.0)
		* pow(Content.number("ember_growth", 4.0), (far - STAGES) / float(STAGES)) * stat("embers"))


## The furthest he has ever been, all worlds added up; ascending takes nothing from it.
func furthest() -> int:
	return maxi(maxi(deepest, int(counter_of("furthest"))), int(counter_of("most_crowns")) * STAGES)


func can_ascend() -> bool:
	return deepest >= STAGES


func ascend() -> float:
	if not can_ascend():
		return 0.0
	var won := embers_for()
	embers += won
	embers_ever += won
	bump("ascensions")
	crowns = 0
	counters["furthest"] = furthest()
	deepest = 0
	auto_advance = true
	enter_world(1)
	EventBus.ascended.emit(won)
	return won


## Suns he would have if he let go of everything now, those he had included.
func suns_for(all_embers: float) -> int:
	return floori(Content.number("sun_share", 5.0)
		* log(1.0 + all_embers / Content.number("sun_first", 100.0)) / log(10.0))


## What it would bring. The Embers of ascending now are counted in.
func suns_due() -> int:
	return maxi(suns_for(embers_ever + embers_for()) - int(counter_of("suns")), 0)


func can_transcend() -> bool:
	return deepest >= int(Content.number("transcend_from", 400.0)) and suns_due() > 0


func transcend() -> int:
	if not can_transcend():
		return 0
	var won := suns_due()
	embers_ever += embers_for()
	suns += won
	bump("suns", won)
	bump("transcensions")
	embers = 0.0
	guardians.clear()
	crowns = 0
	counters["furthest"] = furthest()
	deepest = 0
	auto_advance = true
	enter_world(1)
	EventBus.transcended.emit(won)
	return won


func spirit_level(id: String) -> int:
	return int(guardians.get(id, elders.get(id, 0)))


func is_elder(id: String) -> bool:
	return Content.elders.has(Content.spirit(id))


## What the next level of a guardian or an elder takes.
func spirit_cost(id: String, at_level: int = -1) -> float:
	var one := Content.spirit(id)
	var l := spirit_level(id) if at_level < 0 else at_level
	if one.is_empty() or one.has("most") and l >= int(one["most"]):
		return INF
	var cost := float(one["base"]) * pow(float(one["grow"]), l) * pow(l + 1.0, float(one["climb"]))
	return maxf(floorf(cost * (1.0 if is_elder(id) else stat("guardian_cost"))), 1.0)


const ONE_BY_ONE := 200


## `count` levels together, or with 0 as many as he can pay: {"count", "cost"}.
func spirit_many(id: String, count: int) -> Dictionary:
	var purse := float(suns) if is_elder(id) else embers
	var total := 0.0
	var done := 0
	var from := spirit_level(id)
	while done < (count if count > 0 else ONE_BY_ONE):
		var next := spirit_cost(id, from + done)
		if is_inf(next) or count == 0 and total + next > purse:
			break
		total += next
		done += 1
	if count == 0 and done == ONE_BY_ONE:
		var more := _spirit_sweep(id, from + done, purse - total)
		done += int(more["count"])
		total += float(more["cost"])
	return {"count": done, "cost": total}


## Late in the game he pays for tens of thousands of levels at once: too many to
## add up one by one. A price that only climbs as (level + 1) ^ p has a sum that
## can be written down; one that also grows by a factor never gets that far.
func _spirit_sweep(id: String, from: int, purse: float) -> Dictionary:
	var one := Content.spirit(id)
	if one.has("most") or float(one["grow"]) != 1.0:
		return {"count": 0, "cost": 0.0}
	var p := float(one["climb"])
	var each := float(one["base"]) * (1.0 if is_elder(id) else stat("guardian_cost"))
	var before := _sum_of_powers(from, p)
	var low := 0
	var high := 1
	while high < 1000000000 and each * (_sum_of_powers(from + high, p) - before) <= purse:
		low = high
		high *= 2
	while high - low > 1:
		var middle := floori((low + high) * 0.5)
		if each * (_sum_of_powers(from + middle, p) - before) <= purse:
			low = middle
		else:
			high = middle
	return {"count": low, "cost": minf(each * (_sum_of_powers(from + low, p) - before), purse)}


## 1^p + 2^p + ... + n^p, near enough for any n that is not tiny.
static func _sum_of_powers(n: int, p: float) -> float:
	var x := float(n)
	return pow(x, p + 1.0) / (p + 1.0) + pow(x, p) * 0.5 + p * pow(x, p - 1.0) / 12.0


func raise_spirit(id: String, count: int = 1) -> bool:
	var deal := spirit_many(id, count)
	var many := int(deal["count"])
	var cost := float(deal["cost"])
	if many <= 0 or cost > (float(suns) if is_elder(id) else embers):
		return false
	if is_elder(id):
		suns -= int(cost)
		elders[id] = spirit_level(id) + many
	else:
		embers -= cost
		guardians[id] = spirit_level(id) + many
	bump("spirits_raised", many)
	recompute()
	return true


# ------------------------------------------------------------------- worlds

func is_boss_stage(which: int = -1) -> bool:
	return (stage if which < 0 else which) % BOSS_EVERY == 0


## Into `which`, with empty pockets.
func enter_world(which: int) -> void:
	world = clampi(which, 1, crowns + 1)
	stage = 1
	best_stage = 1
	kills = 0
	gold = 0.0
	gear.clear()
	gear_count = 0
	cooldowns.clear()
	active.clear()
	heavy_hits = 0
	titan_hits = 0
	soul_hits = 0
	rage = 0.0
	_income.clear()
	_remembered = PackedFloat64Array([0.0, 0.0])
	recompute()
	energy = stat("energy_max")
	mana = stat("mana_max")
	restock(true)
	EventBus.world_entered.emit(world)
	EventBus.stage_changed.emit(stage)


## Index into ZoneManager.zones for a stage of this world: five lands each.
func land_of(which: int = -1) -> int:
	var s := stage if which < 0 else which
	var order: Array = Content.balance.get("world_lands", [[0, 1, 2, 3, 4]])
	var lands: Array = order[(world - 1) % order.size()]
	return int(lands[clampi((s - 1) * lands.size() / STAGES, 0, lands.size() - 1)])


# ------------------------------------------------------------------- saving

func reset_all() -> void:
	Clan.reset_all()
	level = 1
	xp = 0.0
	head_start = 0
	stardust = 0
	nodes.clear()
	crowns = 0
	counters.clear()
	play_time = 0.0
	Automator.reset_all()
	auto_advance = true
	potions.clear()
	chest_party = 0
	last_skill = ""
	deepest = 0
	embers = 0.0
	embers_ever = 0.0
	guardians.clear()
	suns = 0
	elders.clear()
	_no_ways()
	enter_world(1)


func _no_ways() -> void:
	path = ""
	path_gift = 0
	path_face = true
	shards = 0
	artifacts = {}
	worn.clear()
	medals = {}
	tree_plans = [[], [], []]
	tree_plan = 0
	plan_on = true


func to_dict() -> Dictionary:
	var rate := income()
	return {
		"level": level, "xp": xp, "head_start": head_start, "stardust": stardust, "nodes": nodes,
		"crowns": crowns, "counters": counters, "play_time": play_time,
		"automator": Automator.to_dict(),
		"auto_advance": auto_advance, "world": world, "stage": stage,
		"best_stage": best_stage, "kills": kills, "gold": gold, "gear": gear,
		"gear_count": gear_count, "offers": offers, "cooldowns": cooldowns,
		"potions": potions, "chest_party": chest_party, "energy": energy, "mana": mana,
		"income": [rate[0], rate[1]], "deepest": deepest, "embers": embers,
		"embers_ever": embers_ever, "guardians": guardians, "suns": suns, "elders": elders,
		"path": path, "path_gift": path_gift, "path_face": path_face, "shards": shards,
		"artifacts": artifacts, "worn": worn, "medals": medals,
		"tree_plans": tree_plans, "tree_plan": tree_plan, "plan_on": plan_on,
	}


func from_dict(data: Dictionary) -> void:
	level = maxi(1, int(data.get("level", 1)))
	xp = maxf(0.0, float(data.get("xp", 0.0)))
	head_start = clampi(int(data.get("head_start", 0)), 0, level - 1)
	if not data.has("head_start"):
		_from_cheaper_days(1.09 if data.has("embers") else 1.13)
	stardust = maxi(0, int(data.get("stardust", 0)))
	nodes.clear()
	for id: String in _dict(data, "nodes"):
		if not Content.tree_node(id).is_empty() and not id.begins_with("au_"):
			nodes[id] = int(data["nodes"][id])
	crowns = maxi(0, int(data.get("crowns", 0)))
	embers = maxf(0.0, float(data.get("embers", 0.0)))
	embers_ever = maxf(embers, float(data.get("embers_ever", 0.0)))
	suns = maxi(0, int(data.get("suns", 0)))
	guardians.clear()
	elders.clear()
	for id: String in _dict(data, "guardians"):
		if not Content.spirit(id).is_empty():
			guardians[id] = maxi(int(data["guardians"][id]), 0)
	for id: String in _dict(data, "elders"):
		if not Content.spirit(id).is_empty():
			elders[id] = maxi(int(data["elders"][id]), 0)
	counters = _dict(data, "counters").duplicate()
	_read_ways(data)
	play_time = maxf(0.0, float(data.get("play_time", 0.0)))
	auto_advance = bool(data.get("auto_advance", true))
	world = clampi(int(data.get("world", 1)), 1, crowns + 1)
	best_stage = clampi(int(data.get("best_stage", 1)), 1, STAGES)
	stage = clampi(int(data.get("stage", 1)), 1, best_stage)
	kills = maxi(0, int(data.get("kills", 0)))
	# A save from before there was such a thing is as deep as its worlds.
	deepest = maxi(int(data.get("deepest", 0)), crowns * STAGES)
	gold = maxf(0.0, float(data.get("gold", 0.0)))
	gear.clear()
	for slot_id: String in _dict(data, "gear"):
		if not Content.slot(slot_id).is_empty():
			gear[slot_id] = data["gear"][slot_id]
	gear_count = maxi(gear.size(), int(data.get("gear_count", 0)))
	offers.clear()
	for one: Variant in data.get("offers", []):
		if typeof(one) == TYPE_DICTIONARY:
			offers.append(one)
	cooldowns = _dict(data, "cooldowns").duplicate()
	potions = _dict(data, "potions").duplicate()
	chest_party = maxi(0, int(data.get("chest_party", 0)))
	active.clear()
	heavy_hits = 0
	titan_hits = 0
	soul_hits = 0
	rage = 0.0
	_income.clear()
	var rate: Array = data.get("income", [0.0, 0.0])
	_remembered = PackedFloat64Array([0.0, 0.0])
	for i in mini(rate.size(), 2):  # 1.6.0 could write "infinite" here.
		_remembered[i] = float(rate[i]) if is_finite(float(rate[i])) else 0.0
	recompute()
	Automator.from_dict(data)
	energy = clampf(float(data.get("energy", 100.0)), 0.0, stat("energy_max"))
	mana = clampf(float(data.get("mana", 100.0)), 0.0, stat("mana_max"))
	restock(offers.size() != 3)


## His path, his artifacts, his medals and his plans. Nothing is taken on trust:
## a save can come out of a file.
func _read_ways(data: Dictionary) -> void:
	_no_ways()
	path = str(data.get("path", ""))
	if Content.path(path).is_empty():
		path = ""
	path_gift = clampi(int(data.get("path_gift", 0)), 0, 26 * 4)
	if data.has("path_nodes"):
		_from_path_page(_dict(data, "path_nodes"))
	elif not path.is_empty() and not has_path(path):
		path = ""
	path_face = bool(data.get("path_face", true))
	shards = maxi(int(data.get("shards", 0)), 0)
	for id: String in _dict(data, "artifacts"):
		var most := int(Content.artifact(id).get("most", -1))
		if most >= 0 and int(data["artifacts"][id]) > 0:
			artifacts[id] = mini(int(data["artifacts"][id]), most if most > 0 else 1000000)
	var on: Variant = data.get("worn", [])
	if typeof(on) == TYPE_ARRAY:
		for id: Variant in on:
			if id is String and artifacts.has(id) and not worn.has(id) and worn.size() < most_worn():
				worn.append(id)
	for id: String in _dict(data, "medals"):
		if not Content.trial(id).is_empty():
			medals[id] = clampi(int(data["medals"][id]), 0, 1000)
	var lists: Variant = data.get("tree_plans", [])
	if typeof(lists) == TYPE_ARRAY:
		for i in mini((lists as Array).size(), tree_plans.size()):
			if typeof(lists[i]) == TYPE_ARRAY:
				for id: Variant in lists[i]:
					if id is String and not tree_plans[i].has(id) and not id.begins_with("au_") \
							and not Content.tree_node(id).is_empty():
						tree_plans[i].append(id)
	tree_plan = clampi(int(data.get("tree_plan", 0)), 0, tree_plans.size() - 1)
	plan_on = bool(data.get("plan_on", true))


## In 1.8.0 the paths had a page to themselves, and steps of their own to take on
## each. He keeps them all, and nothing that he learnt elsewhere is paid for twice.
func _from_path_page(old: Dictionary) -> void:
	var many := 0
	for data: Dictionary in Content.paths:
		var id := String(data["id"])
		var found: Dictionary = _dict(old, id)
		var here: Array = data["nodes"].filter(func(n: Dictionary) -> bool: return found.has(n["id"]))
		if here.is_empty() and id != path:
			continue
		nodes[gate(id)] = 1
		for node: Dictionary in here:
			nodes[node["id"]] = 1
		many += here.size() + 1
	path_gift = maxi(many - path_points_ever(), 0)


func _dict(data: Dictionary, key: String) -> Dictionary:
	var found: Variant = data.get(key, {})
	return found if typeof(found) == TYPE_DICTIONARY else {}
