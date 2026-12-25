class_name FxNumbers
extends RefCounted
## The figures that jump off a monster, and the gold that rises after it.
##
## KEPT READABLE when twenty come a second: blows of one kind that follow close
## on each other are added up in the number that is already there, which jumps
## again; and the rest take turns in three lanes, where a new one pushes those
## above it further up instead of being written over them. And whatever is left of
## one on top of another, apart() sorts out: the strongest and newest stay where
## they are, and the others make room.

const MOST := 26
const LANES := 3

## What each kind of blow is written in: colour, size, seconds.
const LOOKS: Dictionary = {
	"attack": [Color("#ffffff"), 35.0, 0.85],
	"click": [Color("#fff3a0"), 30.0, 0.75],
	"flurry": [Color("#ffa04a"), 34.0, 0.75],
	"storm": [Color("#6fdcff"), 30.0, 0.75],
	"heavy": [Color("#ff7a68"), 41.0, 0.95],
	"titan": [Color("#d08bff"), 66.0, 1.5],
	"slam": [Color("#7fe0ff"), 52.0, 1.2], "quake": [Color("#7fe0ff"), 41.0, 1.0], "bolt": [Color("#9fe6ff"), 28.0, 0.7],
	"bats": [Color("#ff7ab0"), 46.0, 1.1], "claws": [Color("#ff6a78"), 32.0, 0.75], "bleed": [Color("#ff5a70"), 27.0, 0.8],
	"rend": [Color("#ffb060"), 40.0, 0.9], "pounce": [Color("#ffc878"), 50.0, 1.2], "dead": [Color("#a6f08a"), 27.0, 0.75],
	"spear": [Color("#fff0c8"), 48.0, 1.1], "burst": [Color("#7df0a0"), 54.0, 1.2], "reap": [Color("#b8bcff"), 56.0, 1.3],
	"toll": [Color("#ffdc8a"), 64.0, 1.5],
	"crit": [Color("#ffd02e"), 47.0, 1.0],
	"gold": [Color("#ffd34d"), 28.0, 1.1],
	"dust": [Color("#e2c8ff"), 31.0, 1.8],
}


class Figure:
	var on: bool = false
	var kind: String = ""
	## What may be added to it. Figures are used again, so a figure that is
	## still "open" may long have become another one.
	var share: String = ""
	var value: float = 0.0
	var text: String = ""
	var age: float = 0.0
	## Since it last jumped, and since it was first written.
	var born: float = 0.0
	var life: float = 1.0
	var at := Vector3.ZERO
	## Where it first showed on the screen. It stays there: the camera keeps him
	## in one place, and so a number never drifts back over him as he runs on.
	var screen := Vector2.ZERO
	var placed: bool = false
	var lane: int = 0
	var crit: bool = false
	## Units it has been pushed up by others, and is on its way to.
	var push: float = 0.0
	var pushed: float = 0.0
	## Units it stands aside for another, and is on its way to.
	var aside: float = 0.0
	var order: int = 0
	## Since something was last added to it.
	var still: float = 0.0


## Units to a text unit: a wide window is drawn on more of them.
var scale: float = 1.0

var _figures: Array[Figure] = []
var _open: Dictionary = {}  ## what is added up together -> the Figure still open
var _next_lane: int = LANES - 1
var _count: int = 0
## Blows a second, going by the time between the last few.
var _rate: float = 0.0
var _quiet: float = 1.0


func _init() -> void:
	for _i in MOST:
		_figures.append(Figure.new())


func clear() -> void:
	for one: Figure in _figures:
		one.on = false
	_open.clear()


func live() -> int:
	var sum := 0
	for one: Figure in _figures:
		if one.on:
			sum += 1
	return sum


func blow(at: Vector3, amount: float, kind: String, crit: bool) -> void:
	_rate = lerpf(_rate, 1.0 / maxf(_quiet, 0.03), 0.35)
	_quiet = 0.0
	var great := kind in ["titan", "reap", "toll"]
	var key := "crit" if crit and not great else kind if LOOKS.has(kind) else "attack"
	# The more there are, the longer they are gathered.
	var gather := lerpf(0.06, 0.42, clampf((_rate - 4.0) / 10.0, 0.0, 1.0))
	# And in a storm of them it no longer matters which hand dealt which.
	var share := "crit" if key == "crit" else key if great or _rate < 9.0 else "many"
	_write(key, at, amount, 0.0 if great else gather, crit, share)


