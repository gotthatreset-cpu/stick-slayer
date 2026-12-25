class_name Battle
extends Node
## The fight: he runs, meets a monster, hits it until it stops, and runs on.
## Everything here is numbers, so a whole game can be played without a screen:
## tools/playthrough.gd does. What it looks like listens on EventBus.
##
## Distances are metres along the road.

## How far apart they stand, and how close he comes to one.
const SPACING := 7.5
const REACH := 1.7
const FIRST_GAP := 9.0
## How many are kept standing ahead of him.
const AHEAD := 9
## A boss he is sent to: so far off that he and all that stands round him are
## there before they can be seen. He hurries the first of the way.
const BOSS_OFF := 27.0
## And those behind a boss keep clear of him and his gold.
const BEHIND_BOSS := 15.0
## Taps counted in one second. A finger manages ten; a machine should not win.
const MOST_CLICKS := 14.0

var at: float = 0.0
var running: bool = true
var monsters: Array[Monster] = []
## Seconds left to beat the boss in front of him; 0 when there is none.
var boss_clock: float = 0.0
var boss_clock_full: float = 30.0

## Seconds he still needs to pick himself up, after a boss got away.
var winded: float = 0.0

var _next_id: int = 1
var _swing: float = 0.0
var _storm: float = 0.0
var _flurry_left: int = 0
var _flurry: float = 0.0
var _clicks_left: float = MOST_CLICKS
## Hurries him between fights after a tap.
var _hurry: float = 0.0
## A tap that came while he was still running: it lands when he gets there.
var _waiting_tap: float = 0.0
var _since_tap: float = 99.0
## How hard he is storming along, 0 to 1: every monster that falls to a single
## blow while the player is tapping adds to it, and it sets his heels on fire.
var rush: float = 0.0
## Until he next looks whether his plan for the tree has something for him.
var _plan_beat: float = 0.0
## Seconds before he says again that he is out of breath.
var _moan: float = 0.0
var _rng := RandomNumberGenerator.new()
## What his path adds to all this.
var arts := PathArts.new(self)
## The challenge he is at, or null. While there is one the stage waits.
var trial: Trial = null


func _ready() -> void:
	add_to_group("battle")
	_rng.randomize()
	EventBus.world_entered.connect(_on_world_entered)
	EventBus.path_chosen.connect(_on_path_chosen)
	start_stage(Hero.stage)


func _exit_tree() -> void:
	if EventBus.world_entered.is_connected(_on_world_entered):
		EventBus.world_entered.disconnect(_on_world_entered)
		EventBus.path_chosen.disconnect(_on_path_chosen)


func _on_path_chosen(_id: String) -> void:
	arts.forget()


## 0 to 1, of the dice the whole fight is thrown with.
func roll() -> float:
	return _rng.randf()


func reseed(number: int) -> void:
	_rng.seed = number


func _physics_process(delta: float) -> void:
	if not Hero.ui_blocking:
		# Here and nowhere else: time on the title screen is not time played.
		Hero.play_time += delta
		step(delta)


# -------------------------------------------------------------------- time

func step(delta: float) -> void:
	if trial != null:
		trial.tick(delta)
	_clicks_left = minf(_clicks_left + MOST_CLICKS * delta, MOST_CLICKS)
	_hurry = maxf(_hurry - delta, 0.0)
	_waiting_tap = maxf(_waiting_tap - delta, 0.0)
	_moan = maxf(_moan - delta, 0.0)
	_since_tap += delta
	_plan_beat -= delta
	if _plan_beat <= 0.0:
		_plan_beat = 1.0
		Planner.follow()
	if _since_tap > 1.1 or Hero.is_boss_stage() and in_reach() != null:
		rush = maxf(rush - delta * 1.3, 0.0)
	_tick_skills(delta)
	Automator.step(self, delta)
	if trial == null or trial.no != "rest":
		Hero.energy = minf(Hero.energy + Hero.stat("energy_regen") * delta, Hero.stat("energy_max"))
		Hero.mana = minf(Hero.mana + Hero.stat("mana_regen") * delta, Hero.stat("mana_max"))

	if winded > 0.0:
		winded -= delta
		running = false
		return
	var foe := target()
	if foe == null:
		_fill()
		foe = target()
		if foe == null:  # A challenge is over, or its last one has fallen.
			running = false
			return
	var gap := foe.at - at - REACH * lerpf(1.0, foe.size, 0.5)
	running = gap > 0.01  # a hair short is there
	_swing = maxf(_swing - delta, 0.0)
	if running:
		at += minf(_speed() * delta, gap)
		return
	if not arts.dash.is_empty():
		arts.landed()
		return
	if foe.boss and trial == null:
		if boss_clock <= 0.0:
			boss_clock_full = Content.number("boss_seconds", 30.0) + Hero.stat("boss_time")
			boss_clock = boss_clock_full
			EventBus.boss_started.emit(foe)
		if not Hero.active.has("jolt"):
			boss_clock -= delta
		if boss_clock <= 0.0:
			_boss_escapes()
			return
	if _waiting_tap > 0.0:
		_waiting_tap = 0.0
		_tap()
		if target() != foe:
			return
	if _swing <= 0.0:
		_swing += Hero.attack_seconds()
		arts.swing()
		Hero.energy = minf(Hero.energy + Hero.stat("energy_hit"), Hero.stat("energy_max"))


