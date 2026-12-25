class_name WorldsPage
extends DockPage
## The worlds he may go to, the newest first. Going to one costs him gold and gear, so it is asked twice. Under two
## more tabs of its own, once they are open: ascending and transcending, which are
## RebirthPage's.

const VIEWS: Array[String] = ["Worlds", "Ascension", "Transcension", "Challenges"]
const TABS_TALL := 50.0

var view: int = 0
var _views: Array[Control] = []
var _tabs: Array[DockButton] = []
var _column: VBoxContainer
var _intro: Control
var _cards: Dictionary = {}  # world -> Card
var _most: int = 0


func build() -> void:
	for i in VIEWS.size():
		var tab := DockButton.new()
		tab.mouse_filter = Control.MOUSE_FILTER_STOP
		tab.draw.connect(_draw_tab.bind(tab, i))
		tab.pushed.connect(_on_tab.bind(i).unbind(1))
		add_child(tab)
		_tabs.append(tab)
	_column = list(TABS_TALL)
	_views.append(_column.get_parent() as Control)
	for higher: bool in [false, true]:
		var one := RebirthPage.new()
		one.higher = higher
		one.host = host
		add_child(one)
		one.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		one.offset_top = TABS_TALL
		one.build()
		_views.append(one)
	var trials := TrialsPage.new()
	trials.host = host
	add_child(trials)
	trials.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	trials.offset_top = TABS_TALL
	trials.build()
	_views.append(trials)
	resized.connect(_lay_tabs)
	_lay_tabs()
	look_at_view(0)
	_intro = Control.new()
	_intro.custom_minimum_size = Vector2(0.0, 62.0)
	_intro.mouse_filter = Control.MOUSE_FILTER_PASS
	_intro.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_intro.draw.connect(_draw_intro)
	_column.add_child(_intro)
	foot(_column)


func _lay_tabs() -> void:
	var shown: Array[DockButton] = []
	for i in _tabs.size():
		_tabs[i].visible = _is_open(i)
		if _tabs[i].visible:
			shown.append(_tabs[i])
	var across := (size.x + 6.0) / shown.size()
	for i in shown.size():
		shown[i].position = Vector2(across * i, 0.0)
		shown[i].size = Vector2(across - 6.0, TABS_TALL - 8.0)


static func _is_open(which: int) -> bool:
	return which == 0 or Unlocks.has(["", "ascension", "transcension", "trials"][which])


func look_at_view(which: int) -> void:
	view = which
	for i in _views.size():
		_views[i].visible = i == which
	for tab: DockButton in _tabs:
		tab.queue_redraw()


func _on_tab(which: int) -> void:
	AudioManager.click()
	if which == 1:
		Hero.counters["seen_ascension"] = maxf(Hero.counter_of("seen_ascension"), float(Hero.can_ascend()))
	elif which == 2:
		Hero.counters["seen_transcension"] = maxf(
			Hero.counter_of("seen_transcension"), float(Hero.can_transcend()))
	look_at_view(which)
	refresh()


## Whether one of the two has opened and he has not been to see it.
static func news(which: int) -> bool:
	if which == 1:
		return Hero.can_ascend() and Hero.counter_of("seen_ascension") <= 0.0
	return which == 2 and Hero.can_transcend() and Hero.counter_of("seen_transcension") <= 0.0


func _draw_tab(tab: DockButton, which: int) -> void:
	var on := view == which
	tab.draw_style_box(PageArt.flat(UiTheme.BUTTON if on else Color(UiTheme.BACKDROP, 0.85), 12.0,
		UiTheme.BORDER_BRIGHT if on else UiTheme.BORDER, 2), Rect2(Vector2.ZERO, tab.size))
	var icon: String = ["tab_worlds", "ember", "sun", "trial"][which]
	var wide := PageArt.width(VIEWS[which], 15)
	var has := tab.size.x > wide + 40.0
	var from := (tab.size.x - minf(wide, tab.size.x - 10.0) - (26.0 if has else 0.0)) * 0.5
	if has:
		TreeIcons.paint(tab, icon, Rect2(from - 2.0, tab.size.y * 0.5 - 13.0, 26.0, 26.0))
		from += 26.0
	PageArt.line(tab, VIEWS[which], Rect2(from, 0.0, tab.size.x - from - 4.0, tab.size.y), 15,
		Color.WHITE if on else UiTheme.TEXT_DIM)
	if news(which):
		tab.draw_circle(Vector2(tab.size.x - 9.0, 9.0), 6.0, UiTheme.ACCENT, true, -1.0, true)


