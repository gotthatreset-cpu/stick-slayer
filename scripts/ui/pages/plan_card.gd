class_name PlanCard
extends DockPage
## The plans for the skill tree: which one, whether his points go into it by
## themselves, ready-made ones, and one to copy or paste. Lies over TreePage.

## What is on the clipboard; a test puts something else here.
var paste: Callable = DisplayServer.clipboard_get
var copy: Callable = DisplayServer.clipboard_set

var tree: TreePage
var _plans: Array[Button] = []
var _switch: CheckButton
var _head: Control
var _ready_made: Array[Button] = []
var _clear: Button
var _copy: Button
var _word: Label
var _sure: bool = false


func build() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var column := list(0.0, 7)
	var top := _row(column)
	for i in Planner.PLANS:
		_plans.append(_put(top, "", UiTheme.BUTTON, _on_plan.bind(i)))
	_put(top, "Close", UiTheme.BUTTON.darkened(0.2), func() -> void: hide())
	_head = Control.new()
	_head.custom_minimum_size = Vector2(0.0, 58.0)
	_head.mouse_filter = Control.MOUSE_FILTER_PASS
	_head.draw.connect(_draw_head)
	column.add_child(_head)
	_switch = CheckButton.new()
	_switch.focus_mode = Control.FOCUS_NONE
	_switch.mouse_filter = Control.MOUSE_FILTER_PASS
	_switch.size = Vector2(72.0, 48.0)
	_switch.toggled.connect(func(on: bool) -> void:
		AudioManager.click()
		Hero.plan_on = on
		if on and Planner.follow():
			AudioManager.play("chime_good", 0.7)
		_news(""))
	_head.add_child(_switch)
	_head.resized.connect(func() -> void: _switch.position = Vector2(_head.size.x - 80.0, 3.0))
	var draw_it := _put(_row(column), "Draw it on the tree", UiTheme.ACCENT, func() -> void:
		hide()
		tree.start_planning())
	draw_it.name = "Draw"
	var row: HBoxContainer
	for which: String in Planner.WANTS:
		if _ready_made.size() % 2 == 0:
			row = _row(column)
		_ready_made.append(_put(row, String(Planner.WANTS[which]["name"]), UiTheme.BUTTON, _on_ready_made.bind(which)))
	row = _row(column)
	_copy = _put(row, "Copy", UiTheme.BUTTON.darkened(0.2), func() -> void:
		copy.call(Planner.as_text(Planner.current()))
		_news("Copied. Paste it into a message, and somebody else can use it."))
	_put(row, "Paste", UiTheme.BUTTON.darkened(0.2), _on_paste)
	_clear = _put(row, "Empty it", UiTheme.BAD.darkened(0.4), _on_clear)
	_word = Label.new()
	_word.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_word.add_theme_font_size_override("font_size", 14)
	_word.add_theme_color_override("font_color", UiTheme.ACCENT_GLOW)
	column.add_child(_word)
	foot(column)


func _row(column: Container) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	column.add_child(row)
	return row


func _put(row: Container, words: String, colour: Color, what: Callable) -> Button:
	var made := button(words, colour)
	made.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	made.clip_text = true
	made.add_theme_font_size_override("font_size", 15)
	made.pressed.connect(func() -> void:
		AudioManager.click()
		what.call())
	row.add_child(made)
	return made


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), UiTheme.PANEL)


func open() -> void:
	show()
	_news("")


func _news(words: String) -> void:
	_sure = false
	_word.text = words
	tree.plan_changed()
	refresh()


func refresh() -> void:
	for i in _plans.size():
		_plans[i].text = "Plan %d" % (i + 1)
		UiTheme.tint(_plans[i], UiTheme.ACCENT if i == Hero.tree_plan else UiTheme.BUTTON, 6.0, 6.0)
	_switch.set_pressed_no_signal(Hero.plan_on)
	_copy.disabled = Planner.current().is_empty()
	_clear.disabled = Planner.current().is_empty()
	_clear.text = "Sure?" if _sure else "Empty it"
	_head.queue_redraw()


func _draw_head() -> void:
	_head.draw_style_box(PageArt.flat(Color(UiTheme.BACKDROP, 0.7), 14.0), Rect2(Vector2.ZERO, _head.size))
	var many := Planner.current().size()
	var left := Planner.to_go()
	var across := _head.size.x - 100.0
	PageArt.line(_head, "Points go into this plan" if Hero.plan_on else "Spend my points for me",
		Rect2(14.0, 6.0, across, 24.0), 17, UiTheme.TEXT)
	var words := "Nothing in it yet. Draw one, or take a ready one."
	if many > 0:
		words = "All %d stars of it learnt" % many if left == 0 else "%d stars, %d to go. Next: %s" % [
			many, left, Content.tree_node(Planner.next())["name"]]
	PageArt.line(_head, words, Rect2(14.0, 31.0, across, 20.0), 14, UiTheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, false)


# -------------------------------------------------------------------- pressed

func _on_plan(which: int) -> void:
	Hero.tree_plan = which
	_news("")


func _on_ready_made(which: String) -> void:
	_put_in(Planner.ready_made(which), "%s: %s" % [Planner.WANTS[which]["name"], Planner.WANTS[which]["words"]])


func _on_paste() -> void:
	var plan := Planner.from_text(String(paste.call()))
	if plan.is_empty():
		_news("There is no plan on the clipboard. One begins with %s" % Planner.MARK.left(-1))
		return
	_put_in(plan, "Pasted: %d stars." % plan.size())


## In the one he looks at, or, if that has something in it, in an empty one.
func _put_in(plan: Array, words: String) -> void:
	if not Planner.current().is_empty():
		for i in Planner.PLANS:
			if (Hero.tree_plans[i] as Array).is_empty():
				Hero.tree_plan = i
				break
	if not Planner.current().is_empty():
		_news("All three plans have something in them. Empty one first.")
		return
	Hero.tree_plans[Hero.tree_plan] = plan
	_news(words)


func _on_clear() -> void:
	if not _sure:
		_sure = true
		refresh()
		return
	Hero.tree_plans[Hero.tree_plan] = []
	_news("")
