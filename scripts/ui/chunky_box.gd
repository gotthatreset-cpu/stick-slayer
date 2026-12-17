@tool
class_name ChunkyBox
extends StyleBox
## The one shape the whole interface is built from: a rounded block with a
## light rim along its top and a darker lip under it, so that it looks like
## something with a thickness. Pressed, the face sinks onto the lip.
##
## A StyleBoxFlat can draw any one of those layers but not all of them, and
## every screen faking it with borders is how they came to look different.

@export var face := Color.WHITE
@export var lip := Color.BLACK
## Lighter line along the top of the face. Clear for none.
@export var rim := Color.TRANSPARENT
## A line round the whole thing. Clear for none.
@export var edge := Color.TRANSPARENT
@export var edge_width: float = 2.0
@export var lip_size: float = 5.0
@export var radius: float = 14.0
## How far the face has sunk: 0 standing, 1 flat on the lip.
@export_range(0.0, 1.0) var sunk: float = 0.0

var _layers: Array[StyleBoxFlat] = []


static func make(
	new_face: Color, new_radius: float = 14.0, new_lip: float = 5.0
) -> ChunkyBox:
	var box := ChunkyBox.new()
	box.face = new_face
	box.lip = new_face.darkened(0.42)
	box.rim = new_face.lightened(0.28)
	box.radius = new_radius
	box.lip_size = new_lip
	return box


## The space inside, the lip not counted. The words sink with the face, and
## the whole keeps its size while they do.
func pad(across: float, down: float) -> ChunkyBox:
	var fallen := lip_size * sunk
	content_margin_left = across
	content_margin_right = across
	content_margin_top = down + fallen
	content_margin_bottom = down + lip_size - fallen
	return self


func _draw(to: RID, rect: Rect2) -> void:
	if _layers.is_empty():
		for _i in 4:
			_layers.append(StyleBoxFlat.new())
	var inner := rect
	if edge.a > 0.0:
		_layer(0, to, rect, edge, radius + edge_width)
		inner = rect.grow(-edge_width)
	var fallen := lip_size * sunk
	if lip_size > 0.0:
		_layer(1, to, Rect2(
			inner.position + Vector2(0.0, fallen),
			inner.size - Vector2(0.0, fallen)), lip, radius)
	var top := Rect2(
		inner.position + Vector2(0.0, fallen), inner.size - Vector2(0.0, lip_size))
	if rim.a > 0.0:
		_layer(2, to, top, rim, radius)
		top = Rect2(top.position + Vector2(0.0, 2.0), top.size - Vector2(0.0, 2.0))
	_layer(3, to, top, face, radius)


func _layer(index: int, to: RID, rect: Rect2, colour: Color, round_by: float) -> void:
	if rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return
	var flat := _layers[index]
	flat.bg_color = colour
	flat.set_corner_radius_all(roundi(minf(round_by, minf(rect.size.x, rect.size.y) * 0.5)))
	flat.corner_detail = 6
	flat.draw(to, rect)