## Seconds until he next swings by himself. Whoever draws him has to lift his arm
## before the blow, not after it.
func until_blow() -> float:
	var foe := target()
	if foe == null or winded > 0.0:
		return INF
	var gap := maxf(foe.at - at - REACH * lerpf(1.0, foe.size, 0.5), 0.0)
	var there := gap / maxf(_speed(), 0.1)
	return there if _waiting_tap > there else maxf(_swing, there)


func _speed() -> float:
	return Hero.run_speed() * pace() if arts.dash.is_empty() else PathArts.DASH


## How many times his ordinary speed he runs at. A tap hurries him along, and a
## rush a great deal more.
func pace() -> float:
	return lerpf(1.6 if _hurry > 0.0 else 1.0, 2.7 + Hero.stat("rush_speed"), rush)


## The next one standing.
func target() -> Monster:
	for one: Monster in monsters:
		if one.alive():
			return one
	return null


func in_reach() -> Monster:
	var foe := target()
	if foe == null or winded > 0.0 or foe.at - at > REACH * lerpf(1.0, foe.size, 0.5) + 0.05:
		return null
	return foe


## The player tapped the world.
func click() -> void:
	if _clicks_left < 1.0 or Hero.ui_blocking or trial != null and (trial.no == "taps" or trial.over):
		return
	_clicks_left -= 1.0
	Hero.bump("clicks")
	_since_tap = 0.0
	_hurry = 0.5
	if in_reach() == null:
		_waiting_tap = 0.5
		EventBus.click_missed.emit()
		return
	_tap()


## One blow of the player's. It takes energy, and without any there is none.
func _tap() -> void:
	var cost := Hero.stat("tap_cost")
	if Hero.energy < cost:
		if _moan <= 0.0:
			_moan = 0.6
			EventBus.skill_refused.emit("", "energy")
		return
	Hero.energy -= cost
	land("click", Hero.click_damage())


## One the Automator gives in his place. It is no help in a rush, and counts as
## nobody's.
func tap_for_him() -> void:
	Hero.energy -= Hero.stat("tap_cost")
	land("click", Hero.click_damage())


## A blow on whoever stands before him, with all that luck and skill do to it.
func land(kind: String, amount: float, sure: bool = false) -> void:
	var foe := in_reach()
	if foe == null:
		return
	if PathArts.KINDS.has(kind):
		pass
	elif kind != "storm" and Hero.titan_hits > 0:
		Hero.titan_hits -= 1
		amount *= Hero.skill_number("titan", "power") + Hero.stat("titan_power")
		kind = "titan"
	elif Hero.heavy_hits > 0:
		Hero.heavy_hits -= 1
		amount *= Hero.skill_number("heavy", "power") + Hero.stat("heavy_power")
		if Hero.heavy_hits == 0:
			EventBus.skill_ended.emit("heavy")
	match kind:
		"flurry":
			amount *= Hero.stat("flurry_power")
		"storm":
			amount *= Hero.stat("storm_power")
	if foe.boss:
		amount *= Hero.stat("boss_damage")
	var whole := foe.hp >= foe.max_hp
	if whole:
		amount *= Hero.stat("first_blow")
	if _rng.randf() < Hero.stat("double_hit"):
		amount *= 2.0
	var extra := arts.before(foe, kind)
	amount *= float(extra[0])
	var crit := _rng.randf() < Hero.stat("crit_chance") or sure or bool(extra[1])
	if crit:
		amount *= Hero.stat("crit_damage")
		Hero.mana = minf(Hero.mana + Hero.stat("crit_mana"), Hero.stat("mana_max"))
		Hero.bump("crits")
	if kind != "dead":
		EventBus.hero_attacked.emit(kind)
	var had := foe.hp
	foe.hp -= amount
	if foe.hp < foe.max_hp * arts.finishes(foe):
		foe.hp = 0.0  # As good as dead is dead.
	if whole and not foe.boss and _since_tap < 1.1:
		if foe.alive():
			rush = maxf(rush - 0.3, 0.0)
		else:
			rush = minf(rush + 0.10 * Hero.stat("rush_gain"), 1.0)
	EventBus.monster_hit.emit(foe, amount, kind, crit)
	arts.after(foe, minf(amount, had), kind)
	if not foe.alive():
		_die(foe)


