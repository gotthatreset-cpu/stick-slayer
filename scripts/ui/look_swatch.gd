class_name LookSwatch
extends DockButton
## One thing on the Looks page, small: the hat itself, or a cape, a glove, a
## cloud of dust or him in its colour. Tapping it tries it on.

const SHAPES := {
	"outfit": "look_outfit", "cape": "look_cape", "gloves": "look_glove", "trail": "look_trail",
}

var item: Dictionary = {}
var owned: bool = false
var worn: bool = false
var chosen: bool = false


static func make(new_item: Dictionary, across: float) -> LookSwatch:
	var swatch := LookSwatch.new()
	swatch.item = new_item
	swatch.custom_minimum_size = Vector2(across, across + 8.0)
	return swatch


func refresh(now_chosen: bool) -> void:
	var id := String(item["id"])
	owned = Cosmetics.is_owned(id)
	worn = Cosmetics.is_equipped(id)
	chosen = now_chosen
	tell([owned, worn, chosen, Cosmetics.can_buy(id)])


func _draw() -> void:
	var rim := Color.WHITE if chosen else UiTheme.GOOD if worn else UiTheme.PANEL_RAISED.lightened(0.18)
	var box := Rect2(Vector2.ZERO, size)
	if chosen or worn:
		draw_style_box(PageArt.flat(rim, 14.0), box)
		box = box.grow(-3.0)
	draw_style_box(PageArt.block(UiTheme.PANEL_RAISED if owned else UiTheme.PANEL.darkened(0.1),
		UiTheme.PANEL_RAISED.lightened(0.16), Color("#1d1440"), 11.0, 4.0, sunk()), box)
	var across := size.x - 22.0
	var place := Rect2(11.0, 6.0, across, across)
	_picture(place)
	var foot := Rect2(4.0, size.y - 25.0, size.x - 8.0, 18.0)
	if worn:
		PageArt.line(self, "on", foot, 13, UiTheme.GOOD, HORIZONTAL_ALIGNMENT_CENTER)
	elif not owned:
		var words := str(int(item["cost"]))
		var wide := PageArt.width(words, 14) + 18.0
		var x := (size.x - wide) * 0.5
		UiIcons.paint(self, "stardust", Rect2(x, foot.position.y + 1.0, 16.0, 16.0))
		PageArt.line(self, words, Rect2(x + 18.0, foot.position.y, wide, 18.0), 14,
			UiTheme.STARDUST.lightened(0.25) if Cosmetics.can_buy(String(item["id"])) else UiTheme.TEXT_FAINT)


func _picture(place: Rect2) -> void:
	var id := String(item["id"])
	if item.has("picture"):  # A hat: its own picture, from the gear sheet.
		draw_texture_rect(GearIcons.of("hat", int(item["picture"])), place, false)
		return
	if TreeIcons.has(id):
		TreeIcons.paint(self, id, place)
		return
	var shape := String(SHAPES.get(item["slot"], ""))
	var hex := String(item.get("colour", item.get("glove", "")))
	if hex.is_empty():
		hex = String(item.get("skin", ""))
	if hex == "rainbow":
		# Once for each colour, every slice of him in another.
		var from := TreeIcons.region(shape)
		for k in 8:
			draw_texture_rect_region(TreeIcons.SHEET,
				Rect2(place.position + Vector2(0.0, place.size.y * k / 8.0), Vector2(place.size.x, place.size.y / 8.0)),
				Rect2(from.position + Vector2(0.0, from.size.y * k / 8.0), Vector2(from.size.x, from.size.y / 8.0)),
				Color.from_hsv(k / 8.0, 0.60, 1.0))
	elif hex.is_valid_html_color():
		# Near black would be a hole in the card.
		var colour := Color(hex)
		TreeIcons.paint(self, shape, place, colour.lightened(0.30) if colour.get_luminance() < 0.22 else colour)
		if item.has("lining"):
			draw_circle(place.position + place.size * Vector2(0.80, 0.78), 6.0, Color(String(item["lining"])), true, -1.0, true)
	else:
		# The one that is nothing at all.
		var middle := place.get_center()
		draw_arc(middle, 13.0, 0.0, TAU, 28, UiTheme.TEXT_FAINT, 4.0, true)
		draw_line(middle + Vector2(-9.0, 9.0), middle + Vector2(9.0, -9.0), UiTheme.TEXT_FAINT, 4.0, true)
