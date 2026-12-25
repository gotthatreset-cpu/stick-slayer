class_name ArtifactsPage
extends DockPage
## What he has made of the shards that bosses leave: twelve artifacts, three of
## which he can wear. Lies in GearPage, as its second view.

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
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	column.add_child(grid)
	for data: Dictionary in Content.artifacts:
		var card := Card.new()
		card.id = String(data["id"])
		card.page = self
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(card)
		_cards.append(card)
	foot(column)


func refresh() -> void:
	_head.queue_redraw()
	for card: Card in _cards:
		card.refresh()


func _draw_head() -> void:
	_head.draw_style_box(PageArt.flat(Color(UiTheme.BACKDROP, 0.7), 14.0), Rect2(Vector2.ZERO, _head.size))
	PathIcons.paint(_head, "shard", Rect2(8.0, 9.0, 44.0, 44.0))
	var wide := PageArt.line(_head, str(Hero.shards), Rect2(56.0, 6.0, 110.0, 50.0), 28, UiTheme.ACCENT)
	var from := 70.0 + wide
	PageArt.lines(_head, "Shards, from bosses he beats for the first time in a world, and from challenges. He wears %d of %d; "
		% [Hero.worn.size(), Hero.most_worn()] + "all of it stays with him for good.",
		Rect2(from, 4.0, _head.size.x - from - 10.0, 54.0), 14, UiTheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, false, true)


class Card:
	extends Control

	const TALL := 118.0

	var id: String = ""
	var page: ArtifactsPage
	var _raise: Button
	var _wear: Button
	var _told: Array = []

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_PASS
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		custom_minimum_size = Vector2(0.0, TALL)
		_raise = DockPage.button("", UiTheme.ACCENT)
		_raise.pressed.connect(func() -> void:
			if Hero.raise_artifact(id):
				AudioManager.play("purchase_2", 0.8)
				UiTheme.pop(self, 0.05)
			page.refresh())
		_wear = DockPage.button("Wear", UiTheme.BUTTON)
		_wear.pressed.connect(func() -> void:
			AudioManager.click()
			Hero.wear_artifact(id)
			page.refresh())
		for one: Button in [_raise, _wear]:
			one.clip_text = true
			one.add_theme_font_size_override("font_size", 15)
			add_child(one)
		resized.connect(_lay)
		_lay()

	func _lay() -> void:
		var made := Hero.artifacts.has(id)
		var half := (size.x - 26.0) * (0.44 if made else 0.0)
		_wear.size = Vector2(half, 44.0)
		_wear.position = Vector2(10.0, TALL - 54.0)
		_raise.position = Vector2(10.0 + (half + 6.0 if made else 0.0), TALL - 54.0)
		_raise.size = Vector2(size.x - 10.0 - _raise.position.x, 44.0)

	func refresh() -> void:
		var level := int(Hero.artifacts.get(id, 0))
		var cost := Hero.artifact_cost(id)
		var now := [level, cost, Hero.shards >= cost, Hero.worn.has(id), Hero.worn.size()]
		if now == _told:
			return
		_told = now
		_wear.visible = level > 0
		_wear.text = "Take off" if now[3] else "Wear"
		UiTheme.tint(_wear, UiTheme.BUTTON if now[3] else UiTheme.GOOD.darkened(0.35), 6.0, 6.0)
		_raise.text = "At its best" if is_inf(cost) else ("Make: %d" if level == 0 else "Better: %d") % cost
		_raise.disabled = not now[2]
		_lay()
		queue_redraw()

	func _draw() -> void:
		var data := Content.artifact(id)
		var level := int(Hero.artifacts.get(id, 0))
		var on := Hero.worn.has(id)
		var colour := Color(String(data["colour"]))
		draw_style_box(PageArt.block(UiTheme.PANEL_RAISED.lerp(colour, 0.12) if level > 0 else UiTheme.PANEL.lightened(0.03),
			UiTheme.ACCENT if on else colour.darkened(0.2 if level > 0 else 0.55), Color("#201819")), Rect2(Vector2.ZERO, size))
		PageArt.plate(self, PathIcons.of("art_" + id), Rect2(8.0, 8.0, 50.0, 50.0), colour,
			Color.WHITE if level > 0 else Color(0.6, 0.55, 0.55))
		var across := size.x - 74.0
		PageArt.line(self, String(data["name"]) + ("  %d" % level if level > 0 else ""), Rect2(66.0, 6.0, across, 22.0), 16,
			UiTheme.TEXT if level > 0 else UiTheme.TEXT_DIM)
		PageArt.lines(self, StatWords.artifact(id, maxi(level, 1)), Rect2(66.0, 27.0, across, 34.0), 14,
			UiTheme.ACCENT_GLOW if on else UiTheme.TEXT_DIM)
