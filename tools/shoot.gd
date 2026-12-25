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
	Hero.level = maxi(Hero.level, mini(want, Content.tree.size() - 1) + 1)
	for _i in want:
		for data: Dictionary in Content.tree:
			if not data.get("repeats", false) and Hero.buy_node(String(data["id"])):
				break
	Hero.deepest = int(o.get("deepest", "0"))
	Hero.embers = float(o.get("embers", "0"))
	Hero.embers_ever = maxf(Hero.embers, float(o.get("ever", "0")))
	Hero.suns = int(o.get("suns", "0"))
	if o.has("guard"):
		for one: Dictionary in Content.guardians.slice(0, 8):
			Hero.guardians[one["id"]] = mini(int(o["guard"]), int(one.get("most", 999)))
		Hero.elders["flame"] = 3
	if o.has("clan"):  # a file from clan_years.gd, or anything else for a new one
		if FileAccess.file_exists(String(o["clan"])):
			Clan.from_dict(JSON.parse_string(FileAccess.get_file_as_string(String(o["clan"]))))
		else:
			Hero.counters["most_crowns"] = 1.0
			Clan.found("The Hollow Company", 0)
	if o.has("path"):  # reaper, or reaper:12 for so many steps along it
		Hero.choose_path(String(o["path"]).get_slice(":", 0))
		for _i in int(String(o["path"]).get_slice(":", 1)):
			for node: Dictionary in Content.path(Hero.path)["nodes"]:
				if Hero.buy_step(node["id"]):
					break
	if o.has("shards"):
		Hero.shards = int(o["shards"])
		Hero.counters["shards"] = 99.0
		for one: Dictionary in Content.artifacts.slice(0, 5):
			Hero.raise_artifact(one["id"])
			Hero.wear_artifact(one["id"])
	if o.has("plan"):
		Hero.tree_plans[0] = Planner.ready_made(String(o["plan"]))
		Hero.plan_on = true
	if o.has("medals"):
		Hero.medals = {"heads": 4, "giant": 2, "still": 1}
	Hero.recompute()
	var game := (load("res://scenes/game/game.tscn") as PackedScene).instantiate()
	get_tree().root.add_child.call_deferred(game)
	for _i in 3:
		await get_tree().process_frame
	await get_tree().create_timer(float(o.get("seconds", "2"))).timeout
	var battle := get_tree().get_first_node_in_group("battle") as Battle
	for _i in int(o.get("eased", "0")):  # as on a phone that cannot keep up
		Settings.ease_off()
	if o.has("skill"):
		Hero.mana = 100.0
		battle.use_skill(String(o["skill"]))
		await get_tree().create_timer(0.15).timeout
	if o.has("trial"):  # which one, and how many seconds into it
		battle.start_trial(String(o["trial"]).get_slice(":", 0))
		battle.trial.clock = float(String(o["trial"]).get_slice(":", 1))
		await get_tree().create_timer(1.0).timeout
	if o.has("open"):
		var shown := get_tree().get_first_node_in_group(String(o["open"]))
		if o.has("page"):
			shown.call("open", String(o["page"]))
		else:
			shown.call("open")
		if o.has("do"):  # e.g. do=page:tree.go_to:blade_2b, or do=close
			await get_tree().create_timer(0.3).timeout
			for doing: String in String(o["do"]).split("+"):  # one after the other
				var on: Object = shown
				for part: String in doing.split("."):
					var said := part.split(":")
					var told: Array = []
					for word: String in said.slice(1):
						told.append(int(word) if word.is_valid_int() else word)
					on = (on.callv(said[0], told) if on.has_method(said[0]) else on.get(said[0])) as Object
		await get_tree().create_timer(0.6).timeout
	if o.has("scroll"):
		for one: Node in get_tree().root.find_children("*", "ScrollContainer", true, false):
			if (one as Control).is_visible_in_tree():
				(one as ScrollContainer).scroll_vertical = int(o["scroll"])
		await get_tree().create_timer(0.2).timeout
	var shots := int(o.get("shots", "1"))
	if o.has("rush"):  # tap along for so many seconds first
		for _i in int(float(o["rush"]) * 10.0):
			battle.click()
			await get_tree().create_timer(0.1).timeout
	if o.has("ask"):  # a finger stays on this skill
		var bar := get_tree().get_first_node_in_group("skill_bar") as SkillBar
		bar.slot_of(String(o["ask"])).set("_held", 0.2)
		await get_tree().create_timer(0.3).timeout
	if o.has("energy"):
		Hero.energy = float(o["energy"])
		Hero.mana = float(o["energy"])
	if o.has("rebirth"):  # ascend=1 or transcend=2, then so many seconds
		if int(o["rebirth"]) == 2:
			Hero.transcend()
		else:
			Hero.ascend()
		await get_tree().create_timer(3.2).timeout
	for i in shots:
		if o.has("tap"):
			battle.click()
		await RenderingServer.frame_post_draw
		var path: String = args[0] if shots == 1 else args[0].replace(".png", "_%d.png" % i)
		get_viewport().get_texture().get_image().save_png(path)
		await get_tree().create_timer(float(o.get("gap", "0.1"))).timeout
	get_tree().quit()
