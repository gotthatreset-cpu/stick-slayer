class_name SkillSlot
extends Control
## One skill in the row: a framed square that is its own clock. It drains like
## a pie while it waits, burns down round its edge while it works, and shakes
## its head when there is not enough to pay with.
##
## Touches are read here rather than through a Button, as Godot makes clicks
## only of the FIRST finger, and the first finger is usually busy with the
## monster.

## Held this long the touch is a question and no longer a press, and held this
## long it is an order to Autopilot.
const LONG_PRESS := 0.35
const VERY_LONG := 1.1
const ENERGY := Color("#ffb43a")
const MANA := Color("#63b8ff")

var id: String = ""
var bar: SkillBar
## The side of the square. The control itself is the whole cell round it.
var side: float = 52.0
## Not learned yet; the first of those is hinted at.
var known: bool = false
var next_up: bool = false
var key: String = ""

var _colour := Color.WHITE
var _frame: ChunkyBox
var _energy: float = 0.0
var _mana: float = 0.0
## What it looked like when it was last drawn, so that it is drawn only when
## that has changed.
var _state: int = -1
var _pop: float = 0.0
var _shake: float = 0.0
var _ready_flash: float = 0.0
## How long a finger has been on it, or -1; and whether it is still over it.
var _held: float = -1.0
var _over_it: bool = true
var _hover: bool = false


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_frame = ChunkyBox.make(UiTheme.PANEL, 12.0, 4.0)
	_frame.edge = Color("#171112")
	_frame.edge_width = 2.5
	mouse_entered.connect(func() -> void: _hover = true; queue_redraw())
	mouse_exited.connect(func() -> void: _hover = false; queue_redraw())


func setup(new_id: String, new_bar: SkillBar) -> void:
	id = new_id
	bar = new_bar
	_colour = SkillIcons.colour_of(id)
	_price()


func _price() -> void:
	_energy = Hero.skill_cost(id, "energy")
	_mana = Hero.skill_cost(id, "mana")


func learn(is_known: bool, is_next: bool) -> void:
	if is_known and not known and _state >= 0:
		_pop = 1.0
		_ready_flash = 1.0
	known = is_known
	next_up = is_next
	tooltip_text = "" if known or not next_up else \
		"%s\nIt is in the tree." % Content.skill(id)["name"]
	_price()
	_state = -1


## Somebody is asking about it: the mouse is on it, or a finger stays there.
## The bar shows what it would cost.
func asking() -> bool:
	return known and visible and (_hover and not Platform.is_handheld() or _held >= 0.0 and _over_it)


## 0 to 1: how near a finger that stays is to calling Autopilot.
func ordering() -> float:
	if not Hero.has_autopilot() or _held < LONG_PRESS:
		return 0.0
	return clampf((_held - LONG_PRESS) / (VERY_LONG - LONG_PRESS), 0.0, 1.0)


## The middle of the square, in this control.
func middle() -> Vector2:
	return Vector2(size.x * 0.5, size.y - side * 0.5)


func square() -> Rect2:
	return Rect2(middle() - Vector2.ONE * side * 0.5, Vector2.ONE * side)


# ------------------------------------------------------------------- pressing

func _gui_input(event: InputEvent) -> void:
	var touch := event as InputEventScreenTouch
	var click := event as InputEventMouseButton
	if event is InputEventScreenDrag or event is InputEventMouseMotion:
		if _held >= 0.0:
			_over_it = Rect2(Vector2.ZERO, size).grow(14.0).has_point(event.position)
		return
	if touch != null:
		_press(touch.pressed)
		_hover = _hover and touch.pressed  # A finger that has gone points at nothing.
		accept_event()
	elif click != null:
		accept_event()
		if click.device == InputEvent.DEVICE_ID_EMULATION:
			return  # The same finger again, dressed up as a mouse.
		if click.button_index == MOUSE_BUTTON_LEFT:
			_press(click.pressed)
		elif click.button_index == MOUSE_BUTTON_RIGHT and click.pressed:
			_toggle_auto()


