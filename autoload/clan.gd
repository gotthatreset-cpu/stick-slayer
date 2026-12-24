extends Node
## Clan - the dead who follow him. Autoloaded as "Clan", after Content and
## before Hero, whose stats it adds to. Rules only; ClanPage shows it. The
## numbers are data/clan.json.
##
## He may found one once he has finished a world, and nothing ever takes it away
## again: not ascending, not transcending.
##
##   members    dug up for Marks, trained for Marks. Four trades, four ranks.
##   hunts      parties go out for minutes or a day and bring Marks and Bones.
##              They go by the clock on the wall, so also while the game is shut.
##   contracts  three things to do on the road, for more of both.
##   hall       eleven rooms, built of Bones, that help him or the clan for good.
##   god        buried under the hall. Half a minute at a time, taps count, and
##              what he has lost stays lost. Each one put down is a trophy.
##   war        eight hours against another clan on three fronts. Two win it.
##
## All of it earns Renown, and Renown is the clan's level.

signal changed

const LOG := 14
const MOST_LEVEL := 100

var founded: bool = false
var title: String = ""
var banner: int = 0
var level: int = 1
var renown: float = 0.0
var marks: float = 0.0
var bones: float = 0.0
var dug: int = 0
## {"uid", "name", "trade", "rank", "level"}
var members: Array[Dictionary] = []
## {"id", "who": [uid], "began", "ends"}
var hunts: Array[Dictionary] = []
var rooms: Dictionary = {}  ## Room id -> level.
## {"what", "need", "from", "opens"}
var contracts: Array[Dictionary] = []
var god: int = 1  ## Which one is down there.
var god_hp: float = 0.0
var tries: int = 3
var next_try: float = 0.0
var league: int = 1
## {} or {"title", "banner", "fronts": [strength], "began", "ends", "bosses": how many he had killed}
var war: Dictionary = {}
## uid -> front, kept from one war to the next.
var posts: Dictionary = {}
var news: Array[String] = []

## Seconds left of the fight that is on, 0 when there is none. Not saved.
var fight: float = 0.0

## The tests and the simulator have a clock of their own.
var clock: float = -1.0

var data: Dictionary = {}

var _dice := RandomNumberGenerator.new()
var _beat: float = 0.0
var _uid: int = 1


func _ready() -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/clan.json"))
	data = parsed if typeof(parsed) == TYPE_DICTIONARY else {}
	_dice.randomize()


func now() -> float:
	return clock if clock >= 0.0 else Time.get_unix_time_from_system()


func reseed(what: int) -> void:
	_dice.seed = what


func number(key: String) -> float:
	return float(data.get(key, 0.0))


func _process(delta: float) -> void:
	if fight > 0.0:
		_fight_on(delta)
	_beat += delta
	if _beat >= 1.0:
		_beat = 0.0
		look()


## Whatever the clock has brought about since the last look.
func look() -> void:
	if not founded:
		return
	var at := now()
	var most := int(number("god_tries"))
	if tries >= most:
		next_try = at + number("god_wait")
	# A clock that was set back must not leave him waiting for a year.
	next_try = minf(next_try, at + number("god_wait"))
	while tries < most and next_try <= at:
		tries += 1
		next_try += number("god_wait")
		changed.emit()
	for one: Dictionary in contracts:
		one["opens"] = minf(float(one["opens"]), at + number("contract_wait"))
	for one: Dictionary in hunts:
		one["ends"] = minf(float(one["ends"]), at + float(hunt(String(one["id"])).get("seconds", 0.0)))
	if not war.is_empty():
		war["ends"] = minf(float(war["ends"]), at + number("war_seconds"))
		if float(war["ends"]) <= at:
			_end_war()


# ------------------------------------------------------------------- founding

## Open to him once he has finished a world, whatever he has lost since.
func can_found() -> bool:
	return maxf(Hero.crowns, Hero.counter_of("most_crowns")) >= 1.0


func any_title() -> String:
	return "The %s %s" % [_any("clan_first"), _any("clan_last")]


func found(called: String, colour: int) -> bool:
	if founded or not can_found():
		return false
	founded = true
	title = called
	banner = colour
	marks = 60.0
	for trade: String in ["digger", "reaver"]:
		_join(trade, 0)
	god_hp = god_full()
	tries = int(number("god_tries"))
	for _i in 3:
		contracts.append(_new_contract(0.0))
	_say("%s raises its banner." % title)
	_done()
	return true


