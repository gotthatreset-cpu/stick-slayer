extends Node
## ZoneManager - the lands a world is made of, and which one he is in.
## Autoloaded as "ZoneManager". Data only: data/zones.json has their light and
## air, data/monsters.json who lives in them, Hero.land_of() which stage is where.

const DATA_PATH := "res://data/zones.json"

var zones: Array[Dictionary] = []
## What each world is like on top of its lands: autumn, a night of lanterns ...
var themes: Array[Dictionary] = []
var current_index: int = 0

var _load_errors: Array[String] = []
var _last_emitted: int = -1


func _ready() -> void:
	_load_data()
	EventBus.stage_changed.connect(_on_stage_changed)
	# Announce the starting zone once, so listeners that came up before us are
	# not left showing a blank zone name.
	_set_index(0, true)


func _load_data() -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	if typeof(parsed) != TYPE_DICTIONARY:
		_fail("%s cannot be read" % DATA_PATH)
		return
	var root: Dictionary = parsed
	for raw: Variant in root.get("zones", []):
		if typeof(raw) == TYPE_DICTIONARY and not String((raw as Dictionary).get("id", "")).is_empty():
			zones.append(raw)
		else:
			_fail("a land with no id")
	for raw: Variant in root.get("themes", []):
		themes.append(raw)
	if zones.is_empty():
		_fail("no lands")


func _fail(message: String) -> void:
	_load_errors.append(message)
	push_error("ZoneManager: %s" % message)


func load_errors() -> Array[String]:
	return _load_errors.duplicate()


# ------------------------------------------------------------------- accessors

func zone_count() -> int:
	return zones.size()


func zone(index: int) -> Dictionary:
	if zones.is_empty():
		return {}
	return zones[clampi(index, 0, zones.size() - 1)]


func current() -> Dictionary:
	return zone(current_index)


func zone_name(index: int) -> String:
	return String(zone(index).get("name", ""))


## What world `which` (from 1) is like. They come round again, the first one,
## which is only itself, not so often.
func theme(which: int) -> Dictionary:
	if themes.is_empty():
		return {}
	return themes[(which - 1) % themes.size()]


# --------------------------------------------------------------------- where

func _on_stage_changed(_stage: int) -> void:
	_set_index(Hero.land_of(), false)


func _set_index(index: int, force: bool) -> void:
	current_index = clampi(index, 0, maxi(zones.size() - 1, 0))
	if force or current_index != _last_emitted:
		_last_emitted = current_index
		EventBus.zone_changed.emit(current_index, zone_name(current_index))
