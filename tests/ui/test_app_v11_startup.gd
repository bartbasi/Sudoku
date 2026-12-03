extends "res://tests/unit_test.gd"
## Trophies a player already earned with version 1.0 (QA 1.1 L7): at startup
## the app awards, quietly, every trophy the saved stats, daily log and lesson
## progress meet. Trophies that need one completion's details stay locked.

const Fx := preload("res://tests/save/save_fixtures.gd")
const TODAY: String = "2026-12-02"


func _app(dir: String, date: String = TODAY) -> AppService:
	var app: AppService = AppService.new()
	app.save_dir = dir
	app.use_thread = false
	app.date_source = func() -> String: return date
	app.load_all()
	return app


## A folder as version 1.0 left it: stats and lessons only.
func _old_folder(tag: String, beginner: int, medium: int, lessons: int) -> String:
	var dir: String = Fx.fresh_dir(tag)
	var stats: Stats = Stats.new()
	for level: int in [Levels.BEGINNER, Levels.MEDIUM]:
		var count: int = beginner if level == Levels.BEGINNER else medium
		for i: int in count:
			stats.record_start(level)
			stats.record_completion(level, 100 + i, 50)
	SaveStore.write(dir.path_join(AppService.STATS_FILE), stats.to_dict(), SaveStore.MAX_BYTES_OTHER)
	var progress: LessonProgress = LessonProgress.new()
	for n: int in lessons:
		progress.mark_finished("lesson_0%d" % (n + 1))
	SaveStore.write(dir.path_join(AppService.LESSONS_FILE), progress.to_dict(), SaveStore.MAX_BYTES_OTHER)
	return dir


func _earned(app: AppService) -> Array[StringName]:
	var out: Array[StringName] = []
	for id: StringName in Trophies.IDS:
		if app.trophies.is_earned(id):
			out.append(id)
	return out


func test_an_old_save_gets_its_trophies_quietly() -> void:
	var dir: String = _old_folder("startup_old", 8, 4, 5)
	var app: AppService = _app(dir)
	# 12 solved, Beginner and Medium, all five lessons.
	var expected: Array[StringName] = [&"first_solve", &"solve_beginner", &"solve_medium", &"solved_10", &"graduate"]
	assert_eq(_earned(app), expected)
	for id: StringName in expected:
		assert_eq(app.trophies.earned_date(id), TODAY)
	var written: Trophies = Trophies.from_dict(SaveStore.read(app.path_of(AppService.TROPHIES_FILE), SaveStore.MAX_BYTES_OTHER))
	assert_eq(written.earned_count(), expected.size(), "saved")
	app.free()
	Fx.wipe(dir)


func test_a_second_start_adds_nothing() -> void:
	var dir: String = _old_folder("startup_twice", 3, 0, 2)
	var first: AppService = _app(dir, "2026-12-02")
	var before: Array[StringName] = _earned(first)
	assert_eq(before, [&"first_solve", &"solve_beginner"] as Array[StringName])
	first.free()
	var second: AppService = _app(dir, "2026-12-09")
	assert_eq(_earned(second), before)
	assert_eq(second.trophies.earned_date(&"first_solve"), "2026-12-02", "the first date stays")
	second.free()
	Fx.wipe(dir)


func test_no_date_gives_the_empty_date_and_a_fresh_folder_earns_nothing() -> void:
	var dir: String = _old_folder("startup_nodate", 1, 0, 0)
	var app: AppService = AppService.new()
	app.save_dir = dir
	app.use_thread = false
	app.date_source = Callable()
	app.load_all()
	assert_true(app.trophies.is_earned(&"first_solve"))
	assert_eq(app.trophies.earned_date(&"first_solve"), "")
	app.free()
	Fx.wipe(dir)
	var empty: String = Fx.fresh_dir("startup_empty")
	var fresh: AppService = _app(empty)
	assert_eq(fresh.trophies.earned_count(), 0)
	fresh.free()
	Fx.wipe(empty)


func test_the_next_completion_announces_only_what_it_earns() -> void:
	var dir: String = _old_folder("startup_next", 8, 4, 5)
	var app: AppService = _app(dir)
	assert_false(app.trophies.is_earned(&"solve_easy"))
	app.start_new_puzzle(Levels.EASY)
	app.session.add_time(10.0)
	Fx.solve(app.session)
	var result: CompletionResult = app.on_puzzle_completed()
	assert_true(result.new_trophies.has(&"solve_easy"), "a new trophy is announced")
	assert_false(result.new_trophies.has(&"first_solve"), "an old one is not")
	assert_false(result.new_trophies.has(&"graduate"))
	assert_false(result.new_trophies.has(&"solved_10"))
	assert_false(result.new_trophies.has(&"solve_beginner"))
	# Trophies that need this completion's details are earned now, as announced.
	assert_true(result.new_trophies.has(&"no_hints"))
	app.free()
	Fx.wipe(dir)


func test_details_trophies_stay_locked_at_startup() -> void:
	# A save that would have earned them in 1.0 still does not hold them.
	var dir: String = _old_folder("startup_details", 60, 60, 5)
	var app: AppService = _app(dir)
	for id: StringName in [&"no_hints", &"expert_no_hints", &"speedy", &"high_score"]:
		assert_false(app.trophies.is_earned(id), String(id))
	assert_true(app.trophies.is_earned(&"solved_50"))
	app.free()
	Fx.wipe(dir)
