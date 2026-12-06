extends "res://tests/unit_test.gd"
## App flows of version 1.2 (ARCHITECTURE 18.7): codes, Practice, your own
## puzzle, strict mode and the third mistake, Try again, the dialog words,
## loading a saved own puzzle (valid and tampered), the clipboard and the
## Practice dialog over the lesson screens. App parts of AT-128 and AT-130
## (Practice), AT-139 to AT-141 (third mistake, Try again, strict), AT-142
## (the Show timer setting), AT-145 and AT-146 (own puzzle, its dialog),
## AT-148 and AT-149 (codes), AT-163 (the dialog words).

const Fx := preload("res://tests/save/save_fixtures.gd")

var _dirs: Array[String] = []
var _hosts: Array[Control] = []
var _links: PackedStringArray = PackedStringArray()
var _clipboard: PackedStringArray = PackedStringArray()


func _app(dir: String = "") -> AppService:
	if dir == "":
		dir = Fx.fresh_dir("v12flow")
		_dirs.append(dir)
	var app: AppService = AppService.new()
	app.save_dir = dir
	app.use_thread = false
	app.link_opener = func(url: String) -> void: _links.append(url)
	app.clipboard_setter = func(text: String) -> void: _clipboard.append(text)
	app.load_all()
	return app


func _attach(app: AppService) -> void:
	var host: Control = Control.new()
	host.theme = ThemeFactory.build(app.current_skin())
	host.size = Vector2(360, 800)
	(Engine.get_main_loop() as SceneTree).root.add_child(host)
	_hosts.append(host)
	app.attach_host(host)


func _free_all(apps: Array[AppService]) -> void:
	for host: Control in _hosts:
		if is_instance_valid(host):
			host.get_parent().remove_child(host)
			host.free()
	_hosts.clear()
	for app: AppService in apps:
		app.free()
	for dir: String in _dirs:
		Fx.wipe(dir)
	_dirs.clear()


## 81 givens of a real puzzle: it has exactly one solution, so it passes the
## own puzzle check.
func _givens(level: int = Levels.BEGINNER, seed_value: int = 7) -> PackedInt32Array:
	return PuzzleSource.get_puzzle(level, seed_value).givens


func _wrong_digit(session: GameSession, cell: int) -> int:
	return session.solution[cell] % 9 + 1


## Places `count` wrong digits in empty cells, as a strict player would.
func _make_mistakes(session: GameSession, count: int) -> void:
	var made: int = 0
	for cell: int in Sudoku.CELLS:
		if made >= count:
			return
		if session.board.digits[cell] == 0:
			session.select(cell)
			session.press_digit(_wrong_digit(session, cell))
			made += 1


# check_code -------------------------------------------------------------------------

func test_check_code_shape_and_match() -> void:
	var code: String = PuzzleCode.encode(PuzzleId.make(Levels.HARD, 12345))
	assert_ne(code, "")
	assert_eq(AppService.check_code(code), AppService.CODE_OK)
	assert_eq(AppService.check_code(code.to_lower()), AppService.CODE_OK, "letter case does not matter")
	assert_eq(AppService.check_code("  " + code.replace("-", " ") + " "), AppService.CODE_OK, "spaces and hyphens do not matter")
	assert_eq(AppService.check_code(""), AppService.CODE_SHAPE)
	assert_eq(AppService.check_code("K7Q2-9FX"), AppService.CODE_SHAPE, "seven characters")
	assert_eq(AppService.check_code("K7Q2-9FXMA"), AppService.CODE_SHAPE, "nine characters")
	assert_eq(AppService.check_code("K7Q2-9FX!"), AppService.CODE_SHAPE, "a symbol")
	assert_eq(AppService.check_code("K7Q2-9FXé"), AppService.CODE_SHAPE, "a letter outside ASCII")
	assert_eq(AppService.check_code("A".repeat(500)), AppService.CODE_SHAPE, "a long paste")
	# Eight letters and digits that are not a puzzle: change one character of a good code.
	var broken: String = code.substr(0, 8) + ("0" if code[8] != "0" else "1")
	assert_eq(AppService.check_code(broken), AppService.CODE_NO_MATCH, "a wrong character")
	assert_eq(AppService.check_code("UUUU-UUUU"), AppService.CODE_NO_MATCH, "U is not in the alphabet")


