class_name PathArts
extends RefCounted
## What only a path can do: its gift, and its four skills. Battle owns one of
## these and asks it at the right moments. Numbers only, like Battle; what can be
## seen of it is told on EventBus.path_did.

## Blows of a kind of their own. They have their strength already, so that Titan
## Strike and Heavy Hands are not used up on them.
const KINDS: Array[String] = ["slam", "quake", "bolt", "bats", "claws", "bleed", "rend", "pounce",
	"dead", "spear", "burst", "reap", "toll"]
## Metres a second when he leaps, or is a swarm of bats.
const DASH := 62.0

var battle: Battle
## Those who follow him: {"id", "kind", "left", "beat", "size"}, the oldest first.
var raised: Array[Dictionary] = []
## Which leap he is in the middle of, or "", and how many more may follow it.
var dash: String = ""
var _dashes: int = 0
var _swings: int = 0
## Blows still to come of a row of them: [kind, how many, how strong, until the next]
var _row: Array = []
## A wound that goes on hurting: the monster, seconds left, damage a second.
var _wound: Array = []
var _wound_beat: float = 0.0
## What The Toll has counted, and whether it is waiting for somebody to fall on.
var _counted: float = 0.0
var _toll_due: float = 0.0
var _quiet: float = 0.0
var _last_id: int = 0


func _init(new_battle: Battle) -> void:
	battle = new_battle


func forget() -> void:
	for one: Dictionary in raised:
		EventBus.path_did.emit("left", one)
	raised.clear()
	dash = ""
	_dashes = 0
	_swings = 0
	_row = []
	_wound = []
	_counted = 0.0
	_toll_due = 0.0


func tick(delta: float) -> void:
	if Hero.path.is_empty():
		return
	match Hero.path:
		"werewolf":
			_quiet += delta
			if _quiet > 2.5 and not Hero.active.has("howl") and not Hero.active.has("beast"):
				Hero.rage = maxf(Hero.rage - 6.0 * delta, 0.0)
		"necromancer":
			_lead(delta)
	if not _row.is_empty():
		_row[3] = float(_row[3]) - delta
		if float(_row[3]) <= 0.0:
			if battle.in_reach() != null:
				_row[3] = 0.09 if _row[0] == "claws" else 0.13
				_row[1] = int(_row[1]) - 1
				if _row[0] == "rend":
					_anger(Hero.skill_number("rend", "rage"))
				_strike(String(_row[0]), float(_row[2]))
			if not _row.is_empty() and int(_row[1]) <= 0:
				_row = []
	if not _wound.is_empty():
		_wound[1] = float(_wound[1]) - delta
		_wound_beat -= delta
		var hurt: Monster = _wound[0]
		if not hurt.alive() or not battle.monsters.has(hurt):
			_wound = []
		elif _wound_beat <= 0.0:
			_wound_beat += 0.5
			var much := float(_wound[2]) * 0.5
			if float(_wound[1]) <= 0.0:
				_wound = []
			battle.hurt(hurt, much, "bleed", false)
	if _toll_due > 0.0 and battle.in_reach() != null:
		var all := _toll_due
		_toll_due = 0.0
		battle.hurt(battle.in_reach(), all, "toll", false)


# --------------------------------------------------------------------- skills

