class_name SkillsPage
extends DockPage
## Every skill he knows: what it does now, what it costs and how long it makes him
## wait. Of the others only that there are some. Beside it, once he has it, as a second view, the Automator.

const VIEWS: Array[String] = ["Skills", "Automator"]
const TABS_TALL := 50.0

var view: int = 0
var automator: AutomatorPage
var _tabs: Array[DockButton] = []
var _list: Control
var _column: VBoxContainer
var _rows: Dictionary = {}  # skill id -> Row
var _arts: Array[Row] = []  ## Those of the five paths.
var _find: FindCard


func build() -> void:
	for i in VIEWS.size():
		var tab := DockButton.new()
		tab.mouse_filter = Control.MOUSE_FILTER_STOP
		tab.draw.connect(_draw_tab.bind(tab, i))
		tab.pushed.connect(_on_tab.bind(i).unbind(1))
		add_child(tab)
		_tabs.append(tab)
	var column := list(TABS_TALL)
	_column = column
	_list = column.get_parent() as Control
	_find = FindCard.new()
	_find.page = self
	column.add_child(_find)
	for data: Dictionary in Content.skills:
		if data["kind"] == "passive":
			continue
		var row := Row.new()
		row.page = self
		row.id = String(data["id"])
		column.add_child(row)
		_rows[row.id] = row
	for data: Dictionary in Content.paths:
		for art: Dictionary in data["skills"]:
			var row := Row.new()
			row.page = self
			row.id = String(art["id"])
			row.path = String(data["id"])
			column.add_child(row)
			_arts.append(row)
	foot(column)
	automator = AutomatorPage.new()
	automator.host = host
	add_child(automator)
	automator.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	automator.offset_top = TABS_TALL
	automator.build()
	automator.built = true
	resized.connect(_lay)
	_lay()
	look_at_view(0)


func _lay() -> void:
	var across := (size.x + 6.0) / VIEWS.size()
	for i in _tabs.size():
		_tabs[i].position = Vector2(across * i, 0.0)
		_tabs[i].size = Vector2(across - 6.0, TABS_TALL - 8.0)


func look_at_view(which: int) -> void:
	view = which if Hero.has_autopilot() else 0
	for tab: DockButton in _tabs:
		tab.visible = Hero.has_autopilot()
	_list.offset_top = TABS_TALL if Hero.has_autopilot() else 0.0
	_list.visible = view == 0
	automator.visible = view == 1
	if view == 1:
		Hero.counters["seen_automator"] = 1.0
	for tab: DockButton in _tabs:
		tab.queue_redraw()


func _on_tab(which: int) -> void:
	AudioManager.click()
	if which == 1 and not Hero.has_autopilot():
		host.show_node(StatWords.teacher("autopilot"))
		return
	look_at_view(which)
	refresh()


func refresh() -> void:
	if view == 1 and not Hero.has_autopilot() or _tabs[1].visible != Hero.has_autopilot():
		look_at_view(view)
	for tab: DockButton in _tabs:
		tab.queue_redraw()
	if view == 1:
		automator.refresh()
		return
	_find.visible = Hero.known_skills().size() < _rows.size()
	for id: String in _rows:
		(_rows[id] as Row).refresh()
	for row: Row in _arts:
		row.refresh()


func _draw_tab(tab: DockButton, which: int) -> void:
	var on := view == which
	var open := which == 0 or Hero.has_autopilot()
	tab.draw_style_box(PageArt.flat(UiTheme.BUTTON if on else Color(UiTheme.BACKDROP, 0.85), 12.0,
		UiTheme.BORDER_BRIGHT if on else UiTheme.BORDER, 2), Rect2(Vector2.ZERO, tab.size))
	var from := (tab.size.x - PageArt.width(VIEWS[which], 16) - 30.0) * 0.5
	TreeIcons.paint(tab, "lock" if not open else "tab_skills" if which == 0 else "autopilot",
		Rect2(from - 4.0, tab.size.y * 0.5 - 14.0, 28.0, 28.0))
	PageArt.line(tab, VIEWS[which], Rect2(from + 28.0, 0.0, tab.size.x - from - 30.0, tab.size.y), 16,
		Color.WHITE if on else UiTheme.TEXT_DIM)
	if which == 1 and Automator.points() > 0:
		tab.draw_circle(Vector2(tab.size.x - 9.0, 9.0), 6.0, UiTheme.ACCENT, true, -1.0, true)


