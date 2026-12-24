extends Node
## SaveManager - JSON persistence with a rotating backup.
## Autoloaded as "SaveManager", last, so that Hero and the rest all
## exist and are at their defaults before the load lands on top of them.
##
## WHY THREE FILES
##
## An incremental game's save is the player's entire investment, and the most
## likely moment to lose it is a crash or a power cut *during the write* - the
## old file is already gone and the new one is half a file. So a write is:
##
##   1. serialise and write to save_new.json
##   2. read save_new.json back and re-parse it   <- the real check
##   3. delete save_backup.json
##   4. rename save.json      -> save_backup.json
##   5. rename save_new.json  -> save.json
##
## Interrupted at any step, at least one of save.json / save_backup.json is a
## complete, parseable file. Step 2 matters more than it looks: it is the only
## thing that catches a full disk, which otherwise produces a truncated file
## and no error at all.
##
## That holds for a game that crashes. A machine that loses its POWER is worse:
## what was written in the last half minute may not have reached the disk at all,
## and both files come back with their names and nothing in them. A phone put
## away saves twice in a row, so both were that young. (Seen on an Android
## tablet that was switched off hard.) So there are two more, older ones, written
## in turn every minute: one of them has always lain there long enough.
##
## Loading tries save.json, then save_backup.json, then the older ones, and only
## then gives up and starts a fresh game. It never deletes a file it could not read - a save that
## this build cannot parse may be readable by the next one, and silently
## destroying it is unforgivable.

## SAVE SLOTS
##
## Each slot is its own set of three files in user://saves/, so the rotation
## scheme below is per-slot and one slot can never damage another.
##
## The slot a player last used is remembered in a tiny separate file, so
## launching the game continues what they were doing rather than asking every
## time. It lives apart from the saves themselves for the same reason settings
## do: it describes this installation, not a playthrough.
const SLOT_COUNT := 5
const SAVE_DIR := "user://saves"
const LAST_SLOT_PATH := "user://last_slot.txt"
## Where the tests and the simulator keep theirs.
const SCRATCH_DIR := "user://test_saves"

var _dir: String = SAVE_DIR

## Which slot is live. Everything below reads this.
var slot: int = 0


func save_path(for_slot: int = -1) -> String:
	return "%s/slot_%d.json" % [_dir, _slot_or_current(for_slot)]


func backup_path(for_slot: int = -1) -> String:
	return "%s/slot_%d_backup.json" % [_dir, _slot_or_current(for_slot)]


func temp_path(for_slot: int = -1) -> String:
	return "%s/slot_%d_new.json" % [_dir, _slot_or_current(for_slot)]


## The older ones, 0 and 1.
func older_path(which: int, for_slot: int = -1) -> String:
	return "%s/slot_%d_older_%d.json" % [_dir, _slot_or_current(for_slot), which]


## Everything there is of one save, the one to believe first in front.
func _copies(for_slot: int = -1) -> Array[String]:
	var older: Array[String] = [older_path(0, for_slot), older_path(1, for_slot)]
	if FileAccess.file_exists(older[1]) and (not FileAccess.file_exists(older[0])
			or FileAccess.get_modified_time(older[1]) > FileAccess.get_modified_time(older[0])):
		older.reverse()
	var all: Array[String] = [save_path(for_slot), backup_path(for_slot)]
	all.append_array(older)
	return all


## The first of them that can be read, or "".
func _best_copy(for_slot: int = -1) -> String:
	for path: String in _copies(for_slot):
		if not _read(path).is_empty():
			return path
	return ""


func _delete_copies(index: int) -> void:
	for path: String in _copies(index) + [temp_path(index)]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _slot_or_current(for_slot: int) -> int:
	return clampi(slot if for_slot < 0 else for_slot, 0, SLOT_COUNT - 1)

## The brief asks for an autosave every 30 seconds.
const AUTOSAVE_INTERVAL := 30.0
## Seconds between two of the older copies.
const OLDER_EVERY := 60

## While the game is closed he goes on fighting at half the pace, for at most
## eight hours. Without a cap, a fortnight away would skip the game.
const OFFLINE_CAP_SECONDS := 8 * 60 * 60
const OFFLINE_EFFICIENCY := 0.5
## Shorter than this is not "away".
const OFFLINE_FROM := 60

