class_name ClanRow
extends Control
## One card on the clan's page. It is told everything it shows, as a Dictionary:
##
##   icon, colour, title             always
##   sub, words                      smaller lines under it
##   bar, bar_words                  0 to 1, instead of the words if there is no room
##   act, price, coins, can, do      the button, `do` is called with whether it is held
##   repeats                         holding the button goes on
##   aside, aside_do                 a small second button
##   big                             a taller card, with room for bar and words both

const TALL := 88.0
const BIG := 118.0

var _what: Dictionary = {}
var _told: Array = []
var _act: DockButton
var _aside: DockButton


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	custom_minimum_size = Vector2(0.0, TALL)
	_act = DockButton.new()
	_act.mouse_filter = Control.MOUSE_FILTER_PASS
	_act.draw.connect(_draw_act)
	_act.pushed.connect(func(again: bool) -> void:
		if _what.has("do"):
			(_what["do"] as Callable).call(again))
	add_child(_act)
	_aside = DockButton.new()
	_aside.mouse_filter = Control.MOUSE_FILTER_PASS
	_aside.draw.connect(_draw_aside)
	_aside.pushed.connect(func(_again: bool) -> void:
		if _what.has("aside_do"):
			(_what["aside_do"] as Callable).call())
	add_child(_aside)
	resized.connect(_lay)


func tell(what: Dictionary) -> void:
	_what = what
	var now: Array = []
	for key: String in what:
		if not what[key] is Callable:
			now.append(what[key])
	if now == _told:
		return
	_told = now
	custom_minimum_size.y = BIG if what.get("big", false) else TALL
	_act.visible = not String(what.get("act", "")).is_empty()
	_act.repeats = bool(what.get("repeats", false))
	_aside.visible = not String(what.get("aside", "")).is_empty()
	_lay()
	queue_redraw()
	_act.queue_redraw()
	_aside.queue_redraw()


func _lay() -> void:
	_act.size = Vector2(118.0, 56.0)
	_act.position = Vector2(size.x - 128.0, (custom_minimum_size.y - 5.0 - 56.0) * 0.5)
	_aside.size = Vector2(52.0, 30.0)
	_aside.position = Vector2(size.x - 188.0, (custom_minimum_size.y - 5.0 - 30.0) * 0.5)


func _draw() -> void:
	if _what.is_empty():
		return
	var colour: Color = _what["colour"]
	var tall := custom_minimum_size.y
	draw_style_box(PageArt.block(UiTheme.PANEL_RAISED, UiTheme.PANEL_RAISED.lerp(colour, 0.7), Color("#201819")),
		Rect2(0.0, 0.0, size.x, tall))
	PageArt.plate(self, TreeIcons.of(String(_what["icon"])), Rect2(10.0, 11.0, 60.0, 60.0), colour)
	var across := size.x - 80.0 - (138.0 if _act.visible else 12.0) - (60.0 if _aside.visible else 0.0)
	var sub := String(_what.get("sub", ""))
	var words := String(_what.get("words", ""))
	var down := 6.0
	PageArt.line(self, String(_what["title"]), Rect2(80.0, down, across, 24.0), 17, UiTheme.TEXT)
	down += 23.0
	if not sub.is_empty():
		PageArt.line(self, sub, Rect2(80.0, down, across, 18.0), 13, colour.lightened(0.38))
		down += 19.0
	if _what.has("bar"):
		meter(self, Rect2(80.0, down + 3.0, across, 20.0), float(_what["bar"]), colour.lightened(0.05),
			String(_what.get("bar_words", "")))
		down += 28.0
	if not words.is_empty() and tall - down - 8.0 > 14.0:
		PageArt.lines(self, words, Rect2(80.0, down, across, tall - down - 9.0), 14, UiTheme.TEXT_DIM)


## A bar with words in it.
static func meter(on: CanvasItem, rect: Rect2, share: float, colour: Color, words: String) -> void:
	var round_ := rect.size.y * 0.5
	on.draw_style_box(PageArt.flat(UiTheme.BACKDROP, round_), rect)
	var wide := roundf(rect.size.x * clampf(share, 0.0, 1.0))
	if wide >= rect.size.y * 0.6:
		on.draw_style_box(PageArt.flat(colour, round_), Rect2(rect.position, Vector2(maxf(wide, rect.size.y), rect.size.y)))
	PageArt.line(on, words, rect.grow_individual(-8.0, 0.0, -8.0, 0.0), 13, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_act() -> void:
	var can := bool(_what.get("can", false))
	var face := UiTheme.ACCENT if can else Color(UiTheme.BACKDROP, 0.9)
	_act.face(face, face.lightened(0.28) if can else UiTheme.BORDER, face.darkened(0.45), 12.0, 4.0)
	var ink := UiTheme.INK if can else UiTheme.TEXT_DIM
	var sunk := 4.0 * _act.sunk()
	var price := String(_what.get("price", ""))
	if price.is_empty():
		PageArt.line(_act, String(_what["act"]), Rect2(6.0, sunk, _act.size.x - 12.0, _act.size.y - 5.0), 16, ink,
			HORIZONTAL_ALIGNMENT_CENTER)
		return
	PageArt.line(_act, String(_what["act"]), Rect2(6.0, 4.0 + sunk, _act.size.x - 12.0, 20.0), 15, ink,
		HORIZONTAL_ALIGNMENT_CENTER)
	var coins: Array = _what.get("coins", [])
	var wide := PageArt.width(price, 16)
	var from := (_act.size.x - wide - 22.0 * coins.size()) * 0.5
	for coin: String in coins:
		TreeIcons.paint(_act, coin, Rect2(from, 26.0 + sunk, 22.0, 22.0))
		from += 22.0
	PageArt.line(_act, price, Rect2(from + 1.0, 27.0 + sunk, wide + 4.0, 20.0), 16, ink)


func _draw_aside() -> void:
	_aside.draw_style_box(PageArt.flat(Color(UiTheme.BACKDROP, 0.9), 9.0, UiTheme.BORDER, 1), Rect2(Vector2.ZERO, _aside.size))
	PageArt.line(_aside, String(_what.get("aside", "")), Rect2(Vector2.ZERO, _aside.size), 13, UiTheme.TEXT_DIM,
		HORIZONTAL_ALIGNMENT_CENTER)
