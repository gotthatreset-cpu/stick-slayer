extends Node
## The game's look. Autoloaded as "UiTheme", first, so it is in place before
## any Control exists.
##
## Builds one Theme in code and assigns it to the window root, which every
## Control inherits. So the menus, the settings page, the shop and the HUD all
## pick it up without a single one of them knowing it exists - and restyling
## the whole game is editing this file.
##
## THE LOOK
##
## Black iron, dried blood, old bone and a little tarnished gold. Everything is made of
## ChunkyBox, a rounded block with a lit top edge and a darker lip under it, as
## solid as the low-poly world behind it. And three rules, which are what make
## it readable rather than merely colourful:
##
##   GOLD is Grit and the one thing to do next. One gold button to a screen,
##   or one for each thing that can be bought.
##   OXBLOOD is every other button; the panels are iron.
##   A CATEGORY has one colour - Strength's orange, Grip's blue - and it marks
##   the edges and the pictures, never the button.
##
## Built in code rather than as a .tres because a theme resource is two
## hundred lines of opaque sub-resources that no one can diff, and because the
## colours below want to be named constants other files can use.

# --- the palette ---
const BACKDROP := Color("#0f0b0e")
const PANEL := Color("#1f181c")
const PANEL_RAISED := Color("#2f2529")
## A button that is not the main one.
const BUTTON := Color("#5c262c")
const BORDER := Color("#4a393e")
const BORDER_BRIGHT := Color("#8c6a58")

const TEXT := Color("#ece0c8")
const TEXT_DIM := Color("#b3a692")
const TEXT_FAINT := Color("#7f7367")
## Words on gold.
const INK := Color("#1c0f08")

## Gold: Grit, and what to press.
const ACCENT := Color("#d9963a")
const ACCENT_DIM := Color("#7c4f1a")
const ACCENT_GLOW := Color("#f2c178")

const GOOD := Color("#93b862")
const BAD := Color("#e0574a")
const COLD := Color("#8fb4c8")
const STARDUST := Color("#bcb2a2")

# --- sizes ---
const FONT_SMALL := 14
const FONT_BODY := 16
const FONT_LABEL := 18
const FONT_HEADING := 21
const FONT_TITLE := 32
const FONT_HUGE := 54

const CORNER := 14

var theme: Theme
## The same letters, thicker: headings, buttons and numbers.
var heavy: FontVariation


func _ready() -> void:
	theme = build()
	# Applied to the window root, so every Control in every scene inherits it,
	# including ones built at runtime like the shop rows.
	get_tree().root.theme = theme
	# And to scenes loaded later - change_scene_to_file replaces the current
	# scene but not the root, so this only needs doing once.
	#
	# EXCEPT through a CanvasLayer. A Control only inherits from a parent that
	# is itself a Control or a Window, and the HUD, shop, pause menu and touch
	# buttons all hang off CanvasLayers inside a Node2D - so they call
	# apply_to() themselves. Without it every in-game button wore Godot's
	# default grey and "Buy" did not look like something you could press.

	# Every button in the game gives a little under the finger. Here, so that
	# no screen has to remember to ask for it.
	get_tree().node_added.connect(_on_node_added)


## Give the theme to every Control directly under a CanvasLayer.
func apply_to(layer: CanvasLayer) -> void:
	for child: Node in layer.get_children():
		if child is Control:
			(child as Control).theme = theme


# ------------------------------------------------------------------- building

func build() -> Theme:
	var t := Theme.new()
	var plain := FontVariation.new()
	plain.base_font = ThemeDB.fallback_font
	plain.variation_embolden = 0.25
	heavy = FontVariation.new()
	heavy.base_font = ThemeDB.fallback_font
	heavy.variation_embolden = 0.85
	t.default_font = plain
	t.default_font_size = FONT_BODY

	_style_buttons(t)
	_style_labels(t)
	_style_fields(t)
	_style_panels(t)
	_style_sliders(t)
	_style_toggles(t)
	_style_dropdowns(t)
	_style_scrolling(t)
	_style_progress(t)
	_style_tooltips(t)
	_style_dialogs(t)

	return t


