extends "res://tests/unit_test.gd"
## Version 1.2 on the menu and record screens (GDD 32.1 to 32.3, 32.5 to 32.7,
## 32.9, 27, 28, 30.3 and 31.4; DESIGN_SYSTEM.md 12.5 and 12.8 to 12.11): the
## rank row on the main menu, level select's two quiet rows, the own puzzle
## entry screen, the code screen, the rank strip and the stars on the Scores
## screen, the progress charts, and the saver line, the saved day mark and the
## stars on the Daily screen. Built with an AppService that is not an autoload.

const Fx := preload("res://tests/save/save_fixtures.gd")
const OwnEntry := preload("res://src/ui/own_entry_screen.gd")
const CodeScr := preload("res://src/ui/code_screen.gd")
const DailyScr := preload("res://src/ui/daily_screen.gd")
const TODAY: String = "2026-12-05"
## A finished grid, and a puzzle with exactly one solution (the classic example).
const GRID: String = "534678912672195348198342567859761423426853791713924856961537284287419635345286179"
const PUZZLE: String = "530070000600195000098000060800060003400803001700020006060000280000419005000080079"

var _dirs: Array[String] = []


func _setup() -> Array:
	var dir: String = Fx.fresh_dir("v12_menus")
	_dirs.append(dir)
	var app: AppService = AppService.new()
	app.save_dir = dir
	app.use_thread = false
	app.date_source = func() -> String: return TODAY
	app.load_all()
	app.settings.first_launch_answered = true
	var host: Control = Control.new()
	host.theme = ThemeFactory.build(app.current_skin())
	host.size = Vector2(360, 800)
	(Engine.get_main_loop() as SceneTree).root.add_child(host)
	app.attach_host(host)
	app.goto(AppService.MAIN_MENU)
	return [app, host]


func _teardown(parts: Array) -> void:
	var app: AppService = parts[0]
	var host: Control = parts[1]
	host.get_parent().remove_child(host)
	host.free()
	app.free()
	for dir: String in _dirs:
		Fx.wipe(dir)
	_dirs.clear()


func _top(app: AppService) -> Control:
	return app.current_screen_node()


func _shown(variation: StringName, text: String) -> String:
	return ThemeFactory.display_text(variation, text)


func _career(points: int, stars: int) -> Career:
	return Career.from_dict({"points": points, "stars": stars})


func _digits(text: String) -> PackedInt32Array:
	var out: PackedInt32Array = PackedInt32Array()
	for i: int in text.length():
		out.append(text.unicode_at(i) - 48)
	return out


## The finished grid with only its first count cells kept.
func _first_digits(count: int) -> PackedInt32Array:
	var out: PackedInt32Array = _digits(GRID)
	for i: int in range(count, Sudoku.CELLS):
		out[i] = 0
	return out


func _tap_cell(screen: Control, cell: int) -> void:
	(screen.get(&"area") as PlayArea).view.cell_pressed.emit(cell)


func _tap_digit(screen: Control, digit: int) -> void:
	(screen.get(&"area") as PlayArea).pad.digit_pressed.emit(digit)


# Main menu: the rank row ----------------------------------------------------------------

func test_the_rank_row_shows_the_rank_and_the_stars() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	app.career = _career(11230, 214)
	app.goto(AppService.MAIN_MENU)
	var menu: Control = _top(app)
	var row: RankRow = menu.get(&"rank_row") as RankRow
	assert_true(row != null, "the menu has a rank row")
	assert_eq(row.rank_part.caption.text, _shown(ThemeFactory.BODY_MUTED, "Rank:"))
	assert_eq(row.rank_part.title.text, _shown(ThemeFactory.RANK_TITLE, "Specialist"))
	assert_eq(RankRow.rank_text(app.career.rank()), "Rank: Specialist")
	assert_eq(row.rank_part.emblem.rank_index, 5, "the emblem of rank 5")
	assert_eq(row.stars_part.count.text, _shown(ThemeFactory.BODY_SMALL, "214 stars"))
	_teardown(parts)


func test_the_rank_row_for_the_first_and_the_top_rank_and_one_star() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	var menu: Control = _top(app)
	var row: RankRow = menu.get(&"rank_row") as RankRow
	assert_eq(row.rank_part.title.text, _shown(ThemeFactory.RANK_TITLE, "Rookie"), "a new player is a Rookie")
	assert_eq(row.stars_part.count.text, "0 stars")
	app.career = _career(100, 1)
	menu.call(&"refresh")
	assert_eq(row.stars_part.count.text, "1 star", "one star is singular")
	app.career = _career(300000, 1000)
	menu.call(&"refresh")
	assert_eq(row.rank_part.title.text, _shown(ThemeFactory.RANK_TITLE, "Grandmaster"))
	assert_eq(row.rank_part.emblem.rank_index, 9)
	assert_eq(row.stars_part.count.text, "1000 stars")
	_teardown(parts)


