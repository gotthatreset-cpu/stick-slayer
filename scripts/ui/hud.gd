class_name Hud
extends CanvasLayer
## What is always on the screen: what he has along the top, where he is (or
## which boss he is fighting), and his skills. The parts are in scripts/ui/hud/;
## this puts them where Layout says, and passes on the keys.

## How wide the block at the upper left is, on a wide screen.
const PURSE := 300.0

var battle: Battle
var purse: HudPurse
var stage: HudStage
var boss: HudBoss
var trial: HudTrial
var skills: SkillBar
var steps: FirstSteps

var _shade: TextureRect
var _pause: HudButton
var _bazaar: HudButton
## "Try the boss again": there whenever he is behind where he has been.
var _again: Button
var _again_says: String = ""
var _has_bazaar: bool = false
var _welcome: WelcomeBack
## The last places Layout gave; PanelHost may move the dock at any time.
var _placed: Array[Rect2] = []


func _ready() -> void:
	name = "HUD"
	add_to_group("hud")
	battle = get_tree().get_first_node_in_group("battle") as Battle
	# The sky can be as white as the words on it.
	_shade = TextureRect.new()
	_shade.texture = _fade()
	_shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shade)
	purse = HudPurse.new()
	add_child(purse)
	stage = HudStage.new(battle)
	add_child(stage)
	boss = HudBoss.new(battle)
	add_child(boss)
	trial = HudTrial.new(battle)
	add_child(trial)
	skills = SkillBar.new(battle)
	skills.want_automator.connect(func() -> void:
		(get_tree().get_first_node_in_group("panels") as PanelHost).show_automator())
	add_child(skills)
	_pause = HudButton.make("pause", "Pause", _on_pause)
	add_child(_pause)
	_bazaar = HudButton.make("stardust", "The Bazaar", _on_bazaar, Color("#4a3358"))
	_bazaar.caption = "Bazaar"
	_bazaar.visible = false
	add_child(_bazaar)
	_again = Button.new()
	_again.focus_mode = Control.FOCUS_NONE
	_again.visible = false
	_again.add_theme_font_size_override("font_size", 18)
	UiTheme.primary(_again)
	_again.pressed.connect(_on_again)
	add_child(_again)
	UiTheme.apply_to(self)

	# Over the dock, as it points at things there.
	var over := CanvasLayer.new()
	over.name = "Over"
	over.layer = 4
	add_child(over)
	steps = FirstSteps.new(self)
	over.add_child(steps)
	EventBus.offline_earnings.connect(_on_offline_now)
	_arrange()
	_greet()
	if Platform.is_handheld():
		Curtain.on(get_tree())


func _exit_tree() -> void:
	EventBus.offline_earnings.disconnect(_on_offline_now)


## A shadow falling from the top edge.
static func _fade() -> GradientTexture2D:
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.07, 0.05, 0.06, 0.62))
	ramp.set_color(1, Color(0.07, 0.05, 0.06, 0.0))
	var picture := GradientTexture2D.new()
	picture.gradient = ramp
	picture.width = 4
	picture.height = 64
	picture.fill_to = Vector2(0.0, 1.0)
	return picture


# -------------------------------------------------------------------- places

func _arrange() -> void:
	var view := get_viewport().get_visible_rect().size
	var top := Layout.top(view)
	var row := Layout.skills(view)
	_placed = [top, row, Rect2(Vector2.ZERO, view)]
	var upright := Layout.upright(view)
	_shade.position = Vector2.ZERO
	_shade.size = Vector2(view.x if upright else top.end.x, top.end.y + 26.0)
	if upright:
		# On a screen nearly as wide as it is tall, the strip stays a strip.
		var across := minf(top.size.x - 16.0, 620.0)
		var from := top.position.x + (top.size.x - across) * 0.5
		purse.position = Vector2(from, top.position.y + 5.0)
		purse.arrange(true, across, 50.0)
		_pause.position = Vector2(from + across - 48.0, top.position.y + 4.0)
		_pause.size = Vector2(48.0, 48.0)
		# The Bazaar has the corner under it, and the strip what is left.
		var strip := across - (62.0 if _has_bazaar else 0.0)
		_bazaar.position = Vector2(from + across - 56.0, top.position.y + 80.0)
		_bazaar.size = Vector2(56.0, 66.0)
		_put_strip(Vector2(from + strip * 0.5, top.position.y + 79.0), strip / HudStage.SIZE.x)
	else:
		var margin := 16.0
		purse.position = top.position + Vector2(margin, 10.0)
		purse.arrange(false, PURSE, 0.0)
		_pause.size = Vector2(58.0, 54.0)
		_pause.position = Vector2(top.end.x - 58.0 - margin, top.position.y + 10.0)
		_bazaar.size = Vector2(58.0, 66.0)
		_bazaar.position = Vector2(top.end.x - 58.0 - margin, top.position.y + 74.0)
		var room := _pause.position.x - 14.0 - (purse.position.x + PURSE + 14.0)
		var scale_by := clampf(room / HudStage.SIZE.x, 0.9, 1.24)
		# In the middle of the fight if it can be, but clear of both sides.
		var half := HudStage.SIZE.x * scale_by * 0.5
		var middle := clampf(top.get_center().x, purse.position.x + PURSE + 14.0 + half,
			maxf(_pause.position.x - 14.0 - half, purse.position.x + PURSE + 14.0 + half))
		_put_strip(Vector2(middle, top.position.y + 10.0), scale_by)
	skills.arrange(row, not upright)


