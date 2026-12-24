class_name Steady
extends Node
## Watches how smoothly a phone keeps up, and asks for a little less when it
## does not: a warm phone that stutters is worse than a slightly coarser land.
##
## Only the 3D picture gets coarser. Words, buttons and numbers stay as they are,
## nothing the player chose is changed, and it never goes back up by itself
## while the game is open, or the picture would keep changing.

## Seconds before it begins: everything is slow while a game loads.
const PATIENCE := 10.0
## It judges this many seconds at a time, and two bad ones in a row count.
const WINDOW := 4.0
## Fewer frames a second than this is a stutter.
const ENOUGH := 50.0
## A single frame longer than this is a pause (a call, a page), not slowness.
const PAUSE := 0.25

var _wait: float = PATIENCE
var _time: float = 0.0
var _frames: int = 0
var _bad: int = 0


func _process(delta: float) -> void:
	if tell(delta):
		Settings.ease_off()


## One more frame. Whether that is enough to ask for less.
func tell(delta: float) -> bool:
	if delta > PAUSE:
		_time = 0.0
		_frames = 0
		return false
	if _wait > 0.0:
		_wait -= delta
		return false
	_time += delta
	_frames += 1
	if _time < WINDOW:
		return false
	_bad = _bad + 1 if _frames / _time < ENOUGH else 0
	_time = 0.0
	_frames = 0
	if _bad < 2:
		return false
	_bad = 0
	_wait = 3.0  # Let the change show first.
	return true
