extends Node
## How long frames take while he runs flat out from one land into the next,
## where a new kit, light and weather all come at once; and a picture of each
## border as he crosses it.
##
##   godot --path . res://scenes/test/measure_frames.tscn -- <width> <height> [shots=folder] [speed=25] [until=8] [one=yes] [fps=60]
##   ... <width> <height> paths=yes   one fight for every path, with all of its skills and storms going
##
## Never --headless. Point APPDATA at a scratch folder: see shoot.gd.

const WORLD := "res://scenes/game/game.tscn"

var _drew_from: int = 0
var _drew: int = 0


func _ready() -> void:
	SaveManager.use_scratch_folder()
	SaveManager.autosave_enabled = false
	SaveManager.wipe()
	AudioManager.enabled = false
	var args := OS.get_cmdline_user_args()
	var size := Vector2i(int(args[0]), int(args[1]))
	var o := {}
	for arg: String in args.slice(2):
		var parts := arg.split("=", true, 1)
		o[parts[0]] = parts[1] if parts.size() > 1 else "yes"
	DisplayServer.window_set_size(size)
	get_window().size = size
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = int(o.get("fps", "0"))
	# Eight lands in a world, twelve stages and a half each, and a hero who
	# kills everything with one blow and runs as fast as he ever can.
	Content.balance["world_lands"] = [[0, 1, 2, 3, 4, 5, 6, 7]] if not o.has("one") else [[0]]
	Content.balance["run_speed"] = float(o.get("speed", "25"))
	Content.balance["attack_seconds"] = 0.05
	Content.balance["kills_per_stage"] = 4
	Hero.enter_world(1)
	Hero.stage = 1
	Hero.recompute()
	Hero._stats["damage"] = 1.0e30
	var game := (load(WORLD) as PackedScene).instantiate()
	get_tree().root.add_child.call_deferred(game)
	for _i in 20:
		await get_tree().process_frame
	RenderingServer.frame_pre_draw.connect(func() -> void: _drew_from = Time.get_ticks_usec())
	RenderingServer.frame_post_draw.connect(func() -> void: _drew = Time.get_ticks_usec() - _drew_from)
	var world := get_tree().get_first_node_in_group("world") as GameWorld
	# off=ceremony,hud,air,arena: leave a part out, to find who is slow.
	for part: String in String(o.get("off", "")).split(",", false):
		match part:
			"ceremony":
				game.get_node("Ceremony").free()
			"hud":
				game.get_node("HUD").free()
			"air":
				world.land.air.set_process(false)
	var battle := world.battle
	if o.has("paths"):
		await _paths(battle)
		get_tree().quit()
		return
	print("land        average   99%%    worst ms   draws   objects   triangles")
	for land in range(1, int(o.get("until", "8"))):
		# Two stages before it begins.
		var stage := ceili(land * 100.0 / 8.0) - 1
		Hero.best_stage = stage
		Hero.auto_advance = true
		battle.go_to_stage(stage)
		for _i in 30:
			await get_tree().process_frame
		var took: Array[float] = []
		var last := Time.get_ticks_usec()
		var most := Vector3.ZERO
		var shot := false
		var began := Time.get_ticks_msec()
		while Time.get_ticks_msec() - began < 12000:
			await get_tree().process_frame
			var now := Time.get_ticks_usec()
			took.append((now - last) / 1000.0)
			if took[-1] > (20.0 if Engine.max_fps == 0 else 1600.0 / Engine.max_fps):
				print("  slow frame %.1f ms (%.1f drawing) at stage %d, %.0f m, boss clock %.1f, %s, laid %s" % [
					took[-1], _drew / 1000.0, Hero.stage, battle.at, battle.boss_clock,
					battle.monsters.map(func(m: Monster) -> String: return m.kind), world.road.lands])
			last = now
			most = most.max(Vector3(
				Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
				Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
				Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
			var border: float = world.road.lands.back().x
			if o.has("shots") and not shot and world.road.lands.size() > 1 and battle.at > border - 3.0:
				shot = true
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(
					"%s/border_%d.png" % [o["shots"], land])
				last = Time.get_ticks_usec()
		took.sort()
		var sum := 0.0
		for one: float in took:
			sum += one
		print("%-10s %8.2f %6.2f %9.1f %7d %9d %11d" % [
			ZoneManager.zone_name(land).left(10), sum / took.size(), took[int(took.size() * 0.99)],
			took[-1], most.x, most.y, most.z])
	get_tree().quit()


## All the steps of each, a foe that lasts, five taps a second, and everything he
## knows used the moment it can be.
func _paths(battle: Battle) -> void:
	print("path          average   99%   worst ms   draws   triangles")
	for id: String in ["", "frankenstein", "vampire", "werewolf", "necromancer", "reaper"]:
		Hero.level = 200
		Hero.path = id
		for node: Dictionary in Content.path(id).get("nodes", []):
			if not Hero.path_nodes.has(id):
				Hero.path_nodes[id] = {}
			Hero.path_nodes[id][node["id"]] = 1
		for node: Dictionary in Content.tree:
			if String(node.get("skill", "")) != "":
				Hero.nodes[node["id"]] = 1
		Hero.recompute()
		EventBus.path_chosen.emit(id)
		Hero.auto_advance = false
		battle.go_to_stage(14)
		var took: Array[float] = []
		var most := Vector2.ZERO
		var began := Time.get_ticks_msec()
		var last := Time.get_ticks_usec()
		var tapped := 0
		var used := {}
		while Time.get_ticks_msec() - began < 8000:
			await get_tree().process_frame
			var now := Time.get_ticks_usec()
			if Time.get_ticks_msec() - began > 1000:
				took.append((now - last) / 1000.0)
			last = now
			for foe: Monster in battle.monsters:
				foe.max_hp = Hero.attack_damage() * 40.0
				foe.hp = maxf(foe.hp, foe.max_hp * 0.3) if foe.hp > 0.0 else 0.0
			Hero.energy = Hero.stat("energy_max")
			Hero.mana = Hero.stat("mana_max")
			if Time.get_ticks_msec() - began > tapped * 200:
				tapped += 1
				battle.click()
				var all: Array = Hero.known_skills() + Hero.known_arts()
				for k in all.size():  # Each in its turn.
					var skill: String = all[(tapped + k) % all.size()]
					Hero.cooldowns.erase(skill)
					if battle.why_not(skill).is_empty() and battle.use_skill(skill):
						used[skill] = true
						break
			most = most.max(Vector2(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
				Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
		took.sort()
		var sum := 0.0
		for one: float in took:
			sum += one
		print("%-13s %7.2f %6.2f %8.1f %7d %11d   %d skills used" % [id if not id.is_empty() else "none", sum / took.size(),
			took[int(took.size() * 0.99)], took[-1], most.x, most.y, used.size()])
