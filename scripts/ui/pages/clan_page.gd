class_name ClanPage
extends DockPage
## The clan, in six parts under tabs of their own: who they are and what is
## asked of them, the dead themselves, their hunts, the hall, the god beneath it
## and the war. The rules are in the autoload Clan; this only shows and asks.

const VIEWS: Array[String] = ["Clan", "Dead", "Hunts", "Hall", "God", "War"]
const ICONS: Array[String] = ["tab_clan", "t_digger", "t_tracker", "anvil", "god", "war"]
## What of Clan.open() each needs.
const NEEDS: Array[String] = ["", "hunts", "hunts", "hall", "god", "war"]
const TABS_TALL := 48.0
const PURSE_TALL := 42.0

var view: int = 0

var _tabs: Array[DockButton] = []
var _purse: Control
var _columns: Array[VBoxContainer] = []
var _rows: Array[Array] = []  # view -> [ClanRow]
var _founding: Founding
var _log: Control
var _pit: Pit
var _second: float = 0.0
## How many of the tabs are open by now.
var _shown: int = -1


func build() -> void:
	for i in VIEWS.size():
		var tab := DockButton.new()
		tab.mouse_filter = Control.MOUSE_FILTER_STOP
		tab.draw.connect(_draw_tab.bind(tab, i))
		tab.pushed.connect(_on_tab.bind(i).unbind(1))
		add_child(tab)
		_tabs.append(tab)
	_purse = Control.new()
	_purse.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_purse.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_purse.draw.connect(_draw_purse)
	add_child(_purse)
	for i in VIEWS.size():
		_columns.append(list(TABS_TALL + PURSE_TALL + 6.0))
		_rows.append([])
	_founding = Founding.new()
	_founding.page = self
	add_child(_founding)
	_founding.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pit = Pit.new()
	_columns[4].add_child(_pit)
	_log = Control.new()
	_log.mouse_filter = Control.MOUSE_FILTER_PASS
	_log.draw.connect(_draw_log)
	resized.connect(_lay)
	_lay()
	look_at_view(0)
	Clan.changed.connect(_on_changed)


func _exit_tree() -> void:
	if Clan.changed.is_connected(_on_changed):
		Clan.changed.disconnect(_on_changed)


func _on_changed() -> void:
	dirty = true


func shown() -> void:
	Clan.look()


## Clocks run on this page whether or not anything else has changed.
func _process(delta: float) -> void:
	if not is_visible_in_tree() or not Clan.founded:
		return
	_second += delta
	if _second >= 0.5:
		_second = 0.0
		refresh()


func _lay() -> void:
	var shown: Array[int] = []
	for i in _tabs.size():
		_tabs[i].visible = Clan.founded and (NEEDS[i].is_empty() or Clan.open(NEEDS[i]))
		if _tabs[i].visible:
			shown.append(i)
	_shown = shown.size()
	var across := (size.x + 4.0) / maxi(_shown, 1)
	for k in _shown:
		_tabs[shown[k]].position = Vector2(across * k, 0.0)
		_tabs[shown[k]].size = Vector2(across - 4.0, TABS_TALL - 6.0)
	_purse.position = Vector2(0.0, TABS_TALL)
	_purse.size = Vector2(size.x, PURSE_TALL)


func look_at_view(which: int) -> void:
	view = which
	for i in _columns.size():
		(_columns[i].get_parent() as Control).visible = i == which and Clan.founded
	_lay()
	for tab: DockButton in _tabs:
		tab.queue_redraw()
	_purse.visible = Clan.founded
	_founding.visible = not Clan.founded


func _on_tab(which: int) -> void:
	AudioManager.click()
	look_at_view(which)
	refresh()


## Whether something waits for him there.
func _news(which: int) -> bool:
	match which:
		0:
			for one: Dictionary in Clan.contracts:
				if Clan.contract_has(one) >= float(one["need"]):
					return true
		1:
			return Clan.can_dig()
		2:
			for one: Dictionary in Clan.hunts:
				if Clan.is_home(one):
					return true
			return Clan.hunts.is_empty()
		4:
			return Clan.open("god") and Clan.tries >= int(Clan.number("god_tries")) and Clan.fight <= 0.0
		5:
			return Clan.open("war") and Clan.war.is_empty()
	return false


