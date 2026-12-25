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
	"spirits": "res://data/spirits.json",
	"automator": "res://data/automator.json",
	"paths": "res://data/paths.json",
	"traits": "res://data/traits.json",
	"artifacts": "res://data/artifacts.json",
	"trials": "res://data/trials.json",
}

var monsters: Dictionary = {}
## Land id -> the kinds that live there, and who rules it.
var lands: Dictionary = {}
var slots: Array[Dictionary] = []
var bonuses: Array[Dictionary] = []
## In the order of the bar.
var skills: Array[Dictionary] = []
var tree: Array[Dictionary] = []
## The constellations: name, colour, middle. And how far out it goes.
var tree_groups: Array[Dictionary] = []
var tree_arms: Array[Dictionary] = []
## The tree with the branches of the five paths on it, those last.
var whole_tree: Array[Dictionary] = []
var tree_reach: float = 7.0
## What he can do by himself: "omens", "orders", and the "nodes" they are bought
## as. The ids of those begin with "au_", and tree_node() knows them too.
var automator: Dictionary = {}
var bazaar: Array[Dictionary] = []
## Who takes Embers, and who takes Suns. See data/spirits.json.
var guardians: Array[Dictionary] = []
var elders: Array[Dictionary] = []
## The five paths, each with its "skills" and its "nodes", which are branches of the
## tree: see data/paths.json. The ids of those begin with "pa_".
var paths: Array[Dictionary] = []
var path_rules: Dictionary = {}
## What a world can be like, and what bosses leave behind.
var traits: Dictionary = {}
var artifacts: Array[Dictionary] = []
var artifact_rules: Dictionary = {}
## Timed challenges: see data/trials.json.
var trials: Array[Dictionary] = []
var trial_rules: Dictionary = {}
## Every number that decides how long the game takes. See data/balance.json.
var balance: Dictionary = {}

var _skill: Dictionary = {}
var _node: Dictionary = {}
var _slot: Dictionary = {}
var _line: Dictionary = {}
var _spirit: Dictionary = {}
var _path: Dictionary = {}
var _artifact: Dictionary = {}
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
	var sky := _read("tree")
	tree.assign(sky.get("nodes", []))
	tree_groups.assign(sky.get("groups", []))
	tree_arms.assign(sky.get("arms", []))
	tree_reach = float(sky.get("reach", 7.0))
	whole_tree = tree.duplicate()
	for one: Dictionary in tree:
		_node[String(one["id"])] = one
	automator = _read("automator")
	for one: Dictionary in automator["nodes"]:
		_node[String(one["id"])] = one
	for what: String in ["omens", "orders"]:
		for one: Dictionary in automator[what]:
			_line[what.trim_suffix("s") + " " + String(one["id"])] = one
	path_rules = _read("paths")
	paths.assign(path_rules["paths"])
	for path_: Dictionary in paths:
		_path[String(path_["id"])] = path_
		for one: Dictionary in path_["skills"]:
			one["path"] = path_["id"]
			_skill[String(one["id"])] = one
			# The Automator can be told to use it, once he has learnt it.
			var order := {"id": one["id"], "name": one["name"], "words": "Uses %s, unless it would be wasted." % one["name"],
				"icon": "skill:" + String(one["id"]), "path": path_["id"]}
			automator["orders"].append(order)
			_line["order " + String(one["id"])] = order
		for one: Dictionary in path_["nodes"]:
			_node[String(one["id"])] = one
			whole_tree.append(one)
	traits = _read("traits")
	artifact_rules = _read("artifacts")
	artifacts.assign(artifact_rules["artifacts"])
	for one: Dictionary in artifacts:
		_artifact[String(one["id"])] = one
	trial_rules = _read("trials")
	trials.assign(trial_rules["trials"])
	bazaar.assign(_read("bazaar").get("goods", []))
	balance = _read("balance")
	found = _read("spirits")
	guardians.assign(found.get("guardians", []))
	elders.assign(found.get("elders", []))
	for one: Dictionary in guardians + elders:
		_spirit[String(one["id"])] = one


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


func path(id: String) -> Dictionary:
	return _path.get(id, {})


func artifact(id: String) -> Dictionary:
	return _artifact.get(id, {})


func trial(id: String) -> Dictionary:
	for one: Dictionary in trials:
		if one["id"] == id:
			return one
	return {}


func tree_node(id: String) -> Dictionary:
	return _node.get(id, {})


## The node that teaches a skill, or "" if he was born with it.
func teacher(id: String) -> String:
	for data: Dictionary in whole_tree:
		for effect: Dictionary in data["effects"]:
			if effect["op"] == "skill" and effect["stat"] == id:
				return data["id"]
	return ""


## An "omen" or an "order" of the Automator's.
func line_part(what: String, id: String) -> Dictionary:
	return _line.get(what + " " + id, {})


## A guardian or an elder.
func spirit(id: String) -> Dictionary:
	return _spirit.get(id, {})


func slot(id: String) -> Dictionary:
	return _slot.get(id, {})


func bonus(id: String) -> Dictionary:
	for one: Dictionary in bonuses:
		if one["id"] == id:
			return one
	return {}
