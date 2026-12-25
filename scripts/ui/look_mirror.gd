class_name LookMirror
extends Control
## Him, large, at the top of the Looks page: the same man as on the road, in what
## he is wearing and whatever is being tried on, standing proudly and turning
## slowly to be looked at. A drag turns him by hand.

## Slot -> item id, over the top of what he really has on.
var trying: Dictionary = {}

const SUN := Vector3(-48.0, -32.0, 0.0)
## Degrees he is turned from facing us when left alone, and how far he sways.
const FACING := -68.0
const SWAY := 34.0

var _view: SubViewport
var _picture: TextureRect
var _body: HeroBody
var _stage: Node3D
var _camera: Camera3D
var _ink: HeroInk
var _pose := HeroMoves.blank()
var _last := HeroMoves.blank()
var _clock: float = 0.0
var _turned: float = 0.0
var _held: bool = false
## Counts down a swing, to show a trail off.
var _show_off: float = 0.0
var _arc := PackedVector3Array()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	clip_contents = true
	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.msaa_3d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(_view)
	_stage = Node3D.new()
	_view.add_child(_stage)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = SUN
	sun.light_energy = 1.1
	sun.shadow_opacity = 0.5
	sun.light_color = Color("#ffd0a0")
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 20.0
	_view.add_child(sun)
	var air := WorldEnvironment.new()
	air.environment = Environment.new()
	air.environment.background_mode = Environment.BG_COLOR
	air.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.environment.ambient_light_color = Color("#8088a0")
	air.environment.ambient_light_energy = 0.6
	_view.add_child(air)
	_plinth()
	_camera = Camera3D.new()
	_camera.fov = 22.0
	_view.add_child(_camera)
	_sky()
	_body = HeroBody.new()
	_stage.add_child(_body)
	_ink = HeroInk.new()
	_view.add_child(_ink)
	_picture = TextureRect.new()
	_picture.texture = _view.get_texture()
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_picture)
	resized.connect(_fit)
	EventBus.cosmetic_equipped.connect(_on_equipped)
	EventBus.path_chosen.connect(_on_path)
	_fit()
	_dress()


func _exit_tree() -> void:
	if EventBus.cosmetic_equipped.is_connected(_on_equipped):
		EventBus.cosmetic_equipped.disconnect(_on_equipped)
	if EventBus.path_chosen.is_connected(_on_path):
		EventBus.path_chosen.disconnect(_on_path)


func try_on(item: Dictionary) -> void:
	trying = {String(item["slot"]): String(item["id"])}
	_dress()
	if String(item["slot"]) == "trail":
		_show_off = 0.5


func as_he_is() -> void:
	trying = {}
	_dress()


func _on_equipped(_slot: String, _id: String) -> void:
	trying = {}
	_dress()


func _dress() -> void:
	if _body == null:
		return
	Cosmetics.trying = trying
	# Whoever he is on a path has clothes of his own: what is tried on is tried on the man.
	_body.pretend_form = "man" if not trying.is_empty() else ""
	_body.dress()
	_body.scale = Vector3.ONE * lerpf(1.0, _body.large, 0.7)
	Cosmetics.trying = {}


func _on_path(_id: String) -> void:
	_dress()


## A round of the road, for him to stand on.
func _plinth() -> void:
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color("#5d4f51")
	stone.roughness = 1.0
	var grass := stone.duplicate() as StandardMaterial3D
	grass.albedo_color = Color("#3c4230")
	for one: Array in [[0.98, 0.16, -0.14, stone], [0.90, 0.07, -0.035, grass]]:
		var disc := CylinderMesh.new()
		disc.top_radius = one[0]
		disc.bottom_radius = float(one[0]) * 0.94
		disc.height = one[1]
		disc.radial_segments = 14
		disc.rings = 0
		var thing := MeshInstance3D.new()
		thing.mesh = disc
		thing.material_override = one[3]
		thing.position.y = one[2]
		_view.add_child(thing)


