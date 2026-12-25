class_name SoundBank
extends RefCounted
## Every sound there is, and how each is played. The files are in
## assets/audio/sfx, <id>.ogg and <id>_2.ogg and so on for more takes of it;
## tools/audio/make_sounds.py makes the ones that are nobody's recording.
##
## id -> [volume, pitch, gap, voices, weight]
##   volume  0..1, on top of how loud the file is (they are matched already)
##   pitch   how far either way it may be moved, as a share
##   gap     milliseconds before the same one may start again: what is asked
##           for sooner is left out, which turns twenty blows a second from a
##           drill into a patter
##   voices  how many of it may sound together
##   weight  who gives way when every player is busy: the lowest
const SOUNDS: Dictionary = {
	# The fight.
	"swish": [0.45, 0.10, 70, 3, 1], "swish_big": [0.8, 0.05, 200, 1, 3],
	"hit_soft": [0.70, 0.08, 50, 4, 2], "hit_hard": [0.70, 0.08, 50, 4, 2],
	"hit_ice": [0.65, 0.08, 50, 4, 2], "hit_crit": [0.70, 0.05, 90, 3, 4],
	"hit_titan": [1.0, 0.03, 300, 1, 9],
	"mob_squeak": [0.55, 0.12, 160, 2, 2], "mob_grunt": [0.55, 0.10, 160, 2, 2],
	"mob_chirp": [0.55, 0.12, 160, 2, 2], "mob_pop": [0.70, 0.10, 70, 3, 3],
	"mob_crumble": [0.70, 0.08, 70, 3, 3],
	"boss_roar": [0.80, 0.04, 900, 1, 7], "boss_thud": [0.70, 0.05, 250, 2, 4],
	"boss_down": [0.95, 0.03, 500, 1, 8], "boss_tick": [0.60, 0.0, 200, 1, 6],
	# What they leave.
	"coin": [0.50, 0.0, 45, 5, 3], "coin_drop": [0.40, 0.08, 90, 2, 2],
	"gem_ping": [0.55, 0.0, 70, 3, 3], "chest_open": [0.90, 0.03, 250, 1, 6],
	"xp_blip": [0.28, 0.10, 90, 2, 1], "stardust": [0.80, 0.0, 400, 1, 6],
	# What he gains.
	"level_up": [0.85, 0.0, 900, 1, 7], "learn": [0.85, 0.02, 80, 2, 5],
	"learn_skill": [0.90, 0.0, 400, 1, 7], "gear_buy": [0.85, 0.03, 120, 1, 6],
	"gear_level": [0.75, 0.0, 55, 3, 5], "gear_tenth": [0.90, 0.0, 200, 1, 6],
	"brew": [0.80, 0.0, 300, 1, 6], "nope": [0.70, 0.0, 220, 1, 5],
	# The nine skills.
	"skill_flurry": [0.80, 0.04, 200, 1, 6], "skill_heavy": [0.85, 0.02, 200, 1, 6],
	"skill_storm": [0.85, 0.02, 200, 1, 6], "skill_titan": [0.80, 0.02, 200, 1, 6],
	"skill_warcry": [0.85, 0.0, 200, 1, 7], "skill_breath": [0.80, 0.0, 200, 1, 6],
	"skill_quickstep": [0.80, 0.02, 200, 1, 6], "skill_fortune": [0.80, 0.0, 200, 1, 6],
	"skill_rewind": [0.85, 0.0, 200, 1, 6], "skill_end": [0.60, 0.04, 120, 1, 2],
	"skill_ready": [0.50, 0.0, 350, 1, 2],
	# What only one path does.
	"skill_slam": [0.85, 0.02, 200, 1, 6], "skill_jolt": [0.85, 0.02, 200, 1, 6],
	"skill_heart": [0.85, 0.02, 200, 1, 6], "skill_bats": [0.85, 0.02, 200, 1, 6],
	"skill_claws": [0.85, 0.02, 200, 1, 6], "skill_feast": [0.85, 0.02, 200, 1, 6],
	"skill_mist": [0.85, 0.02, 200, 1, 6], "skill_rend": [0.85, 0.02, 200, 1, 6],
	"skill_pounce": [0.85, 0.02, 200, 1, 6], "skill_howl": [0.85, 0.02, 200, 1, 6],
	"skill_moon": [0.85, 0.02, 200, 1, 6], "skill_raise": [0.85, 0.02, 200, 1, 6],
	"skill_spear": [0.85, 0.02, 200, 1, 6], "skill_rally": [0.85, 0.02, 200, 1, 6],
	"skill_burst": [0.85, 0.02, 200, 1, 6], "skill_reap": [0.85, 0.02, 200, 1, 6],
	"skill_souls": [0.85, 0.02, 200, 1, 6], "skill_door": [0.85, 0.02, 200, 1, 6],
	"skill_toll": [0.85, 0.02, 200, 1, 6],
	"skill_bolt": [0.75, 0.06, 140, 2, 6], "beast_on": [0.95, 0.0, 800, 1, 8],
	"beast_off": [0.70, 0.0, 800, 1, 5], "bones": [0.45, 0.10, 120, 2, 2],
	# The big moments.
	"boss_arrives": [0.85, 0.0, 800, 1, 8], "boss_lost": [0.85, 0.0, 800, 1, 8],
	"victory": [0.90, 0.0, 800, 1, 9], "world_done": [1.0, 0.0, 2000, 1, 10],
	"new_land": [0.80, 0.0, 1500, 1, 7], "deed": [0.80, 0.0, 400, 1, 6],
	"stage_clear": [0.55, 0.0, 600, 1, 3],
	"rocket_up": [0.45, 0.10, 120, 3, 4], "rocket_pop": [0.60, 0.08, 70, 4, 5],
	# The interface.
	"ui_click": [0.50, 0.03, 40, 2, 5], "ui_hover": [0.25, 0.03, 40, 1, 1],
	"ui_open": [0.55, 0.04, 80, 1, 3], "ui_close": [0.50, 0.04, 80, 1, 3],
	# His feet, and the weather.
	"step_grass": [0.30, 0.08, 130, 2, 0], "step_dirt": [0.28, 0.08, 130, 2, 0],
	"step_rock": [0.28, 0.08, 130, 2, 0], "step_snow": [0.32, 0.08, 130, 2, 0],
	"step_ice": [0.28, 0.08, 130, 2, 0],
	"thunder": [0.35, 0.10, 4000, 1, 2], "wind_gust": [0.40, 0.10, 4000, 1, 1],
}
## Those that go on until they are told to stop. AudioManager has a player each.
const LOOPS: Array[String] = ["wind_light", "wind_heavy", "night_loop", "rain", "storm_loop"]

