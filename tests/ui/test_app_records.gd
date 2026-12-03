extends "res://tests/unit_test.gd"
## App plumbing for version 1.1 (ARCHITECTURE 17.8): the scoreboard, the daily
## log and the trophies load, save and change with completions, Reset stats
## and lessons. Every test fixes the date; none reads the real clock.

const Fx := preload("res://tests/save/save_fixtures.gd")
const TODAY: String = "2026-12-02"


func _app(dir: String, date: String = TODAY) -> AppService:
	var app: AppService = AppService.new()
	app.save_dir = dir
	app.use_thread = false
	app.date_source = func() -> String: return date
	app.load_all()
	return app


## Plays a new puzzle of a level to its end and returns the completion result.
func _finish(app: AppService, level: int, seconds: float = 100.0) -> CompletionResult:
	app.start_new_puzzle(level)
	app.session.add_time(seconds)
	Fx.solve(app.session)
	return app.on_puzzle_completed()


func test_missing_files_give_defaults() -> void:
	var dir: String = Fx.fresh_dir("rec_missing")
	var app: AppService = _app(dir)
	assert_eq(app.scoreboard.entry_count(), 0)
	assert_eq(app.scoreboard.total_score(), 0)
	assert_eq(app.daily.days_done(), 0)
	assert_eq(app.trophies.earned_count(), 0)
	app.free()
	Fx.wipe(dir)


func test_today_uses_the_source_and_rejects_bad_answers() -> void:
	var app: AppService = AppService.new()
	assert_true(CalDate.is_valid(app.today()), "the real clock gives a valid date")
	app.date_source = func() -> String: return "2026-12-02"
	assert_eq(app.today(), "2026-12-02")
	app.date_source = func() -> String: return "2026-02-30"
	assert_eq(app.today(), "")
	app.date_source = func() -> int: return 5
	assert_eq(app.today(), "")
	app.date_source = Callable()
	assert_eq(app.today(), "")
	app.free()


func test_completion_adds_one_entry_with_rank_and_total() -> void:
	var dir: String = Fx.fresh_dir("rec_complete")
	var app: AppService = _app(dir)
	var seen: Array[int] = [0]
	app.records_changed.connect(func() -> void: seen[0] += 1)
	var result: CompletionResult = _finish(app, Levels.BEGINNER, 100.0)
	assert_true(result != null)
	assert_eq(app.scoreboard.entry_count(), 1)
	var entry: ScoreEntry = app.scoreboard.top(Levels.BEGINNER)[0]
	assert_eq(entry.score, result.final_score)
	assert_eq(entry.level, Levels.BEGINNER)
	assert_eq(entry.seconds, result.seconds)
	assert_eq(entry.hints, 0)
	assert_eq(entry.date, TODAY)
	assert_false(entry.daily)
	assert_eq(result.rank, 1)
	assert_eq(result.total_score, result.final_score)
	assert_eq(app.scoreboard.total_score(), result.final_score)
	assert_eq(result.daily_date, "")
	assert_eq(seen[0], 1, "records_changed once")
	assert_true(result.new_trophies.has(&"first_solve"))
	assert_true(result.new_trophies.has(&"solve_beginner"))
	assert_true(result.new_trophies.has(&"no_hints"))
	assert_true(app.trophies.is_earned(&"first_solve"))
	assert_eq(app.trophies.earned_date(&"first_solve"), TODAY)
	var second: CompletionResult = _finish(app, Levels.BEGINNER, 100.0)
	assert_eq(app.scoreboard.entry_count(), 2)
	assert_eq(second.total_score, app.scoreboard.total_score())
	assert_false(second.new_trophies.has(&"first_solve"), "a trophy is new only once")
	app.free()
	Fx.wipe(dir)


func test_a_repeated_puzzle_adds_nothing() -> void:
	var dir: String = Fx.fresh_dir("rec_repeat")
	var app: AppService = _app(dir)
	app.start_new_puzzle(Levels.BEGINNER)
	Fx.solve(app.session)
	var first_session: GameSession = app.session
	var first: CompletionResult = app.on_puzzle_completed()
	assert_eq(app.scoreboard.entry_count(), 1)
	var total: int = app.scoreboard.total_score()
	# The same puzzle comes back (a kill between the stats write and the delete).
	app.session = first_session
	var again: CompletionResult = app.on_puzzle_completed()
	assert_true(again != null)
	assert_eq(app.scoreboard.entry_count(), 1)
	assert_eq(app.scoreboard.total_score(), total)
	assert_eq(again.rank, 0)
	assert_true(again.new_trophies.is_empty())
	assert_true(first.rank == 1)
	app.free()
	Fx.wipe(dir)


func test_records_survive_a_reload() -> void:
	var dir: String = Fx.fresh_dir("rec_reload")
	var app: AppService = _app(dir)
	_finish(app, Levels.EASY, 200.0)
	var other: AppService = _app(dir)
	assert_eq(other.scoreboard.entry_count(), 1)
	assert_eq(other.scoreboard.total_score(), app.scoreboard.total_score())
	assert_true(other.trophies.is_earned(&"solve_easy"))
	assert_eq(other.trophies.earned_count(), app.trophies.earned_count())
	app.free()
	other.free()
	Fx.wipe(dir)


