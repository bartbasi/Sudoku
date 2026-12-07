extends UiScreen
## The Enter a code screen (GDD 28.3, 28.4 and 32.2, DESIGN_SYSTEM.md 12.8): the
## title row with Back, one text field, the message line and Start, top aligned
## so the field and Start stay above the system keyboard. The field shows the
## code in capitals with a hyphen after the fourth character as it is typed.
## Start asks AppService.check_code: a code with the wrong shape or no puzzle
## shows its message until the next edit; a good code starts the puzzle, or
## asks first when another puzzle is in progress (Keep playing, Back and a tap
## outside change nothing and the code stays). Start does nothing while a puzzle
## is being made. The typed text is cleared when the screen is left. The game
## never reads the clipboard; the system keyboard's own paste is the player's.
## Owner: ui-systems-dev.

const TITLE: String = "Enter a code"
const HINT: String = "Eight letters and digits"
const START_TEXT: String = "Start"
const SHAPE_TEXT: String = "A code has eight letters and digits."
const NO_MATCH_TEXT: String = "That code does not match a puzzle. Check it and try again."
const QUESTION: String = "Start the puzzle with code %s?"

var scroll: ScrollContainer = null
var field: LineEdit = null
var message: MessageLine = null
var start_button: Button = null
var confirm: ConfirmDialog = null

var _asked_text: String = ""
var _formatting: bool = false


## The text of a message for a check_code result, "" for CODE_OK.
static func message_for(status: int) -> String:
	if status == AppService.CODE_SHAPE:
		return SHAPE_TEXT
	if status == AppService.CODE_NO_MATCH:
		return NO_MATCH_TEXT
	return ""


## What the field shows for typed text: spaces and hyphens dropped, capitals,
## and a hyphen after the fourth character.
static func shown_text(typed: String) -> String:
	var clean: String = typed.replace("-", "").replace(" ", "").to_upper()
	if clean.length() > PuzzleCode.LENGTH / 2:
		return clean.substr(0, PuzzleCode.LENGTH / 2) + "-" + clean.substr(PuzzleCode.LENGTH / 2)
	return clean


func build() -> void:
	var s: GameSkin = skin()
	var stack: VBoxContainer = UiKit.vbox(s.space_m)
	column.add_child(stack)
	stack.add_child(UiKit.title_row(TITLE, s.space_s, _on_back_pressed))
	scroll = ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.add_child(scroll)
	var rows: VBoxContainer = UiKit.vbox(s.space_s)
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(rows)

	field = LineEdit.new()
	field.name = "Field"
	field.theme_type_variation = ThemeFactory.CODE_FIELD
	field.placeholder_text = HINT
	field.alignment = HORIZONTAL_ALIGNMENT_CENTER
	field.max_length = MenuSizes.CODE_FIELD_MAX
	field.custom_minimum_size.y = MenuSizes.CODE_FIELD_H
	field.context_menu_enabled = true
	field.text_changed.connect(_on_text_changed)
	field.text_submitted.connect(_on_submitted)
	# Focus sinks the face into its shadow, one shadow offset right and down
	# (12.8): that room is kept, so the whole frame shows inside the scroll area.
	var room: MarginContainer = MarginContainer.new()
	room.name = "FieldRoom"
	room.add_theme_constant_override(&"margin_right", int(ceilf(s.shadow_offset)))
	room.add_theme_constant_override(&"margin_bottom", int(ceilf(s.shadow_offset)))
	room.add_child(field)
	rows.add_child(room)
	message = MessageLine.new()
	message.name = "Message"
	rows.add_child(message)
	start_button = UiKit.button(ThemeFactory.BUTTON_PRIMARY, START_TEXT, MenuSizes.START_H)
	start_button.name = "Start"
	start_button.pressed.connect(start)
	rows.add_child(UiKit.with_shadow_room(start_button, s))

	confirm = ConfirmDialog.new()
	confirm.name = "Confirm"
	confirm.setup(s, "", "Keep playing", "Start new", ThemeFactory.BUTTON_DANGER)
	confirm.confirmed.connect(_on_start_new)
	add_child(confirm)


## The text is cleared when the screen is left.
func _exit_tree() -> void:
	if field != null:
		field.text = ""


func handle_back() -> bool:
	if confirm != null and confirm.is_open():
		confirm.cancel()
		return true
	return false


## Types text into the field as the keyboard would (tests, and the keyboard's
## own text changed signal).
func type_text(typed: String) -> void:
	field.text = typed
	field.caret_column = typed.length()
	_on_text_changed(typed)


## The code as typed, capitals and a hyphen included.
func code_text() -> String:
	return field.text


## Start: checks the code. Nothing happens while a puzzle is being made.
func start() -> void:
	if app == null or app.is_generating():
		return
	var typed: String = field.text
	var status: int = AppService.check_code(typed)
	if status != AppService.CODE_OK:
		message.show_text(message_for(status))
		return
	message.clear()
	if app.has_puzzle_in_progress():
		_asked_text = typed
		var code: String = PuzzleCode.encode(PuzzleCode.decode(typed))
		UiKit.set_text(confirm.body, app.in_progress_text(QUESTION % code))
		confirm.show_dialog()
	else:
		app.start_code(typed)


func _on_submitted(_typed: String) -> void:
	start()


func _on_start_new() -> void:
	var typed: String = _asked_text
	_asked_text = ""
	app.abandon_puzzle()
	app.start_code(typed)


## Every edit takes the message away and puts the text in its shape: capitals,
## no spaces, a hyphen after the fourth character. The caret stays after the
## same letter.
func _on_text_changed(typed: String) -> void:
	message.clear()
	if _formatting:
		return
	var before: int = _significant_before(typed, field.caret_column)
	var shown: String = shown_text(typed)
	if shown == typed:
		return
	_formatting = true
	field.text = shown
	var caret: int = before + (1 if before > PuzzleCode.LENGTH / 2 else 0)
	field.caret_column = mini(caret, shown.length())
	_formatting = false


## How many letters and digits are before the caret.
static func _significant_before(typed: String, caret: int) -> int:
	var count: int = 0
	for i: int in mini(caret, typed.length()):
		var c: String = typed[i]
		if c != "-" and c != " ":
			count += 1
	return count
