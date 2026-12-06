extends "res://tests/unit_test.gd"
## A completion in version 1.2 (ARCHITECTURE 18.7): stars, career, history,
## Rank up, strict and mistakes and the code in the result; the six file
## transaction with a kill at every step; own puzzles of every grade change
## nothing; Reset stats clears the history and keeps the career; the first
## start from 1.1; Graduate counts lessons 1 to 5 only. App parts of AT-127,
## AT-141, AT-145, AT-152, AT-153 and AT-155.

const Fx := preload("res://tests/save/save_fixtures.gd")
const TODAY: String = "2026-12-02"

var _dirs: Array[String] = []


func _app(dir: String) -> AppService:
	var app: AppService = AppService.new()
	app.save_dir = dir
	app.use_thread = false
	app.date_source = func() -> String: return TODAY
	app.load_all()
	return app


func _dir(tag: String) -> String:
	var dir: String = Fx.fresh_dir(tag)
	_dirs.append(dir)
	return dir


func _wipe() -> void:
	for dir: String in _dirs:
		Fx.wipe(dir)
	_dirs.clear()


## The stores as numbers: completions, scoreboard entries, daily days done,
## first solve trophy, daily first trophy, lifetime stars, lifetime points,
## Easy chart points.
func _counts(app: AppService) -> Array[int]:
	return [
		app.stats.total_completed(),
		app.scoreboard.entry_count(),
		app.daily.days_done(),
		int(app.trophies.is_earned(&"first_solve")),
		int(app.trophies.is_earned(&"daily_first")),
		app.career.lifetime_stars(),
		app.career.lifetime_points(),
		app.history.times(Levels.EASY).size(),
	]


## A puzzle of a level (a daily when asked), solved at once: no time, no hints,
## so Easy scores 200 plus a time bonus of 200 and earns 3 stars.
func _complete(app: AppService, daily: bool = false) -> CompletionResult:
	if daily:
		app.start_daily(TODAY, Levels.EASY)
	else:
		app.start_new_puzzle(Levels.EASY)
	Fx.solve(app.session)
	return app.on_puzzle_completed()


func _complete_killed(dir: String, daily: bool, kill_after: int) -> void:
	var app: AppService = _app(dir)
	if daily:
		app.start_daily(TODAY, Levels.EASY)
	else:
		app.start_new_puzzle(Levels.EASY)
	Fx.solve(app.session)
	app._kill_completion_after = kill_after
	app.on_puzzle_completed()
	app.free()


# What the result carries -------------------------------------------------------------

func test_the_result_has_stars_ranks_strict_mistakes_and_code() -> void:
	var dir: String = _dir("v12c_result")
	var app: AppService = _app(dir)
	app.set_strict_mode(true)
	app.start_new_puzzle(Levels.EASY)
	var id: String = app.session.puzzle_id
	Fx.solve(app.session)
	var result: CompletionResult = app.on_puzzle_completed()
	assert_eq(result.level, Levels.EASY)
	assert_eq(result.stars, Stars.for_result(Levels.EASY, 0, 0))
	assert_eq(result.stars, 3)
	assert_eq(result.final_score, 400)
	assert_true(result.strict)
	assert_eq(result.mistakes, 0)
	assert_eq(result.code, PuzzleCode.encode(id))
	assert_ne(result.code, "")
	assert_false(result.own)
	assert_eq(result.rank_before, 0)
	assert_eq(result.rank_after, 1, "400 points and 150 for the stars is 550, Apprentice from 500")
	app.free()


func test_the_career_and_the_chart_grow_by_one_completion() -> void:
	var dir: String = _dir("v12c_grow")
	var app: AppService = _app(dir)
	var result: CompletionResult = _complete(app)
	assert_eq(app.career.lifetime_points(), result.final_score)
	assert_eq(app.career.lifetime_stars(), result.stars)
	assert_eq(app.history.times(Levels.EASY), PackedInt32Array([result.seconds]))
	# And they are on disk.
	var back: AppService = _app(dir)
	assert_eq(back.career.lifetime_points(), result.final_score)
	assert_eq(back.career.lifetime_stars(), result.stars)
	assert_eq(back.history.times(Levels.EASY).size(), 1)
	back.free()
	app.free()
	_wipe()


func test_rank_before_and_after_show_a_rank_up() -> void:
	var dir: String = _dir("v12c_rankup")
	SaveStore.write(dir.path_join(AppService.CAREER_FILE), {"points": 1900, "stars": 0}, SaveStore.MAX_BYTES_OTHER)
	var app: AppService = _app(dir)
	assert_eq(app.career.rank(), 1)
	var result: CompletionResult = _complete(app)
	assert_eq(result.rank_before, 1)
	assert_true(result.rank_after > result.rank_before, "1900 plus 550 is past 2000")
	assert_eq(result.rank_after, app.career.rank())
	app.free()
	_wipe()


