class_name PanelHost
extends CanvasLayer
## The dock: one solid panel with the pages in it and a row of tabs to choose
## from, one for each he has got to (Unlocks). The Bazaar has no tab: its button is
## under the pause button. The tree can have the whole screen. Upright it is always there, under the fight, the tabs along the foot of
## it where a thumb is. Wide it is a sheet on the right that slides in and out
## (Tab, or the handle on its edge), the tabs along the top.
##
## The game goes on behind it, always. The pages are in scripts/ui/pages/.

## Another page is showing, or the sheet has come out or gone in ("").
signal changed(which: String)

const PANELS: Array[String] = [
	"gear", "tree", "skills", "worlds", "clan", "deeds", "board", "bazaar"]
## Without a tab.
const APART: Array[String] = ["bazaar"]
const NAMES := {
	"gear": "Gear", "tree": "Tree", "skills": "Skills", "worlds": "Worlds",
	"clan": "Clan", "deeds": "Deeds", "board": "Ranks",
}
## No tab is wider: with two of them they would be planks.
const TAB_WIDEST := 104.0
const KEYS := {
	"open_gear": "gear", "open_tree": "tree", "open_skills": "skills",
	"open_worlds": "worlds", "open_bazaar": "bazaar",
}
const TABS_TALL := 62.0
const MARGIN := 10.0
## Seconds between two looks at whether anything has changed.
const BEAT := 0.25

var showing: String = "gear"
## The page has the whole screen, without tabs.
var full: bool = false

var _pages: Dictionary = {}  # which -> DockPage
var _tabs: Dictionary = {}  # which -> Tab
var _sheet: Control
var _room: Control
var _handle: DockButton
var _ask: AskCard
## The view it was last laid out for.
var _laid := Vector2.ZERO
## Wide only: how far out the sheet is, 0 to 1.
var _out: float = 1.0
var _beat: float = 0.0
var _gold: float = -1.0
var _dust: int = -1
## Those that have just opened, until he looks.
var _fresh: Dictionary = {}
## The paths have opened, and he has not seen them yet.
var _paths_new: bool = false
## When the tabs last made room for a new one, in milliseconds.
var _moved_at: int = -9999
var _tabs_shown: int = -1
## Where he goes back to from the Bazaar.
var _came_from: String = "gear"
## What he has already been shown, so that a tab stops asking.
var _seen_skills: Dictionary = {}
var _seen_world: int = 0
var _new_deeds: int = 0


func _ready() -> void:
	name = "Panels"
	layer = 2
	add_to_group("panels")

	# Under the sheet: it comes out from behind the edge.
	_handle = DockButton.new()
	_handle.mouse_filter = Control.MOUSE_FILTER_STOP
	_handle.draw.connect(_draw_handle)
	_handle.pushed.connect(_toggle.unbind(1))
	add_child(_handle)
	_sheet = Control.new()
	_sheet.name = "Sheet"
	_sheet.mouse_filter = Control.MOUSE_FILTER_STOP
	_sheet.draw.connect(_draw_sheet)
	add_child(_sheet)
	_room = Control.new()
	_room.name = "Room"
	_room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.add_child(_room)
	for which: String in PANELS:
		if which in APART:
			continue
		var tab := Tab.new()
		tab.which = which
		tab.pushed.connect(_on_tab.bind(which).unbind(1))
		_sheet.add_child(tab)
		_tabs[which] = tab
	(_tabs["tree"] as Tab).add_to_group("tip_tree")  # For the HUD's first steps.
	_ask = AskCard.new()
	_ask.hide()
	_sheet.add_child(_ask)
	UiTheme.apply_to(self)

	_seen_world = Hero.crowns + 1
	for id: String in Hero.known_skills():
		_seen_skills[id] = true
	Platform.safe_area_changed.connect(_on_safe_area_changed)
	EventBus.stats_changed.connect(_mark)
	EventBus.offers_changed.connect(_mark)
	EventBus.save_loaded.connect(_on_save_loaded)
	EventBus.world_entered.connect(_on_world_entered)
	EventBus.deed_done.connect(_on_deed_done)
	_out = 1.0 if Layout.dock_out else 0.0
	_lay()
	_show_page(showing)