## Set false by the test harness so a headless run cannot stamp on a real
## player's save file.
var autosave_enabled: bool = true

var last_save_unix: int = 0
var last_load_was_backup: bool = false
var last_error: String = ""
## What he earned while the game was closed, until the HUD has told of it: it is
## paid out long before there is a HUD. {"gold", "xp", "seconds", "capped"}
var last_offline: Dictionary = {}

var _timer: float = 0.0
var _saved_on_exit: bool = false
var _written_at: int = 0


func _ready() -> void:
	# Autoloads receive the window's close request, which is the only reliable
	# hook for "the player clicked the X" on desktop.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_dir()
	_recall_slot()
	load_game()
	EventBus.boss_beaten.connect(_on_boss_beaten)


func _process(delta: float) -> void:
	if not autosave_enabled:
		return
	_timer += delta
	if _timer >= AUTOSAVE_INTERVAL:
		_timer = 0.0
		if not _nothing_yet():
			save_game()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_EXIT_TREE:
			_save_on_exit()

		# ON iOS NEITHER OF THE ABOVE EVER ARRIVES.
		#
		# An app that is swiped away or killed under memory pressure is
		# suspended first and terminated later, without a close request and
		# without its tree being torn down. Relying on those two meant a
		# phone player lost up to thirty seconds of Grit every time they
		# switched apps - and worse, lost the timestamp that offline progress
		# is measured from, so the eight hours they were away paid nothing.
		#
		# APPLICATION_PAUSED is the last moment the app is guaranteed to be
		# able to write. Save there, every time, and clear the exit guard so
		# the real exit can still save again later.
		# APPLICATION_PAUSED is the iOS/Android suspend. FOCUS_OUT also fires
		# when the app is merely covered - by the app switcher, a call, or
		# Control Centre - which on iOS is often the last event before a
		# suspend that never sends anything else. Saving on both costs one
		# write and closes the gap.
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT:
			_save_on_background()

		NOTIFICATION_APPLICATION_RESUMED:
			# A phone froze the game rather than closing it: that is being away too.
			if autosave_enabled and is_instance_valid(Hero):
				_award_offline_progress()
			_on_resumed()

		NOTIFICATION_APPLICATION_FOCUS_IN:
			_on_resumed()


## He is still on the title and has never played: a save now would have the title
## offer to go on with nothing, and take up one of the five.
func _nothing_yet() -> bool:
	return Hero.play_time <= 0.0 and not has_save()


## Backgrounded: write now, while we still can.
func _save_on_background() -> void:
	if not autosave_enabled:
		return
	if not is_instance_valid(Hero) or _nothing_yet():
		return
	_timer = 0.0
	# Two of these come at once. The second would push the good backup out.
	if Time.get_ticks_msec() - _written_at < 1000 and _written_at > 0:
		return
	save_game()


## Back in the foreground. The autosave clock restarts from here; the player
## may have been away for hours and the next write should not be instant.
func _on_resumed() -> void:
	_timer = 0.0
	# A suspended app can be terminated without warning, so the exit guard is
	# cleared: the next background or close must be free to save again.
	_saved_on_exit = false


func _save_on_exit() -> void:
	if _saved_on_exit or not autosave_enabled:
		return
	# EXIT_TREE arrives during teardown, by which point a sibling autoload may
	# already be gone. WM_CLOSE_REQUEST (the normal quit path) always arrives
	# first and while everything is still alive, so this guard only ever bites
	# on an abnormal shutdown - where skipping the save is the right answer.
	if not is_instance_valid(Hero) or _nothing_yet():
		return
	_saved_on_exit = true
	save_game()


func _on_boss_beaten(_stage: int, _first: bool) -> void:
	if autosave_enabled:
		_timer = 0.0
		save_game()


# -------------------------------------------------------------------- writing

