class_name MenuBackdrop
extends Control
## Behind the title: the game itself, in a window of its own. He runs along
## the road of the land he is in, through the kind of world he is in, and
## deals with whatever stands in his way. Nothing here touches Hero: there is
## no real Battle, only one to read from, moved along by Title.
##
## The logo and the buttons go on top (MainMenu): upright over the top third
## and the bottom half, wide down the left. He is kept to what is left.

var _view: SubViewport
var _title: Title


## The world as GameWorld knows it, with a pretend fight in it.
class Title:
	extends GameWorld

	const SPEED := 4.6
	const FIGHT := 1.5
	## Which land, or -1 for the one he is in; and whether anybody is in it.
	var land_index: int = -1
	var empty: bool = false
	var _fighting: float = 0.0
	var _rng := RandomNumberGenerator.new()
	var _next_id: int = 100000

	func _ready() -> void:
		_rng.randomize()
		battle = Battle.new()
		battle.at = 0.0
		battle.running = true
		road.restart(_land())
		land = LandView.new()
		land.name = "Land"
		land.setup(self)
		add_child(land)
		if not empty:
			monsters = MonsterView.new()
			monsters.name = "Monsters"
			monsters.setup(self)
			add_child(monsters)
		if not empty:
			hero = HeroView.new()
			hero.name = "Hero"
			hero.setup(self)
			add_child(hero)
			if not Hero.gear.has("weapon"):
				# He has nothing yet, but this is the title: lend him a sword.
				hero.body.pretend = {"weapon": 2}
				hero.body.dress()
		camera = Camera3D.new()
		camera.fov = FOV
		camera.near = 2.0
		camera.far = 160.0
		add_child(camera)
		camera.make_current()
		land.start_over()

	func _land() -> int:
		return Hero.land_of() if land_index < 0 else land_index

	func _exit_tree() -> void:
		battle.free()

	func _unhandled_input(_event: InputEvent) -> void:
		pass

	func _process(delta: float) -> void:
		_fill()
		var foe := battle.target()
		if _fighting > 0.0:
			_fighting -= delta
			if _fighting <= 0.0 and foe != null:
				foe.hp = 0.0
				battle.monsters.erase(foe)
				battle.running = true
		elif foe != null and foe.at - battle.at <= Battle.REACH * lerpf(1.0, foe.size, 0.5):
			battle.running = false
			_fighting = FIGHT * foe.size
		else:
			battle.at += SPEED * delta
		_move_camera(delta)

	## Two always waiting ahead, of the sorts that live here.
	func _fill() -> void:
		while battle.monsters.size() < 2:
			var here: Dictionary = Content.lands.get(String(ZoneManager.zone(_land())["id"]), {})
			var kinds: Array = here.get("monsters", ["slime"])
			var one := Monster.new()
			one.id = _next_id
			_next_id += 1
			one.kind = String(kinds[_rng.randi() % kinds.size()])
			one.at = (battle.monsters.back().at if not battle.monsters.is_empty() else battle.at + 4.0) \
				+ _rng.randf_range(7.0, 10.0)
			one.max_hp = 1.0
			one.hp = 1.0
			one.dice = _rng.randf()
			battle.monsters.append(one)


## Which land to show, empty, for a picture of it; or -1 for the one he is in,
## with him in it. Before it is added.
var land_index: int = -1


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var holder := SubViewportContainer.new()
	holder.stretch = true
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(holder)
	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.handle_input_locally = false
	holder.add_child(_view)
	_title = Title.new()
	_title.name = "Title"
	_title.land_index = land_index
	_title.empty = land_index >= 0
	_view.add_child(_title)


## What is shown just now.
func picture() -> Image:
	return _view.get_texture().get_image()


func _process(_delta: float) -> void:
	var view := size
	if view.x <= 0.0:
		return
	# Where the words are not.
	if land_index >= 0:
		_title.frame = Rect2(view.x * 0.25, view.y * 0.02, view.x * 0.5, view.y * 0.8)
	elif view.y > view.x:
		_title.frame = Rect2(0.0, view.y * 0.24, view.x, view.y * 0.30)
	else:
		_title.frame = Rect2(view.x * 0.40, view.y * 0.12, view.x * 0.60, view.y * 0.70)
