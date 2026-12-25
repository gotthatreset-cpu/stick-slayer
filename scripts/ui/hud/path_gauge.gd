class_name PathGauge
extends Control
## A small round clock by the skills of his path, for what it gathers: the
## werewolf's rage, how many of the dead follow him, how near the next slam is.

const ACROSS := 50.0

var battle: Battle
var _shown: Array = []


func _init() -> void:
	size = Vector2(ACROSS, ACROSS)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


static func wanted() -> bool:
	return Hero.path in ["werewolf", "necromancer", "frankenstein"]


## How full it is, what is written on it, and whether it is all there.
func _reads() -> Array:
	match Hero.path:
		"werewolf":
			var beast := float(Hero.active.get("beast", 0.0))
			if beast > 0.0:
				return [clampf(beast / maxf(Hero.stat("beast_seconds"), 1.0), 0.0, 1.0), str(ceili(beast)), true]
			return [Hero.rage / 100.0, "%d" % Hero.rage, false]
		"necromancer":
			var many := battle.arts.raised.size()
			return [clampf(many / maxf(Hero.stat("dead_most"), 1.0), 0.0, 1.0), str(many), many >= int(Hero.stat("dead_most"))]
		"frankenstein":
			var share := battle.arts.to_slam()
			return [share, "", share >= 1.0]
	return [0.0, "", false]


func _process(_delta: float) -> void:
	if not is_visible_in_tree():
		return
	var now := _reads()
	now[0] = snappedf(now[0], 0.02)
	now.append(Hero.path)
	if now != _shown:
		_shown = now
		queue_redraw()


func _draw() -> void:
	if _shown.is_empty():
		return
	var colour := Color(String(Content.path(Hero.path)["colour"])).lightened(0.12)
	var middle := size * 0.5
	HudDraw.disc(self, middle, 25.0, Color("#110d0e"))
	HudDraw.pie(self, middle, 23.5, _shown[0], UiTheme.ACCENT if _shown[2] else colour)
	HudDraw.disc(self, middle, 18.0, Color("#211a1b"))
	PathIcons.paint(self, "path_" + Hero.path, Rect2(middle - Vector2(17.0, 17.0), Vector2(34.0, 34.0)),
		Color.WHITE if _shown[1] == "" else Color(0.62, 0.6, 0.62))
	HudDraw.words(self, _shown[1], Rect2(middle - Vector2(20.0, 12.0), Vector2(40.0, 24.0)), 18, Color.WHITE,
		HudDraw.CENTRE, 5)
