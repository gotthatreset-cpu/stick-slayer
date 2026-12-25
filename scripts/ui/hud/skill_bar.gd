class_name SkillBar
extends Control
## The skills he knows in a row, and what they are paid with. Upright, energy and
## mana are two bars over the row; wide, they are two balls of glass at the
## ends of it.

## One was held down, or pressed with the other button.
signal want_automator

const ENERGY_LIGHT := Color("#ffb937")
const ENERGY_DEEP := Color("#c2500c")
const MANA_LIGHT := Color("#5cc0ff")
const MANA_DEEP := Color("#2348c4")
const ORB := 132.0
## The balls of glass leave room for this many, however few he knows.
const LEAST := 5

var battle: Battle
var wide: bool = false

var _slots: Array[SkillSlot] = []
## The four of his path. They change with it.
var _arts: Array[SkillSlot] = []
## What his path has gathered: rage, the dead who follow him, swings to the slam.
var gauge: PathGauge
var _energy_bar: HudMeter
var _mana_bar: HudMeter
var _energy_orb: HudOrb
var _mana_orb: HudOrb
## The skill somebody is asking about, and how far its card is there, 0 to 1.
var _asked: String = ""
var _card: float = 0.0
## "-15", on its way up. [text, colour, where, how far gone]
var _spent: Array[Array] = []
var _over: Control
var _first: bool = true


func _init(new_battle: Battle) -> void:
	battle = new_battle
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	add_to_group("skill_bar")
	_energy_bar = HudMeter.make(ENERGY_LIGHT, "energy", 14)
	_mana_bar = HudMeter.make(MANA_LIGHT, "mana", 14)
	_energy_orb = HudOrb.make(ENERGY_LIGHT, ENERGY_DEEP)
	_mana_orb = HudOrb.make(MANA_LIGHT, MANA_DEEP)
	for one: Control in [_energy_bar, _mana_bar, _energy_orb, _mana_orb]:
		add_child(one)
	for skill: Dictionary in Content.skills:
		if String(skill["kind"]) == "passive":
			continue
		var slot := SkillSlot.new()
		slot.setup(String(skill["id"]), self)
		_slots.append(slot)
		add_child(slot)
	for _k in 4:
		var slot := SkillSlot.new()
		slot.setup("", self)
		slot.visible = false
		_arts.append(slot)
		add_child(slot)
	gauge = PathGauge.new()
	gauge.battle = battle
	add_child(gauge)
	_over = Control.new()
	_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_over.draw.connect(_draw_spent)
	add_child(_over)
	EventBus.path_chosen.connect(_on_path)
	EventBus.skill_used.connect(_on_used)
	EventBus.skill_refused.connect(_on_refused)
	EventBus.skill_ready.connect(_on_ready_again)
	EventBus.stats_changed.connect(relearn)
	Settings.bindings_changed.connect(_name_keys)
	_name_keys()
	relearn()


func _exit_tree() -> void:
	EventBus.path_chosen.disconnect(_on_path)
	EventBus.skill_used.disconnect(_on_used)
	EventBus.skill_refused.disconnect(_on_refused)
	EventBus.skill_ready.disconnect(_on_ready_again)
	EventBus.stats_changed.disconnect(relearn)
	Settings.bindings_changed.disconnect(_name_keys)


