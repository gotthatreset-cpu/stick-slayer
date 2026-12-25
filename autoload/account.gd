extends Node
## Account - who is playing, and the same five saves on all of their devices.
## Autoloaded as "Account", after SaveManager.
##
## The saves on the disk are the game; what is online is a copy that travels.
## Without an account, or without a network, nothing here is in anybody's way.
##
## WHERE IT IS KEPT
##
## Firebase, over plain HTTPS: Authentication knows the e-mail address and the
## password, Firestore holds players/<who>/saves/<0..4>. The password goes to
## Google and is kept nowhere here. docs/ACCOUNTS.md has the setting up;
## online/firestore.rules is what keeps players out of each other's saves. The
## key in data/online.json is not a secret: it says which project, no more.
##
## WHICH ONE IS RIGHT
##
## Every write online gives the save a new stamp, and asks for the stamp it is to
## take the place of: nobody writes over what they have not seen. Beside the
## saves on the disk is sync.json, with the stamp each came from and how long he
## had been played by then. So for each save it is known whether it went on
## here, went on elsewhere, or both - and only for both is the player asked. See
## decide(). Time played is what counts, not the clock: opening the title pays
## out what he earned while away, and that is not a second game.

signal changed
## This save on the disk is another one now.
signal save_replaced(index: int)

const CONFIG_PATH := "res://data/online.json"
## Goes up with the version: a save from a newer game is left alone, or this one
## would throw away what it does not know.
const BUILD := 10900
## Seconds of play between two copies sent.
const EVERY := 300.0
## Coming back sooner than this is not worth asking for news.
const GLANCE := 60
const TIMEOUT := 12.0
## So many seconds of play may be lost to spare him a question.
const TRIFLE := 5.0
const SHORTEST_PASSWORD := 8

enum State {OUT, BUSY, KEPT, OFFLINE, AGAIN, NEWER, OPEN, REFUSED}

var project: String = ""
var key: String = ""
var sign_in_at: String = "https://identitytoolkit.googleapis.com/v1"
var token_at: String = "https://securetoken.googleapis.com/v1"
var store_at: String = "https://firestore.googleapis.com/v1"

var uid: String = ""
var email: String = ""
var state: State = State.OUT
var last_kept: int = 0
## True while a card is asking which of two saves to keep.
var asking: bool = false

var _refresh: String = ""
var _token: String = ""
var _token_until: int = 0
## {"owner", "saves": {"0": {"rev", "play", "erased"}}}
var _notes: Dictionary = {}
var _syncing: bool = false
var _again: bool = false
## Goes up when somebody logs in or out: an answer to an older one is dropped.
var _turn: int = 0
var _looked: int = 0
var _timer: float = 0.0
var _leaving: bool = false
## Saves he does not want to be asked about again today.
var _later: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var file := FileAccess.open(CONFIG_PATH, FileAccess.READ)
	var config: Variant = JSON.parse_string(file.get_as_text()) if file != null else null
	if config is Dictionary:
		project = String(config.get("project", ""))
		key = String(config.get("key", ""))
	EventBus.save_erased.connect(_on_save_erased)
	if available():
		get_tree().auto_accept_quit = false
		_recall.call_deferred()


## Is there anywhere to log in to?
func available() -> bool:
	return not project.is_empty() and not key.is_empty()


func is_in() -> bool:
	return available() and not uid.is_empty() and not _refresh.is_empty()


func is_busy() -> bool:
	return _syncing


## What the pages say about it.
func words() -> String:
	match state:
		State.BUSY:
			return "Looking online..."
		State.KEPT:
			return "Kept online, %s." % SaveSlotsPanel._ago(last_kept)
		State.OFFLINE:
			return "No connection. He is safe on this device, and goes online later."
		State.AGAIN:
			return "Please log in again."
		State.NEWER:
			return "One of the saves is from a newer version. Update the game here to go on with it."
		State.OPEN:
			return "One save went on in two places. Press Sync now to choose."
		State.REFUSED:
			return "The saves could not be kept online just now."
	return "Not logged in."