func _press(down: bool) -> void:
	if not known:
		if down and next_up:
			bar.want_tree.emit()
		return
	if down:
		_pop = maxf(_pop, 0.6)
		_held = 0.0
		_over_it = true
	elif _held >= 0.0:
		# It works when the finger goes up, so that one can look at the price
		# first and slide off, or stay, and have nothing happen.
		var meant := _over_it and _held < LONG_PRESS
		_held = -1.0
		if meant:
			bar.use(id)


func _toggle_auto() -> void:
	if not known or not Hero.has_autopilot():
		return
	Hero.auto_skills[id] = not bool(Hero.auto_skills.get(id, false))
	AudioManager.click()
	_pop = 1.0
	_state = -1
	EventBus.stats_changed.emit()


func refuse() -> void:
	_shake = 1.0


func used() -> void:
	_pop = 1.0


func is_back() -> void:
	_ready_flash = 1.0
	_pop = maxf(_pop, 0.7)


# -------------------------------------------------------------------- drawing

func _process(delta: float) -> void:
	if _held >= 0.0 and (Hero.ui_blocking or not is_visible_in_tree()):
		_held = -1.0  # Whatever came over it has the finger now.
	if _held >= 0.0:
		var before := _held
		_held += delta
		if not Hero.has_autopilot():
			_held = minf(_held, LONG_PRESS)
		elif before < VERY_LONG and _held >= VERY_LONG and _over_it:
			_toggle_auto()
	var moving := _pop > 0.0 or _shake > 0.0 or _ready_flash > 0.0
	_pop = maxf(_pop - delta * 4.5, 0.0)
	_shake = maxf(_shake - delta * 3.2, 0.0)
	_ready_flash = maxf(_ready_flash - delta * 2.2, 0.0)
	var now := _look_now()
	if moving or now != _state:
		_state = now
		queue_redraw()


## Everything that can be seen, in one number.
func _look_now() -> int:
	if not known:
		return 2 if next_up else 1
	var left := float(Hero.cooldowns.get(id, 0.0))
	var on := _running()
	return hash([ceili(left * 12.0), roundi(on * 40.0), _can_pay(),
		bool(Hero.auto_skills.get(id, false)) and Hero.has_autopilot(), _count()])


## How much of its work is still to come, 0 to 1. A storm has no end but the
## one he gives it.
func _running() -> float:
	match id:
		"heavy":
			return Hero.heavy_hits / maxf(
				Hero.skill_number(id, "hits") + Hero.stat("heavy_hits"), 1.0)
		"titan":
			return float(Hero.titan_hits)
	if not Hero.active.has(id):
		return 0.0
	var left := float(Hero.active[id])
	if is_inf(left):
		return 1.0
	var more := {"warcry": "cry_time", "fortune": "fortune_time", "quickstep": "quick_time"}
	return clampf(left / maxf(Hero.skill_number(id, "seconds")
		+ Hero.stat(String(more.get(id, ""))), 1.0), 0.02, 1.0)


## What is written on it while it works.
func _count() -> String:
	if id == "heavy" and Hero.heavy_hits > 0:
		return "x%d" % Hero.heavy_hits
	if id == "titan" and Hero.titan_hits > 0:
		return "x%d" % Hero.titan_hits
	if Hero.active.has(id):
		var left := float(Hero.active[id])
		return "on" if is_inf(left) else str(ceili(left))
	return ""


func _can_pay() -> bool:
	return Hero.energy >= _energy and Hero.mana >= _mana


