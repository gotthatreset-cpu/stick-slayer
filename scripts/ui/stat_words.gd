class_name StatWords
extends RefCounted
## Plain words for every number Hero.stat() knows, and for where it comes
## from. One place, so that the Gear page, the tree and the Stats page never
## call one thing by two names.

## key -> [what it is called, how it is written]. "percent" is a share or a
## change, "times" a multiplier, "number" a plain one, "rate" so much a second,
## "seconds" a length of time.
const WORDS := {
	"damage": ["damage", "times"],
	"click": ["of a swing per tap", "percent"],
	"crit_chance": ["critical chance", "percent"],
	"crit_damage": ["critical damage", "times"],
	"haste": ["attack speed", "times"],
	"gold": ["gold", "times"],
	"xp": ["experience", "times"],
	"boss_damage": ["boss damage", "times"],
	"boss_time": ["seconds for bosses", "seconds"],
	"energy_max": ["energy", "number"],
	"energy_hit": ["energy per hit", "number"],
	"energy_regen": ["energy per second", "rate"],
	"mana_max": ["mana", "number"],
	"mana_regen": ["mana per second", "rate"],
	"run_speed": ["running speed", "times"],
	"treasure_chance": ["chest chance", "percent"],
	"treasure_gold": ["chest gold", "times"],
	"elite_gold": ["dread monster gold", "times"],
	"gear_cost": ["price of gear", "percent"],
	"cooldown": ["waiting for skills", "percent"],
	"flurry_hits": ["more blows in Flurry", "number"],
	"heavy_hits": ["more hits with Heavy Hands", "number"],
	"heavy_power": ["power of Heavy Hands", "number"],
	"storm_rate": ["more strikes a second in Blade Storm", "number"],
	"storm_cost": ["energy a second for Blade Storm", "number"],
	"titan_power": ["power of Titan Strike", "number"],
	"cry_power": ["power of War Cry", "number"],
	"cry_time": ["seconds of War Cry", "seconds"],
	"breath_energy": ["energy from Second Breath", "number"],
	"fortune_time": ["seconds of Fortune", "seconds"],
	"fortune_power": ["power of Fortune", "number"],
	"quick_time": ["seconds of Quickstep", "seconds"],
	"tap_cost": ["energy for a tap", "number"],
	"skill_cost": ["price of skills", "percent"],
	"skill_free": ["chance that a skill is free", "percent"],
	"rush_speed": ["speed of a rush", "number"],
	"rush_gain": ["how soon a rush gets going", "times"],
	"double_hit": ["chance of a double blow", "percent"],
	"first_blow": ["the first blow on a monster", "times"],
	"finish": ["health left at which they fall", "percent"],
	"kills_less": ["fewer monsters in a stage", "number"],
	"boss_hp": ["health of bosses", "percent"],
	"boss_gold": ["boss gold", "times"],
	"elite_chance": ["more dread monsters", "percent"],
	"more_dust": ["more Stardust from new bosses", "number"],
	"offline": ["more while you are away", "percent"],
	"points": ["more skill points", "number"],
	"auto_points": ["Automator points", "number"],
	"embers": ["Embers", "times"],
	"guardian_cost": ["price of guardians", "percent"],
	"flurry_power": ["strength of Flurry", "times"],
	"storm_power": ["strength of Blade Storm", "times"],
	"kill_mana": ["mana for every monster", "number"],
	"kill_energy": ["energy for every monster", "number"],
	"crit_mana": ["mana for every critical hit", "number"],
	"foe_hp": ["health of monsters", "times"],
	"art_power": ["strength of a path's skills", "times"],
}


static func called(key: String) -> String:
	return String((WORDS.get(key, [key.replace("_", " ")]) as Array)[0])


# ---------------------------------------------------------------- numbers