func _draw_tab(tab: DockButton, which: int) -> void:
	var on := view == which
	tab.draw_style_box(PageArt.flat(UiTheme.BUTTON if on else Color(UiTheme.BACKDROP, 0.85), 12.0,
		UiTheme.BORDER_BRIGHT if on else UiTheme.BORDER, 2), Rect2(Vector2.ZERO, tab.size))
	var shut := not NEEDS[which].is_empty() and not Clan.open(NEEDS[which])
	var wide := PageArt.width(VIEWS[which], 14)
	var has := tab.size.x > wide + 33.0
	var from := (tab.size.x - minf(wide, tab.size.x - 8.0) - (24.0 if has else 0.0)) * 0.5
	if has:
		TreeIcons.paint(tab, "lock" if shut else ICONS[which], Rect2(from - 2.0, tab.size.y * 0.5 - 12.0, 24.0, 24.0))
		from += 24.0
	PageArt.line(tab, VIEWS[which], Rect2(from, 0.0, tab.size.x - from - 3.0, tab.size.y), 14,
		UiTheme.TEXT_FAINT if shut else Color.WHITE if on else UiTheme.TEXT_DIM)
	if not shut and _news(which):
		tab.draw_circle(Vector2(tab.size.x - 9.0, 8.0), 5.5, UiTheme.ACCENT, true, -1.0, true)


func _draw_purse() -> void:
	_purse.draw_style_box(PageArt.flat(Color(UiTheme.BACKDROP, 0.7), 12.0), Rect2(Vector2.ZERO, _purse.size))
	var half := _purse.size.x / 3.0
	var i := 0
	for one: Array in [["mark", Num.format(floorf(Clan.marks)), "Marks"], ["bone", Num.format(floorf(Clan.bones)), "Bones"],
			["war", Num.format(floorf(Clan.strength_of_all())), "strength"]]:
		var from := half * i + 6.0
		TreeIcons.paint(_purse, one[0], Rect2(from, 5.0, 32.0, 32.0))
		var wide := PageArt.line(_purse, one[1], Rect2(from + 35.0, 0.0, half - 44.0, PURSE_TALL), 18, UiTheme.TEXT)
		if half - 50.0 - wide > PageArt.width(one[2], 13, false):
			PageArt.line(_purse, one[2], Rect2(from + 41.0 + wide, 1.0, half - 46.0 - wide, PURSE_TALL), 13,
				UiTheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, false)
		i += 1


# ------------------------------------------------------------------- refresh

func refresh() -> void:
	if _founding.visible == Clan.founded:
		look_at_view(view)
	if not Clan.founded:
		_founding.refresh()
		return
	var open_ones := 0
	for needs_: String in NEEDS:
		open_ones += int(needs_.is_empty() or Clan.open(needs_))
	if open_ones != _shown:
		_lay()
	for tab: DockButton in _tabs:
		tab.queue_redraw()
	_purse.queue_redraw()
	var shows: Array[Dictionary] = []
	var needs := NEEDS[view]
	if not needs.is_empty() and not Clan.open(needs):
		shows.append({"icon": "lock", "colour": Color("#6b5f58"), "title": "Opens at clan level %d" % Clan.opens_at(needs),
			"words": "Hunts and contracts make the clan's name known."})
	else:
		match view:
			0: shows = _clan()
			1: shows = _dead()
			2: shows = _hunts()
			3: shows = _hall()
			4: shows = _god()
			5: shows = _war()
	_pit.visible = Clan.open("god")
	_pit.refresh()
	_put(view, shows)