func _exit_tree() -> void:
	for one: Array in [
		[Platform.safe_area_changed, _on_safe_area_changed],
		[EventBus.stats_changed, _mark], [EventBus.offers_changed, _mark],
		[EventBus.save_loaded, _on_save_loaded], [EventBus.world_entered, _on_world_entered],
		[EventBus.deed_done, _on_deed_done],
	]:
		if (one[0] as Signal).is_connected(one[1]):
			(one[0] as Signal).disconnect(one[1])


# ------------------------------------------------------- opening and shutting

func open(which: String = "gear") -> void:
	if not PANELS.has(which) or not Unlocks.has(which):
		which = "gear"
	if full and which != showing:
		set_full(false)
	Layout.dock_out = true
	_show_page(which)
	set_process(true)
	changed.emit(which)


## Put the sheet away: wide, off to the side; upright, down to its tabs.
func close() -> void:
	Layout.dock_out = false
	changed.emit("")


## The page behind a button of its own: open it, or back to where he was.
func in_and_out(which: String) -> void:
	if is_open(which):
		open(_came_from)
		return
	_came_from = showing if showing not in APART else _came_from
	open(which)


## The page over everything, or back in its place. The fight goes on behind it.
func set_full(on: bool) -> void:
	if on == full:
		return
	full = on
	_lay()
	_sheet.modulate.a = 0.0
	create_tween().tween_property(_sheet, "modulate:a", 1.0, 0.14)
	changed.emit(showing)


func is_open(which: String) -> bool:
	return showing == which and Layout.dock_out


## A question with two answers, over whatever is on the page. `what` is called
## if the answer is yes.
func ask(title: String, stays: Array, goes: Array, yes: String, no: String,
		what: Callable) -> void:
	_ask.put(title, stays, goes, yes, no, what)


## Show one node of the tree, from any other page.
func show_node(id: String) -> void:
	open("tree")
	(page("tree") as TreePage).go_to(id)


## The Automator's plans, or its tree: at a node, or as he left it.
func show_automator() -> void:
	open("skills")
	(page("skills") as SkillsPage).look_at_view(1)
	page("skills").refresh()


func show_auto_tree(id: String = "") -> void:
	open("tree")
	if id.is_empty():
		(page("tree") as TreePage).turn_to(true)
	else:
		(page("tree") as TreePage).go_to(id)


func page(which: String) -> DockPage:
	if _pages.has(which):
		return _pages[which]
	var made: DockPage
	match which:
		"gear": made = GearPage.new()
		"tree": made = TreePage.new()
		"skills": made = SkillsPage.new()
		"worlds": made = WorldsPage.new()
		"clan": made = ClanPage.new()
		"bazaar": made = BazaarPage.new()
		"board": made = BoardPage.new()
		_: made = DeedsPage.new()
	made.host = self
	made.name = which.capitalize()
	made.size = _room.size
	made.hide()
	_room.add_child(made)
	made.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pages[which] = made
	made.build()
	made.built = true
	return made


func _show_page(which: String) -> void:
	var now := page(which)
	showing = which
	_fresh.erase(which)
	_ask.hide()
	if which == "tree" and _paths_new:
		_paths_new = false
		(now as TreePage).show_paths()
	for other: String in _pages:
		(_pages[other] as DockPage).visible = other == which
	for other: String in _tabs:
		(_tabs[other] as Tab).choose(other == which)
	match which:
		"skills":
			for id: String in Hero.known_skills():
				_seen_skills[id] = true
		"worlds":
			_seen_world = Hero.crowns + 1
		"deeds":
			_new_deeds = 0
	now.refresh()
	now.dirty = false
	now.shown()
	_refresh_tabs()


func _toggle() -> void:
	if Layout.dock_out:
		close()
	else:
		open(showing)


func _on_tab(which: String) -> void:
	# They moved as the finger came down: that tap was meant for the one before.
	if Time.get_ticks_msec() - _moved_at < 350:
		return
	AudioManager.click()
	if which == showing and _upright():
		# The page that is open, again: fold it away, or bring it back.
		_toggle()
		return
	if which == showing and Layout.dock_out:
		return
	open(which)


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo or Hero.ui_blocking:
		return
	if full and key.keycode == KEY_ESCAPE:
		AudioManager.click()
		set_full(false)
		get_viewport().set_input_as_handled()
		return
	for action: String in KEYS:
		if event.is_action_pressed(action) and Unlocks.has(KEYS[action]):
			if full:
				set_full(false)
			if KEYS[action] in APART:
				in_and_out(KEYS[action])
			elif is_open(KEYS[action]):
				close()
			else:
				open(KEYS[action])
			get_viewport().set_input_as_handled()
			return
	if key.keycode == KEY_TAB and not _upright() and not full:
		_toggle()
		get_viewport().set_input_as_handled()


