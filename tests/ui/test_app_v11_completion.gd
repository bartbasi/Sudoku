extends "res://tests/unit_test.gd"
## A completion is all or nothing (QA 1.1 L1): a kill at any step of saving
## it leaves, after the next start, the completion in the stats, the
## scoreboard, the daily log and the trophies exactly once, or in none of them
## until the puzzle is finished again. The kill is simulated with the
## transaction's step hook, one test run for every step.

const Fx := preload("res://tests/save/save_fixtures.gd")
const TODAY: String = "2026-12-02"


func _app(dir: String) -> AppService:
	var app: AppService = AppService.new()
	app.save_dir = dir
	app.use_thread = false
	app.date_source = func() -> String: return TODAY
	app.load_all()
	return app


## The four stores as numbers: completions, scoreboard entries, daily days
## done, and whether the first solve and the first daily trophies are held.
func _counts(app: AppService) -> Array[int]:
	return [
		app.stats.total_completed(),
		app.scoreboard.entry_count(),
		app.daily.days_done(),
		int(app.trophies.is_earned(&"first_solve")),
		int(app.trophies.is_earned(&"daily_first")),
	]


## Starts a puzzle (a daily when asked), solves it and completes it with the
## transaction ending after kill_after steps.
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


func _check_kill_at(kill_after: int, daily: bool) -> void:
	var dir: String = Fx.fresh_dir("complete_kill")
	_complete_killed(dir, daily, kill_after)
	var label: String = "kill after step %d, daily %s" % [kill_after, daily]
	var back: AppService = _app(dir)
	var recorded: Array[int] = _counts(back)
	var expected_once: Array[int] = [1, 1, 1 if daily else 0, 1, 1 if daily else 0]
	var expected_none: Array[int] = [0, 0, 0, 0, 0]
	var is_whole: bool = recorded == expected_once
	assert_true(is_whole or recorded == expected_none, "%s: all or nothing, got %s" % [label, recorded])
	# The puzzle's save is deleted only after the last step, so it comes back
	# after every kill before that.
	# On a fresh folder every records file is missing, so all six are staged
	# (1.2 added career.json and history.json): 6 + marker + 6 renames + 1.
	var steps: int = 14
	if kill_after >= steps:
		assert_eq(recorded, expected_once, label + ": a whole run records everything")
		assert_false(back.has_puzzle_in_progress(), label + ": and deletes the puzzle")
		back.free()
		Fx.wipe(dir)
		return
	assert_true(back.has_puzzle_in_progress(), label + ": the puzzle comes back")
	Fx.solve(back.session)
	var result: CompletionResult = back.on_puzzle_completed()
	assert_true(result != null, label)
	assert_eq(_counts(back), expected_once, label + ": once after finishing again")
	if is_whole:
		assert_eq(result.rank, 0, label + ": a repeat has no rank")
		assert_true(result.new_trophies.is_empty(), label + ": a repeat announces nothing")
	# And once more after another restart.
	back.free()
	var third: AppService = _app(dir)
	assert_eq(_counts(third), expected_once, label + ": once on disk")
	assert_false(third.has_puzzle_in_progress(), label + ": nothing comes back a second time")
	assert_false(FileAccess.file_exists(third.path_of(SaveTransaction.MARKER_FILE)), label + ": no marker left")
	for file_name: String in SaveTransaction.FILES:
		assert_false(FileAccess.file_exists(SaveTransaction.staged_path(dir, file_name)), label + ": no staged " + file_name)
	third.free()
	Fx.wipe(dir)


func test_a_kill_at_every_step_of_a_daily_completion() -> void:
	# Six staged files, the marker, six renames, the marker delete: 14 steps.
	for kill_after: int in range(0, 16):
		_check_kill_at(kill_after, true)


func test_a_kill_at_every_step_of_an_ordinary_completion() -> void:
	# A fresh folder has no daily.json yet, so it is staged too: 14 steps.
	for kill_after: int in range(0, 16):
		_check_kill_at(kill_after, false)


func test_the_marker_is_the_commit_point() -> void:
	var dir: String = Fx.fresh_dir("complete_marker")
	# Stopped with all six files staged and no marker: nothing is counted.
	_complete_killed(dir, true, 6)
	assert_false(FileAccess.file_exists(dir.path_join(SaveTransaction.MARKER_FILE)))
	assert_true(FileAccess.file_exists(SaveTransaction.staged_path(dir, "stats.json")))
	var none: AppService = _app(dir)
	assert_eq(none.stats.total_completed(), 0)
	assert_false(FileAccess.file_exists(SaveTransaction.staged_path(dir, "stats.json")), "staged files are thrown away")
	none.free()
	Fx.wipe(dir)
	dir = Fx.fresh_dir("complete_marker2")
	# Stopped right after the marker, before any rename: counted at the next start.
	_complete_killed(dir, true, 7)
	assert_true(FileAccess.file_exists(dir.path_join(SaveTransaction.MARKER_FILE)))
	var whole: AppService = _app(dir)
	assert_eq(_counts(whole), [1, 1, 1, 1, 1])
	whole.free()
	Fx.wipe(dir)


func test_a_complete_run_leaves_no_staging_files() -> void:
	var dir: String = Fx.fresh_dir("complete_clean")
	var app: AppService = _app(dir)
	app.start_daily(TODAY, Levels.EASY)
	Fx.solve(app.session)
	app.on_puzzle_completed()
	assert_eq(_counts(app), [1, 1, 1, 1, 1])
	for file_name: String in DirAccess.get_files_at(dir):
		assert_false(file_name.begins_with(SaveTransaction.STAGE_PREFIX) or file_name == SaveTransaction.MARKER_FILE, file_name)
	for file_name: String in SaveTransaction.FILES:
		assert_true(FileAccess.file_exists(dir.path_join(file_name)), file_name)
	app.free()
	Fx.wipe(dir)
