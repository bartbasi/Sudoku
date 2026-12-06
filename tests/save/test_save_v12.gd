extends "res://tests/unit_test.gd"
## Save data added in version 1.2 (ARCHITECTURE 18.7, "Save"): career.json,
## history.json, settings.json's strict_mode and show_timer, and puzzle.json's
## strict, mistakes, own puzzle id, grade and hints. Corrupt, truncated,
## wrong typed and out of range data falls back safely and never crashes.
## Files are JSON only; nothing here can create an object from a file.

const Fx := preload("res://tests/save/save_fixtures.gd")

var _dirs: Array[String] = []


func _app(dir: String) -> AppService:
	var app: AppService = AppService.new()
	app.save_dir = dir
	app.use_thread = false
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


func _write_session(dir: String, data: Dictionary) -> void:
	SaveStore.write(dir.path_join(AppService.PUZZLE_FILE), data, SaveStore.MAX_BYTES_PUZZLE)


## A valid own puzzle session (a real puzzle's givens, graded by the check).
func _own() -> GameSession:
	var givens: PackedInt32Array = PuzzleSource.get_puzzle(Levels.BEGINNER, 7).givens
	var check: CustomCheck = CustomPuzzle.check(givens)
	return GameSession.create_own(check.puzzle.id, check.puzzle.level, check.puzzle.givens, check.puzzle.solution, false)


# career.json -----------------------------------------------------------------------------

func test_career_round_trips_through_the_file() -> void:
	var dir: String = _dir("v12s_career")
	var app: AppService = _app(dir)
	app.career.add(400, 3)
	app.career.add(150, 1)
	app.save_all()
	var back: AppService = _app(dir)
	assert_eq(back.career.lifetime_points(), 550)
	assert_eq(back.career.lifetime_stars(), 4)
	back.free()
	app.free()
	_wipe()


func test_damaged_career_files_fall_back_and_are_rewritten() -> void:
	var texts: Array[String] = [
		"", "{", "{\"format\": 1, \"data\": {\"points\": 5, \"st", "not json at all", "\u0001\u0002\u0003",
		Fx.wrap([1, 2]), Fx.wrap("x"), Fx.wrap(7), Fx.wrap(null), Fx.wrap({}),
		Fx.wrap({"points": 5}), Fx.wrap({"stars": 5}),
		Fx.wrap({"points": -1, "stars": 0}), Fx.wrap({"points": 0, "stars": -1}),
		Fx.wrap({"points": 1.5, "stars": 0}), Fx.wrap({"points": 0, "stars": 0.5}),
		Fx.wrap({"points": "12", "stars": 0}), Fx.wrap({"points": true, "stars": 0}),
		Fx.wrap({"points": [1], "stars": {}}), Fx.wrap({"points": null, "stars": null}),
		"{\"format\": 2, \"data\": {\"points\": 5, \"stars\": 5}}",
		"{\"format\": 1, \"data\": {\"points\": 5, \"stars\": 5}} trailing",
	]
	for i: int in texts.size():
		var dir: String = _dir("v12s_career_bad")
		Fx.write_text(dir.path_join(AppService.CAREER_FILE), texts[i])
		var app: AppService = _app(dir)
		assert_eq(app.career.lifetime_points(), 0, "case %d: the scoreboard is empty, so 0" % i)
		assert_eq(app.career.lifetime_stars(), 0, "case %d" % i)
		var fixed: Variant = SaveStore.read(dir.path_join(AppService.CAREER_FILE), SaveStore.MAX_BYTES_OTHER)
		assert_true(fixed is Dictionary, "case %d: a valid file is written at once" % i)
		app.free()
		Fx.wipe(dir)
	_wipe()


func test_career_numbers_above_the_cap_are_held_to_it() -> void:
	var dir: String = _dir("v12s_career_cap")
	SaveStore.write(dir.path_join(AppService.CAREER_FILE), {"points": 9000000000000000, "stars": 9000000000000}, SaveStore.MAX_BYTES_OTHER)
	var app: AppService = _app(dir)
	assert_eq(app.career.lifetime_points(), Career.MAX_POINTS)
	assert_eq(app.career.lifetime_stars(), Career.MAX_STARS)
	app.career.add(2000, 3)
	assert_eq(app.career.lifetime_points(), Career.MAX_POINTS, "sums stop at the cap, never wrap")
	app.free()
	_wipe()


