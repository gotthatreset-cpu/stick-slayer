class_name Planner
extends RefCounted
## Plans for the skill tree: lists of stars in the order he is to learn them. The
## one he follows spends his points as they come. Hero keeps them (tree_plans).

const PLANS := 3
const MARK := "STARS1:"
## Ready-made ones: what each way is after, and how much a star with it is worth.
const WANTS := {
	"skills": {"name": "Skills first", "words": "The nearest way past every large star.", "stats": []},
	"damage": {"name": "All for damage", "words": "Harder blows, critical hits and speed.",
		"stats": ["damage", "crit_chance", "crit_damage", "haste", "boss_damage", "double_hit", "first_blow", "finish"]},
	"tapping": {"name": "For busy fingers", "words": "Stronger taps, more energy, quicker skills.",
		"stats": ["click", "energy_max", "energy_regen", "energy_hit", "tap_cost", "flurry_hits", "flurry_power",
			"storm_rate", "storm_power", "cooldown", "kill_energy"]},
	"wealth": {"name": "Gold and wisdom", "words": "Gold, experience, chests and cheaper gear.",
		"stats": ["gold", "xp", "treasure_chance", "treasure_gold", "gear_cost", "elite_gold", "elite_chance", "boss_gold", "points"]},
}


static func current() -> Array:
	return Hero.tree_plans[Hero.tree_plan]


## The first of the plan he has not learnt, or "".
static func next(kind: String = "") -> String:
	for id: String in current():
		if id.begins_with(kind) and not Hero.has_node_bought(id):
			return id
	return ""


static func to_go() -> int:
	return current().filter(func(id: String) -> bool: return not Hero.has_node_bought(id)).size()


## Spend what there is on it. True if he learnt anything.
static func follow() -> bool:
	if not Hero.plan_on or current().is_empty():
		return false
	var learnt := 0
	while true:
		var id := next()
		if not id.is_empty() and Hero.points_for(id) <= 0 and Hero.path_points() > 0:
			id = next("pa_")  # These points would only lie about until he gets there.
		if id.is_empty() or Hero.points_for(id) <= 0:
			break
		if not Hero.can_buy_node(id):
			# Its way in is gone, after forgetting or by a plan from elsewhere: mend it.
			var way := way_to(id, Hero.nodes)
			if way.is_empty() or not Hero.buy_node(way[0]):
				break
		elif not Hero.buy_node(id):
			break
		learnt += 1
	return learnt > 0


## Put a star at the end of the plan, with all that is needed to get to it; or
## take it out again, with all that hangs on it.
static func toggle(id: String) -> int:
	var plan := current()
	if plan.has(id):
		plan.erase(id)
		return -1 - _prune()
	if Hero.has_node_bought(id) or String(Content.tree_node(id).get("needs", "")) == "all":
		return 0
	var have := Hero.nodes.duplicate()
	for one: String in plan:
		have[one] = 1
	var way := way_to(id, have)
	plan.append_array(way)
	return way.size()


## Those that cannot be got to any more go too.
static func _prune() -> int:
	var plan := current()
	var kept: Array = []
	var have := Hero.nodes.duplicate()
	var going := true
	while going:
		going = false
		for id: String in plan:
			if have.has(id) and not Hero.nodes.has(id):
				continue
			if have.has(id) or _touches(id, have):
				have[id] = 1
				kept.append(id)
				going = true
		plan = plan.filter(func(id: String) -> bool: return not kept.has(id))
	var gone := plan.size()
	Hero.tree_plans[Hero.tree_plan] = kept
	return gone


static func _touches(id: String, have: Dictionary) -> bool:
	var data := Content.tree_node(id)
	if data.get("start", false):
		return true
	for next_: String in data["links"]:
		if have.has(next_):
			return true
	return false


