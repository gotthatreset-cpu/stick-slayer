class_name DockButton
extends Button
## A button that paints itself, can be held down to go on and on, and lets a
## finger that meant to scroll go by.

## Pressed once, or held: `again` is true for every time after the first.
signal pushed(again: bool)

const HOLD_FIRST := 0.40
const HOLD_NEXT := 0.16
const HOLD_FASTEST := 0.065

## Whether holding it down repeats.
var repeats: bool = false

var _held: float = 0.0
var _next: float = 0.0
var _gap: float = HOLD_NEXT
var _did: bool = false
var _told: Array = []


func _init() -> void:
	flat = true
	focus_mode = Control.FOCUS_NONE
	# So that the list underneath hears a finger that starts on a button.
	mouse_filter = Control.MOUSE_FILTER_PASS
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	button_down.connect(_on_down)
	button_up.connect(set_process.bind(false))
	pressed.connect(_on_pressed)


func _on_down() -> void:
	_held = 0.0
	_next = HOLD_FIRST
	_gap = HOLD_NEXT
	_did = false
	set_process(repeats)


func _on_pressed() -> void:
	if not _did:
		pushed.emit(false)


func _process(delta: float) -> void:
	if disabled or not is_pressed() or not is_visible_in_tree():
		set_process(false)
		return
	_held += delta
	if _held < _next:
		return
	_next = _held + _gap
	_gap = maxf(_gap * 0.88, HOLD_FASTEST)
	_did = true
	pushed.emit(true)


func _notification(what: int) -> void:
	if what == NOTIFICATION_READY:
		set_process(false)  # Having a _process switches it on.
	if what == NOTIFICATION_SCROLL_BEGIN or what == NOTIFICATION_DRAG_BEGIN:
		_did = true
		set_process(false)


## Redraw only when something it shows has changed. `what` is all of it.
func tell(what: Array) -> bool:
	if what == _told:
		return false
	_told = what
	queue_redraw()
	return true


## How far the face has gone down, 0 to 1.
func sunk() -> float:
	return 0.8 if get_draw_mode() in [DRAW_PRESSED, DRAW_HOVER_PRESSED] else 0.0


## Paint the block it stands on, and say where on it there is room.
func face(colour: Color, rim: Color, lip: Color, radius: float = 14.0,
		lip_size: float = 5.0) -> Rect2:
	var down := sunk()
	if down > 0.0:
		colour = colour.darkened(0.08)
	elif get_draw_mode() == DRAW_HOVER:
		colour = colour.lightened(0.06)
	draw_style_box(PageArt.block(colour, rim, lip, radius, lip_size, down),
		Rect2(Vector2.ZERO, size))
	return Rect2(0.0, lip_size * down, size.x, size.y - lip_size)
