class_name Monster
extends RefCounted
## One monster on the road. Numbers only; scripts/game2d/monster_view.gd draws it.

## Different for every monster there has ever been in this session.
var id: int = 0
## Key into data/monsters.json.
var kind: String = ""
## Metres along the road.
var at: float = 0.0
## The stage it belongs to: some of the next one's are in sight already.
var stage: int = 1
var hp: float = 1.0
var max_hp: float = 1.0
var boss: bool = false
## A chest. Worth far more gold than it has any right to be.
var treasure: bool = false
## Bigger, tougher, better paid.
var elite: bool = false
## How much larger than the picture it is drawn.
var size: float = 1.0
## For anything about its looks that should differ from its neighbour's.
var dice: float = 0.0


func alive() -> bool:
	return hp > 0.0


func share() -> float:
	return clampf(hp / maxf(max_hp, 1e-9), 0.0, 1.0)


func display_name() -> String:
	var called := String(Content.monster(kind).get("name", kind.capitalize()))
	return "Dread %s" % called if elite else called
