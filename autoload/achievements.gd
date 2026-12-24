extends Node
## The deeds. Autoloaded as "Achievements", after Hero.
##
## Every one is a number that has reached a mark, so there is no code for any
## of them: read_stat() is the one place that knows how to look a number up,
## and data/achievements.json (written by tools/design/make_deeds.py) is the
## rest. They are for good, and go along from world to world.
##
## They are looked at twice a second and when a boss falls, not whenever
## something changes: to a player that is at once, and to a phone it is free.

const DATA_PATH := "res://data/achievements.json"

const CHECK_INTERVAL := 0.5

var categories: Array[Dictionary] = []
var achievements: Array[Dictionary] = []

var _by_id: Dictionary = {}
var _earned: Dictionary = {}  # id -> unix time earned
var _load_errors: Array[String] = []
## Tests switch it off: a deed pays Stardust, and would do so in the middle of
## counting some.
var auto_check: bool = true

var _timer: float = 0.0
## Set while a load is in progress, so earning an achievement from loaded data
## does not fire a toast for every one at once.
var _quiet: bool = false


func _ready() -> void:
	_load_data()
	EventBus.save_loaded.connect(_on_save_loaded)
	# A boss changes a statistic the moment they happen, and a player who
	# just beat one should not wait half a second to be told.
	EventBus.boss_beaten.connect(func(_s: int, _f: bool) -> void: _auto_check())


func _process(delta: float) -> void:
	_timer += delta
	if _timer < CHECK_INTERVAL:
		return
	_timer = 0.0
	_auto_check()


func _auto_check() -> void:
	if auto_check:
		check_all()


func _on_save_loaded(_was_backup: bool) -> void:
	# Re-check after a load so a save written by an older build, before an
	# achievement existed, awards it rather than leaving it stranded.
	_auto_check()


# ---------------------------------------------------------------- data loading

func _load_data() -> void:
	var file := FileAccess.open(DATA_PATH, FileAccess.READ)
	if file == null:
		_fail("cannot open %s" % DATA_PATH)
		return
	var text := file.get_as_text()
	file.close()

	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		_fail("%s is not a JSON object" % DATA_PATH)
		return
	var root: Dictionary = parsed

	for raw: Variant in root.get("categories", []):
		if typeof(raw) == TYPE_DICTIONARY:
			categories.append(raw)

	var known_categories: Dictionary = {}
	for category: Dictionary in categories:
		known_categories[String(category.get("id", ""))] = true

	for raw: Variant in root.get("achievements", []):
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var data: Dictionary = raw
		var id := String(data.get("id", ""))
		if id.is_empty():
			_fail("achievement with no id")
			continue
		if _by_id.has(id):
			_fail("duplicate achievement id '%s'" % id)
			continue

		data["name"] = String(data.get("name", id))
		data["desc"] = String(data.get("desc", ""))
		data["category"] = String(data.get("category", ""))
		data["stat"] = String(data.get("stat", ""))
		data["at"] = float(data.get("at", 1.0))
		data["hidden"] = bool(data.get("hidden", false))
		if typeof(data.get("reward")) != TYPE_DICTIONARY:
			data["reward"] = {}

		if not known_categories.has(String(data["category"])):
			_fail("achievement '%s' is in unknown category '%s'"
				% [id, data["category"]])
		if String(data["stat"]).is_empty():
			_fail("achievement '%s' names no stat" % id)

		achievements.append(data)
		_by_id[id] = data


func _fail(message: String) -> void:
	_load_errors.append(message)
	push_error("Achievements: %s" % message)


func load_errors() -> Array[String]:
	return _load_errors.duplicate()


# ---------------------------------------------------------- the stat resolver

## A number by name. THE ONE PLACE that knows how. A name nobody knows is 0, so
## that a deed about something since removed is never done rather than breaking
## the game; tools/validate.gd checks that there are none.
func read_stat(stat: String) -> float:
	match stat:
		"level":
			return float(Hero.level)
		"crowns":
			return maxf(Hero.crowns, Hero.counter_of("most_crowns"))
		"play_time":
			return Hero.play_time
		"gear_worn":
			return float(Hero.gear.size())
		"gear_top":
			var top := 0
			for item: Dictionary in Hero.gear.values():
				top = maxi(top, int(item["level"]))
			return float(top)
		"nodes":
			return float(Hero.nodes.size() - int(Hero.nodes.has("mastery")))
		"mastery":
			return float(Hero.nodes.get("mastery", 0))
		"points_saved":
			return float(Hero.skill_points())
		"skills_known":
			return float(Hero.known_skills().size())
		"power":
			return Hero.damage_per_second()
		"kinds_met":
			var met := 0
			for kind: String in Content.monsters:
				met += int(Hero.counters.has("kills_" + kind))
			return float(met)
		"clan_level":
			return float(Clan.level) if Clan.founded else 0.0
		"cosmetics_owned":
			return float(Cosmetics.owned_count())
		"achievements_earned":
			return float(earned_count())
		_:
			# Anything else is something Hero.bump() counts.
			return Hero.counter_of(stat)