## As many rows as there is something to show, and no new ones if there are enough.
func _put(which: int, shows: Array[Dictionary]) -> void:
	var rows := _rows[which]
	while rows.size() < shows.size():
		var row := ClanRow.new()
		_columns[which].add_child(row)
		rows.append(row)
		if which == 0 and _log.get_parent() == null and rows.size() >= 4:
			_columns[0].add_child(_log)
	for i in rows.size():
		var row: ClanRow = rows[i]
		row.visible = i < shows.size()
		if row.visible:
			row.tell(shows[i])
	if which == 0:
		_log.custom_minimum_size = Vector2(0.0, 44.0 + 21.0 * Clan.news.size())
		_log.queue_redraw()


func _bought(did: bool) -> void:
	if did:
		AudioManager.play("purchase_2", 0.7)
	else:
		AudioManager.play("ui_hover", 0.5, 0.7)
	refresh()


# ---------------------------------------------------------------------- clan

func _clan() -> Array[Dictionary]:
	var need := Clan.renown_needed()
	var shows: Array[Dictionary] = [{
		"icon": "tab_clan", "colour": Color(String((Clan.data["banners"] as Array)[Clan.banner])), "title": Clan.title,
		"sub": "Level %d" % Clan.level, "bar": Clan.renown / need if Clan.level < Clan.MOST_LEVEL else 1.0,
		"bar_words": "%s / %s Renown" % [Num.format(floorf(Clan.renown)), Num.format(need)] if Clan.level < Clan.MOST_LEVEL else "Everyone has heard of them",
		"words": _what_next(), "big": true}]
	for i in Clan.contracts.size():
		var one := Clan.contracts[i]
		var wait := float(one["opens"]) - Clan.now()
		if wait > 0.0:
			shows.append({"icon": "lock", "colour": Color("#6b5f58"), "title": "Nobody asks for anything",
				"words": "The next contract comes in %s." % Num.format_duration(wait)})
			continue
		var has := Clan.contract_has(one)
		var ready_ := has >= float(one["need"])
		shows.append({"icon": "tab_deeds", "colour": Color("#a5885a"), "title": Clan.contract_words(one),
			"sub": "Contract", "bar": has / float(one["need"]),
			"bar_words": "%s / %s" % [Num.format(has), Num.format(float(one["need"]))],
			"act": "Done!" if ready_ else "Pays", "price": Num.format(floorf(Clan.contract_pays())), "coins": ["mark", "bone"],
			"can": ready_, "do": func(_again: bool) -> void: _bought(Clan.finish_contract(i))})
	return shows


func _what_next() -> String:
	for what: Array in [["hall", "the Hall opens"], ["god", "they find out what is under the hall"], ["war", "other clans take notice"]]:
		if not Clan.open(what[0]):
			return "At level %d %s." % [Clan.opens_at(what[0]), what[1]]
	return "Every level lets the rooms and the dead go one further."


func _draw_log() -> void:
	_log.draw_style_box(PageArt.flat(Color(UiTheme.BACKDROP, 0.6), 14.0), Rect2(Vector2.ZERO, _log.size))
	PageArt.line(_log, "What they say", Rect2(14.0, 8.0, 200.0, 24.0), 15, UiTheme.TEXT_DIM)
	for i in Clan.news.size():
		PageArt.line(_log, Clan.news[i], Rect2(14.0, 34.0 + i * 21.0, _log.size.x - 28.0, 20.0), 14,
			UiTheme.TEXT if i == 0 else UiTheme.TEXT_DIM.lerp(UiTheme.TEXT_FAINT, minf(i / 10.0, 1.0)),
			HORIZONTAL_ALIGNMENT_LEFT, false)


# ---------------------------------------------------------------------- dead