# ------------------------------------------------------------------ the beat

func _process(delta: float) -> void:
	# The canvas changes size a moment after the window does.
	if get_viewport().get_visible_rect().size != _laid:
		_lay()
	_slide(delta)
	_beat += delta
	if _beat < BEAT:
		return
	_beat = 0.0
	for id: String in Unlocks.check():
		# The paths are branches of the tree: that is where he is sent to look.
		_fresh["tree" if id == "path" else id] = true
		_paths_new = _paths_new or id == "path"
		_mark()
	if Hero.gold != _gold or Hero.stardust != _dust:
		_gold = Hero.gold
		_dust = Hero.stardust
		_mark()
	var now: DockPage = _pages.get(showing)
	if now != null and now.dirty and Layout.dock_out:
		now.dirty = false
		now.refresh()
	_refresh_tabs()


func _mark() -> void:
	for which: String in _pages:
		(_pages[which] as DockPage).dirty = true


## Now, and not at the next beat: he has just bought something and is looking.
func refresh_now() -> void:
	_beat = BEAT


func _on_deed_done(_id: String, _called: String, _words: String) -> void:
	if showing != "deeds":
		_new_deeds += 1
	_mark()


func _on_world_entered(_world: int) -> void:
	_seen_world = mini(_seen_world, Hero.crowns + 1)
	_mark()


func _on_save_loaded(_was_backup: bool) -> void:
	_seen_world = Hero.crowns + 1
	_new_deeds = 0
	_seen_skills.clear()
	for id: String in Hero.known_skills():
		_seen_skills[id] = true
	_mark()


## The tabs of what he has got to, in their order.
func _open_tabs() -> Array[String]:
	var open_ones: Array[String] = []
	for which: String in PANELS:
		if _tabs.has(which) and Unlocks.has(which):
			open_ones.append(which)
	return open_ones


## What each tab has to say for itself: a number, "!" or nothing.
func _refresh_tabs() -> void:
	if _open_tabs().size() != _tabs_shown:
		_lay()
		for which: String in _fresh:
			if _tabs.has(which):
				UiTheme.pop(_tabs[which], 0.30)
	(_tabs["gear"] as Tab).say("!" if GearSums.best_offer() >= 0 else "", false)
	# Those for a path only once he is on one: nobody has to take one.
	var points := Hero.skill_points() + (Hero.path_points() if not Hero.path.is_empty() else 0)
	(_tabs["tree"] as Tab).say(str(mini(points, 99)) if points > 0 else "", true)
	var unseen := 0
	for id: String in Hero.known_skills():
		unseen += 0 if _seen_skills.has(id) else 1
	var cogs := Automator.points()
	(_tabs["skills"] as Tab).say(str(unseen) if unseen > 0 else str(mini(cogs, 99)) if cogs > 0 else "", unseen > 0)
	(_tabs["worlds"] as Tab).say("!" if Hero.crowns + 1 > _seen_world
		or WorldsPage.news(1) or WorldsPage.news(2) else "", false)
	var waiting := Clan.waiting()
	(_tabs["clan"] as Tab).say("" if waiting <= 0 else str(waiting) if Clan.founded else "!", false)
	(_tabs["deeds"] as Tab).say(str(mini(_new_deeds, 99)) if _new_deeds > 0 else "", false)
	for which: String in _fresh:
		if _tabs.has(which) and which != showing:
			(_tabs[which] as Tab).say("New", true)


# ------------------------------------------------------------------ its place

func _upright() -> bool:
	return Layout.upright(get_viewport().get_visible_rect().size)


func _on_safe_area_changed(_area: Rect2i) -> void:
	_lay()


