class_name PageArt
extends RefCounted
## What the pages of the dock draw with. Their cards paint themselves rather
## than being built of labels: there are many, they change four times a second,
## and words have to shrink to fit rather than run out of a card.

const SLOT_COLOURS := {
	"weapon": Color("#ff8a3c"), "helmet": Color("#f7b92a"), "chest": Color("#6fb1ff"),
	"gloves": Color("#ff6f61"), "legs": Color("#7ed05a"), "boots": Color("#35cdbf"),
	"ring": Color("#cdabff"), "cape": Color("#ff7fb0"),
}
## For the day before GearIcons is there.
const SLOT_STAND_INS := {
	"weapon": "dmg", "helmet": "elite", "chest": "tab_gear", "gloves": "heavyp",
	"legs": "cheap", "boots": "run", "ring": "gold", "cape": "gcrit",
}

const GEAR_ICONS := "res://scripts/ui/gear_icons.gd"
const SKILL_ICONS := "res://scripts/ui/skill_icons.gd"

static var _scripts: Dictionary = {}  # path -> Script or null
static var _boxes: Dictionary = {}
static var _flats: Dictionary = {}
static var _sizes: Dictionary = {}
static var _bold: FontVariation


# ---------------------------------------------------------------- pictures

static func _script(path: String) -> Script:
	if not _scripts.has(path):
		_scripts[path] = load(path) if ResourceLoader.exists(path) else null
	return _scripts[path]


static func slot_colour(slot_id: String) -> Color:
	return SLOT_COLOURS.get(slot_id, UiTheme.BORDER_BRIGHT)


static func gear(slot_id: String, look: int) -> Texture2D:
	var from := _script(GEAR_ICONS)
	var found: Texture2D = from.call("of", slot_id, look) if from != null else null
	return found if found != null else TreeIcons.of(String(SLOT_STAND_INS.get(slot_id, "dmg")))


static func no_gear(slot_id: String) -> Texture2D:
	var from := _script(GEAR_ICONS)
	var found: Texture2D = from.call("empty", slot_id) if from != null else null
	return found if found != null else TreeIcons.of(String(SLOT_STAND_INS.get(slot_id, "dmg")))


static func skill(id: String) -> Texture2D:
	var from := _script(SKILL_ICONS)
	var found: Texture2D = from.call("of", id) if from != null else null
	return found if found != null else TreeIcons.of(id)


## The name of the picture of gold on the interface's own sheet.
static func gold() -> String:
	return "gold" if UiIcons.ORDER.has("gold") else "grit"


static func picture(on: CanvasItem, from: Texture2D, rect: Rect2, tint := Color.WHITE) -> void:
	if from != null:
		on.draw_texture_rect(from, rect, false, tint)


## A picture on a plate of its colour.
static func plate(
	on: CanvasItem, from: Texture2D, rect: Rect2, accent: Color, tint := Color.WHITE
) -> void:
	on.draw_style_box(flat(accent.darkened(0.62), rect.size.y * 0.22, accent.darkened(0.15), 2), rect)
	picture(on, from, rect.grow(-rect.size.y * 0.07), tint)


# -------------------------------------------------------------------- boxes

## The block a card stands on. Kept: a card asks for the same ones for ever.
static func block(face: Color, rim: Color, lip: Color, radius: float = 14.0,
		lip_size: float = 5.0, sunk: float = 0.0) -> ChunkyBox:
	var key := [face, rim, lip, radius, lip_size, sunk]
	if not _boxes.has(key):
		var box := ChunkyBox.make(face, radius, lip_size)
		box.rim = rim
		box.lip = lip
		box.sunk = sunk
		_boxes[key] = box
	return _boxes[key]


static func flat(fill: Color, radius: float, edge := Color.TRANSPARENT,
		edge_width: int = 0) -> StyleBoxFlat:
	var key := [fill, radius, edge, edge_width]
	if not _flats.has(key):
		var box := StyleBoxFlat.new()
		box.bg_color = fill
		box.set_corner_radius_all(roundi(radius))
		box.border_color = edge
		box.set_border_width_all(edge_width)
		box.corner_detail = 6
		_flats[key] = box
	return _flats[key]