func open(what: String) -> bool:
	return founded and level >= opens_at(what)


func opens_at(what: String) -> int:
	return int((data.get("opens", {}) as Dictionary).get(what, 1))


# ------------------------------------------------------------- level and purse

func renown_needed(for_level: int = -1) -> float:
	var l := level if for_level < 0 else for_level
	return floorf(number("renown_first") * pow(l, number("renown_climb")))


## The further a clan has come, the more each thing it does is talked about.
func earn(much: float) -> void:
	renown += much * (1.0 + number("renown_more") * (level - 1))
	while level < MOST_LEVEL and renown >= renown_needed():
		renown -= renown_needed()
		level += 1
		Hero.gain_stardust(5, "clan")
		_say("The clan is level %d." % level)


func _pay(new_marks: float, new_bones: float) -> void:
	marks += floorf(new_marks)
	bones += floorf(new_bones)
	Hero.bump("clan_bones", floorf(new_bones))


# -------------------------------------------------------------------- members

func places() -> int:
	return int(number("places")) + room_level("barracks")


func rank(which: int) -> Dictionary:
	var ranks: Array = data["ranks"]
	return ranks[clampi(which, 0, ranks.size() - 1)]


func trade(id: String) -> Dictionary:
	return _find("trades", id)


func member(uid: int) -> Dictionary:
	for one: Dictionary in members:
		if int(one["uid"]) == uid:
			return one
	return {}


## What one is worth, half as much again where the trade is asked for.
func strength(one: Dictionary, wanted: String = "") -> float:
	if one.is_empty():
		return 0.0
	return (number("strength") + number("strength_level") * int(one["level"])) \
		* float(rank(int(one["rank"]))["times"]) * room_worth("yard") \
		* (1.5 if String(one["trade"]) == wanted else 1.0)


func strength_of_all(wanted: String = "") -> float:
	var sum := 0.0
	for one: Dictionary in members:
		sum += strength(one, wanted)
	return sum


func dig_cost() -> float:
	return floorf(number("dig_first") * pow(dug + 1, number("dig_climb")))


func can_dig() -> bool:
	return founded and members.size() < places() and marks >= dig_cost()


func dig() -> Dictionary:
	if not can_dig():
		return {}
	marks -= dig_cost()
	dug += 1
	var trades: Array = data["trades"]
	var one := _join(String(trades[_dice.randi() % trades.size()]["id"]), _any_rank())
	Hero.bump("clan_dug")
	_say("%s claws out of the ground. %s %s." % [one["name"], rank(one["rank"])["name"], trade(one["trade"])["name"]])
	_done()
	return one


## The Gatehouse makes the rare ones less rare.
func _any_rank() -> int:
	var ranks: Array = data["ranks"]
	var luck := 1.0 + number_of_room("gate")
	for which in range(ranks.size() - 1, 0, -1):
		if _dice.randf() < float(ranks[which]["chance"]) * luck:
			return which
	return 0


func _join(of_trade: String, of_rank: int) -> Dictionary:
	var called := ""
	for _i in 12:
		called = "%s %s" % [_any("first"), _any("last")]
		if not members.any(func(one: Dictionary) -> bool: return one["name"] == called):
			break
	var made := {"uid": _uid, "name": called, "trade": of_trade, "rank": of_rank, "level": 0}
	_uid += 1
	members.append(made)
	return made


## Back into the ground, to make room. Half of what the training cost comes back.
func lay_to_rest(uid: int) -> bool:
	var one := member(uid)
	if one.is_empty() or is_away(uid) or members.size() <= 1:
		return false
	marks += floorf(trained_for(one) * 0.5)
	members.erase(one)
	posts.erase(uid)
	_say("%s goes back into the ground." % one["name"])
	_done()
	return true


func train_cost(one: Dictionary, at_level: int = -1) -> float:
	var l := int(one["level"]) if at_level < 0 else at_level
	return floorf(number("train_first") * pow(l + 1, number("train_climb")) * float(rank(int(one["rank"]))["times"]))


func trained_for(one: Dictionary) -> float:
	var sum := 0.0
	for l in int(one["level"]):
		sum += train_cost(one, l)
	return sum


## Nobody gets far ahead of the clan.
func most_training() -> int:
	return level + 5


