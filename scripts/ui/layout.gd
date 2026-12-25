class_name Layout
extends RefCounted
## Where everything goes, so that the HUD, the panels and the camera agree.
## All in the viewport's own units, inside the safe area.
##
## UPRIGHT: the fight on top, the row of skills under it, and the dock - one
## panel - across the bottom; tapping the page that is open folds it down to its
## tabs, and the fight grows into the room. WIDE: the dock is a sheet on the
## right that can be put away, and the skills are under the fight.
##
## The game never stops for a panel. Only the pause menu stops it.

## How much of the height the dock has, upright, and its width when wide.
const DOCK_SHARE := 0.43
const DOCK_WIDE := 470.0
## The strip with world, stage and the boss; and the row of skills.
const TOP_TALL := 148.0
const SKILLS_TALL := 78.0

## Upright, the skills of his path have a row of their own over the others: SkillBar
## says whether there is one.
const SECOND_ROW := 58.0
static var second_row: bool = false

## Upright, folded, only the tabs show: this tall, over the home indicator.
const FOLDED := 76.0

## Whether the dock is out. Use PanelHost to change it.
static var dock_out: bool = true
## How far out it has slid by now, 0 to 1. Only the camera cares: everything
## else goes straight to where it will be.
static var dock_slide: float = 1.0


static func safe(view: Vector2) -> Rect2:
	return Rect2(Platform.inset_left(), Platform.inset_top(),
		view.x - Platform.inset_left() - Platform.inset_right(),
		view.y - Platform.inset_top() - Platform.inset_bottom())


static func upright(view: Vector2) -> bool:
	return view.y > view.x


## The dock. To the very edges of the screen; keep what is in it inside safe().
static func dock(view: Vector2) -> Rect2:
	if upright(view):
		var tall := lerpf(FOLDED + Platform.inset_bottom(), dock_full(view).size.y, dock_slide)
		return Rect2(0.0, view.y - roundf(tall), view.x, roundf(tall))
	var wide := DOCK_WIDE + Platform.inset_right()
	return Rect2(view.x - (wide if dock_out else 0.0), 0.0, wide, view.y)


## Upright, the dock as it is when it is out.
static func dock_full(view: Vector2) -> Rect2:
	var tall := roundf(view.y * DOCK_SHARE)
	return Rect2(0.0, view.y - tall, view.x, tall)


static func skills(view: Vector2) -> Rect2:
	var inside := safe(view)
	if upright(view):
		var tall := SKILLS_TALL + (SECOND_ROW if second_row else 0.0)
		return Rect2(inside.position.x, dock(view).position.y - tall, inside.size.x, tall)
	return Rect2(inside.position.x, inside.end.y - SKILLS_TALL - 8.0,
		minf(dock(view).position.x, inside.end.x) - inside.position.x, SKILLS_TALL)


static func top(view: Vector2) -> Rect2:
	var inside := safe(view)
	var right := inside.end.x if upright(view) else minf(dock(view).position.x, inside.end.x)
	return Rect2(inside.position, Vector2(right - inside.position.x, TOP_TALL))


## What is left for the fight. The camera puts the road near the bottom of it.
static func fight(view: Vector2) -> Rect2:
	var right := view.x if upright(view) \
		else view.x - (DOCK_WIDE + Platform.inset_right()) * dock_slide
	var from := top(view).end.y
	return Rect2(0.0, from, right, skills(view).position.y - from)