## Every button that asks for nothing else is a purple one.
func _style_buttons(t: Theme) -> void:
	var looks := button_looks(BUTTON)
	for type: String in ["Button", "OptionButton", "MenuButton"]:
		for state: String in looks:
			t.set_stylebox(state, type, looks[state])
		t.set_stylebox("focus", type, _empty())
		t.set_color("font_color", type, TEXT)
		t.set_color("font_hover_color", type, Color.WHITE)
		t.set_color("font_pressed_color", type, ACCENT_GLOW)
		t.set_color("font_hover_pressed_color", type, ACCENT_GLOW)
		t.set_color("font_disabled_color", type, TEXT_FAINT)
		t.set_color("icon_disabled_color", type, Color(1.0, 1.0, 1.0, 0.45))
		t.set_font("font", type, heavy)
		t.set_font_size("font_size", type, FONT_BODY)
		t.set_constant("h_separation", type, 8)


func _style_labels(t: Theme) -> void:
	t.set_color("font_color", "Label", TEXT)
	t.set_font_size("font_size", "Label", FONT_BODY)
	t.set_color("font_outline_color", "Label", BACKDROP)

	t.set_color("default_color", "RichTextLabel", TEXT)
	t.set_font_size("normal_font_size", "RichTextLabel", FONT_SMALL)
	t.set_font_size("bold_font_size", "RichTextLabel", FONT_SMALL)


## Where one types.
func _style_fields(t: Theme) -> void:
	for state: String in ["normal", "focus", "read_only"]:
		var look := _flat(Color("#130d10"), 12)
		look.set_border_width_all(2)
		look.border_color = ACCENT if state == "focus" else BORDER_BRIGHT if state == "normal" else BORDER
		_margins(look, 14.0, 8.0)
		t.set_stylebox(state, "LineEdit", look)
	t.set_color("font_color", "LineEdit", TEXT)
	t.set_color("font_placeholder_color", "LineEdit", TEXT_FAINT)
	t.set_color("caret_color", "LineEdit", ACCENT_GLOW)
	t.set_color("selection_color", "LineEdit", Color(ACCENT_DIM, 0.8))
	t.set_font_size("font_size", "LineEdit", FONT_BODY)


func _style_panels(t: Theme) -> void:
	t.set_stylebox("panel", "PanelContainer", panel_look())
	t.set_stylebox("panel", "Panel", panel_look())

	# Popups (the dropdown list, dialogs) sit above everything, so they get a
	# brighter edge to lift them off whatever is behind.
	var popup := ChunkyBox.make(PANEL_RAISED, 12.0, 0.0).pad(8.0, 8.0)
	popup.rim = Color.TRANSPARENT
	popup.edge = BORDER_BRIGHT
	t.set_stylebox("panel", "PopupMenu", popup)
	t.set_stylebox("panel", "PopupPanel", popup)


## The knobs are drawn as SVG, which Godot redraws at whatever size the screen
## really is: a phone shows these at two and a half times a desktop's pixels.
func _style_sliders(t: Theme) -> void:
	var track := _flat(BACKDROP, 6)
	track.content_margin_top = 6.0
	track.content_margin_bottom = 6.0
	var filled := _flat(ACCENT, 6)
	filled.border_color = ACCENT_DIM
	filled.border_width_bottom = 3
	var knob := _svg(28, 30, (
		'<circle cx="14" cy="16" r="13" fill="#8f5a12"/>'
		+ '<circle cx="14" cy="13.5" r="13" fill="#ffe7a6"/>'
		+ '<circle cx="14" cy="14.5" r="12" fill="#ffc23d"/>'
		+ '<circle cx="14" cy="14.5" r="5" fill="#b9761a"/>'))

	for type: String in ["HSlider", "VSlider"]:
		t.set_stylebox("slider", type, track)
		t.set_stylebox("grabber_area", type, filled)
		t.set_stylebox("grabber_area_highlight", type, filled)
		t.set_icon("grabber", type, knob)
		t.set_icon("grabber_highlight", type, knob)
		t.set_icon("grabber_disabled", type, knob)


