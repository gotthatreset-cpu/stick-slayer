class_name Ceremony
extends CanvasLayer
## The big moments: a boss arriving, a boss beaten, a new land, a level, a world
## finished. It never takes a touch and the fight never waits for it.
##
## Two places, so that nothing is ever written over anything else:
##
##   the BANNER   across the upper half of the fight: bosses, lands, worlds
##   the PLATE    small, right under the top strip: a level, a skill learnt, a
##                deed, Stardust
##
## Each has a queue. Somebody strong goes through a stage every few seconds, so
## the queues are kept short rather than fair: levels and Stardust are added up in
## the one that is already waiting or showing, a boss that is dead by the time its
## turn comes is not announced, and with more waiting each is shown for less long.

const GOLD := Color("#ffce4a")
const PAPER := Color("#fff8e6")
const INK := Color("#201719")
const SHADOW := Color(0.08, 0.06, 0.06, 0.45)

enum Sort { ARRIVES, BEATEN, ESCAPED, LAND, WORLD, LEVEL, SKILL, DEED, DUST, NEW }

## Seconds each is shown when nothing else is waiting.
const LASTS: Dictionary = {
	Sort.ARRIVES: 1.4, Sort.BEATEN: 1.9, Sort.ESCAPED: 3.6, Sort.LAND: 2.4, Sort.WORLD: 6.4,
	Sort.LEVEL: 1.7, Sort.SKILL: 2.4, Sort.DEED: 2.6, Sort.DUST: 1.6, Sort.NEW: 4.2,
}
## Which of two banners that are waiting goes first, and which is given up.
const MATTERS: Dictionary = {
	Sort.ARRIVES: 1, Sort.LAND: 2, Sort.BEATEN: 3, Sort.ESCAPED: 4, Sort.WORLD: 9,
	Sort.DUST: 1, Sort.DEED: 2, Sort.LEVEL: 3, Sort.SKILL: 4, Sort.NEW: 5,
}
const IN := 0.22
const OUT := 0.24
## Two bosses closer together than this, and they are not worth a banner each.
const HURRY_MSEC := 9000

const FIREWORKS: Array[Color] = [
	Color("#ff5a2a"), Color("#ff8a3a"), Color("#d02a20"), Color("#ffb45a"), Color("#8c1a1c"),
]
## What became of a place: where its zones are, in two colours, for the ribbon.
const LAND_COLOURS: Dictionary = {
	"meadow": Color("#6c6648"), "forest": Color("#33543c"), "cliffs": Color("#8c4a30"),
	"snowline": Color("#5c6c88"), "glacier": Color("#2c6478"), "storm": Color("#68575a"),
	"clouds": Color("#983828"), "space": Color("#5c2454"),
}


class Moment:
	var sort: Sort
	var big: String = ""
	var small: String = ""
	var colour := Color.WHITE
	var icon: Texture2D
	var count: int = 0
	var monster: Monster
	var age: float = 0.0
	var lasts: float = 1.5
	## Seconds since it was last added to: it jumps.
	var jumped: float = 99.0
	var waited: float = 0.0


var _stage: Control
var _batch := FxBatch.new(420)
var _banners: Array[Moment] = []
var _plates: Array[Moment] = []
var _banner: Moment
var _plate: Moment
var _boss: Monster
var _boss_at: int = -100000
var _beaten_at: int = -100000
var _born: int = 0
var _calm: bool = false

# --- the end of a world ---
var _rockets: Array[Vector4] = []  ## x, y it opens at (shares of the view), colour, seed
var _rocket_age := PackedFloat32Array()
var _next_rocket: float = 0.0
var _rng := RandomNumberGenerator.new()

const CROWN: Texture2D = preload("res://assets/effects/crown.png")
const HORNS: Texture2D = preload("res://assets/effects/horns.png")
const BOOK: Texture2D = preload("res://assets/effects/book.png")


func _ready() -> void:
	name = "Ceremony"
	_born = Time.get_ticks_msec()
	layer = 3
	_rng.randomize()
	_stage = Control.new()
	_stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.draw.connect(_paint)
	add_child(_stage)
	UiTheme.apply_to(self)
	add_child(_batch)
	for one: Array in _listens():
		(one[0] as Signal).connect(one[1])
	_on_settings_changed()


func _exit_tree() -> void:
	for one: Array in _listens():
		if (one[0] as Signal).is_connected(one[1]):
			(one[0] as Signal).disconnect(one[1])


func _listens() -> Array[Array]:
	return [
		[EventBus.boss_started, _on_boss_started], [EventBus.boss_beaten, _on_boss_beaten],
		[EventBus.boss_escaped, _on_boss_escaped], [EventBus.zone_changed, _on_zone_changed],
		[EventBus.level_up, _on_level_up], [EventBus.skill_unlocked, _on_skill_unlocked],
		[EventBus.unlocked, _on_unlocked],
		[EventBus.deed_done, _on_deed_done], [EventBus.stardust_gained, _on_stardust],
		[EventBus.world_completed, _on_world_completed], [EventBus.world_entered, _on_world_entered],
		[EventBus.ascended, _on_ascended], [EventBus.transcended, _on_transcended],
		[Settings.changed, _on_settings_changed],
	]


