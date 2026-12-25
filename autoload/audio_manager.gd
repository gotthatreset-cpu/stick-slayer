extends Node
## AudioManager - every noise the game makes. Autoloaded as "AudioManager".
##
## Four buses: Master, Music, SFX and Ambience, made in code so that there is no
## layout file to keep in step. Settings writes the volume sliders onto them.
##
##   Music      one track to a land, crossfaded; a boss brings its own, over it
##   Ambience   wind, and the night or rain where there are any
##   SFX        twenty players that take turns; SoundBank says how each sound is
##              played, how often it may be, and who gives way when all are busy
##
## It listens to EventBus by itself: nothing in the fight has to ask for a
## sound. What others may call: click(), hover(), play(id), coin().

const BUS_MASTER := "Master"
const BUS_MUSIC := "Music"
const BUS_SFX := "SFX"
const BUS_AMBIENCE := "Ambience"

const POOL_SIZE := 20

## Seconds to cross from one land's music to the next, and in and out of a boss's.
const MUSIC_CROSSFADE := 3.5
const BOSS_IN := 0.9
const BOSS_OUT := 2.6
const MUSIC_LEVEL := 0.36
const BOSS_LEVEL := 0.40

## All of them under the music.
const SURROUNDINGS := {"night_loop": 0.45, "rain": 0.26}

## Semitones the coins climb as they come in, one after another.
const COIN_SCALE: Array[int] = [0, 2, 4, 7, 9, 12, 14, 16, 19, 21, 24]
## Longer than this without one, and they start at the bottom again.
const COIN_BREATH := 420

## Metres from one footfall to the next, and never closer together than the gap.
const STRIDE := 1.45

## Set false by the tools, and by a server with no sound card.
var enabled: bool = true

var _pool: Array[AudioStreamPlayer] = []
var _playing: Array[String] = []  ## What each one is, or was, playing.
var _started: PackedInt64Array = PackedInt64Array()

var _music_a: AudioStreamPlayer
var _music_b: AudioStreamPlayer
var _music_boss: AudioStreamPlayer
var _music_on_a: bool = true
var _music_mood: String = ""
## How loud each of the three is now, 0..1, before any ducking.
var _gain_a: float = 0.0
var _gain_b: float = 0.0
var _gain_boss: float = 0.0
## Seconds of fighting a boss before its music comes, so that one who falls at
## the first blow does not change the tune.
var _boss_for: float = 0.0
var _duck: float = 1.0
var _duck_to: float = 1.0
var _duck_left: float = 0.0

var _ambience: AudioStreamPlayer
var _surroundings: AudioStreamPlayer
var _storm: AudioStreamPlayer
var _gust_in: float = 12.0

var _streams: Dictionary = {}
var _takes: Dictionary = {}
var _last_take: Dictionary = {}
var _last_at: Dictionary = {}

var _battle: Battle
var _was_at: float = 0.0
var _foot: float = 0.0
var _tick: int = 99
var _coin_at: int = 0
var _coin_step: int = 0
var _boss_at: int = -100000
var _gear_levels: Dictionary = {}
var _lands_seen: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_buses()
	for i in POOL_SIZE:
		_pool.append(_player(BUS_SFX, "Sfx%d" % i, 0.0))
		_playing.append("")
		_started.append(0)
	_music_a = _player(BUS_MUSIC, "MusicA")
	_music_b = _player(BUS_MUSIC, "MusicB")
	_music_boss = _player(BUS_MUSIC, "MusicBoss")
	_ambience = _player(BUS_AMBIENCE, "Ambience")
	_surroundings = _player(BUS_AMBIENCE, "Surroundings")
	_storm = _player(BUS_SFX, "Storm")

	EventBus.zone_changed.connect(_on_zone_changed)
	EventBus.hero_attacked.connect(_on_hero_attacked)
	EventBus.monster_hit.connect(_on_monster_hit)
	EventBus.monster_died.connect(_on_monster_died)
	EventBus.boss_started.connect(_on_boss_started)
	EventBus.boss_beaten.connect(_on_boss_beaten)
	EventBus.boss_escaped.connect(_on_boss_escaped)
	EventBus.stage_cleared.connect(_on_stage_cleared)
	EventBus.world_completed.connect(_on_world_completed)
	EventBus.ascended.connect(func(_e: float) -> void: _on_world_completed(1, true))
	EventBus.transcended.connect(func(_s: int) -> void: _on_world_completed(1, true))
	EventBus.level_up.connect(_on_level_up)
	EventBus.stardust_gained.connect(_on_stardust)
	EventBus.gear_bought.connect(_on_gear_bought)
	EventBus.gear_levelled.connect(_on_gear_levelled)
	EventBus.node_bought.connect(_on_node_bought)
	EventBus.skill_unlocked.connect(_on_skill_unlocked)
	EventBus.skill_used.connect(_on_skill_used)
	EventBus.path_did.connect(_on_path_did)
	EventBus.shards_gained.connect(func(_many: int, _at: float) -> void: play("gem_ping", 0.8, 0.84))
	EventBus.skill_ended.connect(_on_skill_ended)
	EventBus.skill_ready.connect(_on_skill_ready)
	EventBus.skill_refused.connect(_on_skill_refused)
	EventBus.deed_done.connect(_on_deed)
	EventBus.bazaar_bought.connect(_on_bazaar_bought)