func _put_strip(top_middle: Vector2, scale_by: float) -> void:
	for strip: Control in [stage, boss, trial]:
		strip.pivot_offset = Vector2.ZERO
		strip.scale = Vector2(scale_by, scale_by)
		strip.position = top_middle - Vector2(HudStage.SIZE.x * scale_by * 0.5, 0.0)
	_place_again()


func _place_again() -> void:
	var under := HudStage.SIZE * stage.scale
	_again.size = Vector2(262.0, 52.0)
	_again.position = stage.position + Vector2((under.x - _again.size.x) * 0.5,
		under.y + (76.0 if _made_room else 10.0))
	_again.pivot_offset = _again.size * 0.5
	if not _again.text.is_empty():
		UiTheme.hug(_again)


func _process(_delta: float) -> void:
	var view := get_viewport().get_visible_rect().size
	var opened := Unlocks.has("bazaar")
	_bazaar.visible = opened
	purse.stardust.visible = opened
	if opened != _has_bazaar or Layout.top(view) != _placed[0] or Layout.skills(view) != _placed[1] \
			or view != _placed[2].size:
		if opened and not _has_bazaar:
			UiTheme.pop(_bazaar, 0.25)
		_has_bazaar = opened
		_arrange()
	if battle.trial != null:
		boss.visible = false
	stage.visible = not boss.visible and battle.trial == null
	_refresh_again()


func _refresh_again() -> void:
	var done := _world_is_done() and not is_covered()
	var behind := (Hero.stage < Hero.best_stage and not boss.visible or done) and battle.trial == null
	if behind != _again.visible:
		_again.visible = behind
		if behind:
			UiTheme.pop(_again, 0.10)
	if not behind:
		return
	var plate := ceremony() != null and ceremony().has_plate()
	if plate != _made_room:
		_made_room = plate
		_place_again()
	var fights := Hero.is_boss_stage(Hero.best_stage) and not done
	var says := "On to world %d" % (Hero.world + 1) if done \
		else "Try the boss again" if fights else "Back to stage %d" % Hero.best_stage
	if says != _again_says:
		_again_says = says
		_again.text = says
		UiTheme.give_icon(_again, UiIcons.of(
			"skull" if fights else "ahead"), 30, not fights)
		if fights:
			for state: String in ["icon_normal_color", "icon_hover_color",
					"icon_pressed_color", "icon_hover_pressed_color"]:
				_again.remove_theme_color_override(state)
		_place_again()


# --------------------------------------------------------- what is where, for FirstSteps

## Something lies over the game that has to be dealt with first.
func is_covered() -> bool:
	return Hero.ui_blocking or is_instance_valid(_welcome) \
		or ceremony() != null and ceremony().covers_all()


## The big moments, or null in a test without any.
func ceremony() -> Ceremony:
	if _ceremony == null and get_parent() != null:
		_ceremony = get_parent().get_node_or_null("Ceremony") as Ceremony
	return _ceremony


var _ceremony: Ceremony
## Whether the button under the strip has made room for a plate.
var _made_room: bool = false


## This world is done and he is still in it: the way on is the thing to show.
func _world_is_done() -> bool:
	return Hero.crowns >= Hero.world and Hero.stage >= Hero.STAGES