func _slide(delta: float) -> void:
	var want := 1.0 if Layout.dock_out else 0.0
	if is_equal_approx(_out, want):
		return
	_out = move_toward(lerpf(_out, want, 1.0 - exp(-delta * 14.0)), want, delta * 0.4)
	Layout.dock_slide = _out
	if _upright():
		_lay()
	else:
		_place()


func _place() -> void:
	var view := get_viewport().get_visible_rect().size
	if full:
		_sheet.position = Vector2.ZERO
		_sheet.visible = true
		_room.visible = true
		_handle.hide()
		return
	if _upright():
		_sheet.position = Layout.dock(view).position
		_sheet.visible = true
		_room.visible = _room.size.y > 40.0
		_handle.hide()
		return
	_sheet.position = Vector2(view.x - _sheet.size.x * _out, 0.0)
	_sheet.visible = _out > 0.001
	_handle.show()
	_handle.size = Vector2(34.0, 92.0)
	_handle.position = Vector2(
		minf(_sheet.position.x, view.x - Platform.inset_right()) - 30.0, view.y * 0.40)
	_handle.queue_redraw()


func _lay() -> void:
	var view := get_viewport().get_visible_rect().size
	var upright := _upright()
	_laid = view
	if full:
		_sheet.size = view
	elif upright:
		# As tall as it has slid: the tabs stay along its foot.
		_sheet.size = Layout.dock(view).size
	else:
		_sheet.size = Vector2(Layout.DOCK_WIDE + Platform.inset_right(), view.y)
	var inside := Rect2(Vector2.ZERO, _sheet.size)
	if full:
		inside = Layout.safe(view)
	elif upright:
		inside = Rect2(Platform.inset_left(), 0.0,
			view.x - Platform.inset_left() - Platform.inset_right(),
			_sheet.size.y - Platform.inset_bottom())
	else:
		inside = Rect2(0.0, Platform.inset_top(), Layout.DOCK_WIDE,
			view.y - Platform.inset_top() - Platform.inset_bottom())
	var tabs_at := inside.end.y - TABS_TALL if upright else inside.position.y + 6.0
	var shown := _open_tabs()
	if _tabs_shown > 0 and _tabs_shown != shown.size():
		_moved_at = Time.get_ticks_msec()
	_tabs_shown = shown.size()
	var across := minf((inside.size.x - 8.0) / shown.size(), TAB_WIDEST)
	var from := inside.position.x + (inside.size.x - across * shown.size()) * 0.5
	for which: String in _tabs:
		var i := shown.find(which)
		var tab: Tab = _tabs[which]
		tab.visible = i >= 0 and not full
		tab.upright = upright
		tab.position = Vector2(from + i * across, tabs_at)
		tab.size = Vector2(across, TABS_TALL)
		tab.queue_redraw()
	var top := 12.0 if upright else inside.position.y + TABS_TALL + 16.0
	var low := tabs_at - 6.0 if upright else inside.end.y - MARGIN
	if full:
		top = inside.position.y + 12.0
		low = inside.end.y - 10.0
	_room.position = Vector2(inside.position.x + MARGIN, top)
	_room.size = Vector2(inside.size.x - MARGIN * 2.0, maxf(low - top, 0.0))
	_ask.position = Vector2.ZERO
	_ask.size = Vector2(_sheet.size.x, tabs_at if upright and not full else _sheet.size.y)
	_ask.room = Rect2(_room.position, _room.size)
	_sheet.queue_redraw()
	_place()
	_mark()


# ------------------------------------------------------------------ its looks