func test_a_repeat_adds_nothing_and_has_equal_ranks() -> void:
	var dir: String = _dir("v12c_repeat")
	# Killed after the marker (7 steps: 6 files and the marker): the record is
	# whole at the next start while the puzzle file is still there.
	_complete_killed(dir, false, 7)
	var back: AppService = _app(dir)
	assert_true(back.has_puzzle_in_progress())
	var before: Array[int] = _counts(back)
	Fx.solve(back.session)
	var result: CompletionResult = back.on_puzzle_completed()
	assert_eq(_counts(back), before, "a returning puzzle counts nothing again")
	assert_eq(result.stars, 3, "the stars still show")
	assert_eq(result.rank_before, result.rank_after)
	assert_eq(result.rank_before, back.career.rank())
	back.free()
	_wipe()


# Six files, all or none ---------------------------------------------------------------------

func _check_kill_at(kill_after: int, daily: bool) -> void:
	var dir: String = Fx.fresh_dir("v12c_kill")
	_complete_killed(dir, daily, kill_after)
	var label: String = "kill after step %d, daily %s" % [kill_after, daily]
	var back: AppService = _app(dir)
	var recorded: Array[int] = _counts(back)
	var days: int = 1 if daily else 0
	var once: Array[int] = [1, 1, days, 1, days, 3, 400, 1]
	var none: Array[int] = [0, 0, 0, 0, 0, 0, 0, 0]
	assert_true(recorded == once or recorded == none, "%s: all or nothing, got %s" % [label, recorded])
	# 6 staged files, the marker, 6 renames, then the marker delete: 14 steps.
	if kill_after >= 14:
		assert_eq(recorded, once, label + ": a whole run records everything")
		assert_false(back.has_puzzle_in_progress(), label + ": and deletes the puzzle")
		back.free()
		Fx.wipe(dir)
		return
	assert_true(back.has_puzzle_in_progress(), label + ": the puzzle comes back")
	Fx.solve(back.session)
	var result: CompletionResult = back.on_puzzle_completed()
	assert_true(result != null, label)
	assert_eq(_counts(back), once, label + ": once after finishing again")
	if recorded == once:
		assert_eq(result.rank_before, result.rank_after, label + ": a repeat has no Rank up")
		assert_true(result.new_trophies.is_empty(), label + ": a repeat announces nothing")
	back.free()
	var third: AppService = _app(dir)
	assert_eq(_counts(third), once, label + ": once on disk")
	assert_false(third.has_puzzle_in_progress(), label + ": nothing comes back a second time")
	assert_false(FileAccess.file_exists(third.path_of(SaveTransaction.MARKER_FILE)), label + ": no marker left")
	for file_name: String in SaveTransaction.FILES:
		assert_false(FileAccess.file_exists(SaveTransaction.staged_path(dir, file_name)), label + ": no staged " + file_name)
	third.free()
	Fx.wipe(dir)


func test_a_kill_at_every_step_of_an_ordinary_completion() -> void:
	for kill_after: int in range(0, 16):
		_check_kill_at(kill_after, false)


func test_a_kill_at_every_step_of_a_daily_completion() -> void:
	for kill_after: int in range(0, 16):
		_check_kill_at(kill_after, true)


func test_a_kill_at_every_step_of_a_second_completion() -> void:
	# After a first completion only some files change, so fewer are staged.
	for kill_after: int in range(0, 14):
		var dir: String = Fx.fresh_dir("v12c_second")
		var first: AppService = _app(dir)
		_complete(first)
		first.free()
		var app: AppService = _app(dir)
		app.start_new_puzzle(Levels.EASY)
		Fx.solve(app.session)
		app._kill_completion_after = kill_after
		app.on_puzzle_completed()
		app.free()
		var back: AppService = _app(dir)
		var recorded: Array[int] = _counts(back)
		var label: String = "second completion killed after %d" % kill_after
		assert_true(recorded[0] == 1 or recorded[0] == 2, label)
		var whole: bool = recorded[0] == 2
		assert_eq(recorded[1], 2 if whole else 1, label + ": scoreboard agrees with the stats")
		assert_eq(recorded[5], 6 if whole else 3, label + ": the career agrees")
		assert_eq(recorded[7], 2 if whole else 1, label + ": the chart agrees")
		back.free()
		Fx.wipe(dir)


