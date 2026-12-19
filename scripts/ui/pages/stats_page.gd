class_name StatsPage
extends DockPage
## Everything about him in plain words, and where each number comes from.

var _blocks: Array[Block] = []


func build() -> void:
	var column := list(0.0, 10)
	for one: Array in [
		["His blows", "dmg2", Color("#ff8a3c"), _blows],
		["Staying power", "en", Color("#8fe05a"), _power],
		["Luck and riches", "gold2", Color("#ffc23d"), _riches],
		["On the road", "run", Color("#35cdbf"), _road],
		["So far", "tab_deeds", Color("#cdabff"), _totals],
	]:
		var block := Block.new()
		block.title = one[0]
		block.icon = one[1]
		block.colour = one[2]
		block.rows_of = one[3]
		column.add_child(block)
		_blocks.append(block)
	foot(column)


func refresh() -> void:
	for block: Block in _blocks:
		block.refresh()


## One row: what it is, how much, and where it comes from (or "").
static func _row(called: String, much: String, from: String = "") -> Array:
	return [called, much, from]


static func _stat(called: String, key: String, much: String = "") -> Array:
	return [called, StatWords.value(key) if much.is_empty() else much, StatWords.sources(key)]


func _blows() -> Array:
	return [
		_row("Damage a second", Num.format(Hero.damage_per_second()), "by himself, luck counted in"),
		_row("One swing", Num.format(Hero.attack_damage()),
			"gear %s, times everything below" % Num.format(Hero.gear_damage())),
		_stat("Stronger by", "damage"),
		_row("One tap", Num.format(Hero.click_damage()), _join(
			"%s of a swing" % StatWords.percent(Hero.stat("click")), StatWords.sources("click"))),
		_stat("Swings a second", "haste", "%.2f" % (1.0 / Hero.attack_seconds())),
		_stat("Critical chance", "crit_chance"),
		_stat("Critical damage", "crit_damage"),
		_stat("Against bosses", "boss_damage"),
		_stat("First blow on a monster", "first_blow"),
		_stat("Chance of a double blow", "double_hit"),
	]


func _power() -> Array:
	return [
		_stat("Energy", "energy_max"),
		_stat("Energy a second", "energy_regen"),
		_stat("Energy from a swing", "energy_hit"),
		_stat("Energy from a monster", "kill_energy"),
		_stat("Energy for a tap", "tap_cost"),
		_stat("Mana", "mana_max"),
		_stat("Mana a second", "mana_regen"),
		_stat("Mana from a monster", "kill_mana"),
		_stat("Mana from a critical hit", "crit_mana"),
		_stat("Price of skills", "skill_cost"),
		_stat("Skills ready sooner by", "cooldown", StatWords.percent(1.0 - Hero.stat("cooldown"))),
		_stat("Time for a boss", "boss_time",
			"%s s" % StatWords.number(Content.number("boss_seconds", 30.0) + Hero.stat("boss_time"))),
	]


func _riches() -> Array:
	return [
		_stat("Gold", "gold", StatWords.times(Hero.gold_mult())),
		_stat("Experience", "xp", StatWords.times(Hero.xp_mult())),
		_stat("Chance of a chest", "treasure_chance"),
		_stat("Gold in a chest", "treasure_gold"),
		_stat("Gold from dread monsters", "elite_gold"),
		_stat("Gear costs", "gear_cost"),
		_stat("Gold from bosses", "boss_gold"),
	]


func _road() -> Array:
	var made := Hero.income() * 60.0
	return [
		_row("World and stage", "%d - %d" % [Hero.world, Hero.stage],
			"furthest in this world: %d" % Hero.best_stage),
		_row("Level", str(Hero.level), "next in %s experience" % Num.format(Hero.xp_needed() - Hero.xp)),
		_row("Crowns", str(Hero.crowns), "%s damage" % StatWords.times(StatWords.from_crowns())),
		_row("Embers", Num.format(Hero.embers), "ascended %s times" % Num.format(Hero.counter_of("ascensions"))),
		_row("Suns", str(Hero.suns), "transcended %s times" % Num.format(Hero.counter_of("transcensions"))),
		_stat("Running speed", "run_speed"),
		_stat("Top speed of a rush", "rush_speed", StatWords.times(2.7 + Hero.stat("rush_speed"))),
		_row("Gold a minute", Num.format(made.x), "over the last two minutes"),
		_row("Experience a minute", Num.format(made.y), "he earns half of both while you are away"),
	]


func _totals() -> Array:
	var rows := [_row("Time played", Num.format_duration(Hero.play_time))]
	for one: Array in [
		["Monsters killed", "kills"], ["Bosses killed", "bosses"], ["Bosses that got away", "bosses_escaped"],
		["Dread monsters", "elites"], ["Cursed chests", "treasures"], ["Taps", "clicks"],
		["Critical hits", "crits"], ["Skills used", "skills"], ["Gold found", "gold"],
		["Stardust found", "stardust"], ["Pieces of gear bought", "gear_bought"],
		["Levels put into gear", "gear_levels"],
	]:
		rows.append(_row(one[0], Num.format(Hero.counter_of(one[1]))))
	rows.append(_row("Kinds of monster met", "%d of %d" % [
		Achievements.read_stat("kinds_met"), Content.monsters.size()]))
	return rows


static func _join(a: String, b: String) -> String:
	return a if b.is_empty() else a + ", " + b


class Block:
	extends Control

	const HEAD := 44.0

	var title: String = ""
	var icon: String = ""
	var colour := Color.WHITE
	var rows_of := Callable()
	var _rows: Array = []

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_PASS
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	func refresh() -> void:
		var now: Array = rows_of.call()
		if now == _rows:
			return
		_rows = now
		var tall := HEAD + 12.0
		for row: Array in _rows:
			tall += _tall(row)
		custom_minimum_size = Vector2(0.0, tall)
		queue_redraw()

	func _tall(row: Array) -> float:
		return 28.0 if String(row[2]).is_empty() else 43.0

	func _draw() -> void:
		draw_style_box(PageArt.block(UiTheme.PANEL_RAISED, UiTheme.PANEL_RAISED.lerp(colour, 0.8), Color("#201819")),
			Rect2(Vector2.ZERO, size))
		TreeIcons.paint(self, icon, Rect2(10.0, 7.0, 32.0, 32.0))
		PageArt.line(self, title, Rect2(50.0, 8.0, size.x - 60.0, 30.0), 19, colour.lightened(0.2))
		var y := HEAD
		for i in _rows.size():
			var row: Array = _rows[i]
			var tall := _tall(row)
			if i % 2 == 0:
				draw_rect(Rect2(6.0, y, size.x - 12.0, tall), Color(UiTheme.BACKDROP, 0.28))
			var wide := PageArt.width(String(row[1]), 16)
			PageArt.line(self, String(row[0]), Rect2(14.0, y + 3.0, size.x - wide - 40.0, 22.0), 16, UiTheme.TEXT,
				HORIZONTAL_ALIGNMENT_LEFT, false)
			PageArt.line(self, String(row[1]), Rect2(size.x - wide - 16.0, y + 3.0, wide + 2.0, 22.0), 16, UiTheme.TEXT)
			PageArt.line(self, String(row[2]), Rect2(14.0, y + 22.0, size.x - 28.0, 17.0), 13, UiTheme.TEXT_FAINT.lightened(0.12),
				HORIZONTAL_ALIGNMENT_LEFT, false, 10)
			y += tall