## `count` levels, or with 0 as many as there are Marks for: {"count", "cost"}.
func train_many(one: Dictionary, count: int) -> Dictionary:
	var done := 0
	var cost := 0.0
	while (count == 0 or done < count) and int(one["level"]) + done < most_training():
		var next := train_cost(one, int(one["level"]) + done)
		if count == 0 and cost + next > marks:
			break
		cost += next
		done += 1
	return {"count": done, "cost": cost}


func train(uid: int, count: int = 1) -> bool:
	var one := member(uid)
	if one.is_empty():
		return false
	var deal := train_many(one, count)
	if int(deal["count"]) <= 0 or float(deal["cost"]) > marks:
		return false
	marks -= float(deal["cost"])
	one["level"] = int(one["level"]) + int(deal["count"])
	Hero.bump("clan_trained", int(deal["count"]))
	_done()
	return true


# ---------------------------------------------------------------------- hunts

func hunt(id: String) -> Dictionary:
	return _find("hunts", id)


func parties() -> int:
	return int(number("parties")) + room_level("kennels")


func is_away(uid: int) -> bool:
	for one: Dictionary in hunts:
		if (one["who"] as Array).has(uid):
			return true
	return false


## Who would do best at it, of those who are home.
func best_for(wanted: String) -> Array[int]:
	var home: Array[Dictionary] = []
	for one: Dictionary in members:
		if not is_away(int(one["uid"])):
			home.append(one)
	home.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return strength(a, wanted) > strength(b, wanted))
	var who: Array[int] = []
	for one: Dictionary in home.slice(0, int(number("party"))):
		who.append(int(one["uid"]))
	return who


## Marks and Bones a party would bring. Long hunts bring less for every hour,
## but nobody has to come back to send them out again.
func brings(id: String, who: Array) -> float:
	var one := hunt(id)
	var sum := 0.0
	for uid: Variant in who:
		sum += strength(member(int(uid)), String(one["trade"]))
	return 2.0 * sum * pow(float(one["seconds"]) / 3600.0, 0.85) * room_worth("tower")


func can_send(id: String) -> bool:
	return open("hunts") and hunts.size() < parties() and not hunt(id).is_empty() \
		and not best_for(String(hunt(id)["trade"])).is_empty() \
		and not hunts.any(func(one: Dictionary) -> bool: return one["id"] == id)


func send(id: String) -> bool:
	if not can_send(id):
		return false
	var one := hunt(id)
	hunts.append({"id": id, "who": best_for(String(one["trade"])), "began": now(),
		"ends": now() + float(one["seconds"])})
	_done()
	return true


func is_home(one: Dictionary) -> bool:
	return float(one["ends"]) <= now()


## Take what a party has brought: {"marks", "bones"}, or nothing if it is not back.
func welcome(id: String) -> Dictionary:
	for one: Dictionary in hunts:
		if one["id"] != id or not is_home(one):
			continue
		var much := brings(id, one["who"])
		var hours := float(hunt(id)["seconds"]) / 3600.0
		hunts.erase(one)
		_pay(much, much)
		earn(6.0 * pow(hours, 0.85) * (one["who"] as Array).size())
		Hero.bump("clan_hunts")
		_say("%s: +%s Marks, +%s Bones." % [hunt(id)["name"], Num.format(floorf(much)), Num.format(floorf(much))])
		_done()
		return {"marks": floorf(much), "bones": floorf(much)}
	return {}


# ------------------------------------------------------------------ contracts

func _new_contract(after: float) -> Dictionary:
	var all: Array = data["contracts"]
	var free := all.filter(func(one: Dictionary) -> bool:
		return not contracts.any(func(had: Dictionary) -> bool: return had["what"] == one["stat"]))
	var one: Dictionary = free[_dice.randi() % free.size()]
	var need := float(one["need"])
	if need >= 10.0:
		need = roundf(need * (1.0 + 0.04 * (level - 1)))
	return {"what": one["stat"], "need": need, "from": -1.0, "opens": now() + after}


func contract_words(one: Dictionary) -> String:
	for known: Dictionary in data["contracts"]:
		if known["stat"] == one["what"]:
			return String(known["words"]) % Num.format(float(one["need"]))
	return ""


## Counted from when he first could have seen it.
func contract_has(one: Dictionary) -> float:
	if float(one["opens"]) > now():
		return 0.0
	var have := Hero.counter_of(String(one["what"]))
	if float(one["from"]) < 0.0:
		one["from"] = have
	return clampf(have - float(one["from"]), 0.0, float(one["need"]))


