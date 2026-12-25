class_name MonsterView
extends Node3D
## Draws the monsters, and what happens to them. It decides nothing: it looks at
## battle.monsters and listens to what becomes of them.
##
## MonsterModels has the shapes, a MonsterBody is one that stands, a MonsterCorpse one
## that has fallen. Nobody is thrown away: bodies and corpses are used again.
## How to add a monster: docs/ASSETS.md.

const PORTRAITS := "res://assets/models/monsters/portraits.png"
const PORTRAIT := 192
const PORTRAIT_COLUMNS := 7
const CROWN := "res://assets/models/monsters/elite_crown.glb"
const MOST_CORPSES := 9
const DUST := Color("#d9c7a8")

var world: GameWorld
var models := MonsterModels.new()
## Those who follow the gravecaller.
var crew := PathCrew.new()

var _standing: Dictionary[int, MonsterBody] = {}
var _spare: Dictionary[String, Array] = {}
var _corpses: Array[MonsterCorpse] = []
var _chips := MonsterChips.new()
var _crown: Mesh
var _land: int = -1


func setup(new_world: GameWorld) -> void:
	world = new_world
	EventBus.monster_died.connect(_on_died)
	EventBus.monster_hit.connect(_on_hit)
	EventBus.stage_changed.connect(_on_stage_changed)
	EventBus.world_entered.connect(_on_stage_changed)


func _ready() -> void:
	if ResourceLoader.exists(CROWN):
		var thing := (load(CROWN) as PackedScene).instantiate()
		_crown = (thing.find_child("body") as MeshInstance3D).mesh
		thing.free()
	for _i in MOST_CORPSES + 2:
		var corpse := MonsterCorpse.new()
		_corpses.append(corpse)
		add_child(corpse)
	add_child(_chips)
	crew.setup(world, models)
	add_child(crew)
	_early = 6
	var layer := CanvasLayer.new()
	layer.layer = 0
	add_child(layer)
	var bars := MonsterBars.new()
	bars.view = self
	layer.add_child(bars)
	_on_stage_changed(0)


func _exit_tree() -> void:
	for one: Array in [
		[EventBus.monster_died, _on_died],
		[EventBus.monster_hit, _on_hit],
		[EventBus.stage_changed, _on_stage_changed],
		[EventBus.world_entered, _on_stage_changed],
	]:
		if (one[0] as Signal).is_connected(one[1]):
			(one[0] as Signal).disconnect(one[1])


## Those at rest are not in the tree, so it does not free them.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for kind: String in _spare:
			for body: MonsterBody in _spare[kind]:
				body.free()


## The calm picture of a kind, for a boss bar or a list. Null if there is none.
static func portrait(kind: String) -> Texture2D:
	var which := int(MonsterModels.rigs().get(kind, {}).get("portrait", -1))
	if which < 0 or not ResourceLoader.exists(PORTRAITS):
		return null
	var picture := AtlasTexture.new()
	picture.atlas = load(PORTRAITS) as Texture2D
	@warning_ignore("integer_division")
	picture.region = Rect2(which % PORTRAIT_COLUMNS * PORTRAIT,
		which / PORTRAIT_COLUMNS * PORTRAIT, PORTRAIT, PORTRAIT)
	return picture


## Everyone on their feet, for the bars.
func standing() -> Array[MonsterBody]:
	return _standing.values()


# -------------------------------------------------------------- having them

## The kinds of the land he is in and of the one after it, and nobody else's.
func _on_stage_changed(_stage: int) -> void:
	var land := Hero.land_of()
	if land == _land:
		return
	_land = land
	var ahead := land
	for s in range(Hero.stage, Hero.STAGES + 1):
		ahead = Hero.land_of(s)
		if ahead != land:
			break
	var kinds: Array[String] = ["chest"]
	for which: int in [land, ahead]:
		var here: Dictionary = Content.lands.get(
			String(ZoneManager.zone(which).get("id", "")), {})
		for rank: String in ["monsters", "bosses"]:
			for kind: String in here.get(rank, []):
				if not kinds.has(kind):
					kinds.append(kind)
	models.want(kinds)
	for kind: String in _spare.keys():
		if not kinds.has(kind):
			for body: MonsterBody in _spare[kind]:
				body.free()
			_spare.erase(kind)