## `box` is Layout.skills(): this control is put exactly there, and when wide
## it stands a little out of the top of it.
func arrange(box: Rect2, is_wide: bool) -> void:
	wide = is_wide
	position = box.position
	size = box.size
	_over.size = size
	_energy_bar.visible = not wide
	_mana_bar.visible = not wide
	_energy_orb.visible = wide
	_mana_orb.visible = wide
	var shown: Array[SkillSlot] = []
	for slot: SkillSlot in _slots:
		slot.visible = slot.known
		if slot.known:
			shown.append(slot)
	var many := shown.size()
	var mine: Array[SkillSlot] = []
	for slot: SkillSlot in _arts:
		slot.visible = slot.known
		if slot.known:
			mine.append(slot)
	var has_mana := Unlocks.has("mana")
	_mana_orb.visible = wide and has_mana
	_mana_bar.visible = not wide and has_mana
	if wide:
		var room := size.x - ORB * 2.0 - 40.0
		var cell := clampf((room - 14.0) / (_slots.size() + (_arts.size() if not mine.is_empty() else 0)), 44.0, 80.0)
		shown.append_array(mine)
		many = shown.size()
		var side := cell - 8.0
		var gap := 14.0 if not mine.is_empty() else 0.0
		var from := (size.x - cell * many - gap) * 0.5
		for k in many:
			shown[k].side = side
			shown[k].position = Vector2(from + cell * k + (gap if mine.has(shown[k]) else 0.0), size.y - side - 24.0)
			shown[k].size = Vector2(cell, side + 24.0)
		var foot := size.y - ORB + 6.0
		var half := (cell * maxi(many, LEAST) + gap) * 0.5
		_energy_orb.position = Vector2(size.x * 0.5 - half - ORB - 8.0, foot)
		_mana_orb.position = Vector2(size.x * 0.5 + half + 8.0, foot)
		_energy_orb.size = Vector2(ORB, ORB)
		_mana_orb.size = Vector2(ORB, ORB)
	else:
		var cell := minf((size.x - 6.0) / _slots.size(), 68.0)
		var side := minf(cell - 3.0, Layout.SKILLS_TALL - 25.0)
		var from := (size.x - cell * many) * 0.5
		for k in many:
			shown[k].side = side
			shown[k].position = Vector2(from + cell * k, size.y - side - 5.0)
			shown[k].size = Vector2(cell, side + 2.0)
		# The row of his path: over the bars, and larger, as there are only four.
		var up := minf(Layout.SECOND_ROW - 5.0, 56.0)
		for k in mine.size():
			mine[k].side = up
			mine[k].size = Vector2(up + 10.0, up + 2.0)
			mine[k].position = Vector2(size.x * 0.5 + (k - mine.size() * 0.5) * (up + 10.0), 0.0)
		var top := size.y - Layout.SKILLS_TALL
		var half := cell * _slots.size() * 0.5 - 14.0
		var edge := (size.x - cell * _slots.size()) * 0.5
		_energy_bar.position = Vector2(edge + 8.0 if has_mana else (size.x - half) * 0.5, top)
		_energy_bar.size = Vector2(half, 15.0)
		_mana_bar.position = Vector2(edge + half + 22.0, top)
		_mana_bar.size = Vector2(half, 15.0)
	gauge.visible = PathGauge.wanted()
	if gauge.visible:
		# At the left end of the skills of his path.
		var by := (mine[0].position if not mine.is_empty() else Vector2(size.x * 0.5 + 24.0, 0.0)) if not wide \
			else _energy_orb.position + Vector2(ORB * 0.5 + 24.0, -56.0)
		gauge.position = by + Vector2(-56.0, 2.0)
	for slot: SkillSlot in _all():
		slot.queue_redraw()
	_first = true


func _all() -> Array[SkillSlot]:
	return _slots + _arts


func _name_keys() -> void:
	var all := _all()
	for k in all.size():
		all[k].key = "" if Platform.is_handheld() else \
			Settings.binding_text("skill_%d" % (k + 1)).left(3)
		all[k].queue_redraw()


func _on_path(_id: String) -> void:
	relearn()


## Which are his. The others are not shown: he does not know there are any.
func relearn() -> void:
	var fresh := false
	var skills: Array = Content.path(Hero.path).get("skills", [])
	for k in _arts.size():
		var id := String(skills[k]["id"]) if k < skills.size() else ""
		if _arts[k].id != id:
			_arts[k].known = false
			_arts[k].setup(id, self)
			fresh = true
	for slot: SkillSlot in _all():
		var known := Hero.knows(slot.id)
		fresh = fresh or known != slot.known
		slot.learn(known)
	Layout.second_row = _arts.any(func(slot: SkillSlot) -> bool: return slot.known) or PathGauge.wanted()
	fresh = fresh or gauge.visible != PathGauge.wanted()
	if fresh and size.x > 0.0:
		arrange(Rect2(position, size), wide)