func _draw_sheet() -> void:
	var rect := Rect2(Vector2.ZERO, _sheet.size)
	var upright := _upright()
	# Solid: what is behind it is bright and never stands still.
	var edge := Color("#171112")
	if full:
		_sheet.draw_rect(rect, UiTheme.PANEL)
		return
	if upright:
		_sheet.draw_style_box(PageArt.flat(edge, 24.0), rect.grow_individual(2, 3, 2, 40))
		_sheet.draw_style_box(PageArt.flat(UiTheme.BORDER_BRIGHT, 22.0), rect.grow_individual(0, 0, 0, 40))
		_sheet.draw_style_box(PageArt.flat(UiTheme.PANEL, 22.0),
			Rect2(0.0, 3.0, rect.size.x, rect.size.y + 37.0))
		var tabs: Tab = _tabs["gear"]
		_sheet.draw_rect(Rect2(0.0, tabs.position.y - 3.0, rect.size.x, rect.size.y), UiTheme.BACKDROP)
		_sheet.draw_rect(Rect2(0.0, tabs.position.y - 3.0, rect.size.x, 2.0), UiTheme.BORDER)
		return
	_sheet.draw_rect(Rect2(-5.0, 0.0, 5.0, rect.size.y), edge)
	_sheet.draw_rect(rect, UiTheme.PANEL)
	_sheet.draw_rect(Rect2(0.0, 0.0, 3.0, rect.size.y), UiTheme.BORDER_BRIGHT)
	var foot: float = (_tabs["gear"] as Tab).position.y + TABS_TALL + 3.0
	_sheet.draw_rect(Rect2(3.0, 0.0, rect.size.x, foot), UiTheme.BACKDROP)
	_sheet.draw_rect(Rect2(3.0, foot, rect.size.x, 2.0), UiTheme.BORDER)


## The bit of the sheet that sticks out, to pull it by.
func _draw_handle() -> void:
	var size := _handle.size
	_handle.draw_style_box(PageArt.flat(Color("#171112"), 14.0),
		Rect2(-3.0, -3.0, size.x + 20.0, size.y + 6.0))
	_handle.draw_style_box(PageArt.flat(UiTheme.BORDER_BRIGHT, 12.0),
		Rect2(0.0, 0.0, size.x + 14.0, size.y))
	_handle.draw_style_box(
		PageArt.flat(UiTheme.BUTTON if _handle.get_draw_mode() == BaseButton.DRAW_HOVER
			else UiTheme.PANEL, 10.0), Rect2(2.0, 2.0, size.x + 10.0, size.y - 4.0))
	var way := 1.0 if Layout.dock_out else -1.0
	var middle := Vector2(size.x * 0.46, size.y * 0.5)
	_handle.draw_polyline(PackedVector2Array([
		middle + Vector2(-5.0 * way, -11.0), middle + Vector2(5.0 * way, 0.0),
		middle + Vector2(-5.0 * way, 11.0)]), UiTheme.ACCENT_GLOW, 5.0, true)


# ---------------------------------------------------------------------- tabs

class Tab:
	extends DockButton

	var which: String = ""
	var upright: bool = true
	var chosen: bool = false
	var _badge: String = ""
	var _urgent: bool = false

	func _init() -> void:
		super()
		mouse_filter = Control.MOUSE_FILTER_STOP

	func choose(on: bool) -> void:
		if on and not chosen and is_inside_tree():
			UiTheme.pop(self, 0.10)
		chosen = on
		queue_redraw()

	## `urgent` is red: something is waiting for him. Gold is only good news.
	func say(badge: String, urgent: bool) -> void:
		if badge == _badge:
			return
		_badge = badge
		_urgent = urgent
		queue_redraw()

	func _draw() -> void:
		var middle := size.x * 0.5
		if chosen:
			draw_style_box(PageArt.flat(UiTheme.BORDER_BRIGHT, 13.0), Rect2(1.0, 0.0, size.x - 2.0, size.y - 3.0))
			draw_style_box(PageArt.flat(UiTheme.PANEL_RAISED, 11.0), Rect2(3.0, 2.0, size.x - 6.0, size.y - 7.0))
		elif get_draw_mode() == DRAW_HOVER:
			draw_style_box(PageArt.flat(Color(UiTheme.PANEL_RAISED, 0.6), 13.0),
				Rect2(1.0, 0.0, size.x - 2.0, size.y - 3.0))
		var across := 38.0 if chosen else 33.0
		TreeIcons.paint(self, "tab_" + which if which != "board" else "crown",
			Rect2(middle - across * 0.5, 21.0 - across * 0.5, across, across),
			Color.WHITE if chosen else Color(0.81, 0.77, 0.71))
		PageArt.line(self, NAMES[which], Rect2(0.0, size.y - 22.0, size.x, 16.0), 13,
			UiTheme.ACCENT_GLOW if chosen else UiTheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER)
		if _badge.is_empty():
			return
		var at := Vector2(middle + 17.0, 10.0)
		var wide := maxf(19.0, PageArt.width(_badge, 13) + 10.0)
		var spot := Rect2(at.x - wide * 0.5, at.y - 9.5, wide, 19.0)
		draw_style_box(PageArt.flat(UiTheme.BACKDROP, 11.0), spot.grow(2.0))
		draw_style_box(PageArt.flat(Color("#e8463a") if _urgent else UiTheme.ACCENT, 9.5), spot)
		PageArt.line(self, _badge, spot, 13, Color.WHITE if _urgent else UiTheme.INK,
			HORIZONTAL_ALIGNMENT_CENTER)