func _stand_up(one: Monster) -> void:
	var rest: Array = _spare.get(one.kind, [])
	var body: MonsterBody
	if rest.is_empty():
		body = MonsterBody.new()
		body.build(models.model(one.kind))
	else:
		body = rest.pop_back()
	add_child(body)
	body.wear(one, _crown)
	_standing[one.id] = body


func _put_away(id: int) -> void:
	var body := _standing[id]
	_standing.erase(id)
	remove_child(body)
	if not _spare.has(body.model.kind):
		_spare[body.model.kind] = []
	_spare[body.model.kind].append(body)


# -------------------------------------------------------------------- moving

## Frames left in which a corpse too small to see lies at his feet: the first one
## to be drawn takes an eighth of a second, and that is to be now, before
## anybody plays, and not at the first blow.
var _early: int = 0


func _process(delta: float) -> void:
	var battle := world.battle
	if _early > 0:
		_early -= 1
		var speck := _corpses[0]
		if not speck.busy:
			speck.mesh = models.model("chest").dead
			speck.transform = Transform3D(Basis.from_scale(Vector3.ONE * 0.002), world.spot(battle.at, 0.0, 0.3))
			speck.visible = _early > 0
	for one: Monster in battle.monsters:
		if not _standing.has(one.id):
			_stand_up(one)
	var forward := -world.camera.global_basis.z
	# They face him, and us enough that both eyes show.
	var turn := clampf(
		atan2(-forward.z, forward.x) - deg_to_rad(18.0), 0.0, deg_to_rad(26.0))
	var foe := battle.in_reach()
	for id: int in _standing.keys():
		var body := _standing[id]
		if body.leaving < 0.0 and not battle.monsters.has(body.one):
			body.leaving = 0.0
		if body.leaving > MonsterBody.LEAVE_TIME:
			_put_away(id)
			continue
		var share := body.one.share()
		body.ghost = maxf(share, move_toward(body.ghost, share, delta * 0.9))
		body.step(delta, turn, body.one.at - battle.at, body.one == foe)
		if body.landed_now:
			EventBus.camera_shake_requested.emit(0.5)
			_chips.burst(body.position, 18, DUST, 4.2, 0.9)
	for corpse: MonsterCorpse in _corpses:
		if corpse.busy:
			corpse.step(delta, battle.at)
			if corpse.boss and corpse.thud > 0.0:
				_chips.burst(corpse.position, 12, DUST, 3.4, 0.7)


func _on_hit(one: Monster, _amount: float, _kind: String, crit: bool) -> void:
	var body: MonsterBody = _standing.get(one.id)
	if body == null:
		return
	body.hit(crit)
	if crit:
		_chips.burst(Road.spot(one.at, 0.0, body.top() * 0.5), 4, _colour_of(one), 3.0, 0.5)


func _on_died(one: Monster, _gold: float, _xp: float) -> void:
	var body: MonsterBody = _standing.get(one.id)
	if body == null:
		return
	_free_corpse().start(body, randf())
	_put_away(one.id)
	var rich := one.boss or one.treasure
	_chips.burst(Road.spot(one.at, 0.0, body.top() * 0.45), 26 if rich else 9,
		_colour_of(one), 6.0 if rich else 3.8, 1.3 if one.boss else 0.75)


func _colour_of(one: Monster) -> Color:
	return Color(String(Content.monster(one.kind).get("colour", "#ffffff")))


## One that is not in use; and if that leaves too many lying about, the oldest goes.
func _free_corpse() -> MonsterCorpse:
	var oldest: MonsterCorpse = null
	var spare: MonsterCorpse = null
	var lying := 0
	for corpse: MonsterCorpse in _corpses:
		if not corpse.busy:
			spare = corpse
		elif not corpse.leaving():
			lying += 1
			if oldest == null or corpse.at < oldest.at:
				oldest = corpse
	if oldest != null and lying >= MOST_CORPSES:
		oldest.hurry()
	return spare if spare != null else oldest if oldest != null else _corpses[0]

## The world's middle moved `by` metres on (GameWorld.rebased): so does all
## that is remembered as a place rather than worked out each frame.
func shift(by: float) -> void:
	var back := Vector3(-by, 0.0, 0.0)
	for corpse: MonsterCorpse in _corpses:
		corpse.shift(by)
	_chips.shift(by)
	crew.shift(by)
	for body: MonsterBody in _standing.values():
		body.position += back