func slot_of(id: String) -> SkillSlot:
	for slot: SkillSlot in _all():
		if slot.id == id:
			return slot
	return null


## The frame of one skill, on the screen.
func spot_of(id: String) -> Rect2:
	var slot := slot_of(id)
	if slot == null:
		return Rect2()
	var spot := Rect2(
		position + slot.position + slot.square().position, Vector2.ONE * slot.side)
	return spot.grow_side(SIDE_TOP, 26.0) if wide else spot  # With its key.


## Where the energy is, on the screen.
func energy_spot() -> Rect2:
	var from: Control = _energy_orb if wide else _energy_bar
	return Rect2(position + from.position, from.size)


func is_asked() -> bool:
	return _card > 0.5


func use(id: String) -> void:
	if Hero.ui_blocking:
		return
	battle.use_skill(id)


## The skill on this number key.
func press(index: int) -> void:
	var all := _all()
	if index >= 0 and index < all.size() and all[index].known:
		use(all[index].id)


# ---------------------------------------------------------------- what it cost

func _on_used(id: String) -> void:
	var slot := slot_of(id)
	if slot != null:
		slot.used()
	for one: Array in [["energy", _energy_orb, _energy_bar, ENERGY_LIGHT],
			["mana", _mana_orb, _mana_bar, MANA_LIGHT]]:
		var cost := Hero.skill_cost(id, String(one[0]))
		if cost <= 0.0:
			continue
		var from: Control = one[1] if wide else one[2]
		_spent.append(["-%d" % roundi(cost), one[3],
			from.position + Vector2(from.size.x * 0.5, 8.0 if wide else 0.0), 0.0])
	if _spent.size() > 6:
		_spent.pop_front()


func _on_refused(id: String, why: String) -> void:
	var slot := slot_of(id)
	if slot != null:
		slot.refuse()
	if why == "energy":
		_energy_orb.refuse()
		_energy_bar.flash()
	elif why == "mana":
		_mana_orb.refuse()
		_mana_bar.flash()


func _on_ready_again(id: String) -> void:
	var slot := slot_of(id)
	if slot != null:
		slot.is_back()


func _process(delta: float) -> void:
	var most := Hero.stat("energy_max")
	var full := Hero.stat("mana_max")
	var energy := "%d / %d" % [Hero.energy, most]
	var mana := "%d / %d" % [Hero.mana, full]
	if wide:
		_energy_orb.tell(Hero.energy / maxf(most, 1.0), energy, _first)
		_mana_orb.tell(Hero.mana / maxf(full, 1.0), mana, _first)
	else:
		_energy_bar.tell(Hero.energy / maxf(most, 1.0), energy, "", _first)
		_mana_bar.tell(Hero.mana / maxf(full, 1.0), mana, "", _first)
	_first = false
	_ask(delta)
	if _spent.is_empty():
		return
	for k in range(_spent.size() - 1, -1, -1):
		_spent[k][3] = float(_spent[k][3]) + delta
		if float(_spent[k][3]) > 0.9:
			_spent.remove_at(k)
	_over.queue_redraw()


## Under a mouse, or a finger that has not let go yet: what would be gone from
## the bars, and a card that says what it does.
func _ask(delta: float) -> void:
	var now := ""
	for slot: SkillSlot in _all():
		if slot.asking():
			now = slot.id
	var energy := Hero.skill_cost(now, "energy") / maxf(Hero.stat("energy_max"), 1.0) if now else 0.0
	var mana := Hero.skill_cost(now, "mana") / maxf(Hero.stat("mana_max"), 1.0) if now else 0.0
	_energy_bar.ask(energy)
	_mana_bar.ask(mana)
	_energy_orb.ask(energy)
	_mana_orb.ask(mana)
	if not now.is_empty():
		_asked = now
	elif _card <= 0.0:
		return
	_card = move_toward(_card, 0.0 if now.is_empty() else 1.0, delta * 9.0)
	_over.queue_redraw()