func _on_settings_changed() -> void:
	_calm = Settings.get("calm") == true


## A plate is up under the strip, or a banner across the fight.
func has_plate() -> bool:
	return _plate != null


func has_banner() -> bool:
	return _banner != null


## Something that fills the whole fight.
func covers_all() -> bool:
	return _banner != null and _banner.sort == Sort.WORLD


func is_showing() -> bool:
	return _banner != null or _plate != null


# --------------------------------------------------------------- what happened

func _moment(sort: Sort, big: String, small: String, colour: Color, icon: Texture2D = null) -> Moment:
	var one := Moment.new()
	one.sort = sort
	one.big = big
	one.small = small
	one.colour = colour
	one.icon = icon
	one.lasts = float(LASTS[sort]) * (0.8 if _calm and sort != Sort.WORLD else 1.0)
	return one


func _on_boss_started(monster: Monster) -> void:
	var now := Time.get_ticks_msec()
	var hurried := now - _boss_at < HURRY_MSEC
	_boss_at = now
	_boss = monster
	if hurried:
		return
	var one := _moment(Sort.ARRIVES, monster.display_name(),
		"It owns this world" if Hero.stage == Hero.STAGES else "Stage %d" % Hero.stage,
		FightFx.colour_of(monster), HORNS)
	one.monster = monster
	_banners.append(one)


func _on_boss_beaten(stage: int, first_time: bool) -> void:
	_boss = null
	if not first_time or stage >= Hero.STAGES:
		return
	var now := Time.get_ticks_msec()
	var hurried := now - _beaten_at < HURRY_MSEC
	_beaten_at = now
	# The last one's banner is still up, or not long gone: only the number in it
	# is news.
	if _banner != null and _banner.sort == Sort.BEATEN:
		_banner.small = "Stage %d" % stage
		_banner.jumped = 0.0
		_banner.lasts = maxf(_banner.lasts, _banner.age + 0.9)
		return
	if hurried and stage % 25 != 0:
		return
	_drop(Sort.BEATEN)
	var one := _moment(Sort.BEATEN, "Slain!", "Stage %d" % stage, GOLD)
	# Its last blow is seen first.
	one.age = -0.45
	one.lasts += 0.45
	_banners.append(one)


func _on_boss_escaped(stage: int) -> void:
	_drop(Sort.ARRIVES)
	var left := _boss.share() if _boss != null else 1.0
	_boss = null
	_banners.append(_moment(Sort.ESCAPED,
		"So close!" if left < 0.15 else "It got away", _hint(left, stage), Color("#7c90b4")))


## What would help most, going by what he has not done yet.
func _hint(left: float, _stage_lost: int) -> String:
	if Hero.skill_points() > 0:
		var points := Hero.skill_points()
		return "You have %d skill point%s to spend." % [points, "" if points == 1 else "s"]
	if Hero.gold >= Hero.offer_cost():
		return "There is new gear you can pay for."
	for slot_id: String in Hero.gear:
		if Hero.gold >= Hero.level_cost(slot_id):
			return "Your gear could be stronger already."
	if left < 0.15:
		return "One more level on anything will do it."
	if Hero.energy >= Hero.skill_cost("titan", "energy") and Hero.knows("titan"):
		return "Titan Strike is made for bosses."
	if Hero.energy >= Hero.stat("energy_max") * 0.95:
		return "You had skills left. Bosses are what they are for."
	if left > 0.6:
		return "Beat a few more of the small ones first."
	return "A little more gold, a little more gear."


func _on_zone_changed(index: int, zone_name: String) -> void:
	# The first is only the game being opened, and a new world has its own show.
	if Time.get_ticks_msec() - _born < 1500 or Hero.stage <= 1:
		return
	_drop(Sort.LAND)
	_banners.append(_moment(Sort.LAND, zone_name, "The road goes on",
		LAND_COLOURS.get(String(ZoneManager.zone(index).get("id", "")), Color("#6c6648"))))


func _on_level_up(level: int) -> void:
	var points := maxi(Hero.skill_points(), 1)
	var words := "%d skill point%s to spend" % [points, "" if points == 1 else "s"]
	var one := _already(Sort.LEVEL)
	if one == null:
		one = _moment(Sort.LEVEL, "", "", Color("#ffb52e"))
		_plates.append(one)
	one.big = "Level %d" % level
	one.small = words


