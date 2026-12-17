class_name GameWorld
extends Node3D
## Everything behind the menus: the road, the lands, him, the monsters, and the
## camera that looks down on them at an angle.
##
## It owns the Battle and moves the rest to match it. It decides nothing about
## the fight; scripts/battle/battle.gd does, and says so on EventBus.

## Degrees the camera looks down, and how much it sees.
const PITCH := 38.0
const FOV := 24.0
## Degrees between where the camera faces and where the road goes. Small makes
## the road steep on the screen, which is what a tall phone has room for.
const YAW_WIDE := 50.0
const YAW_UPRIGHT := 24.0
## Metres from the top of the window to the foot of it when wide, and from side
## to side when upright.
const TALL_WIDE := 12.5
const ACROSS_UPRIGHT := 7.0
## Where in the space left for the fight his feet are.
const STANDS_WIDE := Vector2(0.42, 0.62)
const STANDS_UPRIGHT := Vector2(0.40, 0.72)

var battle: Battle
var road := Road.new()
var land: LandView
var monsters: MonsterView
var hero: HeroView
var fx: FightFx
var camera: Camera3D

var _shake: float = 0.0
var _laid: int = -1
## Metres to a viewport unit at his feet.
var _unit: float = 0.01
## Where he is to be shown, instead of the space the HUD leaves: for the title.
var frame := Rect2()
## Metres from the camera to him.
var away: float = 30.0


func _ready() -> void:
	add_to_group("world")
	battle = Battle.new()
	battle.name = "Battle"
	add_child(battle)
	land = LandView.new()
	land.name = "Land"
	land.setup(self)
	add_child(land)
	monsters = MonsterView.new()
	monsters.name = "Monsters"
	monsters.setup(self)
	add_child(monsters)
	hero = HeroView.new()
	hero.name = "Hero"
	hero.setup(self)
	add_child(hero)
	fx = FightFx.new()
	fx.name = "Fx"
	fx.setup(self)
	add_child(fx)
	camera = Camera3D.new()
	camera.name = "Camera"
	camera.fov = FOV
	camera.near = 2.0
	camera.far = 160.0
	add_child(camera)
	camera.make_current()

	EventBus.camera_shake_requested.connect(_on_shake)
	EventBus.stage_changed.connect(_on_stage_changed)
	EventBus.world_entered.connect(_on_world_entered)
	_on_world_entered(Hero.world)
	_move_camera(0.0)


func _exit_tree() -> void:
	for one: Array in [
		[EventBus.camera_shake_requested, _on_shake],
		[EventBus.stage_changed, _on_stage_changed],
		[EventBus.world_entered, _on_world_entered],
	]:
		if (one[0] as Signal).is_connected(one[1]):
			(one[0] as Signal).disconnect(one[1])


# -------------------------------------------------------------------- places

## Metres along the road, to its right, and over it.
func spot(at: float, side: float = 0.0, over: float = 0.0) -> Vector3:
	return Road.spot(at, side, over)


## The same, as a place on the SCREEN, for whatever is drawn flat on top.
func place(at: float, over: float = 0.0, side: float = 0.0) -> Vector2:
	return camera.unproject_position(Road.spot(at, side, over))


# ------------------------------------------------------------------- tapping

## A tap that no button wanted is a blow. The first finger comes as a mouse;
## the others, for those who drum with two thumbs, only as themselves.
func _unhandled_input(event: InputEvent) -> void:
	var tapped := false
	if event is InputEventMouseButton:
		var press := event as InputEventMouseButton
		tapped = press.pressed and press.button_index == MOUSE_BUTTON_LEFT
	elif event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		tapped = touch.pressed and touch.index > 0
	else:
		tapped = event.is_action_pressed("attack")
	if tapped and not Hero.ui_blocking:
		battle.click()


# -------------------------------------------------------------------- lands

## A new world, or a save just loaded: the road starts over.
func _on_world_entered(_world: int) -> void:
	Road.origin = 0.0
	_laid = Hero.land_of()
	road.restart(_laid)
	land.start_over()


## Another land begins ahead of him, out of sight.
func _on_stage_changed(_stage: int) -> void:
	var next := Hero.land_of()
	if next != _laid:
		_laid = next
		road.lay(land.border_ahead(), next)
		land.laid()


# ------------------------------------------------------------------- moving

func _process(delta: float) -> void:
	_move_camera(delta)


