class_name RebirthPage
extends DockPage
## Ascending, and who gets the Embers for it; or, `higher`, transcending, and
## who gets the Suns. The same page twice, on the Worlds page under its tabs.

const AMOUNTS: Array[int] = [1, 10, 0]

var higher: bool = false
## Levels to a press: 0 is as many as he can pay for.
var amount: int = 1

var _head: Head
var _cards: Array[Card] = []
var _choices: Array[DockButton] = []


func build() -> void:
	var column := list()
	_head = Head.new()
	_head.page = self
	column.add_child(_head)
	var row := Control.new()
	row.custom_minimum_size = Vector2(0.0, 40.0)
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	row.draw.connect(_draw_row.bind(row))
	column.add_child(row)
	for i in AMOUNTS.size():
		var choice := DockButton.new()
		choice.size = Vector2(56.0, 38.0)
		choice.mouse_filter = Control.MOUSE_FILTER_PASS
		choice.draw.connect(_draw_choice.bind(choice, AMOUNTS[i]))
		choice.pushed.connect(_choose.bind(AMOUNTS[i]).unbind(1))
		row.add_child(choice)
		_choices.append(choice)
	row.resized.connect(func() -> void:
		for i in _choices.size():
			_choices[i].position = Vector2(row.size.x - 56.0 * (_choices.size() - i), 0.0)
		row.queue_redraw())
	for one: Dictionary in (Content.elders if higher else Content.guardians):
		var card := Card.new()
		card.page = self
		card.data = one
		card.id = String(one["id"])
		column.add_child(card)
		_cards.append(card)
	foot(column)


func refresh() -> void:
	_head.refresh()
	for card: Card in _cards:
		card.refresh()


func _choose(count: int) -> void:
	AudioManager.click()
	amount = count
	for choice: DockButton in _choices:
		choice.queue_redraw()
	refresh()


func _draw_row(row: Control) -> void:
	PageArt.line(row, "The elders" if higher else "The guardians", Rect2(6.0, 4.0, row.size.x - 180.0, 32.0), 19,
		UiTheme.TEXT)


func _draw_choice(choice: DockButton, count: int) -> void:
	var on := amount == count
	choice.draw_style_box(PageArt.flat(UiTheme.BUTTON if on else Color(UiTheme.BACKDROP, 0.9), 11.0),
		Rect2(Vector2(2.0, 0.0), choice.size - Vector2(4.0, 0.0)))
	PageArt.line(choice, "Max" if count == 0 else "x%d" % count, Rect2(Vector2.ZERO, choice.size), 16,
		Color.WHITE if on else UiTheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER)


# ------------------------------------------------------------------- the step

func go() -> void:
	AudioManager.click()
	if higher:
		var won := Hero.suns_due()
		host.ask("Transcend for %d Sun%s?" % [won, "" if won == 1 else "s"],
			["Comes along", "level %d and the tree" % Hero.level, "Suns and elders", "Stardust, looks, the clan" if Clan.founded else "Stardust and looks"],
			["Stays behind", "all Embers", "all guardians", "crowns, gold, gear"],
			"Transcend", "Not yet", _do_it)
		return
	host.ask("Ascend for %s Embers?" % Num.format(Hero.embers_for()),
		["Comes along", "level %d and the tree" % Hero.level, "Embers, guardians", "Stardust, looks, the clan" if Clan.founded else "Stardust and looks"],
		["Stays behind", "%d crown%s" % [Hero.crowns, "" if Hero.crowns == 1 else "s"], "%s gold" % Num.format(Hero.gold),
			"all his gear"],
		"Ascend", "Not yet", _do_it)


func _do_it() -> void:
	if higher:
		Hero.transcend()
	else:
		Hero.ascend()
	SaveManager.save_game()
	refresh()


