class_name TrialsPage
extends DockPage
## The challenges, and the medals he has. Lies in WorldsPage, as one of its views.

var _head: Control
var _cards: Array[Card] = []


func build() -> void:
	var column := list()
	_head = Control.new()
	_head.custom_minimum_size = Vector2(0.0, 62.0)
	_head.mouse_filter = Control.MOUSE_FILTER_PASS
	_head.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_head.draw.connect(_draw_head)
	column.add_child(_head)
	for data: Dictionary in Content.trials:
		var card := Card.new()
		card.data = data
		card.page = self
		column.add_child(card)
		_cards.append(card)
	foot(column)


func refresh() -> void:
	_head.queue_redraw()
	for card: Card in _cards:
		card.refresh()


func begin(id: String) -> void:
	var battle := get_tree().get_first_node_in_group("battle") as Battle
	if battle == null:
		return
	AudioManager.play("chime_good", 0.8)
	battle.start_trial(id)
	if not host.full and size.x >= host.get_viewport().get_visible_rect().size.x * 0.9:
		host.close()  # Upright it would take half of the fight.


func _draw_head() -> void:
	_head.draw_style_box(PageArt.flat(Color(UiTheme.BACKDROP, 0.7), 14.0), Rect2(Vector2.ZERO, _head.size))
	PathIcons.paint(_head, "trial", Rect2(8.0, 9.0, 44.0, 44.0))
	var many := Hero.medal_count()
	PageArt.lines(_head, "As tough as he is strong, so it is skill that counts. Every medal is worth shards and 1%% more damage for good. "
		% [] + ("He has %d." % many if many > 0 else ""), Rect2(62.0, 4.0, _head.size.x - 72.0, 54.0), 14,
		UiTheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, false, true)


static func roman(number: int) -> String:
	var words := ""
	for one: Array in [[10, "X"], [9, "IX"], [5, "V"], [4, "IV"], [1, "I"]]:
		while number >= int(one[0]):
			words += String(one[1])
			number -= int(one[0])
	return words


class Card:
	extends Control

	const TALL := 106.0

	var data: Dictionary = {}
	var page: TrialsPage
	var _go: Button
	var _told: Array = []

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_PASS
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		custom_minimum_size = Vector2(0.0, TALL)
		_go = DockPage.button("Begin", UiTheme.ACCENT, 92.0)
		_go.pressed.connect(func() -> void: page.begin(String(data["id"])))
		add_child(_go)
		resized.connect(_lay)
		_lay()

	func _lay() -> void:
		_go.size = Vector2(92.0, 48.0)
		_go.position = Vector2(size.x - 104.0, 9.0)

	func refresh() -> void:
		var now := [int(Hero.medals.get(data["id"], 0))]
		if now != _told:
			_told = now
			queue_redraw()

	func _draw() -> void:
		var id := String(data["id"])
		var colour := Color(String(data["colour"]))
		draw_style_box(PageArt.block(UiTheme.PANEL_RAISED, UiTheme.PANEL_RAISED.lerp(colour, 0.8), Color("#201819")),
			Rect2(Vector2.ZERO, size))
		PageArt.plate(self, TreeIcons.of(String(data["icon"])), Rect2(10.0, 9.0, 56.0, 56.0), colour)
		var rank := Trial.rank_of(id)
		var across := size.x - 76.0 - 112.0
		var wide := PageArt.line(self, String(data["name"]), Rect2(76.0, 7.0, across, 24.0), 18, UiTheme.TEXT)
		if rank > 0:
			PageArt.tag(self, TrialsPage.roman(rank + 1), Vector2(84.0 + wide, 9.0), 13, colour, UiTheme.INK)
		PageArt.lines(self, String(data["words"]), Rect2(76.0, 31.0, across, 36.0), 14, UiTheme.TEXT_DIM)
		# What each medal takes at this rank; those he has are bright.
		var has := Trial.has_at(id)
		var x := 14.0
		var each := (size.x - 28.0) / 3.0
		for m in 3:
			PathIcons.paint(self, "medal_%d" % (m + 1), Rect2(x, 69.0, 27.0, 27.0),
				Color.WHITE if m < has else Color(0.62, 0.58, 0.58))
			var needs := Trial.needs(data, m + 1)
			PageArt.line(self, "%d seconds" % needs if data["goal"] == "time" else "%d slain" % needs,
				Rect2(x + 31.0, 71.0, each - 34.0, 22.0), 14, UiTheme.GOOD if m < has else UiTheme.TEXT_DIM)
			x += each
