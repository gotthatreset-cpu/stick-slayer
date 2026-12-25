extends Node
## One player on several devices, against Google's emulators on this machine:
## docs/ACCOUNTS.md says how to start those.
##
##   godot --headless --path . res://scenes/test/try_account.tscn
##
## With "-- real" behind it, one made-up player goes through the short of it in
## the project of data/online.json, and is deleted again at the end.

const AUTH := "http://127.0.0.1:9099"
const STORE := "http://127.0.0.1:8085"
const WORD := "made-up-word"

var _real: bool = false
var _failed: int = 0
var _checks: int = 0
var _mark: String = str(int(Time.get_unix_time_from_system() * 1000.0))


func _ready() -> void:
	SaveManager.use_scratch_folder()
	SaveManager.autosave_enabled = false
	Achievements.auto_check = false
	AudioManager.enabled = false
	for one: String in ["phone", "pc", "tablet", "shared", "guest"]:
		_clean(one)
	_real = "real" in OS.get_cmdline_user_args()
	if _real:
		await _go_real()
	else:
		await _go()
	print("--- %d checks, %d failed ---" % [_checks, _failed])
	get_tree().quit(1 if _failed > 0 else 0)


func _ok(good: bool, what: String) -> void:
	_checks += 1
	_failed += int(not good)
	print("  [%s] %s" % ["ok" if good else "FAIL", what])


func _clean(device: String) -> void:
	for folder: String in DirAccess.get_directories_at("user://"):
		if folder.begins_with("dev_" + device):
			for file: String in DirAccess.get_files_at("user://" + folder):
				DirAccess.remove_absolute("user://%s/%s" % [folder, file])
			DirAccess.remove_absolute("user://" + folder)
	if FileAccess.file_exists("user://dev_%s.login" % device):
		DirAccess.remove_absolute("user://dev_%s.login" % device)


## Put this one down and take up that one: the game starts there.
func _on(device: String) -> void:
	await _quiet()
	SaveManager._dir = "user://dev_" + device
	SaveManager._ensure_dir()
	SaveManager.slot = 0
	SaveManager.reload()
	Account._turn += 1
	Account.uid = ""
	Account.email = ""
	Account._refresh = ""
	Account._token = ""
	Account._later.clear()
	if not _real:
		Account.project = "demo-stick"
		Account.key = "none"
		Account.sign_in_at = AUTH + "/identitytoolkit.googleapis.com/v1"
		Account.token_at = AUTH + "/securetoken.googleapis.com/v1"
		Account.store_at = STORE + "/v1"
	Account.state = Account.State.OUT
	Account._recall()
	await _quiet()


func _quiet() -> void:
	for _i in 3:
		await get_tree().process_frame
	while Account.is_busy() and not Account.asking:
		await get_tree().process_frame


func _play(seconds: float, level: int) -> void:
	Hero.play_time += seconds
	Hero.level = level
	SaveManager.save_game()


func _sync(choice: String = "") -> void:
	Account.sync(true)
	await _quiet()
	if Account.asking:
		_ok(not choice.is_empty(), "he is asked which one")
		(get_tree().get_first_node_in_group("which_save") as WhichSave)._choose(choice if not choice.is_empty() else "later")
		await _quiet()
	elif not choice.is_empty():
		_ok(false, "he is asked which one")


func _level(slot: int = 0) -> int:
	return int(SaveManager.slot_summary(slot)["level"]) if SaveManager.has_save(slot) else 0


