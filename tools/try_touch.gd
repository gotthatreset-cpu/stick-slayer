extends Node
## Presses things the way a finger does, through the real input, and says what
## it cost. Needs a window:
##
##   godot --path . res://scenes/test/try_touch.tscn

var _failed: int = 0


func _ready() -> void:
	SaveManager.use_scratch_folder()
	SaveManager.autosave_enabled = false
	SaveManager.wipe()
	AudioManager.enabled = false
	Achievements.auto_check = false
	DisplayServer.window_set_size(Vector2i(590, 1280))
	Hero.reset_all()
	Hero.best_stage = 5
	Hero.stage = 5
	Hero.gear["weapon"] = {"slot": "weapon", "name": "x", "rank": 0, "look": 0, "level": 0, "damage": 0.01, "cost": 1.0}
	Hero.recompute()
	var game := (load("res://scenes/game/game.tscn") as PackedScene).instantiate()
	get_tree().root.add_child.call_deferred(game)
	await get_tree().create_timer(4.0).timeout
	var bar := get_tree().get_first_node_in_group("skill_bar") as SkillBar
	var battle := get_tree().get_first_node_in_group("battle") as Battle
	var slot := bar.slot_of("flurry")
	var at := bar.spot_of("flurry").get_center()
	_ok(battle.in_reach() != null, "a boss stands before him")
	Hero.energy = 50.0
	_touch(at, true)
	await get_tree().create_timer(0.12).timeout
	_ok(slot.asking() and absf(Hero.energy - 50.0) < 2.0, "a finger on it asks, and costs nothing yet")
	_touch(at, false)
	await get_tree().create_timer(0.1).timeout
	_ok(Hero.energy < 47.0, "let go, and it is used (%.1f)" % Hero.energy)
	_ok(not slot.asking(), "and nobody is asking any more")
	Hero.cooldowns.clear()
	var before := Hero.energy
	_touch(at, true)
	await get_tree().create_timer(0.7).timeout
	_ok(bar.is_asked(), "kept there, the card stays")
	_touch(at, false)
	await get_tree().create_timer(0.1).timeout
	_ok(Hero.energy >= before, "and letting go then uses nothing")
	_touch(at, true)
	await get_tree().create_timer(0.05).timeout
	_drag(at, at + Vector2(0.0, -220.0))
	await get_tree().create_timer(0.05).timeout
	_touch(at + Vector2(0.0, -220.0), false)
	await get_tree().create_timer(0.1).timeout
	_ok(Hero.energy >= before, "nor does sliding off it")
	var away := Layout.fight(get_viewport().get_visible_rect().size).get_center()
	Hero.energy = 80.0
	for _i in 10:
		_touch(away, true)
		await get_tree().process_frame
		_touch(away, false)
		await get_tree().create_timer(0.08).timeout
	_ok(Hero.energy < 74.0, "ten taps on the fight take energy (80 -> %.1f)" % Hero.energy)
	print("--- %d failed ---" % _failed)
	get_tree().quit(1 if _failed > 0 else 0)


func _ok(good: bool, what: String) -> void:
	_failed += int(not good)
	print("  [%s] %s" % ["ok" if good else "FAIL", what])


func _screen(at: Vector2) -> Vector2:
	return get_viewport().get_final_transform() * at


func _touch(at: Vector2, down: bool) -> void:
	var one := InputEventScreenTouch.new()
	one.position = _screen(at)
	one.pressed = down
	Input.parse_input_event(one)


func _drag(from: Vector2, to: Vector2) -> void:
	var one := InputEventScreenDrag.new()
	one.position = _screen(to)
	one.relative = _screen(to) - _screen(from)
	Input.parse_input_event(one)