## The shortest way to `id` from what is in `have`, `id` last; empty if there is none.
static func way_to(id: String, have: Dictionary) -> Array[String]:
	var from := {}
	var queue: Array[String] = []
	for one: Dictionary in Content.whole_tree:
		var at := String(one["id"])
		if have.has(at):
			from[at] = "."
			queue.append(at)
	for one: Dictionary in Content.whole_tree:
		if one.get("start", false) and not from.has(one["id"]):
			from[one["id"]] = ""
			queue.append(String(one["id"]))
	return _walk(queue, from, func(at: String) -> bool: return at == id)


static func _walk(queue: Array[String], from: Dictionary, is_it: Callable) -> Array[String]:
	var way: Array[String] = []
	var k := 0
	while k < queue.size():
		var at := queue[k]
		k += 1
		if from[at] != "." and is_it.call(at):
			while at != "" and from[at] != ".":
				way.append(at)
				at = String(from[at])
			way.reverse()
			return way
		for next_: String in Content.tree_node(at)["links"]:
			if not from.has(next_):
				from[next_] = at
				queue.append(next_)
	return way


## A plan of the whole tree after one of WANTS: always on to the nearest star that
## has what is wanted, the large ones that teach a skill before all else.
static func ready_made(which: String) -> Array:
	var stats: Array = WANTS[which]["stats"]
	var have := Hero.nodes.duplicate()
	var plan: Array = []
	var good := {}
	for data: Dictionary in Content.whole_tree:
		if data.get("repeats", false) or data.get("path", Hero.path) != Hero.path:
			continue  # Of the paths only his own.
		for effect: Dictionary in data["effects"]:
			if effect["op"] == "skill":
				good[data["id"]] = 2
			elif stats.is_empty() and data["big"] or stats.has(effect["stat"]):
				good[data["id"]] = maxi(int(good.get(data["id"], 0)), 1)
	for level_: int in [2, 1]:
		while true:
			var from := {}
			var queue: Array[String] = []
			for id: String in have:
				from[id] = "."
				queue.append(id)
			for data: Dictionary in Content.whole_tree:
				if data.get("start", false) and not from.has(data["id"]):
					from[data["id"]] = ""
					queue.append(String(data["id"]))
			var way := _walk(queue, from, func(at: String) -> bool: return int(good.get(at, 0)) >= level_)
			if way.is_empty():
				break
			for id: String in way:
				have[id] = 1
			plan.append_array(way)
	return plan


# --------------------------------------------------------- as a line of text

## Short enough to be sent to somebody: two letters for every star.
static func as_text(plan: Array) -> String:
	var bytes := PackedByteArray()
	var places := _places()
	for id: String in plan:
		if places.has(id):
			bytes.append(int(places[id]) >> 8)
			bytes.append(int(places[id]) & 255)
	return MARK + Marshalls.raw_to_base64(bytes.compress(FileAccess.COMPRESSION_DEFLATE)) + ":%d" % bytes.size()


## The plan in it, or empty if there is none. Whatever people paste comes in here.
static func from_text(text: String) -> Array:
	text = text.strip_edges()
	var at := text.find(MARK)
	if at < 0 or text.length() > 20000:
		return []
	var parts := text.substr(at + MARK.length()).get_slice("\n", 0).split(":")
	if parts.size() != 2 or not parts[1].strip_edges().is_valid_int():
		return []
	var many := parts[1].to_int()
	if many <= 0 or many % 2 != 0 or many > Content.whole_tree.size() * 2:
		return []
	for i in parts[0].length():
		if not "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/=".contains(parts[0][i]):
			return []
	if parts[0].length() % 4 != 0:
		return []
	var bytes := Marshalls.base64_to_raw(parts[0]).decompress(many, FileAccess.COMPRESSION_DEFLATE)
	var plan: Array = []
	if bytes.size() != many:
		return plan
	for k in range(0, many, 2):
		var place := bytes[k] * 256 + bytes[k + 1]
		if place < Content.whole_tree.size():
			var id := String(Content.whole_tree[place]["id"])
			if not plan.has(id) and not Content.whole_tree[place].get("repeats", false):
				plan.append(id)
	return plan


static func _places() -> Dictionary:
	var places := {}
	for i in Content.whole_tree.size():
		places[Content.whole_tree[i]["id"]] = i
	return places