func test_the_rank_row_is_not_tappable_and_refreshes_when_the_menu_shows_again() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	var menu: Control = _top(app)
	var stack: Array[Control] = [menu.get(&"rank_row") as Control]
	while not stack.is_empty():
		var node: Control = stack.pop_back()
		assert_eq(node.mouse_filter, Control.MOUSE_FILTER_IGNORE, "%s takes no tap" % node.name)
		for child: Node in node.get_children():
			if child is Control:
				stack.append(child as Control)
	app.goto(AppService.RECORDS)
	app.career = _career(2000, 4)
	app.go_back()
	menu = _top(app)
	assert_eq(app.current_screen(), AppService.MAIN_MENU)
	assert_eq((menu.get(&"rank_row") as RankRow).stars_part.count.text, "4 stars", "on_shown refreshes the row")
	_teardown(parts)


func test_the_rank_row_sits_under_the_hero_above_the_buttons() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	var menu: Control = _top(app)
	var brand: Node = (menu.get(&"rank_row") as Node).get_parent()
	assert_eq(String(brand.name), "Brand")
	var order: PackedStringArray = PackedStringArray()
	for child: Node in brand.get_children():
		order.append(child.name)
	assert_true(order.find("Hero") < order.find("RankRow"), "the row is under the hero")
	_teardown(parts)


# Level select ---------------------------------------------------------------------------

func test_level_select_has_two_quiet_rows_under_the_levels() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	app.goto(AppService.LEVEL_SELECT)
	var screen: Control = _top(app)
	var own: Button = screen.get(&"own_button") as Button
	var code: Button = screen.get(&"code_button") as Button
	assert_eq(own.text, _shown(ThemeFactory.BUTTON_SECONDARY, "Your own puzzle"))
	assert_eq(code.text, _shown(ThemeFactory.BUTTON_SECONDARY, "Enter a code"))
	assert_eq(own.theme_type_variation, ThemeFactory.BUTTON_SECONDARY, "quieter than the levels")
	assert_eq(own.get_parent(), code.get_parent(), "the two rows are together")
	var levels: Array = screen.get(&"level_buttons")
	assert_eq(levels.size(), 5)
	assert_eq((levels[0] as Button).theme_type_variation, ThemeFactory.LIST_BUTTON)
	assert_true(own.find_child("Arrow", false, false) != null, "the arrow says it opens a screen")
	_teardown(parts)


func test_the_quiet_rows_open_their_screens_and_back_returns() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	app.goto(AppService.LEVEL_SELECT)
	var screen: Control = _top(app)
	(screen.get(&"own_button") as Button).pressed.emit()
	assert_eq(app.current_screen(), AppService.OWN_ENTRY)
	app.go_back()
	assert_eq(app.current_screen(), AppService.LEVEL_SELECT)
	(screen.get(&"code_button") as Button).pressed.emit()
	assert_eq(app.current_screen(), AppService.CODE)
	app.go_back()
	assert_eq(app.current_screen(), AppService.LEVEL_SELECT)
	app.go_back()
	assert_eq(app.current_screen(), AppService.MAIN_MENU, "Back on level select returns to the main menu")
	_teardown(parts)


func test_a_level_row_still_asks_and_keep_playing_returns_to_the_puzzle() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	app.start_new_puzzle(Levels.BEGINNER)
	var session: GameSession = app.session
	app.goto(AppService.LEVEL_SELECT)
	var screen: Control = _top(app)
	screen.call(&"choose", Levels.HARD)
	var confirm: ConfirmDialog = screen.get(&"confirm") as ConfirmDialog
	assert_true(confirm.is_open())
	assert_eq(confirm.body.text, app.in_progress_text("Start a new Hard puzzle?"))
	confirm.cancel()
	assert_eq(app.session, session, "Keep playing changes nothing")
	assert_eq(app.current_screen(), AppService.PLAY, "and returns to the puzzle (GDD 15.2)")
	_teardown(parts)


# The own puzzle entry screen -----------------------------------------------------------

func _open_entry(app: AppService) -> Control:
	app.goto(AppService.LEVEL_SELECT)
	app.goto(AppService.OWN_ENTRY)
	return _top(app)


