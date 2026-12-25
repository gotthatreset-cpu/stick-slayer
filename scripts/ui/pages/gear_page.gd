class_name GearPage
extends DockPage
## Where his gold goes: three new pieces to choose from, the eight he wears to
## make better, and one button for whoever would rather not think about it.

const HEAD := 50.0
const TABS_TALL := 50.0
const AMOUNTS: Array[int] = [1, 10, 0]  ## 0 is as many as he can pay for.

var amount: int = 1
## 0 the gear, 1 the artifacts, once there are any.
var view: int = 0
var artifacts: ArtifactsPage
var _tabs: Array[DockButton] = []

var _meter: Meter
var _choices: Array[DockButton] = []
var _best: BestButton
var _offers: Array[OfferCard] = []
var _pieces: Dictionary = {}  # slot id -> PieceCard
var _scroll: ScrollContainer


func build() -> void:
	_meter = Meter.new()
	add_child(_meter)
	for i in AMOUNTS.size():
		var choice := DockButton.new()
		choice.pushed.connect(_choose.bind(AMOUNTS[i]).unbind(1))
		choice.draw.connect(_draw_choice.bind(choice, AMOUNTS[i]))
		add_child(choice)
		_choices.append(choice)
	_best = BestButton.new()
	_best.repeats = true
	_best.pushed.connect(_buy_best)
	add_child(_best)

	var column := list(HEAD + 6.0)
	_scroll = column.get_parent()
	var window := HBoxContainer.new()
	window.add_theme_constant_override("separation", 8)
	column.add_child(window)
	for i in 3:
		var card := OfferCard.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.pushed.connect(_buy_offer.bind(i).unbind(1))
		window.add_child(card)
		_offers.append(card)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	column.add_child(grid)
	for slot: Dictionary in Content.slots:
		var id := String(slot["id"])
		var piece := PieceCard.new()
		piece.slot = id
		piece.repeats = true
		piece.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		piece.pushed.connect(_buy_levels.bind(id).unbind(1))
		grid.add_child(piece)
		_pieces[id] = piece
	# The HUD's first steps point at these. They are never rebuilt.
	_offers[0].add_to_group("tip_gear")
	(_pieces[String(Content.slots[0]["id"])] as PieceCard).add_to_group("tip_level")
	foot(column)
	artifacts = ArtifactsPage.new()
	artifacts.host = host
	add_child(artifacts)
	artifacts.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	artifacts.offset_top = TABS_TALL
	artifacts.build()
	artifacts.built = true
	for i in 2:
		var tab := DockButton.new()
		tab.mouse_filter = Control.MOUSE_FILTER_STOP
		tab.draw.connect(_draw_tab.bind(tab, i))
		tab.pushed.connect(_on_view.bind(i).unbind(1))
		add_child(tab)
		_tabs.append(tab)
	resized.connect(_lay)
	EventBus.offers_changed.connect(_on_offers_changed)
	_lay()


func _exit_tree() -> void:
	if EventBus.offers_changed.is_connected(_on_offers_changed):
		EventBus.offers_changed.disconnect(_on_offers_changed)


func _lay() -> void:
	if _best == null:
		return
	var best := 152.0
	var each := 45.0
	var open := Unlocks.has("artifacts")
	var top := TABS_TALL if open else 0.0
	for i in _tabs.size():
		_tabs[i].visible = open
		_tabs[i].position = Vector2((size.x + 6.0) * 0.5 * i, 0.0)
		_tabs[i].size = Vector2((size.x + 6.0) * 0.5 - 6.0, TABS_TALL - 8.0)
	if not open:
		view = 0
	for one: Control in [_best, _meter, _scroll] + _choices:
		one.visible = view == 0
	artifacts.visible = view == 1
	_scroll.offset_top = top + HEAD + 6.0
	_best.position = Vector2(size.x - best, top)
	_best.size = Vector2(best, HEAD)
	for i in _choices.size():
		_choices[i].size = Vector2(each, HEAD - 2.0)
		_choices[i].position = Vector2(size.x - best - 8.0 - each * (3 - i), top)
	_meter.position = Vector2(2.0, top)
	_meter.size = Vector2(size.x - best - each * 3.0 - 18.0, HEAD)


func _on_view(which: int) -> void:
	AudioManager.click()
	look_at_view(which)


func look_at_view(which: int) -> void:
	view = which
	if which == 1:
		Hero.counters["seen_artifacts"] = 1.0
	_lay()
	refresh()


