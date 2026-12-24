extends Node
## Ten thousand hours of a clan, without a screen, in a few seconds: how far it
## is when. He looks in every so often, plays for a share of the time, and does
## what is to be done.
##
##   godot --headless --path . res://scenes/test/clan_years.tscn -- [hours=10000] [step=900] [plays=1.0] [seed=1] [keep=FOLDER]
##
## plays    how much of the time he is on the road himself: contracts need it
## keep     write the clan down there at every line of the table

const MARKS_AT: Array[float] = [1, 2, 3, 5, 10, 20, 30, 50, 100, 200, 300, 500, 1000, 2000, 3000, 5000, 7500, 10000]


func _ready() -> void:
	SaveManager.use_scratch_folder()
	SaveManager.autosave_enabled = false
	var o := {}
	for arg: String in OS.get_cmdline_user_args():
		var parts := arg.split("=", true, 1)
		o[parts[0]] = parts[1] if parts.size() > 1 else "yes"
	# Any number of clan.json, and room= and hall= for what all the rooms cost.
	for key: String in o:
		if Clan.data.has(key):
			Clan.data[key] = float(o[key])
	for one: Dictionary in Clan.data["rooms"]:
		if int(one["most"]) > 20:
			one["climb"] = float(o.get("room", one["climb"]))
			one["base"] = float(one["base"]) * float(o.get("hall", "1"))
	var step := float(o.get("step", "900"))
	var plays := float(o.get("plays", "1.0"))
	Hero.reset_all()
	Hero.counters["most_crowns"] = 1.0
	Clan.reseed(int(o.get("seed", "1")))
	Clan.clock = 0.0
	Clan.found("The Test Kin", 0)
	Clan.set_process(false)
	var at := 0
	print("  hours  clan  people  training  rooms  god  league  Marks    Bones    damage  gold    Embers  wars")
	while Clan.clock < float(o.get("hours", "10000")) * 3600.0:
		Clan.clock += step
		# What an hour on the road comes to.
		var hours := step / 3600.0 * plays
		for what: Array in [["kills", 4000], ["bosses", 100], ["skills", 600], ["clicks", 9000], ["elites", 240],
				["treasures", 120], ["gear_levels", 3000], ["crits", 6000]]:
			Hero.bump(String(what[0]), float(what[1]) * hours)
		_visit()
		while at < MARKS_AT.size() and Clan.clock >= MARKS_AT[at] * 3600.0:
			_line()
			if o.has("keep"):
				FileAccess.open("%s/clan_%d.json" % [o["keep"], int(MARKS_AT[at])], FileAccess.WRITE).store_string(
					JSON.stringify(Clan.to_dict()))
			at += 1
	get_tree().quit(0)


func _visit() -> void:
	Clan.look()
	for one: Dictionary in Clan.hunts.duplicate():
		Clan.welcome(String(one["id"]))
	for i in 3:
		Clan.finish_contract(i)
	while Clan.tries > 0 and Clan.wake_god():
		while Clan.fight > 0.0:
			for _i in 4:
				Clan.strike_god()
			Clan._fight_on(1.0)
	if Clan.open("war") and Clan.war.is_empty():
		Clan.declare_war()
		Clan.post_all()
	# The weakest goes when somebody better might come.
	if Clan.members.size() >= Clan.places() and Clan.marks > Clan.dig_cost() * 6.0:
		var worst: Dictionary = {}
		for one: Dictionary in Clan.members:
			if int(one["rank"]) < 2 and not Clan.is_away(int(one["uid"])) \
					and (worst.is_empty() or int(one["rank"]) < int(worst["rank"])):
				worst = one
		if not worst.is_empty():
			Clan.lay_to_rest(int(worst["uid"]))
	while Clan.can_dig():
		Clan.dig()
	var going := true
	while going:
		going = false
		var cheap := {}
		for one: Dictionary in Clan.members:
			if int(one["level"]) < Clan.most_training() and (cheap.is_empty() or Clan.train_cost(one) < Clan.train_cost(cheap)):
				cheap = one
		if not cheap.is_empty():
			going = Clan.train(int(cheap["uid"]))
	going = Clan.open("hall")
	while going:
		going = false
		var next := ""
		for one: Dictionary in Clan.data["rooms"]:
			var id := String(one["id"])
			if Clan.why_not_build(id) == "" and (next.is_empty() or Clan.room_cost(id) < Clan.room_cost(next)):
				next = id
		if not next.is_empty():
			going = Clan.build(next)
	for id: String in ["smoke", "toll", "bells", "maps", "grave"]:
		Clan.send(id)


func _line() -> void:
	var trained := 0
	for one: Dictionary in Clan.members:
		trained += int(one["level"])
	var built := 0
	for id: String in Clan.rooms:
		built += Clan.room_level(id)
	print("%7d  %4d  %6d  %8d  %5d  %3d  %6d  %-7s  %-7s  %6s  %6s  %6s  %4d" % [
		roundi(Clan.clock / 3600.0), Clan.level, Clan.members.size(), trained, built, Clan.god, Clan.league,
		Num.format(Clan.marks), Num.format(Clan.bones), Num.format(Hero.stat("damage")), Num.format(Hero.stat("gold")),
		Num.format(Hero.stat("embers")), int(Hero.counter_of("clan_wars"))])