# ----------------------------------------------------------------- questions

## Something that cannot be taken back, said in plain words, with two buttons.
class AskCard:
	extends Control

	var room := Rect2()
	var _title: String = ""
	var _goes: Array = []
	var _stays: Array = []
	var _what := Callable()
	var _yes: Button
	var _no: Button

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_no = DockPage.button("")
		_yes = DockPage.button("", UiTheme.ACCENT)
		for one: Button in [_no, _yes]:
			one.mouse_filter = Control.MOUSE_FILTER_STOP
			one.clip_text = true
			add_child(one)
		_no.pressed.connect(_answer.bind(false))
		_yes.pressed.connect(_answer.bind(true))

	func put(title: String, stays: Array, goes: Array, yes: String, no: String,
			what: Callable) -> void:
		_title = title
		_stays = stays
		_goes = goes
		_yes.text = yes
		_no.text = no
		_what = what
		var card := _card()
		var wide := (card.size.x - 42.0) * 0.5
		_no.size = Vector2(wide, 50.0)
		_yes.size = Vector2(wide, 50.0)
		_no.position = Vector2(card.position.x + 16.0, card.end.y - 70.0)
		_yes.position = Vector2(card.end.x - 16.0 - wide, card.end.y - 70.0)
		queue_redraw()
		show()
		modulate.a = 0.0
		create_tween().tween_property(self, "modulate:a", 1.0, 0.12)

	## Esc, or Back on Android, is "no".
	func _unhandled_key_input(event: InputEvent) -> void:
		var key := event as InputEventKey
		if visible and key != null and key.pressed and not key.echo and key.keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			_answer(false)

	func _answer(yes: bool) -> void:
		AudioManager.click()
		hide()
		if yes and _what.is_valid():
			_what.call()

	func _card() -> Rect2:
		var rows := _goes.size() + _stays.size()
		var tall := minf(room.size.y, 62.0 + 78.0 + 24.0 * maxi(_goes.size(), _stays.size()) + 16.0
			if rows > 0 else 150.0)
		return Rect2(room.position.x, room.position.y + (room.size.y - tall) * 0.5
			if room.size.y < 560.0 else room.position.y + 120.0, room.size.x, tall)

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(UiTheme.BACKDROP, 0.82))
		var card := _card()
		var box := PageArt.block(UiTheme.PANEL_RAISED, UiTheme.ACCENT_DIM, Color("#171112"), 18.0, 6.0)
		draw_style_box(box, card)
		PageArt.line(self, _title, Rect2(card.position.x + 16.0, card.position.y + 12.0,
			card.size.x - 32.0, 34.0), 22, UiTheme.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
		var half := (card.size.x - 42.0) * 0.5
		var top := card.position.y + 54.0
		_column(Rect2(card.position.x + 16.0, top, half, 0.0), _goes, UiTheme.BAD, true)
		_column(Rect2(card.end.x - 16.0 - half, top, half, 0.0), _stays, UiTheme.GOOD, false)

	## The first of `rows` is the heading.
	func _column(at: Rect2, rows: Array, colour: Color, _left: bool) -> void:
		for i in rows.size():
			var row := Rect2(at.position.x, at.position.y + i * 24.0 + (4.0 if i > 0 else 0.0),
				at.size.x, 24.0)
			if i == 0:
				PageArt.line(self, String(rows[i]), row, 16, colour)
			else:
				draw_circle(Vector2(row.position.x + 5.0, row.get_center().y), 3.0, colour, true, -1.0, true)
				PageArt.line(self, String(rows[i]), row.grow_individual(-14.0, 0.0, 0.0, 0.0), 15,
					UiTheme.TEXT, HORIZONTAL_ALIGNMENT_LEFT, false)