func test_start_code_starts_that_puzzle_counts_started_and_keeps_last_level() -> void:
	var app: AppService = _app()
	app.settings.last_level = Levels.EASY
	var id: String = PuzzleId.make(Levels.BEGINNER, 21)
	app.start_code(PuzzleCode.encode(id).to_lower())
	assert_true(app.has_puzzle_in_progress())
	assert_eq(app.session.puzzle_id, id, "the very same puzzle")
	assert_eq(app.session.daily_date, "", "no date, no daily result")
	assert_eq(app.stats.started(Levels.BEGINNER), 1, "Started counts")
	assert_eq(app.settings.last_level, Levels.EASY, "the level PLAY starts does not change (GDD 28.5)")
	_free_all([app])


func test_start_code_ignores_a_bad_code_and_is_ignored_while_generating() -> void:
	var app: AppService = _app()
	app.start_code("nonsense")
	app.start_code("")
	assert_false(app.has_puzzle_in_progress())
	app.set(&"_holding", true)
	app.start_code(PuzzleCode.encode(PuzzleId.make(Levels.BEGINNER, 21)))
	assert_false(app.has_puzzle_in_progress(), "ignored while a puzzle is being made")
	app.set(&"_holding", false)
	_free_all([app])


# Practice ----------------------------------------------------------------------------

func test_practice_is_a_medium_puzzle_of_the_table_and_sets_last_level() -> void:
	var app: AppService = _app()
	app.settings.last_level = Levels.BEGINNER
	app.start_practice(PracticePuzzle.POINTING)
	assert_true(app.has_puzzle_in_progress())
	assert_eq(app.session.level, Levels.MEDIUM)
	var seed_value: int = int(PuzzleId.parse(app.session.puzzle_id)["seed"])
	assert_true(PracticePuzzle.seeds_for(PracticePuzzle.POINTING).has(seed_value), "a seed of the technique's table")
	assert_eq(app.settings.last_level, Levels.MEDIUM, "it becomes the last level started")
	assert_eq(app.stats.started(Levels.MEDIUM), 1)
	var saved: Variant = SaveStore.read(app.path_of(AppService.SETTINGS_FILE), SaveStore.MAX_BYTES_OTHER)
	assert_eq(Settings.from_dict(saved).last_level, Levels.MEDIUM, "and is saved")
	_free_all([app])


func test_practice_never_gives_the_same_puzzle_twice_in_a_row() -> void:
	var app: AppService = _app()
	var last: String = ""
	for i: int in 4:
		app.start_practice(PracticePuzzle.NAKED_PAIR)
		assert_ne(app.session.puzzle_id, last, "round %d differs from the one before" % i)
		last = app.session.puzzle_id
	_free_all([app])


func test_practice_with_an_unknown_technique_is_ignored() -> void:
	var app: AppService = _app()
	app.start_practice(&"x_wing")
	app.start_practice(&"")
	assert_false(app.has_puzzle_in_progress())
	assert_eq(app.stats.started(Levels.MEDIUM), 0)
	_free_all([app])


# Strict mode ------------------------------------------------------------------------

func test_every_start_uses_the_strict_setting() -> void:
	var app: AppService = _app()
	app.set_strict_mode(true)
	app.start_new_puzzle(Levels.BEGINNER)
	assert_true(app.session.strict, "new puzzle")
	app.abandon_puzzle()
	app.start_code(PuzzleCode.encode(PuzzleId.make(Levels.BEGINNER, 21)))
	assert_true(app.session.strict, "code")
	app.abandon_puzzle()
	app.start_practice(PracticePuzzle.CLAIMING)
	assert_true(app.session.strict, "practice")
	app.abandon_puzzle()
	app.date_source = func() -> String: return "2026-12-02"
	app.start_daily("2026-12-02", Levels.BEGINNER)
	assert_true(app.session.strict, "daily")
	app.abandon_puzzle()
	app.start_own(_givens())
	app.start_checked_own()
	assert_true(app.session.strict, "own")
	app.set_strict_mode(false)
	assert_true(app.session.strict, "a puzzle keeps the mode it started with")
	app.abandon_puzzle()
	app.start_new_puzzle(Levels.BEGINNER)
	assert_false(app.session.strict, "the next puzzle follows the switch")
	_free_all([app])


