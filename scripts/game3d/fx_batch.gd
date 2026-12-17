class_name FxBatch
extends Node2D
## Hundreds of small pictures in one draw call: every spark, coin, letter and
## ring of the fight goes through one of these.
##
## begin(), then any number of sprites, then finish(). All of them come off one
## sheet (FxSheet), and light is mixed with paint by resources/shaders/fx.
## gdshader, so nothing ever has to be drawn apart. What does not fit is left
## out, so a caller can never make it grow.

## Add to a colour's alpha to have it shine instead of cover. See the shader.
const LIGHT := 2.0

const PAINT: Shader = preload("res://resources/shaders/fx.gdshader")

var most: int = 0

var _points := PackedVector2Array()
var _uvs := PackedVector2Array()
var _colours := PackedColorArray()
var _corners := PackedInt32Array()
var _used: int = 0  ## Points, four to a picture.
var _drawn: bool = false

## Corners of every picture on the sheet, four each. Shared.
static var _cells := PackedVector2Array()
static var _paint: ShaderMaterial


func _init(most_pictures: int) -> void:
	most = most_pictures * 4
	_points.resize(most)
	_uvs.resize(most)
	_colours.resize(most)
	_corners.resize(most_pictures * 6)
	for i in most_pictures:
		for k in 6:
			_corners[i * 6 + k] = i * 4 + [0, 1, 2, 0, 2, 3][k]
	if _cells.is_empty():
		for place: Rect2 in FxSheet.PLACES:
			_cells.append_array([place.position, Vector2(place.end.x, place.position.y),
				place.end, Vector2(place.position.x, place.end.y)])
		_paint = ShaderMaterial.new()
		_paint.shader = PAINT
	material = _paint


func begin() -> void:
	_used = 0


## Nothing is sent to the screen again when there was nothing, and is nothing.
func finish() -> void:
	if _used > 0 or _drawn:
		queue_redraw()
	_drawn = _used > 0


func count() -> int:
	return _used >> 2


func _draw() -> void:
	if _used == 0:
		return
	RenderingServer.canvas_item_add_triangle_array(
		get_canvas_item(), _corners.slice(0, _used / 4 * 6), _points.slice(0, _used),
		_colours.slice(0, _used), _uvs.slice(0, _used), PackedInt32Array(),
		PackedFloat32Array(), FxSheet.SHEET.get_rid())


## One picture, `wide` by `tall`, turned about its middle.
func sprite(cell: int, at: Vector2, wide: float, tall: float, turn: float, colour: Color) -> void:
	var p := _used
	if p + 4 > most:
		return
	_used = p + 4
	var x := Vector2(wide * 0.5, 0.0)
	var y := Vector2(0.0, tall * 0.5)
	if turn != 0.0:
		x = x.rotated(turn)
		y = y.rotated(turn)
	_points[p] = at - x - y
	_points[p + 1] = at + x - y
	_points[p + 2] = at + x + y
	_points[p + 3] = at - x + y
	_dress(p, cell, colour)


## One picture laid along a line, its left edge at `from` and its right at
## `to`: streaks, rays, lightning.
func along(cell: int, from: Vector2, to: Vector2, wide: float, colour: Color) -> void:
	var p := _used
	if p + 4 > most:
		return
	_used = p + 4
	var side := (to - from).normalized().orthogonal() * wide * 0.5
	_points[p] = from + side
	_points[p + 1] = to + side
	_points[p + 2] = to - side
	_points[p + 3] = from - side
	_dress(p, cell, colour)


func _dress(p: int, cell: int, colour: Color) -> void:
	var c := cell * 4
	_uvs[p] = _cells[c]
	_uvs[p + 1] = _cells[c + 1]
	_uvs[p + 2] = _cells[c + 2]
	_uvs[p + 3] = _cells[c + 3]
	_colours[p] = colour
	_colours[p + 1] = colour
	_colours[p + 2] = colour
	_colours[p + 3] = colour


## Words, their middle at `at`. `size` is the font's; `lean` slants them.
func words(text: String, at: Vector2, size: float, colour: Color, lean: float = 0.0) -> void:
	var by := size / FxSheet.LETTER_SIZE
	var x := at.x - width_of(text, size) * 0.5 - FxSheet.LETTER_PAD * by
	var tall := FxSheet.LETTER_TALL * by
	var top := at.y - tall * 0.46
	var over := lean * tall
	for i in text.length():
		var letter: Variant = FxSheet.LETTERS.get(text[i])
		if letter == null:
			x += size * 0.28  # a space
			continue
		var p := _used
		if p + 4 > most:
			return
		_used = p + 4
		var place: Rect2 = letter[0]
		var right: float = x + float(letter[1]) * by
		_points[p] = Vector2(x + over, top)
		_points[p + 1] = Vector2(right + over, top)
		_points[p + 2] = Vector2(right, top + tall)
		_points[p + 3] = Vector2(x, top + tall)
		_uvs[p] = place.position
		_uvs[p + 1] = Vector2(place.end.x, place.position.y)
		_uvs[p + 2] = place.end
		_uvs[p + 3] = Vector2(place.position.x, place.end.y)
		_colours[p] = colour
		_colours[p + 1] = colour
		_colours[p + 2] = colour
		_colours[p + 3] = colour
		x += float(letter[2]) * by


static func width_of(text: String, size: float) -> float:
	var sum := 0.0
	for i in text.length():
		var letter: Variant = FxSheet.LETTERS.get(text[i])
		sum += float(letter[2]) if letter != null else 0.28 * FxSheet.LETTER_SIZE
	return sum * size / FxSheet.LETTER_SIZE
