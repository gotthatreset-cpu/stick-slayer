class_name LandAir
extends Node3D
## The light in a land, the sky behind it, what drifts far below, and the mood:
## each land's own, running into the next one's at the bridge between them; the
## kind of world this is (ZoneManager.themes) over that; the hour, which gets a
## little later with every stage; and over all of it, a boss.

## The most there can be; how many depends on how much is in the picture.
const CLOUDS := 44
const ISLES := 12
## Metres of road between one cloud and the next, and the box they float in.
const CLOUD_STEP := 6.5
const ISLE_STEP := 24.0
## What the PC's renderer needs besides, found by comparing the two pictures.
const PC_SUN := 0.56
const PC_SHADE := 0.92
const MOST_LAMPS := 160
## Before and after a border, where the one light becomes the other.
const CHANGE := Vector2(-13.0, 5.0)

## A land's light, or a mix of two.
class Look:
	var top: Color
	var low: Color
	var fog: Color
	var fog_near: float
	var fog_far: float
	var sun: Color
	var energy: float
	var tilt: float
	var shade: Color
	var shade_energy: float
	var clouds: Color
	var stars: float
	var aurora: float

	static func read(zone: Dictionary) -> Look:
		var look := Look.new()
		var sky: Dictionary = zone["sky"]
		var fog_: Dictionary = zone["fog"]
		var light: Dictionary = zone["light"]
		var shade_: Dictionary = zone["shade"]
		look.top = Color(String(sky["top"]))
		look.low = Color(String(sky["low"]))
		look.stars = float(sky.get("stars", 0.0))
		look.aurora = float(sky.get("aurora", 0.0))
		look.fog = Color(String(fog_["colour"]))
		look.fog_near = float(fog_["near"])
		look.fog_far = float(fog_["far"])
		look.sun = Color(String(light["colour"]))
		look.energy = float(light["energy"])
		look.tilt = float(light.get("tilt", 50.0))
		look.shade = Color(String(shade_["colour"]))
		look.shade_energy = float(shade_["energy"])
		look.clouds = Color(String(zone.get("clouds", "#ffffff")))
		return look

	func between(b: Look, t: float) -> Look:
		var mix := Look.new()
		for colour: String in ["top", "low", "fog", "sun", "shade", "clouds"]:
			mix.set(colour, (get(colour) as Color).lerp(b.get(colour), t))
		for number: String in ["fog_near", "fog_far", "energy", "tilt", "shade_energy", "stars", "aurora"]:
			mix.set(number, lerpf(get(number), b.get(number), t))
		return mix


var view: LandView
var sun: DirectionalLight3D
var weather: LandWeather
var _air: Environment
var _sky: ShaderMaterial
var _clouds: MultiMeshInstance3D
var _isles: MultiMeshInstance3D
var _cloud_paint: ShaderMaterial
var _glows: MultiMeshInstance3D
var _glow_paint: ShaderMaterial
var _looks: Array[Look] = []
var _theme: Dictionary = {}
var _world_seen: int = -1

## Where between two lands he is, and what is shown of it.
var _mix: float = -1.0
var _pair := Vector2i(-1, -1)
## 0 to 1, each on its way to what is wanted.
var _menace: float = 0.0
var _menace_wanted: float = 0.0
var _hour: float = 0.0
## A moment of brightness when a boss falls, or lightning.
var _relief: float = 0.0
var _flash: float = 0.0
var _next_flash: float = 5.0
var _drawn: Vector4 = Vector4(-9.0, 0.0, 0.0, 0.0)
var _away: float = 0.0
var _fog := Vector2(9.0, 50.0)
var _fog_set := Vector2.ZERO
var _below_from := Vector4i(-99999, 0, 0, 0)
var _lamp_spots: Array = []
var _rng := RandomNumberGenerator.new()
var _linear: bool = RenderingServer.get_current_rendering_method() != "gl_compatibility"


func setup(new_view: LandView) -> void:
	view = new_view