func gold(at: Vector3, amount: float) -> void:
	# In a rush it is one sum that goes on growing, not a pile of small ones.
	var before: Figure = _open.get("gold")
	var goes_on := before != null and before.on and before.share == "gold" and before.still < 0.7
	_write("gold", at, amount, 6.0 if goes_on else 0.8, false)


func dust(at: Vector3, amount: float) -> void:
	_write("dust", at, amount, 0.3, false)


func _write(
	key: String, at: Vector3, amount: float, gather: float, crit: bool, share: String = ""
) -> void:
	if share.is_empty():
		share = key
	var before: Figure = _open.get(share)
	if before != null and before.on and before.share == share and before.born < gather:
		before.value += amount
		before.text = _words(key, before.value, crit)
		before.age = minf(before.age, 0.03)
		before.still = 0.0
		return
	var one := _free()
	one.on = true
	one.kind = key
	one.share = share
	one.value = amount
	one.text = _words(key, amount, crit)
	one.age = 0.0
	one.born = 0.0
	one.life = float(LOOKS[key][2])
	if one.life < 1.2:
		one.life *= lerpf(1.0, 0.72, clampf((_rate - 4.0) / 10.0, 0.0, 1.0))
	one.at = at
	one.placed = false
	one.crit = crit
	one.push = 0.0
	one.pushed = 0.0
	one.aside = 0.0
	one.still = 0.0
	_count += 1
	one.order = _count
	if key in ["titan", "reap", "toll"] or key == "gold" or key == "dust":
		one.lane = -1
	else:
		# Large ones have the middle to themselves as soon as it gets busy.
		if key == "crit" and _rate > 4.0:
			one.lane = 0
		else:
			_next_lane = (_next_lane + 1) % LANES
			if _next_lane == 0 and _rate > 4.0:
				_next_lane = 1
			one.lane = _next_lane
		# Whoever is still in the way goes up by what is missing.
		var need := float(LOOKS[key][1]) * 1.22
		for other: Figure in _figures:
			if other.on and other != one and other.lane == one.lane:
				var gone := _risen(other) + other.pushed
				if gone < need:
					other.pushed += need - gone
	_open[share] = one


static func _words(key: String, value: float, crit: bool) -> String:
	if key == "gold":
		return "+%s Gold" % Num.format(value, 1)
	if key == "dust":
		return "+%d Stardust" % roundi(value)
	return Num.format(value, 1) + ("!" if crit else "")


func _free() -> Figure:
	var oldest := _figures[0]
	for one: Figure in _figures:
		if not one.on:
			return one
		if one.order < oldest.order:
			oldest = one
	return oldest


## How far up it has gone by itself: fast, then hardly.
static func _risen(one: Figure) -> float:
	var t := one.born / one.life
	if one.kind == "gold":  # Less than a blow rises, so that it never catches one up.
		return 22.0 * (1.0 - (1.0 - t) * (1.0 - t))
	if one.kind == "dust":
		return 64.0 * (1.0 - (1.0 - t) * (1.0 - t))
	return 74.0 * (1.0 - pow(1.0 - minf(t, 1.0), 2.4))


## How far down each of these has to move (up is below 0) so that none lies on
## another. The first stays, the next makes room for it, and so on: those that may
## sink do, the rest rise, unless that would take them over `top`.
static func apart(boxes: Array[Rect2], sinks: Array[bool], top: float) -> PackedFloat32Array:
	var moved := PackedFloat32Array()
	var put: Array[Rect2] = []
	for i in boxes.size():
		var box := boxes[i]
		var down := sinks[i]
		for _try in 24:
			var other := Rect2()
			for one: Rect2 in put:
				if one.intersects(box):
					other = one
					break
			if not other.has_area():
				break
			if not down and other.position.y - box.size.y - 1.0 < top:
				down = true
			box.position.y = other.end.y + 1.0 if down else other.position.y - box.size.y - 1.0
		put.append(box)
		moved.append(box.position.y - boxes[i].position.y)
	return moved


