class_name LooksPage
extends DockPage
## What he looks like. Nothing here makes him any stronger, and it says so.
## A tap tries a thing on; buying or wearing it takes the button.

var _mirror: Control
var _told: Control
## Upright there is no room beside him for it: how much Stardust there is.
var _purse: Control
var _act: Button
var _scroll: ScrollContainer
var _swatches: Array[LookSwatch] = []
var _chosen: Dictionary = {}


func build() -> void:
	_mirror = LookMirror.new()
	add_child(_mirror)
	_told = Control.new()
	_told.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_told.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_told.draw.connect(_draw_told)
	add_child(_told)
	_purse = Control.new()
	_purse.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_purse.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_purse.draw.connect(_draw_purse)
	add_child(_purse)
	_act = button("Wear", UiTheme.BUTTON)
	_act.pressed.connect(_on_act)
	add_child(_act)
	var column := list()
	_scroll = column.get_parent()
	for slot: Dictionary in Cosmetics.slots:
		var title := UiTheme.embolden(UiTheme._label(String(slot["name"]), 16, UiTheme.TEXT_DIM))
		title.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.add_child(title)
		var row := HFlowContainer.new()
		row.add_theme_constant_override("h_separation", 6)
		row.add_theme_constant_override("v_separation", 6)
		column.add_child(row)
		for item: Dictionary in Cosmetics.in_slot(String(slot["id"])):
			var swatch := LookSwatch.make(item, 66.0)
			swatch.pushed.connect(_choose.bind(item).unbind(1))
			row.add_child(swatch)
			_swatches.append(swatch)
	foot(column)
	_chosen = Cosmetics.definition(Cosmetics.equipped_in("outfit"))
	resized.connect(_lay)
	_lay()


func _lay() -> void:
	if _scroll == null or size.x < 8.0:
		return
	_scroll.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_purse.visible = not roomy()
	_purse.position = Vector2(6.0, 6.0)
	_purse.size = Vector2(150.0, 28.0)
	if roomy():
		# Him on the left with the words beside him, everything else under that.
		_mirror.position = Vector2.ZERO
		_mirror.size = Vector2(200.0, 250.0)
		_told.position = Vector2(212.0, 0.0)
		_told.size = Vector2(size.x - 212.0, 196.0)
		_act.position = Vector2(212.0, 202.0)
		_act.size = Vector2(size.x - 212.0, 48.0)
		_scroll.position = Vector2(0.0, 262.0)
		_scroll.size = Vector2(size.x, size.y - 262.0)
	else:
		var wide := 164.0
		_mirror.position = Vector2.ZERO
		_mirror.size = Vector2(wide, size.y - 142.0)
		_told.position = Vector2(0.0, size.y - 138.0)
		_told.size = Vector2(wide, 86.0)
		_act.position = Vector2(0.0, size.y - 50.0)
		_act.size = Vector2(wide, 48.0)
		_scroll.position = Vector2(wide + 10.0, 0.0)
		_scroll.size = Vector2(size.x - wide - 10.0, size.y)


func shown() -> void:
	_try({})


func refresh() -> void:
	for swatch: LookSwatch in _swatches:
		swatch.refresh(swatch.item["id"] == _chosen.get("id", ""))
	var id := String(_chosen["id"])
	if Cosmetics.is_equipped(id):
		_act.text = "Wearing it"
		_act.icon = null
		_act.disabled = true
	elif Cosmetics.is_owned(id):
		_act.text = "Put it on"
		_act.icon = null
		_act.disabled = false
		UiTheme.tint(_act, UiTheme.ACCENT, 10.0, 6.0)
	else:
		_act.text = str(Cosmetics.cost_of(id))
		_act.disabled = not Cosmetics.can_buy(id)
		UiTheme.tint(_act, UiTheme.STARDUST, 10.0, 6.0)
		UiTheme.give_icon(_act, UiIcons.of("stardust"), 28, false)
		for state: String in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_hover_pressed_color"]:
			_act.add_theme_color_override(state, PricePill.DUST_ON_DUST)
		UiTheme.hug(_act)
	if _act.icon == null:
		_act.alignment = HORIZONTAL_ALIGNMENT_CENTER
		for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
			var box := _act.get_theme_stylebox(state)
			box.content_margin_left = 6.0
			box.content_margin_right = 6.0
	_told.queue_redraw()
	_purse.queue_redraw()


func _choose(item: Dictionary) -> void:
	AudioManager.click()
	_chosen = item
	_try(item)
	refresh()


func _try(item: Dictionary) -> void:
	if item.is_empty():
		(_mirror as LookMirror).as_he_is()
	elif _mirror.has_method("try_on"):
		_mirror.call("try_on", item)


func _on_act() -> void:
	var id := String(_chosen["id"])
	if Cosmetics.is_owned(id):
		Cosmetics.equip(id)
		AudioManager.click()
	elif Cosmetics.buy(id):
		AudioManager.play("chime_great", 0.6)
		EventBus.screen_flash_requested.emit(Color(0.82, 0.76, 1.0, 0.12), 0.25)
	else:
		return
	_try({})
	UiTheme.pop(_mirror, 0.04)
	refresh()


## On a path he looks like what he has become, unless he was told not to.
static func hidden_by_path() -> bool:
	return not Hero.path.is_empty() and Hero.path_face


func _draw_purse() -> void:
	var words := Num.format(Hero.stardust)
	var wide := PageArt.width(words, 16) + 42.0
	_purse.draw_style_box(PageArt.flat(Color(UiTheme.BACKDROP, 0.85), 14.0), Rect2(0.0, 0.0, wide, 28.0))
	UiIcons.paint(_purse, "stardust", Rect2(6.0, 3.0, 22.0, 22.0))
	PageArt.line(_purse, words, Rect2(31.0, 0.0, wide - 34.0, 28.0), 16, UiTheme.TEXT)


func _draw_told() -> void:
	var wide := _told.size.x
	var y := 0.0
	if roomy():
		UiIcons.paint(_told, "stardust", Rect2(0.0, 0.0, 28.0, 28.0))
		PageArt.line(_told, "%s Stardust" % Num.format(Hero.stardust), Rect2(34.0, 0.0, wide - 34.0, 28.0), 18,
			UiTheme.STARDUST.lightened(0.2))
		PageArt.lines(_told, "None of this makes him stronger. Only harder to forget." if not hidden_by_path()
			else "To see these, tap his portrait on the skill tree and choose \"Own gear\".",
			Rect2(0.0, 32.0, wide, 40.0), 14, UiTheme.TEXT_FAINT)
		y = 84.0
	PageArt.line(_told, String(_chosen["name"]), Rect2(0.0, y, wide, 24.0), 19 if roomy() else 17, UiTheme.TEXT)
	PageArt.lines(_told, String(_chosen["desc"]), Rect2(0.0, y + 25.0, wide, _told.size.y - y - 27.0),
		15 if roomy() else 14, UiTheme.TEXT_DIM)