func _go() -> void:
	var ann := "ann%s@example.com" % _mark
	var bob := "bob%s@example.com" % _mark
	print("logging in")
	await _on("phone")
	_play(100.0, 7)
	_ok(not (await Account.register("nobody", WORD)).is_empty(), "no address, no account")
	_ok(not (await Account.register(ann, "short")).is_empty(), "nor with a short password")
	_ok(not (await Account.log_in(ann, WORD)).is_empty(), "nor can one log in before there is one")
	_ok((await Account.register(ann, WORD)).is_empty(), "registered")
	await _quiet()
	_ok(Account.is_in() and Account.state == Account.State.KEPT, "and in, with the save online: %s" % Account.words())
	var login := FileAccess.get_file_as_bytes("user://dev_phone.login").get_string_from_ascii()
	_ok(not login.contains(Account._refresh) and not login.contains(WORD), "nothing of it can be read off the disk")
	await _on("pc")
	_ok(not SaveManager.has_save(), "a new PC knows nothing of him")
	_ok((await Account.register(ann, WORD)).contains("already"), "one address, one account")
	_ok((await Account.log_in(ann, WORD + "x")).contains("not right"), "a wrong password is refused")
	_ok((await Account.log_in(" " + ann + " ", WORD)).is_empty(), "the right one is not")
	await _quiet()
	_ok(_level() == 7 and Hero.level == 7, "and there he is, level %d" % Hero.level)

	print("back and forth")
	_play(60.0, 9)
	await Account._send_what_is_new()
	_ok(Account.state == Account.State.KEPT, "the PC sends what is new")
	await _on("phone")
	_ok(Account.is_in(), "the phone is still logged in")
	_ok(_level() == 9 and Hero.level == 9, "and has him as he left the PC")
	var rev := String(Account._note(0)["rev"])
	await _sync()
	_ok(String(Account._note(0)["rev"]) == rev, "nothing new, nothing written")
	Hero.gain_gold(5.0, "offline")
	SaveManager.save_game()
	await _sync()
	_ok(String(Account._note(0)["rev"]) == rev, "what he earned while away is not a second game")

	print("both at once")
	_play(50.0, 11)
	SaveManager.save_game()
	await _on("pc")  # Has not heard of it, and the phone has not sent it.
	_play(70.0, 12)
	await _sync()
	await _on("phone")
	_ok(Account.asking, "played on both: the phone asks as it starts")
	if Account.asking:
		(get_tree().get_first_node_in_group("which_save") as WhichSave)._choose("later")
	await _quiet()
	_ok(_level() == 11 and Account.state == Account.State.OPEN, "later: nothing is lost, and it says so")
	await _sync("both")
	_ok(_level(0) == 12 and _level(1) == 11, "both: levels %d and %d" % [_level(0), _level(1)])
	_ok(SaveManager.slot == 1 and Hero.level == 11, "and he plays on as he was, in the other save")
	await _on("pc")
	_ok(_level(0) == 12 and _level(1) == 11, "and the PC has both")
	_play(50.0, 14)
	await _sync()
	await _on("tablet")
	_ok((await Account.log_in(ann, WORD)).is_empty(), "a third device")
	await _quiet()
	_ok(_level(0) == 14 and _level(1) == 11, "has both as well")
	await _on("phone")
	_play(40.0, 15)
	await _sync()
	await _on("pc")
	_ok(_level(0) == 15, "from hand to hand")
	_play(40.0, 16)
	await _sync()
	SaveManager.use_slot(0)
	# The tablet went on by itself meanwhile, from an older one.
	SaveManager._dir = "user://dev_tablet"
	SaveManager.reload()
	_play(99.0, 20)
	await _on("tablet")
	(get_tree().get_first_node_in_group("which_save") as WhichSave)._choose("here")
	await _quiet()
	await _on("pc")
	_ok(_level(0) == 20, "this device's: the other one follows")
	_play(30.0, 21)
	SaveManager._dir = "user://dev_tablet"
	SaveManager.reload()
	_play(33.0, 30)
	await _on("tablet")
	await _sync()
	await _on("pc")
	(get_tree().get_first_node_in_group("which_save") as WhichSave)._choose("online")
	await _quiet()
	_ok(_level(0) == 30 and Hero.level == 30, "the online one: it is here")
	_ok(FileAccess.get_file_as_string("user://dev_pc/slot_0_before.json").contains("\"level\""), "and what was here lies beside it")

	print("while he sends, another does")
	await _on("tablet")
	_play(20.0, 31)
	var note: Dictionary = Account._notes["saves"]["0"]
	note["rev"] = "2020-01-01T00:00:00.000000Z"
	Account._send_what_is_new()
	await _quiet()
	for _i in 200:
		await get_tree().process_frame
	_ok(Account.asking, "a stamp that is not the newest writes over nothing")
	if Account.asking:
		(get_tree().get_first_node_in_group("which_save") as WhichSave)._choose("here")
	await _quiet()

	print("erasing")
	await _on("pc")
	_ok(_level(0) == 31, "the PC is up to date")
	SaveManager.erase_slot(1)
	await _quiet()
	_ok(not SaveManager.has_save(1), "erased on the PC")
	await _on("tablet")
	_ok(not SaveManager.has_save(1) and _level(0) == 31, "and so on the tablet, and only that one")
	_ok(FileAccess.file_exists("user://dev_tablet/slot_1_before.json"), "but it is still beside the others there")
	SaveManager.use_slot(1)
	_play(200.0, 3)
	await _sync()
	await _on("pc")
	_ok(_level(1) == 3, "somebody new in its place is on both")
	DirAccess.remove_absolute("user://dev_pc/slot_1.json")
	DirAccess.remove_absolute("user://dev_pc/slot_1_backup.json")
	await _sync()
	_ok(_level(1) == 3, "a file that is only missing comes back, and is erased nowhere")

	print("no network")
	Account.store_at = "http://127.0.0.1:9"
	_play(30.0, 33)
	await _sync()
	_ok(Account.state == Account.State.OFFLINE and _level(0) == 33 and Account.is_in(), "without one he plays on: %s" % Account.words())
	SaveManager.erase_slot(1)
	await _quiet()
	Account.store_at = STORE + "/v1"
	await _sync()
	_ok(Account.state == Account.State.KEPT, "with one again it goes online")
	await _on("tablet")
	_ok(_level(0) == 33 and not SaveManager.has_save(1), "with what was erased meanwhile")
	Account._token_until = 0
	await _sync()
	_ok(Account.state == Account.State.KEPT, "a login that ran out is renewed")

	print("things that are wrong")
	var there := await Account._store(HTTPClient.METHOD_GET, "/0")
	var fields: Dictionary = there["data"]["fields"]
	fields["build"] = {"integerValue": "99999"}
	fields["play"] = {"doubleValue": 99999.0}
	await Account._store(HTTPClient.METHOD_PATCH, "/0", {"fields": fields})
	await _sync()
	_ok(Account.state == Account.State.NEWER and _level(0) == 33, "from a newer game: left alone, both of them")
	fields["build"] = {"integerValue": str(Account.BUILD)}
	fields["data"] = {"bytesValue": Marshalls.utf8_to_base64("not a save at all")}
	await Account._store(HTTPClient.METHOD_PATCH, "/0", {"fields": fields})
	await _sync()
	_ok(_level(0) == 33 and Hero.level == 33, "a broken one never takes the place of a good one: %s" % Account.words())

	print("two people, one device")
	await _on("shared")
	_play(100.0, 5)
	await Account.register(bob, WORD)
	await _quiet()
	await Account.log_out()
	_ok(not Account.is_in() and _level(0) == 5, "logged out, his saves are still there")
	await Account.log_in(ann, WORD)
	await _quiet()
	_ok(_level(0) != 5, "hers are not his (level %d)" % _level(0))
	await Account.log_out()
	await Account.log_in(bob, WORD)
	await _quiet()
	_ok(_level(0) == 5 and Hero.level == 5 and not SaveManager.has_save(1), "and his are back when he is")

	print("the end of it")
	_ok((await Account.forgot(bob)).is_empty() and (await Account.forgot("nobody%s@example.com" % _mark)).is_empty(),
		"a lost password: the same answer whether there is an account or not")
	await _the_board()
	_ok((await Account.delete_account("wrong word")).contains("not right") and Account.is_in(), "nobody deletes it without the password")
	_ok((await Account.delete_account(WORD)).is_empty() and not Account.is_in(), "with it, it is gone")
	_ok(Board.title.is_empty() and Board.rows.is_empty(), "and his name with it")
	_ok(_level(0) == 5, "his saves here are not")
	_ok(not (await Account.log_in(bob, WORD)).is_empty(), "and there is nobody to log in as")
	_ok((await Account.register(bob, WORD)).is_empty(), "he may come back")
	await _quiet()
	_ok(Account.state == Account.State.KEPT and _level(0) == 5, "with what he has")


