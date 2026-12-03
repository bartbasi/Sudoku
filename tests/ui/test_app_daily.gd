extends "res://tests/unit_test.gd"
## Daily puzzles through App (ARCHITECTURE 17.8, GDD 18): start_daily, the
## daily date on the session and in the saves, and what a daily completion
## records. The date is always fixed.

const Fx := preload("res://tests/save/save_fixtures.gd")
const TODAY: String = "2026-12-02"


func _app(dir: String, date: String = TODAY) -> AppService:
	var app: AppService = AppService.new()
	app.save_dir = dir
	app.use_thread = false
	app.date_source = func() -> String: return date
	app.load_all()
	return app


func test_start_daily_makes_the_days_puzzle() -> void:
	var dir: String = Fx.fresh_dir("daily_start")
	var app: AppService = _app(dir)
	app.settings.last_level = Levels.HARD
	var seen: Array[GameSession] = []
	app.generation_finished.connect(func(s: GameSession) -> void: seen.append(s))
	app.start_daily("2026-11-20", Levels.EASY)
	assert_eq(seen.size(), 1)
	assert_true(app.has_puzzle_in_progress())
	assert_eq(app.session.daily_date, "2026-11-20")
	assert_eq(app.session.level, Levels.EASY)
	assert_eq(app.session.puzzle_id, DailyPuzzle.puzzle_id_for("2026-11-20", Levels.EASY))
	assert_eq(app.settings.last_level, Levels.HARD, "last level is left alone")
	assert_eq(app.stats.started(Levels.EASY), 1)
	assert_true(app.is_daily_in_progress("2026-11-20", Levels.EASY))
	assert_false(app.is_daily_in_progress("2026-11-20", Levels.HARD))
	assert_false(app.is_daily_in_progress("2026-11-21", Levels.EASY))
	assert_false(app.is_daily_in_progress("", Levels.EASY))
	app.free()
	Fx.wipe(dir)


func test_start_daily_today_is_allowed() -> void:
	var dir: String = Fx.fresh_dir("daily_today")
	var app: AppService = _app(dir)
	app.start_daily(TODAY, Levels.BEGINNER)
	assert_true(app.has_puzzle_in_progress())
	app.free()
	Fx.wipe(dir)


func test_start_daily_refuses_what_is_not_playable() -> void:
	var dir: String = Fx.fresh_dir("daily_refuse")
	var app: AppService = _app(dir)
	app.start_daily("2026-12-03", Levels.BEGINNER)
	assert_false(app.has_puzzle_in_progress(), "tomorrow")
	app.start_daily("2025-12-31", Levels.BEGINNER)
	assert_false(app.has_puzzle_in_progress(), "before the first date")
	app.start_daily("2026-02-30", Levels.BEGINNER)
	assert_false(app.has_puzzle_in_progress(), "invalid date")
	app.start_daily("", Levels.BEGINNER)
	assert_false(app.has_puzzle_in_progress(), "empty date")
	app.start_daily("2026-12-01", 9)
	assert_false(app.has_puzzle_in_progress(), "invalid level")
	app.date_source = func() -> String: return ""
	app.start_daily("2026-12-01", Levels.BEGINNER)
	assert_false(app.has_puzzle_in_progress(), "no clock")
	assert_eq(app.stats.started(Levels.BEGINNER), 0)
	app.free()
	Fx.wipe(dir)


func test_daily_date_survives_save_and_reload() -> void:
	var dir: String = Fx.fresh_dir("daily_reload")
	var app: AppService = _app(dir)
	app.start_daily("2026-10-05", Levels.BEGINNER)
	var cell: int = Fx.empty_cells(app.session)[0]
	app.session.select(cell)
	app.session.press_digit(app.session.solution[cell])
	var other: AppService = _app(dir)
	assert_true(other.session != null)
	assert_eq(other.session.daily_date, "2026-10-05")
	assert_true(other.is_daily_in_progress("2026-10-05", Levels.BEGINNER))
	app.free()
	other.free()
	Fx.wipe(dir)


func test_start_new_puzzle_is_not_a_daily() -> void:
	var dir: String = Fx.fresh_dir("daily_plain")
	var app: AppService = _app(dir)
	app.start_new_puzzle(Levels.BEGINNER)
	assert_eq(app.session.daily_date, "")
	app.free()
	Fx.wipe(dir)


func test_daily_completion_fills_the_log_and_the_result() -> void:
	var dir: String = Fx.fresh_dir("daily_done")
	var app: AppService = _app(dir)
	# Yesterday on time, so today makes a streak of two.
	app.daily.record("2026-12-01", Levels.EASY, 90, 300, "2026-12-01")
	app.start_daily(TODAY, Levels.BEGINNER)
	Fx.solve(app.session)
	var result: CompletionResult = app.on_puzzle_completed()
	assert_eq(result.daily_date, TODAY)
	assert_true(result.first_solve_of_day)
	assert_eq(result.streak, 2)
	assert_true(app.daily.is_done(TODAY))
	assert_true(app.daily.is_on_time(TODAY))
	assert_eq(app.daily.best_score(TODAY, Levels.BEGINNER), result.final_score)
	assert_true(app.scoreboard.top(Levels.BEGINNER)[0].daily)
	assert_true(result.new_trophies.has(&"daily_first"))
	# A second solve on the same date is not the first of the day.
	app.start_daily(TODAY, Levels.EASY)
	Fx.solve(app.session)
	var second: CompletionResult = app.on_puzzle_completed()
	assert_false(second.first_solve_of_day)
	assert_false(second.new_trophies.has(&"daily_first"))
	assert_eq(app.daily.levels_done(TODAY), 2)
	var other: AppService = _app(dir)
	assert_eq(other.daily.levels_done(TODAY), 2)
	assert_true(other.trophies.is_earned(&"daily_first"))
	app.free()
	other.free()
	Fx.wipe(dir)


func test_a_daily_from_the_past_is_not_on_time() -> void:
	var dir: String = Fx.fresh_dir("daily_late")
	var app: AppService = _app(dir)
	app.start_daily("2026-11-10", Levels.BEGINNER)
	Fx.solve(app.session)
	var result: CompletionResult = app.on_puzzle_completed()
	assert_true(result.first_solve_of_day)
	assert_true(app.daily.is_done("2026-11-10"))
	assert_false(app.daily.is_on_time("2026-11-10"))
	app.free()
	Fx.wipe(dir)


func test_a_daily_played_again_counts_in_full() -> void:
	# Needs Stats.record_start to forget the last completed id (core, 17.2).
	var dir: String = Fx.fresh_dir("daily_again")
	var app: AppService = _app(dir)
	app.start_daily(TODAY, Levels.BEGINNER)
	Fx.solve(app.session)
	app.on_puzzle_completed()
	app.start_daily(TODAY, Levels.BEGINNER)
	Fx.solve(app.session)
	var again: CompletionResult = app.on_puzzle_completed()
	assert_eq(app.scoreboard.entry_count(), 2, "two entries")
	assert_eq(app.stats.completed_count(Levels.BEGINNER), 2, "stats Completed 2")
	assert_eq(app.scoreboard.total_score(), 2 * again.final_score)
	assert_eq(app.daily.levels_done(TODAY), 1)
	app.free()
	Fx.wipe(dir)