func test_an_oversized_career_file_is_ignored() -> void:
	var dir: String = _dir("v12s_career_big")
	Fx.write_text(dir.path_join(AppService.CAREER_FILE), "{\"format\": 1, \"data\": {\"points\": 1, \"stars\": 1, \"pad\": \"" + "x".repeat(SaveStore.MAX_BYTES_OTHER) + "\"}}")
	var app: AppService = _app(dir)
	assert_eq(app.career.lifetime_points(), 0)
	assert_eq(app.career.lifetime_stars(), 0)
	app.free()
	_wipe()


# history.json -----------------------------------------------------------------------------

func test_history_round_trips_and_keeps_the_last_20() -> void:
	var dir: String = _dir("v12s_hist")
	var app: AppService = _app(dir)
	for i: int in 25:
		app.history.add(Levels.HARD, 100 + i)
	app.history.add(Levels.BEGINNER, 33)
	app.save_all()
	var back: AppService = _app(dir)
	var times: PackedInt32Array = back.history.times(Levels.HARD)
	assert_eq(times.size(), SolveHistory.PER_LEVEL)
	assert_eq(times[0], 105, "the oldest five went")
	assert_eq(times[19], 124, "the newest is last")
	assert_eq(back.history.times(Levels.BEGINNER), PackedInt32Array([33]))
	back.free()
	app.free()
	_wipe()


func test_damaged_history_files_give_an_empty_chart() -> void:
	var texts: Array[String] = [
		"", "[", "garbage", Fx.wrap(null), Fx.wrap([1]), Fx.wrap("x"), Fx.wrap({}), Fx.wrap({"levels": 5}), Fx.wrap({"levels": {}}),
		Fx.wrap({"levels": [[], [], [], []]}), Fx.wrap({"levels": [[], [], [], [], [], []]}),
		Fx.wrap({"levels": [5, 5, 5, 5, 5]}), Fx.wrap({"levels": "abcde"}),
	]
	for i: int in texts.size():
		var dir: String = _dir("v12s_hist_bad")
		Fx.write_text(dir.path_join(AppService.HISTORY_FILE), texts[i])
		var app: AppService = _app(dir)
		for level: int in Levels.COUNT:
			assert_eq(app.history.times(level).size(), 0, "case %d level %d" % [i, level])
		app.free()
		Fx.wipe(dir)
	_wipe()


func test_bad_values_inside_a_history_list_are_dropped() -> void:
	var dir: String = _dir("v12s_hist_values")
	var big: Array = []
	for i: int in 30:
		big.append(10 + i)
	var lists: Array = [
		[60, "x", -5, 1.5, null, true, [1], {}, 1000000001, 75],
		big, [], [0, 1000000000], [], [],
	]
	SaveStore.write(dir.path_join(AppService.HISTORY_FILE), {"levels": lists.slice(0, 5)}, SaveStore.MAX_BYTES_OTHER)
	var app: AppService = _app(dir)
	assert_eq(app.history.times(0), PackedInt32Array([60, 75]), "only whole numbers 0 to 1e9 stay")
	assert_eq(app.history.times(1).size(), 20, "cut to the last 20")
	assert_eq(app.history.times(1)[19], 39)
	assert_eq(app.history.times(3), PackedInt32Array([0, 1000000000]))
	app.free()
	_wipe()


# settings.json ------------------------------------------------------------------------------

func test_strict_mode_and_show_timer_defaults_and_wrong_types() -> void:
	var dir: String = _dir("v12s_settings")
	var fresh: AppService = _app(dir)
	assert_false(fresh.settings.strict_mode, "off at first")
	assert_true(fresh.settings.show_timer, "on at first")
	fresh.free()
	var cases: Array = ["yes", 1, 0, null, [true], {"a": 1}, 1.0]
	for i: int in cases.size():
		var d: String = _dir("v12s_settings_bad")
		SaveStore.write(d.path_join(AppService.SETTINGS_FILE), {"strict_mode": cases[i], "show_timer": cases[i], "sound": false}, SaveStore.MAX_BYTES_OTHER)
		var app: AppService = _app(d)
		assert_false(app.settings.strict_mode, "case %d: a wrong type is the default" % i)
		assert_true(app.settings.show_timer, "case %d: a wrong type is the default" % i)
		assert_false(app.settings.sound, "case %d: the rest still loads" % i)
		app.free()
	# A 1.1 file has neither key.
	SaveStore.write(dir.path_join(AppService.SETTINGS_FILE), {"sound": true}, SaveStore.MAX_BYTES_OTHER)
	var old: AppService = _app(dir)
	assert_false(old.settings.strict_mode)
	assert_true(old.settings.show_timer)
	old.free()
	_wipe()