## A player must not hold a stream when the engine goes down.
func _notification(what: int) -> void:
	if what != NOTIFICATION_WM_CLOSE_REQUEST and what != NOTIFICATION_EXIT_TREE:
		return
	for player: Node in get_children():
		if player is AudioStreamPlayer:
			(player as AudioStreamPlayer).stop()
			(player as AudioStreamPlayer).stream = null
	_streams.clear()


# ---------------------------------------------------------------------- buses

func _ensure_buses() -> void:
	for bus_name: String in [BUS_MUSIC, BUS_SFX, BUS_AMBIENCE]:
		if AudioServer.get_bus_index(bus_name) != -1:
			continue
		var index := AudioServer.bus_count
		AudioServer.add_bus(index)
		AudioServer.set_bus_name(index, bus_name)
		AudioServer.set_bus_send(index, BUS_MASTER)
		if bus_name == BUS_SFX:
			# Twenty blows and a boss falling over must not crackle.
			var ceiling := AudioEffectHardLimiter.new()
			ceiling.ceiling_db = -1.0
			ceiling.release = 0.12
			AudioServer.add_bus_effect(index, ceiling)


## Set a bus's volume from a 0..1 slider. Silence is -80 dB rather than
## linear_to_db(0), which is -inf and makes the mixer unhappy.
func set_bus_volume(bus_name: String, amount: float) -> void:
	var index := AudioServer.get_bus_index(bus_name)
	if index == -1:
		return
	var value := clampf(amount, 0.0, 1.0)
	AudioServer.set_bus_mute(index, value <= 0.001)
	AudioServer.set_bus_volume_db(index, -80.0 if value <= 0.001 else linear_to_db(value))


func get_bus_volume(bus_name: String) -> float:
	var index := AudioServer.get_bus_index(bus_name)
	if index == -1:
		return 1.0
	if AudioServer.is_bus_mute(index):
		return 0.0
	return clampf(db_to_linear(AudioServer.get_bus_volume_db(index)), 0.0, 1.0)


# -------------------------------------------------------------------- players

func _player(bus_name: String, called: String, volume_db: float = -80.0) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.bus = bus_name
	player.name = called
	player.volume_db = volume_db
	add_child(player)
	return player


func _path_of(id: String) -> String:
	return "res://assets/audio/%s/%s.ogg" % ["music" if id.begins_with("music_") else "sfx", id]


func stream_for(id: String) -> AudioStream:
	if not _streams.has(id):
		var path := _path_of(id)
		_streams[id] = load(path) as AudioStream if ResourceLoader.exists(path) else null
		if _streams[id] == null:
			push_warning("AudioManager: there is no sound called '%s'" % id)
	return _streams[id]


## How many takes there are of a sound: <id>, <id>_2, <id>_3...
func takes_of(id: String) -> int:
	if not _takes.has(id):
		var count := 1
		while ResourceLoader.exists(_path_of("%s_%d" % [id, count + 1])):
			count += 1
		_takes[id] = count
	return _takes[id]


## One of them, never the one it gave last time.
func _pick_take(id: String) -> String:
	var count := takes_of(id)
	if count < 2:
		return id
	var last := int(_last_take.get(id, 0))
	var pick := randi_range(1, count - 1)
	if pick >= last and last > 0:
		pick += 1
	_last_take[id] = pick
	return id if pick == 1 else "%s_%d" % [id, pick]


