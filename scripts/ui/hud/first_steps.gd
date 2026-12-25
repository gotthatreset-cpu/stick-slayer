class_name FirstSteps
extends Control
## Small pointers for somebody new, each shown once, one at a time, at the
## moment it is of use. Which have been seen is kept in Hero.counters.
##
## What it points at is asked for by group: a Control in the group "tip_gear",
## "tip_level" or "tip_tree" is pointed at; without one, the dock as a whole.

## In order of what matters most when two are of use at once. `keep` is how
## long it stays at most: some point at things that go away.
const TIPS: Array[Dictionary] = [
	{"id": "escaped", "keep": 14.0},
	{"id": "boss", "keep": 7.0},
	{"id": "tap", "keep": 10.0},
	{"id": "tired", "keep": 9.0},
	{"id": "gear", "keep": 40.0},
	{"id": "skill", "keep": 25.0},
	{"id": "level", "keep": 30.0},
	{"id": "point", "keep": 30.0},
	{"id": "autopilot", "keep": 16.0},
	{"id": "cost", "keep": 12.0},
	{"id": "clan", "keep": 20.0},
	{"id": "ascend", "keep": 20.0},
]
const PAUSE := 1.6  ## Between one and the next.
const LEAST := 2.0  ## Long enough to be read, even if it is done at once.
const LETTERS := 17
const WIDEST := 330.0
const ARROW := 15.0

var hud: Hud

var _showing: String = ""
var _target := Rect2()
var _box := Rect2()
## Where the arrow comes out: UP, DOWN, LEFT or RIGHT of the bubble.
var _side := Vector2.DOWN
var _lines: String = ""
var _wide: float = WIDEST
var _age: float = 0.0
var _wait: float = 1.5
var _clock: float = 0.0
var _look: ChunkyBox
var _clicks_then: float = 0.0
var _escaped: bool = false
var _skill_used: bool = false
var _tired: bool = false


func _init(new_hud: Hud) -> void:
	hud = new_hud
	name = "FirstSteps"
	mouse_filter = Control.MOUSE_FILTER_STOP
	_look = ChunkyBox.make(Color("#cfc1a4"), 15.0, 4.0)
	_look.edge = Color("#251d1e")
	_look.lip = Color("#8c7c60")
	visible = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	EventBus.boss_escaped.connect(_on_escaped)
	EventBus.skill_used.connect(_on_used)
	EventBus.skill_refused.connect(_on_refused)


func _exit_tree() -> void:
	EventBus.boss_escaped.disconnect(_on_escaped)
	EventBus.skill_used.disconnect(_on_used)
	EventBus.skill_refused.disconnect(_on_refused)


func _on_escaped(_stage: int) -> void:
	_escaped = true


## A tap he had no breath for has no skill's name on it.
func _on_refused(id: String, why: String) -> void:
	_tired = _tired or id.is_empty() and why == "energy"


func _on_used(_id: String) -> void:
	_skill_used = true


static func seen(id: String) -> bool:
	return Hero.counter_of("tip_" + id) > 0.0


func showing() -> String:
	return _showing


# ------------------------------------------------------------------ what, when

## Is it of use now? Also: has he found it out without being told?
func _wanted(id: String) -> bool:
	match id:
		"tap":
			return Hero.world == 1 and Hero.best_stage <= 3 and hud.battle.in_reach() != null
		"gear":
			return Hero.gear_count == 0 and Hero.counter_of("kills") >= 2.0
		"level":
			return not Hero.gear.is_empty() and Hero.counter_of("gear_levels") <= 0.0 \
				and Hero.gold >= _cheapest_level()
		"point":
			return Hero.nodes.is_empty() and Hero.skill_points() > 0
		"skill":
			return not _skill_used and Hero.counter_of("skills") <= 0.0 \
				and Hero.counter_of("kills") >= 5.0 and hud.battle.in_reach() != null
		"boss":
			return hud.battle.boss_clock > 0.0 and hud.battle.boss_clock < hud.battle.boss_clock_full - 0.6
		"escaped":
			return _escaped and Hero.stage < Hero.best_stage
		"autopilot":
			return Hero.has_autopilot() and Hero.counter_of("seen_automator") <= 0.0
		"tired":
			return _tired and Hero.energy < 12.0
		"cost":
			return Hero.counter_of("skills") >= 6.0 and Hero.known_skills().size() >= 2
		"clan":
			return Clan.can_found() and not Clan.founded
		"ascend":
			return Hero.can_ascend() and Hero.counter_of("ascensions") <= 0.0 and _escaped
	return false


