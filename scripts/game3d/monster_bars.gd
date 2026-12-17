class_name MonsterBars
extends Node2D
## The bars over their heads: only for who has been hurt, and never for a boss,
## whose bar is the HUD's. All of them are one batch.

const DARK := Color("#2a1b3d")
const EMPTY := Color("#51406b")
const LEFT := Color("#ff5a4f")
const LIGHT := Color("#ff9b84")
const LOST := Color("#fff0c9")
const GOLD := Color("#ffce45")
const WIDE := 70.0
const TALL := 13.0

var view: MonsterView
var _ink := InkBatch.new(900)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	_ink.clear()
	for body: MonsterBody in view.standing():
		var one := body.one
		if one.boss or one.hp >= one.max_hp or body.leaving >= 0.0:
			continue
		var special := one.elite or one.treasure
		var at := view.world.place(one.at, body.top() + 0.22)
		var wide := WIDE * (1.35 if special else 1.0)
		var tall := TALL * (1.2 if special else 1.0)
		_pill(at + Vector2(0.0, 2.5), wide + 8.0, tall + 8.0, Color(DARK, 0.45))
		_pill(at, wide + 7.0, tall + 7.0, GOLD if special else DARK)
		_pill(at, wide + 2.0, tall + 2.0, DARK)
		_pill(at, wide, tall, EMPTY)
		_part(at, wide, tall, body.ghost, LOST, LOST)
		_part(at, wide, tall, one.share(), LEFT, LIGHT)
	_ink.flush(self)


## The left `share` of a pill, with light along the top of it.
func _part(at: Vector2, wide: float, tall: float, share: float, low: Color, high: Color) -> void:
	if share <= 0.0:
		return
	var long := maxf(wide * share, tall)
	var middle := at + Vector2((long - wide) * 0.5, 0.0)
	_pill(middle, long, tall, low)
	if high != low and long > tall:
		var half := Vector2(long - tall, 0.0) * 0.5
		var up := Vector2(0.0, -tall * 0.20)
		_ink.stroke(middle + up - half, middle + up + half, tall * 0.26, tall * 0.26, high, high)


func _pill(at: Vector2, wide: float, tall: float, colour: Color) -> void:
	var half := Vector2(maxf(wide - tall, 0.0) * 0.5, 0.0)
	if half.x > 0.0:
		_ink.stroke(at - half, at + half, tall, tall, colour, colour)
	_ink.disc(at - half, tall * 0.5, colour, colour, 12)
	_ink.disc(at + half, tall * 0.5, colour, colour, 12)
