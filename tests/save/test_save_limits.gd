extends "res://tests/unit_test.gd"
## Security 1.2 Low 2: a file larger than the game could ever have written is
## never parsed (a file of small objects costs far more memory than its size),
## and the real worst cases still save and load under the limits.

const Fx := preload("res://tests/save/save_fixtures.gd")


func _app(dir: String) -> AppService:
	var app: AppService = AppService.new()
	app.save_dir = dir
	app.use_thread = false
	app.load_all()
	return app


func test_the_puzzle_limit_is_a_realistic_size() -> void:
	assert_true(SaveStore.MAX_BYTES_PUZZLE <= 4 * 1048576, "no more than 4 MiB")
	assert_true(SaveStore.MAX_BYTES_PUZZLE >= 1048576, "room for a very long undo history")


func test_an_oversized_puzzle_file_is_not_parsed_and_is_no_puzzle() -> void:
	var dir: String = Fx.fresh_dir("limit_puzzle")
	var app: AppService = _app(dir)
	var path: String = app.path_of(AppService.PUZZLE_FILE)
	# A valid looking head, then more small objects than any real save holds.
	var text: String = "{\"format\": 1, \"data\": {\"puzzle_id\": \"1.0.1\", \"undo\": [" + "{},".repeat(int(SaveStore.MAX_BYTES_PUZZLE / 3.0) + 1) + "{}]}}"
	assert_true(text.length() > SaveStore.MAX_BYTES_PUZZLE)
	Fx.write_text(path, text)
	assert_eq(SaveStore.read(path, SaveStore.MAX_BYTES_PUZZLE), null, "refused before parsing")
	assert_eq(app.load_session_file(), null, "no puzzle in progress")
	app.load_all()
	assert_false(app.has_puzzle_in_progress())
	app.free()
	Fx.wipe(dir)


func test_a_file_of_exactly_the_puzzle_limit_still_reads() -> void:
	var dir: String = Fx.fresh_dir("limit_puzzle_edge")
	var path: String = dir.path_join("puzzle.json")
	var head: String = "{\"format\": 1, \"data\": {\"pad\": \""
	var tail: String = "\"}}"
	var pad: int = SaveStore.MAX_BYTES_PUZZLE - head.length() - tail.length()
	Fx.write_text(path, head + "x".repeat(pad) + tail)
	assert_eq(FileAccess.get_file_as_bytes(path).size(), SaveStore.MAX_BYTES_PUZZLE)
	assert_ne(SaveStore.read(path, SaveStore.MAX_BYTES_PUZZLE), null, "at the limit")
	Fx.write_text(path, head + "x".repeat(pad + 1) + tail)
	assert_eq(SaveStore.read(path, SaveStore.MAX_BYTES_PUZZLE), null, "one byte over")
	Fx.wipe(dir)


func test_an_oversized_records_file_is_not_parsed_and_gives_defaults() -> void:
	var dir: String = Fx.fresh_dir("limit_records")
	var path: String = dir.path_join(AppService.DAILY_FILE)
	var text: String = "{\"format\": 1, \"data\": {\"days\": [" + "{},".repeat(int(SaveStore.MAX_BYTES_OTHER / 3.0) + 1) + "{}]}}"
	assert_true(text.length() > SaveStore.MAX_BYTES_OTHER)
	Fx.write_text(path, text)
	assert_eq(SaveStore.read(path, SaveStore.MAX_BYTES_OTHER), null, "refused before parsing")
	var app: AppService = _app(dir)
	assert_eq(app.daily.days_done(), 0, "an empty daily log")
	app.free()
	Fx.wipe(dir)


func test_a_20000_step_undo_history_is_well_under_the_puzzle_limit() -> void:
	var dir: String = Fx.fresh_dir("limit_undo")
	var app: AppService = _app(dir)
	var puzzle: Puzzle = PuzzleSource.get_puzzle(Levels.BEGINNER, 3)
	var session: GameSession = GameSession.create(puzzle.id, puzzle.level, puzzle.givens, puzzle.solution, true)
	var empty: int = Fx.empty_cells(session)[0]
	session.select(empty)
	session.set_mode(GameSession.Mode.CROSS_OUT)
	for i: int in 20000:
		session.press_digit(1 + i % 9)
	app.session = session
	app.save_session()
	var path: String = app.path_of(AppService.PUZZLE_FILE)
	var bytes: int = FileAccess.get_file_as_bytes(path).size()
	assert_true(bytes > 0 and bytes * 2 < SaveStore.MAX_BYTES_PUZZLE, "%d bytes of %d" % [bytes, SaveStore.MAX_BYTES_PUZZLE])
	assert_true(app.load_session_file() != null, "it loads")
	app.free()
	Fx.wipe(dir)


func test_a_full_4000_day_daily_log_saves_and_loads() -> void:
	var dir: String = Fx.fresh_dir("limit_daily")
	var app: AppService = _app(dir)
	var number: int = 3000
	while app.daily.days_done() < DailyLog.MAX_DAYS:
		var date: String = CalDate.from_day_number(number)
		for level: int in Levels.COUNT:
			app.daily.record(date, level, DailyLog.MAX_SECONDS, 2 * Scoring.points(level), date)
		number += 1
	assert_eq(app.daily.days_done(), DailyLog.MAX_DAYS)
	app.save_all()
	var path: String = app.path_of(AppService.DAILY_FILE)
	assert_true(FileAccess.file_exists(path), "written, so under the cap")
	var bytes: int = FileAccess.get_file_as_bytes(path).size()
	assert_true(bytes <= SaveStore.MAX_BYTES_OTHER, "%d bytes of %d" % [bytes, SaveStore.MAX_BYTES_OTHER])
	var back: AppService = _app(dir)
	assert_eq(back.daily.days_done(), DailyLog.MAX_DAYS, "all 4000 days load")
	back.free()
	app.free()
	Fx.wipe(dir)
