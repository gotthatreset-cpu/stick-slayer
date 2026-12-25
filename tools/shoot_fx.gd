extends Node
## Stages every effect and photographs it as it goes: a sheet with a row to each
## effect and a column to each moment. Or measures what they cost.
##
##   godot --path . --fixed-fps 60 res://scenes/test/shoot_fx.tscn -- OUT.png 590 1280 \
##       what=storm,titan [at=0.05,0.12,0.2,0.3,0.45,0.7,1,1.5] [tall=300] [stage=12] \
##       [path=ID] [world=1] [gear=6] [whole=yes] [hud=yes]
##   godot --path . res://scenes/test/shoot_fx.tscn -- cost 590 1280 [stage=12]
##
## --fixed-fps makes the moments exact however long a photograph takes. Never
## --headless. `whole` shows the window and not only the fight.
## Blows: hits, crit, heavy_hit, patter (20 a second), kill, elite, chest, boss,
## boss_dies, escaped, level, dust. Skills: their ids. Moments (ceremony.gd):
## m_arrives, m_beaten, m_escaped, m_level, m_land, m_skill, m_deed, m_dust, m_world.

var o := {}
var game: Node
var battle: Battle
var world: GameWorld
var _ears: AudioEffectCapture
var _peak: float = 0.0
var _sum: float = 0.0
var _frames: int = 0


func _process(_delta: float) -> void:
	if _ears == null:
		return
	var got := _ears.get_buffer(_ears.get_frames_available())
	for one: Vector2 in got:
		var v := maxf(absf(one.x), absf(one.y))
		_peak = maxf(_peak, v)
		_sum += v * v
	_frames += got.size()


func _heard() -> String:
	if _ears == null or _frames == 0:
		return ""
	var said := "  peak %.1f dB, rms %.1f dB" % [linear_to_db(_peak), linear_to_db(sqrt(_sum / _frames))]
	_peak = 0.0
	_sum = 0.0
	_frames = 0
	return said


func _ready() -> void:
	SaveManager.use_scratch_folder()
	SaveManager.autosave_enabled = false
	SaveManager.wipe()
	Achievements.auto_check = false
	var args := OS.get_cmdline_user_args()
	var size := Vector2i(int(args[1]), int(args[2]))
	DisplayServer.window_set_size(size)
	get_window().size = size
	for arg: String in args.slice(3):
		var parts := arg.split("=", true, 1)
		o[parts[0]] = parts[1] if parts.size() > 1 else "yes"
	AudioManager.enabled = o.has("sound")
	if o.has("sound"):
		# What the speakers would have been given, to measure: run with
		# --audio-driver Dummy, and nobody hears a thing.
		_ears = AudioEffectCapture.new()
		AudioServer.add_bus_effect(0, _ears)
	_start(int(o.get("stage", "12")))
	for _i in 4:
		await get_tree().process_frame
	if args[0] == "cost":
		await _cost()
		get_tree().quit()
		return
	var moments: PackedStringArray = String(o.get("at", "0.05,0.12,0.2,0.3,0.45,0.7,1,1.5")).split(",")
	var tall := int(o.get("tall", "300"))
	var rows: Array[Image] = []
	for what: String in String(o.get("what", "hits")).split(","):
		await _settle(what)
		_heard()
		var row: Image = null
		var gone := 0.0
		var began := false
		for k in moments.size():
			while gone < float(moments[k]):
				_keep_on(what, gone, began)
				began = true
				await get_tree().process_frame
				gone += 1.0 / 60.0
			await RenderingServer.frame_post_draw
			var shot := _photograph(tall)
			if row == null:
				row = Image.create_empty((shot.get_width() + 4) * moments.size(), tall + 4, false, Image.FORMAT_RGB8)
			row.blit_rect(shot, Rect2i(Vector2i.ZERO, shot.get_size()), Vector2i(k * (shot.get_width() + 4), 0))
			gone += 1.0 / 60.0
		rows.append(row)
		print("shot ", what, "  bits ", world.fx._live, "  space ", world.fx.space.count(),
			"  letters ", world.fx.front.count(), _heard())
	var wide := 0
	var high := 0
	for row: Image in rows:
		wide = maxi(wide, row.get_width())
		high += row.get_height()
	var sheet := Image.create_empty(wide, high, false, Image.FORMAT_RGB8)
	var y := 0
	for row: Image in rows:
		sheet.blit_rect(row, Rect2i(Vector2i.ZERO, row.get_size()), Vector2i(0, y))
		y += row.get_height()
	sheet.save_png(args[0])
	get_tree().quit()