func _dead() -> Array[Dictionary]:
	var full := Clan.members.size() >= Clan.places()
	var shows: Array[Dictionary] = [{
		"icon": "t_digger", "colour": Color("#8f8579"), "title": "Dig one up",
		"sub": "%d of %d places taken" % [Clan.members.size(), Clan.places()],
		"words": "More Barrows, more places." if full else "Nobody knows who it was. Some were somebody.",
		"act": "Full" if full else "Dig", "price": "" if full else Num.format(Clan.dig_cost()), "coins": ["mark"],
		"can": Clan.can_dig(), "do": func(_again: bool) -> void: _bought(not Clan.dig().is_empty())}]
	var trains := _cheapest()
	shows.append({"icon": "tab_stats", "colour": Color("#b6a580"), "title": "Train them all",
		"words": "The cheapest first, for as long as the Marks last. Nobody goes past level %d yet." % Clan.most_training(),
		"act": "Train", "can": not trains.is_empty() and Clan.train_cost(trains) <= Clan.marks,
		"do": func(_again: bool) -> void: _train_all()})
	var order := Clan.members.duplicate()
	order.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return Clan.strength(a) > Clan.strength(b))
	for one: Dictionary in order:
		var uid := int(one["uid"])
		var rank := Clan.rank(int(one["rank"]))
		var trade := Clan.trade(String(one["trade"]))
		var top := int(one["level"]) >= Clan.most_training()
		shows.append({"icon": trade["icon"], "colour": Color(String(rank["colour"])), "title": one["name"],
			"sub": "%s %s, level %d" % [rank["name"], trade["name"], int(one["level"])],
			"words": "%s strength%s" % [Num.format(floorf(Clan.strength(one))), ". Out hunting" if Clan.is_away(uid) else ""],
			"act": "For now" if top else "Train", "price": "" if top else Num.format(Clan.train_cost(one)), "coins": ["mark"],
			"can": not top and Clan.train_cost(one) <= Clan.marks, "repeats": true,
			"do": func(_again: bool) -> void: _bought(Clan.train(uid)),
			"aside": "Rest" if not Clan.is_away(uid) and Clan.members.size() > 1 else "",
			"aside_do": func() -> void: _ask_rest(uid)})
	return shows


func _cheapest() -> Dictionary:
	var found := {}
	for one: Dictionary in Clan.members:
		if int(one["level"]) < Clan.most_training() and (found.is_empty() or Clan.train_cost(one) < Clan.train_cost(found)):
			found = one
	return found


func _train_all() -> void:
	var did := false
	for _i in 500:
		var next := _cheapest()
		if next.is_empty() or not Clan.train(int(next["uid"])):
			break
		did = true
	_bought(did)


func _ask_rest(uid: int) -> void:
	AudioManager.click()
	var one := Clan.member(uid)
	host.ask("Lay %s to rest?" % one["name"],
		["Comes back", "%s Marks" % Num.format(floorf(Clan.trained_for(one) * 0.5)), "a place for another"],
		["Is gone", "%s for good" % one["name"], "half the training"],
		"Lay to rest", "Keep", func() -> void: _bought(Clan.lay_to_rest(uid)))


# --------------------------------------------------------------------- hunts

func _hunts() -> Array[Dictionary]:
	var shows: Array[Dictionary] = []
	for one: Dictionary in Clan.data["hunts"]:
		var id := String(one["id"])
		var trade := Clan.trade(String(one["trade"]))
		var out := {}
		for party: Dictionary in Clan.hunts:
			if party["id"] == id:
				out = party
		var show := {"icon": trade["icon"], "colour": Color(String(trade["colour"])), "title": one["name"],
			"sub": "%s, best for a %s" % [Num.format_duration(float(one["seconds"])), String(trade["name"]).to_lower()],
			"words": one["words"], "coins": ["mark", "bone"]}
		if out.is_empty():
			var can := Clan.can_send(id)
			var who := Clan.best_for(String(one["trade"]))
			show.merge({"act": "Send %d" % who.size() if can else "Nobody left" if who.is_empty() else "All out",
				"price": Num.format(floorf(Clan.brings(id, who))) if can else "", "can": can,
				"do": func(_again: bool) -> void: _bought(Clan.send(id))})
		else:
			var left := maxf(float(out["ends"]) - Clan.now(), 0.0)
			var names := PackedStringArray()
			for uid: int in out["who"]:
				names.append(String(Clan.member(uid).get("name", "?")))
			show.merge({"words": "", "sub": ", ".join(names), "bar": 1.0 - left / float(one["seconds"]),
				"bar_words": "%s left" % Num.format_duration(left) if left > 0.0 else "They are back",
				"act": "Let them in" if left <= 0.0 else "Bring", "price": Num.format(floorf(Clan.brings(id, out["who"]))),
				"can": left <= 0.0, "do": func(_again: bool) -> void: _bought(not Clan.welcome(id).is_empty())}, true)
		shows.append(show)
	shows.push_front({"icon": "tab_clan", "colour": Color("#8f8579"), "title": "%d of %d parties are out" % [Clan.hunts.size(), Clan.parties()],
		"words": "Three to a party, the best who are home. They go on while the game is shut."})
	return shows


