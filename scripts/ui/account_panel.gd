class_name AccountPanel
extends VBoxContainer
## The account page of the title: log in, register, and what can be done once in.
## What is typed lives in the fields and nowhere else.

## It is another height now.
signal grew

enum Page {LOG_IN, REGISTER, IN, DELETE, NAME}

var page: Page = Page.LOG_IN
var _address: LineEdit
var _password: LineEdit
var _again: LineEdit
var _name: LineEdit
var _say: Label
var _main: Button
var _main_words: String = ""
var _buttons: Array[Button] = []
var _busy: bool = false
var _state: Label
var _shown_name: String = ""


func _ready() -> void:
	add_theme_constant_override("separation", 10)
	Account.changed.connect(_on_changed)
	Board.changed.connect(_on_changed)
	refresh()


func _exit_tree() -> void:
	Account.changed.disconnect(_on_changed)
	Board.changed.disconnect(_on_changed)


func refresh() -> void:
	_show(Page.IN if Account.is_in() else Page.LOG_IN)
	if Account.state == Account.State.AGAIN:
		_tell(Account.words(), false)


## The one being typed in, for the page to stay clear of the keyboard.
func field() -> Control:
	for one: LineEdit in [_name, _address, _password, _again]:
		if is_instance_valid(one) and one.has_focus():
			return one
	return null


func _on_changed() -> void:
	if _busy:
		return
	if Account.is_in() != (page in [Page.IN, Page.DELETE, Page.NAME]):
		refresh()
	elif page == Page.IN and _shown_name != Board.title:
		_show(Page.IN)
	elif is_instance_valid(_state):
		_state.text = Account.words()
		grew.emit()


func _show(which: Page) -> void:
	var typed := _address.text if is_instance_valid(_address) else Account.email
	page = which
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	_buttons.clear()
	_address = null
	_password = null
	_again = null
	_name = null
	_state = null
	match page:
		Page.LOG_IN:
			_words("Log in, and your saves follow you to every device you play on.")
			_address = _field("E-mail", false, typed)
			_password = _field("Password", true)
			_say = _words("", UiTheme.BAD)
			_main = _button("Log in", "play", _on_log_in, true)
			_button("Make an account", "flag", _show.bind(Page.REGISTER))
			_button("I forgot my password", "again", _on_forgot)
		Page.REGISTER:
			_words("The name is what other players see on the leaderboard: better not your real one. Your e-mail address only logs you in, and nobody sees it.")
			_name = _field("Name in the game", false)
			_name.max_length = Board.LONGEST
			_name.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_DEFAULT
			_address = _field("E-mail", false, typed)
			_password = _field("Password, %d characters or more" % Account.SHORTEST_PASSWORD, true)
			_again = _field("The same password again", true)
			_say = _words("", UiTheme.BAD)
			_main = _button("Make the account", "flag", _on_register, true)
			_button("I have an account", "play", _show.bind(Page.LOG_IN))
		Page.IN:
			_shown_name = Board.title
			_words("Logged in as", UiTheme.TEXT_DIM)
			_words(Board.title if not Board.title.is_empty() else Account.email,
				UiTheme.ACCENT_GLOW).add_theme_font_size_override("font_size", 22)
			if not Board.title.is_empty():
				_words(Account.email, UiTheme.TEXT_DIM)
			_state = _words(Account.words(), UiTheme.TEXT)
			_say = _words("", UiTheme.BAD)
			_main = _button("Sync now", "again", _on_sync, true)
			_button("Choose a name" if Board.title.is_empty() else "Change the name", "flag", _show.bind(Page.NAME))
			_button("Change the password", "lock", _on_change)
			_button("Log out", "leave", _on_log_out)
			_button("Delete the account", "erase", _show.bind(Page.DELETE))
		Page.NAME:
			_words("This is what other players see on the leaderboard, with how far you have come. Better not your real name.")
			_name = _field("Name in the game", false, Board.title)
			_name.max_length = Board.LONGEST
			_name.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_DEFAULT
			_say = _words("", UiTheme.BAD)
			_main = _button("That is me", "done", _on_name, true)
			if not Board.title.is_empty():
				_button("Take me off the leaderboard", "erase", _on_off_the_board)
			_button("Back", "back", _show.bind(Page.IN))
		Page.DELETE:
			_words("This deletes the account, its place on the leaderboard and the saves online, for good. The saves on this device stay on it.", UiTheme.TEXT)
			_password = _field("Your password", true)
			_say = _words("", UiTheme.BAD)
			_main = _button("Delete it for good", "erase", _on_delete, true)
			UiTheme.danger(_main)
			_button("No, keep it", "back", _show.bind(Page.IN))
	_main_words = _main.text
	_say.visible = false
	grew.emit()


