class_name Road
extends RefCounted
## The road: where it goes, and which land it runs through where.
##
## Everything in the fight is measured in METRES ALONG it (`at`). It runs off
## along +X for ever, winding a little; `side` is metres to the right of its
## middle as he runs, `over` metres above it.
##
## Lands are not a matter of how far: he may fight on one stage for an hour and
## the road goes on. They are laid ahead of him, with lay().

const WAVES: Array[Vector2] = [Vector2(1.5, 0.052), Vector2(0.6, 0.131)]
## Half of how wide the path itself is.
const HALF := 1.5

## Where the picture counts from, in metres along. He may run for a night, and
## hundreds of thousands of metres out the numbers a graphics card works with
## are too coarse to keep anything still. So now and then GameWorld moves this up
## behind him; spot() takes it off, and `at` itself never changes.
static var origin: float = 0.0

## Where each land begins: (metres along, index into ZoneManager.zones).
var lands: Array[Vector2] = [Vector2(0.0, 0.0)]


func restart(land: int) -> void:
	lands = [Vector2(-1000.0, land)]


## From `from` metres on, the road runs through `land`.
func lay(from: float, land: int) -> void:
	if int(lands.back().y) == land:
		return
	while lands.size() > 1 and lands.back().x >= from:
		lands.pop_back()
	if int(lands.back().y) == land:
		return
	lands.append(Vector2(from, land))
	if lands.size() > 8:
		lands.pop_front()


func land_at(at: float) -> int:
	for i in range(lands.size() - 1, -1, -1):
		if at >= lands[i].x:
			return int(lands[i].y)
	return int(lands[0].y)


## The borders between `from` and `to`, where one land becomes another.
func borders_between(from: float, to: float) -> Array[float]:
	var found: Array[float] = []
	for i in range(1, lands.size()):
		if lands[i].x >= from and lands[i].x <= to:
			found.append(lands[i].x)
	return found


static func bend(at: float) -> float:
	var z := 0.0
	for wave: Vector2 in WAVES:
		z += sin(at * wave.y) * wave.x
	return z


## Which way it heads there, as an angle to turn things about +Y by.
static func heading(at: float) -> float:
	var slant := 0.0
	for wave: Vector2 in WAVES:
		slant += cos(at * wave.y) * wave.x * wave.y
	return -atan(slant)


static func spot(at: float, side: float = 0.0, over: float = 0.0) -> Vector3:
	return Vector3(at - origin, over, bend(at) + side)