## Play one. `volume` is on top of what SoundBank says, and so is `pitch`.
## Returns whether it did: it may have been asked for too soon.
func play(id: String, volume: float = 1.0, pitch: float = 1.0) -> bool:
	if not enabled or volume <= 0.01:
		return false
	id = String(SoundBank.ALSO.get(id, id))
	var how: Array = SoundBank.SOUNDS.get(id, [0.7, 0.0, 50, 2, 3])
	var now := Time.get_ticks_msec()
	if now - int(_last_at.get(id, -100000)) < int(how[2]):
		return false
	var player := _claim(id, int(how[3]), int(how[4]))
	if player < 0:
		return false
	var stream := stream_for(_pick_take(id))
	if stream == null:
		return false
	_last_at[id] = now
	_playing[player] = id
	_started[player] = now
	var it := _pool[player]
	it.stream = stream
	it.volume_db = linear_to_db(clampf(volume * float(how[0]), 0.001, 1.0))
	it.pitch_scale = clampf(pitch * (1.0 + randf_range(-1.0, 1.0) * float(how[1])), 0.25, 4.0)
	it.play()
	return true


## Which player: a free one; or, with enough of this sound in the air already,
## its own oldest; or the least important that is not worth more than this.
func _claim(id: String, voices: int, weight: int) -> int:
	var free := -1
	var mine := 0
	var oldest := -1
	var least := -1
	var least_weight := weight + 1
	for i in POOL_SIZE:
		if not _pool[i].playing:
			free = i
			continue
		var other := _playing[i]
		if other == id:
			mine += 1
			if oldest < 0 or _started[i] < _started[oldest]:
				oldest = i
		var its := int((SoundBank.SOUNDS.get(other, [0, 0, 0, 0, 3]) as Array)[4])
		if its < least_weight or (its == least_weight and least >= 0 and _started[i] < _started[least]):
			least_weight = its
			least = i
	if mine >= voices:
		return oldest
	return free if free >= 0 else least


func active_voice_count() -> int:
	var count := 0
	for player: AudioStreamPlayer in _pool:
		if player.playing:
			count += 1
	return count


func click() -> void:
	play("ui_click")


func hover() -> void:
	play("ui_hover")


## A coin has reached his purse. They climb a scale while they keep coming.
func coin() -> void:
	var now := Time.get_ticks_msec()
	if now - _coin_at > COIN_BREATH:
		_coin_step = 0
	if play("coin", lerpf(1.0, 0.7, _coin_step / 10.0),
			pow(2.0, (COIN_SCALE[_coin_step] - 5) / 12.0)):
		_coin_step = mini(_coin_step + 1, COIN_SCALE.size() - 1)
	_coin_at = now


# ---------------------------------------------------------------------- music

func _on_zone_changed(index: int, _zone_name: String) -> void:
	set_music_mood(String(ZoneManager.zone(index).get("mood", "calm")))
	_lands_seen += 1
	# The first is only the game being opened.
	if _lands_seen > 1 and Hero.stage > 1:
		play("new_land")


## Cross over to another land's music. The one already playing goes on.
func set_music_mood(mood: String) -> void:
	if not enabled or mood == _music_mood:
		return
	_music_mood = mood
	_music_on_a = not _music_on_a
	var incoming := _music_a if _music_on_a else _music_b
	incoming.stream = stream_for("music_%s" % mood)
	incoming.play()


func current_music_mood() -> String:
	return _music_mood


## The music makes room for something: down to `to`, for so many seconds.
func duck(to: float, seconds: float) -> void:
	_duck_to = minf(_duck_to, to) if _duck_left > 0.0 else to
	_duck_left = maxf(_duck_left, seconds)


func _mix_music(delta: float) -> void:
	_duck_left -= delta
	_duck = move_toward(_duck, _duck_to if _duck_left > 0.0 else 1.0,
		delta * (6.0 if _duck_left > 0.0 else 0.8))
	# The land that has the boss's own music needs no other.
	var boss := _boss_for > 1.2 and _music_mood != "violent"
	if boss and not _music_boss.playing:
		_music_boss.stream = stream_for("music_violent")
		_music_boss.play()
	_gain_boss = move_toward(_gain_boss, 1.0 if boss else 0.0,
		delta / (BOSS_IN if boss else BOSS_OUT))
	_gain_a = move_toward(_gain_a, 1.0 if _music_on_a else 0.0, delta / MUSIC_CROSSFADE)
	_gain_b = move_toward(_gain_b, 0.0 if _music_on_a else 1.0, delta / MUSIC_CROSSFADE)
	_set_level(_music_a, _gain_a * (1.0 - _gain_boss) * MUSIC_LEVEL * _duck, _gain_a <= 0.0)
	_set_level(_music_b, _gain_b * (1.0 - _gain_boss) * MUSIC_LEVEL * _duck, _gain_b <= 0.0)
	_set_level(_music_boss, _gain_boss * BOSS_LEVEL * _duck, _gain_boss <= 0.0)


func _set_level(player: AudioStreamPlayer, level: float, stop: bool) -> void:
	if stop:
		if player.playing:
			player.stop()
		return
	# Squared would be a dip in the middle of every crossing; this is not.
	player.volume_db = -80.0 if level <= 0.0005 else linear_to_db(level)