func refresh() -> void:
	for i in _tabs.size():
		if _tabs[i].visible != _is_open(i):
			_lay_tabs()
	if not _is_open(view):
		look_at_view(0)
	for tab: DockButton in _tabs:
		tab.queue_redraw()
	if view == 3:
		(_views[3] as TrialsPage).refresh()
		return
	if view > 0:
		(_views[view] as RebirthPage).refresh()
		return
	if _most != Hero.crowns + 1:
		if _most > Hero.crowns + 1:
			# He has ascended: all the way back.
			for world: int in _cards.keys():
				(_cards[world] as Card).queue_free()
			_cards.clear()
			_most = 0
		# Another world is open: one more card, on top.
		for world in range(_most + 1 if _most <= Hero.crowns + 1 else 1, Hero.crowns + 2):
			if _cards.has(world):
				continue
			var card := Card.new()
			card.world = world
			card.page = self
			_cards[world] = card
			_column.add_child(card)
			_column.move_child(card, 1)
		for world: int in _cards.keys():
			if world > Hero.crowns + 1:
				(_cards[world] as Card).queue_free()
				_cards.erase(world)
		_most = Hero.crowns + 1
		_intro.queue_redraw()
	for world: int in _cards:
		(_cards[world] as Card).refresh()


func _draw_intro() -> void:
	_intro.draw_style_box(PageArt.flat(Color(UiTheme.BACKDROP, 0.7), 14.0), Rect2(Vector2.ZERO, _intro.size))
	TreeIcons.paint(_intro, "crown", Rect2(10.0, 8.0, 46.0, 46.0))
	var words := "Beat the boss of stage 100 to finish a world. Each one finished is a Crown, " \
		+ "and a Crown doubles his damage until he ascends."
	var from := 66.0
	if Hero.crowns > 0:
		var wide := PageArt.line(_intro, str(Hero.crowns), Rect2(62.0, 6.0, 60.0, 50.0), 30, UiTheme.ACCENT)
		from = 76.0 + wide
		words = "%s the damage, until he ascends. The next one is at the end of world %d." % [
			StatWords.times(StatWords.from_crowns()).trim_suffix("0").trim_suffix(".0"), Hero.crowns + 1]
	PageArt.lines(_intro, words, Rect2(from, 6.0, _intro.size.x - from - 10.0, 50.0), 14, UiTheme.TEXT_DIM,
		HORIZONTAL_ALIGNMENT_LEFT, false, true)


func go_to(world: int) -> void:
	AudioManager.click()
	var fresh := world == Hero.world
	host.ask("Start world %d again?" % world if fresh else "Off to world %d?" % world,
		["Comes along", "level %d and the tree" % Hero.level, "Stardust and looks",
			"crowns: %s damage" % StatWords.times(StatWords.from_crowns()).trim_suffix("0").trim_suffix(".0")],
		["Stays behind", "%s gold" % Num.format(Hero.gold), "all his gear", "stage %d here" % Hero.best_stage],
		"Start over" if fresh else "Off we go", "Stay here", _leave.bind(world))


func _leave(world: int) -> void:
	Hero.enter_world(world)
	AudioManager.play("chime_great", 0.8)
	host.open("gear")


