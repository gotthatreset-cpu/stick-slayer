extends Node
## Plays the real game on the real screen with touches, as a player does, and
## writes down what happens and when; a picture of every new thing goes to a folder.
##
##   godot --path . --resolution 390x844 res://scenes/test/play_through.tscn -- FOLDER part=start|worlds [minutes=30] [speed=6] [size=390x844]
##
## start   a new game from the title: follows the hints, buys, learns, fights
## worlds  the big steps, each through its own buttons: the end of a world, the
##         next one, ascending, a guardian, transcending, an elder, leaving and
##         coming back hours later. With stubborn=yes he never stops to get stronger. He is made strong enough for each.
##
## It says FAIL for whatever a player would be stuck at. playthrough.gd is the one
## that plays for months, without a screen.

var _folder: String = ""
var _o: Dictionary = {}
var _clock: float = 0.0
var _shots: int = 0
var _failed: int = 0
var _tip: String = ""
var _tip_from: float = 0.0
var _seen: Dictionary = {}
var _escapes: int = 0


var _pressed_at := Vector2.ZERO
## Another window took the focus, and with it the tap that was being made.
var _robbed: bool = false


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	SaveManager.use_scratch_folder()
	SaveManager.wipe()
	AudioManager.enabled = false
	Platform.force_touch = true
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_physics_steps_per_frame = 64
	var args := OS.get_cmdline_user_args()
	_folder = args[0]
	for arg: String in args.slice(1):
		var parts := arg.split("=", true, 1)
		_o[parts[0]] = parts[1] if parts.size() > 1 else "yes"
	Engine.time_scale = float(_o.get("speed", "6"))
	EventBus.boss_started.connect(func(m: Monster) -> void: _say("boss %s, stage %d" % [m.display_name(), m.stage]))
	EventBus.boss_beaten.connect(func(s: int, first: bool) -> void: if first: _say("stage %d beaten, level %d, dps %s" % [s, Hero.level, Num.format(Hero.damage_per_second())]))
	EventBus.boss_escaped.connect(func(s: int) -> void: _escapes += 1; _seen["lost"] = Hero.damage_per_second(); _say("boss of stage %d got away" % s))
	EventBus.skill_unlocked.connect(func(id: String) -> void: _say("learnt the skill %s" % id))
	EventBus.gear_bought.connect(func(_s: String, i: Dictionary) -> void: _say("bought %s" % i["name"]))
	EventBus.deed_done.connect(func(_i: String, called: String, _w: String) -> void: _say("deed: %s" % called))
	EventBus.level_up.connect(func(l: int) -> void: if l <= 10 or l % 10 == 0: _say("level %d" % l))
	_move.call_deferred()


## Out of the scene that is about to be changed.
func _move() -> void:
	get_parent().remove_child(self)
	get_tree_root().add_child(self)
	get_tree_root().get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")
	if _o.has("size"):  # e.g. size=390x844; the window's own settings come first
		var across := String(_o["size"]).split("x")
		get_window().size = Vector2i(int(across[0]), int(across[1]))
	await _wait(1.5)
	if _o.get("part", "start") == "start":
		await _start()
	else:
		await _worlds()
	print("--- %d failed ---" % _failed)
	get_tree().quit(1 if _failed > 0 else 0)


func get_tree_root() -> Window:
	return (Engine.get_main_loop() as SceneTree).root


## The PC's own pointer, which Windows also tells of when a window near it closes,
## would pull his finger off a button.
func _input(event: InputEvent) -> void:
	if event is InputEventMouse and event.device != InputEvent.DEVICE_ID_EMULATION:
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	_robbed = _robbed or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT


func _process(delta: float) -> void:
	_clock += delta


func _say(what: String) -> void:
	print("%6s  %s" % [Num.format_duration(_clock), what])


