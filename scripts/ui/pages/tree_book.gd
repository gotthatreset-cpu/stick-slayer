class_name TreeBook
extends RefCounted
## Which of the two trees is open: the great one, with skill points, or the
## Automator's, with points of its own. TreePage and TreeCanvas ask this and
## nobody else, so that they need not know there are two.

var auto: bool = false


static func of(is_auto: bool) -> TreeBook:
	var made := TreeBook.new()
	made.auto = is_auto
	return made


func nodes() -> Array:
	return Content.automator["nodes"] if auto else Content.tree


func groups() -> Array[Dictionary]:
	return [] as Array[Dictionary] if auto else Content.tree_groups


## How far out it goes, and where the names of its arms are written.
func reach() -> float:
	return float(Content.automator["reach"]) if auto else Content.tree_reach


func names_at() -> float:
	return 1010.0 if auto else 1270.0


func mine() -> Dictionary:
	return Automator.nodes if auto else Hero.nodes


func has(id: String) -> bool:
	return mine().has(id)


func can_reach(id: String) -> bool:
	return Automator.can_reach(id) if auto else Hero.can_reach(id)


func can_buy(id: String) -> bool:
	return Automator.can_buy(id) if auto else Hero.can_buy_node(id)


func buy(id: String) -> bool:
	return Automator.buy(id) if auto else Hero.buy_node(id)


func points() -> int:
	return Automator.points() if auto else Hero.skill_points()


func done() -> bool:
	return Automator.nodes.size() >= nodes().size() if auto else Hero.tree_done()


## Where the next point comes from.
func next_point() -> String:
	if not auto:
		return "The next point comes at level %d." % (Hero.level + 1)
	return "More points: Brass Cogs, in the skill tree and the Bazaar."


func points_words() -> String:
	var many := points()
	if many > 0:
		return "%d point%s to spend" % [many, "" if many == 1 else "s"]
	return "All of it is his" if auto and done() else "No points left" if auto \
		else "Next point at level %d" % (Hero.level + 1)
