class_name HudTrial
extends Control
## A challenge as it goes on: the clock, how many are down, and which medal that
## comes to. It stands where the stage strip was. When it is over, what it brought.

const SIZE := HudStage.SIZE

var battle: Battle
var back: HudButton
var _look: ChunkyBox
var _shown: Array = []
var _card: ResultCard


func _init(new_battle: Battle) -> void:
	battle = new_battle
	size = SIZE
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_look = UiTheme.panel_look(0.0, 0.0)
	_look.radius = 18.0
	_look.face = Color("#2c2413")
	_look.rim = Color("#8c6a2a")


func _ready() -> void:
	back = HudButton.make("back", "Give up", func() -> void:
		AudioManager.click()
		battle.leave_trial(), Color("#5c4a1a"))
	back.position = Vector2(6.0, 8.0)
	back.size = Vector2(34.0, SIZE.y - 16.0)
	add_child(back)
	_card = ResultCard.new()
	_card.hud = self
	_card.hide()
	get_parent().add_child.call_deferred(_card)
	EventBus.trial_started.connect(_on_started)
	EventBus.trial_over.connect(_on_over)


func _exit_tree() -> void:
	EventBus.trial_started.disconnect(_on_started)
	EventBus.trial_over.disconnect(_on_over)


func _on_started(_id: String) -> void:
	_card.hide()
	_shown = []


func _on_over(_id: String, medal: int, best: bool) -> void:
	AudioManager.play("chime_great" if medal > 0 and best else "chime_good" if medal > 0 else "nope", 0.8)
	_card.tell(battle.trial)


func _process(_delta: float) -> void:
	var trial := battle.trial
	visible = trial != null
	if trial == null:
		if _card.visible:
			_card.hide()
		return
	var now := [ceili(trial.left() * 10.0), trial.kills, trial.clock < 0.0]
	if now != _shown:
		_shown = now
		queue_redraw()


func _draw() -> void:
	var trial := battle.trial
	if trial == null:
		return
	draw_style_box(_look, Rect2(Vector2.ZERO, SIZE))
	HudDraw.words(self, String(trial.data["name"]), Rect2(50.0, 5.0, 250.0, 24.0), 18, UiTheme.TEXT)
	var words := "%d slain" % trial.kills if not trial.by_time() else "%d of %d slain" % [trial.kills, trial.data["count"]]
	HudDraw.words(self, "Ready ..." if trial.clock < 0.0 else words, Rect2(306.0, 5.0, 104.0, 24.0), 15,
		UiTheme.ACCENT_GLOW, HudDraw.RIGHT)
	# The way to each of the medals: more slain, or less time gone.
	var bar := Rect2(52.0, 38.0, 340.0, 14.0)
	HudDraw.block(self, bar.grow(2.0), Color("#110d0e"), 8.0)
	HudDraw.block(self, bar, Color("#3a3022"), 7.0)
	var most := float(trial.data["seconds"]) if trial.by_time() else float(trial.takes(3))
	var done := clampf((maxf(trial.clock, 0.0) if trial.by_time() else float(trial.kills)) / most, 0.0, 1.0)
	if done > 0.02:
		HudDraw.block(self, Rect2(bar.position, Vector2(bar.size.x * done, bar.size.y)),
			Color("#c25a2a") if trial.by_time() else Color("#d6a83c"), 7.0)
	for m: int in [1, 2, 3]:
		var at := bar.position.x + bar.size.x * trial.takes(m) / most
		var has := trial.clock <= trial.takes(m) if trial.by_time() else trial.kills >= trial.takes(m)
		PathIcons.paint(self, "medal_%d" % m, Rect2(minf(at, bar.end.x - 4.0) - 14.0, bar.get_center().y - 14.0, 28.0, 28.0),
			Color.WHITE if has else Color(0.45, 0.42, 0.42))
	var middle := Vector2(SIZE.x - 37.0, 32.0)
	var left := trial.left()
	var hurry := left < 8.0
	HudDraw.disc(self, middle, 28.5, Color("#110d0e"))
	HudDraw.pie(self, middle, 27.0, clampf(left / float(trial.data["seconds"]), 0.0, 1.0),
		Color("#ff3b30") if hurry else Color("#ffc23d"))
	HudDraw.disc(self, middle, 21.0, Color("#6d1220") if hurry else Color("#181213"))
	HudDraw.words(self, "%.1f" % left if hurry else str(ceili(left)), Rect2(middle - Vector2(21.0, 15.0), Vector2(42.0, 30.0)),
		18 if hurry else 23, Color.WHITE, HudDraw.CENTRE)