func _ok(good: bool, what: String) -> void:
	_failed += int(not good)
	print("%6s  [%s] %s" % [Num.format_duration(_clock), "ok" if good else "FAIL", what])


## Something nothing after it makes sense without.
func _must(good: bool, what: String) -> void:
	_ok(good, what)
	if not good:
		await _shot("stuck")
		print("--- stopped there ---")
		get_tree().quit(1)
		await get_tree().create_timer(1e6, true, false, true).timeout


## Seconds of the game, not of the clock on the wall.
func _wait(seconds: float) -> void:
	var until := _clock + seconds
	while _clock < until:
		await get_tree().process_frame


func _shot(called: String) -> void:
	var speed := Engine.time_scale
	Engine.time_scale = 1.0
	for _i in 2:
		await RenderingServer.frame_post_draw
	_shots += 1
	get_viewport().get_texture().get_image().save_png("%s/%s_%02d_%s.png" % [_folder, _o.get("part", "start") + ("" if get_window().size.x > get_window().size.y else "_up"), _shots, called])
	Engine.time_scale = speed


# ------------------------------------------------------------------- fingers

func _touch(at: Vector2) -> void:
	for down: bool in [true, false]:
		var one := InputEventScreenTouch.new()
		one.position = get_viewport().get_final_transform() * at
		one.pressed = down
		Input.parse_input_event(one)
		await get_tree().process_frame


## Press it where a finger would, if it is there to be pressed at all.
func _press(what: Control, called: String) -> bool:
	if what == null or not what.is_visible_in_tree():
		await _must(false, "%s is not on the screen" % called)
		return false
	var up := what.get_parent()
	while up != null:
		if up is ScrollContainer:
			(up as ScrollContainer).ensure_control_visible(what)
			await get_tree().process_frame
			await get_tree().process_frame
		up = up.get_parent()
	var at := what.get_global_transform_with_canvas() * (what.size * 0.5)
	if not get_viewport().get_visible_rect().has_point(at):
		_ok(false, "%s is off the screen at %s" % [called, at])
		return false
	_pressed_at = at
	_robbed = false
	var took: Array = [what is not BaseButton]
	var note := func() -> void: took[0] = true
	if what is BaseButton:
		(what as BaseButton).pressed.connect(note)
	await _touch(at)
	await get_tree().process_frame
	if not took[0] and is_instance_valid(what) and what.is_visible_in_tree():
		_say("the tap on %s did nothing%s" % [called, ": another window took it, so once more" if _robbed else ""])
		if _robbed:
			await _touch(at)
			await get_tree().process_frame
	if is_instance_valid(what) and what is BaseButton and (what as BaseButton).pressed.is_connected(note):
		(what as BaseButton).pressed.disconnect(note)
	return true


## On a phone or tablet there is a curtain before the game, for as long as it takes.
func _begun() -> void:
	for _i in 1200:
		await get_tree().process_frame
		if _battle() != null and get_tree().get_first_node_in_group("curtain") == null:
			return
	var scene := get_tree().current_scene
	var play := _button("Play")
	await _must(false, "the game is there within 1200 frames: scene %s, curtain %s, Play at %s of %s, pressed %s" % [scene.name if scene else &"none",
		get_tree().get_first_node_in_group("curtain") != null, play.get_global_rect() if play else Rect2(), get_viewport().get_visible_rect().size, _pressed_at])


func _back() -> void:
	get_tree().root.propagate_notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	for _i in 20:
		await get_tree().process_frame


## A button with these words on it, anywhere on the screen.
func _button(words: String) -> Button:
	for one: Node in get_tree().root.find_children("*", "Button", true, false):
		var button := one as Button
		if button.is_visible_in_tree() and not button.disabled and button.text.begins_with(words):
			return button
	return null


## The one with these words on the card that asks.
func _on_the_card(words: String) -> Button:
	for one: Button in [_panels()._ask._yes, _panels()._ask._no]:
		if one.is_visible_in_tree() and one.text == words:
			return one
	return null