func test_the_entry_screen_has_its_words() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	var screen: Control = _open_entry(app)
	var title: Label = screen.find_child("TitleRow", true, false).get_child(1) as Label
	assert_eq(title.text, _shown(ThemeFactory.TITLE, "Your own puzzle"))
	assert_eq((screen.get(&"help_label") as Label).text, "Tap a cell, then a digit. Erase clears a cell.")
	assert_eq((screen.get(&"note_label") as Label).text, "Your own puzzles are for fun. They give no points, stars or scores, because you can type in any digits.")
	assert_eq((screen.get(&"start_button") as Button).text, _shown(ThemeFactory.BUTTON_PRIMARY, "Start"))
	assert_false((screen.get(&"message") as MessageLine).is_showing(), "no message at first")
	assert_false((screen.get(&"area") as PlayArea).view.show_ring, "no candidate ring on the entry board")
	assert_true((screen.get(&"area") as PlayArea).pad.is_entry_mode())
	_teardown(parts)


func test_typed_digits_are_kept_in_the_app_and_come_back() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	var screen: Control = _open_entry(app)
	_tap_cell(screen, 0)
	_tap_digit(screen, 5)
	_tap_cell(screen, 1)
	_tap_digit(screen, 3)
	var entry: EntryController = screen.get(&"entry") as EntryController
	assert_eq(entry.givens()[0], 5)
	assert_eq(app.own_entry, entry.givens(), "app.own_entry follows every change")
	app.go_back()
	assert_eq(app.current_screen(), AppService.LEVEL_SELECT, "Back returns to level select")
	assert_eq(app.own_entry[0], 5, "the digits stay")
	app.goto(AppService.OWN_ENTRY)
	var again: Control = _top(app)
	assert_eq((again.get(&"entry") as EntryController).givens()[1], 3, "the digits are back on the board")
	assert_eq((again.get(&"entry") as EntryController).digit_count(), 2)
	_teardown(parts)


func test_the_five_messages_word_for_word() -> void:
	var fifth: String = "This puzzle is too hard to check. Check your digits, or add more."
	assert_eq(OwnEntry.OWN_MESSAGES[CustomPuzzle.CONFLICT], "Two equal digits share a row, column or box. Fix the marked cells.")
	assert_eq(OwnEntry.message_for(CustomPuzzle.TOO_FEW, 16), "A puzzle needs at least 17 digits. You have 16.")
	assert_eq(OwnEntry.message_for(CustomPuzzle.TOO_FEW, 0), "A puzzle needs at least 17 digits. You have 0.")
	assert_eq(OwnEntry.OWN_MESSAGES[CustomPuzzle.NO_SOLUTION], "This puzzle has no solution. Check your digits.")
	assert_eq(OwnEntry.OWN_MESSAGES[CustomPuzzle.MANY_SOLUTIONS], "This puzzle has more than one solution. Add more digits.")
	assert_eq(OwnEntry.OWN_MESSAGES[CustomPuzzle.TOO_LONG], fifth)
	assert_eq(OwnEntry.OWN_MESSAGES[CustomPuzzle.BAD_INPUT], fifth, "BAD_INPUT uses the fifth message")
	assert_eq(OwnEntry.message_for(99, 0), fifth, "an unknown status too")


func test_start_shows_each_failed_check() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	var screen: Control = _open_entry(app)
	var entry: EntryController = screen.get(&"entry") as EntryController
	var message: MessageLine = screen.get(&"message") as MessageLine
	# Fewer than 17 digits: the screen's own count.
	entry.set_givens(_first_digits(16))
	screen.call(&"start")
	assert_eq(message.text(), "A puzzle needs at least 17 digits. You have 16.")
	# A clash is checked first: two equal digits in a row.
	var clash: PackedInt32Array = _first_digits(3)
	clash[2] = clash[0]
	entry.set_givens(clash)
	screen.call(&"start")
	assert_eq(message.text(), "Two equal digits share a row, column or box. Fix the marked cells.")
	# More than one solution: the grid without its 1s and 2s.
	var many: PackedInt32Array = _digits(GRID)
	for i: int in many.size():
		if many[i] == 1 or many[i] == 2:
			many[i] = 0
	entry.set_givens(many)
	screen.call(&"start")
	assert_eq(message.text(), "This puzzle has more than one solution. Add more digits.")
	# No solution: GDD 27.9 (17 digits; r1c9 can only be 9 but r2c9 holds it).
	var none: PackedInt32Array = PackedInt32Array()
	none.resize(Sudoku.CELLS)
	none.fill(0)
	for c: int in 8:
		none[c] = c + 1
	none[17] = 9
	none[27] = 2
	none[37] = 3
	none[47] = 4
	none[57] = 5
	none[67] = 6
	none[77] = 7
	none[60] = 8
	none[70] = 1
	entry.set_givens(none)
	screen.call(&"start")
	assert_eq(message.text(), "This puzzle has no solution. Check your digits.", "no solution")
	assert_eq(app.current_screen(), AppService.OWN_ENTRY, "a failed check starts nothing")
	assert_eq(entry.digit_count(), 17, "the digits stay")
	_teardown(parts)


