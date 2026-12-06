extends "res://tests/unit_test.gd"
## The play side screens of version 1.2 (GDD 25 to 29 and 32.8 to 32.9,
## DESIGN_SYSTEM.md 12.3, 12.6, 12.7, 12.8 and 12.12): the play screen with its
## mistake marks, Show timer and own puzzle header, hints for an own puzzle, the
## third mistake and the Puzzle over screen, the pause menu with the Mistakes line
## and the code block, Copy and Copied, the completion screen's stars, Rank up,
## Mistakes line, code block and own puzzle short form, and the two new Settings
## rows. Built with an AppService that is not an autoload, with recorders for the
## browser and the clipboard.

const Fx := preload("res://tests/save/save_fixtures.gd")
const DataCheck := preload("res://src/core/data_check.gd")
const TODAY: String = "2026-12-02"

var _dirs: Array[String] = []
var _clipboard: PackedStringArray = PackedStringArray()
var _links: PackedStringArray = PackedStringArray()


func _app(strict: bool = false) -> AppService:
	var dir: String = Fx.fresh_dir("v12_play")
	_dirs.append(dir)
	var app: AppService = AppService.new()
	app.save_dir = dir
	app.use_thread = false
	app.date_source = func() -> String: return TODAY
	app.clipboard_setter = func(text: String) -> void: _clipboard.append(text)
	app.link_opener = func(url: String) -> void: _links.append(url)
	app.load_all()
	app.settings.first_launch_answered = true
	app.settings.strict_mode = strict
	return app


## [app, host] with a new puzzle of level showing in a 360 by 800 host.
func _setup(strict: bool = false, level: int = Levels.EASY) -> Array:
	var app: AppService = _app(strict)
	var host: Control = _host(app)
	app.attach_host(host)
	app.start_new_puzzle(level)
	return [app, host]


func _host(app: AppService) -> Control:
	var host: Control = Control.new()
	host.theme = ThemeFactory.build(app.current_skin())
	host.size = Vector2(360, 800)
	(Engine.get_main_loop() as SceneTree).root.add_child(host)
	return host


func _teardown(parts: Array) -> void:
	var host: Control = parts[1]
	host.get_parent().remove_child(host)
	host.free()
	(parts[0] as AppService).free()
	for dir: String in _dirs:
		Fx.wipe(dir)
	_dirs.clear()
	_clipboard.clear()
	_links.clear()


func _top(app: AppService) -> Control:
	return app.current_screen_node()


func _wrong_digit(session: GameSession, cell: int) -> int:
	return session.solution[cell] % 9 + 1


func _make_mistakes(session: GameSession, count: int) -> void:
	var made: int = 0
	for cell: int in Sudoku.CELLS:
		if made >= count:
			return
		if session.board.digits[cell] == 0:
			session.select(cell)
			session.press_digit(_wrong_digit(session, cell))
			made += 1


## An own puzzle of grade, made from a real puzzle's givens.
func _own_session(grade: int, strict: bool = false) -> GameSession:
	var puzzle: Puzzle = PuzzleSource.get_puzzle(Levels.BEGINNER, 7)
	var id: String = "c" + DataCheck.ints_to_text(puzzle.givens)
	return GameSession.create_own(id, grade, puzzle.givens, puzzle.solution, false, strict)


## Opens the play screen on a session the test made itself.
func _play_on(app: AppService, session: GameSession) -> Control:
	app.session = session
	app.goto(AppService.PLAY)
	return _top(app)


func _label_texts(node: Node) -> PackedStringArray:
	var texts: PackedStringArray = PackedStringArray()
	for child: Node in node.get_children():
		if child is Label:
			texts.append((child as Label).text)
		texts.append_array(_label_texts(child))
	return texts


func _result(level: int = Levels.HARD) -> CompletionResult:
	var result: CompletionResult = CompletionResult.new()
	result.level = level
	result.seconds = 1350
	result.points_after_hints = 420
	result.time_bonus = 175
	result.final_score = 595
	result.hints_used = 2
	result.stars = 2
	result.code = PuzzleCode.encode(PuzzleId.make(level, 12345))
	return result


# The play screen: marks, timer, score and sticker -------------------------------------------