func _panels() -> PanelHost:
	return get_tree().get_first_node_in_group("panels") as PanelHost


func _tab(which: String) -> void:
	if _panels().showing != which or not Layout.dock_out:
		await _press(_panels()._tabs[which], "the tab %s" % which)
	await _wait(0.4)


func _battle() -> Battle:
	return get_tree().get_first_node_in_group("battle") as Battle


func _fight_spot() -> Vector2:
	return Layout.fight(get_viewport().get_visible_rect().size).get_center() + Vector2(30.0, 60.0)


# ------------------------------------------------------------------- the clan

## All of it by finger. The clan's clock is put forward for what takes hours.
func _clan() -> void:
	var there := Time.get_unix_time_from_system()
	await _tab("clan")
	await _shot("clan_founding")
	await _press(_button("Another name"), "Another name")
	await _press(_button("Raise the banner"), "Raise the banner")
	await _wait(0.5)
	_ok(Clan.founded and Clan.members.size() == 2, "%s is founded" % Clan.title)
	await _shot("clan_new")
	var page := _panels().page("clan") as ClanPage
	# --- a third
	await _press(page._tabs[1], "the clan's Dead")
	await _wait(0.4)
	await _press(page._rows[1][0]._act, "Dig")
	await _wait(0.4)
	_ok(Clan.members.size() == 3, "one is dug up")
	Clan.marks += 200.0
	await _press(page._rows[1][1]._act, "Train them all")
	_ok(int(Clan.members[0]["level"]) > 0, "they are trained")
	await _wait(0.4)
	await _shot("clan_dead")
	# --- out and home again
	await _press(page._tabs[2], "the clan's Hunts")
	await _wait(0.4)
	await _press(page._rows[2][1]._act, "Send")
	_ok(Clan.hunts.size() == 1, "a party is out")
	await _wait(0.4)
	await _shot("clan_hunt")
	Clan.clock = there + 1000.0
	await _wait(1.2)
	await _press(page._rows[2][1]._act, "Let them in")
	_ok(Clan.hunts.is_empty() and Clan.bones > 0.0, "and home again with %d Bones" % Clan.bones)
	# --- the rest of it needs a name
	Clan.level = 8
	Clan.bones += 500.0
	await _press(page._tabs[3], "the clan's Hall")
	await _wait(0.6)
	await _press(page._rows[3][0]._act, "Build")
	_ok(Clan.room_level("forge") == 1, "the Forge stands")
	await _wait(0.4)
	await _shot("clan_hall")
	await _press(page._tabs[4], "the clan's God")
	await _wait(0.6)
	Clan.god_hp = Clan.strength_of_all("reaver") * 3.0
	await _press(page._pit._wake, "Wake it")
	await _wait(0.4)
	_ok(Clan.fight > 0.0, "the god is awake")
	for i in 40:
		if Clan.god > 1:
			break
		await _press(page._pit._hit, "the god")
		if i == 4:
			await _shot("clan_god")
	_ok(Clan.god == 2 and Clan.fight <= 0.0, "and dead again")
	await _wait(0.6)
	await _press(page._tabs[5], "the clan's War")
	await _wait(0.6)
	await _press(page._rows[5][0]._act, "To war")
	await _wait(0.6)
	_ok(not Clan.war.is_empty(), "war with %s" % Clan.war.get("title", "?"))
	await _shot("clan_war")
	var uid := int(Clan.members[0]["uid"])
	var was := int(Clan.posts[uid])
	await _press(page._rows[5][4]._act, "another post")
	_ok(int(Clan.posts[uid]) == (was + 1) % 3, "%s is posted elsewhere" % Clan.members[0]["name"])
	Clan.clock = there + 1000.0 + 9.0 * 3600.0
	await _wait(1.5)
	_ok(Clan.war.is_empty(), "the war is over: %s" % Clan.news[0])
	await _press(page._tabs[0], "the clan")
	await _wait(0.5)
	await _shot("clan_after")
	Clan.clock = -1.0
	var kept := JSON.stringify(Clan.to_dict())
	SaveManager.save_game()
	Clan.reset_all()
	SaveManager.load_game()
	_ok(JSON.parse_string(JSON.stringify(Clan.to_dict())) == JSON.parse_string(kept), "the clan is in the save")