## He has enough for the next one, and has not been told.
static func could_make() -> bool:
	if Hero.artifacts.size() >= Content.artifacts.size() or not Unlocks.has("artifacts"):
		return false
	for data: Dictionary in Content.artifacts:
		if not Hero.artifacts.has(data["id"]):
			return Hero.shards >= Hero.artifact_cost(data["id"])
	return false


func _draw_tab(tab: DockButton, which: int) -> void:
	var on := view == which
	tab.draw_style_box(PageArt.flat(UiTheme.BUTTON if on else Color(UiTheme.BACKDROP, 0.85), 12.0,
		UiTheme.BORDER_BRIGHT if on else UiTheme.BORDER, 2), Rect2(Vector2.ZERO, tab.size))
	var words: String = ["Gear", "Artifacts"][which]
	var from := (tab.size.x - PageArt.width(words, 16) - 30.0) * 0.5
	TreeIcons.paint(tab, ["tab_gear", "shard"][which], Rect2(from - 4.0, tab.size.y * 0.5 - 14.0, 28.0, 28.0))
	PageArt.line(tab, words, Rect2(from + 28.0, 0.0, tab.size.x - from - 30.0, tab.size.y), 16,
		Color.WHITE if on else UiTheme.TEXT_DIM)
	if which == 1 and could_make():
		tab.draw_circle(Vector2(tab.size.x - 9.0, 9.0), 6.0, UiTheme.ACCENT, true, -1.0, true)


func refresh() -> void:
	if _tabs[0].visible != Unlocks.has("artifacts"):
		_lay()
	for tab: DockButton in _tabs:
		tab.queue_redraw()
	if view == 1:
		artifacts.refresh()
		return
	_meter.aim(Hero.damage_per_second())
	var price := Hero.offer_cost()
	var best := GearSums.best_offer()
	for i in _offers.size():
		_offers[i].show_offer(Hero.offers[i] if i < Hero.offers.size() else {}, price, i == best)
	for id: String in _pieces:
		(_pieces[id] as PieceCard).show_piece(amount)
	_best.show_best(GearSums.best_level())


func _on_offers_changed() -> void:
	dirty = true


# ------------------------------------------------------------------- buying

func _choose(count: int) -> void:
	AudioManager.click()
	amount = count
	for choice: DockButton in _choices:
		choice.queue_redraw()
	refresh()


func _buy_offer(index: int) -> void:
	if index >= Hero.offers.size():
		return
	var item: Dictionary = Hero.offers[index]
	if not Hero.buy_offer(index):
		_refuse(_offers[index])
		return
	AudioManager.play("purchase_2", 0.8)
	_meter.jump()
	refresh()
	for card: OfferCard in _offers:
		card.arrive()
	var piece: PieceCard = _pieces[String(item["slot"])]
	piece.celebrate()
	# Let him see where it went.
	_scroll.ensure_control_visible.call_deferred(piece)


func _buy_levels(id: String) -> void:
	var count := amount
	if not Hero.level_gear(id, count):
		_refuse(_pieces[id])
		return
	_meter.jump()
	(_pieces[id] as PieceCard).celebrate()
	refresh()


func _buy_best(_again: bool) -> void:
	var done := 0
	var last := ""
	while done < (amount if amount > 0 else 400):
		var id := GearSums.best_level()
		if id.is_empty() or not Hero.level_gear(id):
			break
		last = id
		done += 1
	if done == 0:
		_refuse(_best)
		return
	_meter.jump()
	(_pieces[last] as PieceCard).celebrate()
	refresh()


## Not enough gold: it shakes its head.
func _refuse(card: Control) -> void:
	if card.has_meta("shaking"):
		return
	card.set_meta("shaking", true)
	AudioManager.play("ui_hover", 0.5, 0.7)
	var at := card.position.x
	var shake := card.create_tween()
	for k: float in [5.0, -4.0, 3.0, 0.0]:
		shake.tween_property(card, "position:x", at + k, 0.04)
	shake.tween_callback(card.remove_meta.bind("shaking"))


