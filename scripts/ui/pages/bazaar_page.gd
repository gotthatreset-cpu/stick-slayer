class_name BazaarPage
extends DockPage
## What Stardust buys besides looks. There is nothing here to pay real money
## for, nothing on sale until midnight, and nothing he has to have.

const ICONS := {
	"gold_potion": "gold_potion", "xp_potion": "xp_potion", "hourglass": "btime",
	"chests": "chest", "forget": "forget", "cog": "autopilot",
}
const COLOURS := {
	"gold_potion": Color("#ffc23d"), "xp_potion": Color("#8f7bff"), "hourglass": Color("#ff8a3c"),
	"chests": Color("#d99a5a"), "forget": Color("#4fc9b8"), "cog": Color("#ada8c1"),
}

var _purse: Control
var _goods: Dictionary = {}  # id -> Good
var _had: int = -1


func build() -> void:
	var column := list()
	_purse = Control.new()
	_purse.custom_minimum_size = Vector2(0.0, 62.0)
	_purse.mouse_filter = Control.MOUSE_FILTER_PASS
	_purse.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_purse.draw.connect(_draw_purse)
	column.add_child(_purse)
	for data: Dictionary in Content.bazaar:
		var good := Good.new()
		good.data = data
		good.pushed.connect(_on_good.bind(String(data["id"])).unbind(1))
		column.add_child(good)
		_goods[String(data["id"])] = good
	var note := Control.new()
	note.custom_minimum_size = Vector2(0.0, 46.0)
	note.mouse_filter = Control.MOUSE_FILTER_PASS
	note.draw.connect(func() -> void:
		PageArt.lines(note, "Stardust cannot be bought. There is plenty of it lying about out there.",
			Rect2(Vector2(10.0, 4.0), note.size - Vector2(20.0, 4.0)), 14, UiTheme.TEXT_FAINT,
			HORIZONTAL_ALIGNMENT_CENTER))
	column.add_child(note)
	foot(column)


func _process(_delta: float) -> void:
	# Brews run out by themselves.
	if is_visible_in_tree() and not Hero.potions.is_empty():
		dirty = true


func refresh() -> void:
	if Hero.stardust != _had:
		_had = Hero.stardust
		_purse.queue_redraw()
	for id: String in _goods:
		(_goods[id] as Good).refresh()
		(_goods[id] as Good).visible = id != "cog" or Hero.has_autopilot()


func _draw_purse() -> void:
	_purse.draw_style_box(PageArt.flat(Color(UiTheme.BACKDROP, 0.7), 14.0), Rect2(Vector2.ZERO, _purse.size))
	UiIcons.paint(_purse, "stardust", Rect2(10.0, 8.0, 46.0, 46.0))
	var wide := PageArt.line(_purse, Num.format(Hero.stardust), Rect2(62.0, 6.0, 120.0, 50.0), 30,
		UiTheme.STARDUST.lightened(0.2))
	PageArt.lines(_purse, "Stardust. Every boss has some the first time it falls, and deeds pay in it.",
		Rect2(78.0 + wide, 6.0, _purse.size.x - 90.0 - wide, 50.0), 14, UiTheme.TEXT_DIM,
		HORIZONTAL_ALIGNMENT_LEFT, false, true)


func _on_good(id: String) -> void:
	var good: Good = _goods[id]
	if not good.can_have():
		AudioManager.play("ui_hover", 0.5, 0.7)
		return
	if id == "forget":
		var spent := Hero.spent_on_paths()
		for one: String in Hero.nodes:
			spent += 0 if one.begins_with("pa_") else int(Hero.nodes[one])
		var way := String(Content.path(Hero.path).get("name", ""))
		host.ask("Forget everything?",
			["You get back", "%d skill points" % spent, "to spend again"],
			["You lose", "all %d nodes" % Hero.nodes.size(), "and the skills in them" if way.is_empty() else "and he is no %s any more" % way],
			"Drink it", "Better not", _buy.bind(id))
		return
	_buy(id)


func _buy(id: String) -> void:
	if not Hero.buy_good(id):
		return
	AudioManager.play("purchase_3", 0.8)
	UiTheme.pop(_goods[id], 0.05)
	refresh()


class Good:
	extends DockButton

	const TALL := 92.0

	var data: Dictionary = {}

	func _ready() -> void:
		custom_minimum_size = Vector2(0.0, TALL)

	func can_have() -> bool:
		if Hero.stardust < Hero.good_cost(data):
			return false
		match String(data["id"]):
			"forget":
				return not Hero.nodes.is_empty()
			"hourglass":
				return Hero.income()[0] > 0.0
			"cog":
				return Hero.has_autopilot() and not _enough()
		return true

	## Points for everything in the Automator's tree, without this one.
	func _enough() -> bool:
		return Automator.points_ever() + Automator.gifts.size() >= Content.automator["nodes"].size()

	## What it would do, or how long it is still at it.
	func _now() -> String:
		match String(data["id"]):
			"gold_potion", "xp_potion":
				var left := float(Hero.potions.get(data["id"], 0.0))
				if left > 0.0:
					return "Working: %s left" % StatWords.time_left(left)
			"hourglass":
				var rate := Hero.income(float(data["hours"]) * 3600.0)
				if rate[0] <= 0.0:
					return "Fight a little first."
				return "Now: %s gold, %s experience" % [Num.format(rate[0]), Num.format(rate[1])]
			"chests":
				if Hero.chest_party > 0:
					return "%d chests still to come" % Hero.chest_party
			"forget":
				if Hero.nodes.is_empty():
					return "Nothing to forget yet."
			"cog":
				if not Hero.has_autopilot():
					return "He has to learn the Automator first."
				if _enough():
					return "He has all he needs."
				return "%d to spend now" % Automator.points() if Automator.points() > 0 else ""
		return ""

	func refresh() -> void:
		tell([_now(), can_have(), mini(Hero.stardust, Hero.good_cost(data))])

	func _draw() -> void:
		var id := String(data["id"])
		var accent: Color = COLOURS.get(id, UiTheme.STARDUST)
		var ready := can_have()
		var working := float(Hero.potions.get(id, 0.0)) > 0.0 or (id == "chests" and Hero.chest_party > 0)
		var room := face(UiTheme.PANEL_RAISED if ready else UiTheme.PANEL.lightened(0.03),
			UiTheme.GOOD if working else UiTheme.PANEL_RAISED.lerp(accent, 0.8 if ready else 0.3),
			Color("#201819"))
		var down := room.position.y
		PageArt.plate(self, TreeIcons.of(ICONS.get(id, "gold_potion")), Rect2(10.0, 13.0 + down, 60.0, 60.0), accent)
		var across := size.x - 80.0 - 110.0
		PageArt.line(self, String(data["name"]), Rect2(80.0, 9.0 + down, across, 24.0), 18, UiTheme.TEXT)
		var more := _now()
		PageArt.lines(self, String(data["blurb"]), Rect2(80.0, 33.0 + down, across, 22.0 if not more.is_empty() else 44.0),
			15, UiTheme.TEXT_DIM)
		PageArt.line(self, more, Rect2(80.0, 57.0 + down, across, 20.0), 14,
			UiTheme.GOOD if working else accent.lightened(0.3))
		PricePill.paint(self, Rect2(size.x - 102.0, 27.0 + down, 90.0, 32.0), str(Hero.good_cost(data)), "stardust",
			PricePill.share_of(Hero.stardust, float(Hero.good_cost(data))) if ready or Hero.stardust < Hero.good_cost(data) else 0.0)
