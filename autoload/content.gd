extends Node
## Content - everything in data/*.json that is not a place or a cosmetic.
## Autoloaded as "Content", before Hero. Data only; it never changes.

const PATHS := {
	"monsters": "res://data/monsters.json",
	"gear": "res://data/gear.json",
	"skills": "res://data/skills.json",
	"tree": "res://data/tree.json",
	"bazaar": "res://data/bazaar.json",
	"balance": "res://data/balance.json",
}

var monsters: Dictionary = {}
## Land id -> the kinds that live there, and who rules it.
var lands: Dictionary = {}
var slots: Array[Dictionary] = []
var bonuses: Array[Dictionary] = []
## In the order of the bar.
var skills: Array[Dictionary] = []
var tree: Array[Dictionary] = []
var bazaar: Array[Dictionary] = []
## Every number that decides how long the game takes. See data/balance.json.
var balance: Dictionary = {}

var _skill: Dictionary = {}
var _node: Dictionary = {}
var _slot: Dictionary = {}
var _errors: Array[String] = []


func _ready() -> void:
	var found := _read("monsters")
	monsters = found.get("monsters", {})
	lands = found.get("lands", {})
	found = _read("gear")
	slots.assign(found.get("slots", []))
	bonuses.assign(found.get("bonuses", []))
	for one: Dictionary in slots:
		_slot[String(one["id"])] = one
	skills.assign(_read("skills").get("skills", []))
	for one: Dictionary in skills:
		_skill[String(one["id"])] = one
	tree.assign(_read("tree").get("nodes", []))
	for one: Dictionary in tree:
		_node[String(one["id"])] = one
	bazaar.assign(_read("bazaar").get("goods", []))
	balance = _read("balance")


func _read(what: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATHS[what]))
	if typeof(parsed) != TYPE_DICTIONARY:
		_errors.append("%s is not a JSON object" % PATHS[what])
		push_error("Content: " + _errors.back())
		return {}
	return parsed


func load_errors() -> Array[String]:
	return _errors.duplicate()


func number(key: String, fallback: float = 0.0) -> float:
	return float(balance.get(key, fallback))


func monster(kind: String) -> Dictionary:
	return monsters.get(kind, {})


func skill(id: String) -> Dictionary:
	return _skill.get(id, {})


func tree_node(id: String) -> Dictionary:
	return _node.get(id, {})


func slot(id: String) -> Dictionary:
	return _slot.get(id, {})


func bonus(id: String) -> Dictionary:
	for one: Dictionary in bonuses:
		if one["id"] == id:
			return one
	return {}