## What he was told to do has been done.
func _done(id: String) -> bool:
	match id:
		"tap":
			return Hero.counter_of("clicks") >= _clicks_then + 3.0
		"gear":
			return Hero.gear_count > 0
		"level":
			return Hero.counter_of("gear_levels") > 0.0
		"point":
			return not Hero.nodes.is_empty()
		"skill":
			return _skill_used
		"boss":
			return hud.battle.boss_clock <= 0.0
		"escaped":
			return Hero.stage >= Hero.best_stage
		"autopilot":
			return Hero.counter_of("seen_automator") > 0.0
		"tired":
			return Hero.energy > 20.0
		"cost":
			return hud.skills.is_asked()
		"clan":
			return Clan.founded or _at_clan()
		"ascend":
			return Hero.counter_of("seen_ascension") > 0.0
	return true


func _at_clan() -> bool:
	var panels := get_tree().get_first_node_in_group("panels") as PanelHost
	return panels != null and panels.is_open("clan")


func _words(id: String) -> String:
	var press := HudDraw.tap_word()
	match id:
		"tap":
			return "%s it to hit harder!" % press
		"gear":
			return "Take it. The last owner is dead. The first one is free."
		"level":
			return "Put your gold into your gear. Every tenth level is a big one."
		"point":
			return "A new level, and a skill point. Spend it in the tree."
		"skill":
			return "This one is ready. %s it." % press
		"tired":
			return "Every tap takes energy, and he is out of it. His own swings bring it back."
		"cost":
			return "Keep a finger on a skill to see what it would cost." if Platform.touch \
				else "Point at a skill to see what it would cost."
		"clan":
			return "The dead would follow him now. He can raise a banner of his own."
		"ascend":
			return "Stuck? He can ascend now, and the guardians will answer. It is in Worlds."
		"boss":
			return "A boss. Kill it before the time is up."
		"escaped":
			return "It got away. Get a little stronger, then try again."
		"autopilot":
			return "He can follow a plan by himself now. Write it in Skills, under Automator."
	return ""


func _cheapest_level() -> float:
	var least := INF
	for slot_id: String in Hero.gear:
		least = minf(least, Hero.level_cost(slot_id))
	return least


## What it points at, on the screen; an empty one if that is not to be seen.
func _spot(id: String) -> Rect2:
	if hud.battle.trial != null:
		return Rect2()  # His time is running.
	# Beside a tab there are the buttons of the page, or the one that pauses.
	if id in ["gear", "clan", "ascend", "point", "autopilot"] and Layout.dock_out:
		var panels := get_tree().get_first_node_in_group("panels") as PanelHost
		if panels != null and (panels.showing != "gear" or (panels.page("gear") as GearPage).view != 0):
			return Rect2()
	match id:
		"tap":
			return hud.monster_spot()
		"tired":
			return hud.skills.energy_spot()
		"cost":
			return hud.skills.spot_of(Hero.known_skills()[0])
		"clan":
			return hud.dock_spot("clan")
		"ascend":
			return hud.dock_spot("worlds")
		"gear", "level", "point":
			var group := "tip_tree" if id == "point" else "tip_" + id
			for node: Node in get_tree().get_nodes_in_group(group):
				var control := node as Control
				if control != null and control.is_visible_in_tree():
					return Rect2(control.get_global_transform_with_canvas().origin, control.size)
			# This one can wait until he looks at his gear again.
			if id == "level":
				return Rect2()
			return hud.dock_spot("tree" if id == "point" else id)
		"skill":
			for one: String in Hero.known_skills():
				if hud.battle.why_not(one).is_empty():
					return hud.skills.spot_of(one)
			return Rect2()
		"autopilot":
			return hud.dock_spot("skills")
		"boss":
			return hud.clock_spot()
		"escaped":
			return hud.again_spot()
	return Rect2()


# ---------------------------------------------------------------------- showing

func _process(delta: float) -> void:
	_clock += delta
	if not _showing.is_empty():
		_age += delta
		if _age > LEAST and (_done(_showing) or _age > _keep()) or hud.is_covered():
			dismiss(not hud.is_covered())
			return
		# The card of a skill somebody is asking about is in the same place.
		if hud.skills.is_asked():
			visible = false
			return
		# What it points at may move, or go.
		var now := _spot(_showing)
		if not now.has_area():
			visible = false
			return
		visible = true
		if not now.is_equal_approx(_target):
			_target = now
			_place()
		queue_redraw()
		return
	_wait -= delta
	# One thing at a time: what a banner has just said is not to be written over it.
	if _wait > 0.0 or hud.is_covered() or hud.ceremony() != null and hud.ceremony().has_banner():
		return
	_wait = 0.25
	for tip: Dictionary in TIPS:
		var id := String(tip["id"])
		if not seen(id) and _wanted(id) and _spot(id).has_area():
			_show(id)
			return