func test_the_last_two_messages_show_for_their_statuses_and_go_at_the_next_tap() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	var screen: Control = _open_entry(app)
	var message: MessageLine = screen.get(&"message") as MessageLine
	app.own_checked.emit(CustomPuzzle.TOO_LONG, PackedInt32Array())
	assert_eq(message.text(), "This puzzle is too hard to check. Check your digits, or add more.")
	_tap_cell(screen, 4)
	assert_eq(message.text(), "", "a tap takes the message away")
	app.own_checked.emit(CustomPuzzle.BAD_INPUT, PackedInt32Array())
	assert_eq(message.text(), "This puzzle is too hard to check. Check your digits, or add more.")
	_tap_digit(screen, 7)
	assert_eq(message.text(), "", "a key takes it away too")
	app.own_checked.emit(CustomPuzzle.MANY_SOLUTIONS, PackedInt32Array())
	_tap_cell(screen, 0)
	_tap_digit(screen, 9)
	assert_eq(message.text(), "", "an edit takes it away")
	_teardown(parts)


func test_a_good_puzzle_starts_at_once_when_nothing_is_in_progress() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	var screen: Control = _open_entry(app)
	(screen.get(&"entry") as EntryController).set_givens(_digits(PUZZLE))
	screen.call(&"start")
	assert_true(app.session != null and app.session.is_own(), "an own puzzle is in progress")
	assert_eq(app.current_screen(), AppService.PLAY)
	assert_eq(app.own_entry.size(), 0, "the entry is cleared after a puzzle starts")
	_teardown(parts)


func test_a_good_puzzle_asks_when_another_is_in_progress() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	app.start_new_puzzle(Levels.EASY)
	var old: GameSession = app.session
	var screen: Control = _open_entry(app)
	var entry: EntryController = screen.get(&"entry") as EntryController
	entry.set_givens(_digits(PUZZLE))
	app.own_entry = entry.givens()
	screen.call(&"start")
	var confirm: ConfirmDialog = screen.get(&"confirm") as ConfirmDialog
	assert_true(confirm.is_open(), "the dialog opens")
	assert_eq(confirm.body.text, "Your Easy puzzle is in progress. Start your own puzzle? The current one will count as started, not completed.")
	assert_eq(confirm.cancel_button.text, _shown(ThemeFactory.BUTTON_SECONDARY, "Keep playing"))
	assert_eq(confirm.confirm_button.text, _shown(ThemeFactory.BUTTON_DANGER, "Start new"))
	# Back is Keep playing: the dialog closes, nothing changes, the digits stay.
	app.go_back()
	assert_false(confirm.is_open())
	assert_eq(app.session, old)
	assert_eq(app.current_screen(), AppService.OWN_ENTRY)
	assert_eq(entry.givens(), _digits(PUZZLE), "the digits are on the board")
	assert_eq(app.own_entry, _digits(PUZZLE), "and in the app")
	# A tap outside is Keep playing too.
	screen.call(&"start")
	assert_true(confirm.is_open())
	var tap: InputEventMouseButton = InputEventMouseButton.new()
	tap.button_index = MOUSE_BUTTON_LEFT
	tap.pressed = false
	confirm.call(&"_on_scrim_input", tap)
	assert_false(confirm.is_open())
	assert_eq(app.session, old)
	assert_eq(app.current_screen(), AppService.OWN_ENTRY)
	# Start new abandons the old puzzle and starts the own one.
	screen.call(&"start")
	confirm.confirm_button.pressed.emit()
	assert_true(app.session != null and app.session.is_own() and app.session != old, "the own puzzle replaced it")
	assert_eq(app.current_screen(), AppService.PLAY)
	_teardown(parts)


func test_the_dialog_for_an_own_puzzle_in_progress_says_own() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	var screen: Control = _open_entry(app)
	(screen.get(&"entry") as EntryController).set_givens(_digits(PUZZLE))
	screen.call(&"start")
	assert_true(app.session.is_own())
	var again: Control = _open_entry(app)
	(again.get(&"entry") as EntryController).set_givens(_digits(PUZZLE))
	again.call(&"start")
	assert_eq((again.get(&"confirm") as ConfirmDialog).body.text, "Your own puzzle is in progress. Start your own puzzle? The current one will count as started, not completed.")
	_teardown(parts)


func test_start_does_nothing_while_a_puzzle_is_being_made() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	var screen: Control = _open_entry(app)
	(screen.get(&"entry") as EntryController).set_givens(_first_digits(3))
	app._thread = Thread.new()
	assert_true(app.is_generating())
	screen.call(&"start")
	assert_false((screen.get(&"message") as MessageLine).is_showing())
	assert_eq(app.current_screen(), AppService.OWN_ENTRY)
	app._thread = null
	_teardown(parts)