func _become(new_state: State) -> void:
	state = new_state
	if state == State.KEPT:
		last_kept = int(Time.get_unix_time_from_system())
	changed.emit()


# ------------------------------------------------------------------ the rules

## What is to be done about one save. `here` is {"exists", "play"}, `last` what
## was noted when the two were last the same, {"rev", "play", "erased"}, and
## `there` what is online, {"rev", "play", "level", "erased", "build"}, or {}.
static func decide(here: Dictionary, last: Dictionary, there: Dictionary) -> String:
	var rev := String(last.get("rev", ""))
	var exists := bool(here.get("exists", false))
	var play := float(here.get("play", 0.0))
	var moved_here := exists and (rev.is_empty() or absf(play - float(last.get("play", -1.0))) > TRIFLE)
	if there.is_empty():
		return "send" if exists else "nothing"
	var moved_there := String(there["rev"]) != rev
	if int(there.get("build", 0)) > BUILD:
		return "newer"
	if bool(there.get("erased", false)):
		if not exists:
			return "note" if moved_there else "nothing"
		return "send" if moved_here else "erase_here"
	if not exists:
		return "erase_there" if bool(last.get("erased", false)) and not moved_there else "fetch"
	# Less of him than there was, and nobody erased him: the end of it was lost
	# here, with the power. What is online has it.
	if not rev.is_empty() and not bool(last.get("erased", false)) and play < float(last.get("play", -1.0)) - TRIFLE:
		return "fetch"
	if moved_here and moved_there:
		var same := absf(play - float(there.get("play", 0.0))) < 1.0 \
			and int(here.get("level", 1)) == int(there.get("level", 1))
		return "note" if same else "ask"
	if moved_there:
		return "fetch"
	return "send" if moved_here else "nothing"


# ------------------------------------------------------------ logging in and out

## Each of these gives back what to say, and "" when it went well.
func register(address: String, password: String) -> String:
	var wrong := _look_over(address, password)
	if wrong.is_empty() and password.length() < SHORTEST_PASSWORD:
		wrong = "A password needs at least %d characters." % SHORTEST_PASSWORD
	return wrong if not wrong.is_empty() else await _sign("accounts:signUp", address, password)


func log_in(address: String, password: String) -> String:
	var wrong := _look_over(address, password)
	return wrong if not wrong.is_empty() else await _sign("accounts:signInWithPassword", address, password)


func forgot(address: String) -> String:
	if not _is_address(address):
		return "Type the e-mail address of the account first."
	var answer := await _ask(HTTPClient.METHOD_POST, _sign_in_url("accounts:sendOobCode"),
		{"requestType": "PASSWORD_RESET", "email": address.strip_edges()})
	if answer["code"] == 200 or _reason(answer) == "EMAIL_NOT_FOUND":
		return ""  # Whether there is such an account is nobody else's business.
	return _in_words(answer)


## What he has not sent yet goes first, if it can. The saves stay on the device.
func log_out() -> void:
	if is_in() and not _syncing:
		await _send_what_is_new()
	_forget()
	_become(State.OUT)


## The account and all of its saves online. Those on the device stay.
func delete_account(password: String) -> String:
	var turn := _turn
	var answer := await _ask(HTTPClient.METHOD_POST, _sign_in_url("accounts:signInWithPassword"),
		{"email": email, "password": password, "returnSecureToken": true})
	if answer["code"] != 200:
		return _in_words(answer)
	if turn != _turn or String(answer["data"].get("localId", "")) != uid:
		return "Something changed meanwhile. Try again."
	_turn += 1  # A sync under way must not write anything back.
	_keep_token(answer["data"].get("idToken", ""), answer["data"].get("expiresIn", "0"))
	var card := await reach(HTTPClient.METHOD_DELETE, "/board/" + uid)
	if card["code"] not in [200, 403, 404]:
		return _in_words(card)
	for index in SaveManager.SLOT_COUNT:
		var gone := await _store(HTTPClient.METHOD_DELETE, _place(index))
		if gone["code"] != 200 and gone["code"] != 404:
			return _in_words(gone)
	var closed := await _ask(HTTPClient.METHOD_POST, _sign_in_url("accounts:delete"), {"idToken": _token})
	if closed["code"] != 200:
		return _in_words(closed)
	_notes = {}
	_write_notes()
	_forget()
	_become(State.OUT)
	return ""


