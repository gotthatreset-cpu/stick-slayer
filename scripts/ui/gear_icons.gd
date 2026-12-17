class_name GearIcons
extends RefCounted
## Pictures of everything he can buy, off one sheet. Rendered from the very
## models he wears, by tools/blender/make_gear.py and pack_gear_icons.py.

const SHEET := "res://assets/sprites/gear_icons.png"
const TILE := 176.0
## Its rows. The last one is the hats that cost Stardust.
const ROWS: Array[String] = [
	"weapon", "helmet", "chest", "gloves", "legs", "boots", "ring", "cape", "hat"]
const EMPTY := 8

static var _cut: Dictionary = {}


## `look` is item["look"], 0 to 7.
static func of(slot: String, look: int) -> Texture2D:
	return _tile(slot, clampi(look, 0, EMPTY - 1))


## The dark shape of one, for a slot with nothing in it yet.
static func empty(slot: String) -> Texture2D:
	return _tile(slot, EMPTY)


static func _tile(slot: String, column: int) -> Texture2D:
	var row := maxi(ROWS.find(slot), 0)
	var id := row * 16 + column
	if not _cut.has(id):
		var tile := AtlasTexture.new()
		tile.atlas = load(SHEET) as Texture2D
		tile.region = Rect2(column * TILE, row * TILE, TILE, TILE)
		tile.filter_clip = true
		_cut[id] = tile
	return _cut[id]