## Damage with nothing more done to it, on anybody in line.
func hurt(foe: Monster, amount: float, kind: String, crit: bool) -> void:
	if not foe.alive() or not monsters.has(foe):
		return
	foe.hp -= amount
	if foe.hp < foe.max_hp * arts.finishes(foe):
		foe.hp = 0.0
	EventBus.monster_hit.emit(foe, amount, kind, crit)
	if not foe.alive():
		_die(foe)


## What of a blow at `where` goes on to the next `many` behind. Only to those of
## this stage: whoever fell of the next would be missing there.
func spread(where: float, amount: float, many: int, kind: String) -> void:
	for one: Monster in monsters.duplicate():
		if many <= 0 or one.at - where > SPACING * 1.3 * (many + 1):
			return
		if one.at > where + 0.1 and one.alive() and not one.boss and one.stage == Hero.stage:
			many -= 1
			hurt(one, amount, kind, false)


func _die(foe: Monster) -> void:
	if not monsters.has(foe):
		return  # What came of the blow had already seen to it.
	monsters.erase(foe)
	if trial != null:
		# It pays nothing but what the challenge itself pays.
		arts.fell(foe)
		EventBus.monster_died.emit(foe, 0.0, 0.0)
		trial.fell()
		_fill()
		return
	arts.fell(foe)
	var gold := _gold_for(foe)
	var xp := _xp_for(foe)
	Hero.bump("kills")
	Hero.bump("kills_" + foe.kind)
	Hero.energy = minf(Hero.energy + Hero.stat("kill_energy"), Hero.stat("energy_max"))
	Hero.mana = minf(Hero.mana + Hero.stat("kill_mana"), Hero.stat("mana_max"))
	if foe.treasure:
		Hero.bump("treasures")
	if foe.elite:
		Hero.bump("elites")
	EventBus.monster_died.emit(foe, gold, xp)
	Hero.gain_gold(gold,
		"boss" if foe.boss else "treasure" if foe.treasure else "kill", foe.at)
	Hero.gain_xp(xp)
	Hero.kills += 1
	if foe.boss:
		_boss_beaten(foe)
	elif Hero.kills >= needed():
		_clear()
	_fill()


# ------------------------------------------------------------------- stages

## How many must fall before the next stage opens.
func needed(which: int = -1) -> int:
	return 1 if Hero.is_boss_stage(which) else maxi(
		int(Content.number("kills_per_stage", 10.0) - Hero.stat("kills_less")), 3)


func start_stage(which: int) -> void:
	trial = null  # Whoever sends him anywhere sends him away from there.
	Hero.stage = clampi(which, 1, Hero.best_stage)
	Hero.kills = 0
	boss_clock = 0.0
	_swing = 0.0
	monsters.clear()
	if Hero.is_boss_stage():
		_hurry = 2.5
	_fill()
	EventBus.stage_changed.emit(Hero.stage)


## The player chose a stage, so he stays there until told otherwise.
func go_to_stage(which: int) -> void:
	if which < Hero.best_stage:
		Hero.auto_advance = false
	start_stage(which)


func set_auto_advance(on: bool) -> void:
	Hero.auto_advance = on
	if trial != null:
		return
	if on and Hero.stage < Hero.best_stage:
		start_stage(Hero.best_stage)
	else:
		_forget_the_rest(on)
		_fill()


func _clear() -> void:
	var first := Hero.stage >= Hero.best_stage
	Hero.deepest = maxi(Hero.deepest, (Hero.world - 1) * Hero.STAGES + Hero.stage)
	EventBus.stage_cleared.emit(Hero.stage, first)
	if first and Hero.stage < Hero.STAGES:
		Hero.best_stage = Hero.stage + 1
		Hero.counters["best_stage"] = maxf(Hero.counter_of("best_stage"), Hero.best_stage)
	if Hero.auto_advance and Hero.stage < Hero.best_stage:
		Hero.stage += 1
		_next_stage()
	else:
		Hero.kills = 0
		_forget_the_rest(false)