func _sign(what: String, address: String, password: String) -> String:
	var answer := await _ask(HTTPClient.METHOD_POST, _sign_in_url(what),
		{"email": address.strip_edges(), "password": password, "returnSecureToken": true})
	var data: Dictionary = answer["data"]
	if answer["code"] != 200 or String(data.get("localId", "")).is_empty():
		return _in_words(answer)
	_turn += 1
	while _syncing:
		await get_tree().process_frame
	_later.clear()
	uid = data["localId"]
	email = data.get("email", address.strip_edges())
	_refresh = data.get("refreshToken", "")
	_keep_token(data.get("idToken", ""), data.get("expiresIn", "0"))
	_remember()
	_make_room_for(uid)
	sync()
	return ""


## Somebody else's saves are not this player's: they are put aside, whole, until
## that one is back. Saves nobody is logged in for yet are taken along.
func _make_room_for(who: String) -> void:
	_notes = _read_notes()
	var owner_before := String(_notes.get("owner", ""))
	if not owner_before.is_empty() and owner_before != who:
		SaveManager.change_folder(owner_before, who)
		_notes = _read_notes()
		save_replaced.emit(SaveManager.slot)
	_notes["owner"] = who
	_write_notes()


func _look_over(address: String, password: String) -> String:
	if not _is_address(address):
		return "That is not an e-mail address."
	return "Type a password." if password.is_empty() else ""


static func _is_address(text: String) -> bool:
	var parts := text.strip_edges().split("@")
	return parts.size() == 2 and not parts[0].is_empty() and parts[1].contains(".") \
		and not parts[1].begins_with(".") and not parts[1].ends_with(".") and not text.strip_edges().contains(" ")


static func _reason(answer: Dictionary) -> String:
	var error: Variant = (answer["data"] as Dictionary).get("error", {})
	if error is Dictionary:
		return String(error.get("message", "")).get_slice(" ", 0)
	return String(error)


static func _in_words(answer: Dictionary) -> String:
	if answer["code"] == 0:
		return "No connection. Try again in a moment."
	match _reason(answer):
		"EMAIL_EXISTS":
			return "There is an account with that address already. Log in instead."
		"INVALID_LOGIN_CREDENTIALS", "EMAIL_NOT_FOUND", "INVALID_PASSWORD":
			return "The address or the password is not right."
		"INVALID_EMAIL", "MISSING_EMAIL":
			return "That is not an e-mail address."
		"WEAK_PASSWORD", "PASSWORD_DOES_NOT_MEET_REQUIREMENTS":
			return "That password is too easy to guess. Try a longer one."
		"TOO_MANY_ATTEMPTS_TRY_LATER", "RESET_PASSWORD_EXCEED_LIMIT", "QUOTA_EXCEEDED":
			return "Too many tries. Wait a few minutes."
		"USER_DISABLED":
			return "This account has been closed."
		"OPERATION_NOT_ALLOWED", "CONFIGURATION_NOT_FOUND", "PASSWORD_LOGIN_DISABLED":
			return "Logging in is switched off at the moment."
	return "That did not work. Try again in a moment. (%d)" % answer["code"]


# ------------------------------------------------------------------- the copies

