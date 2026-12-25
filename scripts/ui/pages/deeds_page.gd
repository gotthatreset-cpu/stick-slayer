class_name DeedsPage
extends DockPage
## What he has to be proud of, the nearest to done first and the done ones last.

const COLOURS := {
	"fight": Color("#c8562c"), "road": Color("#4c8a84"), "gear": Color("#c9952e"),
	"learn": Color("#8478a8"), "clan": Color("#8a3a3a"), "silly": Color("#a84a5c"),
}

var _head: Control
var _column: VBoxContainer
var _rows: Dictionary = {}  # id -> Row
var _earned: int = -1


func build() -> void:
	_head = Control.new()
	_head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_head.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_head.offset_bottom = 46.0
	_head.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_head.draw.connect(_draw_head)
	add_child(_head)
	_column = list(52.0, 7)
	for data: Dictionary in Achievements.achievements:
		var row := Row.new()
		row.data = data
		_column.add_child(row)
		_rows[String(data["id"])] = row
	foot(_column)


func shown() -> void:
	_sort()
	(_column.get_parent() as ScrollContainer).scroll_vertical = 0


func refresh() -> void:
	for id: String in _rows:
		(_rows[id] as Row).refresh()
		(_rows[id] as Row).visible = _has_got_to((_rows[id] as Row).data)
	if Achievements.earned_count() != _earned:
		_earned = Achievements.earned_count()
		_head.queue_redraw()
		_sort()


## Nothing is said of what he does not know there is.
static func _has_got_to(data: Dictionary) -> bool:
	if Achievements.is_earned(String(data["id"])):
		return true
	match String(data["stat"]):
		"ascensions", "spirits_raised", "crowns":
			return Unlocks.has("ascension")
		"transcensions":
			return Unlocks.has("transcension")
		"cosmetics_owned":
			return Unlocks.has("looks")
	return data["category"] != "clan" or Unlocks.has("clan")


## Not while he is reading, only when the page is opened or a deed is done.
func _sort() -> void:
	var order: Array[Array] = []
	for id: String in _rows:
		var done := Achievements.is_earned(id)
		order.append([1 if done else 0,
			-Achievements.earned_at(id) if done else -Achievements.progress_of(id), order.size(), id])
	order.sort()
	for i in order.size():
		_column.move_child(_rows[order[i][3]], i)


func _draw_head() -> void:
	var wide := _head.size.x
	_head.draw_style_box(PageArt.flat(Color(UiTheme.BACKDROP, 0.7), 14.0), Rect2(0.0, 0.0, wide, 44.0))
	TreeIcons.paint(_head, "tab_deeds", Rect2(8.0, 4.0, 36.0, 36.0))
	var words := "%d of %d deeds" % [Achievements.earned_count(), Achievements.count()]
	var across := PageArt.line(_head, words, Rect2(52.0, 0.0, 180.0, 44.0), 17, UiTheme.TEXT)
	var bar := Rect2(66.0 + across, 16.0, wide - across - 82.0, 12.0)
	var share := Achievements.earned_count() / maxf(Achievements.count(), 1.0)
	_head.draw_style_box(PageArt.flat(UiTheme.BACKDROP, 6.0), bar)
	if share * bar.size.x > 12.0:
		_head.draw_style_box(PageArt.flat(UiTheme.ACCENT, 6.0),
			Rect2(bar.position, Vector2(roundf(bar.size.x * share), 12.0)))


class Row:
	extends Control

	var data: Dictionary = {}
	var _told: Array = []

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_PASS
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		custom_minimum_size = Vector2(0.0, 76.0)

	func refresh() -> void:
		var id := String(data["id"])
		var now := [Achievements.is_earned(id), Achievements.progress_text(id)]
		if now != _told:
			_told = now
			queue_redraw()

	func _draw() -> void:
		var id := String(data["id"])
		var done := Achievements.is_earned(id)
		var share := Achievements.progress_of(id)
		var accent: Color = COLOURS.get(data["category"], UiTheme.BORDER_BRIGHT)
		draw_style_box(PageArt.block(UiTheme.PANEL.lightened(0.03) if done else UiTheme.PANEL_RAISED,
			UiTheme.PANEL_RAISED.lerp(accent, 0.25 if done else 0.7), Color("#201819"), 14.0, 4.0),
			Rect2(Vector2.ZERO, size))
		PageArt.plate(self, TreeIcons.of(String(data.get("icon", "tab_deeds"))), Rect2(9.0, 10.0, 52.0, 52.0),
			accent, Color.WHITE if share > 0.0 or done else Color(0.60, 0.57, 0.53))
		var across := size.x - 71.0 - 74.0
		PageArt.line(self, String(data["name"]), Rect2(71.0, 6.0, across, 22.0), 16,
			UiTheme.TEXT_DIM if done else UiTheme.TEXT)
		var dust := int((data["reward"] as Dictionary).get("stardust", 0))
		if done:
			PageArt.line(self, String(data["desc"]), Rect2(71.0, 29.0, across, 20.0), 14, UiTheme.TEXT_FAINT,
				HORIZONTAL_ALIGNMENT_LEFT, false)
			PageArt.tag(self, "Done", Vector2(size.x - 12.0, 24.0), 14, UiTheme.GOOD, UiTheme.INK, true)
			return
		PageArt.line(self, String(data["desc"]), Rect2(71.0, 27.0, across, 20.0), 14, UiTheme.TEXT_DIM,
			HORIZONTAL_ALIGNMENT_LEFT, false)
		UiIcons.paint(self, "stardust", Rect2(size.x - 66.0, 9.0, 26.0, 26.0))
		PageArt.line(self, "+%d" % dust, Rect2(size.x - 39.0, 9.0, 32.0, 26.0), 17, UiTheme.STARDUST.lightened(0.2))
		var told := Achievements.progress_text(id)
		var words := minf(PageArt.width(told, 13), 150.0) + 4.0
		var bar := Rect2(71.0, 53.0, size.x - 71.0 - words - 20.0, 9.0)
		draw_style_box(PageArt.flat(UiTheme.BACKDROP, 4.5), bar)
		if share * bar.size.x > 9.0:
			draw_style_box(PageArt.flat(accent, 4.5), Rect2(bar.position, Vector2(roundf(bar.size.x * share), 9.0)))
		PageArt.line(self, told, Rect2(size.x - words - 11.0, 48.0, words, 18.0), 13, UiTheme.TEXT_DIM)
