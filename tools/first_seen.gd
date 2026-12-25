extends Node
## Finds what makes a frame slow the first time it is drawn: plays from the very
## start of a new game and says, for every slow frame, what had never been on
## the screen before.
##
##   godot --path . res://scenes/test/first_seen.tscn -- [seconds=40] [slow=20] [stage=1] [fast=yes] [jump=STAGE] [path=ID]
##
## Never --headless. Launch it TWICE with the same APPDATA: the first time is a
## new player, the second everybody else, whose saved shaders once cost 7 s
## (see shader_cache in project.godot).

var _seen: Dictionary = {}
var _drew_from: int = 0
var _drew: int = 0


func _ready() -> void:
	SaveManager.use_scratch_folder()
	SaveManager.autosave_enabled = false
	SaveManager.wipe()
	AudioManager.enabled = false
	var o := {}
	for arg: String in OS.get_cmdline_user_args():
		var parts := arg.split("=", true, 1)
		o[parts[0]] = parts[1] if parts.size() > 1 else "yes"
	DisplayServer.window_set_size(Vector2i(590, 1280))
	get_window().size = Vector2i(590, 1280)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 60
	if o.has("fast"):  # as measure_frames.gd has him
		Content.balance["run_speed"] = 25.0
		Content.balance["attack_seconds"] = 0.05
		Content.balance["kills_per_stage"] = 4
		Hero.recompute()
	Hero.best_stage = int(o.get("stage", "1"))
	Hero.stage = Hero.best_stage
	if o.has("path"):  # He takes it after five seconds, with all of its skills.
		Hero.level = 200
		Hero.path_nodes[o["path"]] = {}
		for node: Dictionary in Content.path(o["path"])["nodes"]:
			Hero.path_nodes[o["path"]][node["id"]] = 1
	else:
		Hero._stats["damage"] = 1.0e6
	RenderingServer.frame_pre_draw.connect(func() -> void: _drew_from = Time.get_ticks_usec())
	RenderingServer.frame_post_draw.connect(func() -> void: _drew = Time.get_ticks_usec() - _drew_from)
	var game := (load("res://scenes/game/game.tscn") as PackedScene).instantiate()
	get_tree().root.add_child.call_deferred(game)
	var began := Time.get_ticks_msec()
	var last := Time.get_ticks_usec()
	var fresh: Array[String] = []
	var frame := 0
	var sum := 0.0
	while Time.get_ticks_msec() - began < float(o.get("seconds", "40")) * 1000.0:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		var took := (now - last) / 1000.0
		last = now
		frame += 1
		if o.has("jump") and frame == 22:
			var battle := get_tree().get_first_node_in_group("battle") as Battle
			Hero.best_stage = int(o["jump"])
			battle.go_to_stage(Hero.best_stage)
			Hero.auto_advance = true
		if o.has("path") and Hero.path.is_empty() and Time.get_ticks_msec() - began > 5000:
			fresh.append("PATH")
			Hero.choose_path(String(o["path"]))
			Hero.recompute()
		elif not Hero.path.is_empty() and frame % 60 == 0:
			var fight := get_tree().get_first_node_in_group("battle") as Battle
			Hero.energy = Hero.stat("energy_max")
			Hero.mana = Hero.stat("mana_max")
			for foe: Monster in fight.monsters:
				foe.max_hp = Hero.attack_damage() * 40.0
				foe.hp = foe.max_hp if foe.hp > 0.0 else 0.0
			for art: String in Hero.known_arts():
				if fight.why_not(art).is_empty() and fight.use_skill(art):
					print("  frame %d uses %s" % [frame, art])
					break
		# What was drawn in the frame that has just ended was found at its start.
		if took > float(o.get("slow", "20")):
			sum += took
			print("frame %4d stage %d  %5.1f s  %7.1f ms, %7.1f drawing   new: %s" % [
				frame, Hero.stage, (Time.get_ticks_msec() - began) / 1000.0, took, _drew / 1000.0, ", ".join(fresh)])
		fresh = _look(get_tree().root)
		last = Time.get_ticks_usec()
	print("slow frames together: %.0f ms" % sum)
	get_tree().quit()


func _look(root: Node) -> Array[String]:
	var fresh: Array[String] = []
	for node: Node in root.find_children("*", "GeometryInstance3D", true, false):
		var one := node as GeometryInstance3D
		if not one.is_visible_in_tree():
			continue
		var shape: Mesh = null
		var many := one as MultiMeshInstance3D
		if many != null:
			if many.multimesh == null or many.multimesh.visible_instance_count == 0:
				continue
			shape = many.multimesh.mesh
		elif one is MeshInstance3D:
			shape = (one as MeshInstance3D).mesh
		var paint: Material = one.material_override
		if paint == null and shape != null and shape.get_surface_count() > 0:
			paint = (one as MeshInstance3D).get_active_material(0) if one is MeshInstance3D \
				else shape.surface_get_material(0)
		var shader := "-"
		if paint is ShaderMaterial and (paint as ShaderMaterial).shader != null:
			shader = (paint as ShaderMaterial).shader.resource_path.get_file()
		elif paint != null:
			shader = paint.get_class()
		var what := "%s/%s%s" % [one.get_parent().name, shader, " many" if many != null else ""]
		if not _seen.has(what):
			_seen[what] = true
			fresh.append(what)
	return fresh