func _draw_card() -> void:
	var slot := slot_of(_asked)
	if slot == null or _card <= 0.0:
		return
	var skill := Content.skill(_asked)
	var colour := Color(String(skill["colour"]))
	var across := minf(size.x - 12.0, 340.0)
	var words := StatWords.skill(_asked)
	var last := ""
	var why := battle.why_not(_asked)
	if why == "energy" or why == "mana":
		last = "Not enough %s" % why
	elif Hero.has_autopilot():
		last = ("Hold on" if Platform.is_handheld() else "Right-click") + (
			": the Automator, who has it in hand" if Automator.minds(_asked)
			else ": the Automator")
	var lines := PageArt.tall(words, across - 28.0, 15)
	var tall := 46.0 + lines + (24.0 if not last.is_empty() else 8.0)
	var middle := slot.position.x + slot.size.x * 0.5
	var foot := slot.position.y - (2.0 if wide else 26.0)
	var box := Rect2(clampf(middle - across * 0.5, 6.0, size.x - across - 6.0),
		foot - tall - 6.0 + 8.0 * (1.0 - _card), across, tall)
	_over.draw_set_transform(Vector2.ZERO)
	_over.modulate.a = 1.0
	var fade := Color(1.0, 1.0, 1.0, _card)
	_over.draw_style_box(PageArt.flat(Color("#171112", _card), 16.0), box.grow(3.0))
	_over.draw_style_box(PageArt.flat(Color(UiTheme.PANEL_RAISED, _card), 14.0,
		Color(colour, _card), 2), box)
	var x := box.position.x + 14.0
	x += PageArt.line(_over, String(skill["name"]), Rect2(x, box.position.y + 7.0, across * 0.46, 26.0),
		19, UiTheme.TEXT * fade) + 12.0
	for fuel: String in ["energy", "mana"]:
		var cost := Hero.skill_cost(_asked, fuel)
		if cost <= 0.0:
			continue
		UiIcons.paint(_over, fuel, Rect2(x, box.position.y + 9.0, 21.0, 21.0), fade)
		x += 23.0
		x += PageArt.line(_over, "%d %s" % [cost, fuel], Rect2(x, box.position.y + 8.0, 100.0, 24.0), 16,
			(ENERGY_LIGHT if fuel == "energy" else MANA_LIGHT) * fade) + 10.0
	var wait := "%s s" % StatWords.number(Battle.cooldown_of(_asked))
	var broad := PageArt.width(wait, 15)
	if box.end.x - 14.0 - broad - 22.0 > x:
		TreeIcons.paint(_over, "cool", Rect2(box.end.x - 36.0 - broad, box.position.y + 10.0, 20.0, 20.0), fade)
		PageArt.line(_over, wait, Rect2(box.end.x - 14.0 - broad, box.position.y + 8.0, broad + 2.0, 24.0), 15,
			UiTheme.TEXT * fade)
	PageArt.lines(_over, words, Rect2(box.position.x + 14.0, box.position.y + 37.0, across - 28.0, lines + 2.0),
		15, UiTheme.TEXT_DIM * fade)
	if not last.is_empty():
		var at := Rect2(box.position.x + 14.0, box.end.y - 25.0, across - 28.0, 18.0)
		PageArt.line(_over, last, at, 14, (UiTheme.BAD if why in ["energy", "mana"] else UiTheme.ACCENT_GLOW) * fade,
			HORIZONTAL_ALIGNMENT_LEFT, false)
		if slot.ordering() > 0.0:
			_over.draw_rect(Rect2(at.position.x, at.end.y + 1.0, at.size.x * slot.ordering(), 3.0), UiTheme.ACCENT)


func _draw_spent() -> void:
	_draw_card()
	for one: Array in _spent:
		var gone := float(one[3]) / 0.9
		var at: Vector2 = one[2]
		at.y -= 8.0 + 34.0 * (1.0 - pow(1.0 - gone, 3.0))
		var fade := clampf((1.0 - gone) * 2.5, 0.0, 1.0)
		HudDraw.words(_over, String(one[0]), Rect2(at - Vector2(40.0, 14.0), Vector2(80.0, 28.0)),
			22, Color(one[1] as Color, fade), HudDraw.CENTRE, 7, Color(0.08, 0.06, 0.06, fade))