## On to the next without a break in his stride: those of the new stage are
## standing there already, see _fill().
func _next_stage() -> void:
	Hero.kills = 0
	boss_clock = 0.0
	_forget_the_rest(true)
	EventBus.stage_changed.emit(Hero.stage)


## Only those of this stage are left in line, and if he `goes_on` also those of
## the ones after it.
func _forget_the_rest(goes_on: bool) -> void:
	monsters.assign(monsters.filter(func(one: Monster) -> bool:
		return one.stage == Hero.stage or goes_on and one.stage > Hero.stage))


func _boss_beaten(foe: Monster) -> void:
	boss_clock = 0.0
	var first := Hero.stage >= Hero.best_stage
	Hero.bump("bosses")
	if first:
		var dust := int(Content.number("boss_stardust", 2.0))
		if Hero.stage == Hero.STAGES:
			dust = int(Content.number("world_stardust", 50.0))
		Hero.gain_stardust(dust + int(Hero.stat("more_dust")), "boss", foe.at)
	if first:
		Hero.gain_shards(int(Content.artifact_rules["world_shards" if Hero.stage == Hero.STAGES else "first_shards"]), foe.at)
	EventBus.boss_beaten.emit(Hero.stage, first)
	if Hero.stage == Hero.STAGES:
		var new_crown := Hero.world > Hero.crowns
		if new_crown:
			Hero.crowns = Hero.world
			Hero.counters["most_crowns"] = maxf(Hero.counter_of("most_crowns"), Hero.crowns)
			Hero.recompute()
			Hero.deepest = maxi(Hero.deepest, Hero.crowns * Hero.STAGES)
		EventBus.world_completed.emit(Hero.world, new_crown)
	_clear()


## He gets away, but not with everything: what the player knocked out of him stays
## on the road. A third of what half a minute among the small ones would bring, so
## nobody gets rich by losing, but whoever keeps trying does get stronger.
func _boss_escapes() -> void:
	boss_clock = 0.0
	var lost := Hero.stage
	var foe := target()
	if foe != null and foe.boss:
		var kills := Content.number("boss_left", 16.0) * (0.5 + 0.5 * (1.0 - foe.share()))
		var small := Monster.new()
		small.stage = maxi(foe.stage - 1, 1)
		Hero.gain_gold(ceilf(_gold_for(small) * kills), "kill", foe.at)
		Hero.gain_xp(_xp_for(small) * kills)
	Hero.bump("bosses_escaped")
	Hero.auto_advance = false
	winded = 1.5
	EventBus.boss_escaped.emit(lost)
	start_stage(maxi(lost - 1, 1))


## Away from the road and into a challenge.
func start_trial(id: String) -> void:
	var was := Hero.kills
	if trial != null:
		was = trial.kills_before
		trial.leave()
	monsters.clear()
	boss_clock = 0.0
	winded = 0.0
	rush = 0.0
	_flurry_left = 0
	arts.forget()
	trial = Trial.new(self, id)
	trial.kills_before = was
	_fill()
	EventBus.stage_changed.emit(Hero.stage)
	EventBus.trial_started.emit(id)


## Back to where he was, with everything as it was.
func leave_trial() -> void:
	if trial == null:
		return
	var was := trial.kills_before
	trial.leave()
	arts.forget()
	start_stage(Hero.stage)
	Hero.kills = mini(was, needed() - 1)
	monsters.clear()
	_fill()


func _on_world_entered(_world: int) -> void:
	at = 0.0
	arts.forget()
	start_stage(1)


# ----------------------------------------------------------------- monsters

## The road is long and one sees a good way along it, so there is always a line of
## them, through as many stages as it takes: nobody may appear out of nothing
## because the one before him fell, not even behind a boss.
func _fill() -> void:
	if trial != null:
		trial.fill()
		return
	var which: int = Hero.stage if monsters.is_empty() else monsters.back().stage
	var here := Hero.kills if which == Hero.stage else 0
	for one: Monster in monsters:
		here += int(one.stage == which)
	while monsters.size() < AHEAD:
		var after_boss := false
		if here >= needed(which) and not monsters.is_empty():
			if which >= Hero.STAGES or Hero.is_boss_stage(which) and not Hero.auto_advance:
				return
			if Hero.auto_advance:
				after_boss = Hero.is_boss_stage(which)
				which += 1
				here = 0
		here += 1
		var boss := Hero.is_boss_stage(which)
		var where: float = at + (BOSS_OFF if boss else FIRST_GAP)
		if not monsters.is_empty():
			where = monsters.back().at + (BEHIND_BOSS if after_boss
				else SPACING * _rng.randf_range(0.8, 1.2) * (1.5 if boss else 1.0))
		monsters.append(_make(where, which))
		EventBus.monster_spawned.emit(monsters.back())