func save_game() -> bool:
	var payload := {
		"version": Hero.SAVE_VERSION,
		"saved_unix": int(Time.get_unix_time_from_system()),
		"hero": Hero.to_dict(),
		"clan": Clan.to_dict(),
		"achievements": Achievements.to_dict(),
		"cosmetics": Cosmetics.to_dict(),
	}

	if not _write(slot, JSON.stringify(payload, "\t")):
		return false
	last_save_unix = int(payload["saved_unix"])
	_written_at = Time.get_ticks_msec()
	last_error = ""
	EventBus.save_written.emit()
	return true


func _write(index: int, text: String) -> bool:
	_ensure_dir()
	var temp := temp_path(index)
	var live := save_path(index)
	var backup := backup_path(index)

	var out := FileAccess.open(temp, FileAccess.WRITE)
	if out == null:
		return _write_failed("cannot open %s (%s)"
				% [temp, error_string(FileAccess.get_open_error())])
	out.store_string(text)
	out.close()

	# Read it back. This is what catches a disk that accepted the write and
	# then quietly dropped half of it.
	var check := FileAccess.open(temp, FileAccess.READ)
	if check == null:
		return _write_failed("wrote %s but cannot reopen it" % temp)
	var written := check.get_as_text()
	check.close()
	if JSON.parse_string(written) == null:
		return _write_failed("%s did not survive a read-back" % temp)

	var dir := DirAccess.open(_dir)
	if dir == null:
		return _write_failed("cannot open %s" % _dir)

	# Rotate, on bare filenames within the slot directory. Windows will not
	# rename onto an existing file, so the old backup goes first.
	var live_name := live.get_file()
	var backup_name := backup.get_file()
	var temp_name := temp.get_file()

	if dir.file_exists(backup_name):
		dir.remove(backup_name)
	if dir.file_exists(live_name):
		var err := dir.rename(live_name, backup_name)
		if err != OK:
			return _write_failed("cannot rotate save to backup (%s)" % error_string(err))
	var err_final := dir.rename(temp_name, live_name)
	if err_final != OK:
		return _write_failed("cannot promote temp save (%s)" % error_string(err_final))
	_write_older(index, text)
	return true


## In place of the elder of the two, if the younger has lain long enough.
func _write_older(index: int, text: String) -> void:
	var order := _copies(index).slice(2)
	if FileAccess.file_exists(order[0]) \
			and absi(int(Time.get_unix_time_from_system()) - int(FileAccess.get_modified_time(order[0]))) < OLDER_EVERY:
		return
	var file := FileAccess.open(order[1], FileAccess.WRITE)
	if file != null:
		file.store_string(text)


func _write_failed(reason: String) -> bool:
	last_error = reason
	push_error("SaveManager: save failed - %s" % reason)
	EventBus.save_failed.emit(reason)
	return false


# -------------------------------------------------------------------- reading

## Returns true if any save was loaded. A fresh game is not a failure.
func load_game() -> bool:
	last_load_was_backup = false

	var path := _best_copy()
	if path.is_empty():
		return false
	var data := _read(path)
	last_load_was_backup = path != save_path()
	if last_load_was_backup:
		push_warning("SaveManager: main save unreadable, recovered from %s" % path)

	_apply(data)
	EventBus.save_loaded.emit(last_load_was_backup)
	_award_offline_progress()
	return true


func _award_offline_progress() -> void:
	var away := seconds_since_save()
	if away < OFFLINE_FROM:
		return
	last_save_unix = int(Time.get_unix_time_from_system())  # Never the same hours twice.
	var counted := mini(away, OFFLINE_CAP_SECONDS)
	var earned := Hero.income(counted * (OFFLINE_EFFICIENCY + Hero.stat("offline")))
	if earned[0] <= 0.0 and earned[1] <= 0.0:
		return
	Hero.gain_gold(floorf(earned[0]), "offline")
	Hero.gain_xp(floorf(earned[1]))
	last_offline = {"gold": floorf(earned[0]), "xp": floorf(earned[1]),
		"seconds": away, "capped": away > counted}
	EventBus.offline_earnings.emit(
		floorf(earned[0]), floorf(earned[1]), away, away > counted)


func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_warning("SaveManager: cannot open %s" % path)
		return {}
	var text := file.get_as_text()
	file.close()
	return _parse(text, path)