# ----------------------------------------------------------------- every frame

func _process(delta: float) -> void:
	if not enabled:
		return
	if not is_instance_valid(_battle):
		_battle = get_tree().get_first_node_in_group("battle") as Battle
		_was_at = _battle.at if _battle != null else 0.0
	var fighting := _battle != null and not get_tree().paused
	_boss_for = _boss_for + delta if fighting and _battle.boss_clock > 0.0 else 0.0
	_mix_music(delta)
	_blow_wind(delta)
	_blow_storm(delta, fighting)
	if fighting:
		_walk()
		_count_down()


func _walk() -> void:
	var went := _battle.at - _was_at
	_was_at = _battle.at
	if went <= 0.0 or went > 2.0:
		return
	_foot += went
	if _foot < STRIDE:
		return
	_foot = fmod(_foot, STRIDE)
	play(String(SoundBank.STEPS.get(String(ZoneManager.current().get("id", "")), "step_grass")))


## The last five seconds against a boss, each with its tick, and twice as many
## in the last two.
func _count_down() -> void:
	var left := _battle.boss_clock
	if left <= 0.0 or left > 5.0:
		_tick = 99
		return
	var now := ceili(left * 2.0)
	if now == _tick:
		return
	_tick = now
	if now % 2 == 0 or left <= 2.0:
		# tick and tock are two takes of one sound, and play() never gives the
		# same one twice running.
		play("boss_tick", lerpf(1.0, 0.7, left / 5.0), 1.12 if left <= 2.0 else 1.0)


func _blow_storm(delta: float, fighting: bool) -> void:
	var on := fighting and Hero.active.has("storm")
	if on and not _storm.playing:
		_storm.stream = stream_for("storm_loop")
		_storm.play()
	if not _storm.playing:
		return
	var now := move_toward(db_to_linear(_storm.volume_db), 0.55 if on else 0.0, delta * 1.6)
	_storm.volume_db = linear_to_db(maxf(now, 0.0001))
	if not on and now <= 0.001:
		_storm.stop()


## Louder and higher where there is more of it, and none in space, which says
## "space" better than any noise would.
func _blow_wind(delta: float) -> void:
	var zone := ZoneManager.current()
	var strength := float((zone.get("wind", {}) as Dictionary).get("strength", 0.0))
	var stream := stream_for("wind_heavy" if strength > 3000.0 else "wind_light")
	if _ambience.stream != stream or not _ambience.playing:
		_ambience.stream = stream
		_ambience.play()
	var target := 0.0
	if String(zone.get("id", "")) != "space":
		target = lerpf(0.08, 0.50, clampf(strength / 5400.0, 0.0, 1.0))
	_ambience.volume_db = linear_to_db(maxf(
		lerpf(db_to_linear(_ambience.volume_db), target, minf(delta * 2.0, 1.0)), 0.0001))

	var wanted := ""
	if String((zone.get("weather", {}) as Dictionary).get("kind", "none")) == "rain":
		wanted = "rain"
	elif String(zone.get("id", "")) == "meadow":
		wanted = "night_loop"
	var other := stream_for(wanted) if wanted != "" else null
	var same := other != null and _surroundings.stream == other
	_surroundings.volume_db = linear_to_db(maxf(
		lerpf(db_to_linear(_surroundings.volume_db),
			float(SURROUNDINGS.get(wanted, 0.3)) if same else 0.0, minf(delta * 1.4, 1.0)), 0.0001))
	if same:
		if not _surroundings.playing:
			_surroundings.play()
	elif _surroundings.volume_db < -50.0 or not _surroundings.playing:
		_surroundings.stop()
		_surroundings.stream = other

	_gust_in -= delta
	if _gust_in <= 0.0:
		_gust_in = randf_range(14.0, 30.0)
		if String(zone.get("id", "")) == "storm":
			play("thunder")
		elif strength > 2000.0:
			play("wind_gust")


# ------------------------------------------------------------------ the fight

## Many a second, or not his own hand.
const QUIET_BLOWS: Array[String] = ["storm", "flurry", "bats", "claws", "dead", "bolt"]


func _on_hero_attacked(kind: String) -> void:
	match kind:
		"attack":
			play("swish")
		"click":
			play("swish", 0.7, 1.15)
		"titan", "slam", "reap", "burst":
			play("swish_big")
		"claws", "rend", "spear":
			play("swish", 1.0, 0.9)