# ---------------------------------------------------------- the first half hour

func _start() -> void:
	await _shot("title")
	_ok(_button("Play") != null, "the title offers Play")
	await _press(_button("Play"), "Play")
	await _begun()
	await _wait(2.0)
	await _must(_battle() != null, "and it begins")
	var until := float(_o.get("minutes", "30")) * 60.0
	var manage := 0.0
	var stuck_at := 0
	var stuck_from := 0.0
	while _clock < until and Hero.crowns < 1:
		await _touch(_fight_spot())
		_watch_tips()
		await _wait(0.28)
		if Hero.best_stage != stuck_at:
			stuck_at = Hero.best_stage
			stuck_from = _clock
		elif _clock - stuck_from > 600.0:
			_ok(false, "ten minutes on stage %d" % stuck_at)
			stuck_from = _clock
		if _clock > manage:
			manage = _clock + 5.0
			await _manage()
	var took := _clock
	_say("stage %d, level %d, %d nodes, %d pieces, %d bosses got away" % [
		Hero.best_stage, Hero.level, Hero.nodes.size(), Hero.gear_count, _escapes])
	_ok(Hero.best_stage > 25 or took < 1500.0, "he has got somewhere")
	for id: String in ["tap", "gear", "skill", "level", "boss", "point"]:
		_ok(FirstSteps.seen(id) or {"gear": Hero.gear_count > 0, "level": Hero.counter_of("gear_levels") > 0.0}.get(id, false),
			"knows about: %s" % id)
	await _shot("end")


func _watch_tips() -> void:
	var hud := get_tree().get_first_node_in_group("hud") as Hud
	var now := hud.steps.showing()
	if now == _tip:
		return
	if not _tip.is_empty():
		_say("hint '%s' gone after %.0f s" % [_tip, _clock - _tip_from])
	_tip = now
	_tip_from = _clock
	if not now.is_empty():
		_say("HINT %s: %s" % [now, hud.steps._words(now)])
		_shot("hint_" + now)


## What somebody does who reads the hints and is in no hurry.
func _manage() -> void:
	var hud := get_tree().get_first_node_in_group("hud") as Hud
	# He is new, and waits to be told about this and about skills. Not for ever.
	var told := FirstSteps.seen("point") or _clock > 180.0
	if Hero.skill_points() > 0 and told:
		await _tab("tree")
		var tree := _panels().page("tree") as TreePage
		for _i in mini(Hero.skill_points(), 4):
			await _press(tree._tools[0], "Next big one")
			await _wait(0.5)
			var first := ""
			for id: String in tree._canvas.way:
				if Hero.can_buy_node(id):
					first = id
			if first.is_empty():
				_ok(false, "a point and nothing to learn")
				break
			tree.go_to(first)
			await _wait(0.6)
			var before := Hero.nodes.size()
			await _press(tree._learn, "Learn")
			_ok(Hero.nodes.size() == before + 1, "learnt %s" % Content.tree_node(first)["name"])
		if not _seen.has("tree"):
			_seen["tree"] = true
			await _shot("tree")
	await _tab("gear")
	var gear := _panels().page("gear") as GearPage
	if Hero.gold >= Hero.offer_cost():
		var had := Hero.gear_count
		await _press(gear._offers[maxi(GearSums.best_offer(), 0)], "an offer")
		_ok(Hero.gear_count == had + 1, "the piece is his")
	for _i in 4:
		if GearSums.best_level().is_empty():
			break
		await _press(gear._best, "Best buy")
	if not FirstSteps.seen("skill") and _clock < 180.0:
		return
	for id: String in Hero.known_skills():
		if Content.skill(id)["kind"] != "passive" and _battle().why_not(id).is_empty() and _battle().in_reach() != null:
			await _touch(hud.skills.spot_of(id).get_center())
			break
	if hud._again.visible and (_o.has("stubborn") or Hero.damage_per_second() > float(_seen.get("lost", 0.0)) * 1.25):
		await _press(hud._again, "Try the boss again")