## What came of it, with a button to try again.
class ResultCard:
	extends Control

	const TALL := 236.0

	var hud: HudTrial
	var _trial: Trial
	var _again: Button
	var _done: Button

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_again = DockPage.button("Again", UiTheme.BUTTON)
		_done = DockPage.button("Done", UiTheme.ACCENT)
		for one: Button in [_again, _done]:
			one.mouse_filter = Control.MOUSE_FILTER_STOP
			add_child(one)

	func _ready() -> void:
		theme = UiTheme.theme
		_again.pressed.connect(func() -> void:
			AudioManager.click()
			hud.battle.start_trial(_trial.id))
		_done.pressed.connect(func() -> void:
			AudioManager.click()
			hide()
			hud.battle.leave_trial())

	func tell(trial: Trial) -> void:
		_trial = trial
		var view := get_viewport_rect().size
		var fight := Layout.fight(view)
		size = Vector2(minf(fight.size.x - 24.0, 400.0), TALL)
		position = (fight.get_center() - size * 0.5).round()
		position.y = maxf(position.y, Layout.top(view).position.y + 84.0)
		var half := (size.x - 42.0) * 0.5
		_again.size = Vector2(half, 50.0)
		_done.size = Vector2(half, 50.0)
		_again.position = Vector2(16.0, TALL - 68.0)
		_done.position = Vector2(size.x - 16.0 - half, TALL - 68.0)
		pivot_offset = size * 0.5
		queue_redraw()
		show()
		UiTheme.pop(self, 0.12)

	func _draw() -> void:
		if _trial == null:
			return
		draw_style_box(PageArt.flat(Color("#171112"), 22.0), Rect2(Vector2.ZERO, size).grow(3.0))
		draw_style_box(PageArt.block(UiTheme.PANEL_RAISED, Color("#a8863c"), Color("#171112"), 20.0, 6.0),
			Rect2(Vector2.ZERO, size))
		PathIcons.paint(self, "medal_%d" % _trial.medal, Rect2(18.0, 18.0, 104.0, 104.0))
		var x := 134.0
		var across := size.x - x - 14.0
		PageArt.line(self, ["No medal yet", "Bronze!", "Silver!", "Gold!"][_trial.medal], Rect2(x, 16.0, across, 32.0), 26,
			UiTheme.ACCENT if _trial.medal > 0 else UiTheme.TEXT_DIM)
		var words := "%d slain in %d seconds." % [_trial.kills, roundi(minf(_trial.clock, _trial.data["seconds"]))]
		if _trial.by_time():
			words = "Done in %.1f seconds." % _trial.clock if _trial.medal > 0 \
				else "%d of %d slain in time." % [_trial.kills, _trial.data["count"]]
		PageArt.line(self, words, Rect2(x, 50.0, across, 20.0), 15, UiTheme.TEXT)
		var wins := ""
		if int(_trial.won.get("new", 0)) > 0:
			wins = "+%d shards, +%d%% damage" % [_trial.won["shards"], _trial.won["new"]]
			if int(_trial.won["stardust"]) > 0:
				wins += ", +%d Stardust" % _trial.won["stardust"]
			if _trial.medal == 3:
				wins += ". The next rank is open."
		elif _trial.medal > 0:
			wins = "He has that one already."
		elif not _trial.by_time():
			wins = "Bronze takes %d." % _trial.takes(1)
		PageArt.lines(self, wins, Rect2(x, 74.0, across, 56.0), 15, UiTheme.ACCENT_GLOW)