func test_the_marks_show_only_in_a_strict_puzzle_and_follow_the_mistakes() -> void:
	var parts: Array = _setup(false)
	var app: AppService = parts[0]
	var screen: Control = _top(app)
	assert_false((screen.get(&"mistake_marks") as Control).visible, "an ordinary puzzle shows no marks")
	_teardown(parts)
	parts = _setup(true)
	app = parts[0]
	screen = _top(app)
	var marks: MistakeMarks = screen.get(&"mistake_marks") as MistakeMarks
	assert_true(marks.visible, "a strict puzzle shows its three marks")
	assert_eq(marks.count, 0)
	_make_mistakes(app.session, 1)
	assert_eq(marks.count, 1, "mistakes_changed fills the first mark")
	_make_mistakes(app.session, 1)
	assert_eq(marks.count, 2)
	assert_eq(marks.get_parent(), screen, "the marks sit in the screen's band, never in the HUD")
	assert_eq(marks.mouse_filter, Control.MOUSE_FILTER_IGNORE, "never tappable")
	_teardown(parts)


func test_a_resumed_strict_puzzle_comes_back_with_its_marks_filled() -> void:
	var parts: Array = _setup(true)
	var app: AppService = parts[0]
	_make_mistakes(app.session, 2)
	app.go_back()
	app.goto(AppService.MAIN_MENU)
	app.play_now()
	var marks: MistakeMarks = _top(app).get(&"mistake_marks") as MistakeMarks
	assert_eq(app.current_screen(), AppService.PLAY)
	assert_eq(marks.count, 2)
	_teardown(parts)


func test_show_timer_empties_the_time_place_at_once_and_keeps_its_geometry() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	var hud: PlayHud = _top(app).get(&"hud") as PlayHud
	assert_true(hud.is_time_visible())
	assert_eq(hud.time_block.modulate.a, 1.0)
	var width: float = hud.time_block.custom_minimum_size.x
	app.set_show_timer(false)
	assert_false(hud.is_time_visible(), "applies on settings_changed")
	assert_eq(hud.time_block.modulate.a, 0.0, "the time is not drawn")
	assert_true(hud.time_block.visible, "but the block stays in the row")
	assert_eq(hud.time_block.get_parent(), hud)
	assert_eq(hud.time_block.custom_minimum_size.x, width, "so nothing moves")
	assert_eq(hud.time_block.mouse_filter, Control.MOUSE_FILTER_IGNORE)
	app.set_show_timer(true)
	assert_true(hud.is_time_visible())
	assert_eq(hud.time_block.modulate.a, 1.0)
	_teardown(parts)


func test_the_timer_still_runs_with_the_time_hidden() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	app.set_show_timer(false)
	var screen: Control = _top(app)
	screen.call(&"_process", 3.0)
	assert_eq(app.session.elapsed_seconds(), 3)
	_teardown(parts)


func test_the_level_sticker_reads_the_level_daily_and_own() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	# The label is the only Label in the sticker, with or without an icon beside it.
	var text: Callable = func(screen: Control) -> String: return _label_texts(screen.get(&"level_sticker") as Control)[0]
	assert_eq(text.call(_top(app)), ThemeFactory.display_text(ThemeFactory.STICKER_LABEL, "Easy"))
	app.abandon_puzzle()
	app.start_daily(TODAY, Levels.HARD)
	var daily_labels: PackedStringArray = _label_texts(_top(app).get(&"level_sticker") as Control)
	assert_eq(daily_labels[0], ThemeFactory.display_text(ThemeFactory.CELEBRATE_STICKER_LABEL, "Daily Hard"))
	for grade: int in [Levels.HARD, Levels.BEYOND]:
		app.abandon_puzzle()
		var screen: Control = _play_on(app, _own_session(grade))
		var expected: String = "Own %s" % Levels.grade_tag(grade)
		assert_eq(text.call(screen), ThemeFactory.display_text(ThemeFactory.STICKER_LABEL, expected))
		var icons: Array[Node] = (screen.get(&"level_sticker") as Control).find_children("*", "IconView", true, false)
		assert_eq(icons.size(), 1, "the pencil of an own puzzle (12.9)")
		assert_eq((icons[0] as IconView).icon, Icons.MODE_PLACE)
	assert_eq(Levels.grade_tag(Levels.BEYOND), "Beyond")
	_teardown(parts)


func test_an_own_puzzle_has_no_score_place_and_free_hints() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	app.abandon_puzzle()
	var session: GameSession = _own_session(Levels.EASY)
	var screen: Control = _play_on(app, session)
	var hud: PlayHud = screen.get(&"hud") as PlayHud
	assert_false(hud.is_score_visible(), "the score place is empty")
	assert_eq(hud.score_block.modulate.a, 0.0)
	assert_true(hud.score_block.visible, "its room stays, so Hint and Pause do not move")
	assert_true(hud.is_time_visible(), "an own puzzle is timed")
	assert_eq(hud.hint_button.text, ThemeFactory.display_text(ThemeFactory.HINT_BUTTON, "Hint"), "no price under the word")
	for i: int in 3:
		assert_false(hud.hint_button.disabled, "never disabled by a score")
		screen.call(&"buy_hint")
		assert_eq(session.hints_bought, i + 1)
		assert_eq(session.score(), 0)
		session.close_hint()
	_teardown(parts)