## Make the two the same. Safe to call at any time; one runs at a time.
func sync(by_hand: bool = false) -> void:
	if not is_in():
		return
	if by_hand:
		_later.clear()
	if _syncing:
		_again = true
		return
	_syncing = true
	_timer = 0.0
	_looked = int(Time.get_unix_time_from_system())
	_become(State.BUSY)
	var turn := _turn
	var how := await _sync_all(turn)
	_syncing = false
	if turn == _turn and is_in():
		_become(how)
	if _again:
		_again = false
		sync()


func _sync_all(turn: int) -> State:
	if is_playing():
		SaveManager.save_game()
	var listed := await _store(HTTPClient.METHOD_GET, "?pageSize=10" + MASK)
	if turn != _turn or listed["code"] != 200:
		return _state_of(listed)
	var there: Dictionary = {}
	for one: Variant in (listed["data"] as Dictionary).get("documents", []):
		if one is Dictionary:
			there[int(String(one.get("name", "")).get_file())] = _read_card(one)
	var worst := State.KEPT
	var rest := range(SaveManager.SLOT_COUNT)
	while not rest.is_empty():
		var index: int = rest.pop_front()
		var how := await _settle(index, there, rest, turn)
		if turn != _turn:
			return worst
		if how == State.OFFLINE or how == State.AGAIN:
			return how
		if how != State.KEPT:
			worst = how
	return worst


## One save. `there` is what is known to be online of all of them; `rest` those
## still to come, to which "keep both" adds one.
func _settle(index: int, there: Dictionary, rest: Array, turn: int) -> State:
	for _try in 4:
		var online: Dictionary = there.get(index, {})
		var answer := {"code": 200, "data": {}}
		match decide(_here(index), _note(index), online):
			"nothing":
				return State.KEPT
			"note":
				_set_note(index, online)
				return State.KEPT
			"newer":
				return State.NEWER
			"send":
				answer = await _send(index, String(online.get("rev", "")))
			"erase_there":
				answer = await _send(index, String(online["rev"]), true)
			"erase_here":
				_set_note(index, online)
				SaveManager.put_aside(index)
				_show_again(index, true)
				return State.KEPT
			"fetch":
				answer = await _fetch(index, turn)
			"ask":
				if _later.has(index):
					return State.OPEN
				var room := _room(there)
				var choice := await _which(index, online, room >= 0)
				if turn != _turn:
					return State.OUT
				if is_playing():
					SaveManager.save_game()
				if choice == "here":
					# As if it had been seen: this one takes its place.
					_set_note(index, {"rev": online["rev"], "play": -1.0})
				elif choice == "both" and room >= 0:
					if not SaveManager.move_save(index, room):
						return State.REFUSED
					(_notes["saves"] as Dictionary).erase(str(room))
					(_notes["saves"] as Dictionary).erase(str(index))
					_write_notes()
					if not rest.has(room):
						rest.append(room)
				elif choice == "online":
					answer = await _fetch(index, turn, true)
				else:
					_later[index] = true
					return State.OPEN
		if turn != _turn:
			return State.OUT
		match int(answer["code"]):
			200:
				if decide(_here(index), _note(index), online) in ["nothing", "note"] or answer.has("done"):
					return State.KEPT
			400, 404, 409, 412:
				# It moved while we looked: look at this one again.
				var fresh := await _store(HTTPClient.METHOD_GET, "/%d?" % index + MASK.trim_prefix("&"))
				if turn != _turn:
					return State.OUT
				if fresh["code"] == 200:
					there[index] = _read_card(fresh["data"])
				elif fresh["code"] == 404:
					there.erase(index)
				else:
					return _state_of(fresh)
			_:
				return _state_of(answer)
	return State.REFUSED


