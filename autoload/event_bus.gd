extends Node
## EventBus - a signal hub, so that systems never need each other by name.
## Autoloaded as "EventBus". Anything more than one system cares about is here.
##
## `Monster` is scripts/battle/monster.gd. Positions called `at` are metres
## along the road; Slope turns them into places on the screen.

# --- The fight. Sent by scripts/battle/battle.gd, many times a second. ---
signal monster_spawned(monster: Monster)
## `kind` is "attack", "click", "storm", "flurry" or "titan".
signal monster_hit(monster: Monster, amount: float, kind: String, crit: bool)
signal monster_died(monster: Monster, gold: float, xp: float)
## He swung, whether or not it killed. Sent before monster_hit.
signal hero_attacked(kind: String)
## The player tapped, and there was nothing in reach to hit.
signal click_missed

# --- Getting on ---
signal stage_changed(stage: int)
## Every monster a stage asks for is dead.
signal stage_cleared(stage: int, first_time: bool)
signal boss_started(monster: Monster)
signal boss_beaten(stage: int, first_time: bool)
## The clock ran out. He is back on the stage before, to get stronger.
signal boss_escaped(stage: int)
signal world_completed(world: int, first_time: bool)
signal world_entered(world: int)
## Back to the first world, with so many Embers; or with Suns, and no Embers.
signal ascended(embers: float)
signal transcended(suns: int)
## The country changes: index into ZoneManager.zones.
signal zone_changed(index: int, zone_name: String)

# --- What he has ---
## `source` is "kill", "treasure", "boss", "offline", "bazaar" or "deed".
signal gold_gained(amount: float, source: String, at: float)
signal xp_gained(amount: float)
signal level_up(level: int)
signal stardust_gained(amount: int, source: String, at: float)
signal gear_bought(slot: String, item: Dictionary)
signal gear_levelled(slot: String, level: int)
signal offers_changed
signal node_bought(id: String)
## Any number that depends on gear, the tree or a running skill has changed.
signal stats_changed

# --- The Automator ---
## He has carried out this line of his plan.
signal automator_did(line: int)
## Another plan, or the same with something else in it, or switched on or off.
signal automator_changed

## Something of the game he had not got to before: an id of Unlocks.ALL.
signal unlocked(id: String)
signal path_chosen(id: String)
## Something only one path does, for those who draw it: "raised", "left", "strike", "beast" ...
signal path_did(what: String, about: Dictionary)
signal shards_gained(amount: int, at: float)
signal artifacts_changed
signal trial_started(id: String)
signal trial_over(id: String, medal: int, best: bool)

# --- Skills ---
signal skill_unlocked(id: String)
signal skill_used(id: String)
## A skill that lasts has run out, or was stopped.
signal skill_ended(id: String)
signal skill_ready(id: String)
## Pressed, but it cannot be used now. `why` is "energy", "mana", "cooldown".
signal skill_refused(id: String, why: String)

# --- Deeds, looks, the bazaar ---
signal deed_done(id: String, display_name: String, description: String)
signal cosmetic_equipped(slot: String, id: String)
signal bazaar_bought(id: String)

# --- Saving ---
signal save_written
## By the player, from the list.
signal save_erased(index: int)
signal save_loaded(was_backup: bool)
signal save_failed(reason: String)
signal offline_earnings(gold: float, xp: float, seconds_away: int, capped: bool)

# --- Asking for a show ---
signal camera_shake_requested(trauma: float)
signal screen_flash_requested(colour: Color, duration: float)
signal hazard_triggered(hazard_name: String, world_position: Vector2)