## 0.125 -> "12.5%", 0.3 -> "30%", 4.2 -> "420%".
static func percent(share: float) -> String:
	var hundred := share * 100.0
	if absf(hundred) < 10.0 and absf(hundred - roundf(hundred)) > 0.04:
		return "%.1f%%" % hundred
	if absf(hundred) >= 10000.0:
		return Num.format(hundred, 1) + "%"
	return "%d%%" % roundi(hundred)


## 1.5 -> "1.5", 12.0 -> "12", 0.25 -> "0.25", 1234567 -> "1.23M".
static func number(value: float) -> String:
	if absf(value) >= 1000.0:
		return Num.format(value)
	if absf(value - roundf(value)) < 0.005:
		return str(roundi(value))
	var words := "%.2f" % value if absf(value) < 10.0 else "%.1f" % value
	return words.trim_suffix("0")


## "x1.24", and "x340" once the decimals mean nothing.
static func times(value: float) -> String:
	if value >= 1000.0:
		return "x" + Num.format(value)
	return "x" + ("%d" % roundi(value) if value >= 100.0 else "%.1f" % value if value >= 10.0
		else "%.2f" % value)


static func value(key: String) -> String:
	return written(key, Hero.stat(key))


static func written(key: String, amount: float) -> String:
	match String((WORDS.get(key, ["", "number"]) as Array)[1]):
		"percent":
			return percent(amount)
		"times":
			return times(amount)
		"seconds":
			return "%s s" % number(amount)
	return number(amount)


## What a piece of gear gives besides damage: "+12% gold", "+3 seconds for
## bosses". `short` leaves nothing out; it is the same words, the label only.
static func bonus(id: String, amount: float) -> String:
	var data := Content.bonus(id)
	if data.is_empty():
		return ""
	var much := percent(amount) if String(data.get("show", "")) == "percent" else number(amount)
	return "+%s %s" % [much, String(data.get("label", called(id)))]


## How much better or worse something makes him, as he would say it.
static func change(ratio: float, what: String = "damage") -> String:
	if ratio >= 11.0:
		return "%s times the %s" % [number(roundf(ratio)), what]
	var more := ratio - 1.0
	if absf(more) < 0.0005:
		return "same " + what
	return "%s%s %s" % ["+" if more > 0.0 else "-", percent(absf(more)), what]


## "45 s", "19 min", "1 h 20 min": time left, for reading and not for racing.
static func time_left(seconds: float) -> String:
	if seconds < 60.0:
		return "%d s" % ceili(seconds)
	var minutes := ceili(seconds / 60.0)
	if minutes < 60:
		return "%d min" % minutes
	@warning_ignore("integer_division")
	return "%d h %02d min" % [minutes / 60, minutes % 60]


# --------------------------------------------------------- where it comes from

## What the tree has added to `key`, and what multiplies it.
static func from_tree(key: String) -> Vector2:
	return Hero.tree_sums().get(key, Vector2(0.0, 1.0))


static func from_gear(key: String) -> float:
	var sum := 0.0
	for slot_id: String in Hero.gear:
		var item: Dictionary = Hero.gear[slot_id]
		if String(item.get("bonus", "")) == key:
			sum += float(item["amount"])
	return sum


## What every level he has reached, and every world he has finished, does to
## his damage.
static func from_level() -> float:
	return Hero.level_power()


static func from_crowns() -> float:
	return pow(Content.number("damage_per_crown", 1.5), Hero.crowns)


