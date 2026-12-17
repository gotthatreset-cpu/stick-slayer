class_name SkillsPage
extends DockPage
## Every skill: what it does now, what it costs, how long it makes him wait,
## and where in the tree to find it. With Autopilot, a switch for each.

var _rows: Dictionary = {}  # skill id -> Row
var _auto: AutoCard


func build() -> void:
	var column := list()
	_auto = AutoCard.new()
	_auto.page = self
	column.add_child(_auto)
	for data: Dictionary in Content.skills:
		if data["kind"] == "passive":
			continue
		var row := Row.new()
		row.page = self
		row.id = String(data["id"])
		column.add_child(row)
		_rows[row.id] = row
	foot(column)


func refresh() -> void:
	_auto.refresh()
	for id: String in _rows:
		(_rows[id] as Row).refresh()


static func switch() -> CheckButton:
	var made := CheckButton.new()
	made.focus_mode = Control.FOCUS_NONE
	made.mouse_filter = Control.MOUSE_FILTER_PASS
	made.size = Vector2(72.0, 48.0)
	return made


## The first card: Autopilot, or where it is.
class AutoCard:
	extends Control

	var page: SkillsPage
	var _find: Button
	var _gear: CheckButton
	var _has: int = -1

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_PASS
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		custom_minimum_size = Vector2(0.0, 88.0)
		_find = DockPage.button("Show me", UiTheme.BUTTON, 104.0)
		_find.pressed.connect(func() -> void:
			page.host.show_node(StatWords.teacher("autopilot")))
		add_child(_find)
		_gear = SkillsPage.switch()
		_gear.toggled.connect(_on_gear)
		add_child(_gear)
		resized.connect(_lay)
		_lay()
		refresh()

	func _lay() -> void:
		_find.size = Vector2(104.0, 48.0)
		_find.position = Vector2(size.x - 116.0, 18.0)
		_gear.position = Vector2(size.x - 78.0, 20.0)

	func refresh() -> void:
		var has := Hero.has_autopilot()
		if int(has) != _has:
			_has = int(has)
			_find.visible = not has
			_gear.visible = has
			queue_redraw()
		_gear.set_pressed_no_signal(Hero.auto_gear)

	func _on_gear(on: bool) -> void:
		AudioManager.click()
		Hero.auto_gear = on

	func _draw() -> void:
		var accent := UiTheme.ACCENT if _has == 1 else UiTheme.BORDER_BRIGHT
		draw_style_box(PageArt.block(UiTheme.PANEL_RAISED.lerp(accent, 0.12), accent, Color("#1d1440")),
			Rect2(Vector2.ZERO, size))
		PageArt.plate(self, PageArt.skill("autopilot"), Rect2(10.0, 12.0, 58.0, 58.0), accent)
		var across := size.x - 78.0 - 124.0
		if _has == 1:
			PageArt.line(self, "Autopilot", Rect2(78.0, 9.0, across, 24.0), 18, UiTheme.TEXT)
			PageArt.lines(self, "He uses the skills you switch on. This one lets him buy gear as well.",
				Rect2(78.0, 33.0, across + 30.0, 42.0), 14, UiTheme.TEXT_DIM)
		else:
			PageArt.line(self, "Tired of pressing?", Rect2(78.0, 9.0, across, 24.0), 18, UiTheme.TEXT)
			PageArt.lines(self, "Learn Autopilot in the tree, and he does this by himself.",
				Rect2(78.0, 33.0, across, 42.0), 14, UiTheme.TEXT_DIM)


class Row:
	extends Control

	const TALL := 92.0

	var page: SkillsPage
	var id: String = ""
	var _find: Button
	var _auto: CheckButton
	var _told: Array = []

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_PASS
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		custom_minimum_size = Vector2(0.0, TALL)
		_find = DockPage.button("Find it", UiTheme.BUTTON, 84.0)
		_find.pressed.connect(func() -> void: page.host.show_node(StatWords.teacher(id)))
		add_child(_find)
		_auto = SkillsPage.switch()
		_auto.toggled.connect(_on_auto)
		add_child(_auto)
		resized.connect(_lay)
		_lay()
		refresh()

	func _lay() -> void:
		_find.size = Vector2(84.0, 48.0)
		_find.position = Vector2(size.x - 94.0, 20.0)
		_auto.position = Vector2(size.x - 76.0, 18.0)

	func refresh() -> void:
		var known := Hero.knows(id)
		var now := [known, Hero.has_autopilot(), StatWords.skill(id), _wait()]
		if now == _told:
			return
		_told = now
		_find.visible = not known
		_auto.visible = known and Hero.has_autopilot()
		_auto.set_pressed_no_signal(bool(Hero.auto_skills.get(id, false)))
		queue_redraw()

	func _wait() -> float:
		return Battle.cooldown_of(id)

	func _on_auto(on: bool) -> void:
		AudioManager.click()
		Hero.auto_skills[id] = on

	func _draw() -> void:
		var data := Content.skill(id)
		var known := Hero.knows(id)
		var colour := Color(String(data["colour"]))
		draw_style_box(PageArt.block(UiTheme.PANEL_RAISED if known else UiTheme.PANEL.lightened(0.03),
			UiTheme.PANEL_RAISED.lerp(colour, 0.8 if known else 0.25), Color("#1d1440")),
			Rect2(Vector2.ZERO, size))
		PageArt.plate(self, PageArt.skill(id), Rect2(10.0, 13.0, 60.0, 60.0), colour,
			Color.WHITE if known else Color(0.55, 0.52, 0.66))
		var right := 102.0 if not known else 84.0 if _auto.visible else 12.0
		var across := size.x - 80.0 - right
		var wide := PageArt.line(self, String(data["name"]), Rect2(80.0, 8.0, across * 0.62, 24.0), 18,
			UiTheme.TEXT if known else UiTheme.TEXT_DIM)
		# What it takes, and how long until the next.
		var x := 80.0 + wide + 12.0
		for one: Array in [["energy", "energy"], ["mana", "mana"]]:
			var much := Hero.skill_number(id, one[1])
			if much > 0.0:
				x += _chip(String(one[0]), StatWords.number(much), x) + 8.0
		_chip("cool", "%s s" % StatWords.number(_wait()), x)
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