func test_recovery_finishes_career_and_history_from_a_marker() -> void:
	var dir: String = Fx.fresh_dir("v12c_marker")
	SaveStore.write(dir.path_join("career.json"), {"points": 0, "stars": 0}, SaveStore.MAX_BYTES_OTHER)
	SaveStore.write(SaveTransaction.staged_path(dir, "career.json"), {"points": 400, "stars": 3}, SaveStore.MAX_BYTES_OTHER)
	SaveStore.write(SaveTransaction.staged_path(dir, "history.json"), {"levels": [[], [75], [], [], []]}, SaveStore.MAX_BYTES_OTHER)
	SaveStore.write(dir.path_join(SaveTransaction.MARKER_FILE), {"files": ["career.json", "history.json"]}, SaveStore.MAX_BYTES_OTHER)
	var app: AppService = _app(dir)
	assert_eq(app.career.lifetime_points(), 400)
	assert_eq(app.career.lifetime_stars(), 3)
	assert_eq(app.history.times(Levels.EASY), PackedInt32Array([75]))
	app.free()
	Fx.wipe(dir)


func test_a_complete_run_leaves_no_staging_files_and_writes_six_files() -> void:
	var dir: String = _dir("v12c_clean")
	var app: AppService = _app(dir)
	_complete(app, true)
	for file_name: String in DirAccess.get_files_at(dir):
		assert_false(file_name.begins_with(SaveTransaction.STAGE_PREFIX) or file_name == SaveTransaction.MARKER_FILE, file_name)
	for file_name: String in SaveTransaction.FILES:
		assert_true(FileAccess.file_exists(dir.path_join(file_name)), file_name)
	assert_eq(SaveTransaction.FILES.size(), 6)
	app.free()
	_wipe()


# Own puzzles change nothing -----------------------------------------------------------------

func _own_session(grade: int) -> GameSession:
	var puzzle: Puzzle = PuzzleSource.get_puzzle(Levels.BEGINNER, 7)
	return GameSession.create_own(CustomPuzzle.id_for(puzzle.givens), grade, puzzle.givens, puzzle.solution, false)


func test_own_puzzles_of_every_grade_change_nothing() -> void:
	for grade: int in range(0, 6):
		var dir: String = Fx.fresh_dir("v12c_own")
		var app: AppService = _app(dir)
		_complete(app)
		var counts: Array[int] = _counts(app)
		var stats_text: String = JSON.stringify(app.stats.to_dict())
		var scores_text: String = JSON.stringify(app.scoreboard.to_dict())
		var daily_text: String = JSON.stringify(app.daily.to_dict())
		var trophies_text: String = JSON.stringify(app.trophies.to_dict())
		var career_text: String = JSON.stringify(app.career.to_dict())
		var history_text: String = JSON.stringify(app.history.to_dict())
		var settings_text: String = JSON.stringify(app.settings.to_dict())
		app.call(&"_open_session", _own_session(grade))
		assert_true(app.session.is_own(), "grade %d" % grade)
		assert_eq(app.stats.started(Levels.BEGINNER), 0, "no Started for an own puzzle")
		# Take every other file away: an own completion must not write any of them back.
		for file_name: String in DirAccess.get_files_at(dir):
			if file_name != AppService.PUZZLE_FILE:
				DirAccess.remove_absolute(dir.path_join(file_name))
		app.session.add_time(75.0)
		Fx.solve(app.session)
		var signals: Array[String] = []
		app.stats_changed.connect(func() -> void: signals.append("stats"))
		app.records_changed.connect(func() -> void: signals.append("records"))
		var result: CompletionResult = app.on_puzzle_completed()
		var label: String = "grade %d" % grade
		assert_true(result != null, label)
		assert_true(result.own, label)
		assert_eq(result.own_level, grade, label)
		assert_eq(result.level, -1, label)
		assert_eq(result.seconds, 75, label)
		assert_eq(result.stars, 0, label)
		assert_eq(result.final_score, 0, label)
		assert_eq(result.code, "", label + ": an own puzzle has no code")
		assert_eq(result.rank, 0, label)
		assert_true(result.new_trophies.is_empty(), label)
		assert_eq(_counts(app), counts, label + ": every store the same")
		assert_eq(JSON.stringify(app.stats.to_dict()), stats_text, label)
		assert_eq(JSON.stringify(app.scoreboard.to_dict()), scores_text, label)
		assert_eq(JSON.stringify(app.daily.to_dict()), daily_text, label)
		assert_eq(JSON.stringify(app.trophies.to_dict()), trophies_text, label)
		assert_eq(JSON.stringify(app.career.to_dict()), career_text, label)
		assert_eq(JSON.stringify(app.history.to_dict()), history_text, label)
		assert_eq(JSON.stringify(app.settings.to_dict()), settings_text, label)
		assert_eq(signals.size(), 0, label + ": no stats or records signal")
		assert_eq(DirAccess.get_files_at(dir).size(), 0, label + ": not one file was written, and the puzzle file is gone")
		assert_false(app.has_puzzle_in_progress(), label)
		app.free()
		Fx.wipe(dir)


