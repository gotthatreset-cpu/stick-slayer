class_name HudBoss
extends Control
## The boss in front of him: who, how much is left of it, and how much time.
## It stands where the stage strip was.

const SIZE := HudStage.SIZE
const HURRY := 8.0
const FACE := 56.0
## How long the bar stays to show how it ended.
const LINGER := 1.1

var battle: Battle
var back: HudButton
var health: HudMeter

var _foe: Monster
var _look: ChunkyBox
var _portrait: Texture2D
var _name: String = ""
var _tint := Color.WHITE
var _clock_shown: int = -1
var _ending: float = 0.0
var _won: bool = false
var _knock: float = 0.0
var _seen: float = 1.0


func _init(new_battle: Battle) -> void:
	battle = new_battle
	size = SIZE
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_look = UiTheme.panel_look(0.0, 0.0)
	_look.radius = 18.0
	_look.face = Color("#3a1216")
	_look.rim = Color("#8c2a2c")
	_look.lip = Color("#130e0f")


func _ready() -> void:
	back = HudButton.make("back", "Leave it for now", _leave, Color("#5c1a20"))
	back.position = Vector2(6.0, 8.0)
	back.size = Vector2(34.0, SIZE.y - 16.0)
	add_child(back)
	health = HudMeter.make(Color("#c22a26"), "", 17)
	health.corner = 9.0
	health.position = Vector2(46.0 + FACE + 8.0, 32.0)
	health.size = Vector2(SIZE.x - health.position.x - 74.0, 26.0)
	add_child(health)
	EventBus.boss_started.connect(_on_started)
	EventBus.boss_beaten.connect(_on_beaten)
	EventBus.boss_escaped.connect(_on_escaped)
	EventBus.stage_changed.connect(_on_stage)
	# The HUD may be made in the middle of a fight.
	var foe := battle.in_reach()
	if battle.boss_clock > 0.0 and foe != null and foe.boss:
		_on_started(foe)


func _exit_tree() -> void:
	EventBus.boss_started.disconnect(_on_started)
	EventBus.boss_beaten.disconnect(_on_beaten)
	EventBus.boss_escaped.disconnect(_on_escaped)
	EventBus.stage_changed.disconnect(_on_stage)


func showing() -> bool:
	return _foe != null


## Where the time is, for the pointer that explains it.
func clock_rect() -> Rect2:
	return Rect2(SIZE.x - 68.0, 4.0, 62.0, 60.0)


func _on_started(foe: Monster) -> void:
	_foe = foe
	_ending = 0.0
	_seen = foe.share()
	_portrait = portrait_of(foe.kind)
	_name = foe.display_name()
	_tint = Color(String(Content.monster(foe.kind).get("colour", "#ffffff")))
	health.colour = Color("#c22a26")
	health.tell(_seen, "", "", true)
	visible = true
	modulate.a = 0.0
	scale.y = scale.x * 0.7
	var tween := create_tween().set_parallel(true)
	tween.tween_property(self, "modulate:a", 1.0, 0.12)
	tween.tween_property(self, "scale:y", scale.x, 0.30) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	queue_redraw()


## The monsters' own file has pictures of their faces; it may not have one.
static func portrait_of(kind: String) -> Texture2D:
	var views: Object = MonsterView
	if views.has_method("portrait"):
		return views.call("portrait", kind) as Texture2D
	return null


func _leave() -> void:
	AudioManager.click()
	battle.go_to_stage(Hero.stage - 1)


func _on_beaten(_stage: int, _first: bool) -> void:
	_finish(true)


func _on_escaped(_stage: int) -> void:
	_finish(false)


func _finish(won: bool) -> void:
	if _foe == null or _ending > 0.0:
		return
	_won = won
	_ending = LINGER
	if won:
		health.tell(0.0, "Beaten!")
		health.flash()
	else:
		health.tell(_foe.share(), "Got away!")
	queue_redraw()


func _on_stage(_stage: int) -> void:
	# He walked off; no ending to show.
	if _foe != null and _ending <= 0.0:
		_gone()


