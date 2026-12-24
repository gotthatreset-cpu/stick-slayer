class_name Curtain
extends CanvasLayer
## Down while the road is being got ready. On a slow phone or tablet the first
## pictures of it take seconds, and would show a bare sky with half a screen
## round it. A PC has it at once and does without.

const SMOOTH := 0.12  ## A frame shorter than this is one that had all it needed.
const ENOUGH := 5     ## So many of those in a row, and it goes up.
const LONGEST := 90   ## Frames, however long they take: never stuck behind it.

## Held down until the game it was let down for is there: see on().
var held: bool = false
var words: String = "He gets up..."

var _cloth: ColorRect
var _good: int = 0
var _frames: int = 0


## Down over what is on the screen now, and `then` once it can be seen.
static func over(tree: SceneTree, then: Callable) -> void:
	var one := Curtain.new()
	one.held = true
	tree.root.add_child(one)
	for _i in 3:
		await tree.process_frame
	then.call()


## The game is there: the one that is down may go up when it runs, and if none
## is, one comes down.
static func on(tree: SceneTree) -> void:
	var one := tree.get_first_node_in_group("curtain") as Curtain
	if one == null:
		one = Curtain.new()
		tree.root.add_child.call_deferred(one)
	one.held = false


func _ready() -> void:
	add_to_group("curtain")
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS
	_cloth = ColorRect.new()
	_cloth.color = Color("#0e0a0c")
	_cloth.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_cloth)
	_cloth.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var label := Label.new()
	label.text = words
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 24)
	label.add_theme_color_override("font_color", UiTheme.TEXT_DIM)
	_cloth.add_child(label)
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## Nothing can be pressed through it, Back and Esc included.
func _input(_event: InputEvent) -> void:
	get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if held:
		return
	_frames += 1
	# Two frames for everything to find its place, and then the fight waits.
	if _frames == 2:
		get_tree().paused = true
	_good = _good + 1 if delta < SMOOTH * Engine.time_scale and _frames > 2 else 0
	if _good < ENOUGH and _frames < LONGEST:
		return
	set_process(false)
	set_process_input(false)
	get_tree().paused = false
	_cloth.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var up := create_tween()
	up.tween_property(_cloth, "modulate:a", 0.0, 0.3)
	up.tween_callback(queue_free)