## Only the save in play, and without asking first what is there: the stamp says
## whether it is still ours to write over.
func _send_what_is_new() -> void:
	if not is_in() or _syncing:
		return
	if is_playing():
		SaveManager.save_game()
	var index := SaveManager.slot
	var rev := String(_note(index).get("rev", ""))
	if rev.is_empty() or decide(_here(index), _note(index), {"rev": rev}) != "send" or _later.has(index):
		if rev.is_empty() and not _later.has(index) and bool(_here(index)["exists"]):
			await sync()
		return
	_syncing = true
	var turn := _turn
	var answer := await _send(index, rev)
	_syncing = false
	if turn != _turn or not is_in():
		return
	if answer["code"] in [400, 404, 409, 412]:
		await sync()
	else:
		_become(State.KEPT if answer["code"] == 200 else _state_of(answer))


func _send(index: int, over: String, erased: bool = false) -> Dictionary:
	var text := "" if erased else SaveManager.save_text(index)
	var about := SaveManager.slot_summary(index)
	if not erased and (text.is_empty() or not about["exists"]):
		return {"code": 400, "data": {}}
	var fields := {
		"erased": {"booleanValue": erased},
		"build": {"integerValue": str(BUILD)},
		"play": {"doubleValue": 0.0 if erased else float(about["play_time"])},
		"saved": {"integerValue": str(int(Time.get_unix_time_from_system()) if erased else int(about["saved_unix"]))},
	}
	if not erased:
		fields["level"] = {"integerValue": str(int(about["level"]))}
		fields["world"] = {"integerValue": str(int(about["world"]))}
		fields["stage"] = {"integerValue": str(int(about["stage"]))}
		fields["gold"] = {"stringValue": Num.format(float(about["gold"]))}
		fields["data"] = {"bytesValue": Marshalls.raw_to_base64(pack(text))}
	var turn := _turn
	# In the body and not in the address, where Google's emulator does not read it.
	var answer := await _store(HTTPClient.METHOD_POST, ":commit", {"writes": [{
		"update": {"name": "projects/%s/databases/(default)/documents/players/%s/saves/%d" % [project, uid, index], "fields": fields},
		"currentDocument": {"exists": false} if over.is_empty() else {"updateTime": over}}]})
	var written: Array = (answer["data"] as Dictionary).get("writeResults", [])
	if answer["code"] == 200 and turn == _turn and not written.is_empty():
		_set_note(index, {"rev": String((written[0] as Dictionary).get("updateTime", (answer["data"] as Dictionary).get("commitTime", ""))),
			"play": -1.0 if erased else float(about["play_time"])})
		answer["done"] = true
	return answer


## Take the one online. `anyway` when he has said so himself; if not, it is
## looked at once more, as he may have played on while it was on its way.
func _fetch(index: int, turn: int, anyway: bool = false) -> Dictionary:
	var answer := await _store(HTTPClient.METHOD_GET, _place(index))
	if answer["code"] != 200 or turn != _turn:
		return answer
	var card := _read_card(answer["data"])
	if card["erased"]:
		return {"code": 409, "data": {}}
	if is_playing() and index == SaveManager.slot and not anyway:
		SaveManager.save_game()
	if not anyway and decide(_here(index), _note(index), card) != "fetch":
		return {"code": 409, "data": {}}
	var bytes: Variant = ((answer["data"] as Dictionary).get("fields", {}) as Dictionary).get("data", {}).get("bytesValue", "")
	var text := unpack(Marshalls.base64_to_raw(String(bytes)))
	# What was here is kept beside it, whatever was said.
	if not SaveManager.put_text(index, text):
		return {"code": 422, "data": {}}
	_set_note(index, card)
	_show_again(index)
	answer["done"] = true
	return answer


## The save he is looking at has been changed under him.
func _show_again(index: int, gone: bool = false) -> void:
	if index == SaveManager.slot:
		var playing := is_playing()
		SaveManager.reload()
		if playing:
			Hero.ui_blocking = false
			get_tree().paused = false
			get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn" if gone else "res://scenes/game/game.tscn")
	save_replaced.emit(index)


func _here(index: int) -> Dictionary:
	var about := SaveManager.slot_summary(index)
	return {"exists": about["exists"], "play": about["play_time"], "level": about["level"]}


