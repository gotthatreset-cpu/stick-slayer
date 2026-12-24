class_name HudStage
extends Control
## Where he is: world, stage, and how many of these five are behind him. It can
## take him back through the stages he has opened, and tells him to go on by
## himself or to stay.

const SIZE := Vector2(484.0, 70.0)
const ARROW := 44.0
## Held down, an arrow goes on by itself.
const HOLD := 0.4
const AGAIN := 0.11

var battle: Battle
var back: HudButton
var on: HudButton
var auto: HudButton
var kills: HudMeter
var _look: ChunkyBox
var _title: String = ""
var _land: String = ""
var _land_colour := UiTheme.TEXT_DIM
var _shown := Vector4i(-1, -1, -1, -1)
var _held: float = 0.0
var _clock: float = 0.0
## A boss got away, and he has been standing still since.
var _nudge: bool = false


func _init(new_battle: Battle) -> void:
	battle = new_battle
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_look = UiTheme.panel_look(0.0, 0.0)
	_look.radius = 18.0
	_look.face = Color(UiTheme.PANEL, 0.94)


func _ready() -> void:
	back = HudButton.make("back", "The stage before", func() -> void: pass)
	back.position = Vector2(6.0, 8.0)
	on = HudButton.make("next", "The next stage", func() -> void: pass)
	on.position = Vector2(SIZE.x - ARROW * 2.0 - 18.0, 8.0)
	auto = HudButton.make("ahead", "", _on_auto)
	auto.position = Vector2(SIZE.x - ARROW - 12.0, 8.0)
	auto.caption = "Auto"
	back.button_down.connect(_step.bind(-1))
	on.button_down.connect(_step.bind(1))
	for one: HudButton in [back, on, auto]:
		one.size = Vector2(ARROW + (6.0 if one == auto else 0.0), SIZE.y - 16.0)
		add_child(one)
	kills = HudMeter.make(UiTheme.ACCENT, "", 12)
	kills.position = Vector2(62.0, 48.0)
	kills.size = Vector2(on.position.x - 72.0, 13.0)
	add_child(kills)
	EventBus.boss_escaped.connect(_on_escaped)
	EventBus.stage_cleared.connect(_on_cleared)
	refresh()


func _exit_tree() -> void:
	EventBus.boss_escaped.disconnect(_on_escaped)
	EventBus.stage_cleared.disconnect(_on_cleared)


func _on_escaped(_stage: int) -> void:
	_nudge = true


func _on_cleared(_stage: int, _first: bool) -> void:
	kills.flash()


func _on_auto() -> void:
	AudioManager.click()
	battle.set_auto_advance(not Hero.auto_advance)


func _step(way: int) -> void:
	_held = HOLD
	var to := Hero.stage + way
	if to < 1 or to > Hero.best_stage:
		return
	AudioManager.click()
	battle.go_to_stage(to)


func _process(delta: float) -> void:
	for one: HudButton in [back, on]:
		if one.button_pressed and one.is_pressed() and not one.disabled:
			_held -= delta
			if _held <= 0.0:
				_step(-1 if one == back else 1)
				_held = AGAIN
	if Hero.auto_advance:
		_nudge = false
	_clock += delta
	var beat := 0.5 + 0.5 * sin(_clock * 4.5) if _nudge and not Settings.calm else 0.0
	auto.pivot_offset = auto.size * 0.5
	if _nudge:
		auto.scale = Vector2.ONE * (1.0 + 0.07 * beat)
	auto.paint_as(Color("#5c7a2c") if Hero.auto_advance
		else Color("#b9761a") if _nudge else Color("#473a3c"))
	refresh()


func refresh() -> void:
	var boss := Hero.is_boss_stage()
	var need := battle.needed()
	if boss:
		kills.colour = UiTheme.BAD
		kills.tell(0.0, "The boss is waiting", "", true)
	else:
		kills.colour = UiTheme.ACCENT
		kills.tell(float(Hero.kills) / need, "%d / %d" % [Hero.kills, need])
	var now := Vector4i(Hero.world, Hero.stage, Hero.best_stage, int(Hero.auto_advance))
	if now == _shown:
		return
	_shown = now
	_title = "World %d  Stage %d" % [Hero.world, Hero.stage]
	var land := ZoneManager.zone(Hero.land_of())
	_land = String(land.get("name", ""))
	_land_colour = Color(String((land.get("sky", {}) as Dictionary).get("horizon", "#ffffff"))) \
		.lerp(Color.WHITE, 0.35)
	back.disabled = Hero.stage <= 1
	on.disabled = Hero.stage >= Hero.best_stage
	auto.tint = Color.WHITE if Hero.auto_advance else Color("#b9ae9f")
	auto.tooltip_text = "He goes on by himself when a stage is done. (%s)" \
		% Settings.binding_text("auto_advance") if Hero.auto_advance \
		else "He stays on this stage. Press to go on. (%s)" % Settings.binding_text("auto_advance")
	queue_redraw()


func _draw() -> void:
	draw_style_box(_look, Rect2(Vector2.ZERO, SIZE))
	var from := 62.0
	var across := on.position.x - from - 10.0
	var used := HudDraw.words(self, _title, Rect2(from, 4.0, across, 22.0), 18, UiTheme.TEXT)
	HudDraw.words(self, _land, Rect2(from + used + 10.0, 5.0, across - used - 10.0, 22.0), 13,
		_land_colour, HudDraw.RIGHT)
	_draw_pips(Rect2(from, 27.0, across, 18.0))


## Five stages to a boss, as beads on a string.
func _draw_pips(box: Rect2) -> void:
	@warning_ignore("integer_division")
	var first := (Hero.stage - 1) / Hero.BOSS_EVERY * Hero.BOSS_EVERY + 1
	var middle := box.get_center().y
	var gap := (box.size.x - 22.0) / (Hero.BOSS_EVERY - 1)
	for pass_by in 2:
		for k in Hero.BOSS_EVERY:
			var s := first + k
			var at := Vector2(box.position.x + 8.0 + gap * k, middle)
			var open := s <= Hero.best_stage
			if pass_by == 0:
				if k < Hero.BOSS_EVERY - 1:
					HudDraw.block(self, Rect2(at.x, middle - 2.5, gap, 5.0),
						UiTheme.ACCENT_DIM if s < Hero.best_stage else Color("#1a1314"))
				continue
			if s % Hero.BOSS_EVERY == 0:
				var here := s == Hero.stage
				var r := 13.0 if here else 11.5
				HudDraw.disc(self, at, r + 2.0,
					UiTheme.ACCENT if here else Color("#1a1314"))
				HudDraw.disc(self, at, r, Color("#d8503f") if open else Color("#44393b"))
				UiIcons.paint(self, "legend" if s == Hero.STAGES else "skull",
					Rect2(at - Vector2(r, r) * 0.86, Vector2(r, r) * 1.72),
					Color.WHITE if open else Color(0.74, 0.70, 0.65, 0.85))
				continue
			if s == Hero.stage:
				HudDraw.disc(self, at, 9.0, UiTheme.ACCENT_GLOW)
				HudDraw.disc(self, at, 6.0, Color("#d98a12"))
				HudDraw.disc(self, at, 3.4, Color.WHITE)
			else:
				HudDraw.disc(self, at, 7.0, Color("#1a1314"))
				HudDraw.disc(self, at, 5.0, UiTheme.ACCENT if s < Hero.best_stage
					else UiTheme.BORDER_BRIGHT if open else Color("#44393b"))