func _make(where: float, which: int) -> Monster:
	var one := Monster.new()
	one.id = _next_id
	_next_id += 1
	one.at = where
	one.stage = which
	one.dice = _rng.randf()
	var land := String(ZoneManager.zone(Hero.land_of(which)).get("id", "meadow"))
	var here: Dictionary = Content.lands.get(land, {})
	one.max_hp = stage_hp(which) * Hero.stat("foe_hp")
	if Hero.is_boss_stage(which):
		var bosses: Array = here.get("bosses", ["slime"])
		@warning_ignore("integer_division")
		one.kind = String(bosses[(which / Hero.BOSS_EVERY - 1) % bosses.size()])
		one.boss = true
		one.max_hp *= Content.number("boss_hp", 12.0) * Hero.stat("boss_hp")
		if which == Hero.STAGES:
			one.max_hp *= Content.number("world_boss_hp", 3.0)
		one.size = 2.6 if which == Hero.STAGES else 2.0
	elif Hero.chest_party > 0 or _rng.randf() < Hero.stat("treasure_chance"):
		Hero.chest_party = maxi(Hero.chest_party - 1, 0)
		one.kind = "chest"
		one.treasure = true
		one.max_hp *= 1.5
	else:
		var common: Array = here.get("monsters", ["slime"])
		one.kind = String(common[_rng.randi() % common.size()])
		if _rng.randf() < Content.number("elite_chance", 0.06) + Hero.stat("elite_chance"):
			one.elite = true
			one.max_hp *= Content.number("elite_hp", 3.0)
			one.size = 1.45
	one.hp = one.max_hp
	return one


## What an ordinary monster of this stage can take.
func stage_hp(which: int = -1) -> float:
	var s := Hero.stage if which < 0 else which
	return Content.number("hp_first", 12.0) \
		* pow(Content.number("hp_growth", 1.17), s - 1) \
		* pow(Content.number("world_hp", 20.0), Hero.world - 1) * _far_worlds()


## Beyond world `far_from` a world is not that much harder than the last: by then
## the tree, the levels and the Embers bring less and less each time, and with the
## same step for ever the road would come to a stop in all but name.
func _far_worlds() -> float:
	return pow(Content.number("far_hp", 65.0) / Content.number("world_hp", 65.0),
		maxi(Hero.world - int(Content.number("far_from", 1000.0)), 0))


func _gold_for(foe: Monster) -> float:
	# A later world's monsters are much harder and only a little richer: what he
	# brings along from the last one has to be worth something, not everything.
	var sum := stage_hp(foe.stage) * Content.number("gold_share", 0.25) \
		* pow(Content.number("gold_growth", 1.0), foe.stage - 1) \
		* pow(Content.number("world_gold", 1.0) / Content.number("world_hp", 20.0),
			Hero.world - 1) / _far_worlds() * Hero.gold_mult()
	if foe.boss:
		sum *= Content.number("boss_gold", 10.0) * Hero.stat("boss_gold")
	elif foe.treasure:
		sum *= Content.number("treasure_gold", 12.0) * Hero.stat("treasure_gold")
	elif foe.elite:
		sum *= Content.number("elite_gold", 4.0) * Hero.stat("elite_gold")
	return ceilf(sum)


func _xp_for(foe: Monster) -> float:
	var sum := Content.number("xp_kill", 1.0) \
		* pow(Content.number("xp_stage", 1.045), foe.stage - 1) \
		* pow(Content.number("xp_world", 12.0), Hero.world - 1) * Hero.xp_mult()
	if foe.boss:
		sum *= Content.number("boss_xp", 8.0)
	elif foe.elite:
		sum *= 3.0
	return sum


# ------------------------------------------------------------------- skills

## Seconds of waiting `id` starts with, upgrades included.
static func cooldown_of(id: String) -> float:
	return Hero.skill_number(id, "cooldown") * Hero.stat("cooldown") * maxf(1.0 + Hero.stat(id + "_cool"), 0.2)


