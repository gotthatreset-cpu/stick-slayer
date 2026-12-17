class_name DockPage
extends Control
## One page of the dock. Built once, the first time it is looked at; after that
## refresh() is called when something has changed, at most four times a second,
## and only while it is the one showing.

const GAP := 8.0

var host: PanelHost
## Whether the numbers on it may be old.
var dirty: bool = true
var built: bool = false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	clip_contents = true
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


## Make what is on it. Once.
func build() -> void:
	pass


## Bring what is on it up to date.
func refresh() -> void:
	pass


## It has just been opened.
func shown() -> void:
	pass


## Is it wider than a phone's, or only taller? Wide, the dock is a sheet with
## twice the height.
func roomy() -> bool:
	return size.y > 560.0


# ------------------------------------------------------------------- parts

## A list that scrolls by finger and by wheel, with a column in it.
func list(top: float = 0.0, gap: int = 8) -> VBoxContainer:
	var scroll := UiTheme.scroller()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.offset_top = top
	scroll.scroll_deadzone = 10
	scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(scroll)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", gap)
	scroll.add_child(column)
	return column


## Space at the foot of a list, so that its last card clears the shadow.
func foot(column: Container, tall: float = 6.0) -> void:
	var space := Control.new()
	space.custom_minimum_size = Vector2(0.0, tall)
	space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(space)


## An ordinary button of the house.
static func button(words: String, colour: Color = UiTheme.BUTTON,
		across: float = 0.0) -> Button:
	var made := Button.new()
	made.text = words
	made.focus_mode = Control.FOCUS_NONE
	made.mouse_filter = Control.MOUSE_FILTER_PASS
	made.custom_minimum_size = Vector2(across, 48.0)
	made.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UiTheme.tint(made, colour, 12.0, 6.0)
	return made