func test_an_own_hint_with_no_step_says_so_and_marks_nothing() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	app.abandon_puzzle()
	var session: GameSession = _own_session(Levels.BEYOND)
	# Every cell holds its solution digit but the puzzle is not marked complete:
	# the solver finds no step, which is what a beyond Expert puzzle does at its end.
	for cell: int in Sudoku.CELLS:
		session.board.digits[cell] = session.solution[cell]
	var screen: Control = _play_on(app, session)
	screen.call(&"buy_hint")
	assert_true(session.hint != null)
	assert_eq(session.hint.technique, &"none")
	assert_eq(session.hint.text, "There is no simple step here. This puzzle needs a technique beyond Expert.")
	assert_eq(session.hint.targets.size(), 0, "no cell")
	var panel: HintPanel = screen.get(&"hint_panel") as HintPanel
	assert_true(panel.visible)
	assert_false(panel.tag_panel.visible, "no technique name")
	assert_eq(panel.text_label.text, "There is no simple step here. This puzzle needs a technique beyond Expert.")
	assert_eq(session.hints_bought, 1)
	assert_eq(session.score(), 0)
	_teardown(parts)


func test_an_ordinary_puzzle_still_gets_the_fallback_and_the_price() -> void:
	var parts: Array = _setup(false, Levels.BEGINNER)
	var app: AppService = parts[0]
	var hud: PlayHud = _top(app).get(&"hud") as PlayHud
	assert_eq(hud.hint_button.text, ThemeFactory.display_text(ThemeFactory.HINT_BUTTON, "Hint\n−20"))
	assert_true(hud.is_score_visible())
	_top(app).call(&"buy_hint")
	assert_eq(app.session.hints_bought, 1)
	assert_eq(app.session.score(), 80)
	_teardown(parts)


# Redo and the held digit ---------------------------------------------------------------

func test_redo_and_the_held_digit_work_on_the_real_play_screen() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	var screen: Control = _top(app)
	var area: PlayArea = screen.get(&"play_area") as PlayArea
	var cell: int = Fx.empty_cells(app.session)[0]
	var digit: int = app.session.solution[cell]
	area.controller.handle(BoardAction.create(BoardAction.Kind.CELL, cell))
	area.controller.handle(BoardAction.create(BoardAction.Kind.PAD, -1, digit))
	assert_eq(app.session.board.digits[cell], digit)
	assert_false(area.pad.is_redo_enabled(), "nothing to redo yet")
	area.controller.handle(BoardAction.create(BoardAction.Kind.UNDO))
	assert_eq(app.session.board.digits[cell], 0)
	assert_true(area.pad.is_redo_enabled())
	area.controller.handle(BoardAction.create(BoardAction.Kind.REDO))
	assert_eq(app.session.board.digits[cell], digit, "Redo puts the digit back")
	# Hold a digit with nothing selected: it survives the pause menu and Settings.
	app.session.clear_selection()
	area.controller.handle(BoardAction.create(BoardAction.Kind.PAD, -1, 4))
	assert_eq(area.controller.held_digit(), 4)
	assert_eq(area.pad.held(), 4)
	screen.call(&"show_pause")
	screen.call(&"resume")
	assert_eq(area.controller.held_digit(), 4, "the pause menu keeps the hold")
	_teardown(parts)


func test_leaving_the_play_screen_lets_go_of_a_held_digit() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	var area: PlayArea = _top(app).get(&"play_area") as PlayArea
	area.controller.handle(BoardAction.create(BoardAction.Kind.PAD, -1, 6))
	assert_eq(area.controller.held_digit(), 6)
	app.goto(AppService.MAIN_MENU)
	app.play_now()
	var fresh: PlayArea = _top(app).get(&"play_area") as PlayArea
	assert_ne(fresh, area)
	assert_eq(fresh.controller.held_digit(), 0, "a new play screen holds nothing")
	assert_eq(fresh.pad.held(), 0)
	_teardown(parts)


# The third mistake and the Puzzle over screen --------------------------------------------