func _on_stardust(amount: int, source: String, _at: float) -> void:
	if source == "deed" or amount < 5:
		return  # A deed says so itself, and a boss's two fly to the counter.
	var one := _already(Sort.DUST)
	if one == null:
		one = _moment(Sort.DUST, "", "Stardust", Color("#b98bff"))
		_plates.append(one)
	one.count += amount
	one.big = "+%d" % one.count


func _on_skill_unlocked(id: String) -> void:
	var skill := Content.skill(id)
	_plates.append(_moment(Sort.SKILL, String(skill.get("name", id)), "New skill learnt",
		Color(String(skill.get("colour", "#ffffff"))), BOOK))


## A part of the game that was not there before.
func _on_unlocked(id: String) -> void:
	var about := Unlocks.about(id)
	_plates.append(_moment(Sort.NEW, "New: %s" % about["name"], about["words"],
		Color(String(about["colour"])).lightened(0.15), TreeIcons.of(String(about["icon"]))))
	AudioManager.play("chime_great", 0.55)


func _on_deed_done(id: String, display_name: String, description: String) -> void:
	var reward := ""
	if Achievements.has_method("reward_text"):
		reward = Achievements.reward_text(id)
	_plates.append(_moment(Sort.DEED, display_name,
		description if reward.is_empty() else "%s  %s" % [description, reward], Color("#a8863c")))


func _on_world_completed(world: int, first_time: bool) -> void:
	if not first_time:
		# He stays by the last boss until he is sent on, and it falls over and over.
		return
	_banners.clear()
	_only_the_new()
	_banner = null
	var one := _moment(Sort.WORLD, "World %d is yours" % world,
		"He can ascend from here. It is on the Worlds page." if Hero.counter_of("ascensions") <= 0.0
			else "A crown, and more damage with it.", GOLD)
	one.icon = CROWN
	_celebrate(one)


func _on_ascended(embers: float) -> void:
	var one := _moment(Sort.WORLD, "Ascended!", "%s Embers for the guardians." % Num.format(embers),
		Color("#ff9d4a"), TreeIcons.of("ember"))
	_banners.clear()
	_celebrate(one)


func _on_transcended(suns: int) -> void:
	var one := _moment(Sort.WORLD, "Transcended!", "%d Sun%s for the elders." % [suns, "" if suns == 1 else "s"],
		GOLD, TreeIcons.of("sun"))
	_banners.clear()
	_celebrate(one)


func _celebrate(one: Moment) -> void:
	_banners.append(one)
	_next_rocket = 0.5
	_rockets.clear()
	_rocket_age.clear()
	# A volley to begin with, as the crown comes down.
	for k in 3:
		_rockets.append(Vector4(0.2 + 0.3 * k, _rng.randf_range(0.08, 0.3), k + 1, _rng.randf()))
		_rocket_age.append(-0.5 - 0.18 * k)


func _on_world_entered(_world: int) -> void:
	_banners.clear()
	_only_the_new()
	for one: Dictionary in Hero.world_traits():
		_plates.append(_moment(Sort.NEW, one["name"], one["words"], Color(String(one["colour"])).lightened(0.15),
			TreeIcons.of(String(one["icon"]))))
	if _banner != null and _banner.sort != Sort.WORLD:
		_banner = null
	_boss = null


## Small news of the last world is old; that something has opened is not.
func _only_the_new() -> void:
	for i in range(_plates.size() - 1, -1, -1):
		if _plates[i].sort != Sort.NEW:
			_plates.remove_at(i)


## The one of its sort that is waiting, or up and not yet on its way out.
func _already(sort: Sort) -> Moment:
	if _plate != null and _plate.sort == sort and _plate.age < _plate.lasts - OUT:
		_plate.jumped = 0.0
		_plate.lasts = maxf(_plate.lasts, _plate.age + 1.1)
		return _plate
	for one: Moment in _plates:
		if one.sort == sort:
			return one
	return null


func _drop(sort: Sort) -> void:
	for i in range(_banners.size() - 1, -1, -1):
		if _banners[i].sort == sort:
			_banners.remove_at(i)


## A tap cuts the long one short. It is only looked at, never taken: the same
## tap is a blow as well.
func _input(event: InputEvent) -> void:
	if _banner == null or _banner.sort != Sort.WORLD or _banner.age < 1.0:
		return
	if (event is InputEventMouseButton or event is InputEventScreenTouch or event is InputEventKey) \
			and event.is_pressed():
		_banner.lasts = minf(_banner.lasts, _banner.age + OUT * 2.0)


# ---------------------------------------------------------------- every frame

func _process(delta: float) -> void:
	_banner = _go_on(_banner, _banners, delta)
	# Nothing small is said over the crown: it waits.
	if _banner == null or _banner.sort != Sort.WORLD:
		_plate = _go_on(_plate, _plates, delta)
	else:
		_plate = null
	var any := _banner != null or _plate != null
	if not any and not _stage.visible:
		return
	_stage.visible = any
	_batch.begin()
	if _banner != null and _banner.sort == Sort.WORLD:
		_light_rockets(delta)
	_stage.queue_redraw()
	_paint_lights()
	_batch.finish()