## What he has, what he would get, and the button.
class Head:
	extends Control

	const TALL := 178.0

	var page: RebirthPage
	var _go: Button
	var _told: Array = []

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_PASS
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		custom_minimum_size = Vector2(0.0, TALL)
		_go = DockPage.button("Transcend" if page.higher else "Ascend", UiTheme.ACCENT, 130.0)
		_go.pressed.connect(page.go)
		add_child(_go)
		resized.connect(_lay)
		_lay()
		refresh()

	func _lay() -> void:
		_go.size = Vector2(130.0, 52.0)
		_go.position = Vector2(size.x - 142.0, TALL - 66.0)

	func refresh() -> void:
		var now := [Hero.embers, Hero.suns, Hero.deepest, Hero.embers_for(), Hero.suns_due()]
		_go.disabled = not (Hero.can_transcend() if page.higher else Hero.can_ascend())
		if now != _told:
			_told = now
			queue_redraw()

	func _draw() -> void:
		var accent := Color("#ffce4a") if page.higher else Color("#ff8a3c")
		draw_style_box(PageArt.block(UiTheme.PANEL_RAISED.lerp(accent, 0.14), accent, Color("#201819")),
			Rect2(Vector2.ZERO, size))
		TreeIcons.paint(self, "sun" if page.higher else "ember", Rect2(10.0, 6.0, 64.0, 64.0))
		var has := str(Hero.suns) if page.higher else Num.format(Hero.embers)
		var wide := PageArt.line(self, has, Rect2(80.0, 8.0, 150.0, 34.0), 30, accent.lightened(0.3))
		PageArt.line(self, "Suns" if page.higher else "Embers", Rect2(90.0 + wide, 12.0, 120.0, 28.0), 19, UiTheme.TEXT)
		PageArt.lines(self, ("Let go of Embers and guardians too, and the elders help him for ever." if page.higher
			else "Back to the first world, without crowns and gear, but not alone any more."),
			Rect2(80.0, 42.0, size.x - 92.0, 42.0), 14, UiTheme.TEXT_DIM)
		draw_rect(Rect2(14.0, 92.0, size.x - 28.0, 2.0), Color(accent, 0.35))
		var across := size.x - 168.0
		var lines := _lines()
		PageArt.line(self, lines[0], Rect2(14.0, 100.0, across, 30.0), 20 if not _go.disabled else 17,
			accent.lightened(0.3) if not _go.disabled else UiTheme.TEXT)
		PageArt.lines(self, lines[1], Rect2(14.0, 130.0, across, 40.0), 14, UiTheme.TEXT_DIM)

	func _lines() -> Array[String]:
		var stages := Hero.STAGES
		if page.higher:
			var from := int(Content.number("transcend_from", 400.0))
			if Hero.deepest < from:
				@warning_ignore("integer_division")
				return ["Opens after world %d" % (from / stages),
					"Finish %d worlds without ascending in between. You have %d." % [from / stages, Hero.deepest / stages]]
			if Hero.suns_due() <= 0:
				return ["No Suns yet", "Gather more Embers: every Sun takes more of them than the last."]
			return ["+%d Sun%s now" % [Hero.suns_due(), "" if Hero.suns_due() == 1 else "s"],
				"The more Embers he has ever had, the more Suns."]
		if not Hero.can_ascend():
			return ["Opens after world 1", "Beat the boss of stage 100. You have come to stage %d." % Hero.best_stage]
		@warning_ignore("integer_division")
		var next := (Hero.deepest / stages + 1) * stages
		@warning_ignore("integer_division")
		return ["+%s Embers now" % Num.format(Hero.embers_for()),
			"At the end of world %d it would be %s." % [next / stages, Num.format(Hero.embers_for(next))]]