## What the skills of the paths leave going after their own sound is over.
func _on_path_did(what: String, about: Dictionary) -> void:
	match what:
		"beast":
			play("beast_on" if about["on"] else "beast_off")
			if about["on"]:
				duck(0.45, 1.2)
		"bolt":
			play("skill_bolt", 0.6)
		"raised":
			play("bones", 0.9)
		"strike":
			play("bones", 0.45, 1.2)


func _on_monster_hit(monster: Monster, _amount: float, kind: String, crit: bool) -> void:
	if kind == "titan" or kind == "toll":
		play("hit_titan")
		duck(0.35, 0.7)
		return
	if kind == "slam" or kind == "burst" or kind == "reap" or kind == "pounce":
		play("boss_thud")
	var loud := 0.6 if QUIET_BLOWS.has(kind) else 0.8 if kind == "click" else 1.0
	if kind == "bleed":
		return  # Drop by drop, and it is nobody's blow.
	if crit:
		play("hit_crit", loud)
	play(SoundBank.blow_on(monster.kind), loud * (0.6 if crit else 1.0),
		0.82 if monster.boss else 0.9 if monster.elite else 1.0)
	if monster.alive() and randf() < 0.14:
		_speak(monster, 0.7)


func _speak(monster: Monster, volume: float) -> void:
	var voice := SoundBank.voice_of(monster)
	if not voice.is_empty():
		play(voice, volume, 0.7 if monster.boss else 0.85 if monster.elite else 1.0)


func _on_monster_died(monster: Monster, _gold: float, _xp: float) -> void:
	if monster.boss:
		play("boss_down")
		return
	if monster.treasure:
		play("chest_open")
		return
	play("mob_pop" if SoundBank.blow_on(monster.kind) == "hit_soft" else "mob_crumble",
		1.0, 0.85 if monster.elite else 1.0)
	_speak(monster, 1.0)


func _on_boss_started(_monster: Monster) -> void:
	var now := Time.get_ticks_msec()
	# Strong enough to go through one every few seconds, he need not hear each
	# one announced as if it mattered.
	var loud := 0.45 if now - _boss_at < 12000 else 1.0
	_boss_at = now
	play("boss_arrives", loud)
	play("boss_roar", loud)
	duck(0.5, 1.2)


func _on_boss_beaten(stage: int, first_time: bool) -> void:
	if not first_time or stage >= Hero.STAGES:
		return  # The end of a world has its own.
	play("victory", 0.55 if Time.get_ticks_msec() - _boss_at < 4000 else 1.0)
	duck(0.35, 1.6)


func _on_boss_escaped(_stage: int) -> void:
	play("boss_lost")
	duck(0.4, 1.5)


func _on_stage_cleared(stage: int, first_time: bool) -> void:
	if first_time and not Hero.is_boss_stage(stage):
		play("stage_clear")


func _on_world_completed(_world: int, first_time: bool) -> void:
	if not first_time:
		return
	play("world_done")
	duck(0.10, 5.5)


# -------------------------------------------------------------- what he gains

func _on_level_up(_level: int) -> void:
	if play("level_up"):
		duck(0.55, 0.8)


func _on_stardust(_amount: int, source: String, _at: float) -> void:
	if source != "deed":  # That comes with a sound of its own.
		play("stardust")


func _on_gear_bought(slot: String, _item: Dictionary) -> void:
	_gear_levels[slot] = 0
	play("gear_buy")


## Up a scale with every level, and something more at each tenth.
func _on_gear_levelled(slot: String, level: int) -> void:
	var was := int(_gear_levels.get(slot, level - 1))
	_gear_levels[slot] = level
	if level / 10 > was / 10:
		play("gear_tenth")
	else:
		play("gear_level", 1.0, pow(2.0, (level % 10) / 12.0))


func _on_node_bought(id: String) -> void:
	for effect: Dictionary in Content.tree_node(id).get("effects", []):
		if String(effect.get("op", "")) == "skill":
			return  # _on_skill_unlocked has more to say about it.
	play("learn")


func _on_skill_unlocked(_id: String) -> void:
	play("learn_skill")
	duck(0.5, 1.0)


func _on_skill_used(id: String) -> void:
	play("skill_%s" % id)


func _on_skill_ended(id: String) -> void:
	if Content.skill(id).get("kind", "") in ["timed", "toggle"]:
		play("skill_end")


func _on_skill_ready(id: String) -> void:
	if Hero.skill_number(id, "cooldown") >= 10.0:
		play("skill_ready")


func _on_skill_refused(_id: String, _why: String) -> void:
	play("nope")


func _on_deed(_id: String, _name: String, _description: String) -> void:
	play("deed")


func _on_bazaar_bought(_id: String) -> void:
	play("brew")
