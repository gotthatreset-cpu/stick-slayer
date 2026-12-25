class_name TreeIcons
extends RefCounted
## The pictures of the skill tree, of the dock's tabs, of what the Bazaar sells
## and of hats. From tools/blender/make_tree_icons.py, which draws them in this
## order. Every `icon` in data/tree.json is here.
##
## "plate" and "plate_big" are what a node lies in: white, to be tinted. So are
## the "look_" ones.

const SHEET: Texture2D = preload("res://assets/sprites/tree_icons.png")
const TILE := 128.0
const COLUMNS := 8
const ORDER: Array[String] = [
	"dmg", "dmg2", "boss", "btime", "click", "click2", "cc", "cd",
	"gold", "gold2", "chest", "chestg", "elite", "en", "enhit", "enreg",
	"kill", "mana", "mreg", "cool", "xp", "haste", "run", "cheap",
	"titan", "warcry", "heavy", "storm", "fortune", "autopilot", "breath", "rewind",
	"quickstep", "flurry3", "flurry5", "heavy4", "heavyp", "stormr", "stormc", "titanp",
	"cryp", "cryt", "fort", "forp", "breathe", "quickt", "critm", "gcrit",
	"gdmg", "gclick", "ggold", "gen", "gmind", "ghaste", "mastery", "flurry",
	"tab_gear", "tab_tree", "tab_skills", "tab_worlds",
	"tab_bazaar", "tab_looks", "tab_deeds", "tab_stats",
	"gold_potion", "xp_potion", "forget", "crown", "lock", "stardust", "anvil",
	"plate", "plate_big",
	"hat_bobble", "hat_straw", "hat_miner", "hat_viking",
	"hat_top", "hat_crown", "hat_wizard", "hat_halo",
	"look_outfit", "look_cape", "look_glove", "look_trail",
	"ember", "sun", "rush",
	"g_bear", "g_owl", "g_magpie", "g_ram", "g_cat", "g_hare",
	"g_tortoise", "g_mouse", "g_fox", "g_ant", "g_whale", "g_moth",
	"e_flame", "e_mountain", "e_moon", "e_weaver", "e_tide", "e_road",
	"tab_clan", "mark", "bone", "t_reaver", "t_digger", "t_tracker", "t_hexer", "god", "war",
]

static var _index: Dictionary = {}  # name -> where in ORDER
static var _cut: Dictionary = {}  # name -> AtlasTexture


static func has(icon: String) -> bool:
	return _place(icon) >= 0


## One picture. The same object each time.
static func of(icon: String) -> Texture2D:
	if _cut.has(icon):
		return _cut[icon]
	if not has(icon):
		return PathIcons.of(icon)
	var piece := AtlasTexture.new()
	piece.atlas = SHEET
	piece.region = region(icon)
	piece.filter_clip = true
	_cut[icon] = piece
	return piece


static func region(icon: String) -> Rect2:
	var index := maxi(_place(icon), 0)
	return Rect2((index % COLUMNS) * TILE, floorf(index / float(COLUMNS)) * TILE, TILE, TILE)


## Draw one straight onto something.
static func paint(on: CanvasItem, icon: String, rect: Rect2, tint := Color.WHITE) -> void:
	if not has(icon):
		PathIcons.paint(on, icon, rect, tint)
	else:
		on.draw_texture_rect_region(SHEET, rect, region(icon), tint)


static func _place(icon: String) -> int:
	if _index.is_empty():
		for i in ORDER.size():
			_index[ORDER[i]] = i
	return int(_index.get(icon, -1))