func _style_toggles(t: Theme) -> void:
	var on := _toggle("#b06a28", "#5c3412", 39, "#ece0c8")
	var off := _toggle("#171113", "#0c080a", 15, "#7f7367")
	for type: String in ["CheckButton", "CheckBox"]:
		for state: String in [
				"normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			t.set_stylebox(state, type, _empty())
		t.set_color("font_color", type, TEXT_DIM)
		t.set_color("font_hover_color", type, TEXT)
		t.set_color("font_pressed_color", type, ACCENT)
		t.set_font_size("font_size", type, FONT_BODY)
	for state: String in ["checked", "checked_mirrored", "checked_disabled"]:
		t.set_icon(state, "CheckButton", on)
		t.set_icon("un" + state, "CheckButton", off)


func _toggle(body: String, lip: String, at: int, knob: String) -> Texture2D:
	return _svg(54, 32, (
		'<rect x="0" y="2" width="54" height="30" rx="15" fill="%s"/>' % lip
		+ '<rect x="0" y="0" width="54" height="28" rx="14" fill="%s"/>' % body
		+ '<circle cx="%d" cy="15.5" r="11" fill="#000000" fill-opacity="0.3"/>' % at
		+ '<circle cx="%d" cy="13.5" r="11" fill="%s"/>' % [at, knob]))


func _style_dropdowns(t: Theme) -> void:
	t.set_color("font_color", "PopupMenu", TEXT)
	t.set_color("font_hover_color", "PopupMenu", Color.WHITE)
	t.set_color("font_separator_color", "PopupMenu", TEXT_FAINT)
	t.set_font_size("font_size", "PopupMenu", FONT_BODY)
	t.set_constant("v_separation", "PopupMenu", 12)
	t.set_stylebox("hover", "PopupMenu", _flat(BUTTON, 8))
	t.set_icon("arrow", "OptionButton", _svg(22, 16, (
		'<path d="M4 4 L11 11 L18 4" fill="none" stroke="#f2c178" stroke-width="4"'
		+ ' stroke-linecap="round" stroke-linejoin="round"/>')))
	t.set_constant("arrow_margin", "OptionButton", 14)
	var dot := _svg(20, 20, '<circle cx="10" cy="10" r="6" fill="#ffc23d"/>')
	var ring := _svg(20, 20,
		'<circle cx="10" cy="10" r="5" fill="none" stroke="#978abd" stroke-width="2"/>')
	t.set_icon("radio_checked", "PopupMenu", dot)
	t.set_icon("radio_unchecked", "PopupMenu", ring)


## A thick bar for a mouse, and a shadow at whichever end has more: a list on a
## phone gave no sign at all that it went on.
func _style_scrolling(t: Theme) -> void:
	var track := _flat(Color(BACKDROP, 0.55), 4)
	track.set_content_margin_all(4.0)
	for type: String in ["VScrollBar", "HScrollBar"]:
		t.set_stylebox("scroll", type, track)
		t.set_stylebox("scroll_focus", type, track)
		t.set_stylebox("grabber", type, _flat(BORDER_BRIGHT, 4))
		t.set_stylebox("grabber_highlight", type, _flat(ACCENT, 4))
		t.set_stylebox("grabber_pressed", type, _flat(ACCENT_GLOW, 4))
	t.set_constant("scrollbar_h_separation", "ScrollContainer", 8)
	t.set_constant("scrollbar_v_separation", "ScrollContainer", 8)
	t.set_color("scroll_hint_vertical_color", "ScrollContainer", Color(BACKDROP, 0.9))


func _style_progress(t: Theme) -> void:
	t.set_stylebox("background", "ProgressBar", _flat(BACKDROP, 7))
	t.set_stylebox("fill", "ProgressBar", _flat(GOOD, 7))
	t.set_color("font_color", "ProgressBar", TEXT)


func _style_tooltips(t: Theme) -> void:
	var box := ChunkyBox.make(BACKDROP, 10.0, 0.0).pad(14.0, 10.0)
	box.rim = Color.TRANSPARENT
	box.edge = BORDER_BRIGHT
	t.set_stylebox("panel", "TooltipPanel", box)
	t.set_color("font_color", "TooltipLabel", TEXT)
	t.set_font_size("font_size", "TooltipLabel", FONT_SMALL)


func _style_dialogs(t: Theme) -> void:
	t.set_stylebox("panel", "AcceptDialog", panel_look())
	t.set_color("title_color", "Window", TEXT)
	t.set_font_size("title_font_size", "Window", FONT_LABEL)
	t.set_stylebox("embedded_border", "Window", panel_look())


# ------------------------------------------------------------------ the looks

## The block a whole page or card of words stands on.
static func panel_look(across: float = 20.0, down: float = 18.0) -> ChunkyBox:
	var box := ChunkyBox.make(PANEL, 22.0, 6.0)
	box.rim = BORDER
	box.lip = Color("#1c1516")
	box.edge = Color("#171112")
	return box.pad(across, down)


## One thing in a list, on a panel. `accent` is its category's.
static func row_look(accent: Color = BORDER_BRIGHT) -> ChunkyBox:
	var box := ChunkyBox.make(PANEL_RAISED, 16.0, 4.0)
	box.rim = PANEL_RAISED.lerp(accent, 0.55)
	box.lip = Color("#221b1c")
	return box.pad(14.0, 12.0)


## A small dark capsule, for a figure on top of the world.
static func pill_look(across: float = 12.0, down: float = 4.0) -> StyleBoxFlat:
	var box := _flat(Color(BACKDROP, 0.80), 18)
	_margins(box, across, down)
	return box


## A button of one colour, in each of its states.
static func button_looks(colour: Color, across: float = 16.0, down: float = 8.0) -> Dictionary:
	var looks := {}
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var box := ChunkyBox.make(colour)
		match state:
			"hover":
				box = ChunkyBox.make(colour.lightened(0.12))
				box.lip = colour.darkened(0.42)
			"pressed", "hover_pressed":
				box = ChunkyBox.make(colour.darkened(0.10))
				box.lip = colour.darkened(0.48)
				box.sunk = 0.8
			"disabled":
				# Flat, and the colour of what it is on: there is nothing to press.
				box = ChunkyBox.make(Color("#3f3234"))
				box.lip = Color("#322729")
				box.rim = Color.TRANSPARENT
		looks[state] = box.pad(across, down)
	return looks


## Dress one button in a colour of its own. Dark words on a light colour.
static func tint(button: Button, colour: Color, across: float = 16.0, down: float = 8.0) -> void:
	var looks := button_looks(colour, across, down)
	for state: String in looks:
		button.add_theme_stylebox_override(state, looks[state])
	var words := INK if colour.get_luminance() > 0.5 else Color.WHITE
	for state: String in ["font_color", "font_hover_color", "font_pressed_color",
			"font_hover_pressed_color"]:
		button.add_theme_color_override(state, words)


## The one thing to do on this screen.
static func primary(button: Button) -> void:
	tint(button, ACCENT)


## Something that cannot be taken back.
static func danger(button: Button) -> void:
	tint(button, Color("#d8503f"))


## A picture on a button, as tall as `across`. The white ones take the colour
## of the words.
static func give_icon(
	button: Button, picture: Texture2D, across: int = 24, tinted: bool = true
) -> void:
	button.icon = picture
	button.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	button.add_theme_constant_override("icon_max_width", across)
	if not tinted:
		return
	var dark := button.has_theme_color_override("font_color") \
		and button.get_theme_color("font_color") == INK
	for state: String in ["icon_normal_color", "icon_hover_color", "icon_pressed_color",
			"icon_hover_pressed_color"]:
		button.add_theme_color_override(state, INK.lightened(0.08) if dark else Color.WHITE)


## Keep a button's picture right beside its words, the two centred together.
## Left to itself a Button centres the words alone, and leaves the picture out
## at the edge - fine down a list of them, odd on one by itself.
static func hug(button: Button) -> void:
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	if not button.has_meta("hugs"):
		button.set_meta("hugs", true)
		# Boxes of its own: the theme's belong to everybody. Made afresh rather
		# than copied, as a button not yet on the screen has no theme to copy.
		if not button.has_theme_stylebox_override("normal"):
			var looks := button_looks(BUTTON)
			for state: String in looks:
				button.add_theme_stylebox_override(state, looks[state])
		button.resized.connect(_hug_now.bind(button))
	_hug_now(button)


static func _hug_now(button: Button) -> void:
	var wide := button.get_theme_font("font").get_string_size(
		button.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, button.get_theme_font_size("font_size")).x
	if button.icon != null:
		wide += button.get_theme_constant("icon_max_width") \
			+ button.get_theme_constant("h_separation")
	var across := maxf(button.size.x, button.custom_minimum_size.x)
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var box := button.get_theme_stylebox(state)
		box.content_margin_left = maxf(floorf((across - wide) * 0.5), 4.0)
		box.content_margin_right = 0.0


# --------------------------------------------------------------------- motion

func _on_node_added(node: Node) -> void:
	var button := node as Button
	if button == null or button.has_meta("springy"):
		return
	button.set_meta("springy", true)
	button.button_down.connect(_squash.bind(button))
	button.button_up.connect(_spring.bind(button))


func _squash(button: Button) -> void:
	button.pivot_offset = button.size * 0.5
	button.create_tween().tween_property(button, "scale", Vector2(0.97, 0.94), 0.05)


func _spring(button: Button) -> void:
	if not button.is_inside_tree():
		return
	button.create_tween().tween_property(button, "scale", Vector2.ONE, 0.28) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Something jumping for joy where it stands.
static func pop(control: Control, by: float = 0.12) -> void:
	if not control.is_inside_tree():
		return
	control.pivot_offset = control.size * 0.5
	control.scale = Vector2.ONE * (1.0 + by)
	control.create_tween().tween_property(control, "scale", Vector2.ONE, 0.42) \
		.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## A panel arriving, with whatever is dimmed behind it.
static func arrive(panel: Control, dim: CanvasItem = null) -> void:
	panel.pivot_offset = panel.size * 0.5
	panel.scale = Vector2(0.94, 0.94)
	panel.modulate.a = 0.0
	var tween := panel.create_tween().set_parallel(true)
	tween.tween_property(panel, "scale", Vector2.ONE, 0.24) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(panel, "modulate:a", 1.0, 0.12)
	if dim != null:
		dim.modulate.a = 0.0
		tween.tween_property(dim, "modulate:a", 1.0, 0.16)


# --------------------------------------------------------------- helpers

static func _flat(fill: Color, corner: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.set_corner_radius_all(corner)
	return s


static func _svg(wide: int, tall: int, body: String) -> DPITexture:
	return DPITexture.create_from_string(
		'<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d">%s</svg>'
			% [wide, tall, body])


static func _empty() -> StyleBoxEmpty:
	return StyleBoxEmpty.new()


static func _margins(style: StyleBox, horizontal: float, vertical: float) -> void:
	style.content_margin_left = horizontal
	style.content_margin_right = horizontal
	style.content_margin_top = vertical
	style.content_margin_bottom = vertical


# ------------------------------------------------------- shared constructors
#
# The menus build a lot of headings and body text; these keep them consistent
# without every screen repeating the same four override calls.

func title(text: String) -> Label:
	return embolden(_label(text, FONT_TITLE, TEXT))


func heading(text: String) -> Label:
	return embolden(_label(text, FONT_HEADING, ACCENT))


static func body(text: String) -> Label:
	return _label(text, FONT_BODY, TEXT_DIM)


static func small(text: String) -> Label:
	return _label(text, FONT_SMALL, TEXT_FAINT)


func embolden(label: Label) -> Label:
	label.add_theme_font_override("font", heavy)
	return label


## The top of a page: its name, with its picture beside it.
func page_title(text: String, icon: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.add_child(UiIcons.image(icon, 34.0))
	row.add_child(title(text))
	return row


static func _label(text: String, size: int, colour: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", colour)
	return label


## A list that scrolls, and shows that it does.
static func scroller() -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.scroll_hint_mode = ScrollContainer.SCROLL_HINT_MODE_ALL
	return scroll


## A horizontal rule, for separating sections of a menu.
static func rule() -> Control:
	var line := Panel.new()
	line.add_theme_stylebox_override("panel", _flat(BORDER, 2))
	line.custom_minimum_size = Vector2(0.0, 3.0)
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return line