# ---------------------------------------------------------------------- hall

func _hall() -> Array[Dictionary]:
	var shows: Array[Dictionary] = []
	for one: Dictionary in Clan.data["rooms"]:
		var id := String(one["id"])
		var has := Clan.room_level(id)
		var why := Clan.why_not_build(id)
		var words := room_words(id, has)
		if has < int(one["most"]):
			words += ", then %s" % room_much(id, has + 1) if has > 0 else ", once it stands"
		shows.append({"icon": one["icon"], "colour": Color(String(one["colour"])), "title": one["name"],
			"sub": "Level %d" % has if has > 0 else "A heap of stones", "words": words,
			"act": {"most": "All there is", "level": "Clan level %d" % (has + 1)}.get(why, "Build"),
			"price": "" if why in ["most", "level"] else Num.format(Clan.room_cost(id)), "coins": ["bone"],
			"can": why.is_empty(), "repeats": true,
			"do": func(_again: bool) -> void: _bought(Clan.build(id))})
	return shows


static func room_much(id: String, at_level: int) -> String:
	var one := Clan.room(id)
	var value := float(one["value"])
	match id:
		"barracks":
			return "%d" % (int(Clan.number("places")) + at_level)
		"kennels":
			return "%d" % (int(Clan.number("parties")) + at_level)
	if String(one.get("op", "")) == "mult":
		return StatWords.times(pow(value, at_level))
	if one.has("stat"):
		return StatWords.percent(value * at_level)
	return StatWords.times(1.0 + value * at_level)


static func room_words(id: String, at_level: int) -> String:
	return String(Clan.room(id)["words"]) % room_much(id, maxi(at_level, 1))


# ----------------------------------------------------------------------- god

func _god() -> Array[Dictionary]:
	return [{"icon": "crown", "colour": Color("#cfa542"),
		"title": "%d %s" % [Clan.god - 1, "trophy" if Clan.god == 2 else "trophies"],
		"words": "Each god put down is %s damage for him, for good. %s so far." % [
			"+" + StatWords.percent(Clan.number("god_trophy")), StatWords.times(1.0 + Clan.number("god_trophy") * (Clan.god - 1))]}]


# ----------------------------------------------------------------------- war