## An empty save, here and online, or -1.
func _room(there: Dictionary) -> int:
	for index in SaveManager.SLOT_COUNT:
		if not SaveManager.has_save(index) and (not there.has(index) or bool(there[index]["erased"])):
			return index
	return -1


func is_playing() -> bool:
	var scene := get_tree().current_scene
	return scene != null and scene.scene_file_path == "res://scenes/game/game.tscn"


static func pack(text: String) -> PackedByteArray:
	return text.to_utf8_buffer().compress(FileAccess.COMPRESSION_GZIP)


static func unpack(bytes: PackedByteArray) -> String:
	if bytes.is_empty():
		return ""
	return bytes.decompress_dynamic(8 * 1024 * 1024, FileAccess.COMPRESSION_GZIP).get_string_from_utf8()


func _which(index: int, online: Dictionary, room: bool) -> String:
	while get_tree().get_first_node_in_group("curtain") != null and is_playing():
		await get_tree().process_frame
	asking = true
	var card := WhichSave.new(index, SaveManager.slot_summary(index), online, room)
	get_tree().root.add_child(card)
	changed.emit()
	var choice: String = await card.chosen
	asking = false
	return choice


# ------------------------------------------------------------------ now and then

func _process(delta: float) -> void:
	if not is_in() or not is_playing() or get_tree().paused:
		return
	_timer += delta / maxf(Engine.time_scale, 0.01)
	if _timer >= EVERY:
		_timer = 0.0
		_send_what_is_new()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_CLOSE_REQUEST:
			if available():
				leave.call_deferred()  # Nothing can be put on the screen in the middle of this.
		NOTIFICATION_APPLICATION_PAUSED:
			_send_what_is_new()
		NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN:
			if is_in() and int(Time.get_unix_time_from_system()) - _looked > GLANCE:
				sync()


## To the title, or another save: what he has done goes online now.
func on_leaving_the_fight() -> void:
	_send_what_is_new()


## Somebody asked for the account page from inside the game. It is on the title,
## where no fight is going on that another device's save could take the place of.
var page_wanted: bool = false


## Out of the game, with the save sent first if that takes no longer than a
## breath. Asked twice, it goes at once.
func leave() -> void:
	if _leaving or not is_in() or asking:
		get_tree().quit()
		return
	_leaving = true
	var cover := Curtain.new()
	cover.held = true
	cover.words = "Taking him home..."
	get_tree().root.add_child(cover)
	var until := Time.get_ticks_msec() + 5000
	while _syncing and Time.get_ticks_msec() < until and not asking:
		await get_tree().process_frame
	var done: Array = [false]
	var send := func() -> void:
		await _send_what_is_new()
		done[0] = true
	send.call()
	while not done[0] and Time.get_ticks_msec() < until and not asking:
		await get_tree().process_frame
	get_tree().quit()


## Before he goes on: the newest of him may still be on its way here. Waits for
## it, but not for a network that is not there.
func ready_to_play() -> void:
	var cover: Curtain = null
	var waited := 0
	var last := Time.get_ticks_msec()
	while _syncing and waited < 8000:
		if asking:
			if cover != null:
				cover.queue_free()
				cover = null
		else:
			waited += Time.get_ticks_msec() - last
			if cover == null:
				cover = Curtain.new()
				cover.held = true
				cover.words = "Looking for him..."
				get_tree().root.add_child(cover)
		last = Time.get_ticks_msec()
		await get_tree().process_frame
	if cover != null:
		cover.free()


# ------------------------------------------------------------------- over the wire

## All but the save itself: enough to tell which is which.
const MASK := "&mask.fieldPaths=erased&mask.fieldPaths=build&mask.fieldPaths=play&mask.fieldPaths=level&mask.fieldPaths=world&mask.fieldPaths=stage&mask.fieldPaths=gold&mask.fieldPaths=saved"