## "" if it can be used now, or "unknown", "cooldown", "energy", "mana".
func why_not(id: String) -> String:
	if not Hero.knows(id):
		return "unknown"
	if trial != null and (trial.no == "skills" or trial.over):
		return "nobody"
	if float(Hero.cooldowns.get(id, 0.0)) > 0.0:
		return "cooldown"
	if Hero.energy < Hero.skill_cost(id, "energy"):
		return "energy"
	if Hero.mana < Hero.skill_cost(id, "mana"):
		return "mana"
	if arts.needs_foe(id) and in_reach() == null:
		return "nobody"
	return ""


## Press it. Pressing a storm that is blowing stops it.
func use_skill(id: String) -> bool:
	if Hero.active.has(id) and Content.skill(id).get("kind", "") == "toggle":
		_end_skill(id)
		return true
	var why := why_not(id)
	if not why.is_empty():
		EventBus.skill_refused.emit(id, why)
		return false
	if _rng.randf() >= Hero.stat("skill_free"):
		Hero.energy -= Hero.skill_cost(id, "energy")
		Hero.mana -= Hero.skill_cost(id, "mana")
	Hero.cooldowns[id] = cooldown_of(id)
	Hero.bump("skills")
	match id:
		"flurry":
			_flurry_left += int(Hero.skill_number(id, "hits") + Hero.stat("flurry_hits"))
		"heavy":
			Hero.heavy_hits = int(Hero.skill_number(id, "hits") + Hero.stat("heavy_hits"))
		"titan":
			Hero.titan_hits = 1
		"breath":
			Hero.energy = minf(Hero.stat("energy_max"),
				Hero.energy + Hero.skill_number(id, "power") + Hero.stat("breath_energy"))
		"rewind":
			if not Hero.last_skill.is_empty():
				Hero.cooldowns.erase(Hero.last_skill)
				EventBus.skill_ready.emit(Hero.last_skill)
		"storm":
			Hero.active[id] = INF
			_storm = 0.0
		"warcry":
			Hero.active[id] = Hero.skill_number(id, "seconds") + Hero.stat("cry_time")
		"fortune":
			Hero.active[id] = Hero.skill_number(id, "seconds") + Hero.stat("fortune_time")
		"quickstep":
			Hero.active[id] = Hero.skill_number(id, "seconds") + Hero.stat("quick_time")
		_:
			arts.use(id)
	if id != "rewind":
		Hero.last_skill = id
	EventBus.skill_used.emit(id)
	EventBus.stats_changed.emit()
	return true


func _end_skill(id: String) -> void:
	Hero.active.erase(id)
	arts.ended(id)
	EventBus.skill_ended.emit(id)
	EventBus.stats_changed.emit()


func _tick_skills(delta: float) -> void:
	for id: String in Hero.cooldowns.keys():
		# A storm starts to recharge when it has blown itself out.
		if Hero.active.has(id) and Content.skill(id).get("kind", "") == "toggle":
			continue
		Hero.cooldowns[id] = float(Hero.cooldowns[id]) - delta
		if float(Hero.cooldowns[id]) <= 0.0:
			Hero.cooldowns.erase(id)
			EventBus.skill_ready.emit(id)
	for id: String in Hero.active.keys():
		Hero.active[id] = float(Hero.active[id]) - delta
		if float(Hero.active[id]) <= 0.0:
			_end_skill(id)
	for id: String in Hero.potions.keys():
		Hero.potions[id] = float(Hero.potions[id]) - delta
		if float(Hero.potions[id]) <= 0.0:
			Hero.potions.erase(id)
			EventBus.stats_changed.emit()
	arts.tick(delta)
	if _flurry_left > 0:
		_flurry -= delta
		if _flurry <= 0.0 and in_reach() != null:
			_flurry = 0.07
			_flurry_left -= 1
			land("flurry", Hero.attack_damage())
	if Hero.active.has("storm"):
		Hero.energy -= maxf(Hero.skill_number("storm", "drain") + Hero.stat("storm_cost"), 0.5) * delta
		if Hero.energy <= 0.0:
			Hero.energy = 0.0
			_end_skill("storm")
			return
		_storm -= delta
		if _storm <= 0.0:
			_storm += 1.0 / (Hero.skill_number("storm", "rate") + Hero.stat("storm_rate"))
			land("storm", Hero.click_damage())