func test_an_own_puzzle_with_a_mistake_count_reports_it() -> void:
	var dir: String = _dir("v12c_own_strict")
	var app: AppService = _app(dir)
	app.call(&"_open_session", _own_session(2))
	Fx.solve(app.session)
	var result: CompletionResult = app.on_puzzle_completed()
	assert_eq(result.hints_used, 0)
	assert_false(result.strict)
	app.free()
	_wipe()


# Reset stats ------------------------------------------------------------------------------

func test_reset_stats_clears_history_and_keeps_career_trophies_and_lessons() -> void:
	var dir: String = _dir("v12c_reset")
	var app: AppService = _app(dir)
	_complete(app)
	app.record_lesson_finished("lesson_01")
	assert_eq(app.history.times(Levels.EASY).size(), 1)
	var career_points: int = app.career.lifetime_points()
	app.reset_stats()
	assert_eq(app.history.times(Levels.EASY).size(), 0, "the chart is cleared")
	assert_eq(app.scoreboard.entry_count(), 0)
	assert_eq(app.stats.total_completed(), 0)
	assert_eq(app.career.lifetime_points(), career_points, "the career stays")
	assert_eq(app.career.lifetime_stars(), 3)
	assert_true(app.trophies.is_earned(&"first_solve"))
	assert_true(app.lessons.is_finished("lesson_01"))
	var back: AppService = _app(dir)
	assert_eq(back.history.times(Levels.EASY).size(), 0, "and it is saved")
	assert_eq(back.career.lifetime_points(), career_points)
	back.free()
	app.free()


func test_reset_stats_leaves_started_alone_for_an_own_puzzle_in_progress() -> void:
	var dir: String = _dir("v12c_reset_own")
	var app: AppService = _app(dir)
	app.call(&"_open_session", _own_session(Levels.MEDIUM))
	app.reset_stats()
	for level: int in Levels.COUNT:
		assert_eq(app.stats.started(level), 0, "level %d" % level)
	app.abandon_puzzle()
	app.start_new_puzzle(Levels.HARD)
	app.reset_stats()
	assert_eq(app.stats.started(Levels.HARD), 1, "an ordinary puzzle in progress keeps Started at 1")
	app.free()
	_wipe()


# The first start from 1.1 ----------------------------------------------------------------------

func _scoreboard_with_total(total: int) -> Dictionary:
	var board: Scoreboard = Scoreboard.new()
	var entry: ScoreEntry = ScoreEntry.new()
	entry.score = total
	entry.level = Levels.EXPERT
	entry.seconds = 600
	entry.date = "2026-11-30"
	board.add(entry)
	return board.to_dict()


func test_first_start_from_1_1_takes_the_scoreboard_total_and_writes_at_once() -> void:
	var dir: String = _dir("v12c_first")
	SaveStore.write(dir.path_join(AppService.SCORES_FILE), _scoreboard_with_total(1637), SaveStore.MAX_BYTES_OTHER)
	var app: AppService = _app(dir)
	assert_eq(app.scoreboard.total_score(), 1637)
	assert_eq(app.career.lifetime_points(), 1637)
	assert_eq(app.career.lifetime_stars(), 0)
	assert_eq(app.career.rank(), 1, "Apprentice")
	var on_disk: Variant = SaveStore.read(dir.path_join(AppService.CAREER_FILE), SaveStore.MAX_BYTES_OTHER)
	assert_eq(Career.from_dict(on_disk, -1).lifetime_points(), 1637, "written at once")
	assert_eq(app.history.times(Levels.EASY).size(), 0, "a missing history is an empty chart")
	# Resetting the stats cannot change it: from now on the file is the source.
	app.reset_stats()
	var back: AppService = _app(dir)
	assert_eq(back.scoreboard.total_score(), 0)
	assert_eq(back.career.lifetime_points(), 1637, "the scoreboard total is never read for it again")
	# The next completion starts from it, so no Rank up shows at the first start.
	var result: CompletionResult = _complete(back)
	assert_eq(result.rank_before, 1)
	back.free()
	app.free()
	_wipe()


