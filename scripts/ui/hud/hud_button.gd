class_name HudButton
extends Button
## A small chunky button with a picture, and perhaps a word under it. It can be
## hit a little outside its edges, as thumbs are rounder than buttons are.

var icon_name: String = ""
var caption: String = "": set = _set_caption
## How far outside it still counts.
var reach: float = 5.0
var tint := Color.WHITE

var _face := Color.TRANSPARENT


static func make(new_icon: String, hint: String, what: Callable, face := UiTheme.BUTTON) -> HudButton:
	var button := HudButton.new()
	button.icon_name = new_icon
	button.tooltip_text = hint
	button.focus_mode = Control.FOCUS_NONE
	button.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	button.paint_as(face)
	button.pressed.connect(what)
	return button


func paint_as(face: Color) -> void:
	if face == _face:
		return
	_face = face
	var looks := UiTheme.button_looks(face, 4.0, 4.0)
	for state: String in looks:
		(looks[state] as ChunkyBox).radius = 13.0
		add_theme_stylebox_override(state, looks[state])
	queue_redraw()


func _set_caption(words: String) -> void:
	if words != caption:
		caption = words
		queue_redraw()


func _has_point(point: Vector2) -> bool:
	return Rect2(Vector2.ZERO, size).grow(reach).has_point(point)


func _draw() -> void:
	var sunk := 4.0 if button_pressed or get_draw_mode() == DRAW_PRESSED else 0.0
	var face := Rect2(0.0, sunk, size.x, size.y - 5.0)
	var faint := Color(1.0, 1.0, 1.0, 0.30) if disabled else tint
	var low := 15.0 if not caption.is_empty() else 0.0
	var across := minf(face.size.x - 10.0, face.size.y - low - 8.0)
	UiIcons.paint(self, icon_name, Rect2(
		(size.x - across) * 0.5, face.position.y + (face.size.y - low - across) * 0.5 + 0.5,
		across, across), faint)
	if low > 0.0:
		HudDraw.words(self, caption, Rect2(
			2.0, face.end.y - low - 2.0, size.x - 4.0, low), 12, faint, HudDraw.CENTRE)