class Card:
	extends Control

	const TALL := 138.0
	## A line for each thing that is different about it.
	const TRAIT := 42.0
	const TALL_SHUT := 96.0

	var world: int = 1
	var page: WorldsPage
	var _badges: Array[ZoneBadge] = []
	var _go: Button
	var _told: Array = []

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_PASS
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		custom_minimum_size = Vector2(0.0, TALL)
		for land: int in lands():
			var badge := ZoneBadge.make(land, Vector2(80.0, 46.0), world > Hero.crowns + 1)
			add_child(badge)
			_badges.append(badge)
		_go = DockPage.button("Go there", UiTheme.BUTTON, 104.0)
		_go.pressed.connect(func() -> void: page.go_to(world))
		add_child(_go)
		resized.connect(_lay)
		refresh()
		_lay()

	func lands() -> Array:
		var order: Array = Content.balance.get("world_lands", [[0, 1, 2, 3, 4]])
		return order[(world - 1) % order.size()]

	func _lay() -> void:
		_go.size = Vector2(104.0, 44.0)
		_go.position = Vector2(size.x - 116.0, 8.0)
		var gap := 6.0
		var wide := (size.x - 24.0 - gap * (_badges.size() - 1)) / _badges.size()
		for i in _badges.size():
			_badges[i].position = Vector2(12.0 + i * (wide + gap), 58.0)
			_badges[i].size = Vector2(wide, 50.0)

	func refresh() -> void:
		var here := world == Hero.world
		var now := [world <= Hero.crowns + 1, world <= Hero.crowns, here, Hero.best_stage if here else 0]
		if now == _told:
			return
		_told = now
		var open := bool(now[0])
		custom_minimum_size.y = TALL + TRAIT * Hero.world_traits(world).size() if open else TALL_SHUT
		for badge: ZoneBadge in _badges:
			badge.visible = open
			badge.dark = false
		_go.visible = open
		_go.text = "Start over" if here else "Go there"
		_go.visible = open and not (here and Hero.best_stage <= 1)
		UiTheme.tint(_go, UiTheme.ACCENT if world == Hero.crowns + 1 and not here else UiTheme.BUTTON, 8.0, 6.0)
		queue_redraw()

	func _draw() -> void:
		var here := world == Hero.world
		var done := world <= Hero.crowns
		var open := world <= Hero.crowns + 1
		var accent := UiTheme.ACCENT if here else UiTheme.BORDER_BRIGHT
		draw_style_box(PageArt.block(UiTheme.PANEL_RAISED if open else UiTheme.PANEL.darkened(0.12),
			accent if open else UiTheme.BORDER, Color("#201819")), Rect2(Vector2.ZERO, size))
		if not open:
			TreeIcons.paint(self, "lock", Rect2(14.0, 18.0, 52.0, 52.0))
			PageArt.line(self, "World %d" % world, Rect2(78.0, 14.0, size.x - 90.0, 28.0), 20, UiTheme.TEXT_DIM)
			PageArt.lines(self, "Opens when the boss of stage 100 falls in world %d." % (world - 1),
				Rect2(78.0, 42.0, size.x - 90.0, 40.0), 15, UiTheme.TEXT_FAINT)
			return
		var x := 14.0
		if done:
			TreeIcons.paint(self, "crown", Rect2(x, 10.0, 36.0, 36.0))
			x += 44.0
		var across := size.x - x - 126.0
		PageArt.line(self, "World %d" % world, Rect2(x, 6.0, across, 28.0), 21, UiTheme.TEXT)
		var words := "Not been there yet"
		if here:
			words = "You are here, at stage %d" % Hero.best_stage
		elif done:
			words = "Finished"
		PageArt.line(self, words, Rect2(x, 32.0, across, 20.0), 14,
			UiTheme.ACCENT_GLOW if here else UiTheme.GOOD if done else UiTheme.COLD)
		var y := 134.0
		for one: Dictionary in Hero.world_traits(world):
			var tint := Color(String(one["colour"]))
			draw_style_box(PageArt.flat(Color(tint.darkened(0.72), 0.9), 10.0), Rect2(10.0, y - 4.0, size.x - 20.0, TRAIT - 4.0))
			TreeIcons.paint(self, String(one["icon"]), Rect2(14.0, y - 1.0, 32.0, 32.0))
			var broad := PageArt.line(self, String(one["name"]), Rect2(50.0, y - 4.0, 150.0, TRAIT - 4.0), 15, tint.lightened(0.45))
			PageArt.lines(self, String(one["words"]), Rect2(60.0 + broad, y - 4.0, size.x - 74.0 - broad, TRAIT - 4.0), 13,
				UiTheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_LEFT, false, true)
			y += TRAIT
		# The lands, each with where it starts; what he has seen of them is bright.
		var mine := lands()
		@warning_ignore("integer_division")
		var each := Hero.STAGES / mine.size()
		for i in _badges.size():
			var at := _badges[i].position
			var wide := _badges[i].size.x
			var reached := done or (here and Hero.best_stage > i * each)
			PageArt.line(self, "%d-%d" % [i * each + 1, (i + 1) * each], Rect2(at.x, at.y + 51.0, wide, 16.0), 13,
				UiTheme.TEXT if reached else UiTheme.TEXT_FAINT, HORIZONTAL_ALIGNMENT_CENTER)
			_badges[i].modulate = Color.WHITE if reached else Color(0.62, 0.59, 0.55)
