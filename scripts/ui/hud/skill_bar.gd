class_name SkillBar
extends Control
## The nine skills in a row, and what they are paid with. Upright, energy and
## mana are two bars over the row; wide, they are two balls of glass at the
## ends of it.

## A locked one was pressed.
signal want_tree

const ENERGY_LIGHT := Color("#ffb937")
const ENERGY_DEEP := Color("#c2500c")
const MANA_LIGHT := Color("#5cc0ff")
const MANA_DEEP := Color("#2348c4")
const ORB := 132.0

var battle: Battle
var wide: bool = false

var _slots: Array[SkillSlot] = []
var _energy_bar: HudMeter
var _mana_bar: HudMeter
var _energy_orb: HudOrb
var _mana_orb: HudOrb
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
	_over = Control.new()
	_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_over.draw.connect(_draw_spent)
	add_child(_over)
	EventBus.skill_used.connect(_on_used)
	EventBus.skill_refused.connect(_on_refused)
	EventBus.skill_ready.connect(_on_ready_again)
	EventBus.stats_changed.connect(relearn)
	Settings.bindings_changed.connect(_name_keys)
	_name_keys()
	relearn()


func _exit_tree() -> void:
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
	var many := _slots.size()
	if wide:
		var room := size.x - ORB * 2.0 - 40.0
		var cell := clampf(room / many, 50.0, 80.0)
		var side := cell - 8.0
		var from := (size.x - cell * many) * 0.5
		for k in many:
			_slots[k].side = side
			_slots[k].position = Vector2(from + cell * k, size.y - side - 24.0)
			_slots[k].size = Vector2(cell, side + 24.0)
		var foot := size.y - ORB + 6.0
		_energy_orb.position = Vector2(from - ORB - 8.0, foot)
		_mana_orb.position = Vector2(from + cell * many + 8.0, foot)
		_energy_orb.size = Vector2(ORB, ORB)
		_mana_orb.size = Vector2(ORB, ORB)
	else:
		var cell := minf((size.x - 6.0) / many, 68.0)
		var side := minf(cell - 3.0, size.y - 25.0)
		var from := (size.x - cell * many) * 0.5
		for k in many:
			_slots[k].side = side
			_slots[k].position = Vector2(from + cell * k, size.y - side - 5.0)
			_slots[k].size = Vector2(cell, side + 2.0)
		var half := cell * many * 0.5 - 14.0
		_energy_bar.position = Vector2(from + 8.0, 0.0)
		_energy_bar.size = Vector2(half, 15.0)
		_mana_bar.position = Vector2(from + half + 22.0, 0.0)
		_mana_bar.size = Vector2(half, 15.0)
	for slot: SkillSlot in _slots:
		slot.queue_redraw()
	_first = true


func _name_keys() -> void:
	for k in _slots.size():
		_slots[k].key = "" if Platform.is_handheld() else \
			Settings.binding_text("skill_%d" % (k + 1)).left(3)
		_slots[k].queue_redraw()


## Which are his, and which is the next to be had.
func relearn() -> void:
	var hinted := false
	for slot: SkillSlot in _slots:
		var known := Hero.knows(slot.id)
		slot.learn(known, not known and not hinted)
		hinted = hinted or not known


func slot_of(id: String) -> SkillSlot:
	for slot: SkillSlot in _slots:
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


func use(id: String) -> void:
	if Hero.ui_blocking:
		return
	battle.use_skill(id)


## The skill on this number key.
func press(index: int) -> void:
	if index >= 0 and index < _slots.size() and _slots[index].known:
		use(_slots[index].id)


# ---------------------------------------------------------------- what it cost

func _on_used(id: String) -> void:
	var slot := slot_of(id)
	if slot != null:
		slot.used()
	for one: Array in [["energy", _energy_orb, _energy_bar, ENERGY_LIGHT],
			["mana", _mana_orb, _mana_bar, MANA_LIGHT]]:
		var cost := Hero.skill_number(id, String(one[0]))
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
	if _spent.is_empty():
		return
	for k in range(_spent.size() - 1, -1, -1):
		_spent[k][3] = float(_spent[k][3]) + delta
		if float(_spent[k][3]) > 0.9:
			_spent.remove_at(k)
	_over.queue_redraw()


func _draw_spent() -> void:
	for one: Array in _spent:
		var gone := float(one[3]) / 0.9
		var at: Vector2 = one[2]
		at.y -= 8.0 + 34.0 * (1.0 - pow(1.0 - gone, 3.0))
		var fade := clampf((1.0 - gone) * 2.5, 0.0, 1.0)
		HudDraw.words(_over, String(one[0]), Rect2(at - Vector2(40.0, 14.0), Vector2(80.0, 28.0)),
			22, Color(one[1] as Color, fade), HudDraw.CENTRE, 7, Color(0.07, 0.04, 0.16, fade))