func _ready() -> void:
	for i in ZoneManager.zone_count():
		_looks.append(Look.read(ZoneManager.zone(i)))
	sun = DirectionalLight3D.new()
	sun.name = "Sun"
	sun.shadow_enabled = true
	sun.shadow_opacity = 0.72
	sun.shadow_blur = 1.4
	sun.shadow_bias = 0.06
	sun.shadow_normal_bias = 1.2
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 52.0
	sun.directional_shadow_fade_start = 0.95
	add_child(sun)
	var room := WorldEnvironment.new()
	_air = Environment.new()
	room.environment = _air
	_air.background_mode = Environment.BG_COLOR
	_air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_air.fog_enabled = true
	_air.fog_mode = Environment.FOG_MODE_DEPTH
	_air.fog_density = 1.0
	_air.fog_depth_curve = 1.0
	add_child(room)
	_make_sky()
	_make_below()
	_make_glows()
	weather = LandWeather.new()
	weather.name = "Weather"
	add_child(weather)
	EventBus.boss_started.connect(_on_boss_started)
	EventBus.boss_beaten.connect(_on_boss_beaten)
	EventBus.boss_escaped.connect(_on_boss_escaped)
	EventBus.stage_changed.connect(_on_stage_changed)
	_on_stage_changed(Hero.stage)


func _exit_tree() -> void:
	EventBus.boss_started.disconnect(_on_boss_started)
	EventBus.boss_beaten.disconnect(_on_boss_beaten)
	EventBus.boss_escaped.disconnect(_on_boss_escaped)
	EventBus.stage_changed.disconnect(_on_stage_changed)


func _on_boss_started(_boss: Monster) -> void:
	_menace_wanted = 1.0


func _on_boss_beaten(_stage: int, _first: bool) -> void:
	_menace_wanted = 0.0
	_relief = 1.0


func _on_boss_escaped(_stage: int) -> void:
	_menace_wanted = 0.0


## The sky lours as soon as he is on his way to one.
func _on_stage_changed(_stage: int) -> void:
	_menace_wanted = 0.45 if Hero.is_boss_stage() else 0.0


static func calm() -> bool:
	return Settings.get("calm") == true


# ------------------------------------------------------------------ the parts

func _make_sky() -> void:
	var quad := MeshInstance3D.new()
	quad.name = "Sky"
	quad.mesh = QuadMesh.new()
	_sky = ShaderMaterial.new()
	_sky.shader = load("res://resources/shaders/land_sky.gdshader") as Shader
	_sky.render_priority = -100
	quad.material_override = _sky
	quad.custom_aabb = AABB(Vector3.ONE * -1.0e6, Vector3.ONE * 2.0e6)
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(quad)


func _make_below() -> void:
	_cloud_paint = ShaderMaterial.new()
	_cloud_paint.shader = load("res://resources/shaders/land.gdshader") as Shader
	_cloud_paint.set_shader_parameter("waves", Vector4.ZERO)
	_clouds = _many(view.mesh_of("far_cloud"), CLOUDS, _cloud_paint)
	_isles = _many(view.mesh_of("isle_meadow"), ISLES, view.paint(0.0))


func _many(mesh: Mesh, most: int, with: Material) -> MultiMeshInstance3D:
	var drawn := MultiMeshInstance3D.new()
	drawn.multimesh = MultiMesh.new()
	drawn.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	drawn.multimesh.mesh = mesh
	drawn.multimesh.instance_count = most
	drawn.material_override = with
	drawn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	drawn.custom_aabb = AABB(Vector3.ONE * -1.0e5, Vector3.ONE * 2.0e5)
	add_child(drawn)
	return drawn


func _make_glows() -> void:
	_glow_paint = ShaderMaterial.new()
	_glow_paint.shader = load("res://resources/shaders/land_glow.gdshader") as Shader
	_glow_paint.render_priority = 2
	_glows = MultiMeshInstance3D.new()
	_glows.multimesh = MultiMesh.new()
	_glows.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_glows.multimesh.use_colors = true
	_glows.multimesh.use_custom_data = true
	_glows.multimesh.mesh = QuadMesh.new()
	_glows.multimesh.instance_count = MOST_LAMPS
	_glows.multimesh.visible_instance_count = 0
	_glows.material_override = _glow_paint
	_glows.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_glows.custom_aabb = AABB(Vector3.ONE * -1.0e5, Vector3.ONE * 2.0e5)
	add_child(_glows)


## A lamp has come into sight, or one has gone. `spots` are metres along, to
## the side and up, its colour and how far it reaches.
func lamps_changed(laid: Dictionary[int, Array], kits: Dictionary[int, LandKit]) -> void:
	_lamp_spots.clear()
	for index: int in laid:
		for lamp: Array in kits[int(laid[index][0])].lamps.get(laid[index][1], []):
			_lamp_spots.append([index * LandView.CHUNK + float(lamp[0]), float(lamp[1]), float(lamp[2]),
				Color(String(lamp[3])), 1.0])
	_light_lamps()