func _draw_choice(choice: DockButton, count: int) -> void:
	var on := amount == count
	var first := count == AMOUNTS[0]
	var last := count == AMOUNTS[-1]
	var rect := Rect2(Vector2.ZERO, choice.size)
	choice.draw_style_box(PageArt.flat(Color(UiTheme.BACKDROP, 0.9), 12.0 if first or last else 0.0), rect)
	if first:
		choice.draw_rect(Rect2(20.0, 0.0, rect.size.x - 20.0, rect.size.y), Color(UiTheme.BACKDROP, 0.9))
	elif last:
		choice.draw_rect(Rect2(0.0, 0.0, rect.size.x - 20.0, rect.size.y), Color(UiTheme.BACKDROP, 0.9))
	if on:
		choice.draw_style_box(PageArt.block(UiTheme.BUTTON, UiTheme.BUTTON.lightened(0.28),
			UiTheme.BUTTON.darkened(0.42), 10.0, 4.0), rect.grow(-3.0))
	PageArt.line(choice, "Max" if count == 0 else "x%d" % count,
		Rect2(0.0, 0.0, rect.size.x, rect.size.y - (4.0 if on else 2.0)), 16,
		Color.WHITE if on else UiTheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER)


# --------------------------------------------------------------- his strength

## Damage a second, counting up to what it is, and how much the last thing he
## bought was worth.
class Meter:
	extends Control

	var _shown: float = 0.0
	var _want: float = 0.0
	var _from: float = 0.0
	var _news: float = 0.0  # seconds left of showing the gain

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func aim(amount: float) -> void:
		if is_equal_approx(amount, _want):
			return
		_want = amount
		if _shown <= 0.0:
			_shown = amount
		set_process(true)
		queue_redraw()

	## He has bought something: from here on, tell him what it did.
	func jump() -> void:
		if _news <= 0.0:
			_from = _want
		_news = 2.2
		set_process(true)

	func _process(delta: float) -> void:
		_news = maxf(_news - delta, 0.0)
		# In steps of the number's own size, so that it climbs as fast when it
		# has twenty noughts.
		_shown = _want if absf(_want - _shown) < _want * 0.002 \
			else lerpf(_shown, _want, 1.0 - exp(-delta * 9.0))
		queue_redraw()
		if _news <= 0.0 and _shown == _want:
			set_process(false)

	func _draw() -> void:
		PageArt.line(self, Num.format(_shown), Rect2(0.0, 0.0, size.x, 28.0), 23, UiTheme.TEXT)
		if _news > 0.0 and _from > 0.0 and _want > _from * 1.0005:
			PageArt.line(self, StatWords.change(_want / _from),
				Rect2(0.0, 27.0, size.x, 18.0), 14, Color(UiTheme.GOOD, minf(_news * 2.0, 1.0)))
		else:
			PageArt.line(self, "damage a second", Rect2(0.0, 27.0, size.x, 18.0), 13,
				UiTheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, false)


class BestButton:
	extends DockButton

	var _slot: String = ""

	func show_best(slot: String) -> void:
		_slot = slot
		tell([slot])

	func _draw() -> void:
		var ready := not _slot.is_empty()
		var colour := UiTheme.ACCENT if ready else Color("#3f3234")
		var room := face(colour, colour.lightened(0.35) if ready else colour,
			UiTheme.ACCENT_DIM.darkened(0.15) if ready else Color("#322729"))
		TreeIcons.paint(self, "anvil", Rect2(8.0, room.position.y + 4.0, 38.0, 38.0),
			Color.WHITE if ready else Color(0.61, 0.58, 0.54))
		var at := Rect2(50.0, room.position.y + 3.0, size.x - 56.0, 22.0)
		PageArt.line(self, "Best buy", at, 17, UiTheme.INK if ready else UiTheme.TEXT_FAINT)
		at.position.y += 19.0
		at.size.y = 18.0
		PageArt.line(self, String(Content.slot(_slot)["name"]) if ready else "save up a little",
			at, 13, UiTheme.INK.lightened(0.12) if ready else UiTheme.TEXT_FAINT)


# ------------------------------------------------------------- the new pieces

