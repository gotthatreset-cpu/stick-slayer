extends Node
## Photographs the running game, so that it can be looked at.
##
##   godot --path . res://scenes/test/shoot.tscn -- OUT.png WIDTH HEIGHT \
##       [stage=1] [world=1] [level=1] [gear=8] [gold=1e6] [seconds=2] [shots=1] [gap=0.1] \
##       [skill=ID] [nodes=all|N] [open=GROUP] [page=NAME] [do=CALLS] [tap=yes] \
##       [dust=N] [scroll=N] [land=N] [rebase=M]
##
## Never --headless: that draws nothing. Point APPDATA at a folder of your own.
## `open` calls open() on the first node of that group: "panels" is the dock, and
## `page` which of its pages.

func _ready() -> void:
	SaveManager.use_scratch_folder()
	SaveManager.autosave_enabled = false
	SaveManager.wipe()
	AudioManager.enabled = false
	var args := OS.get_cmdline_user_args()
	var size := Vector2i(int(args[1]), int(args[2]))
	DisplayServer.window_set_size(size)
	get_window().size = size
	var o := {}
	for arg: String in args.slice(3):
		var parts := arg.split("=", true, 1)
		o[parts[0]] = parts[1] if parts.size() > 1 else "yes"
	if o.has("rebase"):  # shift the world this often, to see that nothing jumps
		GameWorld.rebase_after = float(o["rebase"])
	if o.has("land"):  # every stage in this one land, to look at it
		Content.balance["world_lands"] = [[int(o["land"])]]
	Hero.crowns = int(o.get("world", "1")) - 1
	Hero.enter_world(int(o.get("world", "1")))
	Hero.level = int(o.get("level", "1"))
	Hero.best_stage = int(o.get("stage", "1"))
	Hero.stage = Hero.best_stage
	for _i in int(o.get("gear", "0")):
		Hero.gold = Hero.offer_cost()
		Hero.buy_offer(0)
	for slot_id: String in Hero.gear:
		Hero.gear[slot_id]["level"] = int(o.get("gearlevel", "0"))
	Hero.gold = float(o.get("gold", "0"))
	Hero.stardust = int(o.get("dust", "0"))
	var want: int = 999 if String(o.get("nodes", "0")) == "all" else int(o.get("nodes", "0"))
	Hero.level = maxi(Hero.level, mini(want, 126) + 1)
	for _i in want:
		for data: Dictionary in Content.tree:
			if not data.get("repeats", false) and Hero.buy_node(String(data["id"])):
				break
	Hero.recompute()
	var game := (load("res://scenes/game/game.tscn") as PackedScene).instantiate()
	get_tree().root.add_child.call_deferred(game)
	for _i in 3:
		await get_tree().process_frame
	await get_tree().create_timer(float(o.get("seconds", "2"))).timeout
	var battle := get_tree().get_first_node_in_group("battle") as Battle
	if o.has("skill"):
		Hero.mana = 100.0
		battle.use_skill(String(o["skill"]))
		await get_tree().create_timer(0.15).timeout
	if o.has("open"):
		var shown := get_tree().get_first_node_in_group(String(o["open"]))
		if o.has("page"):
			shown.call("open", String(o["page"]))
		else:
			shown.call("open")
		if o.has("do"):  # e.g. do=page:tree.go_to:blade_2b, or do=close
			await get_tree().create_timer(0.3).timeout
			var parts := String(o["do"]).split(".")
			var on: Object = shown
			for part: String in parts:
				var said := part.split(":")
				var told: Array = []
				for word: String in said.slice(1):
					told.append(int(word) if word.is_valid_int() else word)
				on = on.callv(said[0], told) as Object
		await get_tree().create_timer(0.6).timeout
	if o.has("scroll"):
		for one: Node in get_tree().root.find_children("*", "ScrollContainer", true, false):
			if (one as Control).is_visible_in_tree():
				(one as ScrollContainer).scroll_vertical = int(o["scroll"])
		await get_tree().create_timer(0.2).timeout
	var shots := int(o.get("shots", "1"))
	for i in shots:
		if o.has("tap"):
			battle.click()
		await RenderingServer.frame_post_draw
		var path: String = args[0] if shots == 1 else args[0].replace(".png", "_%d.png" % i)
		get_viewport().get_texture().get_image().save_png(path)
		await get_tree().create_timer(float(o.get("gap", "0.1"))).timeout
	get_tree().quit()