func test_the_third_mistake_opens_puzzle_over_after_the_wait() -> void:
	var parts: Array = _setup(true)
	var app: AppService = parts[0]
	var screen: Control = _top(app)
	var id: String = app.session.puzzle_id
	_make_mistakes(app.session, 3)
	assert_true(app.has_over_puzzle(), "App deleted the save and kept the session")
	assert_eq(app.current_screen(), AppService.PLAY, "the wrong digit and the third mark show first")
	assert_eq((screen.get(&"mistake_marks") as MistakeMarks).count, 3)
	assert_eq(Motion.PUZZLE_OVER_WAIT, 0.24)
	assert_true((screen.get(&"hud") as PlayHud).hint_button.disabled, "Hint is off when the puzzle is over")
	var before: int = (screen.get(&"session") as GameSession).elapsed_seconds()
	screen.call(&"_process", 5.0)
	assert_eq((screen.get(&"session") as GameSession).elapsed_seconds(), before, "the timer stopped")
	assert_true(screen.call(&"handle_back"), "Back does nothing while the screen is on its way")
	assert_false((screen.get(&"pause_menu") as PauseMenu).is_open())
	screen.call(&"open_puzzle_over")
	assert_eq(app.current_screen(), AppService.PUZZLE_OVER)
	assert_false(app.has_puzzle_in_progress())
	app.go_back()
	assert_eq(app.current_screen(), AppService.MAIN_MENU, "Back on Puzzle over opens the main menu")
	assert_false((_top(app).get(&"continue_button") as Button).visible, "no Continue")
	assert_ne(id, "")
	_teardown(parts)


func test_puzzle_over_has_its_words_and_no_coffee() -> void:
	var parts: Array = _setup(true)
	var app: AppService = parts[0]
	_make_mistakes(app.session, 3)
	_top(app).call(&"open_puzzle_over")
	var screen: Control = _top(app)
	var texts: PackedStringArray = _label_texts(screen)
	assert_true(texts.has(ThemeFactory.display_text(ThemeFactory.TITLE, "Puzzle over")))
	assert_true(texts.has("You made three mistakes. This puzzle is over."))
	assert_eq((screen.get(&"try_button") as Button).text, ThemeFactory.display_text(ThemeFactory.BUTTON_PRIMARY, "Try again"))
	assert_eq((screen.get(&"new_button") as Button).text, ThemeFactory.display_text(ThemeFactory.BUTTON_SECONDARY, "New puzzle"))
	assert_eq((screen.get(&"try_button") as Button).theme_type_variation, ThemeFactory.BUTTON_PRIMARY, "Try again is the main button")
	assert_null_node(screen.find_child("CoffeeButton", true, false), "no Buy me a coffee")
	var marks: MistakeMarks = screen.get(&"marks") as MistakeMarks
	assert_true(marks.large, "the large marks")
	assert_eq(marks.count, 3, "all three filled")
	_teardown(parts)


func assert_null_node(node: Node, message: String) -> void:
	assert_true(node == null, message)


func test_try_again_starts_the_same_puzzle_and_new_puzzle_opens_level_select() -> void:
	var parts: Array = _setup(true, Levels.MEDIUM)
	var app: AppService = parts[0]
	var id: String = app.session.puzzle_id
	_make_mistakes(app.session, 3)
	_top(app).call(&"open_puzzle_over")
	var screen: Control = _top(app)
	(screen.get(&"new_button") as Button).pressed.emit()
	assert_eq(app.current_screen(), AppService.LEVEL_SELECT)
	app.go_back()
	assert_eq(app.current_screen(), AppService.PUZZLE_OVER, "Back from level select returns to Puzzle over")
	assert_true(app.has_over_puzzle(), "Try again is still possible")
	(_top(app).get(&"try_button") as Button).pressed.emit()
	assert_eq(app.current_screen(), AppService.PLAY)
	assert_eq(app.session.puzzle_id, id, "the same puzzle")
	assert_true(app.session.strict)
	assert_eq(app.session.mistakes, 0, "from the start")
	assert_eq((_top(app).get(&"mistake_marks") as MistakeMarks).count, 0)
	_teardown(parts)


func test_puzzle_over_is_not_opened_when_the_play_screen_was_left() -> void:
	var parts: Array = _setup(true)
	var app: AppService = parts[0]
	var screen: Control = _top(app)
	_make_mistakes(app.session, 3)
	app.goto(AppService.MAIN_MENU)
	screen.call(&"open_puzzle_over")
	assert_eq(app.current_screen(), AppService.MAIN_MENU, "a late timer does not pull the player back")
	_teardown(parts)


# The pause menu ----------------------------------------------------------------------------