func _go_on(now: Moment, waiting: Array[Moment], delta: float) -> Moment:
	for i in range(waiting.size() - 1, -1, -1):
		waiting[i].waited += delta
		# What nobody got round to saying for so long is no news any more.
		var one := waiting[i]
		if one.waited > 9.0 and one.sort not in [Sort.WORLD, Sort.SKILL, Sort.NEW] \
				or one.sort == Sort.ARRIVES and (one.monster == null or not one.monster.alive()):
			waiting.remove_at(i)
	if now != null:
		now.age += delta * (1.0 + 0.45 * mini(waiting.size(), 3) if now.sort != Sort.WORLD else 1.0)
		now.jumped += delta
		# A boss that falls during its own introduction is not introduced to the end.
		if now.sort == Sort.ARRIVES and not now.monster.alive():
			now.lasts = minf(now.lasts, now.age + OUT)
		if now.age < now.lasts:
			return now
	if waiting.is_empty():
		return null
	var next := 0
	for i in waiting.size():
		if int(MATTERS[waiting[i].sort]) > int(MATTERS[waiting[next].sort]):
			next = i
	var one := waiting[next]
	waiting.remove_at(next)
	return one


## 0 gone, 1 there: how far in or out a moment is.
static func _there(one: Moment) -> float:
	return minf(clampf(one.age / IN, 0.0, 1.0), clampf((one.lasts - one.age) / OUT, 0.0, 1.0))


## In with a swing, past where it belongs and back.
static func _swung(t: float) -> float:
	var s := clampf(t, 0.0, 1.0) - 1.0
	return 1.0 + 2.7 * s * s * s + 1.7 * s * s


# ------------------------------------------------------------------- painting

var _view := Vector2.ZERO
var _room := Rect2()
## Text units to a unit: a wide window is drawn on more of them.
var _by: float = 1.0


func _paint() -> void:
	_view = _stage.size
	_room = Layout.fight(_view)
	_by = minf(_room.size.x / 500.0, 1.5) if not Layout.upright(_view) else _room.size.x / 500.0
	if _banner != null:
		match _banner.sort:
			Sort.ARRIVES:
				_paint_arrives(_banner)
			Sort.BEATEN:
				_paint_beaten(_banner)
			Sort.ESCAPED:
				_paint_escaped(_banner)
			Sort.LAND:
				_paint_land(_banner)
			Sort.WORLD:
				_paint_world(_banner)
	if _plate != null:
		_paint_plate(_plate)


## Where banners have their middle: over his head, and clear of the plates.
func _banner_middle() -> Vector2:
	var y := _room.position.y + maxf(_room.size.y * 0.28, 128.0 * _by)
	# Never over him: its foot stays above his head.
	var world := get_tree().get_first_node_in_group("world") as GameWorld
	if world != null and world.camera != null:
		var head := world.place(world.battle.at, 2.1)
		y = minf(y, head.y - 62.0 * _by)
	return Vector2(_room.get_center().x, maxf(y, _room.position.y + 70.0 * _by))


func _slab(middle: Vector2, wide: float, tall: float, slant: float, colour: Color) -> void:
	var half := Vector2(wide, tall) * 0.5
	_stage.draw_colored_polygon(PackedVector2Array([
		middle + Vector2(-half.x + slant, -half.y), middle + Vector2(half.x + slant, -half.y),
		middle + Vector2(half.x - slant, half.y), middle + Vector2(-half.x - slant, half.y)]), colour)


## Words with a thick dark edge and a lip under them, as the buttons have.
func _words(
	text: String, middle: Vector2, size: float, colour: Color, alpha: float, grown: float = 1.0,
	widest: float = 0.0, tilt: float = 0.0
) -> void:
	if alpha <= 0.01 or text.is_empty():
		return
	var font := UiTheme.heavy
	var points := maxi(roundi(size), 8)
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
	if widest > 0.0 and wide > widest:
		points = maxi(floori(points * widest / wide), 8)
		wide = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
	_stage.draw_set_transform(middle, tilt, Vector2(grown, grown))
	var at := Vector2(-wide * 0.5, points * 0.36)
	var edge := maxi(roundi(points * 0.26), 4)
	var lip := Vector2(0.0, maxf(points * 0.07, 1.5))
	_stage.draw_string_outline(font, at + lip, text, HORIZONTAL_ALIGNMENT_LEFT, -1, points, edge,
		Color(INK, alpha))
	_stage.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, points, edge, Color(INK, alpha))
	if points >= 24:
		_stage.draw_string(font, at + lip * 0.8, text, HORIZONTAL_ALIGNMENT_LEFT, -1, points,
			Color(colour.darkened(0.42), alpha))
	_stage.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, points, Color(colour, alpha))
	_stage.draw_set_transform(Vector2.ZERO)