## Where the picture counts from moves up behind him now and then: see
## Road.origin. Everything that keeps a place in the world rather than asking
## Road.spot() each frame should listen to `rebased` and move by `by` metres.
signal rebased(by: float)
## About as far as float precision stays under a pixel. Tests make it short.
static var rebase_after: float = 150000.0


func _rebase() -> void:
	var by := floorf((battle.at - Road.origin - 60.0) / LandView.CHUNK) * LandView.CHUNK
	Road.origin += by
	land.rebased()
	hero.shift(by)
	monsters.shift(by)
	fx.shift(by)
	rebased.emit(by)


## Seconds of each thing the camera does, on its way to what is wanted.
var _free := Rect2()
var _zoom: float = 1.0
var _lead: float = 0.0
var _clock: float = 0.0


func _move_camera(delta: float) -> void:
	_clock += delta
	var view := get_viewport().get_visible_rect().size
	var upright := Layout.upright(view)
	var free := Layout.fight(view) if frame.size == Vector2.ZERO else frame
	# The dock slides in and out on a PC: the picture follows it, not jumps.
	if _free.size == Vector2.ZERO or delta <= 0.0 or absf(free.size.y - _free.size.y) > 1.0:
		_free = free
	else:
		var ease_ := 1.0 - exp(-delta * 7.0)
		_free = Rect2(_free.position.lerp(free.position, ease_), _free.size.lerp(free.size, ease_))
	free = _free
	# Closer when a boss is in reach; and a little ahead of him when he runs.
	var foe := battle.target()
	var boss_near := foe != null and foe.boss and foe.at - battle.at < 6.0
	_zoom = move_toward(_zoom, 0.90 if boss_near else 1.0, delta * 0.25)
	var running := battle.running and foe != null and foe.at - battle.at > 3.0
	var lead_most := 0.035 if upright or not Layout.dock_out else 0.015
	_lead = move_toward(_lead, lead_most if running else 0.0, delta * 0.05)
	_unit = (ACROSS_UPRIGHT / view.x if upright else TALL_WIDE / view.y) * _zoom
	away = _unit * view.y * 0.5 / tan(deg_to_rad(FOV) * 0.5)
	var yaw := deg_to_rad(YAW_UPRIGHT if upright else YAW_WIDE)
	var pitch := deg_to_rad(PITCH)
	var ahead := Vector3(cos(yaw), 0.0, -sin(yaw))
	var forward := ahead * cos(pitch) + Vector3.DOWN * sin(pitch)
	var right := forward.cross(Vector3.UP).normalized()
	var up := right.cross(forward)
	# Move sideways and up until he is where he should be on the screen.
	var stands := (STANDS_UPRIGHT if upright else STANDS_WIDE) - Vector2(_lead, -_lead * 0.6)
	var wanted := free.position + free.size * stands
	var off := (view * 0.5 - wanted) * _unit
	# The road winds and he with it; the camera only half follows.
	var him := Vector3(battle.at - Road.origin, 0.0, Road.bend(battle.at) * 0.8)
	camera.basis = Basis(right, up, -forward)
	camera.position = him - forward * away + right * off.x - up * off.y
	# Keep the next one in the picture, ahead of him, whatever the window.
	if foe != null:
		var there := Road.spot(foe.at, 0.0, 1.0)
		var room := free.grow(-free.size.x * 0.06)
		var on_screen := camera.unproject_position(there)
		var over := Vector2(maxf(on_screen.x - room.end.x, 0.0), minf(on_screen.y - room.position.y, 0.0))
		if over != Vector2.ZERO and foe.at - battle.at < 14.0:
			_push = _push.lerp(over, 1.0 - exp(-delta * 4.0))
		else:
			_push = _push.lerp(Vector2.ZERO, 1.0 - exp(-delta * 2.0))
		camera.position += (right * _push.x - up * _push.y) * _unit
	if _shake > 0.0:
		_shake = maxf(_shake - delta * 1.8, 0.0)
		if not LandAir.calm():
			# Smooth, not a jitter: two slow waves that fade with it.
			var amount := _shake * _shake * 0.30
			camera.position += right * amount * sin(_clock * 37.0) * cos(_clock * 11.0) \
				+ up * amount * sin(_clock * 31.0 + 1.3)
	if battle.at - Road.origin > rebase_after and not Hero.is_boss_stage() and not battle.running:
		_rebase()


var _push := Vector2.ZERO


func _on_shake(trauma: float) -> void:
	_shake = clampf(_shake + trauma, 0.0, 1.2)