func _light_lamps() -> void:
	var lamps := _lamp_spots + view.mark_lamps()
	var glows := _glows.multimesh
	var n := 0
	for lamp: Array in lamps:
		if n + 2 > MOST_LAMPS:
			break
		var colour := (lamp[3] as Color).srgb_to_linear()
		var reach := float(lamp[4])
		var x := float(lamp[0]) - Road.origin
		for flat in 2:
			var size := (3.6 if flat == 1 else 1.7) * reach
			glows.set_instance_transform(n, Transform3D(Basis.from_scale(Vector3.ONE * size),
				Vector3(x, 0.10 if flat == 1 else float(lamp[2]), float(lamp[1]))))
			glows.set_instance_color(n, Color(colour, 1.0) * (0.55 if flat == 1 else 1.0))
			glows.set_instance_custom_data(n, Color(1.0 - flat, fposmod(float(lamp[0]) * 1.7, 6.0), 0.0, 0.0))
			n += 1
	glows.visible_instance_count = n
	_glow_paint.set_shader_parameter("turns", Vector2(
		fmod(Road.origin * Road.WAVES[0].y, TAU), fmod(Road.origin * Road.WAVES[1].y, TAU)))


## The marks by the road came or went.
func marks_changed() -> void:
	_light_lamps()


# ---------------------------------------------------------------- every frame

func _process(delta: float) -> void:
	var world := view.world
	if world.battle == null:
		return
	var at := world.battle.at
	if Hero.world != _world_seen:
		_world_seen = Hero.world
		_take_theme()
	_find_place(at)
	var later := fmod(Hero.stage - 1.0, 20.0) / 19.0
	_hour = move_toward(_hour, later, delta * (0.06 if absf(later - _hour) < 0.5 else 0.5))
	_menace = move_toward(_menace, _menace_wanted, delta * (0.8 if _menace < _menace_wanted else 1.3))
	_relief = maxf(_relief - delta * 1.1, 0.0)
	_lightning(delta)
	var now := Vector4(_mix + _pair.x * 10.0 + _pair.y * 100.0, _hour, _menace, _relief + _flash)
	if not now.is_equal_approx(_drawn):
		_drawn = now
		_put_on()
	# How far off things are depends on the window, and the camera with it.
	if absf(world.away - _away) > 0.05 or _fog != _fog_set:
		_away = world.away
		_fog_set = _fog
		_air.fog_depth_begin = _away + _fog.x
		_air.fog_depth_end = _away + _fog.y
		sun.directional_shadow_max_distance = world.deepest + 2.0
	_drift(at)
	_blow(world)


## The weather is drawn flat over the picture, and has to be told how far the
## ground has slid along under it.
var _weather_from: float = NAN


func _blow(world: GameWorld) -> void:
	var view_size := get_viewport().get_visible_rect().size
	var at := world.battle.at
	var here := world.place(at)
	var along := world.place(at + 1.0) - here
	if not is_nan(_weather_from) and absf(at - _weather_from) < 30.0:
		weather.camera_at += along * (at - _weather_from)
		var delta := maxf(get_process_delta_time(), 0.001)
		weather.speed = lerpf(weather.speed, (at - _weather_from) / delta, minf(delta * 4.0, 1.0))
		weather.heading = along
	_weather_from = at
	weather.view_size = view_size
	var strength := float((ZoneManager.zone(_pair.y if _mix > 0.5 else _pair.x).get("wind", {}) as Dictionary)
		.get("strength", 0.0))
	weather.gust = clampf(strength / 5400.0, 0.0, 1.0) * (0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.00031))
	var gust := 0.6 + weather.gust * 1.1
	for made: ShaderMaterial in view.paints():
		made.set_shader_parameter("gust", gust)


## Which two lands, and how far from the one to the other.
func _find_place(at: float) -> void:
	var lands := view.world.road.lands
	_pair = Vector2i(int(lands[0].y), int(lands[0].y))
	_mix = 0.0
	for i in range(1, lands.size()):
		if at > lands[i].x + CHANGE.x:
			_pair = Vector2i(int(lands[i - 1].y), int(lands[i].y))
			_mix = snappedf(smoothstep(CHANGE.x, CHANGE.y, at - lands[i].x), 0.004)
	var here := _pair.y if _mix > 0.4 else _pair.x
	weather.take(here, _theme)
	var isle := view.mesh_of("isle_" + String(ZoneManager.zone(here)["id"]))
	if _isles.multimesh.mesh != isle:
		_isles.multimesh.mesh = isle