func test_the_screen_stops_listening_when_it_leaves() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	var screen: Control = _open_entry(app)
	var handler: Callable = Callable(screen, &"_on_checked")
	assert_true(app.own_checked.is_connected(handler))
	app.go_back()
	# This runner never enters the tree, so the screen's exit hook is called by hand.
	screen.call(&"_exit_tree")
	assert_false(app.own_checked.is_connected(handler), "no check reaches a screen that is gone")
	_teardown(parts)


# The code screen -----------------------------------------------------------------------

func _open_code(app: AppService) -> Control:
	app.goto(AppService.LEVEL_SELECT)
	app.goto(AppService.CODE)
	return _top(app)


func _good_code() -> String:
	return PuzzleCode.encode(PuzzleId.make(Levels.EASY, 4242))


func test_the_code_screen_has_its_words() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	var screen: Control = _open_code(app)
	var field: LineEdit = screen.get(&"field") as LineEdit
	assert_eq(field.placeholder_text, "Eight letters and digits")
	assert_eq(field.theme_type_variation, ThemeFactory.CODE_FIELD)
	assert_true(field.custom_minimum_size.y >= 68.0, "the field is 68 dp tall")
	assert_true(field.max_length > PuzzleCode.MAX_INPUT, "a long paste still gets the shape message")
	assert_eq((screen.get(&"start_button") as Button).text, _shown(ThemeFactory.BUTTON_PRIMARY, "Start"))
	var title: Label = screen.find_child("Back", true, false).get_parent().get_child(1) as Label
	assert_eq(title.text, _shown(ThemeFactory.TITLE, "Enter a code"))
	assert_false((screen.get(&"message") as MessageLine).is_showing())
	_teardown(parts)


func test_the_field_shows_capitals_and_a_hyphen_as_typed() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	var screen: Control = _open_code(app)
	var field: LineEdit = screen.get(&"field") as LineEdit
	screen.call(&"type_text", "k7q")
	assert_eq(field.text, "K7Q")
	screen.call(&"type_text", "k7q2")
	assert_eq(field.text, "K7Q2", "no hyphen yet at four")
	screen.call(&"type_text", "k7q29")
	assert_eq(field.text, "K7Q2-9", "the hyphen after the fourth character")
	screen.call(&"type_text", "k7q2-9fxm")
	assert_eq(field.text, "K7Q2-9FXM")
	screen.call(&"type_text", " k7 q2 9fxm ")
	assert_eq(field.text, "K7Q2-9FXM", "spaces are dropped")
	assert_eq(field.caret_column, field.text.length(), "the caret stays at the end")
	assert_eq(CodeScr.shown_text("k7q29fxm"), "K7Q2-9FXM")
	_teardown(parts)


func test_the_two_messages_and_when_they_go() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	var screen: Control = _open_code(app)
	var message: MessageLine = screen.get(&"message") as MessageLine
	screen.call(&"start")
	assert_eq(message.text(), "A code has eight letters and digits.", "empty is the wrong shape")
	screen.call(&"type_text", "k7q")
	assert_false(message.is_showing(), "an edit takes the message away")
	screen.call(&"start")
	assert_eq(message.text(), "A code has eight letters and digits.")
	var bad: String = ""
	for i: int in 400:
		var candidate: String = "%08d" % (i * 7919)
		if AppService.check_code(candidate) == AppService.CODE_NO_MATCH:
			bad = candidate
			break
	assert_ne(bad, "", "found a code that is not a puzzle")
	screen.call(&"type_text", bad)
	screen.call(&"start")
	assert_eq(message.text(), "That code does not match a puzzle. Check it and try again.")
	assert_eq((screen.get(&"field") as LineEdit).text, CodeScr.shown_text(bad), "the typed text stays")
	assert_eq(app.current_screen(), AppService.CODE)
	screen.call(&"type_text", "x")
	assert_false(message.is_showing())
	_teardown(parts)


func test_a_long_paste_gets_the_shape_message() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	var screen: Control = _open_code(app)
	screen.call(&"type_text", "A".repeat(80))
	screen.call(&"start")
	assert_eq((screen.get(&"message") as MessageLine).text(), "A code has eight letters and digits.")
	_teardown(parts)


func test_a_good_code_starts_the_puzzle_with_no_dialog_when_nothing_is_in_progress() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	var screen: Control = _open_code(app)
	screen.call(&"type_text", _good_code().to_lower())
	screen.call(&"start")
	assert_true(app.session != null, "a puzzle started")
	assert_eq(app.session.level, Levels.EASY)
	assert_eq(app.current_screen(), AppService.PLAY)
	_teardown(parts)