func test_a_good_career_file_is_not_replaced_by_the_scoreboard() -> void:
	var dir: String = _dir("v12c_good")
	SaveStore.write(dir.path_join(AppService.SCORES_FILE), _scoreboard_with_total(1637), SaveStore.MAX_BYTES_OTHER)
	SaveStore.write(dir.path_join(AppService.CAREER_FILE), {"points": 700, "stars": 12}, SaveStore.MAX_BYTES_OTHER)
	var app: AppService = _app(dir)
	assert_eq(app.career.lifetime_points(), 700)
	assert_eq(app.career.lifetime_stars(), 12)
	app.free()
	_wipe()


func test_a_damaged_career_file_starts_again_from_the_scoreboard() -> void:
	var cases: Array = [
		[1, 2, 3], "text", {"points": 5}, {"points": -1, "stars": 0}, {"points": 2.5, "stars": 0},
		{"points": "9", "stars": 0}, {"points": 5, "stars": null}, {},
	]
	for i: int in cases.size():
		var dir: String = Fx.fresh_dir("v12c_damaged")
		SaveStore.write(dir.path_join(AppService.SCORES_FILE), _scoreboard_with_total(300), SaveStore.MAX_BYTES_OTHER)
		Fx.write_text(dir.path_join(AppService.CAREER_FILE), Fx.wrap(cases[i]))
		var app: AppService = _app(dir)
		assert_eq(app.career.lifetime_points(), 300, "case %d" % i)
		assert_eq(app.career.lifetime_stars(), 0, "case %d" % i)
		var fixed: Variant = SaveStore.read(dir.path_join(AppService.CAREER_FILE), SaveStore.MAX_BYTES_OTHER)
		assert_eq(Career.from_dict(fixed, -1).lifetime_points(), 300, "case %d: rewritten as a valid file" % i)
		app.free()
		Fx.wipe(dir)


func test_streak_trophies_from_a_1_1_log_are_earned_quietly_at_load() -> void:
	var dir: String = _dir("v12c_quiet")
	var log: DailyLog = DailyLog.new()
	for date: String in ["2026-11-28", "2026-11-29", "2026-11-30"]:
		log.record(date, Levels.EASY, 100, 100, date)
	SaveStore.write(dir.path_join(AppService.DAILY_FILE), log.to_dict(), SaveStore.MAX_BYTES_OTHER)
	var app: AppService = AppService.new()
	app.save_dir = dir
	app.use_thread = false
	app.date_source = func() -> String: return TODAY
	var announced: Array[int] = [0]
	app.records_changed.connect(func() -> void: announced[0] += 1)
	app.load_all()
	assert_true(app.trophies.is_earned(&"streak_3"), "earned at the first start")
	assert_eq(announced[0], 0, "and nothing is announced")
	app.free()
	_wipe()


# Graduate counts lessons 1 to 5 -----------------------------------------------------------------

func test_graduate_needs_lessons_1_to_5_not_6_to_8() -> void:
	var dir: String = _dir("v12c_grad")
	var app: AppService = _app(dir)
	for id: String in ["lesson_06", "lesson_07", "lesson_08"]:
		app.record_lesson_finished(id)
	assert_eq(app.lessons.finished_count(), 3)
	assert_false(app.trophies.is_earned(&"graduate"), "three lessons from 6 to 8 are not Graduate")
	for id: String in ["lesson_01", "lesson_02", "lesson_03", "lesson_04"]:
		app.record_lesson_finished(id)
	assert_false(app.trophies.is_earned(&"graduate"), "seven finished, but lesson 5 is not")
	app.record_lesson_finished("lesson_05")
	assert_true(app.trophies.is_earned(&"graduate"))
	app.free()


func test_graduate_is_not_awarded_at_load_for_a_file_with_lessons_6_to_8_only() -> void:
	var dir: String = _dir("v12c_grad_file")
	SaveStore.write(dir.path_join(AppService.LESSONS_FILE), {"finished": ["lesson_06", "lesson_07", "lesson_08", "lesson_01", "lesson_02"]}, SaveStore.MAX_BYTES_OTHER)
	var app: AppService = _app(dir)
	assert_false(app.trophies.is_earned(&"graduate"))
	app.free()
	_wipe()


func test_lessons_completed_reads_of_eight() -> void:
	var dir: String = _dir("v12c_lessons")
	var app: AppService = _app(dir)
	assert_eq(AppService.LESSON_COUNT, 8)
	for i: int in range(1, 9):
		app.record_lesson_finished("lesson_%02d" % i)
	assert_eq(mini(app.lessons.finished_count(), AppService.LESSON_COUNT), 8)
	app.free()
	_wipe()