func test_strict_and_show_timer_are_saved_and_announced() -> void:
	var app: AppService = _app()
	var seen: Array[int] = [0]
	app.settings_changed.connect(func() -> void: seen[0] += 1)
	app.set_strict_mode(true)
	app.set_show_timer(false)
	assert_eq(seen[0], 2)
	var back: AppService = _app(app.save_dir)
	assert_true(back.settings.strict_mode)
	assert_false(back.settings.show_timer)
	back.free()
	_free_all([app])


# The third mistake and Try again ------------------------------------------------------

func test_the_third_mistake_deletes_the_save_and_records_nothing() -> void:
	var app: AppService = _app()
	app.set_strict_mode(true)
	app.start_new_puzzle(Levels.EASY)
	var over: GameSession = app.session
	var path: String = app.path_of(AppService.PUZZLE_FILE)
	_make_mistakes(over, 2)
	assert_true(FileAccess.file_exists(path))
	assert_true(app.has_puzzle_in_progress())
	var stats_before: String = JSON.stringify(app.stats.to_dict())
	var seen: Array[GameSession] = []
	app.session_changed.connect(func(s: GameSession) -> void: seen.append(s))
	_make_mistakes(over, 3)
	assert_true(over.is_over())
	assert_false(app.has_puzzle_in_progress())
	assert_eq(app.session, null, "no session in progress")
	assert_true(app.has_over_puzzle())
	assert_false(FileAccess.file_exists(path), "the save is deleted with the third mistake")
	assert_true(seen.size() > 0 and seen.back() == null, "session_changed(null)")
	assert_eq(JSON.stringify(app.stats.to_dict()), stats_before, "Started was counted when the board appeared, nothing else")
	assert_eq(app.stats.completed_count(Levels.EASY), 0)
	assert_eq(app.scoreboard.entry_count(), 0)
	assert_eq(app.career.lifetime_stars(), 0)
	assert_eq(app.history.times(Levels.EASY).size(), 0)
	# Nothing can write it back, not even a save on losing focus.
	app.save_all()
	assert_false(FileAccess.file_exists(path))
	app.save_session()
	assert_false(FileAccess.file_exists(path))
	_free_all([app])


func test_a_save_queued_by_the_same_move_cannot_bring_an_over_puzzle_back() -> void:
	var app: AppService = _app()
	app.set_strict_mode(true)
	app.start_new_puzzle(Levels.EASY)
	app.use_thread = true
	var path: String = app.path_of(AppService.PUZZLE_FILE)
	_make_mistakes(app.session, 3)
	assert_false(FileAccess.file_exists(path))
	# The deferred save of the third placement runs after the session ended.
	app.call(&"_queued_session_save")
	app.call(&"_stop_writer")
	assert_false(FileAccess.file_exists(path), "the over session is never saved")
	_free_all([app])


func test_after_the_third_mistake_a_restart_has_no_puzzle() -> void:
	var app: AppService = _app()
	app.set_strict_mode(true)
	app.start_new_puzzle(Levels.EASY)
	_make_mistakes(app.session, 3)
	var back: AppService = _app(app.save_dir)
	assert_false(back.has_puzzle_in_progress())
	assert_false(back.has_over_puzzle(), "the over session is memory only")
	back.free()
	_free_all([app])