# --------------------------------------------------------------- the big steps

func _strong() -> void:
	Hero.gear["weapon"] = {"slot": "weapon", "name": "Test", "rank": 60, "look": 7, "level": 0, "damage": 1e200, "cost": 1.0}
	Hero.gear_count = maxi(Hero.gear_count, 1)
	Hero.recompute()


func _to_the_last_boss() -> void:
	Hero.best_stage = 100
	Hero.stage = 100
	_battle().set_auto_advance(true)
	_battle().start_stage(100)
	_strong()
	var world := Hero.world
	var until := _clock + 60.0
	while Hero.crowns < world and _clock < until:
		await _touch(_fight_spot())
		await _wait(0.3)
	await _must(Hero.crowns >= world, "world %d is finished" % world)


func _answer(words: String) -> void:
	await _wait(0.4)
	await _press(_on_the_card(words), "the answer '%s'" % words)
	await _wait(0.8)


func _worlds() -> void:
	await _press(_button("Play"), "Play")
	await _begun()
	await _wait(1.5)
	Hero.level = 46
	Hero.stardust = 40
	Hero.recompute()
	var worlds := func() -> WorldsPage: return _panels().page("worlds") as WorldsPage
	# --- the end of the first world, and the next
	await _to_the_last_boss()
	await _wait(2.8)
	await _shot("world_done")
	await _wait(5.0)
	await _tab("worlds")
	await _shot("worlds_page")
	_ok(_button("Go there") != null, "world 2 is open")
	await _tab("gear")
	var up := (get_tree().get_first_node_in_group("hud") as Hud)._again
	_ok(up.is_visible_in_tree() and up.text == "On to world 2", "and the way there is on the screen (%s)" % up.text)
	await _shot("way_on")
	await _press(up, "On to world 2")
	await _wait(0.5)
	await _shot("off_to_2")
	await _answer("Off we go")
	_ok(Hero.world == 2 and Hero.stage == 1 and Hero.gear.is_empty(), "he is in world 2, with nothing")
	await _wait(2.0)
	await _shot("world_2")
	await _clan()
	# --- he gets through two more
	for world in [2, 3]:
		await _to_the_last_boss()
		await _wait(8.0)
		await _tab("worlds")
		await _press(_button("Go there"), "Go there")
		await _answer("Off we go")
		_ok(Hero.world == world + 1, "on to world %d" % (world + 1))
	# --- ascending
	await _tab("worlds")
	await _press(worlds.call()._tabs[1], "Ascension")
	await _wait(0.5)
	await _shot("ascension")
	await _press(_button("Ascend"), "Ascend")
	await _wait(0.5)
	await _shot("ascend_ask")
	await _answer("Ascend")
	_ok(Hero.world == 1 and Hero.crowns == 0 and Hero.embers > 0.0 and Hero.level >= 46, "ascended with %s Embers" % Num.format(Hero.embers))
	await _wait(2.2)
	await _shot("ascended")
	await _wait(5.0)
	var page := worlds.call()._views[1] as RebirthPage
	if worlds.call().view != 1:
		await _tab("worlds")
		await _press(worlds.call()._tabs[1], "Ascension")
		await _wait(0.4)
	var before := Hero.embers
	await _press(page._cards[0]._buy, "the bear")
	_ok(Hero.spirit_level("bear") == 1 and Hero.embers < before, "the bear is with him")
	await _shot("guardian")
	# --- four worlds in one go, and transcending
	for world in [1, 2, 3, 4]:
		await _to_the_last_boss()
		await _wait(8.0)
		if world < 4:
			await _tab("worlds")
			if worlds.call().view != 0:
				await _press(worlds.call()._tabs[0], "Worlds")
				await _wait(0.4)
			await _press(_button("Go there"), "Go there")
			await _answer("Off we go")
	Hero.embers_ever = maxf(Hero.embers_ever, 4000.0)
	await _tab("worlds")
	await _press(worlds.call()._tabs[2], "Transcension")
	await _wait(0.5)
	await _shot("transcension")
	await _press(_button("Transcend"), "Transcend")
	await _wait(0.5)
	await _shot("transcend_ask")
	await _answer("Transcend")
	_ok(Hero.suns > 0 and Hero.guardians.is_empty() and Hero.world == 1, "transcended with %d Suns" % Hero.suns)
	await _wait(7.0)
	if worlds.call().view != 2:
		await _tab("worlds")
		await _press(worlds.call()._tabs[2], "Transcension")
		await _wait(0.4)
	page = worlds.call()._views[2] as RebirthPage
	var suns := Hero.suns
	await _press(page._cards[0]._buy, "the first pyre")
	_ok(Hero.spirit_level("flame") == 1 and Hero.suns < suns, "an elder is with him")
	await _shot("elder")
	# --- the other pages
	for which: String in ["tree", "skills", "clan", "bazaar", "looks", "deeds", "stats", "gear"]:
		await _tab(which)
		await _wait(0.4)
		_ok(_panels().is_open(which), "%s opens" % which)
		await _shot("page_" + which)
	Hero.gear.clear()
	Hero.gear_count = 0
	Hero.restock(true)
	await _wait(60.0)
	# --- Android's Back: out of a card, into the pause menu, and out of that
	await _tab("clan")
	var page_ := _panels().page("clan") as ClanPage
	await _press(page_._tabs[1], "the clan's Dead")
	await _wait(0.4)
	await _press(page_._rows[1][2]._aside, "Rest")
	await _wait(0.4)
	_ok(_panels()._ask.visible, "he is asked before one is laid to rest")
	var people := Clan.members.size()
	await _back()
	_ok(not _panels()._ask.visible and Clan.members.size() == people, "Back is no")
	await _back()
	_ok(get_tree().paused, "Back pauses")
	await _back()
	_ok(not get_tree().paused, "and Back goes on")
	# --- leaving, and coming back in the morning
	var hud := get_tree().get_first_node_in_group("hud") as Hud
	await _press(hud._pause, "the pause button")
	await _wait(0.4)
	await _shot("pause")
	await _press(_button("Main menu"), "Main menu")
	await _wait(1.5)
	await _shot("title_again")
	_ok(_button("Continue") != null, "the title offers to go on")
	var kept := [Hero.level, Hero.suns, Hero.spirit_level("flame"), Hero.nodes.size()]
	var gold := Hero.gold
	SaveManager.save_game()
	SaveManager.last_save_unix -= 6 * 3600
	SaveManager._award_offline_progress()
	await _press(_button("Continue"), "Continue")
	await _begun()
	await _wait(1.5)
	await _shot("welcome_back")
	_ok(_button("Onward") != null and Hero.gold > gold, "he is told what he earned (%s gold)" % Num.format(Hero.gold - gold))
	await _press(_button("Onward"), "Onward")
	await _wait(1.0)
	_ok(_button("Onward") == null, "and goes on")
	SaveManager.save_game()
	Hero.reset_all()
	SaveManager.load_game()
	_ok([Hero.level, Hero.suns, Hero.spirit_level("flame"), Hero.nodes.size()] == kept, "everything he had is in the save %s" % [kept])
	await _wait(1.0)
	await _shot("back")