func _picture(from: Texture2D, middle: Vector2, across: float, alpha: float, turn: float = 0.0) -> void:
	_stage.draw_set_transform(middle, turn)
	_stage.draw_texture_rect(from, Rect2(Vector2(-across, -across) * 0.5, Vector2(across, across)), false,
		Color(1.0, 1.0, 1.0, alpha))
	_stage.draw_set_transform(Vector2.ZERO)


## Two slanted plates from either side, the boss's own colour on one, its name
## where they meet.
func _paint_arrives(one: Moment) -> void:
	var middle := _banner_middle()
	var t := one.age / IN
	var out := clampf((one.lasts - one.age) / OUT, 0.0, 1.0)
	var come := _swung(t) if t < 1.0 else 1.0
	var wide := _room.size.x
	var left := (come - 1.0) * wide + (out - 1.0) * wide
	var tall := 86.0 * _by
	var deep := one.colour.lerp(Color("#3a0d2a"), 0.62)
	var clip := middle + Vector2(0.0, 0.0)
	_slab(clip + Vector2(left, 7.0 * _by), wide * 1.2, tall + 14.0 * _by, 22.0 * _by, SHADOW)
	_slab(clip + Vector2(left, 0.0), wide * 1.2, tall + 10.0 * _by, 22.0 * _by, PAPER)
	_slab(clip + Vector2(-left, 0.0), wide * 1.2, tall, 22.0 * _by, deep)
	# Two thin bars of its colour run across, slower than the rest.
	var run := one.age * 46.0 * _by
	for k in 2:
		var y := (-0.5 if k == 0 else 0.5) * (tall - 13.0 * _by)
		_slab(middle + Vector2((run if k == 0 else -run) - left, y), wide * 0.72, 5.0 * _by, 1.3 * _by,
			Color(one.colour.lightened(0.15), 0.9))
	var seen := clampf((one.age - 0.10) / 0.1, 0.0, 1.0) * out
	var landed := 1.0 + 0.9 * exp(-maxf(one.age - 0.10, 0.0) * 16.0)
	var face := 112.0 * _by
	_picture(one.icon, Vector2(_room.position.x + 62.0 * _by + left, middle.y - 4.0 * _by), face * landed, seen,
		sin(one.age * 9.0) * 0.05)
	var words := Vector2(middle.x + 46.0 * _by, middle.y)
	_words(one.big, words + Vector2(0.0, -8.0 * _by), 40.0 * _by, PAPER, seen, landed, wide - 168.0 * _by, -0.035)
	_words(one.small, words + Vector2(0.0, 27.0 * _by), 18.0 * _by, one.colour.lightened(0.35), seen, 1.0,
		wide - 168.0 * _by, -0.035)


func _paint_beaten(one: Moment) -> void:
	var middle := _banner_middle()
	var seen := _there(one)
	var landed := 1.0 + 1.1 * exp(-one.age * 13.0) + 0.16 * exp(-one.jumped * 9.0)
	_words(one.big, middle, 62.0 * _by, Color("#e2482e"), seen, landed, _room.size.x - 60.0 * _by, -0.05)
	var under := clampf((one.age - 0.2) / 0.18, 0.0, 1.0) * seen
	var tag := middle + Vector2(0.0, 50.0 * _by)
	_slab(tag + Vector2(0.0, 3.0 * _by), 150.0 * _by * _swung(under), 32.0 * _by, 7.0 * _by, SHADOW)
	_slab(tag, 150.0 * _by * _swung(under), 32.0 * _by, 7.0 * _by, Color("#6a1418"))
	_words(one.small, tag, 19.0 * _by, PAPER, under, 1.0 + 0.35 * exp(-one.jumped * 9.0))


## No alarm and no red: a soft blue card, and something he can do about it.
func _paint_escaped(one: Moment) -> void:
	var seen := _there(one)
	var sunk := (1.0 - seen) * 14.0 * _by
	var wide := minf(_room.size.x - 40.0 * _by, 430.0 * _by)
	var middle := _banner_middle() + Vector2(0.0, sunk)
	var box := Rect2(middle - Vector2(wide * 0.5, 45.0 * _by), Vector2(wide, 90.0 * _by))
	_card(box, Color("#2a3040"), Color("#7c90b4"), seen)
	_words(one.big, Vector2(middle.x, box.position.y + 30.0 * _by), 29.0 * _by, Color("#dce8ff"), seen, 1.0,
		wide - 30.0 * _by)
	_words(one.small, Vector2(middle.x, box.position.y + 63.0 * _by), 17.0 * _by, PAPER, seen, 1.0,
		wide - 28.0 * _by)


var _cards: Dictionary = {}  ## colour -> ChunkyBox