func test_retry_is_a_fresh_strict_session_that_counts_started() -> void:
	var app: AppService = _app()
	app.set_strict_mode(true)
	app.settings.last_level = Levels.BEGINNER
	app.start_new_puzzle(Levels.HARD)
	app.settings.last_level = Levels.BEGINNER
	var id: String = app.session.puzzle_id
	assert_eq(app.stats.started(Levels.HARD), 1)
	_make_mistakes(app.session, 3)
	assert_eq(app.stats.started(Levels.HARD), 1, "still 1 after the third mistake")
	app.retry_puzzle()
	assert_true(app.has_puzzle_in_progress())
	assert_eq(app.session.puzzle_id, id, "the same puzzle")
	assert_true(app.session.strict)
	assert_eq(app.session.mistakes, 0)
	assert_eq(app.session.elapsed_seconds(), 0)
	assert_eq(app.session.hints_bought, 0)
	assert_eq(app.stats.started(Levels.HARD), 2, "Try again counts as a new board (GDD 25.5)")
	assert_eq(app.settings.last_level, Levels.BEGINNER, "last level started is not changed")
	assert_false(app.has_over_puzzle(), "the over session is dropped")
	assert_true(FileAccess.file_exists(app.path_of(AppService.PUZZLE_FILE)), "saved")
	app.retry_puzzle()
	assert_eq(app.stats.started(Levels.HARD), 2, "nothing to retry any more")
	_free_all([app])


func test_retry_of_a_daily_keeps_the_date_and_of_an_own_puzzle_counts_no_started() -> void:
	var app: AppService = _app()
	app.date_source = func() -> String: return "2026-12-02"
	app.set_strict_mode(true)
	app.start_daily("2026-12-02", Levels.BEGINNER)
	_make_mistakes(app.session, 3)
	app.retry_puzzle()
	assert_eq(app.session.daily_date, "2026-12-02", "the same date")
	app.abandon_puzzle()
	var started: int = app.stats.started(Levels.BEGINNER)
	app.start_own(_givens())
	app.start_checked_own()
	var grade: int = app.session.level
	_make_mistakes(app.session, 3)
	assert_true(app.has_over_puzzle())
	app.retry_puzzle()
	assert_true(app.session.is_own())
	assert_eq(app.session.level, grade, "the same grade")
	assert_eq(app.stats.started(Levels.BEGINNER), started, "an own puzzle has no Started")
	_free_all([app])


func test_any_new_session_drops_the_over_session() -> void:
	var app: AppService = _app()
	app.set_strict_mode(true)
	app.start_new_puzzle(Levels.BEGINNER)
	_make_mistakes(app.session, 3)
	assert_true(app.has_over_puzzle())
	app.start_new_puzzle(Levels.EASY)
	assert_false(app.has_over_puzzle())
	_free_all([app])


# Your own puzzle ----------------------------------------------------------------------

func test_start_own_reports_each_check_status() -> void:
	var app: AppService = _app()
	var seen: Array[Array] = []
	app.own_checked.connect(func(status: int, cells: PackedInt32Array) -> void: seen.append([status, cells]))
	var clash: PackedInt32Array = PackedInt32Array()
	clash.resize(Sudoku.CELLS)
	clash[0] = 5
	clash[1] = 5
	app.start_own(clash)
	assert_eq(seen.size(), 1)
	assert_eq(seen[0][0], CustomPuzzle.CONFLICT)
	assert_eq(seen[0][1], PackedInt32Array([0, 1]), "the cells that clash")
	var few: PackedInt32Array = PackedInt32Array()
	few.resize(Sudoku.CELLS)
	few[0] = 5
	app.start_own(few)
	assert_eq(seen[1][0], CustomPuzzle.TOO_FEW)
	app.start_own(PackedInt32Array([1, 2, 3]))
	assert_eq(seen[2][0], CustomPuzzle.BAD_INPUT, "a wrong sized entry never crashes")
	app.start_own(_givens())
	assert_eq(seen[3][0], CustomPuzzle.OK)
	assert_false(app.has_puzzle_in_progress(), "start_own starts nothing itself")
	_free_all([app])


func test_start_checked_own_needs_a_passed_check() -> void:
	var app: AppService = _app()
	app.start_checked_own()
	assert_false(app.has_puzzle_in_progress())
	var few: PackedInt32Array = PackedInt32Array()
	few.resize(Sudoku.CELLS)
	app.start_own(few)
	app.start_checked_own()
	assert_false(app.has_puzzle_in_progress(), "a failed check starts nothing")
	_free_all([app])