func _start(stage: int) -> void:
	Hero.crowns = int(o.get("world", "1")) - 1
	Hero.enter_world(int(o.get("world", "1")))
	Hero.best_stage = stage
	Hero.stage = stage
	for _i in int(o.get("gear", "6")):
		Hero.gold = Hero.offer_cost()
		Hero.buy_offer(0)
	Hero.gold = 1234.0
	Hero.path = String(o.get("path", ""))
	Hero.recompute()
	game = (load("res://scenes/game/game.tscn") as PackedScene).instantiate()
	add_child(game)
	world = game.get_node("World") as GameWorld
	battle = world.battle
	if not o.has("hud"):
		for one: String in ["HUD", "Panels"]:
			(game.get_node(one) as CanvasLayer).visible = false


func _photograph(tall: int) -> Image:
	var shot := get_viewport().get_texture().get_image()
	var view := get_viewport().get_visible_rect().size
	var by := shot.get_width() / view.x
	var part := Layout.fight(view)
	if not o.has("whole"):
		shot = shot.get_region(Rect2i(part.position * by, part.size * by))
	shot.convert(Image.FORMAT_RGB8)
	shot.resize(roundi(shot.get_width() * float(tall) / shot.get_height()), tall, Image.INTERPOLATE_LANCZOS)
	return shot


## Run up to the next one, with everything quiet, and stand there.
func _settle(what: String) -> void:
	for id: String in Hero.active.keys():
		Hero.active.erase(id)
	Hero.heavy_hits = 0
	Hero.titan_hits = 0
	Hero.cooldowns.clear()
	Hero.soul_hits = 0
	battle.arts.forget()
	if what in ["boss", "boss_dies", "escaped", "m_arrives"] and not Hero.is_boss_stage():
		Hero.best_stage = maxi(Hero.best_stage, 15)
		battle.start_stage(15)
	elif Hero.is_boss_stage() and not what.begins_with("boss"):
		battle.start_stage(int(o.get("stage", "12")))
	for _i in 900:
		await get_tree().process_frame
		var foe := battle.target()
		foe.hp = foe.max_hp
		if battle.in_reach() != null and not (what == "boss" and battle.boss_clock <= 0.0):
			break
		if what == "boss" and foe.at - battle.at < 3.2:
			return
		if what in ["bats", "pounce"] and foe.at - battle.at < 5.5:
			return
	battle._swing = INF  # He stands still unless told to.
	for _i in 110:
		await get_tree().process_frame


func _hit(kind: String, crit: bool) -> void:
	var foe := battle.target()
	var amount := Hero.attack_damage() * randf_range(0.8, 1.2) * (3.0 if crit else 1.0)
	EventBus.hero_attacked.emit(kind)
	EventBus.monster_hit.emit(foe, amount, kind, crit)


func _kill() -> void:
	battle._die(battle.target())


## Called before every frame; `began` is false the first time.
func _keep_on(what: String, gone: float, began: bool) -> void:
	var foe := battle.target()
	if what != "boss":
		foe.hp = maxf(foe.hp, 1.0)
	var beat := roundi(gone * 60.0)
	match what:
		"hits":
			if beat % 24 == 0:
				_hit("attack", false)
			elif beat % 11 == 0:
				_hit("click", false)
		"patter":
			if beat % 3 == 0:
				_hit(["storm", "storm", "click", "attack", "storm", "flurry"][(beat / 3) % 6], (beat / 3) % 7 == 3)
		"boss":
			if not began:
				battle._swing = 0.5
		_:
			if not began:
				_once(what, foe)


