extends Node
## Contact sheets of him, as he is seen on the road: every swing, gait, skill and
## set of gear, small, next to each other.
##
##   godot --path . res://scenes/test/shoot_hero.tscn -- OUT.png WHAT [look=N]
##
## WHAT: gear, face (close up, all round), swings, run, gestures, skills, beat (a real fight, frame by frame),
## time (how long his frame takes). Never --headless; APPDATA in a folder of your own.

const CELL := Vector2i(250, 300)
var cell := CELL

var _view: SubViewport
var _camera: Camera3D
var _cells: Array[Image] = []


func _ready() -> void:
	SaveManager.use_scratch_folder()
	SaveManager.autosave_enabled = false
	SaveManager.wipe()
	AudioManager.enabled = false
	var args := OS.get_cmdline_user_args()
	var o := {}
	for arg: String in args.slice(2):
		var parts := arg.split("=", true, 1)
		o[parts[0]] = parts[1] if parts.size() > 1 else "yes"
	_stage()
	var look := int(o.get("look", "4"))
	match args[1]:
		"gear":
			await _gear(o.has("front"))
		"swings":
			await _swings(look)
		"run":
			await _runs(look)
		"path_runs":
			await _path_runs()
		"gestures":
			await _gestures(look)
		"mirror":
			await _mirrors()
		"paths":
			await _paths(o)
		"portraits":
			await _portraits()
		"face":
			await _faces()
		_:
			await _fight(args[1], look, o)
	_save(args[0], int(o.get("columns", "8")))
	get_tree().quit()


func wear(look: int) -> void:
	Hero.gear.clear()
	if look >= 0:
		for one: Dictionary in Content.slots:
			Hero.gear[String(one["id"])] = {"slot": one["id"], "look": look, "level": 0, "damage": 1.0}


func _stage() -> void:
	_view = SubViewport.new()
	_view.size = CELL
	_view.own_world_3d = true
	_view.msaa_3d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_view)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52.0, -28.0, 0.0)
	sun.shadow_enabled = true
	sun.light_energy = 1.25
	sun.light_color = Color("#fff1d6")
	_view.add_child(sun)
	var air := WorldEnvironment.new()
	air.environment = Environment.new()
	air.environment.background_mode = Environment.BG_COLOR
	air.environment.background_color = Color("#7fae55")
	air.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.environment.ambient_light_color = Color("#b9cfe6")
	air.environment.ambient_light_energy = 0.55
	_view.add_child(air)
	var ground := MeshInstance3D.new()
	ground.mesh = PlaneMesh.new()
	(ground.mesh as PlaneMesh).size = Vector2(60.0, 60.0)
	var grass := StandardMaterial3D.new()
	grass.albedo_color = Color("#4d6b30")
	ground.material_override = grass
	_view.add_child(ground)
	_camera = Camera3D.new()
	_camera.fov = 24.0
	_view.add_child(_camera)
	_look(37.0, 2.9)


## As GameWorld looks at him: `yaw` from behind his right shoulder.
func _look(yaw: float, tall: float, pitch: float = 38.0) -> void:
	var y := deg_to_rad(yaw)
	var p := deg_to_rad(pitch)
	var forward := Vector3(cos(y), 0.0, -sin(y)) * cos(p) + Vector3.DOWN * sin(p)
	var right := forward.cross(Vector3.UP).normalized()
	_camera.basis = Basis(right, right.cross(forward), -forward)
	_camera.position = Vector3(0.35, 0.95, 0.0) - forward * (tall * 0.5 / tan(deg_to_rad(12.0)))
	_camera.make_current()


func _snap() -> void:
	await RenderingServer.frame_post_draw
	_cells.append(_view.get_texture().get_image())


func _save(path: String, columns: int) -> void:
	if _cells.is_empty():
		return
	@warning_ignore("integer_division")
	var rows := (_cells.size() + columns - 1) / columns
	var sheet := Image.create(columns * cell.x, rows * cell.y, false, _cells[0].get_format())
	for i in _cells.size():
		@warning_ignore("integer_division")
		sheet.blit_rect(_cells[i], Rect2i(Vector2i.ZERO, cell), Vector2i(i % columns, i / columns) * cell)
	sheet.save_png(path)