func test_start_checked_own_makes_an_own_session_and_records_nothing() -> void:
	var app: AppService = _app()
	app.settings.last_level = Levels.HARD
	app.own_entry = _givens()
	var givens: PackedInt32Array = _givens()
	app.start_own(givens)
	app.start_checked_own()
	assert_true(app.has_puzzle_in_progress())
	assert_true(app.session.is_own())
	assert_eq(app.session.puzzle_id, CustomPuzzle.id_for(givens))
	assert_true(Levels.is_grade(app.session.level))
	assert_eq(app.session.level_label(), Levels.grade_name(app.session.level))
	for level: int in Levels.COUNT:
		assert_eq(app.stats.started(level), 0, "no Started")
	assert_eq(app.settings.last_level, Levels.HARD, "last level unchanged")
	assert_eq(app.own_entry.size(), 0, "the typed entry is cleared")
	assert_true(FileAccess.file_exists(app.path_of(AppService.PUZZLE_FILE)), "saved")
	app.start_checked_own()
	assert_true(app.session.is_own(), "the checked puzzle is used once")
	_free_all([app])


func test_start_checked_own_abandons_the_puzzle_in_progress() -> void:
	var app: AppService = _app()
	app.start_new_puzzle(Levels.EASY)
	var old: GameSession = app.session
	app.start_own(_givens())
	assert_eq(app.session, old, "the check alone changes nothing")
	app.start_checked_own()
	assert_ne(app.session, old)
	assert_true(app.session.is_own())
	assert_eq(app.stats.started(Levels.EASY), 1, "the abandoned one still counts as started")
	_free_all([app])


func test_start_own_is_ignored_while_generating() -> void:
	var app: AppService = _app()
	var seen: Array[int] = [0]
	app.own_checked.connect(func(_status: int, _cells: PackedInt32Array) -> void: seen[0] += 1)
	app.set(&"_holding", true)
	app.start_own(_givens())
	assert_eq(seen[0], 0)
	app.set(&"_holding", false)
	_free_all([app])


func test_the_check_runs_on_a_worker_thread_and_shows_its_card() -> void:
	var app: AppService = _app()
	_attach(app)
	app.use_thread = true
	var seen: Array[int] = []
	app.own_checked.connect(func(status: int, _cells: PackedInt32Array) -> void: seen.append(status))
	app.start_own(_givens())
	assert_true(app.is_generating(), "busy while it checks")
	var overlay: Control = app.get(&"_overlay") as Control
	assert_true(overlay != null, "the checking overlay is up, taking taps")
	assert_eq(overlay.get(&"level"), -1, "no level sticker")
	overlay.call(&"step", Motion.MAKING_DELAY + 0.1)
	var words: PackedStringArray = PackedStringArray()
	for node: Node in overlay.find_children("*", "Label", true, false):
		words.append((node as Label).text)
	assert_true(words.has(ThemeFactory.display_text(ThemeFactory.BODY, "Checking your puzzle")), "the card says Checking your puzzle: %s" % words)
	assert_true(overlay.find_child("LevelSticker", true, false) == null, "and has no level sticker")
	var guard: int = 0
	while app.is_generating() and guard < 2000:
		OS.delay_msec(5)
		# Frames do not run here, so move the card's clock on by hand.
		if is_instance_valid(overlay) and not overlay.is_queued_for_deletion():
			overlay.call(&"step", 0.5)
		app.call(&"_process", 0.0)
		guard += 1
	assert_eq(seen, [CustomPuzzle.OK] as Array[int])
	assert_false(app.is_generating())
	_free_all([app])


# The words of the dialogs ---------------------------------------------------------------