func test_a_good_code_asks_when_a_puzzle_is_in_progress() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	app.start_new_puzzle(Levels.HARD)
	var old: GameSession = app.session
	var screen: Control = _open_code(app)
	var code: String = _good_code()
	screen.call(&"type_text", code.to_lower())
	screen.call(&"start")
	var confirm: ConfirmDialog = screen.get(&"confirm") as ConfirmDialog
	assert_true(confirm.is_open())
	assert_eq(confirm.body.text, "Your Hard puzzle is in progress. Start the puzzle with code %s? The current one will count as started, not completed." % code)
	app.go_back()
	assert_false(confirm.is_open(), "Back closes the dialog")
	assert_eq(app.session, old, "Back changes nothing")
	assert_eq(app.current_screen(), AppService.CODE, "the player stays on the code screen")
	assert_eq((screen.get(&"field") as LineEdit).text, code, "with the code typed")
	screen.call(&"start")
	confirm.confirm_button.pressed.emit()
	assert_true(app.session != old and app.session.level == Levels.EASY, "Start new started the code puzzle")
	_teardown(parts)


func test_start_does_nothing_while_generating_and_the_text_goes_with_the_screen() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	var screen: Control = _open_code(app)
	screen.call(&"type_text", "k7q2")
	app._thread = Thread.new()
	screen.call(&"start")
	assert_false((screen.get(&"message") as MessageLine).is_showing(), "Start does nothing while a puzzle is made")
	app._thread = null
	var field: LineEdit = screen.get(&"field") as LineEdit
	app.go_back()
	assert_eq(app.current_screen(), AppService.LEVEL_SELECT)
	screen.call(&"_exit_tree")
	assert_eq(field.text, "", "the text is cleared when the screen is left")
	app.goto(AppService.CODE)
	assert_eq((_top(app).get(&"field") as LineEdit).text, "", "a new visit starts empty")
	_teardown(parts)


# The rank strip and the stars on Scores ------------------------------------------------

func _records(app: AppService, payload: Variant = null) -> UiScreen:
	app.goto(AppService.RECORDS, payload)
	return app.current_screen_node() as UiScreen


func test_the_rank_strip_for_a_few_ranks() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	app.career = _career(11230, 214)
	var screen: UiScreen = _records(app)
	var strip: RankStrip = screen.get(&"rank_strip") as RankStrip
	assert_eq(strip.rank_part.title.text, _shown(ThemeFactory.RANK_TITLE, "Specialist"))
	assert_eq(strip.stars_part.count.text, "214 stars")
	assert_eq(strip.points_line.text, "Rank points 21930. 18070 more for Veteran.", "GDD 32.5 example")
	app.career = _career(0, 0)
	screen.call(&"refresh")
	assert_eq(strip.points_line.text, "Rank points 0. 500 more for Apprentice.")
	assert_eq(strip.stars_part.count.text, "0 stars")
	app.career = _career(100, 1)
	screen.call(&"refresh")
	assert_eq(strip.stars_part.count.text, "1 star")
	assert_eq(strip.points_line.text, "Rank points 150. 350 more for Apprentice.")
	app.career = _career(300000, 12)
	screen.call(&"refresh")
	assert_eq(strip.points_line.text, "Rank points 300600. Top rank reached.", "plain digits at the top rank")
	assert_eq(strip.rank_part.title.text, _shown(ThemeFactory.RANK_TITLE, "Grandmaster"))
	_teardown(parts)


func test_the_strip_is_in_the_layout_on_every_tab() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	for tab: StringName in [&"scores", &"stats", &"trophies"]:
		var screen: UiScreen = _records(app, tab)
		var strip: RankStrip = screen.get(&"rank_strip") as RankStrip
		assert_true(strip.visible and (screen.get(&"layout") as Control).visible, "the strip shows on %s" % tab)
		assert_eq(strip.get_parent(), screen.get(&"layout"))
		app.go_back()
	_teardown(parts)


func test_the_strip_follows_the_career_when_records_change() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	var screen: UiScreen = _records(app)
	app.career = _career(500, 0)
	app.records_changed.emit()
	assert_eq((screen.get(&"rank_strip") as RankStrip).points_line.text, "Rank points 500. 1500 more for Puzzler.")
	_teardown(parts)


