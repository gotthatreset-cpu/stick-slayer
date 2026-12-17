class_name LevelPips
extends Control
## How many levels of something he has, as a row of small blocks: filled for
## the ones bought. Past a dozen they would be dots, so it becomes a bar.

const MOST := 12

var level: int = 0
var most: int = 1
var colour := Color.WHITE
## Counts down after a purchase, while the newest block is still white-hot.
var _flash: float = 0.0


static func make(new_colour: Color, tall: float = 8.0) -> LevelPips:
	var pips := LevelPips.new()
	pips.colour = new_colour
	pips.custom_minimum_size = Vector2(0.0, tall)
	pips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pips.set_process(false)
	return pips


func show_level(new_level: int, new_most: int) -> void:
	if new_level == level and new_most == most:
		return
	if new_level > level and is_visible_in_tree():
		_flash = 1.0
		set_process(true)
	level = new_level
	most = maxi(new_most, 1)
	queue_redraw()


func _process(delta: float) -> void:
	_flash = maxf(_flash - delta * 2.0, 0.0)
	queue_redraw()
	if _flash <= 0.0:
		set_process(false)


func _draw() -> void:
	paint(self, Rect2(Vector2.ZERO, size), level, most, colour, _flash)


## The same, straight onto a card that draws itself.
static func paint(on: CanvasItem, rect: Rect2, filled: int, of: int, shade: Color,
		flash: float = 0.0) -> void:
	var empty := Color(UiTheme.BACKDROP, 0.75)
	if of > MOST:
		on.draw_rect(rect, empty)
		on.draw_rect(Rect2(rect.position, Vector2(rect.size.x * filled / of, rect.size.y)), shade)
		return
	var gap := 2.0
	var wide := (rect.size.x - gap * (of - 1)) / of
	for k in of:
		var here := Rect2(rect.position.x + k * (wide + gap), rect.position.y, wide, rect.size.y)
		if k >= filled:
			on.draw_rect(here, empty)
			continue
		var lit := shade.lerp(Color.WHITE, flash) if k == filled - 1 else shade
		on.draw_rect(here, lit)
		on.draw_rect(Rect2(here.position.x, here.end.y - 2.0, wide, 2.0), lit.darkened(0.3))