func _body() -> HeroBody:
	var body := HeroBody.new()
	_view.add_child(body)
	return body


func _gear(front: bool) -> void:
	var pose := HeroMoves.blank()
	for yaw: float in ([24.0, 50.0] if not front else [205.0, 240.0]):
		_look(yaw, 2.6, 38.0 if not front else 12.0)
		for look in range(-1 if not front else 0, 8):
			if yaw == 50.0 and look == -1:
				continue
			wear(look)
			var body := _body()
			HeroMoves.guard(0.0, pose)
			for _i in 40:
				body.stand(pose, 0.016, Vector3(-3.0, 0.0, 0.0))
			await _snap()
			body.queue_free()


func _faces() -> void:
	var pose := HeroMoves.blank()
	for look: int in [-1, 1]:
		for yaw: float in [180.0, 215.0, 250.0, 300.0, 0.0, 37.0]:
			wear(look)
			var body := _body()
			_look(yaw, 1.25, 10.0 if yaw > 100.0 else 38.0)
			_camera.position.y += 0.62
			HeroMoves.guard(0.0, pose)
			for _i in 30:
				body.stand(pose, 0.016, Vector3(-2.0, 0.0, 0.0))
			await _snap()
			body.queue_free()


func _swings(look: int) -> void:
	wear(look)
	var body := _body()
	var pose := HeroMoves.blank()
	_look(37.0, 3.6)
	for which in HeroMoves.SWINGS.size():
		for part in 3:
			var key := HeroMoves.swing(which, part)
			for i in 12:
				body.stand(key, 0.016, Vector3(-1.0, 0.0, 0.0))
			await _snap()
		HeroMoves.mix(HeroMoves.swing(which, 0), HeroMoves.swing(which, 1), 0.6, pose)
		body.stand(pose, 0.016, Vector3(-1.0, 0.0, 0.0))
		await _snap()


func _runs(look: int) -> void:
	wear(look)
	var body := _body()
	var pose := HeroMoves.blank()
	for speed: float in [6.5, 24.0]:
		for k in 8:
			HeroMoves.run(k / 8.0, speed, pose)
			for _i in 12:
				body.stand(pose, 0.016, Vector3(-speed * 0.8, 0.0, 0.0))
			await _snap()


## How each of the five gets about: a walk and a sprint, six moments of each.
func _path_runs() -> void:
	cell = Vector2i(200, 220)
	_view.size = cell
	for which: String in PathMoves.STYLES:
		var body := _body()
		body.pretend_form = which
		body.dress()
		body.scale = Vector3.ONE * body.large
		var pose := HeroMoves.blank()
		for speed: float in [6.5, 24.0]:
			for k in 6:
				HeroMoves.run(k / 6.0, speed, pose)
				PathMoves.run(which, k / 6.0, speed, 0.0, pose)
				for _i in 12:
					body.stand(pose, 0.016, Vector3(-speed * 0.8, 0.0, 0.0))
				await _snap()
		body.queue_free()
		await get_tree().process_frame


func _gestures(look: int) -> void:
	wear(look)
	var body := _body()
	var pose := HeroMoves.blank()
	for one: Array[Array] in [HeroMoves.SHOUT, HeroMoves.BREATHE, HeroMoves.CHEER, HeroMoves.SLUMP]:
		for k in 8:
			HeroMoves.gesture(one, HeroMoves.length(one) * (k + 0.5) / 8.0, pose)
			for _i in 8:
				body.stand(pose, 0.016, Vector3(-0.7, 0.0, 0.0))
			await _snap()