func test_dialog_words_for_every_kind_of_start() -> void:
	var app: AppService = _app()
	app.start_new_puzzle(Levels.HARD)
	assert_eq(app.in_progress_name(), "Hard")
	assert_eq(app.in_progress_text("Start a new Easy puzzle?"),
		"Your Hard puzzle is in progress. Start a new Easy puzzle? The current one will count as started, not completed.")
	assert_eq(app.in_progress_text("Start the Easy daily puzzle for 9 Nov 2026?"),
		"Your Hard puzzle is in progress. Start the Easy daily puzzle for 9 Nov 2026? The current one will count as started, not completed.")
	assert_eq(app.in_progress_text("Start your own puzzle?"),
		"Your Hard puzzle is in progress. Start your own puzzle? The current one will count as started, not completed.")
	assert_eq(app.in_progress_text("Start the puzzle with code K7Q2-9FXM?"),
		"Your Hard puzzle is in progress. Start the puzzle with code K7Q2-9FXM? The current one will count as started, not completed.")
	assert_eq(app.in_progress_text("Start a new Medium puzzle?"),
		"Your Hard puzzle is in progress. Start a new Medium puzzle? The current one will count as started, not completed.")
	app.abandon_puzzle()
	app.start_own(_givens())
	app.start_checked_own()
	assert_eq(app.in_progress_name(), "own")
	assert_eq(app.in_progress_text("Start a new Hard puzzle?"),
		"Your own puzzle is in progress. Start a new Hard puzzle? The current one will count as started, not completed.")
	_free_all([app])


func test_level_select_and_daily_dialogs_use_the_shared_words() -> void:
	var app: AppService = _app()
	_attach(app)
	app.goto(AppService.LEVEL_SELECT)
	app.start_own(_givens())
	app.start_checked_own()
	app.goto(AppService.LEVEL_SELECT)
	var screen: Control = app.current_screen_node()
	screen.call(&"choose", Levels.HARD)
	var confirm: ConfirmDialog = screen.get(&"confirm") as ConfirmDialog
	assert_true(confirm.is_open())
	assert_eq(confirm.body.text, "Your own puzzle is in progress. Start a new Hard puzzle? The current one will count as started, not completed.")
	_free_all([app])


# Loading a saved own puzzle -----------------------------------------------------------------

func _save_own_session(dir: String, session: GameSession) -> void:
	SaveStore.write(dir.path_join(AppService.PUZZLE_FILE), session.to_dict(), SaveStore.MAX_BYTES_PUZZLE)


func _own_session(grade: int = -1) -> GameSession:
	var givens: PackedInt32Array = _givens()
	var check: CustomCheck = CustomPuzzle.check(givens)
	assert_eq(check.status, CustomPuzzle.OK)
	var use_grade: int = check.puzzle.level if grade < 0 else grade
	return GameSession.create_own(check.puzzle.id, use_grade, check.puzzle.givens, check.puzzle.solution, false)


func test_a_valid_saved_own_puzzle_comes_back() -> void:
	var dir: String = Fx.fresh_dir("v12own_ok")
	_dirs.append(dir)
	var made: GameSession = _own_session()
	made.strict = true
	var cell: int = Fx.empty_cells(made)[0]
	made.select(cell)
	made.press_digit(made.solution[cell])
	made.add_time(41.0)
	_save_own_session(dir, made)
	var app: AppService = _app(dir)
	assert_true(app.has_puzzle_in_progress())
	assert_true(app.session.is_own())
	assert_true(app.session.strict)
	assert_eq(app.session.board.digits[cell], made.solution[cell])
	assert_eq(app.session.elapsed_seconds(), 41)
	assert_eq(app.session.level, made.level)
	assert_true(FileAccess.file_exists(app.path_of(AppService.PUZZLE_FILE)))
	_free_all([app])


func test_a_saved_own_puzzle_is_proved_off_the_main_thread() -> void:
	var dir: String = Fx.fresh_dir("v12own_thread")
	_dirs.append(dir)
	_save_own_session(dir, _own_session())
	var app: AppService = AppService.new()
	app.save_dir = dir
	app.use_thread = true
	app.load_all()
	assert_true(app.is_generating(), "PLAY, Continue and New puzzle are ignored while it is proved")
	app.start_new_puzzle(Levels.EASY)
	assert_true(app.session.is_own(), "a start during the proof is ignored")
	var guard: int = 0
	while app.is_generating() and guard < 2000:
		OS.delay_msec(5)
		app._process(0.0)
		guard += 1
	assert_false(app.is_generating())
	assert_true(app.has_puzzle_in_progress())
	assert_true(app.session.is_own())
	app.free()
	Fx.wipe(dir)