func _parse(text: String, path: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_warning("SaveManager: %s is not valid JSON" % path)
		return {}

	var data: Dictionary = parsed
	var version := int(data.get("version", 0))
	if version <= 0 or version > Hero.SAVE_VERSION:
		# A save from a NEWER build. Refuse rather than mangle it.
		push_warning("SaveManager: %s has unsupported version %d" % [path, version])
		return {}
	return data


func _apply(data: Dictionary) -> void:
	# The clan first: what it does for him is part of his stats.
	var clan: Variant = data.get("clan", {})
	if typeof(clan) == TYPE_DICTIONARY:
		Clan.from_dict(clan)
	var hero: Variant = data.get("hero", {})
	if typeof(hero) == TYPE_DICTIONARY:
		Hero.from_dict(hero)
	# Cosmetics before achievements: "own a cosmetic" is an achievement, so
	# the wrong order would award it a load late.
	var cosmetics: Variant = data.get("cosmetics", {})
	if typeof(cosmetics) == TYPE_DICTIONARY:
		Cosmetics.from_dict(cosmetics)
	var achievements: Variant = data.get("achievements", {})
	if typeof(achievements) == TYPE_DICTIONARY:
		Achievements.from_dict(achievements)
	last_save_unix = int(data.get("saved_unix", 0))


## Seconds since the save was written. Stage 4's offline progress (capped at
## 8 hours at 50% efficiency) is computed from this.
func seconds_since_save() -> int:
	if last_save_unix <= 0:
		return 0
	return maxi(0, int(Time.get_unix_time_from_system()) - last_save_unix)


# ------------------------------------------------------------------ utilities

func has_save(for_slot: int = -1) -> bool:
	return _copies(for_slot).any(func(path: String) -> bool: return FileAccess.file_exists(path))


# ------------------------------------------------------------------- slots

func _ensure_dir() -> void:
	if not DirAccess.dir_exists_absolute(_dir):
		DirAccess.make_dir_recursive_absolute(_dir)


## Switch to another slot and load whatever is in it.
##
## Saves the CURRENT slot first. Someone picking a different save from the
## pause menu has not asked to throw away the one they were playing, and the
## 30-second autosave may be 29 seconds away.
func use_slot(index: int, save_current: bool = true) -> void:
	var wanted := clampi(index, 0, SLOT_COUNT - 1)
	if save_current and autosave_enabled and has_save():
		save_game()
	slot = wanted
	last_offline = {}
	_remember_slot()

	Hero.reset_all()
	Achievements.reset_all()
	Cosmetics.reset_all()
	load_game()


## A one-line summary of a slot, for the chooser, WITHOUT loading it.
##
## Reading the file and pulling four numbers out is far cheaper and far safer
## than loading each slot into the live game to look at it - which would have
## to be undone afterwards, and would fire every signal in the game five times.
func slot_summary(index: int) -> Dictionary:
	var empty := {
		"exists": false, "level": 1, "world": 1, "stage": 1, "gold": 0.0,
		"play_time": 0.0, "saved_unix": 0,
	}
	var best := _best_copy(index)
	var data := _read(best) if not best.is_empty() else {}
	var hero: Variant = data.get("hero")
	if typeof(hero) != TYPE_DICTIONARY:
		return empty
	var h: Dictionary = hero
	return {
		"exists": true,
		"level": int(h.get("level", 1)),
		"world": int(h.get("world", 1)),
		"stage": int(h.get("stage", 1)),
		"gold": float(h.get("gold", 0.0)),
		"play_time": float(h.get("play_time", 0.0)),
		"saved_unix": int(data.get("saved_unix", 0)),
	}


## Erase one slot's files without touching the live game, unless it is the
## slot currently being played - in which case the game is reset too, or the
## next autosave would write it straight back.
func erase_slot(index: int) -> void:
	var target := clampi(index, 0, SLOT_COUNT - 1)
	_delete_copies(target)

	if target == slot:
		Hero.reset_all()
		Achievements.reset_all()
		Cosmetics.reset_all()
		last_save_unix = 0
		_timer = 0.0
	EventBus.save_erased.emit(target)


# ------------------------------------------- for Account, which carries them about

func folder() -> String:
	return _dir


## One save as it is written, or "" if there is none that can be read.
func save_text(index: int) -> String:
	var path := _best_copy(index)
	return "" if path.is_empty() else FileAccess.get_file_as_string(path)


## The first empty one, or -1. The one in play is never empty, written yet or not.
func empty_slot() -> int:
	for index in SLOT_COUNT:
		if not has_save(index) and not (index == slot and Account.is_playing()):
			return index
	return -1


## A save from a file, into an empty one: nothing that is here is lost by it. As
## if it had been written just now, or every loading of it would pay for the
## hours since. Gives the slot, or -1.
func take_in(text: String) -> int:
	var to := empty_slot()
	var data := _parse(text, "a save from a file")
	if to < 0 or typeof(data.get("hero")) != TYPE_DICTIONARY:
		return -1
	data["saved_unix"] = int(Time.get_unix_time_from_system())
	if not _write(to, JSON.stringify(data, "\t")):
		return -1
	if to == slot:
		reload()  # Or he who has done nothing yet is written over it.
	return to


## Put a save from elsewhere here. What was here is kept beside it.
func put_text(index: int, text: String) -> bool:
	if typeof(_parse(text, "a save from online").get("hero")) != TYPE_DICTIONARY:
		return false
	_keep_beside(index)
	return _write(index, text)


## Out of the list, but not off the disk.
func put_aside(index: int) -> void:
	_keep_beside(index)
	_delete_copies(index)


func _keep_beside(index: int) -> void:
	var text := save_text(index)
	if text.is_empty():
		return
	var file := FileAccess.open("%s/slot_%d_before.json" % [_dir, index], FileAccess.WRITE)
	if file != null:
		file.store_string(text)


## To an empty one. If it is the one in play, he plays on in the new place.
func move_save(from: int, to: int) -> bool:
	var text := save_text(from)
	if text.is_empty() or has_save(to) or not _write(to, text):
		return false
	put_aside(from)
	if from == slot:
		slot = to
		_remember_slot()
	return true


## Whatever is on the disk now is what he plays.
func reload() -> void:
	last_offline = {}
	last_save_unix = 0
	_timer = 0.0
	Hero.reset_all()
	Achievements.reset_all()
	Cosmetics.reset_all()
	load_game()


## Another player's saves in place of these, which wait for `before` to be back.
func change_folder(before: String, after: String) -> void:
	if autosave_enabled and has_save():
		save_game()
	var theirs := _dir + "_of_" + after.validate_filename()
	DirAccess.rename_absolute(_dir, _dir + "_of_" + before.validate_filename())
	if DirAccess.dir_exists_absolute(theirs):
		DirAccess.rename_absolute(theirs, _dir)
	_ensure_dir()
	reload()


func _remember_slot() -> void:
	if _dir != SAVE_DIR:
		return  # A test is not where he left off.
	var file := FileAccess.open(LAST_SLOT_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(str(slot))
		file.close()


func _recall_slot() -> void:
	if not FileAccess.file_exists(LAST_SLOT_PATH):
		return
	var file := FileAccess.open(LAST_SLOT_PATH, FileAccess.READ)
	if file == null:
		return
	slot = clampi(int(file.get_as_text().strip_edges()), 0, SLOT_COUNT - 1)
	file.close()


## Keep clear of the real saves from here on. Every test and simulation calls
## this before anything else: most of them begin with wipe(), and one run by
## hand, without a folder of its own, would have wiped somebody's game.
func use_scratch_folder() -> void:
	_dir = SCRATCH_DIR
	_ensure_dir()


## Delete every save file and reset progression. Used by "New Game" and by the
## test harness; always confirm with the player before calling it.
func wipe() -> void:
	_delete_copies(slot)
	Hero.reset_all()
	Achievements.reset_all()
	Cosmetics.reset_all()
	last_save_unix = 0
	_timer = 0.0


## Absolute path of the save directory, for the settings screen's
## "open save folder" button in Stage 6.
func save_directory() -> String:
	return ProjectSettings.globalize_path("user://")