# -------------------------------------------------------------------- words

static func bold() -> Font:
	if _bold == null:
		_bold = UiTheme.heavy
	return _bold if _bold != null else ThemeDB.fallback_font


static func plain() -> Font:
	return UiTheme.theme.default_font if UiTheme.theme != null else ThemeDB.fallback_font


static func width(text: String, size: int, heavy: bool = true) -> float:
	return (bold() if heavy else plain()).get_string_size(
		text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size).x


## One line, in the middle of the height of `rect`, made smaller until it fits
## and cut with dots if it would get too small to read. Gives back how wide it
## came out.
static func line(on: CanvasItem, text: String, rect: Rect2, size: int, colour: Color,
		align := HORIZONTAL_ALIGNMENT_LEFT, heavy: bool = true, least: int = 12) -> float:
	if text.is_empty() or rect.size.x < 4.0:
		return 0.0
	var font := bold() if heavy else plain()
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size).x
	while wide > rect.size.x and size > least:
		size -= 1
		wide = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size).x
	if wide > rect.size.x:
		while text.length() > 1 and wide > rect.size.x:
			text = text.left(-1)
			wide = font.get_string_size(text + "…", HORIZONTAL_ALIGNMENT_LEFT, -1.0, size).x
		text += "…"
	var from := rect.position.x
	if align == HORIZONTAL_ALIGNMENT_CENTER:
		from += (rect.size.x - wide) * 0.5
	elif align == HORIZONTAL_ALIGNMENT_RIGHT:
		from += rect.size.x - wide
	on.draw_string(font, Vector2(from, rect.get_center().y + size * 0.36), text,
		HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, colour)
	return wide


## As many lines as fit in `rect`, smaller if they have to be.
static func lines(on: CanvasItem, text: String, rect: Rect2, size: int, colour: Color,
		align := HORIZONTAL_ALIGNMENT_LEFT, heavy: bool = false, middle: bool = false,
		least: int = 12) -> void:
	if text.is_empty() or rect.size.x < 8.0:
		return
	var font := bold() if heavy else plain()
	var key := [text, rect.size, size, heavy]
	if not _sizes.has(key):
		if _sizes.size() > 800:
			_sizes.clear()
		var fits := size
		while fits > least and font.get_multiline_string_size(
				text, align, rect.size.x, fits).y > rect.size.y + 1.0:
			fits -= 1
		# Nor is a word to be broken in two, if it need not be.
		for word: String in text.split(" "):
			while fits > least and font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, fits).x > rect.size.x:
				fits -= 1
		_sizes[key] = Vector2(fits, font.get_multiline_string_size(
			text, align, rect.size.x, fits).y)
	var found: Vector2 = _sizes[key]
	size = int(found.x)
	var most := maxi(1, floori((rect.size.y + 1.0) / maxf(font.get_height(size), 1.0)))
	var from := rect.position + Vector2(0.0, font.get_ascent(size))
	if middle:
		from.y += maxf((rect.size.y - found.y) * 0.5, 0.0)
	on.draw_multiline_string(font, from, text, align, rect.size.x, size, most, colour)


## How tall `text` is at a width, for a card that grows with its words.
static func tall(text: String, across: float, size: int, heavy: bool = false) -> float:
	return (bold() if heavy else plain()).get_multiline_string_size(
		text, HORIZONTAL_ALIGNMENT_LEFT, across, size).y


## A word in a small capsule. Gives back how wide it is.
static func tag(on: CanvasItem, text: String, at: Vector2, size: int, fill: Color,
		ink: Color, from_right: bool = false) -> float:
	var wide := width(text, size) + size * 1.1
	var rect := Rect2(at.x - (wide if from_right else 0.0), at.y, wide, size * 1.45)
	on.draw_style_box(flat(fill, rect.size.y * 0.5), rect)
	line(on, text, rect, size, ink, HORIZONTAL_ALIGNMENT_CENTER)
	return wide