func test_a_saved_own_puzzle_with_many_solutions_is_dropped_and_deleted() -> void:
	var dir: String = Fx.fresh_dir("v12own_many")
	_dirs.append(dir)
	# Keep only 20 digits of a solved grid: the file is well formed and its
	# solution fits, but the puzzle has many solutions.
	var solved: PackedInt32Array = PuzzleSource.get_puzzle(Levels.BEGINNER, 7).solution
	var sparse: PackedInt32Array = PackedInt32Array()
	sparse.resize(Sudoku.CELLS)
	for i: int in 20:
		sparse[i * 4] = solved[i * 4]
	var session: GameSession = GameSession.create_own(CustomPuzzle.id_for(sparse), 2, sparse, solved, false)
	assert_true(session != null)
	_save_own_session(dir, session)
	var app: AppService = _app(dir)
	assert_false(app.has_puzzle_in_progress(), "dropped like a damaged save")
	assert_false(FileAccess.file_exists(app.path_of(AppService.PUZZLE_FILE)), "and deleted")
	_free_all([app])


func test_a_saved_own_puzzle_with_another_solution_or_grade_is_dropped() -> void:
	# A different solution that fits the givens of a puzzle with several solutions.
	var dir: String = Fx.fresh_dir("v12own_grade")
	_dirs.append(dir)
	var real: GameSession = _own_session()
	var wrong_grade: GameSession = _own_session((real.level + 1) % 5)
	_save_own_session(dir, wrong_grade)
	var app: AppService = _app(dir)
	assert_false(app.has_puzzle_in_progress(), "the grade does not match what the check finds")
	assert_false(FileAccess.file_exists(app.path_of(AppService.PUZZLE_FILE)))
	_free_all([app])


func test_a_proof_that_fails_keeps_the_file_untouched_until_it_ends() -> void:
	# With a thread, nothing may rewrite the puzzle file while it is being proved.
	var dir: String = Fx.fresh_dir("v12own_nosave")
	_dirs.append(dir)
	_save_own_session(dir, _own_session())
	var before: String = Fx.read_text(dir.path_join(AppService.PUZZLE_FILE))
	var app: AppService = AppService.new()
	app.save_dir = dir
	app.use_thread = true
	app.load_all()
	app.save_all()
	assert_eq(Fx.read_text(dir.path_join(AppService.PUZZLE_FILE)), before, "not written back while it is unproved")
	var guard: int = 0
	while app.is_generating() and guard < 2000:
		OS.delay_msec(5)
		app._process(0.0)
		guard += 1
	app.free()
	Fx.wipe(dir)


# The clipboard -------------------------------------------------------------------------------

func test_copy_text_goes_to_the_clipboard_setter_and_nowhere_else() -> void:
	var app: AppService = _app()
	app.copy_text("hello")
	assert_eq(_clipboard, PackedStringArray(["hello"]))
	assert_eq(_links.size(), 0, "nothing is opened")
	_free_all([app])


func test_share_sentences_are_those_of_gdd_28_2() -> void:
	assert_eq(ShareText.completion(875, "Hard", "K7Q2-9FXM"), "I scored 875 on this Hard Sudoku puzzle. Play the same puzzle with code K7Q2-9FXM.")
	assert_eq(ShareText.pause("Easy", "K7Q2-9FXM"), "Try this Easy Sudoku puzzle. Play it with code K7Q2-9FXM.")
	assert_false(ShareText.completion(0, "Beginner", "AAAA-AAAA").contains("--"))


# Practice over the lesson screens ---------------------------------------------------------------

func test_practice_with_nothing_in_progress_starts_at_once() -> void:
	var app: AppService = _app()
	_attach(app)
	app.request_practice(PracticePuzzle.POINTING)
	assert_true(app.has_puzzle_in_progress())
	assert_false(app.is_practice_dialog_open())
	assert_eq(app.session.level, Levels.MEDIUM)
	_free_all([app])


