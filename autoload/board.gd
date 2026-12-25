extends Node
## Board - the leaderboard: every player who has an account and a name, by how far
## they have ever come. Autoloaded as "Board", after Account.
##
## One small card for each of them in Firestore, board/<who>: the name they chose,
## the furthest stage of all their saves, the level. Whoever is logged in may read
## them all and write only their own; online/firestore.rules sees to that. There is
## no server that plays along, so what a card says is what a game said of itself:
## the rules turn away what cannot be, and no more than that.
##
## Nobody is on it without having chosen a name for it.

signal changed

const PAGE := 50
## Seconds between two looks at the list, and between two cards sent.
const FRESH := 60.0
const EVERY := 300.0
const SHORTEST := 3
const LONGEST := 16
## Nobody can have played for longer than there has been a game.
const FIRST_DAY := 1796774400  # 9 December 2026

enum State {IDLE, BUSY, HERE, OFFLINE, SHUT}

var state: State = State.IDLE
## What the others see him as; "" while he has not said.
var title: String = ""
## Whether it is known if he has a name: it is asked for once after logging in.
var known: bool = false
## [{"who", "name", "depth", "level", "score"}], the furthest first.
var rows: Array[Dictionary] = []
var more: bool = false
## His own place on it, or 0 while that is not known.
var place: int = 0

var _mine: Dictionary = {}
var _who: String = ""
var _looked: float = -INF
var _sent: float = -INF
var _wanted: String = ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Account.changed.connect(_on_account)


## "" if it will do, or what is wrong with it.
static func look_over(called: String) -> String:
	var text := tidy(called)
	if text.length() < SHORTEST or text.length() > LONGEST:
		return "A name has %d to %d letters." % [SHORTEST, LONGEST]
	var good := RegEx.create_from_string("^[A-Za-z0-9\\x{00C0}-\\x{024F}\\x{0218}-\\x{021B} _.-]+$")
	if good.search(text) == null:
		return "Letters, numbers, spaces, and . - _ only."
	return ""


static func tidy(called: String) -> String:
	var text := called.strip_edges()
	while text.contains("  "):
		text = text.replace("  ", " ")
	return text


static func where(depth: int) -> String:
	@warning_ignore("integer_division")
	return "World %d, stage %d" % [(maxi(depth, 1) - 1) / Hero.STAGES + 1, (maxi(depth, 1) - 1) % Hero.STAGES + 1]


# --------------------------------------------------------------------- his card

## The name others see, from now on. Gives back what is wrong, or "".
func call_him(called: String) -> String:
	var wrong := look_over(called)
	if not wrong.is_empty():
		return wrong
	if not Account.is_in():
		return "Log in first."
	var answer := await _write(tidy(called), true)
	match int(answer["code"]):
		200:
			return ""
		0:
			return "No connection. Try again in a moment."
		403:
			return "The leaderboard is not open yet. Try again later."
	return "That did not work. Try again in a moment. (%d)" % answer["code"]


## Chosen while the account was being made: it is sent as soon as he is in, and
## again at the next chance if that does not work.
func will_be(called: String) -> void:
	_wanted = tidy(called)


## Off the list, and nobody any more.
func leave_it() -> String:
	var answer := await Account.reach(HTTPClient.METHOD_DELETE, "/board/" + Account.uid)
	if answer["code"] != 200 and answer["code"] != 404:
		return "No connection. Try again in a moment."
	title = ""
	place = 0
	_mine = {}
	_looked = -INF
	changed.emit()
	return ""


## What this game would say of him now, never less than what was said before.
func _score() -> Dictionary:
	var depth := Hero.furthest()
	var level := Hero.level
	if not _is_possible():
		depth = 0
		level = 1
	depth = maxi(maxi(depth, int(_mine.get("depth", 0))), 1)
	return {"depth": depth, "level": maxi(level, int(_mine.get("level", 1)))}


## A save out of a workshop stays off the list.
static func _is_possible() -> bool:
	return Hero.counter_of("made") <= 0.0 \
		and Hero.play_time <= Time.get_unix_time_from_system() - FIRST_DAY


func _write(called: String, new_one: bool) -> Dictionary:
	var now := _score()
	var who := Account.uid
	var score := int(now["depth"]) * 10000 + mini(int(now["level"]), 9999)
	var write := {
		"update": {"name": Account.path_of("board/" + who), "fields": {
			"name": {"stringValue": called}, "depth": {"integerValue": str(now["depth"])},
			"level": {"integerValue": str(mini(int(now["level"]), 9999))}, "score": {"integerValue": str(score)}}},
		"updateTransforms": [{"fieldPath": "at", "setToServerValue": "REQUEST_TIME"}]}
	if not Hero.path.is_empty():
		write["update"]["fields"]["path"] = {"stringValue": Hero.path}
	if not new_one:
		# He may have left the list on another device: then he stays off it.
		write["currentDocument"] = {"exists": true}
	var answer := await Account.reach(HTTPClient.METHOD_POST, ":commit", {"writes": [write]})
	if who != Account.uid:
		return {"code": 0, "data": {}}
	if answer["code"] == 200:
		title = called
		known = true
		_mine = {"depth": now["depth"], "level": now["level"], "score": score, "path": Hero.path}
		_sent = _clock()
		if new_one:
			_looked = -INF
		changed.emit()
	elif not new_one and answer["code"] in [404, 400, 409]:
		title = ""
		changed.emit()
	return answer