func _draw() -> void:
	var box := square()
	if _shake > 0.0:
		box.position.x += sin(_shake * 24.0) * 4.0 * _shake
	if _pop > 0.0:
		box = box.grow(side * 0.07 * sin(_pop * PI))
	if not known:
		_draw_empty(box)
		return
	var left := float(Hero.cooldowns.get(id, 0.0))
	var count := _count()
	var working := not count.is_empty()
	var waiting := left > 0.0 and not working
	var pays := _can_pay()
	var bright := not waiting and (pays or working)
	var face := _colour.darkened(0.34 if bright else 0.66)
	_frame.face = face.lightened(0.10) if _hover else face
	_frame.rim = _colour.lightened(0.35) if bright else _colour.darkened(0.35)
	_frame.lip = _colour.darkened(0.62 if bright else 0.82)
	_frame.edge = Color("#171112")
	if _shake > 0.0:
		_frame.edge = Color("#171112").lerp(Color("#ff4a3a"), minf(_shake * 1.6, 1.0))
	draw_style_box(_frame, box.grow(-1.0))
	var inner := Rect2(box.position + Vector2(4.0, 3.0), box.size - Vector2(8.0, 10.0))
	# --- the picture ---
	var shade := Color.WHITE
	if not bright:
		shade = Color(0.62, 0.59, 0.55) if pays else \
			Color(0.62, 0.52, 0.42) if _energy > 0.0 else Color(0.48, 0.56, 0.78)
	var big := inner.size.y * 1.10
	SkillIcons.paint(self, id, Rect2(
		inner.get_center() - Vector2(big, big) * 0.5, Vector2(big, big)), shade)
	# --- waiting ---
	if waiting:
		_sweep(box.grow(-3.5).grow_side(SIDE_BOTTOM, -3.0),
			clampf(left / maxf(Battle.cooldown_of(id), 0.1), 0.0, 1.0))
		HudDraw.words(self, str(ceili(left)) if left >= 1.0 else "%.1f" % left,
			inner, roundi(side * 0.42), Color.WHITE, HudDraw.CENTRE, 7)
	elif working:
		_burn(box.grow(-1.0), _running())
		_tag(box, count, UiTheme.GOOD)
	elif not waiting:
		_price_tag(box, not pays)
	if _ready_flash > 0.0:
		HudDraw.block(self, box.grow(-2.0), Color(1.0, 1.0, 1.0, _ready_flash * 0.75), 11.0)
	if bool(Hero.auto_skills.get(id, false)) and Hero.has_autopilot():
		_draw_badge(box)
	if not key.is_empty():
		_draw_key(box)


## One he has not learned: an empty frame, and what comes next, faintly.
func _draw_empty(box: Rect2) -> void:
	box = box.grow(-1.0)
	HudDraw.block(self, box, Color("#171112"), 13.0)
	HudDraw.block(self, box.grow(-2.5), Color("#423537"), 11.0)
	HudDraw.block(self, box.grow(-5.0), Color("#201819"), 9.0)
	if next_up:
		var big := side * 0.74
		SkillIcons.paint(self, id, Rect2(box.get_center() - Vector2(big, big) * 0.5,
			Vector2(big, big)), Color(0.59, 0.56, 0.52, 0.34))
		var lock := side * 0.38
		UiIcons.paint(self, "lock", Rect2(
			box.end - Vector2(lock + 4.0, lock + 5.0), Vector2(lock, lock)))
	if not key.is_empty() and bar.wide:
		_draw_key(box)


## The dark slice that gets smaller: a pie, but as large as the square.
func _sweep(box: Rect2, share: float) -> void:
	var shade := Color(0.05, 0.04, 0.05, 0.66)
	if share > 0.995:
		HudDraw.block(self, box, shade, 9.0)
		return
	var half := box.size * 0.5
	var points := PackedVector2Array([box.get_center()])
	# Backwards from the top, with the corners it passes as points of their own.
	var angles := PackedFloat32Array([0.0])
	for corner: float in [atan2(half.x, half.y), PI - atan2(half.x, half.y),
			PI + atan2(half.x, half.y), TAU - atan2(half.x, half.y)]:
		if corner < TAU * share:
			angles.append(corner)
	angles.append(TAU * share)
	if share < 0.004:
		return
	for a: float in angles:
		var way := Vector2(-sin(a), -cos(a))
		var far := minf(half.x / maxf(absf(way.x), 0.0001), half.y / maxf(absf(way.y), 0.0001))
		points.append(box.get_center() + way * far)
	# A slice at a time: as one shape it could not always be cut into triangles.
	var middle_ := box.get_center()
	for k in range(1, points.size() - 1):
		if absf((points[k] - middle_).cross(points[k + 1] - middle_)) > 0.05:
			draw_primitive(PackedVector2Array([middle_, points[k], points[k + 1]]),
				PackedColorArray([shade, shade, shade]), PackedVector2Array())