func test_the_pause_menu_shows_mistakes_code_and_copies_the_sentence() -> void:
	var parts: Array = _setup(true, Levels.EASY)
	var app: AppService = parts[0]
	var screen: Control = _top(app)
	_make_mistakes(app.session, 1)
	screen.call(&"show_pause")
	var pause: PauseMenu = screen.get(&"pause_menu") as PauseMenu
	assert_true(pause.mistakes_row.visible)
	assert_eq(pause.mistakes_label.text, "Mistakes: 1 of 3")
	assert_eq(pause.mistake_marks.count, 1)
	assert_true(pause.code_block.visible)
	var code: String = PuzzleCode.encode(app.session.puzzle_id)
	assert_ne(code, "")
	assert_eq(pause.code_block.code_label.code(), code)
	assert_eq(pause.code_block.caption.text, ThemeFactory.display_text(ThemeFactory.CAPTION, "Puzzle code"))
	assert_eq(pause.code_block.friend_line, null, "no line in the pause menu")
	pause.code_block.copy_button.pressed.emit()
	assert_eq(_clipboard.size(), 1)
	assert_eq(_clipboard[0], "Try this Easy Sudoku puzzle. Play it with code %s." % code)
	assert_true(pause.code_block.copy_button.is_copied())
	assert_eq(pause.code_block.copy_button.text, ThemeFactory.display_text(ThemeFactory.BUTTON_COPIED, "Copied"))
	assert_true(_links.is_empty(), "Copy opens nothing")
	_teardown(parts)


func test_the_pause_menu_has_no_mistakes_line_in_an_ordinary_puzzle() -> void:
	var parts: Array = _setup(false)
	var app: AppService = parts[0]
	var screen: Control = _top(app)
	screen.call(&"show_pause")
	var pause: PauseMenu = screen.get(&"pause_menu") as PauseMenu
	assert_false(pause.mistakes_row.visible)
	assert_true(pause.code_block.visible)
	assert_true(pause.time_label.visible)
	_teardown(parts)


func test_the_pause_menu_hides_the_time_when_show_timer_is_off_even_while_open() -> void:
	var parts: Array = _setup(false)
	var app: AppService = parts[0]
	var screen: Control = _top(app)
	screen.call(&"show_pause")
	var pause: PauseMenu = screen.get(&"pause_menu") as PauseMenu
	assert_true(pause.time_label.visible)
	app.set_show_timer(false)
	assert_false(pause.time_label.visible, "applies at once from the pause menu")
	pause.close()
	screen.call(&"show_pause")
	assert_false(pause.time_label.visible, "and stays off")
	app.set_show_timer(true)
	assert_true(pause.time_label.visible)
	_teardown(parts)


func test_the_pause_menu_of_an_own_puzzle_has_its_line_and_no_code() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	app.abandon_puzzle()
	var screen: Control = _play_on(app, _own_session(Levels.BEYOND, true))
	screen.call(&"show_pause")
	var pause: PauseMenu = screen.get(&"pause_menu") as PauseMenu
	var sticker: Control = pause.level_box.get_child(0) as Control
	assert_eq(UiKit.sticker_label(sticker).text, ThemeFactory.display_text(ThemeFactory.STICKER_LABEL, "Your own puzzle: Beyond Expert"))
	assert_false(pause.code_block.visible, "an own puzzle has no code")
	assert_true(pause.mistakes_row.visible, "an own puzzle can be strict")
	screen.call(&"resume")
	pause.close()
	app.abandon_puzzle()
	screen = _play_on(app, _own_session(Levels.HARD))
	screen.call(&"show_pause")
	pause = screen.get(&"pause_menu") as PauseMenu
	assert_eq(UiKit.sticker_label(pause.level_box.get_child(0) as Control).text, ThemeFactory.display_text(ThemeFactory.STICKER_LABEL, "Your own puzzle: Hard"))
	_teardown(parts)


func test_the_pause_menu_of_a_daily_keeps_its_sticker_and_shows_the_code() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	app.abandon_puzzle()
	app.start_daily(TODAY, Levels.HARD)
	var screen: Control = _top(app)
	screen.call(&"show_pause")
	var pause: PauseMenu = screen.get(&"pause_menu") as PauseMenu
	assert_eq(_label_texts(pause.level_box)[0], ThemeFactory.display_text(ThemeFactory.CELEBRATE_STICKER_LABEL, "Daily Hard"))
	assert_true(pause.code_block.visible)
	_teardown(parts)


# Copy ------------------------------------------------------------------------------------------

