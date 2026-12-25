class_name PathIcons
extends RefCounted
## Pictures of what the five paths can do, of artifacts, medals and challenges.
## From tools/blender/make_path_icons.py. SkillIcons and TreeIcons ask here for
## what they have not got themselves, so nobody else needs to.

const SHEET: Texture2D = preload("res://assets/sprites/path_icons.png")
const TILE := 160.0
const COLUMNS := 8
## In the order make_path_icons.py draws them.
const ORDER: Array[String] = [
	"slam", "bolt", "jolt", "heart", "bats", "claws", "feast", "mist",
	"rend", "pounce", "howl", "moon", "raise", "spear", "rally", "burst",
	"reap", "souls", "door", "toll",
	"path_frankenstein", "path_vampire", "path_werewolf", "path_necromancer", "path_reaper",
	"art_candle", "art_skull", "art_bell", "art_hook", "art_tooth", "art_storm", "art_ring",
	"art_dirt", "art_heart", "art_thimble", "art_key", "art_sand",
	"shard", "medal_0", "medal_1", "medal_2", "medal_3", "trial", "tab_path", "plan",
]

static var _index: Dictionary = {}
static var _cut: Dictionary = {}


static func place(icon: String) -> int:
	if _index.is_empty():
		for i in ORDER.size():
			_index[ORDER[i]] = i
	return int(_index.get(icon, -1))


static func has(icon: String) -> bool:
	return place(icon) >= 0


static func region(icon: String) -> Rect2:
	var index := maxi(place(icon), 0)
	return Rect2((index % COLUMNS) * TILE, floorf(index / float(COLUMNS)) * TILE, TILE, TILE)


static func of(icon: String) -> Texture2D:
	if _cut.has(icon):
		return _cut[icon]
	if not has(icon):
		return null
	var piece := AtlasTexture.new()
	piece.atlas = SHEET
	piece.region = region(icon)
	piece.filter_clip = true
	_cut[icon] = piece
	return piece


static func paint(on: CanvasItem, icon: String, rect: Rect2, tint := Color.WHITE) -> void:
	if has(icon):
		on.draw_texture_rect_region(SHEET, rect, region(icon), tint)


## Him, on one of the paths, for the page where they are chosen. Kept: a texture that
## nobody holds is gone before what was drawn with it is on the screen.
static func portrait(path: String) -> Texture2D:
	var key := "portrait_" + path
	if not _cut.has(key):
		var file := "res://assets/sprites/paths/%s.png" % path
		_cut[key] = load(file) if ResourceLoader.exists(file) else null
	return _cut[key]
