class_name HudPurse
extends Control
## What he owns and how good he is: gold, Stardust, damage a second, his level.

const TALL := 46.0

var gold: HudCounter
var stardust: HudCounter
var damage: HudCounter
var level: HudMeter

## What the purse says, on its way to what there really is.
var _rolling: float = 0.0
var _dust: float = 0.0
var _rate: float = 0.0
var _slow: float = 0.0
var _stale: bool = true
var _level: int = 0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	gold = HudCounter.make("gold", UiTheme.ACCENT_GLOW, 25)
	gold.add_to_group("gold_counter")
	add_child(gold)
	stardust = HudCounter.make("stardust", Color("#e4d2ff"), 20)
	stardust.add_to_group("stardust_counter")
	add_child(stardust)
	damage = HudCounter.make("damage", UiTheme.TEXT, 19)
	damage.under_colour = UiTheme.TEXT_FAINT
	add_child(damage)
	level = HudMeter.make(Color("#35c3a2"), "level", 14)
	level.align = HudDraw.LEFT
	add_child(level)
	EventBus.stats_changed.connect(_on_stats)
	EventBus.gold_gained.connect(_on_gold)
	EventBus.stardust_gained.connect(_on_stardust)
	EventBus.level_up.connect(_on_level)
	_rolling = Hero.gold
	_dust = Hero.stardust
	_level = Hero.level
	_refresh(0.0)


func _exit_tree() -> void:
	EventBus.stats_changed.disconnect(_on_stats)
	EventBus.gold_gained.disconnect(_on_gold)
	EventBus.stardust_gained.disconnect(_on_stardust)
	EventBus.level_up.disconnect(_on_level)


## Upright, a line of three and the level under it. Wide, a block on the left.
func arrange(upright: bool, across: float, spare: float) -> void:
	if upright:
		var room := across - spare - 12.0
		var dust := 92.0
		var hits := 122.0
		gold.position = Vector2.ZERO
		gold.size = Vector2(room - dust - hits, TALL)
		damage.position = Vector2(gold.size.x + 6.0, 4.0)
		damage.size = Vector2(hits, TALL - 8.0)
		stardust.position = Vector2(room - dust + 12.0, 4.0)
		stardust.size = Vector2(dust, TALL - 8.0)
		level.position = Vector2(4.0, TALL + 8.0)
		level.size = Vector2(across - 8.0, 16.0)
		gold.letters = 26
		level.letters = 14
	else:
		gold.position = Vector2.ZERO
		gold.size = Vector2(across, 62.0)
		gold.letters = 36
		damage.position = Vector2(0.0, 70.0)
		damage.size = Vector2(across * 0.57 - 4.0, 42.0)
		stardust.position = Vector2(across * 0.57 + 4.0, 70.0)
		stardust.size = Vector2(across * 0.43 - 4.0, 42.0)
		level.position = Vector2(5.0, 121.0)
		level.size = Vector2(across - 5.0, 20.0)
		level.letters = 16


func _on_stats() -> void:
	_stale = true


func _on_gold(_amount: float, _source: String, _at: float) -> void:
	if not gold.is_processing():
		gold.pop()


func _on_stardust(_amount: int, _source: String, _at: float) -> void:
	stardust.pop()


func _on_level(_level_now: int) -> void:
	level.flash()


func _process(delta: float) -> void:
	_refresh(delta)


func _refresh(delta: float) -> void:
	# Quick, but to be seen: most of the way in a quarter of a second.
	var way := 1.0 - exp(-delta * 9.0)
	_rolling = lerpf(_rolling, Hero.gold, way)
	if absf(_rolling - Hero.gold) < maxf(Hero.gold * 0.002, 0.5):
		_rolling = Hero.gold
	_dust = move_toward(_dust, Hero.stardust, maxf(absf(_dust - Hero.stardust) * 6.0, 8.0) * delta)
	# What has to be added up is only added up twice a second.
	_slow -= delta
	if _slow <= 0.0:
		_slow = 0.5
		_rate = Hero.income()[0]
	if _stale and (_slow > 0.45 or _slow < 0.2):
		_stale = false
		damage.tell(Num.format(Hero.damage_per_second()), "damage / s")
	gold.tell(Num.format(_rolling), "+" + Num.format_rate(_rate) if _rate > 0.0 else "gold")
	stardust.tell(Num.format(roundf(_dust), 1))
	var need := Hero.xp_needed()
	level.tell(Hero.xp / maxf(need, 1.0), "Level %d" % Hero.level,
		"%s / %s" % [Num.format(Hero.xp, 1), Num.format(need, 1)], _level != Hero.level)
	_level = Hero.level