func _words(text: String, colour: Color = UiTheme.TEXT_DIM) -> Label:
	var label := UiTheme.body(text)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", colour)
	add_child(label)
	return label


func _field(what: String, secret: bool, text: String = "") -> LineEdit:
	var edit := LineEdit.new()
	edit.placeholder_text = what
	edit.text = text
	edit.secret = secret
	edit.max_length = 200
	edit.custom_minimum_size = Vector2(0.0, 52.0)
	edit.add_theme_font_size_override("font_size", 18)
	edit.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_PASSWORD if secret else LineEdit.KEYBOARD_TYPE_EMAIL_ADDRESS
	edit.context_menu_enabled = not Platform.is_handheld()
	edit.text_submitted.connect(func(_text: String) -> void: _next(edit))
	if not secret:
		add_child(edit)
		return edit
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	add_child(row)
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(edit)
	var look := Button.new()
	look.text = "Show"
	look.focus_mode = Control.FOCUS_NONE
	look.custom_minimum_size = Vector2(76.0, 52.0)
	look.pressed.connect(func() -> void:
		edit.secret = not edit.secret
		look.text = "Show" if edit.secret else "Hide")
	row.add_child(look)
	return edit


## Enter goes to the next one, and from the last it is the button.
func _next(from: LineEdit) -> void:
	var fields: Array[LineEdit] = []
	for one: LineEdit in [_name, _address, _password, _again]:
		if is_instance_valid(one):
			fields.append(one)
	var at := fields.find(from)
	if at + 1 < fields.size():
		fields[at + 1].grab_focus()
	else:
		from.release_focus()
		_main.pressed.emit()


func _button(text: String, icon: String, action: Callable, main: bool = false) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(0.0, 60.0 if main else 52.0)
	button.add_theme_font_size_override("font_size", 21 if main else 17)
	if main:
		UiTheme.primary(button)
	UiTheme.give_icon(button, UiIcons.of(icon), 26 if main else 22)
	UiTheme.hug(button)
	button.pressed.connect(func() -> void:
		if not _busy:
			AudioManager.click()
			action.call())
	add_child(button)
	_buttons.append(button)
	return button


func _tell(text: String, good: bool) -> void:
	_say.text = text
	_say.visible = not text.is_empty()
	_say.add_theme_color_override("font_color", UiTheme.GOOD if good else UiTheme.BAD)
	grew.emit()


func _work(busy: bool, words: String = "") -> void:
	_busy = busy
	for button: Button in _buttons:
		button.disabled = busy
	_main.text = words if busy else _main_words
	if busy:
		_tell("", true)


# ------------------------------------------------------------------- actions

func _on_log_in() -> void:
	_work(true, "One moment...")
	_end(await Account.log_in(_address.text, _password.text))


func _on_register() -> void:
	var odd := Board.look_over(_name.text)
	if not odd.is_empty():
		_tell(odd, false)
		return
	if _password.text != _again.text:
		_tell("The two passwords are not the same.", false)
		return
	_work(true, "One moment...")
	Board.will_be(_name.text)
	_end(await Account.register(_address.text, _password.text))


func _on_name() -> void:
	_work(true, "One moment...")
	_end(await Board.call_him(_name.text))


func _on_off_the_board() -> void:
	_work(true, "One moment...")
	_end(await Board.leave_it())


func _on_forgot() -> void:
	_mail(_address.text)


func _on_change() -> void:
	_mail(Account.email)


func _mail(address: String) -> void:
	_work(true, "One moment...")
	var wrong := await Account.forgot(address)
	_work(false)
	_tell(wrong if not wrong.is_empty()
		else "If that address has an account, a letter is on its way to it. Look among the unwanted mail too.", wrong.is_empty())


func _on_sync() -> void:
	Account.sync(true)


func _on_log_out() -> void:
	_work(true, "One moment...")
	await Account.log_out()
	_end("")


func _on_delete() -> void:
	if _password.text.is_empty():
		_tell("Type your password first.", false)
		return
	_work(true, "One moment...")
	var wrong := await Account.delete_account(_password.text)
	_end(wrong)
	if wrong.is_empty():
		_tell("The account is gone.", true)


func _end(wrong: String) -> void:
	_work(false)
	if wrong.is_empty():
		refresh()
	else:
		_tell(wrong, false)
