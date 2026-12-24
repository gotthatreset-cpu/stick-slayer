class_name ZoneBadge
extends Control
## A little picture of one land, for the saves, the worlds page and the stage
## strip: the land itself, photographed by tools/shoot_badges.gd, in a frame
## with rounded corners.

const SHEET := "res://assets/sprites/land_badges.png"
const TILE := Vector2(256.0, 176.0)

static var _sheet: Texture2D

var zone: int = 0
## Nothing there yet: the same picture with the light off.
var dark: bool = false


static func make(zone_index: int, across: Vector2, is_dark: bool = false) -> ZoneBadge:
	var badge := ZoneBadge.new()
	badge.zone = clampi(zone_index, 0, ZoneManager.zone_count() - 1)
	badge.dark = is_dark
	badge.custom_minimum_size = across
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return badge


func _draw() -> void:
	if _sheet == null:
		_sheet = load(SHEET) as Texture2D
	var outline := _rounded(minf(size.x, size.y) * 0.2)
	# As much of the picture as fits this shape, from its middle.
	var cut := TILE
	if size.x / size.y > TILE.x / TILE.y:
		cut.y = TILE.x * size.y / size.x
	else:
		cut.x = TILE.y * size.x / size.y
	var from := Vector2(zone * TILE.x, 0.0) + (TILE - cut) * 0.5
	var uvs := PackedVector2Array()
	var sheet_size := _sheet.get_size()
	for p in outline:
		uvs.append((from + p / size * cut) / sheet_size)
	var tint := Color(0.40, 0.32, 0.34) if dark else Color.WHITE
	draw_polygon(outline, PackedColorArray([tint]), uvs, _sheet)
	if dark:
		draw_colored_polygon(outline, Color(UiTheme.PANEL, 0.55))
	var ring := outline.duplicate()
	ring.append(outline[0])
	draw_polyline(ring, Color(UiTheme.BACKDROP, 0.95), maxf(size.y * 0.045, 2.0), true)
	draw_polyline(ring, Color(1.0, 1.0, 1.0, 0.18), 1.0, true)


func _rounded(r: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for k in 4:
		var middle := Vector2(
			size.x - r if k == 0 or k == 3 else r, size.y - r if k < 2 else r)
		for step in 6:
			points.append(middle + Vector2.from_angle(PI * 0.5 * (k + step / 5.0)) * r)
	return points