## While there is more to learn: where.
class FindCard:
	extends Control

	var page: SkillsPage
	var _go: Button

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_PASS
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		custom_minimum_size = Vector2(0.0, 88.0)
		_go = DockPage.button("Show me", UiTheme.BUTTON, 104.0)
		_go.pressed.connect(func() -> void:
			page.host.open("tree")
			(page.host.page("tree") as TreePage).look_for_big())
		add_child(_go)
		resized.connect(_lay)
		_lay()

	func _lay() -> void:
		_go.size = Vector2(104.0, 48.0)
		_go.position = Vector2(size.x - 116.0, 18.0)

	func _draw() -> void:
		var accent := UiTheme.BORDER_BRIGHT
		draw_style_box(PageArt.block(UiTheme.PANEL_RAISED.lerp(accent, 0.12), accent, Color("#201819")),
			Rect2(Vector2.ZERO, size))
		PageArt.plate(self, TreeIcons.of("tab_tree"), Rect2(10.0, 12.0, 58.0, 58.0), accent)
		var across := size.x - 78.0 - 124.0
		PageArt.line(self, "He can learn more", Rect2(78.0, 9.0, across, 24.0), 18, UiTheme.TEXT)
		PageArt.lines(self, "The large ones in the tree teach him. This goes to the nearest.",
			Rect2(78.0, 33.0, across, 42.0), 14, UiTheme.TEXT_DIM)


class Row:
	extends Control

	const TALL := 92.0

	var page: SkillsPage
	var id: String = ""
	## The path it is on, or "".
	var path: String = ""
	var _find: Button
	var _told: Array = []

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_PASS
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		custom_minimum_size = Vector2(0.0, TALL)
		_find = DockPage.button("Find it", UiTheme.BUTTON, 84.0)
		_find.pressed.connect(func() -> void: page.host.show_node(StatWords.teacher(id)))
		_find.hide()
		add_child(_find)
		resized.connect(_lay)
		_lay()
		refresh()

	func _lay() -> void:
		_find.size = Vector2(84.0, 48.0)
		_find.position = Vector2(size.x - 94.0, 20.0)

	func refresh() -> void:
		var known := Hero.knows(id)
		if not known and not visible:
			return
		var now := [known, Automator.minds(id), StatWords.skill(id), _wait()]
		if now == _told:
			return
		_told = now
		visible = known
		_find.visible = false
		queue_redraw()

	func _wait() -> float:
		return Battle.cooldown_of(id)

	func _draw() -> void:
		var data := Content.skill(id)
		var known := Hero.knows(id)
		var colour := Color(String(data["colour"]))
		draw_style_box(PageArt.block(UiTheme.PANEL_RAISED if known else UiTheme.PANEL.lightened(0.03),
			UiTheme.PANEL_RAISED.lerp(colour, 0.8 if known else 0.25), Color("#201819")),
			Rect2(Vector2.ZERO, size))
		PageArt.plate(self, PageArt.skill(id), Rect2(10.0, 13.0, 60.0, 60.0), colour,
			Color.WHITE if known else Color(0.62, 0.49, 0.52))
		var right := 102.0 if not known else 12.0
		var across := size.x - 80.0 - right
		var wide := PageArt.line(self, String(data["name"]), Rect2(80.0, 8.0, across * 0.62, 24.0), 18,
			UiTheme.TEXT if known else UiTheme.TEXT_DIM)
		# What it takes, and how long until the next.
		var x := 80.0 + wide + 12.0
		for one: Array in [["energy", "energy"], ["mana", "mana"]]:
			var much := Hero.skill_cost(id, one[1])
			if much > 0.0:
				x += _chip(String(one[0]), StatWords.number(much), x) + 8.0
		_chip("cool", "%s s" % StatWords.number(_wait()), x)
		if known and Automator.minds(id):
			# He looks after this one himself.
			TreeIcons.paint(self, "autopilot", Rect2(size.x - 38.0, 6.0, 28.0, 28.0))
		PageArt.lines(self, StatWords.skill(id), Rect2(80.0, 33.0, across, 46.0), 15,
			UiTheme.TEXT_DIM if known else UiTheme.TEXT_FAINT)

	func _chip(icon: String, words: String, x: float) -> float:
		# The HUD's own pictures of them, so that he knows which bar it is.
		if UiIcons.ORDER.has(icon):
			UiIcons.paint(self, icon, Rect2(x, 11.0, 18.0, 18.0))
		else:
			TreeIcons.paint(self, "en" if icon == "energy" else icon, Rect2(x, 11.0, 18.0, 18.0))
		PageArt.line(self, words, Rect2(x + 20.0, 10.0, 60.0, 20.0), 14, UiTheme.TEXT)
		return 20.0 + PageArt.width(words, 14)