func _war() -> Array[Dictionary]:
	var shows: Array[Dictionary] = []
	if Clan.war.is_empty():
		shows.append({"icon": "war", "colour": Color("#b0483a"), "title": Clan.league_name(),
			"sub": "%s won" % ["%d %s" % [int(Hero.counter_of("clan_wars")), "war" if Hero.counter_of("clan_wars") == 1.0 else "wars"]],
			"words": "Eight hours, three fronts. Whoever holds two of them at the end has won.", "big": true,
			"act": "To war", "can": true, "do": func(_again: bool) -> void: _to_war()})
		for line: String in Clan.news:
			if line.contains(" is beaten, ") or line.contains(" was too strong, "):
				shows.append({"icon": "tab_clan", "colour": Color("#8f8579"), "title": "How the last one went", "words": line})
				break
		return shows
	var left := maxf(float(Clan.war["ends"]) - Clan.now(), 0.0)
	var won := Clan.fronts_won()
	shows.append({"icon": "tab_clan", "colour": Color(String((Clan.data["banners"] as Array)[int(Clan.war["banner"])])),
		"title": Clan.war["title"], "sub": "%s. %s" % [Clan.league_name(), "Winning" if won >= 2 else "Losing"],
		"bar": 1.0 - left / Clan.number("war_seconds"), "bar_words": "%s left" % Num.format_duration(left),
		"words": "Every boss he kills meanwhile makes them stronger: +%d%%." % roundi((Clan.war_spirit() - 1.0) * 100.0), "big": true,
		"act": "Post them", "can": true, "do": func(_again: bool) -> void: _post_all()})
	for which in 3:
		var front := Clan.front(which)
		var trade := Clan.trade(String(front["trade"]))
		var ours := Clan.our_front(which)
		var theirs := float((Clan.war["fronts"] as Array)[which])
		shows.append({"icon": trade["icon"], "colour": Color("#5f8a4f") if ours >= theirs else Color("#a0392f"),
			"title": front["name"], "sub": "Best for a %s" % String(trade["name"]).to_lower(),
			"bar": ours / maxf(ours + theirs, 1.0), "bar_words": "%s against %s" % [Num.format(ours), Num.format(theirs)],
			"act": "Holding" if ours >= theirs else "Losing", "can": false})
	for one: Dictionary in Clan.members:
		var uid := int(one["uid"])
		var at := int(Clan.posts.get(uid, 0))
		var trade := Clan.trade(String(one["trade"]))
		shows.append({"icon": trade["icon"], "colour": Color(String(Clan.rank(int(one["rank"]))["colour"])), "title": one["name"],
			"sub": "%s, level %d" % [trade["name"], int(one["level"])],
			"words": "%s strength there" % Num.format(floorf(Clan.strength(one, String(Clan.front(at)["trade"])))),
			"act": Clan.front(at)["name"], "can": true,
			"do": func(_again: bool) -> void:
				AudioManager.click()
				Clan.post(uid, at + 1)
				refresh()})
	return shows


func _to_war() -> void:
	AudioManager.click()
	if Clan.declare_war():
		Clan.post_all()
		SaveManager.save_game()
	refresh()


func _post_all() -> void:
	AudioManager.click()
	Clan.post_all()
	refresh()


# ------------------------------------------------------------------ founding

## Before there is a clan: a name, a colour, and the button.
class Founding:
	extends Control

	var page: ClanPage
	var _title: String = ""
	var _colour: int = 0
	var _other: Button
	var _go: Button
	var _dyes: Array[DockButton] = []

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_PASS
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_other = DockPage.button("Another name")
		_other.pressed.connect(_another)
		add_child(_other)
		_go = DockPage.button("Raise the banner", UiTheme.ACCENT)
		_go.pressed.connect(_raise)
		add_child(_go)
		for i in (Clan.data["banners"] as Array).size():
			var dye := DockButton.new()
			dye.draw.connect(_draw_dye.bind(dye, i))
			dye.pushed.connect(_choose.bind(i).unbind(1))
			add_child(dye)
			_dyes.append(dye)
		_title = Clan.any_title()
		resized.connect(_lay)
		_lay()

	func _lay() -> void:
		var wide := size.x - 32.0
		var can := Clan.can_found()
		var each := minf(wide / _dyes.size(), 54.0)
		for i in _dyes.size():
			_dyes[i].size = Vector2(each - 6.0, 36.0)
			_dyes[i].position = Vector2(16.0 + (wide - each * _dyes.size()) * 0.5 + each * i + 3.0, 138.0)
			_dyes[i].visible = can
		_other.size = Vector2(wide * 0.5 - 5.0, 50.0)
		_other.position = Vector2(16.0, 186.0)
		_go.size = Vector2(wide * 0.5 - 5.0, 50.0)
		_go.position = Vector2(16.0 + wide * 0.5 + 5.0, 186.0)
		_other.visible = can
		_go.visible = can
		queue_redraw()

	func refresh() -> void:
		_lay()

	func _another() -> void:
		AudioManager.click()
		_title = Clan.any_title()
		queue_redraw()

	func _choose(which: int) -> void:
		AudioManager.click()
		_colour = which
		for dye: DockButton in _dyes:
			dye.queue_redraw()
		queue_redraw()

	func _raise() -> void:
		if Clan.found(_title, _colour):
			AudioManager.play("purchase_2", 0.8)
			SaveManager.save_game()
			page.look_at_view(0)
			page.refresh()

	func _draw_dye(dye: DockButton, which: int) -> void:
		var colour := Color(String((Clan.data["banners"] as Array)[which]))
		dye.draw_style_box(PageArt.flat(colour, 10.0, UiTheme.TEXT if which == _colour else colour.darkened(0.4),
			3 if which == _colour else 2), Rect2(Vector2.ZERO, dye.size))

	func _draw() -> void:
		var can := Clan.can_found()
		var colour := Color(String((Clan.data["banners"] as Array)[_colour])) if can else Color("#6b5f58")
		draw_style_box(PageArt.block(UiTheme.PANEL_RAISED.lerp(colour, 0.22), colour.lightened(0.15), Color("#201819")),
			Rect2(0.0, 0.0, size.x, 252.0 if can else 122.0))
		PageArt.plate(self, TreeIcons.of("tab_clan" if can else "lock"), Rect2(14.0, 14.0, 88.0, 88.0), colour)
		var across := size.x - 132.0
		PageArt.line(self, _title if can else "A clan of his own", Rect2(116.0, 12.0, across, 34.0), 24, UiTheme.TEXT)
		PageArt.lines(self, "Dig up the dead, send them hunting, build them a hall, put down what lies under it, and go to war with the other clans."
			if can else "Opens after world 1: beat the boss of stage 100, and the dead will follow him.",
			Rect2(116.0, 48.0, across, 66.0), 15, UiTheme.TEXT_DIM)