class OfferCard:
	extends DockButton

	const TALL := 170.0

	var _item: Dictionary = {}
	var _price: float = 0.0
	var _ready: bool = false
	var _best: bool = false
	var _ratio: float = 1.0
	var _glow: float = 0.0

	func _init() -> void:
		super()
		custom_minimum_size = Vector2(0.0, TALL)

	func show_offer(item: Dictionary, price: float, best: bool) -> void:
		_item = item
		_price = price
		_best = best
		_ready = not item.is_empty() and Hero.gold >= price
		_ratio = GearSums.ratio_with(String(item["slot"]), item) if not item.is_empty() else 1.0
		var share := PricePill.share_of(Hero.gold, price)
		tell([item.get("name", ""), item.get("rank", 0), item.get("bonus", ""), price, best,
			_ready, snappedf(_ratio, 0.01), roundi(share * 100.0)])

	## The window has been filled again.
	func arrive() -> void:
		scale = Vector2(0.86, 0.86)
		pivot_offset = size * 0.5
		create_tween().tween_property(self, "scale", Vector2.ONE, 0.35) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	func _draw() -> void:
		if _item.is_empty():
			return
		var slot := String(_item["slot"])
		var accent := PageArt.slot_colour(slot)
		var colour := UiTheme.PANEL_RAISED.lerp(accent, 0.10) if _ready else UiTheme.PANEL.lightened(0.03)
		var rim := UiTheme.ACCENT_GLOW if _ready else UiTheme.PANEL_RAISED.lerp(accent, 0.4)
		if _ready:
			draw_style_box(PageArt.flat(Color(UiTheme.ACCENT, 0.9), 16.0), Rect2(Vector2.ZERO, size))
			draw_style_box(PageArt.block(colour, colour.lightened(0.12), UiTheme.ACCENT_DIM.darkened(0.3),
				13.0, 5.0, sunk()), Rect2(Vector2.ZERO, size).grow(-3.0))
		else:
			face(colour, rim, Color("#201819"))
		var down := 5.0 * sunk()
		var wide := size.x
		var dim := 1.0 if _ready else 0.82
		var tint := Color(dim, dim, dim)
		PageArt.line(self, String(Content.slot(slot)["name"]).to_upper(),
			Rect2(9.0, 7.0 + down, wide - 18.0, 15.0), 12, accent.lightened(0.15) * tint,
			HORIZONTAL_ALIGNMENT_LEFT)
		if _ready:
			PageArt.tag(self, "NEW", Vector2(wide - 7.0, 7.0 + down), 11, UiTheme.ACCENT, UiTheme.INK, true)
		var across := 52.0
		PageArt.plate(self, PageArt.gear(slot, int(_item.get("look", 0))),
			Rect2((wide - across) * 0.5, 24.0 + down, across, across), accent, tint)
		PageArt.line(self, String(_item["name"]), Rect2(7.0, 79.0 + down, wide - 14.0, 19.0), 15,
			UiTheme.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
		PageArt.line(self, StatWords.change(_ratio), Rect2(6.0, 97.0 + down, wide - 12.0, 19.0), 15,
			UiTheme.GOOD if _ratio > 1.0 else UiTheme.BAD, HORIZONTAL_ALIGNMENT_CENTER)
		PageArt.line(self, StatWords.bonus(String(_item.get("bonus", "")), float(_item.get("amount", 0.0))),
			Rect2(6.0, 114.0 + down, wide - 12.0, 17.0), 13, UiTheme.COLD, HORIZONTAL_ALIGNMENT_CENTER, false, 10)
		var pill := Rect2(10.0, size.y - 37.0 + down, wide - 20.0, 26.0)
		if _price <= 0.0:
			PricePill.paint(self, pill, "Free", "", 1.0)
		else:
			PricePill.paint(self, pill, Num.format(_price), "gold", PricePill.share_of(Hero.gold, _price))


# ------------------------------------------------------------- what he wears

class PieceCard:
	extends DockButton

	const TALL := 122.0
	const TALL_EMPTY := 70.0

	var slot: String = ""
	var _count: int = 1
	var _cost: float = 0.0
	var _ready: bool = false
	var _gives: float = 0.0
	var _hits: float = 0.0
	var _flash: float = 0.0

	func _init() -> void:
		super()
		custom_minimum_size = Vector2(0.0, TALL)

	func show_piece(amount: int) -> void:
		var item: Dictionary = Hero.gear.get(slot, {})
		custom_minimum_size.y = TALL_EMPTY if item.is_empty() else TALL
		if item.is_empty():
			tell([slot])
			return
		var deal := Hero.level_many(slot, amount)
		_count = int(deal["count"])
		_cost = float(deal["cost"])
		if _count <= 0:
			_count = 1
			_cost = Hero.level_cost(slot)
		_ready = Hero.gold >= _cost
		var mult := Hero.stat("damage")
		_gives = GearSums.levels_give(slot, _count) * mult
		_hits = Hero.item_damage(item) * mult
		tell([item["name"], item["level"], item.get("rank", 0), Num.format(_hits), Num.format(_gives), _count,
			_ready, roundi(PricePill.share_of(Hero.gold, _cost) * 90.0)])

	func celebrate() -> void:
		_flash = 1.0
		create_tween().tween_method(_fade, 1.0, 0.0, 0.5)
		UiTheme.pop(self, 0.05)

	func _fade(amount: float) -> void:
		_flash = amount
		queue_redraw()

	func _draw() -> void:
		var accent := PageArt.slot_colour(slot)
		var item: Dictionary = Hero.gear.get(slot, {})
		if item.is_empty():
			draw_style_box(PageArt.flat(Color(UiTheme.BACKDROP, 0.45), 14.0, Color(accent, 0.22), 2),
				Rect2(Vector2.ZERO, size))
			PageArt.picture(self, PageArt.no_gear(slot), Rect2(14.0, size.y * 0.5 - 27.0, 54.0, 54.0),
				Color(0.52, 0.41, 0.43, 0.75))
			PageArt.line(self, String(Content.slot(slot)["name"]),
				Rect2(80.0, size.y * 0.5 - 22.0, size.x - 90.0, 22.0), 16, UiTheme.TEXT_DIM)
			PageArt.line(self, "nothing yet", Rect2(80.0, size.y * 0.5 - 1.0, size.x - 90.0, 18.0), 13,
				UiTheme.TEXT_FAINT, HORIZONTAL_ALIGNMENT_LEFT, false)
			return
		var colour := UiTheme.PANEL_RAISED if _ready else UiTheme.PANEL.lightened(0.04)
		if _flash > 0.0:
			colour = colour.lerp(accent, snappedf(_flash * 0.45, 0.05))
		var room := face(colour, colour.lerp(accent.lightened(0.2), 0.85 if _ready else 0.25),
			accent.darkened(0.55) if _ready else Color("#201819"))
		var down := room.position.y
		var level := int(item["level"])
		PageArt.plate(self, PageArt.gear(slot, int(item.get("look", 0))),
			Rect2(9.0, 9.0 + down, 52.0, 52.0), accent)
		var at := 69.0
		var chip := PageArt.width("Lv %d" % level, 13) + 2.0
		PageArt.line(self, "Lv %d" % level, Rect2(size.x - chip - 10.0, 9.0 + down, chip + 2.0, 18.0), 13,
			accent.lightened(0.25))
		PageArt.line(self, String(item["name"]), Rect2(at, 8.0 + down, size.x - at - chip - 16.0, 20.0), 15,
			UiTheme.TEXT, HORIZONTAL_ALIGNMENT_LEFT, true, 11)
		PageArt.line(self, Num.format(_hits) + " damage", Rect2(at, 27.0 + down, size.x - at - 10.0, 18.0),
			14, UiTheme.TEXT_DIM)
		PageArt.line(self, StatWords.bonus(String(item.get("bonus", "")), float(item.get("amount", 0.0))),
			Rect2(at, 44.0 + down, size.x - at - 10.0, 18.0), 13, UiTheme.COLD,
			HORIZONTAL_ALIGNMENT_LEFT, false, 11)
		# How far it is to the next level that multiplies.
		@warning_ignore("integer_division")
		var jump := "%s at %d" % [StatWords.times(Content.number("tenth_level", 2.0)).trim_suffix("0"),
			(level / 10 + 1) * 10]
		var words := PageArt.width(jump, 12) + 4.0
		LevelPips.paint(self, Rect2(10.0, 69.0 + down, size.x - words - 26.0, 7.0), level % 10, 10,
			accent, _flash)
		PageArt.line(self, jump, Rect2(size.x - words - 8.0, 64.0 + down, words, 16.0), 12,
			accent.lightened(0.25))
		# What he gets, and what it costs.
		var pill := minf(size.x * 0.46, 112.0)
		PricePill.paint(self, Rect2(size.x - pill - 9.0, 83.0 + down, pill, 26.0), Num.format(_cost),
			"gold", PricePill.share_of(Hero.gold, _cost))
		var gain := Rect2(10.0, 83.0 + down, size.x - pill - 27.0, 26.0)
		if _count > 1:
			var lead := PageArt.width("%d lv " % _count, 13)
			PageArt.line(self, "%d lv" % _count, gain, 13, UiTheme.TEXT_DIM)
			gain = gain.grow_individual(-lead, 0.0, 0.0, 0.0)
		PageArt.line(self, "+" + Num.format(_gives), gain, 16,
			UiTheme.GOOD if _ready else UiTheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, true, 11)