## "tree +120%, gear +24%", or what he started with if nobody has helped.
static func sources(key: String) -> String:
	var parts: Array[String] = []
	var tree := from_tree(key)
	if not is_zero_approx(tree.x):
		parts.append("tree %s" % _added(key, tree.x))
	if not is_equal_approx(tree.y, 1.0):
		parts.append("tree %s" % (times(tree.y) if tree.y > 1.0
			else "-" + percent(1.0 - tree.y)))
	var gear := from_gear(key)
	if not is_zero_approx(gear):
		parts.append("gear %s" % _added(key, gear))
	var path: Vector2 = Hero.path_sums().get(key, Vector2(0.0, 1.0))
	if not is_zero_approx(path.x):
		parts.append("path %s" % _added(key, path.x))
	if not is_equal_approx(path.y, 1.0):
		parts.append("path %s" % times(path.y))
	for one: Dictionary in Hero.world_traits():
		for effect: Dictionary in one["effects"]:
			if effect["stat"] == key:
				parts.append("%s %s" % [one["name"], times(effect["value"]) if effect["op"] == "mult" else _added(key, effect["value"])])
	for id: String in Hero.worn:
		for effect: Dictionary in Content.artifact(id)["effects"]:
			if effect["stat"] == key:
				parts.append("%s %s" % [Content.artifact(id)["name"], artifact(id, Hero.artifacts[id], true)])
	for id: String in Hero.guardians.keys() + Hero.elders.keys():
		if Content.spirit(id).get("stat", "") == key and Hero.spirit_level(id) > 0:
			parts.append("%s %s" % ["elders" if Hero.is_elder(id) else "guardians", spirit(id, -1, true)])
	if key == "damage":
		if Hero.level > 1:
			parts.append("level %s" % times(from_level()))
		if Hero.crowns > 0:
			parts.append("crowns %s" % times(from_crowns()))
		if Hero.medal_count() > 0:
			parts.append("medals +%d%%" % Hero.medal_count())
	return ", ".join(parts)


## What a guardian or an elder does at a level: the whole sentence, or with
## `short` only the number in it.
static func spirit(id: String, at_level: int = -1, short: bool = false) -> String:
	var one := Content.spirit(id)
	var many := Hero.spirit_level(id) if at_level < 0 else at_level
	var value := float(one["value"])
	var much := ""
	match String(one["op"]):
		"own":
			much = times(1.0 + value * many)
		"mult":
			much = times(pow(value, many)) if value > 1.0 else percent(1.0 - pow(value, many))
		_:
			var how := String((WORDS.get(String(one["stat"]), ["", "number"]) as Array)[1])
			much = percent(value * many) if how in ["times", "percent"] else number(value * many)
	return much if short else String(one["words"]) % much


## What an artifact does at a level: "+16% damage".
static func artifact(id: String, level: int, short: bool = false) -> String:
	var one := Content.artifact(id)
	var effect: Dictionary = one["effects"][0]
	var sum := float(effect["value"]) * level
	var how := String((WORDS.get(String(effect["stat"]), ["", "number"]) as Array)[1])
	var much := ("+" if effect["op"] == "own" else "") + percent(absf(sum)) \
		if effect["op"] == "own" or how in ["times", "percent"] else number(absf(sum))
	return much if short else String(one["words"]) % much


static func _added(key: String, amount: float) -> String:
	var how := String((WORDS.get(key, ["", "number"]) as Array)[1])
	var much := percent(absf(amount)) if how in ["times", "percent"] else number(absf(amount))
	return ("+" if amount > 0.0 else "-") + much


# ----------------------------------------------------------------- the skills

## What a skill does now, with everything the tree has done to it.
static func skill(id: String) -> String:
	match id:
		"flurry":
			return "%d quick blows, one after another." % roundi(_of(id, "hits", "flurry_hits"))
		"heavy":
			return "The next %d hits land %s as hard." % [
				roundi(_of(id, "hits", "heavy_hits")), _times_over(_of(id, "power", "heavy_power"))]
		"storm":
			return ("Taps for you, %s times a second, for %s energy a second. "
				+ "Use it again to stop.") % [
				number(_of(id, "rate", "storm_rate")),
				number(maxf(_of(id, "drain", "storm_cost"), 0.5))]
		"titan":
			return "The next blow is %s times as strong." % number(_of(id, "power", "titan_power"))
		"warcry":
			return "%s the damage for %s seconds." % [
				_first_big(_times_over(_of(id, "power", "cry_power"))), number(_of(id, "seconds", "cry_time"))]
		"breath":
			return "Turns mana into %s energy." % number(_of(id, "power", "breath_energy"))
		"quickstep":
			return "Runs and swings %s as fast for %s seconds." % [
				_times_over(Hero.skill_number(id, "power")), number(_of(id, "seconds", "quick_time"))]
		"fortune":
			return "Everything drops %s times the gold for %s seconds." % [
				number(_of(id, "power", "fortune_power")), number(_of(id, "seconds", "fortune_time"))]
	return art(id)