## Has he a card already? Once for each time he logs in.
func _find_him() -> void:
	var who := Account.uid
	var answer := await Account.reach(HTTPClient.METHOD_GET, "/board/" + who)
	if who != Account.uid or answer["code"] not in [200, 404]:
		return
	known = true
	if answer["code"] == 200:
		var card := _read(answer["data"])
		title = card["name"]
		_mine = card
	if not _wanted.is_empty():
		var wish := _wanted
		_wanted = ""
		if title.is_empty() and (await _write(wish, true))["code"] != 200:
			_wanted = wish
			known = false
	changed.emit()


var _finding: bool = false


func _on_account() -> void:
	if Account.uid != _who:
		_who = Account.uid
		title = ""
		known = false
		_mine = {}
		rows.clear()
		more = false
		place = 0
		state = State.IDLE
		_looked = -INF
		_sent = -INF
		if _who.is_empty():
			_wanted = ""
		changed.emit()
	if not Account.is_in() or Account.state != Account.State.KEPT:
		return
	if not known:
		if not _finding:
			_finding = true
			await _find_him()
			_finding = false
	elif not title.is_empty() and _clock() - _sent > EVERY:
		var now := _score()
		if now["depth"] != _mine.get("depth") or now["level"] != _mine.get("level") or Hero.path != _mine.get("path", ""):
			_write(title, false)


# --------------------------------------------------------------------- the list

## Look again, if that was a while ago. `on` asks for those further down.
func look(on: bool = false) -> void:
	if state == State.BUSY or not Account.is_in():
		return
	if not on and _clock() - _looked < FRESH and state == State.HERE:
		return
	state = State.BUSY
	changed.emit()
	if not on and not title.is_empty():
		var now := _score()
		if now["depth"] != _mine.get("depth") or now["level"] != _mine.get("level") or Hero.path != _mine.get("path", ""):
			await _write(title, false)
	var who := Account.uid
	var query := {"from": [{"collectionId": "board"}], "limit": PAGE,
		"orderBy": [{"field": {"fieldPath": "score"}, "direction": "DESCENDING"},
			{"field": {"fieldPath": "__name__"}, "direction": "DESCENDING"}]}
	if on and not rows.is_empty():
		var last: Dictionary = rows.back()
		query["startAt"] = {"before": false, "values": [{"integerValue": str(last["score"])},
			{"referenceValue": Account.path_of("board/" + String(last["who"]))}]}
	var answer := await Account.reach(HTTPClient.METHOD_POST, ":runQuery", {"structuredQuery": query})
	if who != Account.uid:
		return
	if answer["code"] != 200:
		state = State.SHUT if answer["code"] == 403 else State.OFFLINE
		changed.emit()
		return
	if not on:
		rows.clear()
	var got := 0
	for one: Variant in (answer["data"] as Dictionary).get("list", []):
		if one is Dictionary and one.get("document") is Dictionary:
			got += 1
			var card := _read(one["document"])
			if look_over(card["name"]).is_empty():
				rows.append(card)
	more = got >= PAGE
	if not on:
		await _find_place()
		if who != Account.uid:
			return
	_looked = _clock()
	state = State.HERE
	changed.emit()


## On the first page he is seen; further down, those before him are counted.
func _find_place() -> void:
	place = 0
	if title.is_empty():
		return
	for i in rows.size():
		if rows[i]["who"] == Account.uid:
			place = i + 1
			return
	var before := {"from": [{"collectionId": "board"}], "where": {"fieldFilter": {
		"field": {"fieldPath": "score"}, "op": "GREATER_THAN", "value": {"integerValue": str(_mine.get("score", 0))}}}}
	var answer := await Account.reach(HTTPClient.METHOD_POST, ":runAggregationQuery", {
		"structuredAggregationQuery": {"structuredQuery": before, "aggregations": [{"alias": "many", "count": {}}]}})
	for one: Variant in (answer["data"] as Dictionary).get("list", []):
		if one is Dictionary and one.get("result") is Dictionary:
			var many: Variant = ((one["result"] as Dictionary).get("aggregateFields", {}) as Dictionary).get("many", {})
			place = int((many as Dictionary).get("integerValue", "-1")) + 1


static func _read(data: Dictionary) -> Dictionary:
	var fields: Dictionary = data.get("fields", {})
	var number := func(called: String) -> int:
		var one: Variant = fields.get(called, {})
		return int((one as Dictionary).get("integerValue", "0")) if one is Dictionary else 0
	var named: Variant = fields.get("name", {})
	var way: Variant = fields.get("path", {})
	var path := String((way as Dictionary).get("stringValue", "")) if way is Dictionary else ""
	return {"path": path if not Content.path(path).is_empty() else "", "who": String(data.get("name", "")).get_file(), "depth": number.call("depth"),
		"level": number.call("level"), "score": number.call("score"),
		"name": String((named as Dictionary).get("stringValue", "")) if named is Dictionary else ""}


static func _clock() -> float:
	return Time.get_ticks_msec() / 1000.0
