class_name Trial
extends RefCounted
## A timed challenge: the fight as it is, but with monsters of its own, against
## the clock, for a medal. Battle has one while he is at it. See data/trials.json.

const READY := 1.2

var id: String = ""
var data: Dictionary = {}
var battle: Battle
var rank: int = 0
## What he has to do without: "skills", "taps", "rest", or "".
var no: String = ""
var clock: float = 0.0
var kills: int = 0
var over: bool = false
## What he has won with it: 0 nothing, 1 bronze, 2 silver, 3 gold; and what is new.
var medal: int = 0
var won: Dictionary = {}
var kills_before: int = 0

var _strength: float = 1.0
var _made: int = 0
var _was: Array = []


func _init(new_battle: Battle, new_id: String) -> void:
	battle = new_battle
	id = new_id
	data = Content.trial(id)
	no = String(data.get("no", ""))
	rank = rank_of(id)
	_was = [Hero.energy, Hero.mana, Hero.cooldowns.duplicate(), Hero.active.duplicate(), Hero.heavy_hits,
		Hero.titan_hits, Hero.last_skill]
	Hero.cooldowns.clear()
	Hero.active.clear()
	Hero.heavy_hits = 0
	Hero.titan_hits = 0
	Hero.soul_hits = 0
	Hero.rage = 0.0
	Hero.energy = Hero.stat("energy_max")
	Hero.mana = Hero.stat("mana_max")
	_strength = strength() * (Hero.stat("boss_damage") * _tough() if by_time() else 1.0)
	clock = -READY
	EventBus.stats_changed.emit()


## All he can do in a second: his own swings and a finger's, with ordinary luck.
static func strength() -> float:
	var luck := 1.0 + Hero.stat("crit_chance") * (Hero.stat("crit_damage") - 1.0)
	return Hero.damage_per_second() + Hero.click_damage() * luck * float(Content.trial_rules["taps"])


## What his path is worth against one large one, which his damage per second does not say.
static func _tough() -> float:
	var ends: Array = Content.trial_rules["paths"][Hero.path]["tough"]
	return lerpf(ends[0], ends[1], Hero.path_steps(Hero.path) / 25.0)


static func rank_of(which: String) -> int:
	@warning_ignore("integer_division")
	return int(Hero.medals.get(which, 0)) / 3


## Bronze, silver and gold he has at the rank he is at now, 0 to 2.
static func has_at(which: String) -> int:
	return int(Hero.medals.get(which, 0)) % 3


static func is_open() -> bool:
	return Hero.counter_of("most_crowns") >= 1.0 or Hero.best_stage > int(Content.trial_rules["opens_at"]) \
		or Hero.medal_count() > 0


func by_time() -> bool:
	return data["goal"] == "time"


func left() -> float:
	return clampf(float(data["seconds"]) - maxf(clock, 0.0), 0.0, float(data["seconds"]))


## What a medal takes: so many of them, or so many seconds.
func takes(which: int) -> int:
	return needs(data, which)


## The same for one he is not at. Some paths get about faster than others.
static func needs(of: Dictionary, which: int) -> int:
	var many := float(of["medals"][which - 1])
	return roundi(many if of["goal"] == "time" else many * float(Content.trial_rules["paths"][Hero.path]["pace"]))


## The best he can still get, or has already.
func in_sight() -> int:
	if not by_time():
		return (1 if kills >= takes(1) else 0) + (1 if kills >= takes(2) else 0) + (1 if kills >= takes(3) else 0)
	for m: int in [3, 2, 1]:
		if clock <= takes(m):
			return m
	return 0


func tick(delta: float) -> void:
	if over:
		return
	clock += delta
	if clock >= float(data["seconds"]):
		_end(in_sight() if not by_time() else 0)


func fell() -> void:
	if over:
		return
	kills += 1
	if by_time():
		if kills >= int(data["count"]):
			_end(in_sight())
	elif kills >= takes(3):
		_end(3)


## More of them, in line.
func fill() -> void:
	if over:
		return
	while battle.monsters.size() < Battle.AHEAD and (not by_time() or _made < int(data["count"])):
		battle.monsters.append(_make())
		EventBus.monster_spawned.emit(battle.monsters.back())


func _make() -> Monster:
	var one := Monster.new()
	battle._next_id += 1
	one.id = battle._next_id
	one.stage = Hero.stage
	one.dice = battle.roll()
	var gap := Battle.SPACING * (1.35 if by_time() else 0.8)
	one.at = battle.at + Battle.FIRST_GAP if battle.monsters.is_empty() else battle.monsters.back().at + gap
	var here: Dictionary = Content.lands.get(String(ZoneManager.zone(Hero.land_of()).get("id", "meadow")), {})
	var kinds: Array = here.get("bosses" if by_time() else "monsters", ["slime"])
	one.kind = String(kinds[_made % kinds.size()])
	one.size = float(data.get("size", 1.0))
	one.boss = by_time()
	one.max_hp = _strength * float(data["foe"]) * pow(float(data.get("grow", 1.0)), _made) \
		* pow(float(Content.trial_rules["rank"]), rank)
	one.hp = one.max_hp
	_made += 1
	return one


func _end(with: int) -> void:
	over = true
	medal = with
	battle.monsters.clear()
	var had := has_at(id)
	won = {"shards": 0, "stardust": 0, "new": 0}
	for m in range(had + 1, with + 1):
		won["new"] = int(won["new"]) + 1
		won["shards"] = int(won["shards"]) + int(Content.trial_rules["shards"][m - 1]) * (1 + rank)
		won["stardust"] = int(won["stardust"]) + int(Content.trial_rules["stardust"][m - 1])
	if int(won["new"]) > 0:
		Hero.medals[id] = int(Hero.medals.get(id, 0)) + int(won["new"])
		Hero.bump("medals", int(won["new"]))
		if with == 3:
			Hero.bump("gold_medals")
	Hero.bump("trials")
	Hero.recompute()
	Hero.gain_shards(int(won["shards"]), battle.at)
	Hero.gain_stardust(int(won["stardust"]), "trial", battle.at)
	EventBus.trial_over.emit(id, with, int(won["new"]) > 0)


## His own fuel, his own waiting times, as they were before.
func leave() -> void:
	Hero.active = _was[3]
	Hero.cooldowns = _was[2]
	Hero.heavy_hits = _was[4]
	Hero.titan_hits = _was[5]
	Hero.last_skill = _was[6]
	Hero.recompute()
	Hero.energy = minf(_was[0], Hero.stat("energy_max"))
	Hero.mana = minf(_was[1], Hero.stat("mana_max"))
	EventBus.stats_changed.emit()
