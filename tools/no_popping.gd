extends Node
## Runs along in several windows and looks for anything that turns up in plain
## sight: every plant of every tile has to be drawn, and tiles, marks, clouds,
## islands and monsters have to be there before the picture gets to them.
##
##   godot --path . res://scenes/test/no_popping.tscn [-- N]
##
## N is one of the windows below, counted from 0; without it, all of them. It
## times nothing, so several may run at once.

const WINDOWS: Array[Vector2i] = [
	Vector2i(390, 844), Vector2i(590, 1000), Vector2i(1280, 720), Vector2i(1680, 720), Vector2i(1024, 768)]

var _failed: int = 0


func _ready() -> void:
	SaveManager.use_scratch_folder()
	SaveManager.autosave_enabled = false
	SaveManager.wipe()
	AudioManager.enabled = false
	Achievements.auto_check = false
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Hero.reset_all()
	Hero.crowns = 1
	Hero.enter_world(2)
	Hero.best_stage = 13
	Hero.stage = 13
	Hero.gear["weapon"] = {"slot": "weapon", "name": "x", "rank": 0, "look": 0, "level": 0, "damage": 1e30, "cost": 1.0}
	Hero.recompute()
	var game := (load("res://scenes/game/game.tscn") as PackedScene).instantiate()
	get_tree().root.add_child.call_deferred(game)
	await get_tree().create_timer(1.5).timeout
	var world := get_tree().get_first_node_in_group("world") as GameWorld
	var panels := get_tree().get_first_node_in_group("panels") as PanelHost
	var args := OS.get_cmdline_user_args()
	for size: Vector2i in (WINDOWS if args.is_empty() else [WINDOWS[int(args[0])]]):
		get_window().size = size
		for folded: bool in [false, true]:
			if folded:
				panels.close()
			else:
				panels.open("gear")
			await get_tree().create_timer(0.8).timeout
			await _watch(world, "%d x %d, menu %s" % [size.x, size.y, "shut" if folded else "open"])
	print("--- %d failed ---" % _failed)
	get_tree().quit(1 if _failed > 0 else 0)


func _watch(world: GameWorld, called: String) -> void:
	var land := world.land
	var view := get_viewport().get_visible_rect().size
	var inside := Rect2(Vector2.ZERO, view)
	var bad: Array[String] = []
	var marks := {}
	for mark: LandView.Mark in land._marks:
		marks[mark] = true
	var known := {}
	for one: Monster in world.battle.monsters:
		known[one.id] = true
	var from := world.battle.at
	var tiles := 0
	var until := Time.get_ticks_msec() + 5000
	while Time.get_ticks_msec() < until:
		world.battle.click()
		Hero.energy = 100.0
		await get_tree().process_frame
		var at := world.battle.at
		tiles = land._laid.size()
		# All that is in the picture is on a tile that is laid.
		for edge: float in [world.seen.x + 3.0, world.seen.y - 5.0]:
			if not land._laid.has(floori((at + edge) / LandView.CHUNK)):
				_note(bad, "no tile at %.0f m" % edge)
		# And all that grows on it is drawn.
		for zone: int in land._beds:
			for bed: LandView.Bed in land._beds[zone]:
				var ought := 0
				for index: int in land._laid:
					if int(land._laid[index][0]) == zone:
						@warning_ignore("integer_division")
						var count: int = (bed.kind.places[land._laid[index][1]] as PackedFloat32Array).size() / LandKit.STRIDE
						ought += ceili(count * Settings.detail()) if bed.kind.thin else count
				if bed.drawn.multimesh.visible_instance_count != ought:
					_note(bad, "%d of %d plants" % [bed.drawn.multimesh.visible_instance_count, ought])
		for mark: LandView.Mark in land._marks:
			if not marks.has(mark):
				marks[mark] = true
				if inside.has_point(world.place(mark.at, 1.0, mark.side)) and mark.at > at:
					_note(bad, "%s %.0f m ahead" % [mark.what, mark.at - at])
		for one: Monster in world.battle.monsters:
			if not known.has(one.id):
				known[one.id] = true
				var spot := world.place(one.at, 0.5)
				if inside.has_point(spot) and not Layout.dock(view).has_point(spot):
					_note(bad, "%s %.0f m ahead" % [one.kind, one.at - at])
	_failed += int(not bad.is_empty())
	print("  [%s] %-28s %3d m run, %d tiles, sees %.0f to %.0f m%s" % ["ok" if bad.is_empty() else "FAIL", called,
		world.battle.at - from, tiles, world.seen.x, world.seen.y, "" if bad.is_empty() else ": " + ", ".join(bad.slice(0, 5))])


func _note(bad: Array[String], what: String) -> void:
	if not bad.has(what) and bad.size() < 12:
		bad.append(what)