func _card(box: Rect2, face: Color, rim: Color, alpha: float) -> void:
	if not _cards.has(face):
		_cards[face] = ChunkyBox.make(face, 16.0, 5.0)
	var look: ChunkyBox = _cards[face]
	look.face = Color(face, 0.95 * alpha)
	look.lip = Color(face.darkened(0.45), alpha)
	look.rim = Color(rim, 0.9 * alpha)
	_stage.draw_style_box(look, box)


## The land's name on a ribbon, which unrolls from the middle.
func _paint_land(one: Moment) -> void:
	var middle := _banner_middle()
	var seen := _there(one)
	var font := UiTheme.heavy
	var size := 38.0 * _by
	var long := font.get_string_size(one.big, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(size)).x
	var room := _room.size.x - 100.0 * _by
	var wide := minf(long + 70.0 * _by, room) * _swung(minf(one.age / 0.34, 1.0)) * smoothstep(0.0, 0.5, seen)
	var tall := 62.0 * _by
	var dark := one.colour.darkened(0.45)
	var tail := 30.0 * _by
	var drop := 13.0 * _by
	for s: float in [-1.0, 1.0]:
		# The ends, folded back behind it.
		var x := middle.x + s * wide * 0.5
		var y := middle.y + drop
		var sway := sin(one.age * 5.0 + s) * 2.0 * _by
		_stage.draw_colored_polygon(PackedVector2Array([
			Vector2(x - s * tail * 0.6, y - tall * 0.5), Vector2(x + s * tail, y - tall * 0.5 + sway),
			Vector2(x + s * tail * 0.55, y + sway), Vector2(x + s * tail, y + tall * 0.5 + sway),
			Vector2(x - s * tail * 0.6, y + tall * 0.5)]), Color(one.colour.darkened(0.22), seen))
		_stage.draw_colored_polygon(PackedVector2Array([
			Vector2(x, middle.y + tall * 0.5), Vector2(x - s * tail * 0.6, middle.y + tall * 0.5),
			Vector2(x - s * tail * 0.6, middle.y + tall * 0.5 + drop)]), Color(dark, seen))
	_stage.draw_rect(Rect2(middle.x - wide * 0.5, middle.y - tall * 0.5, wide, tall), Color(one.colour, seen))
	for y: float in [-0.5, 0.5]:
		_stage.draw_rect(Rect2(middle.x - wide * 0.5, middle.y + y * (tall - 11.0 * _by) - 1.2 * _by, wide, 2.4 * _by),
			Color(one.colour.lightened(0.5), 0.85 * seen))
	var words := clampf((one.age - 0.16) / 0.16, 0.0, 1.0) * seen
	_words(one.big, middle, size, PAPER, words, 1.0, room - 40.0 * _by)
	_words(one.small, middle - Vector2(0.0, tall * 0.5 + 17.0 * _by), 18.0 * _by, PAPER, words)


## The grand one.
func _paint_world(one: Moment) -> void:
	var seen := minf(clampf(one.age / 0.5, 0.0, 1.0), clampf((one.lasts - one.age) / (OUT * 2.0), 0.0, 1.0))
	_stage.draw_rect(Rect2(Vector2.ZERO, _view), Color(0.09, 0.07, 0.08, 0.60 * seen))
	var middle := _world_middle()
	var t := maxf(one.age - 0.7, 0.0)
	var put_on := 1.0 + 1.6 * exp(-t * 7.0)
	var crown := 190.0 * _by
	_picture(one.icon, middle - Vector2(0.0, 22.0 * _by + 60.0 * _by * exp(-t * 6.0) + sin(one.age * 2.0) * 4.0 * _by),
		crown * minf(put_on, 2.2), clampf((one.age - 0.7) / 0.15, 0.0, 1.0) * seen, sin(one.age * 1.6) * 0.04)
	var said := clampf((one.age - 1.25) / 0.2, 0.0, 1.0) * seen
	_words(one.big, middle + Vector2(0.0, 112.0 * _by), 46.0 * _by, one.colour, said,
		1.0 + 0.8 * exp(-maxf(one.age - 1.25, 0.0) * 12.0), _room.size.x - 40.0 * _by)
	_words(one.small, middle + Vector2(0.0, 156.0 * _by), 19.0 * _by, PAPER,
		clampf((one.age - 1.9) / 0.4, 0.0, 1.0) * seen, 1.0, _room.size.x - 40.0 * _by)


func _world_middle() -> Vector2:
	return Vector2(_room.get_center().x, _room.position.y + _room.size.y * 0.5 - 50.0 * _by)