func test_practice_with_a_puzzle_in_progress_asks_first_and_keep_playing_changes_nothing() -> void:
	var app: AppService = _app()
	_attach(app)
	app.start_new_puzzle(Levels.EASY)
	var old: GameSession = app.session
	app.goto(AppService.LESSONS)
	app.request_practice(PracticePuzzle.CLAIMING)
	assert_true(app.is_practice_dialog_open())
	var dialog: ConfirmDialog = app.get(&"_practice_dialog") as ConfirmDialog
	assert_eq(dialog.body.text, "Your Easy puzzle is in progress. Start a new Medium puzzle? The current one will count as started, not completed.")
	assert_eq(dialog.cancel_button.text, ThemeFactory.display_text(ThemeFactory.BUTTON_SECONDARY, "Keep playing"))
	# Back means Keep playing, and the player stays on the screen that asked.
	app.go_back()
	assert_false(app.is_practice_dialog_open())
	assert_eq(app.session, old)
	assert_eq(app.current_screen(), AppService.LESSONS)
	# A tap outside is the scrim: the same answer.
	app.request_practice(PracticePuzzle.CLAIMING)
	(app.get(&"_practice_dialog") as ConfirmDialog).cancel()
	assert_false(app.is_practice_dialog_open())
	assert_eq(app.session, old)
	_free_all([app])


func test_practice_dialog_start_new_abandons_and_starts_a_medium_puzzle() -> void:
	var app: AppService = _app()
	_attach(app)
	app.start_new_puzzle(Levels.BEGINNER)
	app.goto(AppService.LESSONS)
	app.request_practice(PracticePuzzle.NAKED_PAIR)
	(app.get(&"_practice_dialog") as ConfirmDialog).confirm_button.pressed.emit()
	assert_false(app.is_practice_dialog_open())
	assert_true(app.has_puzzle_in_progress())
	assert_eq(app.session.level, Levels.MEDIUM)
	assert_eq(app.stats.started(Levels.BEGINNER), 1)
	assert_eq(app.stats.started(Levels.MEDIUM), 1)
	assert_eq(app.current_screen(), AppService.PLAY)
	_free_all([app])


func test_practice_is_ignored_while_a_puzzle_is_being_made() -> void:
	var app: AppService = _app()
	_attach(app)
	app.set(&"_holding", true)
	app.request_practice(PracticePuzzle.POINTING)
	assert_false(app.has_puzzle_in_progress())
	assert_false(app.is_practice_dialog_open())
	app.set(&"_holding", false)
	_free_all([app])


func test_the_lessons_screen_and_the_lesson_player_are_wired_to_practice() -> void:
	var app: AppService = _app()
	_attach(app)
	app.start_new_puzzle(Levels.EASY)
	app.goto(AppService.LESSONS)
	var list: Control = app.current_screen_node()
	assert_true(list.has_signal(&"practice_requested"))
	list.emit_signal(&"practice_requested", PracticePuzzle.POINTING)
	assert_true(app.is_practice_dialog_open(), "the lessons list asks")
	app.go_back()
	var lesson: Object = app.call(&"_find_lesson", "lesson_06") as Object
	assert_true(lesson != null, "lesson 6 exists")
	app.goto(AppService.LESSON, lesson)
	var player: Control = app.current_screen_node()
	assert_eq(app.current_screen(), AppService.LESSON)
	player.emit_signal(&"practice_requested", PracticePuzzle.POINTING)
	assert_true(app.is_practice_dialog_open(), "the lesson player asks")
	assert_eq(app.current_screen(), AppService.LESSON, "and stays where it was")
	app.go_back()
	assert_false(app.is_practice_dialog_open())
	_free_all([app])


# The new screens open without error -------------------------------------------------------------

func test_the_three_new_screens_open_and_go_back() -> void:
	var app: AppService = _app()
	_attach(app)
	app.goto(AppService.MAIN_MENU)
	app.goto(AppService.LEVEL_SELECT)
	for id: StringName in [AppService.OWN_ENTRY, AppService.CODE]:
		app.goto(id)
		assert_eq(app.current_screen(), id)
		app.go_back()
		assert_eq(app.current_screen(), AppService.LEVEL_SELECT, "Back returns to level select")
	app.goto(AppService.PUZZLE_OVER)
	assert_eq(app.current_screen(), AppService.PUZZLE_OVER)
	app.go_back()
	assert_eq(app.current_screen(), AppService.MAIN_MENU, "Back on Puzzle over opens the main menu")
	_free_all([app])