func _gone() -> void:
	_foe = null
	visible = false


func _process(delta: float) -> void:
	if _foe == null:
		return
	if _ending > 0.0:
		_ending -= delta
		modulate.a = clampf(_ending * 5.0, 0.0, 1.0)
		if _ending <= 0.0:
			_gone()
		return
	var share := _foe.share()
	if share < _seen - 0.001:
		_knock = minf(_knock + (_seen - share) * 8.0, 1.0)
		_seen = share
	if share <= 0.0:
		return
	health.tell(share, health_words(_foe))
	# The face jerks when it is hit; the clock moves ten times a second.
	var tick := ceili(battle.boss_clock * 10.0)
	if tick != _clock_shown or _knock > 0.0:
		_clock_shown = tick
		_knock = maxf(_knock - delta * 5.0, 0.0)
		queue_redraw()


## "12.4K / 38.0K": what he has left of what he had. Never 0 while he stands.
static func health_words(foe: Monster) -> String:
	return "%s / %s" % [Num.format(maxf(ceilf(foe.hp), 1.0), 1), Num.format(ceilf(foe.max_hp), 1)]


func _draw() -> void:
	draw_style_box(_look, Rect2(Vector2.ZERO, SIZE))
	# --- the face ---
	var shift := Vector2(_knock * 3.0, 0.0) if not Settings.calm else Vector2.ZERO
	var plate := Rect2(Vector2(46.0, 5.0) + shift, Vector2(FACE, FACE - 1.0))
	HudDraw.block(self, plate.grow(2.0), Color("#110d0e"), 15.0)
	HudDraw.block(self, plate, _tint.darkened(0.55), 13.0)
	HudDraw.block(self, Rect2(plate.position, Vector2(plate.size.x, plate.size.y * 0.5)),
		Color(_tint, 0.22), 13.0)
	if _portrait != null:
		var whole := _portrait.get_size()
		var fits := minf(plate.size.x / whole.x, plate.size.y / whole.y) * 1.04
		draw_texture_rect(_portrait,
			Rect2(plate.get_center() - whole * fits * 0.5, whole * fits), false,
			Color.WHITE.lerp(Color(2.0, 1.4, 1.4), _knock * 0.6))
	else:
		UiIcons.paint(self, "skull", plate.grow(-7.0))
	# --- the name, and a small skull to say what it is ---
	var from := health.position.x
	var across := health.size.x
	HudDraw.words(self, _name, Rect2(from + 2.0, 5.0, across - 62.0, 24.0), 19, UiTheme.TEXT)
	HudDraw.words(self, "Stage %d" % Hero.stage, Rect2(from + across - 60.0, 6.0, 58.0, 24.0), 13,
		Color("#d8a89c"), HudDraw.RIGHT)
	_draw_clock()


func _draw_clock() -> void:
	var middle := Vector2(SIZE.x - 37.0, 32.0)
	if _ending > 0.0:
		UiIcons.paint(self, "done" if _won else "leave",
			Rect2(middle - Vector2(20.0, 20.0), Vector2(40.0, 40.0)),
			UiTheme.GOOD if _won else UiTheme.BAD)
		return
	var left := battle.boss_clock
	var hurry := left < HURRY
	var beat := absf(sin(left * PI)) if hurry and not Settings.calm else 0.0
	var r := 27.0 + beat * 2.0
	HudDraw.disc(self, middle, r + 1.5, Color("#110d0e"))
	HudDraw.pie(self, middle, r, clampf(left / maxf(battle.boss_clock_full, 1.0), 0.0, 1.0),
		Color("#ff3b30") if hurry else Color("#ffc23d"))
	HudDraw.disc(self, middle, r - 6.0, Color("#6d1220") if hurry else Color("#181213"))
	var text := "%.1f" % left if hurry else str(ceili(left))
	HudDraw.words(self, text, Rect2(middle - Vector2(21.0, 15.0), Vector2(42.0, 30.0)),
		20 if hurry else 24, Color.WHITE, HudDraw.CENTRE)