## One guardian or elder.
class Card:
	extends Control

	const TALL := 92.0

	var page: RebirthPage
	var id: String = ""
	var data: Dictionary = {}
	var _buy: DockButton
	var _told: Array = []
	var _glow: float = 0.0
	var _deal: Dictionary = {}
	var _can: bool = false

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_PASS
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		custom_minimum_size = Vector2(0.0, TALL)
		_buy = DockButton.new()
		_buy.repeats = true
		_buy.mouse_filter = Control.MOUSE_FILTER_PASS
		_buy.draw.connect(_draw_buy)
		_buy.pushed.connect(_on_buy)
		add_child(_buy)
		resized.connect(_lay)
		_lay()
		set_process(false)

	func _lay() -> void:
		_buy.size = Vector2(112.0, 58.0)
		_buy.position = Vector2(size.x - 122.0, 14.0)

	func _process(delta: float) -> void:
		_glow = maxf(_glow - delta * 2.5, 0.0)
		queue_redraw()
		if _glow <= 0.0:
			set_process(false)

	func refresh() -> void:
		_deal = Hero.spirit_many(id, page.amount)
		if page.amount == 0 and int(_deal["count"]) == 0:
			_deal = Hero.spirit_many(id, 1)
		var purse := float(Hero.suns) if page.higher else Hero.embers
		_can = int(_deal["count"]) > 0 and float(_deal["cost"]) <= purse
		var now := [Hero.spirit_level(id), _deal, _can]
		if now == _told:
			return
		_told = now
		_buy.queue_redraw()
		queue_redraw()

	func _on_buy(_again: bool) -> void:
		if not _can or not Hero.raise_spirit(id, int(_deal["count"])):
			AudioManager.play("ui_hover", 0.5, 0.7)
			return
		AudioManager.play("purchase_2", 0.7)
		_glow = 1.0
		set_process(true)
		page.refresh()

	func _draw() -> void:
		var level := Hero.spirit_level(id)
		var colour := Color(String(data["colour"]))
		draw_style_box(PageArt.block(UiTheme.PANEL_RAISED if level > 0 else UiTheme.PANEL.lightened(0.03),
			UiTheme.PANEL_RAISED.lerp(colour, 0.85 if level > 0 else 0.30), Color("#201819")),
			Rect2(Vector2.ZERO, size))
		if _glow > 0.0:
			draw_style_box(PageArt.flat(Color(colour, 0.4 * _glow), 14.0), Rect2(Vector2.ZERO, size))
		PageArt.plate(self, TreeIcons.of(String(data["icon"])), Rect2(10.0, 12.0, 62.0, 62.0), colour)
		var across := size.x - 82.0 - 130.0
		PageArt.line(self, String(data["name"]), Rect2(82.0, 7.0, across, 24.0), 17, UiTheme.TEXT)
		PageArt.line(self, "Level %d" % level if level > 0 else "Waiting for him", Rect2(82.0, 29.0, across, 18.0), 13,
			colour.lightened(0.35) if level > 0 else UiTheme.TEXT_FAINT)
		var next := mini(level + maxi(int(_deal.get("count", 1)), 1), int(data.get("most", 1 << 30)))
		var words := StatWords.spirit(id, maxi(level, 0 if level > 0 else next))
		if level > 0 and next > level:
			words += ", then %s" % StatWords.spirit(id, next, true)
		PageArt.lines(self, words, Rect2(82.0, 47.0, across, 38.0), 14, UiTheme.TEXT_DIM)

	func _draw_buy() -> void:
		var full := Hero.spirit_level(id) >= int(data.get("most", 1 << 30))
		var face := UiTheme.ACCENT if _can else Color(UiTheme.BACKDROP, 0.9)
		_buy.face(face, face.lightened(0.28) if _can else UiTheme.BORDER, face.darkened(0.45), 12.0, 4.0)
		var ink := UiTheme.INK if _can else UiTheme.TEXT_DIM
		var sunk := 4.0 * _buy.sunk()
		if full:
			PageArt.line(_buy, "All there is", Rect2(4.0, sunk, _buy.size.x - 8.0, _buy.size.y - 6.0), 15, ink,
				HORIZONTAL_ALIGNMENT_CENTER)
			return
		PageArt.line(_buy, "+%d" % maxi(int(_deal.get("count", 1)), 1), Rect2(0.0, 4.0 + sunk, _buy.size.x, 20.0), 16,
			ink, HORIZONTAL_ALIGNMENT_CENTER)
		var price := Num.format(float(_deal.get("cost", 0.0)))
		var wide := PageArt.width(price, 16)
		var from := (_buy.size.x - wide - 24.0) * 0.5
		TreeIcons.paint(_buy, "sun" if page.higher else "ember", Rect2(from, 26.0 + sunk, 24.0, 24.0))
		PageArt.line(_buy, price, Rect2(from + 25.0, 28.0 + sunk, wide + 4.0, 20.0), 16, ink)