func test_top_10_rows_have_their_stars() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	var cases: Array = [[Levels.HARD, 0, 3], [Levels.HARD, 2, 2], [Levels.EASY, 4, 1]]
	for item: Variant in cases:
		var c: Array = item as Array
		var entry: ScoreEntry = ScoreEntry.new()
		entry.level = c[0]
		entry.hints = c[1]
		entry.seconds = Stars.limit_seconds(c[0]) if c[1] == 0 else Stars.limit_seconds(c[0]) + 100
		entry.score = Scoring.points(c[0]) - int(c[1]) * Scoring.hint_cost(c[0])
		entry.date = "2026-12-02"
		app.scoreboard.add(entry)
	var top: ScoresTopBody = _records(app).get(&"top_body") as ScoresTopBody
	assert_eq(top.rows.size(), 3)
	var found: Array[int] = []
	for info: Dictionary in top.rows:
		var stars: StarRow = info["stars"] as StarRow
		assert_true(stars != null and not stars.large, "a small star row")
		found.append(stars.filled)
	found.sort()
	assert_eq(found, [1, 2, 3] as Array[int], "three, two and one star")
	_teardown(parts)


# The Stats tab ------------------------------------------------------------------------

func test_chart_captions_for_none_one_and_many() -> void:
	assert_eq(StatsBody.chart_caption(PackedInt32Array()), "No solved puzzles yet.")
	assert_eq(StatsBody.chart_caption(PackedInt32Array([75])), "One solved puzzle: 1:15.")
	assert_eq(StatsBody.chart_caption(PackedInt32Array([540, 480, 510, 401, 300])), "Last 5 solved. Fastest 5:00. Newest 5:00.", "AT-155")
	assert_eq(StatsBody.chart_caption(PackedInt32Array([3725, 895, 62])), "Last 3 solved. Fastest 1:02. Newest 1:02.")
	assert_eq(StatsBody.chart_caption(PackedInt32Array([895, 3725])), "Last 2 solved. Fastest 14:55. Newest 1:02:05.", "an hour reads h:mm:ss")


func test_the_stats_tab_has_five_chart_cards_under_the_stats() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	for t: int in [540, 480, 510, 401, 300]:
		app.history.add(Levels.EASY, t)
	app.history.add(Levels.HARD, 1000)
	var screen: UiScreen = _records(app, &"stats")
	var body: StatsBody = screen.get(&"stats_body") as StatsBody
	assert_eq(body.progress_heading.text, _shown(ThemeFactory.HEADING, "Progress"))
	assert_eq(body.charts.size(), 5)
	assert_eq(body.chart_captions[Levels.BEGINNER].text, "No solved puzzles yet.")
	assert_false(body.charts[Levels.BEGINNER].visible, "no chart without results")
	assert_eq(body.chart_captions[Levels.EASY].text, "Last 5 solved. Fastest 5:00. Newest 5:00.")
	assert_true(body.charts[Levels.EASY].visible)
	assert_eq(body.charts[Levels.EASY].times(), PackedInt32Array([540, 480, 510, 401, 300]))
	assert_eq(body.chart_captions[Levels.HARD].text, "One solved puzzle: 16:40.")
	assert_true(body.charts[Levels.HARD].visible)
	assert_eq(body.chart_captions[Levels.EXPERT].text, "No solved puzzles yet.")
	var heading_at: int = body.progress_heading.get_index()
	var lessons_at: int = body.find_child("Lessons", true, false).get_index()
	assert_true(heading_at > lessons_at, "the heading is under the stats")
	assert_eq(body.lessons_value.text, _shown(ThemeFactory.VALUE, "0 of 8"), "lessons read of 8")
	_teardown(parts)


func test_charts_follow_the_history_when_it_changes() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	var screen: UiScreen = _records(app, &"stats")
	var body: StatsBody = screen.get(&"stats_body") as StatsBody
	assert_false(body.charts[Levels.MEDIUM].visible)
	app.history.add(Levels.MEDIUM, 125)
	app.records_changed.emit()
	assert_true(body.charts[Levels.MEDIUM].visible)
	assert_eq(body.chart_captions[Levels.MEDIUM].text, "One solved puzzle: 2:05.")
	app.reset_stats()
	app.stats_changed.emit()
	assert_false(body.charts[Levels.MEDIUM].visible, "Reset stats empties the charts")
	_teardown(parts)


# The Daily screen ----------------------------------------------------------------------

func _solved_days(app: AppService, dates: Array[String]) -> void:
	for date: String in dates:
		app.daily.record(date, Levels.BEGINNER, 300, 400, date)


func _open_daily(app: AppService) -> UiScreen:
	app.goto(AppService.DAILY)
	return app.current_screen_node() as UiScreen


func test_the_saver_line_ready() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	var screen: UiScreen = _open_daily(app)
	assert_eq(app.daily.saver_state(TODAY), DailyLog.SAVER_READY)
	var line: Label = screen.get(&"saver_label") as Label
	assert_eq(line.text, "Streak saver: ready")
	assert_eq(line.theme_type_variation, ThemeFactory.BODY_MUTED, "ready is quiet")
	assert_eq((screen.get(&"saver_icon") as IconView).icon, Icons.SHIELD)
	_teardown(parts)


