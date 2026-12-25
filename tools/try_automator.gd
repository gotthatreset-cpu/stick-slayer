extends Node
## The Automator by finger, in the running game, with a picture of each step.
##
##   godot --path . res://scenes/test/try_automator.tscn -- FOLDER size=390x844 [--touch-preview]

var _failed: int = 0
var _folder: String = ""
var _shots: int = 0


func _ready() -> void:
	SaveManager.use_scratch_folder()
	SaveManager.autosave_enabled = false
	SaveManager.wipe()
	AudioManager.enabled = false
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("size="):
			var across := arg.trim_prefix("size=").split("x")
			DisplayServer.window_set_size(Vector2i(int(across[0]), int(across[1])))
			get_window().size = Vector2i(int(across[0]), int(across[1]))
	_folder = OS.get_cmdline_user_args()[0]
	_go.call_deferred()


## The PC's own pointer would pull a finger off a button.
func _input(event: InputEvent) -> void:
	if event is InputEventMouse and event.device != InputEvent.DEVICE_ID_EMULATION:
		get_viewport().set_input_as_handled()


func _ok(good: bool, what: String) -> void:
	_failed += int(not good)
	print("  [%s] %s" % ["ok" if good else "FAIL", what])


func _rest(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _shot(what: String) -> void:
	_shots += 1
	await _rest(0.5)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%02d_%s.png" % [_folder, _shots, what])


func _finger(at: Vector2, down: bool) -> void:
	var one := InputEventScreenTouch.new()
	one.position = get_viewport().get_final_transform() * at
	one.pressed = down
	Input.parse_input_event(one)
	await get_tree().process_frame
	await get_tree().process_frame


func _touch(what: Control, called: String, held: float = 0.0) -> void:
	if what == null or not what.is_visible_in_tree():
		_ok(false, "%s is on the screen" % called)
		return
	var up := what.get_parent()
	while up != null:
		if up is ScrollContainer:
			(up as ScrollContainer).ensure_control_visible(what)
			await get_tree().process_frame
			await get_tree().process_frame
		up = up.get_parent()
	var at := what.get_global_transform_with_canvas() * (what.size * 0.5)
	if not get_viewport().get_visible_rect().has_point(at):
		_ok(false, "%s is in reach" % called)
	await _finger(at, true)
	if held > 0.0:
		await _rest(held)
	await _finger(at, false)
	await _rest(0.35)


func _choice(id: String, part: String) -> DockButton:
	var picker := _page()._picker
	var words := String(Content.line_part(part, id)["words"])
	for one: Node in picker._grid.get_children():
		if (one as Control).tooltip_text == words:
			return one
	return null


func _panels() -> PanelHost:
	return get_tree().get_first_node_in_group("panels") as PanelHost


func _page() -> AutomatorPage:
	return (_panels().page("skills") as SkillsPage).automator


func _go() -> void:
	Hero.level = 30
	Hero.best_stage = 12
	Hero.stage = 12
	for _i in 5:
		Hero.gold = Hero.offer_cost()
		Hero.buy_offer(0)
	for id: String in ["vigor_1a", "vigor_2a", "vigor_3a"]:
		Hero.buy_node(id)
	Hero.gold = 0.0
	_ok(Hero.has_autopilot(), "the Automator is learnt")
	get_tree().root.add_child((load("res://scenes/game/game.tscn") as PackedScene).instantiate())
	await _rest(2.5)
	var hud := get_tree().get_first_node_in_group("hud") as Hud
	for tip: Dictionary in FirstSteps.TIPS:
		if tip["id"] != "autopilot":
			Hero.counters["tip_" + String(tip["id"])] = 1.0
	hud.steps.dismiss(false)
	for _i in 80:  # The banners of a new hero come first.
		if hud.steps.showing().is_empty():
			await _rest(0.25)
	_ok(hud.steps.showing() == "autopilot", "he is told of it")
	await _shot("hint")
	await _touch(hud.skills.slot_of("flurry"), "Flurry", 1.4)
	_ok(_panels().is_open("skills") and _page().is_visible_in_tree(), "a skill held down opens it")
	await _shot("page")
	await _touch(_page()._tree, "Its tree")
	var tree := _panels().page("tree") as TreePage
	_ok(tree.is_visible_in_tree() and tree.book.auto, "its tree opens")
	await _rest(0.4)
	await _shot("tree")
	for id: String in ["au_hands_0", "au_road_0", "au_blood_0", "au_blood_1"]:
		tree.go_to(id)
		await _rest(0.6)
		await _touch(tree._learn, "Learn")
		_ok(Automator.has(id), "%s is learnt" % Content.tree_node(id)["name"])
	await _shot("learnt")
	await _touch(tree._turn, "Skill tree")
	_ok(not tree.book.auto and tree._canvas.chosen.is_empty(), "back to the great tree")
	await _shot("great_tree")
	await _touch(tree._turn, "Automator")
	await _touch(_panels()._tabs["skills"], "Skills")
	_ok(_page().is_visible_in_tree(), "he finds the page as he left it")
	for pair: Array in [["always", "buy_new"], ["energy_30", "flurry"], ["every_10", "flurry"]]:
		await _touch(_page()._add, "Add a line")
		if pair[1] == "buy_new":
			await _shot("when")
		await _touch(_choice(pair[0], "omen"), pair[0])
		if pair[1] == "buy_new":
			await _shot("what")
		await _touch(_choice(pair[1], "order"), pair[1])
	_ok(Automator.lines().size() == 4 and Automator.lines()[0]["order"] == "buy_new" and Automator.lines()[3]["order"] == "tap", "three lines more: %s" % [Automator.lines()])
	await _shot("lines")
	await _touch(_page()._cards[2]._up, "Up")
	_ok(Automator.lines()[1]["omen"] == "every_10", "one goes up")
	await _touch(_page()._cards[2]._down, "Down")
	_ok(Automator.lines()[2]["order"] == "tap", "one goes down")
	await _touch(_page()._cards[3]._omen, "its omen")
	await _touch(_choice("energy_50", "omen"), "energy_50")
	_ok(Automator.lines()[3]["omen"] == "energy_50", "another omen")
	await _touch(_page()._cards[2]._order, "its order")
	await _touch(_page()._picker._drop, "Remove")
	_ok(Automator.lines().size() == 3, "a line goes")
	await _touch(_page()._switch, "the switch")
	_ok(not Automator.on, "off")
	await _shot("off")
	await _touch(_page()._switch, "the switch")
	_ok(Automator.on, "and on")
	_ok(_page()._plans[0].is_visible_in_tree() and not _page()._plans[1].is_visible_in_tree(), "a plan he has not got is not shown")
	Automator.nodes["au_road_4"] = 1
	Automator._count()
	_page().refresh()
	_ok(Automator.most_plans() > 1 and _page()._plans[1].is_visible_in_tree(), "with its star it is")
	await _shot("second_plan")
	await _touch(_panels()._tabs["skills"], "Skills")
	var used := Hero.counter_of("skills")
	await _rest(12.0)
	_ok(Hero.counter_of("skills") > used, "and he does it: %d skills" % Hero.counter_of("skills"))
	await _shot("at_work")
	print("--- %d failed ---" % _failed)
	get_tree().quit(1 if _failed > 0 else 0)