## The same for the skills of the paths.
static func art(id: String) -> String:
	var ring := Hero.stat("art_power")
	var power := Hero.art(id, "power")
	var hits := roundi(Hero.art(id, "hits"))
	var long := number(Hero.art(id, "seconds"))
	var share := percent(Hero.skill_number(id, "share"))
	match id:
		"slam":
			return "A blow %s times as strong. %s of it runs on to the next %d." % [number(power * ring), share, hits]
		"bolt":
			return "%s seconds long his blows throw lightning: %s more, and half of that on the next one." % [
				long, percent(power * ring)]
		"jolt":
			return "Stunned for %s seconds: a boss's clock stands still, and it takes %s the damage." % [long, _times_over(power)]
		"heart":
			return "%s seconds without paying for taps, and %s the damage." % [long, _times_over(power)]
		"bats":
			return "At the next one at once, with a blow %s times as strong. Up to %d in a row, as long as they fall." % [
				number(power * ring), hits]
		"claws":
			return "%d slashes, and a wound that does %s of a blow a second for %s seconds." % [hits, percent(power * ring), long]
		"feast":
			return "%s the damage for %s seconds, and %s more energy with every blow." % [
				_first_big(_times_over(power)), long, number(Hero.skill_number(id, "gain"))]
		"mist":
			return "Swings %s as fast and runs even faster, for %s seconds." % [_times_over(power), long]
		"rend":
			return "%d blows, each %s times as strong." % [hits, number(power * ring)]
		"pounce":
			return "Leaps at the next one, %s times as strong as a blow." % number(power * ring)
		"howl":
			return "Rage comes three times as fast for %s seconds, and he does %s the damage." % [long, _times_over(power)]
		"moon":
			return "He changes shape at once, for %s seconds." % long
		"raise":
			return "%d followers rise at once." % hits
		"spear":
			return "A throw %s times as strong as a blow, and %s of it for the next %d." % [number(power * ring), share, hits]
		"rally":
			return "His followers strike %s as often for %s seconds." % [_times_over(power), long]
		"burst":
			return "Every follower throws himself at it, %s times as strong as a blow, and is gone." % number(power * ring)
		"reap":
			return "A critical blow for certain, %s times as strong." % number(power * ring)
		"souls":
			return "The next %d hits are critical for certain, and %s stronger." % [hits, percent(power - 1.0)]
		"door":
			return "For %s seconds he does %s the damage, and whoever has less than %s left falls." % [
				long, _times_over(power), percent(Hero.stat("finish") + Hero.art(id, "finish"))]
		"toll":
			return "He counts for %s seconds. Then %s of all he did falls once more." % [long, percent(power)]
	return String(Content.skill(id).get("blurb", ""))


static func _times_over(value: float) -> String:
	return "twice" if is_equal_approx(value, 2.0) else number(value) + " times"


## "Twice", and not "1.5 Times" as capitalize() has it.
static func _first_big(words: String) -> String:
	return words.left(1).to_upper() + words.substr(1)


static func _of(id: String, key: String, stat: String) -> float:
	return Hero.skill_number(id, key) + Hero.stat(stat)


## The node of the tree that teaches `id`, or "" if he was born with it.
static func teacher(id: String) -> String:
	for data: Dictionary in Content.tree:
		for effect: Dictionary in data.get("effects", []):
			if String(effect.get("op", "")) == "skill" and String(effect["stat"]) == id:
				return String(data["id"])
	var art := Content.skill(id)
	return "pa_%s_%s" % [String(art["path"]).left(4), "x"] if art.has("path") else ""