func _fit() -> void:
	if size.x < 2.0 or size.y < 2.0:
		return
	# As sharp as the screen is, whatever the window is stretched by.
	var sharp := clampf(get_viewport().get_screen_transform().get_scale().y, 1.0, 2.0)
	_view.size = Vector2i(size * sharp)
	var tall := maxf(3.05, 2.5 * size.y / size.x)
	var pitch := deg_to_rad(13.0)
	var forward := Vector3(0.0, -sin(pitch), -cos(pitch))
	_camera.basis = Basis(Vector3.RIGHT, Vector3.RIGHT.cross(forward), -forward)
	_camera.position = Vector3(0.0, 1.22, 0.0) \
		- forward * tall * 0.5 / tan(deg_to_rad(_camera.fov) * 0.5)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_held = (event as InputEventMouseButton).pressed
	elif event is InputEventMouseMotion and _held:
		_turned += (event as InputEventMouseMotion).relative.x * 0.6


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_clock += delta
	if not _held:
		_turned = lerpf(wrapf(_turned, -180.0, 180.0), 0.0, 1.0 - exp(-0.8 * delta))
	_stage.rotation_degrees.y = FACING + SWAY * sin(_clock * 0.55) + _turned
	if trying.has("trail") or Cosmetics.trail_colour().a > 0.0:
		_body.trail_colour = _trail()
	if _body.form.is_empty():
		HeroMoves.proud(_clock, _pose)
	else:
		PathMoves.proud(_body.form, _clock, _pose)
	_show_off = maxf(_show_off - delta, 0.0)
	if trying.has("trail") and _show_off <= 0.0 and fmod(_clock, 2.2) < delta:
		_show_off = 0.5
	if _show_off > 0.0 and _body.form.is_empty():
		_flourish(1.0 - _show_off / 0.5)
	_body.stand(_pose, delta, _stage.global_basis.x * -1.6)
	_ink.begin(delta)
	_draw_arc()
	_ink.finish()
	for i in HeroMoves.COUNT:
		_last[i] = _pose[i]


func _trail() -> Color:
	Cosmetics.trying = trying
	var chosen := Cosmetics.trail_colour()
	Cosmetics.trying = {}
	return chosen if chosen.a > 0.0 else _body.trail_colour


## One cut across and back up to his shoulder.
func _flourish(t: float) -> void:
	var cut := HeroMoves.swing(HeroMoves.CUT_LEFT, 0 if t < 0.2 else 2)
	var share := smoothstep(0.0, 0.2, t) if t < 0.2 else 1.0 - smoothstep(0.55, 1.0, t)
	if t >= 0.2:
		HeroMoves.mix(HeroMoves.swing(HeroMoves.CUT_LEFT, 0), cut, smoothstep(0.2, 0.45, t), _between)
	else:
		HeroMoves.mix(cut, cut, 0.0, _between)
	HeroMoves.mix(_pose, _between, share, _pose)
	if t > 0.2 and t < 0.5:
		for k in 5:
			HeroMoves.mix(_last, _pose, (k + 1) / 5.0, _between)
			var held := _stage.global_transform * HeroBody.weapon_at(_between)
			_arc.append(held.origin + held.basis.y * _body.reach * 0.4)
			_arc.append(held.origin + held.basis.y * _body.reach)


var _between := HeroMoves.blank()


func _draw_arc() -> void:
	@warning_ignore("integer_division")
	var many := _arc.size() / 2
	for k in range(1, many):
		var strong := float(k) / many
		var colour := Color(_body.trail_colour, strong * 0.9)
		_ink.quad(_arc[k * 2 - 2], _arc[k * 2 - 1], _arc[k * 2 + 1], _arc[k * 2],
			Color(colour, 0.0), colour.lerp(Color(1, 1, 1, colour.a), 0.5),
			colour.lerp(Color(1, 1, 1, colour.a), 0.5), Color(colour, 0.0))
	if many > 0 and _show_off < 0.28:
		_arc = _arc.slice(mini(_arc.size(), 4))


## A bit of evening sky behind him, with light in it. In the picture itself
## rather than behind it, because a trail has to have something to shine on.
func _sky() -> void:
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	var top := Color("#181418")
	var low := Color("#5a2420")
	var made := ImmediateMesh.new()
	made.surface_begin(Mesh.PRIMITIVE_TRIANGLES, paint)
	for k in 36:
		# Wedges round a place behind his head, every other one paler.
		for at: Vector2 in [Vector2.ZERO, _rim(k), _rim(k + 1)]:
			var colour := top.lerp(low, clampf(0.5 - at.y / 9.0, 0.0, 1.0))
			made.surface_set_color(colour.lerp(Color.WHITE, 0.08 if k % 4 < 2 else 0.0))
			made.surface_add_vertex(Vector3(at.x, at.y, -18.0))
	made.surface_end()
	var sky := MeshInstance3D.new()
	sky.mesh = made
	sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_camera.add_child(sky)


static func _rim(k: int) -> Vector2:
	return Vector2.from_angle(k * TAU / 36.0) * 24.0