## Every name a deed may use, besides kills_<kind>.
func known_stats() -> Array[String]:
	return [
		"level", "crowns", "play_time", "gear_worn", "gear_top", "nodes", "mastery",
		"points_saved", "skills_known", "power", "kinds_met", "cosmetics_owned",
		"achievements_earned",
		"clicks", "crits", "kills", "elites", "treasures", "bosses",
		"bosses_escaped", "best_stage", "gold", "stardust", "gear_levels",
		"gear_bought", "skills", "ascensions", "transcensions", "spirits_raised",
		"clan_level", "clan_dug", "clan_trained", "clan_hunts", "clan_contracts",
		"clan_gods", "clan_wars", "clan_built", "clan_league",
	]


# ------------------------------------------------------------------- queries

func count() -> int:
	return achievements.size()


func definition(id: String) -> Dictionary:
	return _by_id.get(id, {})


func is_earned(id: String) -> bool:
	return _earned.has(id)


func earned_count() -> int:
	return _earned.size()


func earned_at(id: String) -> int:
	return int(_earned.get(id, 0))


func in_category(category_id: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for data: Dictionary in achievements:
		if String(data["category"]) == category_id:
			result.append(data)
	return result


## Progress toward `id` as 0..1. Lets the UI show a bar rather than a blank.
func progress_of(id: String) -> float:
	var data := definition(id)
	if data.is_empty():
		return 0.0
	if is_earned(id):
		return 1.0
	var target := float(data["at"])
	if target <= 0.0:
		return 0.0
	return clampf(read_stat(String(data["stat"])) / target, 0.0, 1.0)


## "340 / 700", in the units of what is counted.
func progress_text(id: String) -> String:
	var data := definition(id)
	if data.is_empty():
		return ""
	var stat := String(data["stat"])
	var have := read_stat(stat)
	var target := float(data["at"])
	have = minf(have, target)
	if stat == "play_time":
		return "%s / %s" % [Num.format_duration(have), Num.format_duration(target)]
	return "%s / %s" % [Num.format(have), Num.format(target)]


## What an achievement says before it is earned. Hidden ones keep their secret.
func display_name(id: String) -> String:
	var data := definition(id)
	if data.is_empty():
		return id
	if bool(data["hidden"]) and not is_earned(id):
		return "???"
	return String(data["name"])


func display_desc(id: String) -> String:
	var data := definition(id)
	if data.is_empty():
		return ""
	if bool(data["hidden"]) and not is_earned(id):
		return "Hidden. You will know it when you do it."
	return String(data["desc"])


## One-line summary of a reward, or "" for none.
func reward_text(id: String) -> String:
	var reward: Dictionary = definition(id).get("reward", {})
	var parts: Array[String] = []
	if reward.has("stardust"):
		parts.append("%d Stardust" % int(reward["stardust"]))
	return "  ".join(parts)


# ------------------------------------------------------------------ checking

## Test every unearned achievement. Cheap; called twice a second.
func check_all() -> void:
	for data: Dictionary in achievements:
		var id := String(data["id"])
		if _earned.has(id):
			continue
		if read_stat(String(data["stat"])) >= float(data["at"]):
			_grant(id, data)


func _grant(id: String, data: Dictionary) -> void:
	_earned[id] = int(Time.get_unix_time_from_system())

	var reward: Dictionary = data["reward"]
	if reward.has("stardust"):
		Hero.gain_stardust(int(reward["stardust"]), "deed")

	if _quiet:
		return
	EventBus.deed_done.emit(
		id, String(data["name"]), String(data["desc"])
	)


# ------------------------------------------------------------- save / load

func to_dict() -> Dictionary:
	return { "earned": _earned }


func from_dict(data: Dictionary) -> void:
	_earned.clear()
	var earned: Variant = data.get("earned", {})
	if typeof(earned) == TYPE_DICTIONARY:
		for key: Variant in (earned as Dictionary):
			var id := String(key)
			if _by_id.has(id):  # dropped since the save was written
				_earned[id] = int((earned as Dictionary)[key])

	# CATCH-UP PASS. Anything the loaded state already qualifies for is granted
	# here - so a save written by a build from before an achievement existed
	# awards it on the next load rather than leaving it stranded forever.
	#
	# Silently: nobody wants sixty of them announced at once for opening the game.
	if not auto_check:
		return
	_quiet = true
	check_all()
	_quiet = false


## For a new game, and for tests.
func reset_all() -> void:
	_earned.clear()