## `camera` turns a place in the world into one on the screen.
func paint(delta: float, batch: FxBatch, camera: Camera3D, room: Rect2) -> void:
	_quiet += delta
	if _quiet > 0.6:
		_rate = 0.0
	var live_ones: Array[Figure] = []
	for one: Figure in _figures:
		if not one.on:
			continue
		one.age += delta
		one.born += delta
		one.still += delta
		if one.age >= one.life:
			one.on = false
			continue
		one.push = lerpf(one.push, one.pushed, minf(delta * 16.0, 1.0))
		live_ones.append(one)
	# The strongest first and then the newest: that is who stays where he is.
	live_ones.sort_custom(func(a: Figure, b: Figure) -> bool:
		var strong_a := int(a.kind == "titan") * 2 + int(a.crit)
		var strong_b := int(b.kind == "titan") * 2 + int(b.crit)
		return strong_a > strong_b if strong_a != strong_b else a.order > b.order)
	var boxes: Array[Rect2] = []
	var sinks: Array[bool] = []
	for one: Figure in live_ones:
		boxes.append(_box(one, camera, room))
		sinks.append(one.kind == "gold")
	var moved := apart(boxes, sinks, room.position.y + 70.0 * scale)
	for i in range(live_ones.size() - 1, -1, -1):
		var one := live_ones[i]
		# At once when it is new; afterwards it slides.
		one.aside = moved[i] if one.born <= delta * 1.5 else lerpf(one.aside, moved[i], minf(delta * 18.0, 1.0))
		_paint_one(one, batch, boxes[i].get_center() + Vector2(0.0, one.aside))


## The room one takes up, before anybody stands aside.
func _box(one: Figure, camera: Camera3D, room: Rect2) -> Rect2:
	var size := float(LOOKS[one.kind][1]) * scale
	if not one.placed:
		one.placed = true
		one.screen = camera.unproject_position(one.at)
	var at := one.screen
	at.y -= (_risen(one) + one.push) * scale
	# Up and away to the right: he stands behind the monster, which from this
	# camera is under it and to the left, and nothing may hide him.
	at.x += (_risen(one) + one.push) * 0.42 * scale
	if one.kind == "gold":
		# Under the blow that earned it and beside it, never over it.
		at += Vector2(74.0, 40.0) * scale
	elif one.kind == "dust":
		at += Vector2(-86.0, -34.0) * scale
	if one.lane >= 0:
		at.x += (float([0.25, 1.15, -0.55][one.lane]) * (96.0 + 30.0 * clampf((_rate - 6.0) / 8.0, 0.0, 1.0))) * scale \
			* lerpf(0.55, 1.0, minf(one.born * 5.0, 1.0))
	# Long ones near the side of the window are moved in, not cut.
	var half := FxBatch.width_of(one.text, size) * 0.5 + 4.0
	at.x = clampf(at.x, room.position.x + half, maxf(room.end.x - half, room.position.x + half))
	# Under the row where the Ceremony puts its plates.
	at.y = maxf(at.y, room.position.y + 70.0 * scale + size * 0.5)
	return Rect2(at - Vector2(half, size * 0.46), Vector2(half * 2.0, size * 0.92))


func _paint_one(one: Figure, batch: FxBatch, at: Vector2) -> void:
	var look: Array = LOOKS[one.kind]
	var size := float(look[1]) * scale
	var t := one.age / one.life
	# Arrives too large and settles; a hard blow more so.
	var punch := 0.55 if one.kind == "attack" or one.kind == "click" or one.kind == "storm" else 1.0
	var grown := 1.0 + punch * exp(-one.age * 17.0) - 0.45 * exp(-one.age * 60.0)
	size *= grown * (1.0 - 0.18 * smoothstep(0.7, 1.0, t))
	var colour: Color = look[0]
	# A blow is white for the instant it lands.
	colour = colour.lerp(Color.WHITE, 0.85 * exp(-one.age * 26.0))
	colour.a = 1.0 - smoothstep(0.74, 1.0, t)
	if one.kind == "titan" or one.kind == "crit":
		batch.sprite(FxSheet.GLOW, at, size * 4.6, size * 2.4, 0.0,
			Color(look[0], 0.42 * colour.a * exp(-one.age * 3.0)))
	batch.words(one.text, at, size, colour, 0.16 if one.crit or one.kind == "titan" else 0.0)