## A bright line round the edge, as long as there is time left.
func _burn(box: Rect2, share: float) -> void:
	var half := box.size * 0.5
	var points := PackedVector2Array()
	var steps := maxi(ceili(share * 48.0), 1)
	for k in steps + 1:
		var a := TAU * share * k / steps
		# A square with round corners, as a curve.
		var c := -sin(a)
		var s := -cos(a)
		var far := pow(pow(absf(c), 6.0) + pow(absf(s), 6.0), -1.0 / 6.0)
		points.append(box.get_center() + Vector2(c * half.x, s * half.y) * far)
	draw_polyline(points, Color("#12300c"), 7.0, true)
	draw_polyline(points, Color("#b6ff7a"), 4.0, true)


## A small plate on its foot: what it costs, or what is left of it.
func _tag(box: Rect2, words: String, colour: Color, short: bool = false) -> void:
	var tall := clampf(side * 0.29, 15.0, 19.0)
	var wide := maxf(side * 0.50, 25.0)
	var plate := Rect2(box.get_center().x - wide * 0.5, box.end.y - tall + 2.0, wide, tall)
	HudDraw.block(self, plate, Color("#171112"))
	HudDraw.block(self, plate.grow(-1.5), Color("#5c1820") if short else Color("#332729"))
	HudDraw.words(self, words, plate.grow_individual(-4.0, 0.0, -4.0, 0.0),
		roundi(tall * 0.78), Color("#ff9d90") if short else colour, HudDraw.CENTRE)


## What it costs, with a drop or a bolt, in the colour of what it is paid with.
func _price_tag(box: Rect2, short: bool) -> void:
	var paid := _energy > 0.0
	var tall := clampf(side * 0.32, 15.0, 20.0)
	var words := str(roundi(_energy if paid else _mana))
	var letters := roundi(tall * 0.80)
	var wide := minf(PageArt.width(words, letters) + tall * 1.30, box.size.x + 2.0)
	var plate := Rect2(box.get_center().x - wide * 0.5, box.end.y - tall + 3.0, wide, tall)
	var ink := ENERGY if paid else MANA
	HudDraw.block(self, plate, Color("#171112"))
	HudDraw.block(self, plate.grow(-1.5), Color("#5c1820") if short else ink.darkened(0.74))
	UiIcons.paint(self, "energy" if paid else "mana",
		Rect2(plate.position + Vector2(1.5, 1.0), Vector2(tall - 2.0, tall - 2.0)))
	HudDraw.words(self, words, plate.grow_individual(1.0 - tall, 0.0, -3.0, 0.0), letters,
		Color("#ff9d90") if short else ink.lightened(0.25), HudDraw.CENTRE)


## He looks after this one himself.
func _draw_badge(box: Rect2) -> void:
	var r := clampf(side * 0.20, 10.0, 13.0)
	var at := Vector2(box.end.x - r * 0.55, box.position.y + r * 0.55)
	HudDraw.disc(self, at, r + 2.0, Color("#171112"))
	HudDraw.disc(self, at, r, Color("#3f8a2a"))
	SkillIcons.paint(self, "autopilot", Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0))


func _draw_key(box: Rect2) -> void:
	if bar.wide:
		var plate := Rect2(box.get_center().x - 15.0, box.position.y - 25.0, 30.0, 20.0)
		HudDraw.block(self, plate, Color("#171112", 0.92), 7.0)
		HudDraw.words(self, key, plate.grow(-3.0), 15,
			UiTheme.TEXT if known else UiTheme.TEXT_FAINT, HudDraw.CENTRE)
		return
	var corner := Rect2(box.position + Vector2(-2.0, -3.0), Vector2(17.0, 17.0))
	HudDraw.block(self, corner, Color("#171112"), 6.0)
	HudDraw.words(self, key, corner.grow(-1.5), 12, UiTheme.TEXT, HudDraw.CENTRE)
