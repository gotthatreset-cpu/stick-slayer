class_name HudMeter
extends Control
## A bar that says how much there is of something. What was just taken stays
## behind for a moment, pale, so that one can see how much it was.

const WAIT := 0.35  ## How long the pale piece stands before it drains.

var colour := UiTheme.GOOD
var pale := Color("#fff1d6")
var icon: String = ""
var letters: int = 13
var align: HorizontalAlignment = HudDraw.CENTRE
## How round its ends are.
var corner: float = 999.0

var _share: float = 0.0
var _trail: float = 0.0
var _wait: float = 0.0
var _words: String = ""
var _aside: String = ""
var _flash: float = 0.0
var _asked: float = 0.0
var _clock: float = 0.0


static func make(new_colour: Color, new_icon: String = "", new_letters: int = 13) -> HudMeter:
	var meter := HudMeter.new()
	meter.colour = new_colour
	meter.icon = new_icon
	meter.letters = new_letters
	return meter


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	resized.connect(queue_redraw)


func _ready() -> void:
	set_process(_trail > _share or _flash > 0.0)


## `share` is 0 to 1; `aside` stands at the right end. Redraws only when
## something can be seen to have changed. `jump` leaves nothing behind.
func tell(share: float, words: String, aside: String = "", jump: bool = false) -> void:
	share = clampf(share, 0.0, 1.0) if not is_nan(share) else 0.0
	if jump:
		_trail = share
	elif share < _share - 0.002:
		if _trail <= _share + 0.001:
			_trail = _share
			_wait = WAIT
		set_process(true)
	var same := roundi(share * size.x * 2.0) == roundi(_share * size.x * 2.0)
	if same and words == _words and aside == _aside and not jump:
		# Remember it all the same, or a slow drain would never add up.
		return
	_share = share
	_trail = maxf(_trail, share)
	_words = words
	_aside = aside
	queue_redraw()


## Show which part of it would go: `share` of the whole, 0 for nothing. More
## than there is shows red.
func ask(share: float) -> void:
	if is_equal_approx(share, _asked):
		return
	_asked = share
	if share > 0.0:
		set_process(true)
	queue_redraw()


func flash() -> void:
	_flash = 1.0
	set_process(true)
	queue_redraw()


func _process(delta: float) -> void:
	_wait -= delta
	_clock += delta
	if _wait <= 0.0 and _trail > _share:
		_trail = maxf(_trail - maxf((_trail - _share) * 6.0, 0.15) * delta, _share)
	_flash = maxf(_flash - delta * 2.2, 0.0)
	queue_redraw()
	if _trail <= _share and _flash <= 0.0 and _asked <= 0.0:
		set_process(false)


func _draw() -> void:
	var round_by := minf(corner, size.y * 0.5)
	var all := Rect2(Vector2.ZERO, size)
	HudDraw.block(self, all.grow(1.5), Color(0.06, 0.03, 0.14, 0.95), round_by + 1.5)
	HudDraw.block(self, all, Color("#2b2050"), round_by)
	var least := size.y if round_by > 3.0 else 2.0
	if _trail > _share + 0.002:
		HudDraw.block(self, Rect2(0.0, 0.0, maxf(size.x * _trail, least), size.y), pale, round_by)
	if _share > 0.0:
		var wide := maxf(size.x * _share, least)
		HudDraw.block(self, Rect2(0.0, 0.0, wide, size.y), colour.darkened(0.30), round_by)
		HudDraw.block(self, Rect2(0.0, 0.0, wide, size.y - size.y * 0.16), colour, round_by)
		# The light comes from above here as well.
		if wide > size.y:
			HudDraw.block(self, Rect2(size.y * 0.3, size.y * 0.14, wide - size.y * 0.6, size.y * 0.20),
				Color(1.0, 1.0, 1.0, 0.36))
	if _asked > 0.0:
		var lit := 0.5 + 0.5 * sin(_clock * 9.0)
		var enough := _share >= _asked - 0.0005
		var from_ := maxf(_share - _asked, 0.0) if enough else 0.0
		var to := _share if enough else _asked
		HudDraw.block(self, Rect2(size.x * from_, 0.0, maxf(size.x * (to - from_), 3.0), size.y),
			Color("#fff8e6", 0.45 + 0.45 * lit) if enough else Color("#ff3b2e", 0.45 + 0.4 * lit), round_by)
	if _flash > 0.0:
		HudDraw.block(self, all, Color(1.0, 1.0, 1.0, _flash * 0.7), round_by)
	var from := size.y * 0.45
	if not icon.is_empty():
		# On a dark knob, or the blue drop would be lost on the blue bar.
		var big := size.y * 1.35
		HudDraw.disc(self, Vector2(big * 0.22, size.y * 0.5), size.y * 0.82, Color("#150d2e"))
		UiIcons.paint(self, icon, Rect2(-big * 0.28, (size.y - big) * 0.5, big, big))
		from = big * 0.80
	var room := Rect2(from, 0.0, size.x - from - size.y * 0.45, size.y)
	var edge := maxi(roundi(letters * 0.32), 3)
	if not _aside.is_empty():
		var used := HudDraw.words(self, _aside, room, letters, Color.WHITE, HudDraw.RIGHT, edge)
		room.size.x -= used + 8.0
	if not _words.is_empty():
		HudDraw.words(self, _words, room, letters, Color.WHITE, align, edge)