func test_copy_flips_to_copied_and_back_and_does_nothing_for_no_text() -> void:
	var app: AppService = _app()
	var button: CopyButton = CopyButton.new()
	button.app = app
	assert_eq(button.text, ThemeFactory.display_text(ThemeFactory.BUTTON_SECONDARY, "Copy"))
	button.text_source = func() -> String: return ""
	button.press_copy()
	assert_true(_clipboard.is_empty(), "nothing to copy, nothing happens")
	assert_false(button.is_copied())
	button.text_source = func() -> String: return "a sentence"
	button.press_copy()
	assert_eq(_clipboard, PackedStringArray(["a sentence"]))
	assert_true(button.is_copied())
	assert_eq(button.theme_type_variation, ThemeFactory.BUTTON_COPIED)
	assert_eq(button.text, ThemeFactory.display_text(ThemeFactory.BUTTON_COPIED, "Copied"))
	assert_true(button.icon != null, "the check")
	button.press_copy()
	assert_eq(_clipboard.size(), 2, "a tap while it reads Copied copies again")
	assert_true(button.is_copied())
	button.finish_hold()
	assert_false(button.is_copied())
	assert_eq(button.theme_type_variation, ThemeFactory.BUTTON_SECONDARY)
	assert_eq(button.text, ThemeFactory.display_text(ThemeFactory.BUTTON_SECONDARY, "Copy"))
	assert_eq(Motion.COPIED_HOLD, 2.0)
	assert_true(button.custom_minimum_size.x >= PlaySizes.COPY_W and button.custom_minimum_size.y >= 48.0)
	button.free()
	app.free()
	_teardown_dirs()


func _teardown_dirs() -> void:
	for dir: String in _dirs:
		Fx.wipe(dir)
	_dirs.clear()
	_clipboard.clear()


# The completion screen -----------------------------------------------------------------------

func _complete(app: AppService, result: CompletionResult) -> Control:
	app.goto(AppService.COMPLETION, result)
	return _top(app)


func test_the_stars_row_fills_once_for_the_result() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	var screen: Control = _complete(app, _result())
	var stars: StarRow = screen.get(&"star_row") as StarRow
	assert_eq(stars.filled, 2)
	assert_true(stars.large)
	stars.finish()
	assert_false(stars.is_filling())
	# A window change, the coffee button and a relayout never fill it again.
	app.apply_window(Rect2(0, 0, 320, 568))
	(screen.get(&"coffee_button") as Button).pressed.emit()
	screen.call(&"_fit_receipt")
	assert_false(stars.is_filling(), "never again")
	assert_eq(stars.filled, 2)
	assert_eq(_links.size(), 1, "Buy me a coffee opened the browser page")
	_teardown(parts)


func test_the_stars_row_is_first_in_the_scroll_and_follows_the_result() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	for count: int in [1, 3]:
		var result: CompletionResult = _result()
		result.stars = count
		var screen: Control = _complete(app, result)
		assert_eq((screen.get(&"star_row") as StarRow).filled, count)
		var body: Node = screen.find_child("ReceiptBody", true, false)
		assert_eq(body.get_child(0).name, &"StarsBox")
	_teardown(parts)


func test_rank_up_shows_only_when_the_rank_rose() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	var result: CompletionResult = _result()
	var same: Control = _complete(app, result)
	assert_true(same.get(&"rank_up_sticker") == null, "no Rank up when the rank did not rise")
	result.rank_before = 2
	result.rank_after = 3
	var screen: Control = _complete(app, result)
	var sticker: Control = screen.get(&"rank_up_sticker") as Control
	assert_true(sticker != null)
	assert_eq(_label_texts(sticker)[0], ThemeFactory.display_text(ThemeFactory.CELEBRATE_STICKER_LABEL, "Rank up: Solver"))
	var body: Node = screen.find_child("ReceiptBody", true, false)
	assert_eq(body.get_child(1).get_child(0), sticker, "right under the stars")
	var emblems: Array[Node] = sticker.find_children("*", "BadgeView", true, false)
	assert_eq((emblems[0] as BadgeView).rank_index, 3, "the new rank's emblem")
	# Its room is kept from the first frame (it arrives when the stars finish, which
	# the window check watches in a running tree).
	assert_true(sticker.get_parent().custom_minimum_size.y > 0.0)
	# Only the new rank shows, even for a jump of two.
	result.rank_after = 5
	var jump: Control = _complete(app, result)
	assert_eq(_label_texts(jump.get(&"rank_up_sticker") as Control)[0], ThemeFactory.display_text(ThemeFactory.CELEBRATE_STICKER_LABEL, "Rank up: Specialist"))
	_teardown(parts)