func use(id: String) -> void:
	match id:
		"slam":
			_strike("slam", Hero.art(id, "power"), roundi(Hero.art(id, "hits")), Hero.skill_number(id, "share"))
		"spear":
			_strike("spear", Hero.art(id, "power"), roundi(Hero.art(id, "hits")), Hero.skill_number(id, "share"))
		"bolt", "jolt", "feast", "howl", "door", "mist", "heart", "rally":
			Hero.active[id] = Hero.art(id, "seconds")
		"toll":
			Hero.active[id] = Hero.art(id, "seconds")
			_counted = 0.0
		"bats":
			dash = id
			_dashes = roundi(Hero.art(id, "hits")) - 1
		"pounce":
			dash = id
			_dashes = 0
		"claws":
			_row = ["claws", roundi(Hero.art(id, "hits")), 1.0, 0.0]
			var foe := battle.in_reach()
			if foe != null:
				_wound = [foe, Hero.art(id, "seconds"), Hero.attack_damage() * Hero.art(id, "power") * Hero.stat("art_power")]
				_wound_beat = 0.7
		"rend":
			_row = ["rend", roundi(Hero.art(id, "hits")), Hero.art(id, "power"), 0.0]
		"moon":
			_change(Hero.skill_number(id, "seconds"))
		"raise":
			for _i in roundi(Hero.art(id, "hits")):
				_raise("", roundi(Hero.stat("dead_most") + Hero.art(id, "hits")))
		"burst":
			var many := maxi(raised.size(), 1)
			var back := floori(raised.size() * minf(Hero.stat("burst_back"), 1.0))
			var gone := raised.duplicate()
			while raised.size() > back:
				raised.pop_front()
			EventBus.path_did.emit("burst", {"all": gone, "stay": raised.duplicate()})
			_strike("burst", Hero.art(id, "power") * many)
		"reap":
			var foe := battle.in_reach()
			if foe != null and _strike("reap", Hero.art(id, "power"), 0, 0.0, true):
				Hero.energy = minf(Hero.energy + Hero.skill_cost(id, "energy") * minf(0.5 + Hero.stat("reap_back"), 1.0),
					Hero.stat("energy_max"))
		"souls":
			Hero.soul_hits = roundi(Hero.art(id, "hits"))


## Why a skill of a path would do nothing now, or "": a blow needs somebody to land on.
func needs_foe(id: String) -> bool:
	return id in ["slam", "spear", "claws", "rend", "burst", "reap", "jolt"]


func ended(id: String) -> void:
	match id:
		"toll":
			_toll_due = _counted * Hero.art("toll", "power")
			_counted = 0.0
		"beast":
			Hero.rage = Hero.stat("rage_kept")
			EventBus.path_did.emit("beast", {"on": false})


## One blow of a path's own, and what of it goes on to the ones behind. True if it was
## the last for the one in front.
func _strike(kind: String, power: float, others: int = 0, share: float = 0.0, sure: bool = false) -> bool:
	var foe := battle.in_reach()
	if foe == null:
		return false
	var amount := Hero.attack_damage() * power * Hero.stat("art_power")
	EventBus.path_did.emit("blow", {"kind": kind, "at": foe.at, "others": others})
	battle.land(kind, amount, sure)
	if others > 0:
		battle.spread(foe.at, amount * share, others, kind)
	return not foe.alive()


## He has got there. Another one, if this one fell and there are bats left.
func landed() -> void:
	var id := dash
	dash = ""
	if id == "pounce":
		_anger(Hero.art(id, "rage"))
	if _strike(id, Hero.art(id, "power")) and _dashes > 0:
		_dashes -= 1
		dash = id


# --------------------------------------------------------------------- gifts

## His own swing: the kind it is and what it does. The giant's every fourth is a slam.
func swing() -> void:
	if Hero.path == "frankenstein":
		_swings += 1
		if _swings >= 4 - int(Hero.stat("gift_often")):
			_swings = 0
			_strike("quake", 2.0 * (1.0 + Hero.stat("gift_power")), 1, 0.5 + Hero.stat("gift_share"))
			return
	battle.land("attack", Hero.attack_damage())


## How near the giant's next slam is, 0 to 1.
func to_slam() -> float:
	return _swings / maxf(3.0 - Hero.stat("gift_often"), 1.0)


## Before a blow lands: what the path makes of it. [how many times as strong, surely critical]
func before(foe: Monster, kind: String) -> Array:
	var times := 1.0
	var sure := false
	if Hero.active.has("jolt"):
		times *= Hero.art("jolt", "power")
	if Hero.soul_hits > 0 and kind in ["attack", "click", "flurry", "titan"]:
		Hero.soul_hits -= 1
		times *= Hero.art("souls", "power")
		sure = true
		if Hero.soul_hits == 0:
			EventBus.skill_ended.emit("souls")
	return [times, sure]


