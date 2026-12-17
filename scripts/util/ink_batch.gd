class_name InkBatch
extends RefCounted
## Streaks, stars, rings and dots, many to a draw call.
##
## Every draw_line and draw_colored_polygon is a command of its own, and their
## arrays are made afresh each time. This fills the same arrays again every
## frame and hands them over once, which is what makes a sky of fireworks or a
## page of speed lines affordable on a phone.
##
## clear(), then any number of shapes, then flush(). What does not fit is left
## out, so a caller can never make it grow.

var _points := PackedVector2Array()
var _colours := PackedColorArray()
var _corners := PackedInt32Array()
var _used: int = 0
var _cornered: int = 0
var _cornered_before: int = 0


func _init(most_points: int) -> void:
	_points.resize(most_points)
	_colours.resize(most_points)
	# No shape here has more than four triangles to three points.
	_corners.resize(most_points * 4)


func clear() -> void:
	_used = 0
	_cornered = 0


func is_empty() -> bool:
	return _cornered == 0


## How much of the room was used, for the tests.
func points_used() -> int:
	return _used


func room_for(points: int) -> bool:
	return _used + points <= _points.size()


## Draw it all on `item`, from inside its _draw.
func flush(item: CanvasItem) -> void:
	# The arrays keep their size, so whatever is left of a busier frame is
	# folded up into nothing.
	for i in range(_cornered, _cornered_before):
		_corners[i] = 0
	_cornered_before = _cornered
	if _cornered > 0:
		RenderingServer.canvas_item_add_triangle_array(
			item.get_canvas_item(), _corners, _points, _colours)


func _point(at: Vector2, colour: Color) -> int:
	_points[_used] = at
	_colours[_used] = colour
	_used += 1
	return _used - 1


func _triangle(a: int, b: int, c: int) -> void:
	_corners[_cornered] = a
	_corners[_cornered + 1] = b
	_corners[_cornered + 2] = c
	_cornered += 3


func quad(
	a: Vector2, b: Vector2, c: Vector2, d: Vector2,
	at_a: Color, at_b: Color, at_c: Color, at_d: Color
) -> void:
	if not room_for(4):
		return
	var first := _point(a, at_a)
	_point(b, at_b)
	_point(c, at_c)
	_point(d, at_d)
	_triangle(first, first + 1, first + 2)
	_triangle(first, first + 2, first + 3)


func triangle(a: Vector2, b: Vector2, c: Vector2, colour: Color) -> void:
	if not room_for(3):
		return
	var first := _point(a, colour)
	_point(b, colour)
	_point(c, colour)
	_triangle(first, first + 1, first + 2)


## A hard-edged stroke, as wide as it is told at each end.
func stroke(
	from: Vector2, to: Vector2, wide_from: float, wide_to: float,
	at_from: Color, at_to: Color
) -> void:
	var side := (to - from).normalized().orthogonal() * 0.5
	quad(from - side * wide_from, to - side * wide_to, to + side * wide_to,
		from + side * wide_from, at_from, at_to, at_to, at_from)


## A stroke of light: brightest down the middle, nothing at its edges.
func beam(
	from: Vector2, to: Vector2, wide_from: float, wide_to: float,
	at_from: Color, at_to: Color
) -> void:
	if not room_for(6):
		return
	var side := (to - from).normalized().orthogonal() * 0.5
	var clear_from := Color(at_from, 0.0)
	var clear_to := Color(at_to, 0.0)
	var first := _point(from - side * wide_from, clear_from)
	_point(from, at_from)
	_point(from + side * wide_from, clear_from)
	_point(to - side * wide_to, clear_to)
	_point(to, at_to)
	_point(to + side * wide_to, clear_to)
	for k in 2:
		_triangle(first + k, first + k + 1, first + k + 4)
		_triangle(first + k, first + k + 4, first + k + 3)


## A dot, or a glow if its rim is clear.
func disc(at: Vector2, radius: float, middle: Color, rim: Color, sides: int = 8) -> void:
	if not room_for(sides + 1):
		return
	var hub := _point(at, middle)
	for k in sides:
		_point(at + Vector2.from_angle(k * TAU / sides) * radius, rim)
		_triangle(hub, hub + 1 + k, hub + 1 + (k + 1) % sides)


## A ragged star, the shape a blow makes. The same `salt` is the same star.
func star(
	at: Vector2, radius: float, inner: float, spikes: int, turn: float,
	middle: Color, rim: Color, salt: float = 1.0, squash: float = 1.0
) -> void:
	var around := spikes * 2
	if not room_for(around + 1):
		return
	var hub := _point(at, middle)
	for k in around:
		var long := 1.0 if k % 2 == 0 else inner
		long *= 0.80 + 0.34 * fposmod(sin(k * 7.13 + salt * 3.7) * 437.5, 1.0)
		_point(at + Vector2.from_angle(k * TAU / around + turn) * radius * long
			* Vector2(1.0, squash), rim)
		_triangle(hub, hub + 1 + k, hub + 1 + (k + 1) % around)


## A ring `wide` across, soft on both sides: a wave going out, and not the edge
## of a bubble. `flat` squashes it, and `tilt` lays it on a slope.
func ring(
	at: Vector2, radius: float, wide: float, colour: Color, sides: int = 28,
	flat: float = 1.0, tilt: float = 0.0
) -> void:
	if not room_for(sides * 3):
		return
	var first := _used
	var clear := Color(colour, 0.0)
	var within := maxf(radius - wide, 0.0)
	var crest := lerpf(within, radius, 0.68)
	for k in sides:
		var way := (Vector2.from_angle(k * TAU / sides) * Vector2(1.0, flat)).rotated(tilt)
		_point(at + way * radius, clear)
		_point(at + way * crest, colour)
		_point(at + way * within, clear)
		var a := first + k * 3
		var b := first + ((k + 1) % sides) * 3
		for edge in 2:
			_triangle(a + edge, b + edge, a + edge + 1)
			_triangle(b + edge, b + edge + 1, a + edge + 1)


## Lightning from `from` to `to`: a jagged line that tapers, with a glow round
## it and `forks` thinner ones leaving it. The same `salt` is the same bolt.
func bolt(
	from: Vector2, to: Vector2, wide: float, glow: Color, core: Color,
	salt: float, forks: int = 0, steps: int = 7, jag: float = 1.7
) -> void:
	var along := to - from
	var side := along.orthogonal() * 0.5 / steps * jag
	var last := from
	for k in range(1, steps + 1):
		var t := float(k) / steps
		var here := from + along * t
		if k < steps:
			here += side * (fposmod(sin(k * 12.99 + salt * 7.7) * 4375.5, 1.0) - 0.5) * 2.0
		var was := wide * (1.0 - 0.75 * (t - 1.0 / steps))
		var now := wide * (1.0 - 0.75 * t)
		if glow.a > 0.0:
			beam(last, here, was * 5.0, now * 5.0, glow, glow)
		# Run on a little at both ends, or every corner has a notch in it.
		var on := (here - last).normalized() * now * 0.32
		stroke(last - on, here + on, was, now, core, core)
		if forks > 0 and k % 2 == 1 and k < steps - 1:
			var way := 1.0 if (k + int(salt) * 2) % 4 == 1 else -1.0
			var off := along.normalized().rotated(way * 0.62) \
				* along.length() * 0.26 * (1.0 - t * 0.5)
			bolt(here, here + off, now * 0.55, Color(glow, glow.a * 0.6), core,
				salt + k, 0, 4)
			forks -= 1
		last = here
