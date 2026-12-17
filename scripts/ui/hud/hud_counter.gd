class_name HudCounter
extends Control
## A figure in a dark capsule with its picture on the end: gold, Stardust,
## damage. Things that fly to it aim at landing().

var icon: String = "gold"
var colour := UiTheme.TEXT
var letters: int = 26
## A second, smaller line: so much a second.
var under_colour := UiTheme.TEXT_DIM

var _words: String = ""
var _under: String = ""
var _pop: float = 0.0


static func make(new_icon: String, new_colour: Color, new_letters: int) -> HudCounter:
	var counter := HudCounter.new()
	counter.icon = new_icon
	counter.colour = new_colour
	counter.letters = new_letters
	return counter


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	resized.connect(queue_redraw)
	set_process(false)


func tell(text: String, under: String = "") -> void:
	if text != _words or under != _under:
		_words = text
		_under = under
		queue_redraw()


## Something has just landed in it.
func pop() -> void:
	_pop = 1.0
	set_process(true)


## Where its picture is, on the screen.
func landing() -> Vector2:
	return get_global_transform_with_canvas() * Vector2(size.y * 0.45, size.y * 0.5)


func _process(delta: float) -> void:
	_pop = maxf(_pop - delta * 4.0, 0.0)
	queue_redraw()
	if _pop <= 0.0:
		set_process(false)


func _draw() -> void:
	var low := size.y * 0.5
	HudDraw.block(self, Rect2(Vector2.ZERO, size).grow(1.5), Color(0.06, 0.03, 0.14, 0.55))
	HudDraw.block(self, Rect2(Vector2.ZERO, size), Color(UiTheme.BACKDROP, 0.80))
	var big := size.y * 1.02 * (1.0 + 0.22 * sin(_pop * PI))
	var middle := Vector2(low * 0.96, low)
	UiIcons.paint(self, icon, Rect2(middle - Vector2.ONE * big * 0.5, Vector2.ONE * big))
	var from := size.y * 1.06
	var room := Rect2(from, 0.0, size.x - from - size.y * 0.26, size.y)
	if _under.is_empty():
		HudDraw.words(self, _words, room, letters, colour)
		return
	var first := size.y * 0.60
	HudDraw.words(self, _words, Rect2(room.position + Vector2(0.0, 1.0),
		Vector2(room.size.x, first)), letters, colour)
	HudDraw.words(self, _under, Rect2(room.position + Vector2(0.0, first - 1.0),
		Vector2(room.size.x, size.y - first - 2.0)), 13, under_colour)