func test_strict_mode_and_show_timer_round_trip() -> void:
	var dir: String = _dir("v12s_settings_rt")
	var app: AppService = _app(dir)
	app.set_strict_mode(true)
	app.set_show_timer(false)
	var back: AppService = _app(dir)
	assert_true(back.settings.strict_mode)
	assert_false(back.settings.show_timer)
	back.free()
	app.free()
	_wipe()


# puzzle.json: strict, mistakes and an own puzzle --------------------------------------------------

func test_a_strict_session_with_mistakes_round_trips() -> void:
	var dir: String = _dir("v12s_strict")
	var app: AppService = _app(dir)
	app.set_strict_mode(true)
	app.start_new_puzzle(Levels.EASY)
	var made: GameSession = app.session
	var cell: int = Fx.empty_cells(made)[0]
	made.select(cell)
	made.press_digit(made.solution[cell] % 9 + 1)
	assert_eq(made.mistakes, 1)
	var back: AppService = _app(dir)
	assert_true(back.session != null)
	assert_true(back.session.strict)
	assert_eq(back.session.mistakes, 1)
	assert_eq(back.session.board.digits, made.board.digits)
	back.free()
	app.free()
	_wipe()


func test_an_own_puzzle_with_hints_strict_and_time_round_trips() -> void:
	var dir: String = _dir("v12s_own_rt")
	var app: AppService = _app(dir)
	app.call(&"_open_session", _own())
	var made: GameSession = app.session
	made.strict = true
	for i: int in 7:
		made.buy_hint(NextStep.find(made.solution, made.board, false))
		made.close_hint()
	made.add_time(125.0)
	app.save_session()
	var back: AppService = _app(dir)
	assert_true(back.session != null and back.session.is_own())
	assert_eq(back.session.hints_bought, 7, "past the ordinary cap of 5")
	assert_eq(back.session.elapsed_seconds(), 125)
	assert_true(back.session.strict)
	assert_eq(back.session.puzzle_id, made.puzzle_id)
	assert_eq(back.session.level, made.level)
	back.free()
	app.free()
	_wipe()


## One broken field at a time on a valid own puzzle: none of them loads.
func test_wrong_typed_and_out_of_range_own_puzzle_fields_give_no_puzzle() -> void:
	var valid: Dictionary = _own().to_dict()
	var id: String = valid["puzzle_id"]
	var swapped: String = id.substr(0, 1) + ("1" if id[1] != "1" else "2") + id.substr(2)
	var cases: Array[Array] = [
		["strict", "yes"], ["strict", 1], ["strict", null], ["strict", []],
		["mistakes", 3], ["mistakes", 4], ["mistakes", -1], ["mistakes", "1"], ["mistakes", 1.5], ["mistakes", 1],
		["puzzle_id", id.substr(0, 81)], ["puzzle_id", id + "0"], ["puzzle_id", "c" + "x".repeat(81)], ["puzzle_id", "d" + id.substr(1)],
		["puzzle_id", swapped], ["puzzle_id", 5], ["puzzle_id", null], ["puzzle_id", "c"],
		["level", 6], ["level", -1], ["level", "2"], ["level", 2.5], ["level", null],
		["hints_bought", 1000], ["hints_bought", -1], ["hints_bought", "3"], ["hints_bought", 2.5],
	]
	for i: int in cases.size():
		var data: Dictionary = valid.duplicate(true)
		data[cases[i][0]] = cases[i][1]
		# "mistakes": 1 is only wrong because strict is false in this session.
		var dir: String = _dir("v12s_own_bad")
		_write_session(dir, data)
		var app: AppService = _app(dir)
		assert_false(app.has_puzzle_in_progress(), "case %d: %s = %s" % [i, cases[i][0], cases[i][1]])
		app.free()
		Fx.wipe(dir)
	_wipe()


func test_ordinary_ids_keep_their_old_limits() -> void:
	var good: Dictionary = Fx.played_session().to_dict()
	var cases: Array[Array] = [["level", 5], ["hints_bought", 6], ["level", -1]]
	for i: int in cases.size():
		var data: Dictionary = good.duplicate(true)
		data[cases[i][0]] = cases[i][1]
		assert_true(GameSession.from_dict(data) == null, "case %d: %s = %s" % [i, cases[i][0], cases[i][1]])
	assert_true(GameSession.from_dict(good) != null, "the unchanged save loads")


func test_a_1_1_puzzle_save_without_the_new_keys_loads_as_not_strict() -> void:
	var dir: String = _dir("v12s_old")
	var data: Dictionary = Fx.played_session().to_dict()
	data.erase("strict")
	data.erase("mistakes")
	_write_session(dir, data)
	var app: AppService = _app(dir)
	assert_true(app.has_puzzle_in_progress())
	assert_false(app.session.strict)
	assert_eq(app.session.mistakes, 0)
	app.free()
	_wipe()