func _once(what: String, foe: Monster) -> void:
	match what:
		"crit":
			_hit("attack", true)
		"heavy_hit":
			Hero.heavy_hits = 4
			world.fx._heavy_before = 5
			_hit("attack", false)
		"kill":
			_hit("attack", false)
			_kill()
		"elite":
			foe.elite = true
			_kill()
		"chest":
			foe.kind = "chest"
			foe.treasure = true
			_kill()
		"boss_dies":
			_hit("attack", true)
			_kill()
		"escaped":
			battle.boss_clock = 0.001
		"level":
			EventBus.level_up.emit(12)
		"dust":
			EventBus.stardust_gained.emit(2, "boss", battle.at + 1.7)
		"shards":
			EventBus.shards_gained.emit(3, battle.at + 1.7)
		"crew":
			for _i in 5:
				battle.arts._raise("", 9)
		"m_arrives":
			game.get_node("Ceremony").set("_boss_at", -100000)
			EventBus.boss_started.emit(foe)
		"m_beaten":
			EventBus.boss_beaten.emit(15, true)
		"m_escaped":
			EventBus.boss_started.emit(foe)
			foe.hp = foe.max_hp * 0.08
			EventBus.boss_escaped.emit(15)
		"m_level":
			Hero.level = 12
			EventBus.level_up.emit(12)
		"m_land":
			game.get_node("Ceremony").set("_born", -100000)
			EventBus.zone_changed.emit(1, ZoneManager.zone_name(1))
		"m_skill":
			EventBus.skill_unlocked.emit("titan")
		"m_deed":
			EventBus.deed_done.emit("kills_100", "Pest Control", "Beat 100 monsters.")
		"m_dust":
			EventBus.stardust_gained.emit(50, "boss", battle.at + 1.7)
		"m_world":
			EventBus.world_completed.emit(1, true)
		_:
			Hero.energy = 100.0
			Hero.mana = 100.0
			if what == "rewind":
				Hero.last_skill = "titan"
			if what == "titan":
				battle._swing = 0.75
			if not Content.skill(what).get("path", "").is_empty() or what in PathMoves.BLOWS or not PathMoves.gesture_of(what).is_empty():
				foe.hp = 1e30
				foe.max_hp = 1e30
				if what == "burst" or what == "rally":
					for _i in 5:
						battle.arts._raise("", 9)
				if what in ["bolt", "souls", "feast", "door", "toll"]:
					battle._swing = 0.4
				battle.arts.use(what)
				EventBus.skill_used.emit(what)
				return
			Hero.nodes["_all"] = 1
			_use(what)


## As Battle does it, whether he has learnt it or not.
func _use(id: String) -> void:
	match id:
		"heavy":
			Hero.heavy_hits = 6
		"titan":
			Hero.titan_hits = 1
		"flurry":
			battle._flurry_left = 5
		"storm":
			Hero.active[id] = INF
		"warcry", "fortune", "quickstep":
			Hero.active[id] = 20.0
	EventBus.skill_used.emit(id)


## Twenty blows a second, three skills going, a death every third of a second.
func _cost() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	await _settle("hits")
	for busy: bool in [false, true]:
		world.fx.spent = 0
		var frames := 0
		var worst := 0
		var most := 0
		var began := Time.get_ticks_usec()
		var last_hit := 0
		var last_kill := 0
		var hits := 0
		if busy:
			_use("storm")
			_use("warcry")
			_use("fortune")
		while Time.get_ticks_usec() - began < 8000000:
			var now := (Time.get_ticks_usec() - began) / 1000
			if busy:
				Hero.energy = 100.0
				if now - last_hit >= 50:
					last_hit = now
					hits += 1
					battle.target().hp = maxf(battle.target().hp, 1.0)
					_hit(["storm", "click", "attack", "storm"][hits % 4], hits % 6 == 0)
				if now - last_kill >= 330:
					last_kill = now
					_kill()
					battle.at = battle.target().at - 1.6
			var before := world.fx.spent
			await get_tree().process_frame
			worst = maxi(worst, world.fx.spent - before)
			most = maxi(most, world.fx.space.count())
			frames += 1
		var took := (Time.get_ticks_usec() - began) / 1000.0 / frames
		print("%s: %.3f ms of effects a frame, worst %.2f, most pictures %d, coins %d; frame %.2f ms, %d draw calls" % [
			"storm" if busy else "quiet", world.fx.spent / 1000.0 / frames, worst / 1000.0, most,
			world.fx.loot.count(), took,
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
