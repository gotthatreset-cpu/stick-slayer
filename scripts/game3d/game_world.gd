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
const TALL_WIDE := 20.0
const ACROSS_UPRIGHT := 11.6
## Where in the space left for the fight his feet are.
const STANDS_WIDE := Vector2(0.38, 0.66)
const STANDS_UPRIGHT := Vector2(0.38, 0.76)

var battle: Battle
var road := Road.new()
var land: LandView
var monsters: MonsterView
var hero: HeroView
var fx: FightFx
var camera: Camera3D
## He carries a light, and it is most of what there is to see by.
var torch: OmniLight3D

var _shake: float = 0.0
var _laid: int = -1
## Metres to a viewport unit at his feet.
var _unit: float = 0.01
## Where he is to be shown, instead of the space the HUD leaves: for the title.
var frame := Rect2()
## Metres from the camera to him.
var away: float = 30.0
## How far behind him (below 0) and ahead of him the picture goes, in metres of
## road: for what stands on it, and for what drifts far below. And how far from
## the camera the furthest of the ground in it is.
var seen := Vector2(-15.0, 30.0)
var seen_below := Vector2(-25.0, 90.0)
var deepest: float = 60.0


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
	torch = OmniLight3D.new()
	torch.name = "Torch"
	torch.light_color = Color("#ffb070")
	torch.omni_range = 11.0
	torch.omni_attenuation = 1.15
	torch.shadow_enabled = false
	add_child(torch)
	if Platform.is_handheld():
		add_child(Steady.new())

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
	_carry_torch()


## Over his head and a little towards us, so that the faces we see are lit. It
## flickers slowly, and burns red-hot while he storms along.
func _carry_torch() -> void:
	var flicker := 1.0
	if not LandAir.calm():
		flicker += 0.07 * sin(_clock * 9.1) * sin(_clock * 3.7) + 0.05 * sin(_clock * 17.3 + 1.0)
	torch.position = spot(battle.at + 0.7, 0.0, 2.7) + camera.global_basis.z * 1.6
	torch.light_energy = (2.6 + 1.2 * battle.rush) * flicker
	torch.light_color = Color("#ffb070").lerp(Color("#ff6a2a"), battle.rush * 0.7)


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
	# A step back for a boss and all his gold, and one when he storms along.
	# Nothing else moves it: monsters fall several times a second, and a picture
	# that answered to each of them would never be still.
	var foe := battle.target()
	var boss_near := foe != null and foe.boss and foe.at - battle.at < 8.0
	var want := 1.10 if boss_near else 1.0 + 0.06 * battle.rush
	_zoom = lerpf(_zoom, want, 1.0 - exp(-delta * 1.6))
	_unit = (ACROSS_UPRIGHT / view.x if upright else TALL_WIDE / view.y) * _zoom
	away = _unit * view.y * 0.5 / tan(deg_to_rad(FOV) * 0.5)
	var yaw := deg_to_rad(YAW_UPRIGHT if upright else YAW_WIDE)
	var pitch := deg_to_rad(PITCH)
	var ahead := Vector3(cos(yaw), 0.0, -sin(yaw))
	var forward := ahead * cos(pitch) + Vector3.DOWN * sin(pitch)
	var right := forward.cross(Vector3.UP).normalized()
	var up := right.cross(forward)
	# Move sideways and up until he is where he should be on the screen.
	var stands := STANDS_UPRIGHT if upright else STANDS_WIDE
	var wanted := free.position + free.size * stands
	var off := (view * 0.5 - wanted) * _unit
	# The road winds and he with it; the camera only half follows.
	var him := Vector3(battle.at - Road.origin, 0.0, Road.bend(battle.at) * 0.8)
	camera.basis = Basis(right, up, -forward)
	camera.position = him - forward * away + right * off.x - up * off.y
	_look_how_far(view, upright)
	if _shake > 0.0:
		_shake = maxf(_shake - delta * 1.8, 0.0)
		if not LandAir.calm():
			# Smooth, not a jitter, and from side to side only.
			var amount := _shake * _shake * 0.22
			camera.position += right * amount * sin(_clock * 37.0) * cos(_clock * 11.0)
	if battle.at - Road.origin > rebase_after and not Hero.is_boss_stage() and not battle.running:
		_rebase()



var _measured: Array = []


## Whatever the window's shape, the land is laid as far as one can see and a bit
## further, so that nothing is ever put down in plain sight.
func _look_how_far(view: Vector2, upright: bool) -> void:
	var dock := Layout.dock(view)
	var open := Rect2(Vector2.ZERO, Vector2(view.x, dock.position.y) if upright
		else Vector2(dock.position.x if dock.position.x > 0.0 else view.x, view.y))
	var now := [open.size.round(), snappedf(_unit, 0.0002), frame]
	if now == _measured:
		return
	_measured = now
	if frame.size != Vector2.ZERO:
		open = Rect2(Vector2.ZERO, view)  # the title has no dock
	deepest = away
	# Trees are tall and cliffs go down: each is in sight where the ground at its
	# foot or its top is not.
	seen = _stretch(open, [0.0, 6.0, -4.0], -14.0, 11.0) + Vector2(-4.0, 6.0)
	seen_below = _stretch(open, [-11.0, -34.0], -62.0, 24.0) + Vector2(-8.0, 10.0)


## The part of the road's length that can be seen through `open` at any of these
## heights, of what lies between two distances to its side.
func _stretch(open: Rect2, heights: Array, far_side: float, near_side: float) -> Vector2:
	var found := Vector2(INF, -INF)
	var him := battle.at - Road.origin
	var strip := PackedVector2Array([Vector2(-1000.0, far_side), Vector2(1000.0, far_side),
		Vector2(1000.0, near_side), Vector2(-1000.0, near_side)])
	for height: float in heights:
		var ground := PackedVector2Array()
		for corner: Vector2 in [open.position, Vector2(open.end.x, open.position.y), open.end,
				Vector2(open.position.x, open.end.y)]:
			var from := camera.project_ray_origin(corner)
			var way := camera.project_ray_normal(corner)
			var hit := from + way * minf((height - from.y) / minf(way.y, -0.05), 400.0)
			ground.append(Vector2(hit.x - him, hit.z))
		for piece: PackedVector2Array in Geometry2D.intersect_polygons(ground, strip):
			for spot_: Vector2 in piece:
				found = Vector2(minf(found.x, spot_.x), maxf(found.y, spot_.x))
				if height == 0.0:
					deepest = maxf(deepest,
						(Vector3(spot_.x + him, 0.0, spot_.y) - camera.position).dot(-camera.global_basis.z))
	return found if found.x < found.y else Vector2(-15.0, 30.0)


func _on_shake(trauma: float) -> void:
	_shake = clampf(_shake + trauma, 0.0, 1.2)