static func _read_card(data: Dictionary) -> Dictionary:
	var fields: Dictionary = data.get("fields", {})
	var get_it := func(called: String, kind: String, otherwise: Variant) -> Variant:
		var one: Variant = fields.get(called, {})
		return (one as Dictionary).get(kind, otherwise) if one is Dictionary else otherwise
	return {
		"rev": String(data.get("updateTime", "")),
		"erased": bool(get_it.call("erased", "booleanValue", false)),
		"build": int(get_it.call("build", "integerValue", "0")),
		"play": float(get_it.call("play", "doubleValue", get_it.call("play", "integerValue", 0.0))),
		"level": int(get_it.call("level", "integerValue", "1")),
		"world": int(get_it.call("world", "integerValue", "1")),
		"stage": int(get_it.call("stage", "integerValue", "1")),
		"gold": String(get_it.call("gold", "stringValue", "0")),
		"saved": int(get_it.call("saved", "integerValue", "0")),
	}


func _sign_in_url(what: String) -> String:
	return "%s/%s?key=%s" % [sign_in_at, what, key.uri_encode()]


func _place(index: int) -> String:
	return "/%d" % index


## The whole name of something online, as Firestore writes it.
func path_of(what: String) -> String:
	return "projects/%s/databases/(default)/documents/%s" % [project, what]


## A request to anything else in the store than the saves: Board's.
func reach(method: HTTPClient.Method, where: String, body: Variant = null) -> Dictionary:
	return await _store(method, where, body)


## A request to the saves of whoever is logged in.
func _store(method: HTTPClient.Method, where: String, body: Variant = null) -> Dictionary:
	var answer := {"code": 0, "data": {}}
	for _try in 2:
		if not await _have_token():
			return {"code": 401 if state == State.AGAIN else 0, "data": {}}
		var root := "%s/projects/%s/databases/(default)/documents" % [store_at, project.uri_encode()]
		var saves := "" if where.begins_with(":") or where.begins_with("/board/") else "/players/%s/saves" % uid.uri_encode()
		answer = await _ask(method, root + saves + where, body, ["Authorization: Bearer " + _token])
		if answer["code"] != 401:
			return answer
		_token = ""  # It says that one is no good: get another, once.
	return answer


func _have_token() -> bool:
	if not _token.is_empty() and Time.get_unix_time_from_system() < _token_until:
		return true
	if _refresh.is_empty():
		return false
	var turn := _turn
	var answer := await _ask(HTTPClient.METHOD_POST, "%s/token?key=%s" % [token_at, key.uri_encode()],
		"grant_type=refresh_token&refresh_token=" + _refresh.uri_encode(),
		["Content-Type: application/x-www-form-urlencoded"])
	if turn != _turn:
		return false
	if answer["code"] == 200:
		_refresh = answer["data"].get("refresh_token", _refresh)
		_keep_token(answer["data"].get("id_token", ""), answer["data"].get("expires_in", "0"))
		_remember()
		return not _token.is_empty()
	if answer["code"] == 400 and _reason(answer) in ["TOKEN_EXPIRED", "USER_DISABLED", "USER_NOT_FOUND",
			"INVALID_REFRESH_TOKEN", "INVALID_GRANT_TYPE", "MISSING_REFRESH_TOKEN"]:
		# The password was changed elsewhere, or the account is gone.
		_forget()
		_become(State.AGAIN)
	return false


func _keep_token(token: String, seconds: Variant) -> void:
	_token = token
	_token_until = int(Time.get_unix_time_from_system()) + maxi(int(seconds) - 120, 0)


