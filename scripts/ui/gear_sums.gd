class_name GearSums
extends RefCounted
## Sums about gear he has not bought yet: what a piece or a level would do to
## him. Hero decides everything; this only asks "and if?".


## A second of his fighting if `item` were in `slot_id`. The same sum as
## Hero.damage_per_second(), with one piece swapped.
static func fighting_with(slot_id: String, item: Dictionary) -> float:
	var worn: Dictionary = Hero.gear.get(slot_id, {})
	var blow := Hero.gear_damage() - Hero.item_damage(worn) + Hero.item_damage(item)
	var damage := Hero.stat("damage") + _swap("damage", worn, item) \
		* StatWords.from_level() * StatWords.from_crowns()
	var chance := minf(Hero.stat("crit_chance") + _swap("crit_chance", worn, item), 1.0)
	var cruel := Hero.stat("crit_damage") + _swap("crit_damage", worn, item)
	var haste := maxf(Hero.stat("haste") + _swap("haste", worn, item), 0.1)
	return blow * damage * (1.0 + chance * (cruel - 1.0)) * haste


## How many times as strong he would be: 1.0 is no change.
static func ratio_with(slot_id: String, item: Dictionary) -> float:
	var now := fighting_with(slot_id, Hero.gear.get(slot_id, {}))
	return fighting_with(slot_id, item) / maxf(now, 0.0001)


static func _swap(key: String, worn: Dictionary, item: Dictionary) -> float:
	var sum := 0.0
	if String(item.get("bonus", "")) == key:
		sum += float(item["amount"])
	if String(worn.get("bonus", "")) == key:
		sum -= float(worn["amount"])
	return sum


## What `count` more levels add to a piece, before anything multiplies it.
static func levels_give(slot_id: String, count: int) -> float:
	var item: Dictionary = Hero.gear.get(slot_id, {})
	if item.is_empty():
		return 0.0
	var later := item.duplicate()
	later["level"] = int(item["level"]) + count
	return Hero.item_damage(later) - Hero.item_damage(item)


## How many levels to the next one that multiplies.
static func to_jump(slot_id: String) -> int:
	return 10 - int((Hero.gear.get(slot_id, {}) as Dictionary).get("level", 0)) % 10


## The slot whose next level is worth most for its gold, of those he can pay
## for. A level that brings a jump nearer counts for its share of it.
static func best_level() -> String:
	var best := ""
	var most := 0.0
	for slot_id: String in Hero.gear:
		var price := Hero.level_cost(slot_id)
		if price > Hero.gold:
			continue
		var jump := to_jump(slot_id)
		var worth := maxf(levels_give(slot_id, 1) / price,
			levels_give(slot_id, jump) / float(Hero.level_many(slot_id, jump)["cost"]))
		if worth > most:
			most = worth
			best = slot_id
	return best


## The best offer he can pay for that makes him stronger, or -1.
static func best_offer() -> int:
	var best := -1
	var most := 1.0
	if Hero.gold < Hero.offer_cost():
		return best
	for i in Hero.offers.size():
		var ratio := ratio_with(String(Hero.offers[i]["slot"]), Hero.offers[i])
		if ratio > most:
			most = ratio
			best = i
	return best