# ----------------------------------------------------------------------- the god

## What lies under the hall. While it is awake the whole card is there to be hit.
class Pit:
	extends Control

	const TALL := 246.0

	var _hit: DockButton
	var _wake: Button
	var _knock: float = 0.0
	var _numbers: Array[Vector4] = []  ## x, y, age, how much
	var _was: int = 0
	var _face: Texture2D  ## Held on to: a drawing does not keep its picture alive.
	var _face_of: String = ""

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_PASS
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		custom_minimum_size = Vector2(0.0, TALL)
		_hit = DockButton.new()
		_hit.mouse_filter = Control.MOUSE_FILTER_STOP
		_hit.button_down.connect(_on_hit)
		add_child(_hit)
		_wake = DockPage.button("Wake it", UiTheme.ACCENT)
		_wake.pressed.connect(_on_wake)
		add_child(_wake)
		resized.connect(_lay)
		_lay()

	func _lay() -> void:
		_hit.size = Vector2(size.x, TALL)
		_wake.size = Vector2(170.0, 52.0)
		_wake.position = Vector2(size.x - 184.0, TALL - 70.0)

	func refresh() -> void:
		if not is_inside_tree():
			return
		_wake.visible = Clan.fight <= 0.0
		_wake.disabled = Clan.tries <= 0
		_hit.visible = Clan.fight > 0.0
		queue_redraw()

	func _on_wake() -> void:
		AudioManager.click()
		_was = Clan.god
		Clan.wake_god()
		refresh()

	func _on_hit() -> void:
		var much := Clan.strike_god()
		if much <= 0.0:
			return
		_knock = 1.0
		AudioManager.play("hit_soft_%d" % randi_range(1, 4), 0.7)
		var at := _hit.get_local_mouse_position()
		_numbers.append(Vector4(at.x + randf_range(-14.0, 14.0), at.y - 20.0, 0.0, much))
		if _numbers.size() > 12:
			_numbers.pop_front()
		queue_redraw()

	func _process(delta: float) -> void:
		if not is_visible_in_tree() or Clan.fight <= 0.0 and _numbers.is_empty() and _knock <= 0.0:
			if _hit.visible and Clan.fight <= 0.0:
				_over()
			return
		_knock = maxf(_knock - delta * 7.0, 0.0)
		for i in range(_numbers.size() - 1, -1, -1):
			_numbers[i].z += delta
			if _numbers[i].z > 0.7:
				_numbers.remove_at(i)
		if _hit.visible and Clan.fight <= 0.0:
			_over()
		queue_redraw()

	func _over() -> void:
		if Clan.god > _was:
			AudioManager.play("purchase_2", 0.9, 0.7)
		SaveManager.save_game()
		refresh()

	func _draw() -> void:
		var awake := Clan.fight > 0.0
		var red := Color("#b0382c")
		draw_style_box(PageArt.block(Color("#1c1416").lerp(red, 0.22 if awake else 0.06), red if awake else red.darkened(0.45), Color("#120d0e")),
			Rect2(Vector2.ZERO, Vector2(size.x, TALL)))
		var shift := Vector2(0.0, 5.0 * _knock) if not Settings.calm else Vector2.ZERO
		var face := Rect2(Vector2(14.0, 60.0) + shift, Vector2(168.0, 168.0))
		draw_style_box(PageArt.flat(Color("#0c0809"), 84.0, Color("#4a3a3c"), 4), Rect2(14.0, 60.0, 168.0, 168.0))
		if _face_of != Clan.god_kind():
			_face_of = Clan.god_kind()
			_face = MonsterView.portrait(_face_of)
		if _face != null:
			var tint := Color(1.25, 0.72, 0.62) if awake else Color(0.42, 0.34, 0.36)
			draw_texture_rect(_face, face.grow(-16.0), false, tint.lerp(Color(1.8, 1.5, 1.4), _knock * 0.7))
		PageArt.line(self, Clan.god_name(), Rect2(16.0, 8.0, size.x - 130.0, 28.0), 21, UiTheme.TEXT)
		PageArt.line(self, "The %s under the hall" % _nth(Clan.god), Rect2(16.0, 33.0, size.x - 130.0, 20.0), 14, UiTheme.TEXT_DIM,
			HORIZONTAL_ALIGNMENT_LEFT, false)
		if awake:
			PageArt.line(self, "%d" % ceili(Clan.fight), Rect2(size.x - 110.0, 8.0, 94.0, 44.0), 34,
				UiTheme.ACCENT_GLOW if Clan.fight > 8.0 else UiTheme.BAD, HORIZONTAL_ALIGNMENT_RIGHT)
		var from := 198.0
		var across := size.x - from - 14.0
		ClanRow.meter(self, Rect2(from, 66.0, across, 26.0), Clan.god_hp / Clan.god_full(), Color("#c22a26"),
			"%s / %s" % [Num.format(ceilf(Clan.god_hp)), Num.format(Clan.god_full())])
		if awake:
			PageArt.lines(self, "Hit it! Everyone else already is.", Rect2(from, 104.0, across, 50.0), 19, UiTheme.TEXT,
				HORIZONTAL_ALIGNMENT_LEFT, true)
		else:
			var most := int(Clan.number("god_tries"))
			var words := "Half a minute with the whole clan, and every tap counts. What it has lost stays lost."
			PageArt.lines(self, words, Rect2(from, 98.0, across, 60.0), 14, UiTheme.TEXT_DIM)
			PageArt.line(self, "%d of %d tries%s" % [Clan.tries, most, "" if Clan.tries >= most
				else ", one more in %s" % Num.format_duration(maxf(Clan.next_try - Clan.now(), 0.0))],
				Rect2(from, 157.0, across, 20.0), 14, UiTheme.TEXT)
		for one: Vector4 in _numbers:
			PageArt.line(self, Num.format(floorf(one.w)), Rect2(one.x - 60.0, one.y - one.z * 60.0, 120.0, 30.0), 22,
				Color(UiTheme.ACCENT_GLOW, 1.0 - one.z / 0.7), HORIZONTAL_ALIGNMENT_CENTER)

	static func _nth(which: int) -> String:
		var words: Array[String] = ["first", "second", "third", "fourth", "fifth", "sixth", "seventh", "eighth", "ninth", "tenth"]
		if which <= words.size():
			return words[which - 1]
		var end := "th"
		if floori(which / 10.0) % 10 != 1:
			end = ["th", "st", "nd", "rd", "th", "th", "th", "th", "th", "th"][which % 10]
		return "%d%s" % [which, end]