## The same against Google itself. The lost password is left out: it would send
## a letter to nobody.
## Everybody on one list, whoever they are.
func _the_board() -> void:
	print("-- the leaderboard")
	var me := Account.email
	Hero.counters["furthest"] = 230.0
	_ok(Board.known and Board.title.is_empty(), "an account from before has no name, and is asked for one")
	Board.look()
	await _till(func() -> bool: return Board.state == Board.State.HERE)
	_ok(Board.rows.all(func(row: Dictionary) -> bool: return row["who"] != Account.uid), "and is not on the list without one")
	_ok(not (await Board.call_him("x")).is_empty(), "one letter is no name")
	_ok((await Board.call_him("Old  Bones")).is_empty() and Board.title == "Old Bones", "he is Old Bones now")
	var first := Account.uid
	await _on("guest")
	Hero.play_time = 100.0
	Hero.counters["furthest"] = 990.0
	SaveManager.save_game()
	Board.will_be("Ștefan 7")
	_ok((await Account.register("board" + _mark + "@example.com", WORD)).is_empty(), "somebody else, with a name from the start")
	await _till(func() -> bool: return Board.title == "Ștefan 7")
	_ok(Board.title == "Ștefan 7", "who has it: '%s'" % Board.title)
	var second := Account.uid
	Board.look()
	await _till(func() -> bool: return Board.state == Board.State.HERE)
	var order: Array = Board.rows.map(func(row: Dictionary) -> String: return row["who"])
	_ok(order.has(first) and order.has(second) and order.find(second) < order.find(first), "both are on it, the further one first (%d in all)" % order.size())
	_ok(int(Board.rows[order.find(second)]["depth"]) == 990, "with how far he has come")
	Hero.counters["furthest"] = 1100.0
	Board._looked = -INF
	Board.look()
	await _till(func() -> bool: return Board.state == Board.State.HERE)
	_ok(int(Board.rows.filter(func(row: Dictionary) -> bool: return row["who"] == second)[0]["depth"]) == 1100, "further on, the list knows")
	_ok((await Board.leave_it()).is_empty() and Board.title.is_empty(), "he can take himself off it")
	Board.look()
	await _till(func() -> bool: return Board.state == Board.State.HERE)
	_ok(Board.rows.all(func(row: Dictionary) -> bool: return row["who"] != second), "and is gone from it")
	await _on("shared")
	await _till(func() -> bool: return Board.known)
	_ok(Account.email == me and Board.title == "Old Bones", "on another device he is still called that: '%s'" % Board.title)