## Names the previous game's screens still ask by.
const ALSO: Dictionary = {
	"purchase": "gear_buy", "purchase_2": "gear_buy", "chime_good": "learn",
	"chime_great": "victory", "chime_cache": "gem_ping",
}

## What a blow sounds like on those that are not soft.
const STONE: Array[String] = [
	"chest", "old_stump", "pebbler", "boulder_golem", "penguin_knight", "thunder_ram",
	"volt_titan", "moon_bug", "thornback", "sun_guardian",
]
const ICE: Array[String] = [
	"ice_imp", "ice_matron", "icicle_crab", "frozen_eye", "glacier_worm", "frost_giant",
]
## What they are walked on with.
const STEPS: Dictionary = {
	"meadow": "step_grass", "forest": "step_grass", "cliffs": "step_rock",
	"snowline": "step_snow", "glacier": "step_ice", "storm": "step_rock",
	"clouds": "step_grass", "space": "step_dirt",
}


static func known_ids() -> Array[String]:
	var ids: Array[String] = []
	ids.assign(SOUNDS.keys())
	return ids + LOOPS


static func blow_on(kind: String) -> String:
	return "hit_hard" if STONE.has(kind) else "hit_ice" if ICE.has(kind) else "hit_soft"


## Its voice, or "" for a chest, which has none.
static func voice_of(monster: Monster) -> String:
	if monster.treasure:
		return ""
	if monster.elite or monster.boss:
		return "mob_grunt"
	match String(Content.monster(monster.kind).get("move", "hop")):
		"float":
			return "mob_chirp"
		"stomp":
			return "mob_grunt"
	return "mob_squeak"