func _lightning(delta: float) -> void:
	_flash = maxf(_flash - delta * 1.6, 0.0)
	if String(ZoneManager.zone(_pair.y if _mix > 0.5 else _pair.x)["id"]) != "storm" or calm():
		return
	_next_flash -= delta
	if _next_flash <= 0.0:
		_next_flash = _rng.randf_range(6.0, 15.0)
		_flash = 1.0


# ------------------------------------------------------------------ the colours

func _take_theme() -> void:
	_theme = ZoneManager.theme(Hero.world).duplicate()
	# Round again, and not quite the same.
	@warning_ignore("integer_division")
	var again := (Hero.world - 1) / maxi(ZoneManager.themes.size(), 1)
	if again > 0:
		for key: String in ["leaf", "wash", "sky"]:
			if _theme.has(key):
				var colour := Color(String(_theme[key]))
				colour.h = fposmod(colour.h + 0.07 * again, 1.0)
				_theme[key] = "#" + colour.to_html(false)
	for made: ShaderMaterial in view.paints():
		dress(made)
	_drawn.x = -99.0


## One of LandView's materials, in the colours of this world.
func dress(made: ShaderMaterial) -> void:
	var leaf := Color(String(_theme.get("leaf", "#808080"))).srgb_to_linear()
	var wash := Color(String(_theme.get("wash", "#808080"))).srgb_to_linear()
	made.set_shader_parameter("leaf", Vector3(leaf.r, leaf.g, leaf.b))
	made.set_shader_parameter("leaf_share", float(_theme.get("leaf_share", 0.0)))
	made.set_shader_parameter("wash", Vector3(wash.r, wash.g, wash.b))
	made.set_shader_parameter("wash_share", float(_theme.get("share", 0.0)))
	made.set_shader_parameter("shine", 1.0 + float(_theme.get("lamps", 0.0)) * 0.6)


func _themed(colour: Color, key: String, share: float) -> Color:
	return colour.lerp(Color(String(_theme[key])), share) if _theme.has(key) else colour


func _put_on() -> void:
	var look := _looks[_pair.x].between(_looks[_pair.y], _mix) if _mix > 0.0 else _looks[_pair.x]
	var sky_share := float(_theme.get("sky_share", 0.0))
	var dim := float(_theme.get("dim", 1.0))
	var late := _hour * _hour
	var top := _themed(look.top, "sky", sky_share).lerp(Color("#1a1430"), late * 0.16)
	var low := _themed(look.low, "sky", sky_share * 0.72).lerp(Color("#8a3a26"), late * 0.22 * dim)
	var fog := _themed(look.fog, "sky", sky_share * 0.72).lerp(Color("#6a3028"), late * 0.16 * dim)
	var light := _themed(look.sun, "sun", float(_theme.get("sun_share", 0.6))).lerp(Color("#ffb070"), late * 0.30)
	var shade := _themed(look.shade, "shade", 0.6).lerp(Color("#5a4878"), late * 0.22)
	var energy := look.energy * dim
	var fill := look.shade_energy * float(_theme.get("shade_dim", 1.0))
	var calm_low := low
	var calm_fog := fog
	var calm_shade := shade
	var calm_fill := fill
	if _menace > 0.0:
		var dark := _menace
		top = top.lerp(Color("#0c0206"), dark * 0.78)
		low = low.lerp(Color("#7a0e16"), dark * 0.70)
		fog = fog.lerp(Color("#420c12"), dark * 0.60)
		light = light.lerp(Color("#ff8f7a"), dark * 0.50)
		shade = shade.lerp(Color("#7a4a9a"), dark * 0.55)
		energy *= 1.0 - 0.26 * dark
		fill *= 1.0 - 0.12 * dark
	var lift := _relief * _relief * (0.2 if calm() else 0.5)
	energy *= 1.0 + lift
	energy += _flash * _flash * 0.6
	sun.light_color = light
	var both := _for_this_screen(energy, fill)
	sun.light_energy = both.x
	sun.rotation_degrees = Vector3(-lerpf(look.tilt + 5.0, look.tilt - 5.0, _hour), -lerpf(122.0, 138.0, _hour), 0.0)
	# On the PC's renderer the Environment changing while a boss is about costs
	# most of a second, once (seen in Godot 4.7). There a boss is in the sky,
	# the sun and the clouds only; the phone's renderer has it everywhere.
	var sky_low := low
	if not _linear:
		low = calm_low
		fog = calm_fog
		shade = calm_shade
		both.y = _for_this_screen(energy, calm_fill).y
	if not (low.is_equal_approx(_air.background_color) and shade.is_equal_approx(_air.ambient_light_color)
			and fog.is_equal_approx(_air.fog_light_color) and is_equal_approx(both.y, _air.ambient_light_energy)):
		_air.background_color = low
		_air.ambient_light_color = shade
		_air.ambient_light_energy = both.y
		_air.fog_light_color = fog
	_fog = Vector2(look.fog_near, look.fog_far)
	_sky.set_shader_parameter("top", top)
	_sky.set_shader_parameter("low", sky_low)
	_sky.set_shader_parameter("stars", maxf(look.stars, float(_theme.get("stars", 0.0))))
	_sky.set_shader_parameter("aurora", look.aurora)
	_sky.set_shader_parameter("flash", _flash * _flash * 0.6)
	var puffs := _themed(look.clouds, "sky", sky_share * 0.55).lerp(Color("#6a2a44"), _menace * 0.5).srgb_to_linear()
	_cloud_paint.set_shader_parameter("wash", Vector3(puffs.r, puffs.g, puffs.b) * 0.62)
	_cloud_paint.set_shader_parameter("wash_share", 1.0)
	_glow_paint.set_shader_parameter("strength",
		clampf(0.22 + float(_theme.get("lamps", 0.0)) * 0.62 + _menace * 0.35 + (1.2 - look.energy) * 0.45, 0.15, 1.0))