func contract_pays() -> float:
	return maxf(20.0, 0.8 * strength_of_all())


func finish_contract(which: int) -> bool:
	if which < 0 or which >= contracts.size():
		return false
	var one := contracts[which]
	if float(one["opens"]) > now() or contract_has(one) < float(one["need"]):
		return false
	var pay := contract_pays()
	_pay(pay, pay)
	earn(20.0)
	Hero.bump("clan_contracts")
	_say("Done: %s." % contract_words(one).to_lower())
	contracts[which] = _new_contract(number("contract_wait"))
	_done()
	return true


# ----------------------------------------------------------------------- hall

func room(id: String) -> Dictionary:
	return _find("rooms", id)


func room_level(id: String) -> int:
	return int(rooms.get(id, 0))


## value x level, for the rooms that only the clan has a use for.
func number_of_room(id: String, at_level: int = -1) -> float:
	return float(room(id)["value"]) * (room_level(id) if at_level < 0 else at_level)


func room_worth(id: String) -> float:
	return 1.0 + number_of_room(id)


func room_cost(id: String) -> float:
	var one := room(id)
	return floorf(float(one["base"]) * pow(room_level(id) + 1, float(one["climb"])))


## "" if it can be built, "most", "level" or "bones" if it cannot.
func why_not_build(id: String) -> String:
	if room_level(id) >= int(room(id)["most"]):
		return "most"
	if room_level(id) >= level:
		return "level"
	return "" if bones >= room_cost(id) else "bones"


func build(id: String) -> bool:
	if not open("hall") or not why_not_build(id).is_empty():
		return false
	bones -= room_cost(id)
	rooms[id] = room_level(id) + 1
	Hero.bump("clan_built")
	if rooms[id] % 10 == 0:
		_say("%s is level %d." % [room(id)["name"], rooms[id]])
	_done()
	return true


## What the clan does to his stats. Hero.recompute() asks.
func bless(stats: Dictionary) -> void:
	if not founded:
		return
	for one: Dictionary in data["rooms"]:
		var many := room_level(String(one["id"]))
		if many <= 0 or not one.has("stat"):
			continue
		var key := String(one["stat"])
		if one["op"] == "mult":
			stats[key] *= pow(float(one["value"]), many)
		else:
			stats[key] += float(one["value"]) * many
	stats["damage"] *= 1.0 + number("god_trophy") * (god - 1)


# ------------------------------------------------------------------------ god

func god_name() -> String:
	var all: Array = data["gods"]
	return String(all[(god - 1) % all.size()]["name"])


func god_kind() -> String:
	var all: Array = data["gods"]
	return String(all[(god - 1) % all.size()]["kind"])


func god_full() -> float:
	return floorf(number("god_hp") * pow(god, number("god_climb")))


func wake_god() -> bool:
	if not open("god") or fight > 0.0 or tries <= 0:
		return false
	tries -= 1
	fight = number("god_seconds")
	earn(12.0)
	_done()
	return true


## A tap of his own, while it lasts. What it took.
func strike_god() -> float:
	if fight <= 0.0:
		return 0.0
	var much := strength_of_all("reaver") * number("god_tap")
	_hurt(much)
	return much


func _fight_on(delta: float) -> void:
	var much := strength_of_all("reaver") * minf(delta, fight)
	fight = maxf(fight - delta, 0.0)
	_hurt(much)
	if fight <= 0.0:
		_done()


func _hurt(much: float) -> void:
	god_hp -= much
	if god_hp > 0.0:
		return
	var pay := 40.0 * pow(god, 1.5)
	_pay(pay, pay)
	Hero.gain_stardust(5 + god, "clan")
	earn(40.0)
	Hero.bump("clan_gods")
	_say("%s is dead again. +%s Marks and Bones." % [god_name(), Num.format(floorf(pay))])
	god += 1
	god_hp = god_full()
	fight = 0.0
	_done()


# ------------------------------------------------------------------------ war

func league_name(which: int = -1) -> String:
	var all: Array = data["leagues"]
	var r := (league if which < 0 else which) - 1
	return "%s League %d" % [all[mini(floori(r / 10.0), all.size() - 1)], r % 10 + 1 if r < all.size() * 10 else r + 1]


