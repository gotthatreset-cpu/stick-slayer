class_name HudOrb
extends Control
## Energy or mana, when there is room: a ball of glass on a stand, with the
## stuff itself in it. It slops about when some is spent.

const SHADER: Shader = preload("res://resources/shaders/orb.gdshader")
const STAND: Texture2D = preload("res://assets/sprites/orb_stand.png")
## Where the ball is on the picture of the stand, as shares of its size.
const BALL := Rect2(0.145, 0.060, 0.71, 0.71)

var _ball: ColorRect
var _front: Control
var _words: String = ""
var _level: float = 1.0
var _want: float = 1.0
var _trail: float = 1.0
var _wait: float = 0.0
var _tilt: float = 0.0
var _swing: float = 0.0
var _wave: float = 0.015
var _flash: float = 0.0
var _clock: float = 0.0
var _look: ShaderMaterial
var _asked: float = 0.0


static func make(light: Color, deep: Color) -> HudOrb:
	var orb := HudOrb.new()
	orb._look = ShaderMaterial.new()
	orb._look.shader = SHADER
	orb._look.set_shader_parameter("light", light)
	orb._look.set_shader_parameter("deep", deep)
	return orb


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_ball = ColorRect.new()
	_ball.material = _look
	_ball.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ball)
	_front = Control.new()
	_front.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_front.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_front.draw.connect(_draw_front)
	add_child(_front)
	resized.connect(_place)
	_place()


func _place() -> void:
	_ball.position = size * BALL.position
	_ball.size = size * BALL.size
	_front.size = size
	_front.queue_redraw()


func tell(share: float, words: String, jump: bool = false) -> void:
	share = clampf(share, 0.0, 1.0)
	if share < _want - 0.02:
		_wait = 0.30
		_trail = maxf(_trail, _want)
		_swing += (_want - share) * 5.0 * (1.0 if _swing >= 0.0 else -1.0) + 0.4
		_wave = minf(_wave + (_want - share) * 0.16, 0.07)
	_want = share
	if jump:
		_level = share
		_trail = share
	if words != _words:
		_words = words
		_front.queue_redraw()


## Show which part of it would go; see HudMeter.ask().
func ask(share: float) -> void:
	_asked = share


## There is not enough in it.
func refuse() -> void:
	_flash = 1.0
	_swing += 1.2


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	delta = minf(delta, 0.05)
	_clock += delta
	_level = lerpf(_level, _want, 1.0 - exp(-delta * 10.0))
	_wait -= delta
	if _wait <= 0.0:
		_trail = maxf(move_toward(_trail, _level, delta * 0.9), _level)
	_swing += (-_tilt * 60.0 - _swing * 2.4) * delta
	_tilt = clampf(_tilt + _swing * delta, -0.35, 0.35)
	_wave = lerpf(_wave, 0.012, 1.0 - exp(-delta * 1.6))
	_flash = maxf(_flash - delta * 2.5, 0.0)
	var lit := 0.55 + 0.45 * sin(_clock * 9.0) if _asked > 0.0 else 0.0
	for one: Array in [["asked", _asked], ["lit", lit], ["level", _level], ["trail", _trail], ["tilt", _tilt],
			["wave", _wave], ["flash", _flash], ["clock", _clock]]:
		_look.set_shader_parameter(one[0], one[1])


func _draw_front() -> void:
	_front.draw_texture_rect(STAND, Rect2(Vector2.ZERO, size), false)
	var ball := Rect2(size * BALL.position, size * BALL.size)
	HudDraw.words(_front, _words, Rect2(ball.position + Vector2(ball.size.x * 0.08, ball.size.y * 0.36),
		Vector2(ball.size.x * 0.84, ball.size.y * 0.30)), 22, Color.WHITE, HudDraw.CENTRE, 7)