## The small ones: a chip of a panel with a picture, what it is, and a word on it.
func _paint_plate(one: Moment) -> void:
	var font := UiTheme.heavy
	var big := roundi(22.0 * _by)
	var small := roundi(15.0 * _by)
	var widest := _room.size.x - 110.0 * _by
	var words := maxf(font.get_string_size(one.big, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x,
		font.get_string_size(one.small, HORIZONTAL_ALIGNMENT_LEFT, -1, small).x)
	words = minf(words, widest)
	var tall := 58.0 * _by
	var wide := words + 84.0 * _by
	var t := one.age / IN
	var come := _swung(t) if t < 1.0 else 1.0
	come *= smoothstep(0.0, 1.0, clampf((one.lasts - one.age) / OUT, 0.0, 1.0))
	var seen := clampf(come * 1.5, 0.0, 1.0)
	var at := Vector2(_room.get_center().x - wide * 0.5, _room.position.y + 8.0 * _by - (1.0 - come) * 34.0 * _by)
	_card(Rect2(at, Vector2(wide, tall)), UiTheme.PANEL_RAISED, one.colour, seen)
	var plate := at + Vector2(34.0 * _by, tall * 0.5 - 2.0 * _by)
	var jump := 1.0 + 0.5 * exp(-one.age * 9.0) + 0.4 * exp(-one.jumped * 9.0)
	_stage.draw_circle(plate, 22.0 * _by, Color(one.colour.darkened(0.55), seen), true, -1.0, true)
	_stage.draw_circle(plate, 22.0 * _by, Color(one.colour, seen), false, 2.5 * _by, true)
	if one.icon != null:
		_picture(one.icon, plate, 38.0 * _by * jump, seen)
	elif one.sort == Sort.DEED:
		_picture(UiIcons.of("best"), plate, 34.0 * _by * jump, seen)
	var x := at.x + 64.0 * _by
	_left(one.big, Vector2(x, at.y + 25.0 * _by), big, PAPER, seen, widest)
	_left(one.small, Vector2(x, at.y + 45.0 * _by), small, one.colour.lerp(PAPER, 0.45), seen, widest)


func _left(text: String, at: Vector2, size: int, colour: Color, alpha: float, widest: float) -> void:
	var font := UiTheme.heavy
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	if wide > widest:
		size = maxi(floori(size * widest / wide), 8)
	_stage.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 4, Color(INK, alpha * 0.8))
	_stage.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(colour, alpha))


# ---------------------------------------------------------- light, on the batch

static func _chance(k: float, salt: float) -> float:
	return fposmod(sin(k * 12.9898 + salt * 78.233) * 43758.5453, 1.0)


func _paint_lights() -> void:
	if _view == Vector2.ZERO:
		return
	if _plate != null and _plate.sort in [Sort.LEVEL, Sort.DUST]:
		_paint_plate_star(_plate)
	if _banner == null:
		return
	match _banner.sort:
		Sort.BEATEN:
			_shower(_banner)
		Sort.WORLD:
			_paint_rockets(_banner)


## The star on a level's plate and the one on Stardust's come off the sheet.
func _paint_plate_star(one: Moment) -> void:
	var font := UiTheme.heavy
	var words := maxf(font.get_string_size(one.big, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(22.0 * _by)).x,
		font.get_string_size(one.small, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(15.0 * _by)).x)
	var wide := minf(words, _room.size.x - 110.0 * _by) + 84.0 * _by
	var t := one.age / IN
	var come := (_swung(t) if t < 1.0 else 1.0) * smoothstep(0.0, 1.0, clampf((one.lasts - one.age) / OUT, 0.0, 1.0))
	var at := Vector2(_room.get_center().x - wide * 0.5 + 34.0 * _by,
		_room.position.y + 35.0 * _by - (1.0 - come) * 34.0 * _by)
	var seen := clampf(come * 1.5, 0.0, 1.0)
	var size := 36.0 * _by * (1.0 + 0.5 * exp(-one.age * 9.0) + 0.4 * exp(-one.jumped * 9.0))
	_batch.sprite(FxSheet.STAR5 if one.sort == Sort.LEVEL else FxSheet.STARDUST, at, size, size,
		sin(one.age * 4.0) * 0.12, Color(1.0, 1.0, 1.0, seen))
	# It bursts as it lands.
	var s := minf(one.age, one.jumped) / 0.5
	if s < 1.0 and not _calm:
		for k in 9:
			var way := Vector2.from_angle(k * TAU / 9.0 + 0.2)
			_batch.along(FxSheet.STREAK, at + way * 22.0 * _by, at + way * (24.0 + 40.0 * s) * _by, 8.0 * _by * (1.0 - s),
				Color(one.colour.lightened(0.3), 1.0 - s))