## With how much of its health left the next one falls at once.
func finishes(foe: Monster) -> float:
	var share := Hero.stat("finish")
	if Hero.active.has("door"):
		share += Hero.art("door", "finish") * (0.5 if foe.boss else 1.0)
	return share


## After it has landed, `amount` being what it really took.
func after(foe: Monster, amount: float, kind: String) -> void:
	if Hero.active.has("toll"):
		_counted += amount
	match Hero.path:
		"vampire":
			var gain := Hero.stat("gift_energy") + (Hero.skill_number("feast", "gain") if Hero.active.has("feast") else 0.0)
			if kind != "bleed":
				Hero.energy = minf(Hero.energy + gain, Hero.stat("energy_max"))
		"werewolf":
			if kind not in ["storm", "rend"]:
				_anger(Hero.stat("rage_hit"))
		"frankenstein":
			if Hero.active.has("bolt") and kind in ["attack", "click", "flurry", "titan", "quake", "slam"]:
				var spark := Hero.attack_damage() * Hero.art("bolt", "power") * Hero.stat("art_power")
				var where := foe.at
				EventBus.path_did.emit("bolt", {"at": where})
				if foe.alive():
					battle.hurt(foe, spark, "bolt", false)
				battle.spread(where, spark * Hero.skill_number("bolt", "share"), 1, "bolt")


func fell(foe: Monster) -> void:
	if Hero.path == "necromancer" and not foe.boss and not foe.treasure \
			and battle.roll() < Hero.stat("dead_chance"):
		_raise(foe.kind, int(Hero.stat("dead_most")), foe.at)


# ----------------------------------------------------------------------- rage

func _anger(much: float) -> void:
	_quiet = 0.0
	if Hero.active.has("beast"):
		return
	Hero.rage = minf(Hero.rage + much * (Hero.skill_number("howl", "gain") if Hero.active.has("howl") else 1.0), 100.0)
	if Hero.rage >= 100.0:
		_change(Hero.stat("beast_seconds"))


func _change(seconds: float) -> void:
	var fresh := not Hero.active.has("beast")
	Hero.active["beast"] = maxf(float(Hero.active.get("beast", 0.0)), seconds)
	Hero.rage = 100.0
	if fresh:
		Hero.bump("changes")
		EventBus.path_did.emit("beast", {"on": true})
		EventBus.stats_changed.emit()


# ------------------------------------------------------------------- the dead

func _raise(kind: String, most: int, at: float = NAN) -> void:
	if raised.size() >= most:
		if not kind.is_empty():
			return
		EventBus.path_did.emit("left", raised.pop_front())
	if kind.is_empty():
		var here: Dictionary = Content.lands.get(String(ZoneManager.zone(Hero.land_of()).get("id", "meadow")), {})
		var common: Array = here.get("monsters", ["slime"])
		kind = String(common[_last_id % common.size()])
	_last_id += 1
	raised.append({"id": _last_id, "kind": kind, "left": Hero.stat("dead_seconds"), "beat": battle.roll(),
		"at": battle.at - 1.0 if is_nan(at) else at})
	Hero.bump("raised")
	EventBus.path_did.emit("raised", raised.back())


func _lead(delta: float) -> void:
	var quick := Hero.art("rally", "power") if Hero.active.has("rally") else 1.0
	for one: Dictionary in raised.duplicate():
		one["left"] = float(one["left"]) - delta
		if float(one["left"]) <= 0.0 and raised.size() > int(Hero.stat("dead_stays")):
			raised.erase(one)
			EventBus.path_did.emit("left", one)
			continue
		one["beat"] = float(one["beat"]) - delta * quick
		if float(one["beat"]) <= 0.0:
			if battle.in_reach() == null:
				one["beat"] = 0.0
				continue
			one["beat"] = float(one["beat"]) + 1.0
			EventBus.path_did.emit("strike", one)
			battle.land("dead", Hero.attack_damage() * Hero.stat("dead_power") * Hero.stat("art_power"))
