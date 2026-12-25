class_name SkillIcons
extends RefCounted
## A picture of every skill, for its button and for the pages that tell about
## it. From tools/blender/make_skill_icons.py.

const SHEET: Texture2D = preload("res://assets/sprites/skill_icons.png")
const TILE := 192.0
const COLUMNS := 5
## In the order make_skill_icons.py draws them.
const ORDER: Array[String] = [
	"flurry", "heavy", "storm", "titan", "warcry",
	"breath", "quickstep", "fortune", "rewind", "autopilot",
]

static var _cut: Dictionary = {}  # id -> AtlasTexture


## The picture, for a TextureRect or a Button. The same object each time.
static func of(id: String) -> Texture2D:
	if _cut.has(id):
		return _cut[id]
	if not ORDER.has(id):
		return PathIcons.of(id)
	var piece := AtlasTexture.new()
	piece.atlas = SHEET
	piece.region = region_of(id)
	piece.filter_clip = true
	_cut[id] = piece
	return piece


static func region_of(id: String) -> Rect2:
	var index := maxi(ORDER.find(id), 0)
	return Rect2(
		(index % COLUMNS) * TILE, floorf(index / float(COLUMNS)) * TILE, TILE, TILE)


## Draw one straight onto something.
static func paint(on: CanvasItem, id: String, rect: Rect2, tint := Color.WHITE) -> void:
	if not ORDER.has(id):
		PathIcons.paint(on, id, rect, tint)
		return
	on.draw_texture_rect_region(SHEET, rect, region_of(id), tint)


static func colour_of(id: String) -> Color:
	return Color(String(Content.skill(id).get("colour", "#8c78d6")))