func test_the_mistakes_line_is_for_strict_puzzles_only() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	var plain: Control = _complete(app, _result())
	assert_true(plain.get(&"mistakes_value") == null)
	assert_null_node(plain.find_child("Mistakes", true, false), "no Mistakes row")
	var result: CompletionResult = _result()
	result.strict = true
	result.mistakes = 2
	var strict: Control = _complete(app, result)
	var value: Label = strict.get(&"mistakes_value") as Label
	assert_eq(value.text, "2 of 3")
	var row: Node = value.get_parent()
	assert_eq((row.get_child(0) as Label).text, ThemeFactory.display_text(ThemeFactory.CAPTION, "Mistakes"))
	var hints_row: Node = (strict.get(&"hints_value") as Label).get_parent()
	assert_eq(row.get_index(), hints_row.get_index() + 1, "right after Hints used")
	_teardown(parts)


func test_the_code_block_holds_the_code_the_line_and_the_sentence() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	var result: CompletionResult = _result()
	var screen: Control = _complete(app, result)
	var block: CodeBlock = screen.get(&"code_block") as CodeBlock
	assert_true(block != null)
	assert_eq(block.code_label.code(), result.code)
	assert_eq(block.friend_line.text, "A friend can play this same puzzle: New puzzle, Enter a code.")
	var body: Node = screen.find_child("ReceiptBody", true, false)
	assert_eq(body.get_child(body.get_child_count() - 1), block, "the code block is last in the scroll")
	block.copy_button.pressed.emit()
	assert_eq(_clipboard[0], "I scored 595 on this Hard Sudoku puzzle. Play the same puzzle with code %s." % result.code)
	_teardown(parts)


func test_the_buttons_stay_fixed_outside_the_scroll() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	var screen: Control = _complete(app, _result())
	var scroll: ScrollContainer = screen.get(&"receipt_scroll") as ScrollContainer
	for button: Button in [screen.get(&"play_again_button"), screen.get(&"menu_button"), screen.get(&"coffee_button")]:
		assert_false(scroll.is_ancestor_of(button), "%s is pinned below the scroll" % button.name)
	_teardown(parts)


func test_the_own_puzzle_completion_is_the_short_form() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	var result: CompletionResult = CompletionResult.new()
	result.own = true
	result.own_level = Levels.HARD
	result.level = -1
	result.seconds = 70
	result.hints_used = 2
	var screen: Control = _complete(app, result)
	var texts: PackedStringArray = _label_texts(screen)
	assert_true(texts.has(ThemeFactory.display_text(ThemeFactory.STICKER_LABEL, "Hard")), "the grade")
	assert_true(texts.has(ThemeFactory.display_text(ThemeFactory.HEADING, "Your own puzzle")), "the receipt heading")
	assert_true(texts.has("1:10"), "the time")
	assert_true(texts.has("2"), "the hints used")
	assert_true(texts.has("Your own puzzles are for fun. They give no points, stars or scores, because you can type in any digits."))
	assert_true(texts.has(ThemeFactory.display_text(ThemeFactory.STICKER_LABEL, "Hard")))
	assert_true(screen.get(&"star_row") == null, "no stars")
	assert_true(screen.get(&"rank_up_sticker") == null)
	assert_true(screen.get(&"code_block") == null, "no code")
	assert_true(screen.get(&"play_again_button") == null, "no Play again")
	assert_true(screen.get(&"rank_value") == null and screen.get(&"daily_value") == null)
	assert_true(screen.get(&"mistakes_value") == null)
	assert_true(screen.find_child("Solved", true, false) != null, "the SOLVED! sticker stays")
	assert_true((screen.get(&"menu_button") as Button).theme_type_variation == ThemeFactory.BUTTON_PRIMARY)
	assert_true((screen.get(&"coffee_button") as Button) != null)
	assert_eq((screen.get(&"trophy_stickers") as Array).size(), 0)
	for field: StringName in [&"points_value", &"bonus_value", &"score_value", &"new_best_time", &"new_best_score", &"rank_value"]:
		assert_true(screen.get(field) == null, "no %s on an own puzzle's screen" % field)
	_teardown(parts)


func test_an_own_beyond_puzzle_completion_names_beyond_expert() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	app.abandon_puzzle()
	app.session = _own_session(Levels.BEYOND)
	Fx.solve(app.session)
	var result: CompletionResult = app.on_puzzle_completed()
	assert_true(result.own)
	var screen: Control = _complete(app, result)
	assert_true(_label_texts(screen).has(ThemeFactory.display_text(ThemeFactory.STICKER_LABEL, "Beyond Expert")))
	assert_true(screen.get(&"star_row") == null)
	assert_true(app.career.lifetime_points() == 0 and app.career.lifetime_stars() == 0, "an own puzzle earns nothing")
	_teardown(parts)