func front(which: int) -> Dictionary:
	return (data["fronts"] as Array)[which]


func declare_war() -> bool:
	if not open("war") or not war.is_empty():
		return false
	var whole := number("war_first") * pow(league, number("war_climb")) * _dice.randf_range(0.9, 1.1)
	var share: Array[float] = []
	var sum := 0.0
	for _i in 3:
		share.append(_dice.randf_range(0.6, 1.4))
		sum += share.back()
	var theirs: Array = []
	for one: float in share:
		theirs.append(floorf(whole * one / sum))
	var called := title
	while called == title:
		called = any_title()
	war = {"title": called, "banner": _dice.randi() % (data["banners"] as Array).size(), "fronts": theirs,
		"began": now(), "ends": now() + number("war_seconds"), "bosses": Hero.counter_of("bosses")}
	for one: Dictionary in members:
		if not posts.has(int(one["uid"])):
			posts[int(one["uid"])] = _dice.randi() % 3
	_say("War with %s." % called)
	_done()
	return true


## Everyone fights, wherever a hunt has taken them: a war has no days off.
func our_front(which: int) -> float:
	var sum := 0.0
	for one: Dictionary in members:
		if int(posts.get(int(one["uid"]), 0)) == which:
			sum += strength(one, String(front(which)["trade"]))
	return floorf(sum * war_spirit())


## Bosses he has killed since it began put heart into them.
func war_spirit() -> float:
	if war.is_empty():
		return 1.0
	return 1.0 + number("war_boss") * clampf(
		Hero.counter_of("bosses") - float(war["bosses"]), 0.0, number("war_boss_most"))


func post(uid: int, which: int) -> void:
	posts[uid] = posmod(which, 3)
	_done()


func fronts_won() -> int:
	var won := 0
	for which in 3:
		won += int(our_front(which) >= float((war["fronts"] as Array)[which]))
	return won


## Put everyone where it does the most good: the two cheapest fronts are enough.
func post_all() -> void:
	var best := posts.duplicate()
	var most := -1.0
	for skip in 3:
		posts.clear()
		var left := members.duplicate()
		left.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return strength(a) > strength(b))
		for one: Dictionary in left:
			var to := 0
			var worst := INF
			for which in 3:
				if which == skip:
					continue
				var theirs := float((war["fronts"] as Array)[which]) if not war.is_empty() else 1.0
				# Where they are furthest behind, but a trade counts for something.
				var have := our_front(which) / maxf(theirs, 1.0) \
					- (0.25 if String(one["trade"]) == String(front(which)["trade"]) else 0.0)
				if have < worst:
					worst = have
					to = which
			posts[int(one["uid"])] = to
		var score := 0.0
		if not war.is_empty():
			var least := INF
			for which in 3:
				if which != skip:
					least = minf(least, our_front(which) / maxf(float((war["fronts"] as Array)[which]), 1.0))
			score = least
		if score > most:
			most = score
			best = posts.duplicate()
	posts = best
	_done()


func _end_war() -> void:
	var won := fronts_won()
	var them := String(war["title"])
	var pay := 6.0 * strength_of_all()
	if won >= 2:
		_pay(pay, pay)
		Hero.gain_stardust(10, "clan")
		earn(90.0)
		league += 1
		Hero.bump("clan_wars")
		Hero.counters["clan_league"] = maxf(Hero.counter_of("clan_league"), league)
		_say("%s is beaten, %d to %d. +%s Marks and Bones." % [them, won, 3 - won, Num.format(floorf(pay))])
	else:
		_pay(pay * 0.25, pay * 0.25)
		earn(30.0)
		league = maxi(league - 1, 1)
		_say("%s was too strong, %d to %d." % [them, won, 3 - won])
	war = {}
	_done()


# ---------------------------------------------------------------- odds and ends

## How many things are waiting for him, for the tab.
func waiting() -> int:
	if not founded:
		return int(can_found())
	var sum := 0
	for one: Dictionary in hunts:
		sum += int(is_home(one))
	for one: Dictionary in contracts:
		sum += int(float(one["opens"]) <= now() and contract_has(one) >= float(one["need"]))
	if open("god") and tries >= int(number("god_tries")):
		sum += 1
	if open("war") and war.is_empty():
		sum += 1
	return sum


func _done() -> void:
	Hero.recompute()
	changed.emit()


