extends Node
## Unlocks - what of the game he has got to yet. Autoloaded as "Unlocks".
##
## Nothing is shown before it is of use: a page has no tab, a skill no square and
## a fuel no bar until has() says so. Once something has opened it stays open:
## that is noted in Hero.counters, which nothing resets, and check() says it out
## loud (EventBus.unlocked) the one time it happens. A save from before all this
## finds everything it had already open, and hears nothing.

## Order: what is said first when two open together. `icon` is a TreeIcons one.
const ALL: Array[Dictionary] = [
	{"id": "tree", "name": "The skill tree", "words": "A level is a point. Spend it there.", "icon": "tab_tree", "colour": "#8478a8"},
	{"id": "bazaar", "name": "The Bazaar", "words": "Stardust buys things there. Under Pause.", "icon": "tab_bazaar", "colour": "#b98bff"},
	{"id": "looks", "name": "Looks", "words": "New clothes for him. In Settings.", "icon": "tab_looks", "colour": "#d68650"},
	{"id": "deeds", "name": "Deeds", "words": "What he has done, and what it pays.", "icon": "tab_deeds", "colour": "#c9952e"},
	{"id": "skills", "name": "The skills page", "words": "All he knows, in one place.", "icon": "tab_skills", "colour": "#c3534b"},
	{"id": "mana", "name": "Mana", "words": "It pays for cries and spells, and comes back by itself.", "icon": "mana", "colour": "#5cc0ff"},
	{"id": "board", "name": "The leaderboard", "words": "Who has come the furthest of all.", "icon": "crown", "colour": "#ffce4a"},
	{"id": "path", "name": "The five paths", "words": "New branches on the tree. Vampire, werewolf, reaper ... become one.", "icon": "tab_path", "colour": "#9a8fd0"},
	{"id": "artifacts", "name": "Artifacts", "words": "Bosses leave shards. Make something of them, under Gear.", "icon": "shard", "colour": "#6fb3a8"},
	{"id": "trials", "name": "Challenges", "words": "Against the clock, for medals. Under Worlds.", "icon": "trial", "colour": "#d6a83c"},
	{"id": "planner", "name": "Plans for the tree", "words": "They spend his points for you. On the tree.", "icon": "plan", "colour": "#8478a8"},
	{"id": "worlds", "name": "Worlds", "words": "There is more than one.", "icon": "tab_worlds", "colour": "#4c8a84"},
	{"id": "ascension", "name": "Ascension", "words": "Back to the start, and stronger. In Worlds.", "icon": "ember", "colour": "#ff8a3c"},
	{"id": "clan", "name": "The clan", "words": "The dead would follow him now.", "icon": "tab_clan", "colour": "#8a3a3a"},
	{"id": "clan_hall", "name": "The clan's hall", "words": "Build it. Every room helps.", "icon": "anvil", "colour": "#8a3a3a"},
	{"id": "clan_god", "name": "The god below", "words": "Something sleeps under the hall.", "icon": "god", "colour": "#8a3a3a"},
	{"id": "clan_war", "name": "Clan wars", "words": "Other clans have taken notice.", "icon": "war", "colour": "#8a3a3a"},
	{"id": "transcension", "name": "Transcension", "words": "Let go of even more. In Worlds.", "icon": "sun", "colour": "#ffce4a"},
]
## Said once this has been opened: the note that this save has been looked over.
const LOOKED := "open_all"


func _ready() -> void:
	EventBus.save_loaded.connect(func(_was_backup: bool) -> void: look_over())


func has(id: String) -> bool:
	return Hero.counter_of("open_" + id) > 0.0 or _now(id)


## By what he has, without looking at what was noted.
func _now(id: String) -> bool:
	match id:
		"tree":
			return Hero.level > 1 or not Hero.nodes.is_empty()
		"bazaar":
			return Hero.stardust > 0 or Hero.counter_of("stardust") > 0.0
		"looks":
			return Hero.stardust >= 4 or Achievements.read_stat("cosmetics_owned") > 0.0
		"deeds":
			return Achievements.earned_count() > 0
		"skills":
			return Hero.known_skills().size() > 1 or Hero.has_autopilot()
		"mana":
			for one: String in Hero.known_skills():
				if Hero.skill_number(one, "mana") > 0.0:
					return true
			return false
		"board":
			return Account.available() and Hero.counter_of("bosses") >= 2.0
		"path":
			return Hero.path_is_open()
		"artifacts":
			return Hero.counter_of("shards") >= float(Content.artifact_rules["make_first"]) or not Hero.artifacts.is_empty()
		"planner":
			return Hero.nodes.size() >= 14
		"trials":
			return Trial.is_open()
		"worlds":
			return _now("ascension") or _now("trials")
		"ascension":
			return maxf(Hero.crowns, Hero.counter_of("most_crowns")) >= 1.0 or Hero.can_ascend() \
				or Hero.counter_of("ascensions") > 0.0
		"clan":
			return Clan.founded or Clan.can_found()
		"clan_hall", "clan_god", "clan_war":
			return Clan.open(id.trim_prefix("clan_"))
		"transcension":
			return Hero.can_transcend() or Hero.counter_of("transcensions") > 0.0
	return true  # Gear, and his numbers: from the first step on.


## Another save is in play. What it has it has had: no word of it.
func look_over() -> void:
	if Hero.counter_of(LOOKED) > 0.0:
		return
	for one: Dictionary in ALL:
		if _now(one["id"]):
			Hero.counters["open_" + String(one["id"])] = 1.0
	Hero.counters[LOOKED] = 1.0


## What has opened since the last time. Asked by the dock a few times a second.
func check() -> Array[String]:
	look_over()
	var fresh: Array[String] = []
	for one: Dictionary in ALL:
		var id := String(one["id"])
		if Hero.counter_of("open_" + id) <= 0.0 and _now(id):
			Hero.counters["open_" + id] = 1.0
			fresh.append(id)
			EventBus.unlocked.emit(id)
	return fresh


static func about(id: String) -> Dictionary:
	for one: Dictionary in ALL:
		if one["id"] == id:
			return one
	return {}