## The phone's renderer adds light up as light. The PC's adds up the numbers of
## the finished picture, where half as bright is 0.73 and not 0.5. So there the
## shade has to be given more and the sun less, for the same picture on both.
func _for_this_screen(energy: float, fill: float) -> Vector2:
	if _linear:
		return Vector2(energy, fill)
	var shaded := pow(fill, 1.0 / 2.2)
	return Vector2((pow(fill + energy * 0.93, 1.0 / 2.2) - shaded) * PC_SUN, shaded * PC_SHADE)


# --------------------------------------------------------------- far down there

## Clouds and other islands, a good way under the road. They are really there,
## so the camera gives them their slow passing by itself.
func _drift(at: float) -> void:
	var slow := Time.get_ticks_msec() * 0.0004
	var below := view.world.seen_below
	var from := floori((at + below.x - slow) / CLOUD_STEP)
	_clouds.position = Vector3(slow - Road.origin, 0.0, 0.0)
	_isles.position = Vector3(-Road.origin, 0.0, 0.0)
	_sky.set_shader_parameter("drift", Vector2(fmod(at * 0.0012, 64.0), fmod(at * -0.0009, 64.0)))
	var clouds := mini(ceili((below.y - below.x) / CLOUD_STEP) + 1, CLOUDS)
	var isles := mini(ceili((below.y - below.x) / ISLE_STEP) + 1, ISLES)
	var first := floori((at + below.x) / ISLE_STEP)
	var now := Vector4i(from, first, clouds, isles)
	if now == _below_from:
		return
	_below_from = now
	_clouds.multimesh.visible_instance_count = clouds
	_isles.multimesh.visible_instance_count = isles
	for i in clouds:
		var n := from + i
		_rng.seed = hash(Vector2i(n, 41))
		var deep := _rng.randf_range(13.0, 34.0)
		var place := Vector3((n + _rng.randf()) * CLOUD_STEP, -deep,
			-deep * 0.75 + _rng.randf_range(-26.0, 24.0))
		var size := _rng.randf_range(0.8, 1.9)
		_clouds.multimesh.set_instance_transform(i, Transform3D(
			Basis(Vector3.UP, _rng.randf_range(-0.5, 0.5) + 0.7).scaled(Vector3(size, size * 0.75, size)), place))
	for i in isles:
		var n := first + i
		_rng.seed = hash(Vector2i(n, 77))
		var deep := _rng.randf_range(11.0, 24.0)
		var side := _rng.randf_range(12.0, 22.0) if posmod(n, 2) == 0 else _rng.randf_range(-40.0, -24.0)
		_isles.multimesh.set_instance_transform(i, Transform3D(
			Basis(Vector3.UP, _rng.randf_range(-3.0, 3.0)).scaled(Vector3.ONE * _rng.randf_range(1.0, 1.9)),
			Vector3((n + _rng.randf_range(0.2, 0.8)) * ISLE_STEP, -deep, side - deep * 0.6)))