func test_save_all_writes_the_three_files() -> void:
	var dir: String = Fx.fresh_dir("rec_saveall")
	var app: AppService = _app(dir)
	app.save_all()
	for name: String in [AppService.SCORES_FILE, AppService.DAILY_FILE, AppService.TROPHIES_FILE]:
		assert_true(FileAccess.file_exists(dir.path_join(name)), name)
	app.free()
	Fx.wipe(dir)


func test_one_damaged_file_leaves_the_others_loaded() -> void:
	var damage: Array[String] = ["{not json", "", "{\"format\": 1, \"da", Fx.wrap("text"), Fx.wrap([1, 2]), Fx.wrap({"entries": "x", "days": 5, "earned": 7})]
	for bad: String in damage:
		for target: String in [AppService.SCORES_FILE, AppService.DAILY_FILE, AppService.TROPHIES_FILE]:
			var dir: String = Fx.fresh_dir("rec_bad")
			var app: AppService = _app(dir)
			_finish(app, Levels.BEGINNER)
			app.daily.record("2026-12-01", Levels.EASY, 90, 300, "2026-12-01")
			app.save_all()
			app.free()
			Fx.write_text(dir.path_join(target), bad)
			var other: AppService = _app(dir)
			if target != AppService.SCORES_FILE:
				assert_eq(other.scoreboard.entry_count(), 1, "scores kept when %s is damaged" % target)
			if target != AppService.DAILY_FILE:
				assert_true(other.daily.is_done("2026-12-01"), "daily kept when %s is damaged" % target)
			if target != AppService.TROPHIES_FILE:
				assert_true(other.trophies.is_earned(&"first_solve"), "trophies kept when %s is damaged" % target)
			assert_true(other.stats.completed_count(Levels.BEGINNER) == 1, "stats kept")
			other.free()
			Fx.wipe(dir)


func test_oversized_file_is_ignored_alone() -> void:
	var dir: String = Fx.fresh_dir("rec_big")
	var app: AppService = _app(dir)
	_finish(app, Levels.BEGINNER)
	app.save_all()
	app.free()
	Fx.write_text(dir.path_join(AppService.DAILY_FILE), " ".repeat(SaveStore.MAX_BYTES_OTHER + 10))
	var other: AppService = _app(dir)
	assert_eq(other.daily.days_done(), 0)
	assert_eq(other.scoreboard.entry_count(), 1)
	assert_true(other.trophies.is_earned(&"first_solve"))
	other.free()
	Fx.wipe(dir)


func test_reset_stats_clears_only_the_scoreboard() -> void:
	var dir: String = Fx.fresh_dir("rec_reset")
	var app: AppService = _app(dir)
	app.start_new_puzzle(Levels.BEGINNER)
	app.session.daily_date = TODAY
	Fx.solve(app.session)
	app.on_puzzle_completed()
	assert_true(app.daily.is_done(TODAY))
	var trophy_count: int = app.trophies.earned_count()
	var seen: Array[int] = [0]
	app.records_changed.connect(func() -> void: seen[0] += 1)
	app.reset_stats()
	assert_eq(seen[0], 1)
	assert_eq(app.scoreboard.entry_count(), 0)
	assert_eq(app.scoreboard.total_score(), 0)
	assert_true(app.daily.is_done(TODAY))
	assert_eq(app.trophies.earned_count(), trophy_count)
	var other: AppService = _app(dir)
	assert_eq(other.scoreboard.entry_count(), 0, "the reset is saved")
	assert_true(other.daily.is_done(TODAY))
	app.free()
	other.free()
	Fx.wipe(dir)


func test_fifth_lesson_earns_graduate() -> void:
	var dir: String = Fx.fresh_dir("rec_lessons")
	var app: AppService = _app(dir)
	var seen: Array[int] = [0]
	app.records_changed.connect(func() -> void: seen[0] += 1)
	for n: int in range(1, 5):
		app.record_lesson_finished("lesson_0%d" % n)
	assert_false(app.trophies.is_earned(&"graduate"))
	assert_eq(seen[0], 0)
	app.record_lesson_finished("lesson_05")
	assert_true(app.trophies.is_earned(&"graduate"))
	assert_eq(app.trophies.earned_date(&"graduate"), TODAY)
	assert_eq(seen[0], 1)
	var other: AppService = _app(dir)
	assert_true(other.trophies.is_earned(&"graduate"), "saved")
	app.free()
	other.free()
	Fx.wipe(dir)


func test_set_faint_candidates_saves_and_emits() -> void:
	var dir: String = Fx.fresh_dir("rec_faint")
	var app: AppService = _app(dir)
	var seen: Array[int] = [0]
	app.settings_changed.connect(func() -> void: seen[0] += 1)
	app.set_faint_candidates(true)
	assert_true(app.settings.faint_candidates)
	assert_eq(seen[0], 1)
	var other: AppService = _app(dir)
	assert_true(other.settings.faint_candidates)
	app.free()
	other.free()
	Fx.wipe(dir)


func test_every_skin_id_has_a_builtin_skin() -> void:
	var app: AppService = AppService.new()
	for id: StringName in Settings.SKIN_IDS:
		assert_true(app.builtin_skin(id) != null, String(id))
	app.free()