func _keep() -> float:
	for tip: Dictionary in TIPS:
		if tip["id"] == _showing:
			return float(tip["keep"])
	return 0.0


func _show(id: String) -> void:
	_showing = id
	_age = 0.0
	_lines = _words(id)
	_clicks_then = Hero.counter_of("clicks")
	_target = _spot(id)
	_place()
	visible = true
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.2)
	AudioManager.hover()


func dismiss(for_good: bool = true) -> void:
	if _showing.is_empty():
		return
	if for_good:
		Hero.counters["tip_" + _showing] = 1.0
		if _showing == "escaped":
			_escaped = false
	_showing = ""
	_wait = PAUSE
	visible = false


## Beside what it points at, where there is room, and never on it.
func _place() -> void:
	var font := UiTheme.heavy
	var safe := Layout.safe(size).grow(-8.0)
	var middle := _target.get_center()
	var away := ARROW + 12.0
	_wide = WIDEST
	if _showing == "level" and Layout.upright(size):
		# Over the piece beside it, not over the offers or the tabs.
		_wide = minf(WIDEST, safe.end.x - _target.end.x - away - 30.0)
	var text := font.get_multiline_string_size(
		_lines, HORIZONTAL_ALIGNMENT_CENTER, _wide, LETTERS)
	var want := Vector2(minf(text.x, _wide) + 30.0, text.y + 22.0)
	var order: Array[Vector2] = [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]
	if _target.position.x > size.x * 0.6 and not Layout.upright(size):
		order = [Vector2.LEFT, Vector2.UP, Vector2.DOWN, Vector2.RIGHT]
	elif _wide < WIDEST:
		order = [Vector2.RIGHT, Vector2.DOWN, Vector2.UP, Vector2.LEFT]
	elif middle.y < size.y * 0.35 or middle.y > Layout.dock(size).position.y \
			and Layout.upright(size):
		# Under it: over it are the skills, or what he owns.
		order = [Vector2.DOWN, Vector2.UP, Vector2.LEFT, Vector2.RIGHT]
	for way: Vector2 in order:
		var at := middle - want * 0.5
		if way.y != 0.0:
			at.y = _target.position.y - want.y - away if way.y < 0.0 else _target.end.y + away
			at.x = clampf(at.x, safe.position.x, maxf(safe.end.x - want.x, safe.position.x))
		else:
			at.x = _target.position.x - want.x - away if way.x < 0.0 else _target.end.x + away
			at.y = clampf(at.y, safe.position.y, safe.end.y - want.y)
		_box = Rect2(at, want)
		_side = -way
		if safe.grow(2.0).encloses(_box):
			return


func _has_point(point: Vector2) -> bool:
	return visible and _box.grow(6.0).has_point(point)


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_LEFT:
		return
	accept_event()
	var was := _showing
	dismiss()
	# Pressing the words does what they say, where that is one thing.
	match was:
		"point":
			hud.open_panel("tree")
		"gear", "level":
			hud.open_panel("gear")


func _draw() -> void:
	if _showing.is_empty():
		return
	var sway := 0.0 if Settings.calm else sin(_clock * 5.0) * 4.0
	var box := Rect2(_box.position - _side * (sway + 4.0), _box.size)
	# The arrow first, so that the bubble lies on the foot of it.
	var foot := box.get_center() + _side * box.size * 0.5
	var aim := _target.get_center()
	if _side.y != 0.0:
		foot.x = clampf(aim.x, box.position.x + 26.0, box.end.x - 26.0)
	else:
		foot.y = clampf(aim.y, box.position.y + 22.0, box.end.y - 22.0)
	var across := Vector2(-_side.y, _side.x) * 13.0
	var tip := foot + _side * ARROW
	if _side.y != 0.0:
		tip.x += clampf(aim.x - foot.x, -10.0, 10.0)
	draw_colored_polygon(PackedVector2Array([
		tip + _side * 4.5, foot - across * 1.4 - _side * 4.0, foot + across * 1.4 - _side * 4.0]),
		Color("#251d1e"))
	draw_style_box(_look, box)
	draw_colored_polygon(PackedVector2Array([
		tip, foot - across - _side * 5.0, foot + across - _side * 5.0]),
		_look.face if _side.y <= 0.0 else _look.lip)
	var font := UiTheme.heavy
	var text := font.get_multiline_string_size(
		_lines, HORIZONTAL_ALIGNMENT_CENTER, _wide, LETTERS)
	var up := font.get_ascent(LETTERS)
	draw_multiline_string(font, Vector2(box.get_center().x - _wide * 0.5,
		box.get_center().y - text.y * 0.5 + up - 1.0), _lines,
		HORIZONTAL_ALIGNMENT_CENTER, _wide, LETTERS, -1, UiTheme.INK)
