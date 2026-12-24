class_name HudDraw
extends RefCounted
## The few strokes every part of the HUD is drawn with, so that they match.

const LEFT := HORIZONTAL_ALIGNMENT_LEFT
const CENTRE := HORIZONTAL_ALIGNMENT_CENTER
const RIGHT := HORIZONTAL_ALIGNMENT_RIGHT

static var _flat: StyleBoxFlat


## `text` on one line in the middle of the height of `box`. It gets smaller
## rather than run out of its box: there is no largest number in this game.
## Returns how wide it came out.
static func words(
	on: CanvasItem, text: String, box: Rect2, size: int, colour: Color,
	align: HorizontalAlignment = LEFT, outline: int = 0,
	edge: Color = Color(0.08, 0.06, 0.06, 0.9)
) -> float:
	var font := UiTheme.heavy
	var wide := font.get_string_size(text, LEFT, -1.0, size).x
	while wide > box.size.x and size > 8:
		size = mini(size - 1, floori(size * box.size.x / wide))
		wide = font.get_string_size(text, LEFT, -1.0, size).x
	var at := box.position + Vector2(0.0, box.size.y * 0.5 + size * 0.36)
	if align == CENTRE:
		at.x += (box.size.x - wide) * 0.5
	elif align == RIGHT:
		at.x += box.size.x - wide
	if outline > 0:
		on.draw_string_outline(font, at, text, LEFT, -1.0, size, outline, edge)
	on.draw_string(font, at, text, LEFT, -1.0, size, colour)
	return wide


## A filled block with round corners. Cheaper and smoother than a circle made
## of triangles, which is what draw_circle() makes every time.
static func block(
	on: CanvasItem, box: Rect2, colour: Color, corner: float = 999.0
) -> void:
	if box.size.x <= 0.5 or box.size.y <= 0.5:
		return
	if _flat == null:
		_flat = StyleBoxFlat.new()
		_flat.corner_detail = 10
	_flat.bg_color = colour
	_flat.set_corner_radius_all(roundi(minf(corner, minf(box.size.x, box.size.y) * 0.5)))
	_flat.draw(on.get_canvas_item(), box)


static func disc(on: CanvasItem, middle: Vector2, radius: float, colour: Color) -> void:
	block(on, Rect2(middle - Vector2.ONE * radius, Vector2.ONE * radius * 2.0), colour)


## A slice of a disc, from the top and round with the clock.
static func pie(
	on: CanvasItem, middle: Vector2, radius: float, share: float, colour: Color
) -> void:
	if share >= 0.995:
		disc(on, middle, radius, colour)
		return
	var steps := maxi(ceili(share * 36.0), 2)
	if share <= 0.005:
		return
	var points := PackedVector2Array([middle])
	for k in steps + 1:
		points.append(middle + Vector2.from_angle(
			-PI * 0.5 - TAU * share * k / steps) * radius)
	on.draw_colored_polygon(points, colour)


## What to call a click here.
static func tap_word() -> String:
	return "Tap" if Platform.touch else "Click"
