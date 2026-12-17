class_name UiIcons
extends RefCounted
## The interface's own pictures: money, places, kinds of news, and what each
## button does. From tools/blender/make_ui_icons.py; tools/validate.gd checks
## that there is a picture behind every name.
##
## What a button does is drawn white, to be tinted by the button it is on.
## "gold_dark" is the coin again with a dark edge, for where it has to lie on
## gold. "grit" and "price" are older names for the same two.

const SHEET: Texture2D = preload("res://assets/sprites/ui_icons.png")
const TILE := 128.0
const COLUMNS := 8
## In the order make_ui_icons.py draws them.
const ORDER: Array[String] = [
	"grit", "stardust", "height", "best", "stamina", "pause", "play", "close",
	"back", "settings", "saves", "home", "leave", "upgrades", "again", "shove",
	"erase", "camp", "lock", "done", "flag", "cache", "event", "sound",
	"screen", "controls", "legend", "away", "price",
	"gold", "gold_dark", "skull", "damage", "level", "energy", "mana", "ahead",
	"next", "clock", "tap", "dock",
]

static var _cut: Dictionary = {}  # name -> AtlasTexture


## One picture. The same object each time, as the interface asks often.
static func of(icon: String) -> Texture2D:
	if _cut.has(icon):
		return _cut[icon]
	var index := ORDER.find(icon)
	if index < 0:
		return null
	var piece := AtlasTexture.new()
	piece.atlas = SHEET
	piece.region = region_of(index)
	piece.filter_clip = true
	_cut[icon] = piece
	return piece


static func region_of(index: int) -> Rect2:
	return Rect2(
		(index % COLUMNS) * TILE, floorf(index / float(COLUMNS)) * TILE, TILE, TILE)


## One picture as a control, `across` units wide.
static func image(icon: String, across: float) -> TextureRect:
	var shown := picture(of(icon))
	shown.custom_minimum_size = Vector2(across, across)
	shown.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return shown


## Draw one straight onto something.
static func paint(on: CanvasItem, icon: String, rect: Rect2, tint := Color.WHITE) -> void:
	on.draw_texture_rect_region(SHEET, rect, region_of(ORDER.find(icon)), tint)


## A picture on a dark round plate, edged in `accent`, `size` across.
static func plate(from: Texture2D, accent: Color, size: float) -> PanelContainer:
	var back := PanelContainer.new()
	back.custom_minimum_size = Vector2(size, size)
	back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := StyleBoxFlat.new()
	# The picture has to stand out from its plate, and the pictures are every
	# colour there is: so the plate is the accent, deep.
	box.bg_color = accent.darkened(0.58)
	box.border_color = accent.darkened(0.10)
	box.set_border_width_all(2)
	box.border_width_bottom = 5
	box.set_corner_radius_all(roundi(size * 0.24))
	box.set_content_margin_all(size * 0.10)
	back.add_theme_stylebox_override("panel", box)
	back.add_child(picture(from))
	return back


## Any picture, as large as it is given room for.
static func picture(from: Texture2D) -> TextureRect:
	var shown := TextureRect.new()
	shown.texture = from
	shown.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shown.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	shown.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	shown.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return shown