func test_the_saver_line_waiting() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	# 1 to 3 Dec solved on time, the 4th missed, today 5 Dec still open: the 4th is saved.
	_solved_days(app, ["2026-12-01", "2026-12-02", "2026-12-03"])
	assert_eq(app.daily.saver_state(TODAY), DailyLog.SAVER_WAITING, "set up a saved yesterday")
	var screen: UiScreen = _open_daily(app)
	var line: Label = screen.get(&"saver_label") as Label
	assert_eq(line.text, "Yesterday was saved. Solve a puzzle today to keep your streak.")
	assert_eq(line.theme_type_variation, ThemeFactory.BODY_SMALL, "waiting is in the text color")
	_teardown(parts)


func test_the_saver_line_recharging_and_one_more_day() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	_solved_days(app, ["2026-12-01", "2026-12-02", "2026-12-03", "2026-12-05", "2026-12-06", "2026-12-07"])
	var today: Array[String] = ["2026-12-08"]
	app.date_source = func() -> String: return today[0]
	assert_eq(app.daily.saver_state(today[0]), DailyLog.SAVER_RECHARGING)
	var left: int = app.daily.saver_days_left(today[0])
	var screen: UiScreen = _open_daily(app)
	assert_eq((screen.get(&"saver_label") as Label).text, "Streak saver: back after %d more days" % left)
	assert_true(left > 1)
	# Solving on until one day is left.
	_solved_days(app, ["2026-12-08", "2026-12-09"])
	today[0] = "2026-12-10"
	screen.call(&"refresh")
	assert_eq(app.daily.saver_days_left(today[0]), 1)
	assert_eq((screen.get(&"saver_label") as Label).text, "Streak saver: back after 1 more day", "one is singular")
	assert_eq(DailyScr.saver_text(DailyLog.SAVER_RECHARGING, 5), "Streak saver: back after 5 more days")
	_teardown(parts)


func test_the_saved_mark_is_on_the_right_day_cell() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	_solved_days(app, ["2026-12-01", "2026-12-02", "2026-12-03"])
	var screen: UiScreen = _open_daily(app)
	var grid: MonthGrid = screen.get(&"grid") as MonthGrid
	assert_true(app.daily.is_saved_day("2026-12-04", TODAY))
	var saved: MonthDayCell = grid.cell_of("2026-12-04")
	assert_true(saved.has_saved_mark(), "the saved day shows the shield")
	assert_false(saved.has_glyph(), "and no done mark, it was not solved")
	assert_eq(saved.state, MonthDayCell.PAST, "the plain past face")
	assert_false(grid.cell_of("2026-12-03").has_saved_mark(), "a solved day is not saved")
	assert_true(grid.cell_of("2026-12-03").has_glyph())
	assert_false(grid.cell_of("2026-12-05").has_saved_mark(), "today has none")
	assert_false(grid.cell_of("2026-12-10").has_saved_mark(), "a future day never has one")
	# Solved late: both marks.
	app.daily.record("2026-12-04", Levels.EASY, 600, 300, TODAY)
	screen.call(&"refresh")
	var late: MonthDayCell = grid.cell_of("2026-12-04")
	assert_true(app.daily.is_saved_day("2026-12-04", TODAY), "still a saved day")
	assert_true(late.has_saved_mark() and late.has_glyph(), "a saved day solved late shows both marks")
	assert_eq(late.glyph_icon(), Icons.CHECK)
	_teardown(parts)


func test_solved_rows_show_their_stars() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	var level: int = Levels.EASY
	var seconds: int = Stars.limit_seconds(level)
	var points: int = Scoring.points(level) + Scoring.time_bonus(level, seconds)
	app.daily.record(TODAY, level, seconds, points, TODAY)
	var screen: UiScreen = _open_daily(app)
	var stars: Array = screen.get(&"row_stars")
	assert_eq(stars.size(), 5)
	var easy: StarRow = stars[level] as StarRow
	assert_true(easy.visible, "a solved row shows stars")
	assert_eq(easy.filled, Stars.for_daily(level, seconds, points))
	assert_eq(easy.filled, 3, "no hint and the limit time is three stars")
	assert_false(easy.large, "the small group")
	for other: int in [0, 2, 3, 4]:
		assert_false((stars[other] as StarRow).visible, "an unsolved row shows none")
	var captions: Array = screen.get(&"captions")
	assert_eq((captions[level] as Label).text, _shown(ThemeFactory.BODY_SMALL, "Solved: %d points, %s" % [points, UiKit.format_time(seconds)]))
	_teardown(parts)