func _say(line: String) -> void:
	news.push_front(line)
	if news.size() > LOG:
		news.resize(LOG)


func _any(from: String) -> String:
	var all: Array = data[from]
	return String(all[_dice.randi() % all.size()])


func _find(where: String, id: String) -> Dictionary:
	for one: Dictionary in data.get(where, []):
		if one["id"] == id:
			return one
	return {}


# --------------------------------------------------------------------- saving

func reset_all() -> void:
	from_dict({})


func to_dict() -> Dictionary:
	if not founded:
		return {}
	var kept := {}
	for uid: int in posts:
		kept[str(uid)] = posts[uid]
	return {
		"title": title, "banner": banner, "level": level, "renown": renown, "marks": marks,
		"bones": bones, "dug": dug, "members": members, "hunts": hunts, "rooms": rooms,
		"contracts": contracts, "god": god, "god_hp": god_hp, "tries": tries,
		"next_try": next_try, "league": league, "war": war, "posts": kept, "news": news,
	}


func from_dict(from: Dictionary) -> void:
	founded = from.has("title")
	title = String(from.get("title", ""))
	banner = int(from.get("banner", 0))
	level = clampi(int(from.get("level", 1)), 1, MOST_LEVEL)
	renown = maxf(0.0, float(from.get("renown", 0.0)))
	marks = maxf(0.0, float(from.get("marks", 0.0)))
	bones = maxf(0.0, float(from.get("bones", 0.0)))
	dug = maxi(0, int(from.get("dug", 0)))
	fight = 0.0
	_uid = 1
	members.clear()
	for one: Variant in _list(from, "members"):
		if typeof(one) == TYPE_DICTIONARY and not trade(String(one.get("trade", ""))).is_empty():
			var made := {"uid": int(one.get("uid", _uid)), "name": String(one.get("name", "?")),
				"trade": String(one["trade"]), "rank": clampi(int(one.get("rank", 0)), 0, 3),
				"level": maxi(0, int(one.get("level", 0)))}
			_uid = maxi(_uid, int(made["uid"]) + 1)
			members.append(made)
	hunts.clear()
	for one: Variant in _list(from, "hunts"):
		if typeof(one) == TYPE_DICTIONARY and not hunt(String(one.get("id", ""))).is_empty():
			var who: Array[int] = []
			for uid: Variant in one.get("who", []):
				if not member(int(uid)).is_empty():
					who.append(int(uid))
			hunts.append({"id": String(one["id"]), "who": who, "began": float(one.get("began", 0.0)),
				"ends": float(one.get("ends", 0.0))})
	rooms.clear()
	var had: Variant = from.get("rooms", {})
	if typeof(had) == TYPE_DICTIONARY:
		for id: String in had:
			if not room(id).is_empty():
				rooms[id] = clampi(int(had[id]), 0, int(room(id)["most"]))
	contracts.clear()
	for one: Variant in _list(from, "contracts"):
		if typeof(one) == TYPE_DICTIONARY and one.has("what"):
			contracts.append({"what": String(one["what"]), "need": float(one.get("need", 1.0)),
				"from": float(one.get("from", -1.0)), "opens": float(one.get("opens", 0.0))})
	while founded and contracts.size() < 3:
		contracts.append(_new_contract(0.0))
	god = maxi(1, int(from.get("god", 1)))
	god_hp = clampf(float(from.get("god_hp", god_full())), 1.0, god_full())
	tries = clampi(int(from.get("tries", 3)), 0, int(number("god_tries")))
	next_try = float(from.get("next_try", 0.0))
	league = maxi(1, int(from.get("league", 1)))
	war = {}
	var on: Variant = from.get("war", {})
	if typeof(on) == TYPE_DICTIONARY and (on as Dictionary).has_all(["title", "fronts", "ends", "bosses"]):
		war = (on as Dictionary).duplicate(true)
	posts.clear()
	var kept: Variant = from.get("posts", {})
	if typeof(kept) == TYPE_DICTIONARY:
		for uid: Variant in kept:
			posts[int(uid)] = posmod(int(kept[uid]), 3)
	news.clear()
	for line: Variant in _list(from, "news"):
		news.append(String(line))
	changed.emit()


func _list(from: Dictionary, key: String) -> Array:
	var found_: Variant = from.get(key, [])
	return found_ if typeof(found_) == TYPE_ARRAY else []