## About where the monster in front of him is.
func monster_spot() -> Rect2:
	var foe := battle.in_reach()
	if foe == null:
		return Rect2()
	var world := get_tree().get_first_node_in_group("world")
	if world == null or not world.has_method("place"):
		return Rect2()
	var tall := float(Content.monster(foe.kind).get("height", 1.0)) * foe.size
	var foot: Vector2 = world.call("place", foe.at)
	var top: Vector2 = world.call("place", foe.at, tall)
	var half := maxf(absf(foot.y - top.y) * 0.5, 20.0)
	# In whole steps, or the pointer trembles along with the camera.
	return Rect2((Vector2(foot.x - half, top.y) / 4.0).round() * 4.0,
		(Vector2(half * 2.0, half * 2.0) / 4.0).round() * 4.0)


## What to point at in the dock for "gear" (the pieces on offer), "level" (the
## pieces he has) or "tree", or at what leads there.
func dock_spot(which: String) -> Rect2:
	var host := get_tree().get_first_node_in_group("panels") as PanelHost
	var view := get_viewport().get_visible_rect().size
	var dock := Layout.dock(view)
	# Upright the dock is always out; wide, its handle will do if it is not.
	var page := which if which in ["tree", "worlds", "clan", "skills"] else "gear"
	if page != "gear" or (host != null and host.showing != "gear"):
		# Another page: at its tab, if the dock has such a thing.
		var tabs: Variant = host.get("_tabs") if host != null else null
		var tab: Control = (tabs as Dictionary).get(page) if tabs is Dictionary else null
		if tab != null and tab.is_visible_in_tree():
			return Rect2(tab.get_global_transform_with_canvas().origin, tab.size)
	if Layout.upright(view):
		# The three on offer are at the top of the page, what he has under them.
		return Rect2(dock.position.x,
			dock.position.y + (242.0 if which == "level" else 64.0), dock.size.x,
			105.0 if which == "level" else 168.0)
	if not Layout.dock_out:
		return Rect2(dock.position.x - 34.0, view.y * 0.5 - 46.0, 34.0, 92.0)  # Its handle.
	return Rect2(dock.position.x,
		dock.position.y + (310.0 if which == "level" else 150.0), dock.size.x, 120.0)


func clock_spot() -> Rect2:
	if not boss.visible:
		return Rect2()
	var clock := boss.clock_rect()
	return Rect2(boss.position + clock.position * boss.scale, clock.size * boss.scale)


func again_spot() -> Rect2:
	return Rect2(_again.position, _again.size) if _again.visible else Rect2()


# ------------------------------------------------------------------ what happens

func open_panel(which: String) -> void:
	var host := get_tree().get_first_node_in_group("panels")
	if host != null:
		AudioManager.click()
		host.call("open", which)


func _on_pause() -> void:
	var menu := get_tree().get_first_node_in_group("pause_menu")
	if menu != null:
		menu.call("open")


## In and out of it with the same button.
func _on_bazaar() -> void:
	AudioManager.click()
	(get_tree().get_first_node_in_group("panels") as PanelHost).in_and_out("bazaar")


func _on_again() -> void:
	AudioManager.click()
	if _world_is_done():
		var host := get_tree().get_first_node_in_group("panels") as PanelHost
		host.open("worlds")
		var worlds := host.page("worlds") as WorldsPage
		worlds.look_at_view(0)
		worlds.refresh()
		worlds.go_to(Hero.world + 1)
		return
	battle.set_auto_advance(true)


func _on_offline_now(_gold: float, _xp: float, _away: int, _capped: bool) -> void:
	_greet.call_deferred()


## What he earned while the game was closed: said once.
func _greet() -> void:
	if SaveManager.last_offline.is_empty() or is_instance_valid(_welcome):
		return
	_welcome = WelcomeBack.new(SaveManager.last_offline)
	SaveManager.last_offline = {}
	get_node("Over").add_child(_welcome)


func _unhandled_input(event: InputEvent) -> void:
	if Hero.ui_blocking:
		return
	if event.is_action_pressed("auto_advance"):
		AudioManager.click()
		battle.set_auto_advance(not Hero.auto_advance)
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("automator") and Hero.has_autopilot():
		AudioManager.click()
		Automator.switch(not Automator.on)
		get_viewport().set_input_as_handled()
		return
	for i in 13:
		if event.is_action_pressed("skill_%d" % (i + 1)):
			skills.press(i)
			get_viewport().set_input_as_handled()
			return