func test_back_on_the_completion_screen_opens_the_main_menu() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	_complete(app, _result())
	app.go_back()
	assert_eq(app.current_screen(), AppService.MAIN_MENU)
	_teardown(parts)


func test_a_solved_strict_puzzle_reaches_the_completion_screen_with_everything() -> void:
	var parts: Array = _setup(true, Levels.EASY)
	var app: AppService = parts[0]
	var screen: Control = _top(app)
	_make_mistakes(app.session, 1)
	Fx.solve(app.session)
	assert_true(app.session == null or app.session.is_completed)
	var result: CompletionResult = screen.get(&"completion") as CompletionResult
	assert_true(result != null, "the play screen handed the completion to App")
	assert_true(result.strict)
	assert_eq(result.mistakes, 1)
	screen.call(&"finish_completion")
	assert_eq(app.current_screen(), AppService.COMPLETION)
	var done: Control = _top(app)
	assert_eq((done.get(&"mistakes_value") as Label).text, "1 of 3")
	assert_eq((done.get(&"star_row") as StarRow).filled, result.stars)
	_teardown(parts)


# Settings -----------------------------------------------------------------------------------

func test_settings_has_the_new_rows_in_order_with_their_lines() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	app.goto(AppService.SETTINGS)
	var screen: Control = _top(app)
	var rows: Node = screen.find_child("Sound", true, false).get_parent()
	var names: PackedStringArray = PackedStringArray()
	for row: Node in rows.get_children():
		names.append(String(row.name))
	var wanted: PackedStringArray = PackedStringArray(["Sound", "ShowCandidates", "LightCandidates", "AutoCross", "StrictMode", "ShowTimer"])
	assert_eq(names.slice(0, 6), wanted, "Sound, Show candidates, Light candidates, Auto Cross, Strict mode, Show timer")
	var texts: PackedStringArray = _label_texts(screen)
	assert_true(texts.has("A wrong digit is a mistake, and the third mistake ends the puzzle. Applies to puzzles you start from now on."))
	assert_true(texts.has("Shows the running time while you play. Off, it still counts for your score."))
	assert_eq((screen.get(&"strict_mode_switch") as CheckButton).text, ThemeFactory.display_text(ThemeFactory.HEADING, "Strict mode"))
	assert_eq((screen.get(&"show_timer_switch") as CheckButton).text, ThemeFactory.display_text(ThemeFactory.HEADING, "Show timer"))
	# After Show timer: Skin, then Reset stats, About and the coffee button.
	var reset: Node = screen.get(&"reset_button")
	var skins: Node = screen.find_child("Skins", true, false)
	var last_card: Node = rows.get_node(^"ShowTimer")
	assert_true(skins.get_index() > last_card.get_index() and reset.get_index() > skins.get_index())
	_teardown(parts)


func test_the_settings_switches_save_and_show_the_state() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	app.goto(AppService.SETTINGS)
	var screen: Control = _top(app)
	var strict: CheckButton = screen.get(&"strict_mode_switch") as CheckButton
	var timer: CheckButton = screen.get(&"show_timer_switch") as CheckButton
	assert_false(strict.button_pressed, "Strict mode starts off")
	assert_true(timer.button_pressed, "Show timer starts on")
	strict.button_pressed = true
	timer.button_pressed = false
	assert_true(app.settings.strict_mode)
	assert_false(app.settings.show_timer)
	var again: Settings = Settings.from_dict(app.settings.to_dict())
	assert_true(again.strict_mode and not again.show_timer, "both saved with the settings")
	app.settings.strict_mode = false
	app.settings_changed.emit()
	assert_false(strict.button_pressed, "the row follows the setting")
	_teardown(parts)


func test_strict_mode_changes_only_puzzles_started_afterwards() -> void:
	var parts: Array = _setup(false)
	var app: AppService = parts[0]
	assert_false(app.session.strict)
	app.set_strict_mode(true)
	assert_false(app.session.strict, "the puzzle in progress keeps its mode")
	app.abandon_puzzle()
	app.start_new_puzzle(Levels.EASY)
	assert_true(app.session.strict)
	_teardown(parts)


func test_reset_still_asks_first() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	app.goto(AppService.SETTINGS)
	var screen: Control = _top(app)
	(screen.get(&"reset_button") as Button).pressed.emit()
	assert_true((screen.get(&"confirm") as ConfirmDialog).is_open())
	assert_true(screen.call(&"handle_back"), "Back closes the dialog")
	assert_false((screen.get(&"confirm") as ConfirmDialog).is_open())
	_teardown(parts)