func test_a_saved_session_that_is_over_never_loads() -> void:
	# The third mistake is never saved; a file that claims it is refused.
	var dir: String = _dir("v12s_over")
	var data: Dictionary = Fx.played_session().to_dict()
	data["strict"] = true
	data["mistakes"] = 3
	_write_session(dir, data)
	var app: AppService = _app(dir)
	assert_false(app.has_puzzle_in_progress())
	app.free()
	_wipe()


func test_every_truncation_of_a_saved_own_puzzle_gives_no_puzzle() -> void:
	var dir: String = _dir("v12s_own_trunc")
	var app: AppService = _app(dir)
	app.call(&"_open_session", _own())
	app.save_session()
	var full: String = Fx.read_text(dir.path_join(AppService.PUZZLE_FILE))
	assert_true(full.length() > 200)
	app.free()
	var step: int = maxi(1, full.length() / 40)
	for cut: int in range(0, full.length() - 1, step):
		Fx.write_text(dir.path_join(AppService.PUZZLE_FILE), full.substr(0, cut))
		var back: AppService = _app(dir)
		assert_false(back.has_puzzle_in_progress(), "cut at %d" % cut)
		back.free()
	_wipe()


# The over session is never written -----------------------------------------------------------------

func test_the_third_mistake_leaves_no_puzzle_file_and_no_other_change() -> void:
	var dir: String = _dir("v12s_over_file")
	var app: AppService = _app(dir)
	app.set_strict_mode(true)
	app.start_new_puzzle(Levels.EASY)
	var made: GameSession = app.session
	var made_stats: String = FileAccess.get_file_as_string(dir.path_join(AppService.STATS_FILE))
	var wrong: int = 0
	for cell: int in Sudoku.CELLS:
		if wrong < 3 and made.board.digits[cell] == 0:
			made.select(cell)
			made.press_digit(made.solution[cell] % 9 + 1)
			wrong += 1
	assert_true(made.is_over())
	assert_false(FileAccess.file_exists(dir.path_join(AppService.PUZZLE_FILE)))
	assert_eq(FileAccess.get_file_as_string(dir.path_join(AppService.STATS_FILE)), made_stats, "stats are not touched")
	for file_name: String in [AppService.SCORES_FILE, AppService.TROPHIES_FILE, AppService.HISTORY_FILE]:
		assert_false(FileAccess.file_exists(dir.path_join(file_name)), file_name + " is not written")
	app.save_all()
	assert_false(FileAccess.file_exists(dir.path_join(AppService.PUZZLE_FILE)), "not by a save on losing focus either")
	app.free()
	_wipe()


# The transaction -------------------------------------------------------------------------------------

func test_the_transaction_carries_the_six_completion_files() -> void:
	assert_eq(SaveTransaction.FILES.size(), 6)
	for file_name: String in ["stats.json", "scores.json", "daily.json", "trophies.json", "career.json", "history.json"]:
		assert_true(SaveTransaction.FILES.has(file_name), file_name)
		assert_true(file_name == AppService.STATS_FILE or file_name == AppService.SCORES_FILE or file_name == AppService.DAILY_FILE
			or file_name == AppService.TROPHIES_FILE or file_name == AppService.CAREER_FILE or file_name == AppService.HISTORY_FILE)
	assert_false(SaveTransaction.FILES.has("settings.json"))
	assert_false(SaveTransaction.FILES.has("puzzle.json"))
	assert_false(SaveTransaction.FILES.has("lessons.json"))


# JSON only, in user:// ---------------------------------------------------------------------------------

func test_the_save_code_never_uses_a_loader_that_makes_objects() -> void:
	var forbidden: PackedStringArray = ["str_to_var", "bytes_to_var", "var_to_bytes", "get_var(", "store_var", "ResourceLoader.load", "ResourceSaver"]
	var paths: PackedStringArray = ["res://src/save/save_store.gd", "res://src/save/save_writer.gd", "res://src/save/save_transaction.gd", "res://src/ui/app.gd"]
	for path: String in paths:
		var text: String = FileAccess.get_file_as_string(path)
		assert_true(text.length() > 100, path)
		for token: String in forbidden:
			assert_false(text.contains(token), "%s uses %s" % [path, token])
	var app: AppService = AppService.new()
	assert_eq(app.save_dir, "user://", "files live in user://")
	app.free()