## The real HeroView in a world of its own, with a battle that is fed by hand.
func _fight(what: String, look: int, o: Dictionary) -> void:
	wear(look)
	if o.has("path"):
		Hero.path = o["path"]
		Hero.path_nodes = {}
	if o.has("small"):
		cell = Vector2i(170, 190)
		_view.size = cell
	if o.has("beast"):
		Hero.active["beast"] = 1e9
	var world := GameWorld.new()
	world.battle = Battle.new()
	world.battle.set_physics_process(false)
	_view.add_child(world.battle)
	var hero := HeroView.new()
	hero.setup(world)
	_view.add_child(hero)
	hero.set_process(false)
	_look(37.0, float(o.get("tall", "3.8")))
	var battle := world.battle
	battle.at = 0.0
	for one: Monster in battle.monsters:
		one.hp = 1e30
		one.max_hp = 1e30
	battle.monsters[0].at = float(o.get("gap", "1.7"))
	var every := int(o.get("every", "2"))
	var shots := int(o.get("shots", "24"))
	var taps := float(o.get("taps", "0"))
	var tap := 0.0
	for skill: String in what.split("+"):
		match skill:
			"beat":
				pass
			"level":
				EventBus.level_up.emit(2)
			"escape":
				battle.winded = 1.5
				EventBus.boss_escaped.emit(5)
			"time":
				await _time(hero, battle)
				return
			_:
				Hero.active[skill] = 5.0
				if skill == "titan":
					Hero.titan_hits = 1
				elif skill == "heavy":
					Hero.heavy_hits = 99
				elif skill == "flurry":
					battle._flurry_left = 40
				if skill in ["titan", "heavy", "flurry", "breath", "rewind"]:
					Hero.active.erase(skill)
				if PathMoves.STYLES.has(Hero.path) and Content.skill(skill).has("path") or skill in PathMoves.BLOWS or not PathMoves.gesture_of(skill).is_empty():
					Hero.active.erase(skill)
					battle.arts.use(skill)
				EventBus.skill_used.emit(skill)
	for frame in shots * every:
		battle.step(1.0 / 60.0)
		Hero.energy = 100.0
		if taps > 0.0:
			tap += taps / 60.0
			if tap >= 1.0:
				tap -= 1.0
				battle.click()
		hero._process(1.0 / 60.0)
		var off := Vector3(hero.position.x, 0.0, hero.position.z)
		_camera.position += off - _followed
		_followed = off
		if frame % every == 0:
			await _snap()


func _mirrors() -> void:
	cell = Vector2i(360, 300)
	for path: String in ["frankenstein", "vampire", "werewolf", "necromancer", "reaper"]:
		Hero.path = path
		var mirror := LookMirror.new()
		mirror.size = Vector2(cell)
		add_child(mirror)
		await get_tree().create_timer(0.4).timeout
		await RenderingServer.frame_post_draw
		_cells.append(get_viewport().get_texture().get_image().get_region(Rect2i(Vector2i.ZERO, cell)))
		mirror.queue_free()
		await get_tree().process_frame
	Hero.path = ""
	for one: Array in [[-1, ""], [0, ""], [2, "hat_wizard"], [3, ""], [4, "cape_star"], [5, ""],
			[6, ""], [7, ""], [4, "outfit_gold"], [3, "trail_rainbow"], [2, "gloves_gilded"], [-1, "hat_crown"]]:
		wear(one[0])
		var mirror := LookMirror.new()
		mirror.size = Vector2(cell)
		add_child(mirror)
		if one[1] != "":
			mirror.try_on(Cosmetics.definition(one[1]))
		await get_tree().create_timer(0.33 if one[1] == "trail_rainbow" else 0.5).timeout
		await RenderingServer.frame_post_draw
		_cells.append(get_viewport().get_texture().get_image().get_region(Rect2i(Vector2i.ZERO, cell)))
		mirror.queue_free()
		await get_tree().process_frame


var _followed := Vector3.ZERO