func _till(what: Callable) -> void:
	for _i in 600:
		if what.call():
			return
		await get_tree().process_frame


func _go_real() -> void:
	var word := Crypto.new().generate_random_bytes(12).hex_encode()
	var ann := "test%s@example.com" % _mark
	_ok(Account.available(), "there is a project: %s" % Account.project)
	await _on("phone")
	_play(100.0, 7)
	_ok(not (await Account.log_in(ann, word)).is_empty(), "nobody can log in before there is an account")
	var said := await Account.register(ann, word)
	_ok(said.is_empty(), "registered %s" % said)
	if not said.is_empty():
		return
	await _quiet()
	_ok(Account.is_in() and Account.state == Account.State.KEPT, "and in, with the save online: %s" % Account.words())
	await _on("pc")
	_ok((await Account.register(ann, word)).contains("already"), "one address, one account")
	_ok((await Account.log_in(ann, word + "x")).contains("not right"), "a wrong password is refused")
	_ok((await Account.log_in(ann, word)).is_empty(), "the right one is not")
	await _quiet()
	_ok(_level() == 7 and Hero.level == 7, "the PC has him as the phone left him, level %d" % Hero.level)
	_play(60.0, 9)
	await _sync()
	await _on("phone")
	_ok(_level() == 9 and Hero.level == 9, "and the phone as the PC did, level %d" % Hero.level)
	_play(50.0, 11)
	SaveManager.save_game()
	await _on("pc")
	_play(70.0, 12)
	await _sync()
	await _on("phone")
	_ok(Account.asking, "played on both: he is asked")
	if Account.asking:
		(get_tree().get_first_node_in_group("which_save") as WhichSave)._choose("both")
	await _quiet()
	_ok(_level(0) == 12 and _level(1) == 11, "both: levels %d and %d" % [_level(0), _level(1)])
	Account._token_until = 0
	await _sync()
	_ok(Account.state == Account.State.KEPT, "a login that ran out is renewed: %s" % Account.words())
	var mine := Account.uid
	Account.uid = "somebody_else"
	var peek := await Account._store(HTTPClient.METHOD_GET, "/0")
	var poke := await Account._store(HTTPClient.METHOD_PATCH, "/0", {"fields": {"level": {"integerValue": "1"}}})
	Account.uid = mine
	_ok(int(peek["code"]) == 403 and int(poke["code"]) == 403, "another player's saves are shut: %s and %s" % [peek["code"], poke["code"]])
	SaveManager.erase_slot(1)
	await _quiet()
	await _on("pc")
	_ok(not SaveManager.has_save(1) and _level(0) == 12, "erased on one, erased on the other")
	_ok((await Board.call_him("T %s" % _mark)).is_empty() and Board.title == "T %s" % _mark, "he has a name on the leaderboard: '%s'" % Board.title)
	Board._looked = -INF
	await Board.look()
	await _till(func() -> bool: return Board.state == Board.State.HERE)
	_ok(Board.rows.any(func(row: Dictionary) -> bool: return row["who"] == Account.uid), "and is among its %d" % Board.rows.size())
	_ok((await Board.leave_it()).is_empty() and Board.title.is_empty(), "and off it again")
	Board._looked = -INF
	await Board.look()
	await _till(func() -> bool: return Board.state == Board.State.HERE)
	_ok(Board.rows.all(func(row: Dictionary) -> bool: return row["who"] != Account.uid), "nothing of him stays on it")
	_ok(not (await Account.delete_account("wrong word")).is_empty() and Account.is_in(), "nobody deletes it without the password")
	said = await Account.delete_account(word)
	_ok(said.is_empty() and not Account.is_in(), "deleted, %s %s" % [ann, said])
	_ok(not (await Account.log_in(ann, word)).is_empty(), "and there is nobody to log in as")
	_ok(_level(0) == 12, "his saves here are not gone")