## Coins from over the banner, for a boss.
func _shower(one: Moment) -> void:
	var middle := _banner_middle()
	var seen := _there(one)
	for k in 10:
		var a := k * TAU / 10.0 + one.age * 0.5
		# From behind the words, which are under this: so it begins outside them.
		var way := Vector2(cos(a), sin(a) * 0.6)
		var clear := minf(140.0 / maxf(absf(way.x), 0.01), 62.0 / maxf(absf(way.y), 0.01))
		if clear < 235.0:
			_batch.along(FxSheet.WEDGE, middle + way * clear * _by, middle + way * 250.0 * _by, 70.0 * _by,
				Color(1.0, 0.55, 0.22, 0.42 * seen))
	var many := 12 if _calm else 26
	for k in many:
		var t := one.age - 0.5 * _chance(k, 1.0)
		if t < 0.0:
			continue
		var x := middle.x + (_chance(k, 2.0) - 0.5) * _room.size.x * 0.95
		var y := middle.y - 70.0 * _by - 190.0 * _by * t + 560.0 * _by * t * t
		# Beside the words and not in front of them.
		if y > _room.end.y or absf(x - middle.x) < 178.0 * _by \
				and y > middle.y - 135.0 * _by and y < middle.y + 78.0 * _by:
			continue
		var size := (20.0 + 12.0 * _chance(k, 3.0)) * _by
		_batch.sprite(FxSheet.COIN_0 + int(t * 20.0 + k) % 8, Vector2(x, y), size, size, 0.0,
			Color(1.0, 1.0, 1.0, seen * minf(t * 8.0, 1.0)))


func _light_rockets(delta: float) -> void:
	for i in range(_rockets.size() - 1, -1, -1):
		var was := _rocket_age[i]
		_rocket_age[i] += delta
		if was < 0.5 and _rocket_age[i] >= 0.5:
			AudioManager.play("rocket_pop", 1.0, 0.9 + 0.3 * _rockets[i].w)
		if _rocket_age[i] > 2.1:
			_rockets.remove_at(i)
			_rocket_age.remove_at(i)
	_next_rocket -= delta
	if _next_rocket <= 0.0 and _banner.age < _banner.lasts - 1.2 and _rockets.size() < 5:
		_next_rocket = _rng.randf_range(0.25, 0.7) * (2.0 if _calm else 1.0)
		_rockets.append(Vector4(_rng.randf_range(0.12, 0.88), _rng.randf_range(0.04, 0.42),
			_rng.randi() % FIREWORKS.size(), _rng.randf()))
		_rocket_age.append(0.0)
		AudioManager.play("rocket_up")


func _paint_rockets(one: Moment) -> void:
	var seen := clampf((one.lasts - one.age) / (OUT * 2.0), 0.0, 1.0)
	var shine := clampf((one.age - 0.8) / 0.5, 0.0, 1.0) * seen
	var middle := _world_middle() - Vector2(0.0, 22.0 * _by)
	# Light from behind the crown: it is under everything else on the batch, and
	# the batch is over the crown, so it keeps clear of the middle.
	for k in 14:
		var a := k * TAU / 14.0 + one.age * 0.22
		var way := Vector2.from_angle(a)
		_batch.along(FxSheet.WEDGE, middle + way * 92.0 * _by, middle + way * (270.0 + 60.0 * (k % 2)) * _by, 92.0 * _by,
			Color(1.0, 0.80, 0.30, 0.34 * shine + FxBatch.LIGHT))
	for i in _rockets.size():
		var rocket := _rockets[i]
		var colour := FIREWORKS[int(rocket.z)]
		var top := Vector2(rocket.x * _room.size.x, _room.position.y + rocket.y * _room.size.y)
		var age := _rocket_age[i]
		if age < 0.0:
			continue
		if age < 0.5:
			var t := age / 0.5
			var low := top + Vector2(0.0, _room.size.y * 0.55)
			var head := low.lerp(top, 1.0 - (1.0 - t) * (1.0 - t))
			_batch.along(FxSheet.STREAK, head + Vector2(0.0, 70.0 * _by * (1.0 - t)), head, 9.0 * _by,
				Color(1.0, 0.86, 0.55, seen))
			continue
		var since := age - 0.5
		var t := since / 1.6
		var reach := (105.0 + 50.0 * rocket.w) * _by
		_batch.sprite(FxSheet.GLOW, top, reach * 2.6, reach * 2.6, 0.0,
			Color(colour, 0.5 * exp(-since * 4.0) * seen + FxBatch.LIGHT))
		var many := 26 if _calm else 44
		for k in many:
			var far := sqrt(_chance(k, rocket.w)) * 0.95 + 0.05
			var way := Vector2.from_angle(k * 2.39996 + rocket.w * 9.0) * far
			var here := top + (way * (1.0 - exp(-since * 3.4)) + Vector2(0.0, 0.13 * since * since)) * reach
			var then := maxf(since - 0.12, 0.0)
			var was := top + (way * (1.0 - exp(-then * 3.4)) + Vector2(0.0, 0.13 * then * then)) * reach
			var lit := pow(1.0 - t, 1.2) * seen
			_batch.along(FxSheet.STREAK, was - way * 3.0, here + way * 3.0, 7.0 * _by * (0.5 + 0.5 * (1.0 - t)),
				Color((colour if k % 4 > 0 else PAPER).lightened(0.12), lit))