func _time(hero: HeroView, battle: Battle) -> void:
	for id: String in ["warcry", "fortune", "storm", "quickstep"]:
		Hero.active[id] = 1e9
	var spent := 0
	for _i in 600:
		battle.step(1.0 / 60.0)
		Hero.energy = 100.0
		battle.click()
		var from := Time.get_ticks_usec()
		hero._process(1.0 / 60.0)
		spent += Time.get_ticks_usec() - from
	print("HIS FRAME: %.3f ms with everything on" % (spent / 600.0 / 1000.0))
	Hero.active.clear()
	spent = 0
	for _i in 600:
		battle.step(1.0 / 60.0)
		var from := Time.get_ticks_usec()
		hero._process(1.0 / 60.0)
		spent += Time.get_ticks_usec() - from
	print("HIS FRAME: %.3f ms just fighting; %d corners" % [spent / 600.0 / 1000.0,
		hero.body.shape.mesh.surface_get_array_len(0)])
	var dressed := Time.get_ticks_usec()
	hero.body._wearing = ""
	hero.body.dress()
	print("CHANGING CLOTHES: %.2f ms" % ((Time.get_ticks_usec() - dressed) / 1000.0))
	if hero.body.form == "werewolf":
		for _i in 60:
			await get_tree().process_frame
		var turned := Time.get_ticks_usec()
		hero.body.pretend_form = "werewolf_beast"
		hero.body.dress()
		print("TURNING: %.2f ms" % ((Time.get_ticks_usec() - turned) / 1000.0))


## Everybody he can become, all round, on his guard, or in `move=N`'s landing.
func _paths(o: Dictionary) -> void:
	var side := int(o.get("cell", "300"))
	cell = Vector2i(side, side)
	_view.size = cell
	for which: String in String(o.get("who", "frankenstein,vampire,werewolf,werewolf_beast,necromancer,reaper")).split(","):
		var body := _body()
		body.pretend_form = which
		body.dress()
		body.scale = Vector3.ONE * body.large
		var pose := HeroMoves.blank()
		for view: Array in [[37.0, 3.4, 38.0], [0.0, 3.4, 25.0], [150.0, 3.2, 12.0], [215.0, 3.2, 12.0]]:
			_look(view[0], view[1], view[2])
			for _k in 12:
				HeroMoves.guard(0.0, pose)
				body.stand(pose, 0.016, Vector3(-2.0, 0.0, 0.0))
				await get_tree().process_frame
			await _snap()
		body.queue_free()


## For the page where they are chosen: assets/sprites/paths/<path>.png, from the front,
## on nothing. Kept in the game's folder, so look at them before committing.
func _portraits() -> void:
	const SIDE := 320
	cell = Vector2i(SIDE, SIDE)
	_view.size = cell * 2
	_view.transparent_bg = true
	for node: Node in _view.get_children():
		if node is WorldEnvironment:
			(node as WorldEnvironment).environment.background_mode = Environment.BG_CLEAR_COLOR
		elif node is MeshInstance3D:
			(node as MeshInstance3D).visible = false
	DirAccess.make_dir_recursive_absolute("res://assets/sprites/paths")
	for one: Array in [["frankenstein", 0.88, 1.75], ["vampire", 0.98, 1.60], ["werewolf", 0.96, 1.62], ["werewolf_beast", 0.98, 1.85],
			["necromancer", 1.14, 2.15], ["reaper", 1.14, 2.15]]:
		var body := _body()
		body.pretend_form = one[0]
		body.dress()
		var pose := HeroMoves.blank()
		_look(212.0, one[2], 7.0)
		_camera.position += Vector3(-0.20, float(one[1]) - 0.95 + 0.22, 0.0)
		for _k in 24:
			PathMoves.proud(one[0], 0.6, pose)
			if one[0] in ["necromancer", "reaper"]:  # All of what they carry.
				pose[HeroMoves.RY] = -0.40
				pose[HeroMoves.RX] = 0.10
				pose[HeroMoves.WP] = 100.0
				pose[HeroMoves.WY] = 60.0
				pose[HeroMoves.WT] = -60.0
			body.stand(pose, 0.016, Vector3(-1.2, 0.0, 0.0))
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var shot := _view.get_texture().get_image()
		shot.convert(Image.FORMAT_RGBA8)
		shot.resize(SIDE, SIDE, Image.INTERPOLATE_LANCZOS)
		shot.save_png("res://assets/sprites/paths/%s.png" % one[0])
		var on := Image.create_empty(SIDE, SIDE, false, Image.FORMAT_RGBA8)
		on.fill(Color("#3a2f36"))
		on.blend_rect(shot, Rect2i(0, 0, SIDE, SIDE), Vector2i.ZERO)
		on.convert(_cells[0].get_format() if not _cells.is_empty() else Image.FORMAT_RGBA8)
		_cells.append(on)
		body.queue_free()