## {"code": 0 for no connection, "data": Dictionary}
func _ask(method: HTTPClient.Method, url: String, body: Variant = null,
		headers: PackedStringArray = []) -> Dictionary:
	var http := HTTPRequest.new()
	http.timeout = TIMEOUT
	http.max_redirects = 0
	http.use_threads = not OS.has_feature("web")
	add_child(http)
	var text := ""
	if body is String:
		text = body
	elif body != null:
		text = JSON.stringify(body)
		headers.append("Content-Type: application/json")
	if http.request(url, headers, method, text) != OK:
		http.queue_free()
		return {"code": 0, "data": {}}
	var got: Array = await http.request_completed
	http.queue_free()
	if int(got[0]) != HTTPRequest.RESULT_SUCCESS:
		return {"code": 0, "data": {}}
	var reader := JSON.new()
	var data: Variant = reader.data if reader.parse((got[3] as PackedByteArray).get_string_from_utf8()) == OK else {}
	return {"code": int(got[1]), "data": data if data is Dictionary else {"list": data} if data is Array else {}}


func _state_of(answer: Dictionary) -> State:
	if state == State.AGAIN or answer["code"] == 401:
		return State.AGAIN
	if answer["code"] == 0 or answer["code"] == 429 or answer["code"] >= 500:
		return State.OFFLINE
	return State.REFUSED


# ------------------------------------------------------------------ on the disk

func _note(index: int) -> Dictionary:
	return (_notes.get("saves", {}) as Dictionary).get(str(index), {})


func _set_note(index: int, card: Dictionary) -> void:
	var saves: Dictionary = _notes.get("saves", {})
	saves[str(index)] = {"rev": card.get("rev", ""), "play": -1.0 if card.get("erased", false) else card.get("play", -1.0)}
	_notes["saves"] = saves
	_write_notes()


## Erased by the player, not merely missing: only then is it erased online too.
func _on_save_erased(index: int) -> void:
	var note := _note(index)
	if note.is_empty():
		return
	note["erased"] = true
	_write_notes()
	sync()


func _notes_path() -> String:
	return SaveManager.folder() + "/sync.json"


func _read_notes() -> Dictionary:
	var file := FileAccess.open(_notes_path(), FileAccess.READ)
	var data: Variant = JSON.parse_string(file.get_as_text()) if file != null else null
	var notes: Dictionary = data if data is Dictionary else {}
	if not notes.get("saves") is Dictionary:
		notes["saves"] = {}
	return notes


func _write_notes() -> void:
	var file := FileAccess.open(_notes_path(), FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(_notes))


func _login_path() -> String:
	return SaveManager.folder() + ".login"


## What keeps him logged in. Never the password. Locked to this device, so that a
## copy of the folder elsewhere is no key to the account.
func _remember() -> void:
	var file := FileAccess.open_encrypted_with_pass(_login_path(), FileAccess.WRITE, _lock())
	if file != null:
		file.store_string(JSON.stringify({"uid": uid, "email": email, "refresh": _refresh}))


func _recall() -> void:
	_notes = _read_notes()
	if FileAccess.file_exists(_login_path()):
		var file := FileAccess.open_encrypted_with_pass(_login_path(), FileAccess.READ, _lock())
		var data: Variant = JSON.parse_string(file.get_as_text()) if file != null else null
		if data is Dictionary:
			uid = String(data.get("uid", ""))
			email = String(data.get("email", ""))
			_refresh = String(data.get("refresh", ""))
	if is_in() and String(_notes.get("owner", "")) in ["", uid]:
		_notes["owner"] = uid
		sync()
	elif not uid.is_empty():
		_forget()
		_become(State.AGAIN)


func _forget() -> void:
	_turn += 1
	uid = ""
	_refresh = ""
	_token = ""
	_later.clear()
	if FileAccess.file_exists(_login_path()):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_login_path()))


static func _lock() -> String:
	return "stick slayer " + OS.get_unique_id()


## For the tests: Google's emulators on this machine, with nobody logged in.
func use_emulators(auth: String, store: String) -> void:
	project = "demo-stick"
	key = "none"
	sign_in_at = auth + "/identitytoolkit.googleapis.com/v1"
	token_at = auth + "/securetoken.googleapis.com/v1"
	store_at = store + "/v1"
	start_again()


## As if the game had just been started.
func start_again() -> void:
	_later.clear()
	_recall()
