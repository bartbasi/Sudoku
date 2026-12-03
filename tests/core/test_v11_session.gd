extends "res://tests/unit_test.gd"
## Version 1.1 additions to Board, GameSession, ActionResult, Settings, Stats
## and CompletionResult (ARCHITECTURE 17.2 and 17.10).

const F := preload("res://tests/core/core_fixtures.gd")

# SOLUTION_B row 1 is 735146892: cell 0 holds 7. Cell 40 (r5c5) is far away.
const CORNER := 0
const MIDDLE := 40


func _json(value: Variant) -> Variant:
	return JSON.parse_string(JSON.stringify(value))


func _groups(result: ActionResult) -> Array:
	return Array(result.completed_groups)


# Board ------------------------------------------------------------------------

func test_digit_counts() -> void:
	var board: Board = Board.create(F.position_b_givens())
	var counts: PackedInt32Array = board.digit_counts()
	assert_eq(counts.size(), 10)
	assert_eq(counts[0], 74, "81 minus 7 givens")
	assert_eq(counts[9], 1)
	assert_eq(counts[3], 2)
	assert_eq(counts[4], 2)
	assert_eq(counts[1], 0)
	var full: Board = Board.create(F.solution_b())
	counts = full.digit_counts()
	assert_eq(counts[0], 0)
	for d: int in range(1, 10):
		assert_eq(counts[d], 9)
	# A wrong board can hold more than nine of a digit.
	var many: Board = Board.create(F.empty_grid())
	many.digits.fill(5)
	assert_eq(many.digit_counts()[5], 81)


func test_is_group_complete() -> void:
	var board: Board = Board.create(F.solution_b())
	for group: int in Sudoku.GROUPS:
		assert_true(board.is_group_complete(group), "group %d" % group)
	assert_false(board.is_group_complete(-1))
	assert_false(board.is_group_complete(27))
	board.digits[CORNER] = 0
	assert_false(board.is_group_complete(0), "box 0 has a gap")
	assert_false(board.is_group_complete(9), "row 1")
	assert_false(board.is_group_complete(18), "column 1")
	assert_true(board.is_group_complete(10), "row 2 is untouched")
	board.digits[CORNER] = 3
	assert_false(board.is_group_complete(9), "a repeated digit is not complete")
	assert_false(board.is_group_complete(0))


# completed_groups -------------------------------------------------------------

func test_row_column_and_box_at_once() -> void:
	var session: GameSession = F.session_with_holes([CORNER, MIDDLE])
	var result: ActionResult = F.place(session, CORNER, 7)
	assert_true(result.applied)
	assert_eq(_groups(result), [0, 9, 18], "box 1, row 1, column 1")
	assert_false(result.completed, "the board is not full")


func test_a_later_cell_reports_its_own_groups() -> void:
	var session: GameSession = F.session_with_holes([CORNER, MIDDLE])
	var result: ActionResult = F.place(session, MIDDLE, F.solution_b()[MIDDLE])
	assert_eq(_groups(result), [4, 13, 22], "box 5, row 5, column 5")


func test_only_the_groups_that_close() -> void:
	# Two holes in row 1 (cells 0 and 5): placing the first completes nothing
	# in the row. Cell 0 and cell 9 share box 0 and column 1, not the row.
	var session: GameSession = F.session_with_holes([0, 5, 9])
	assert_eq(_groups(F.place(session, 0, 7)), [], "the row, box and column each still have a gap")
	assert_eq(_groups(F.place(session, 9, F.solution_b()[9])), [0, 10, 18], "box, the row of cell 9 and column close")


func test_repeated_digit_does_not_count() -> void:
	var session: GameSession = F.session_with_holes([CORNER, MIDDLE])
	var result: ActionResult = F.place(session, CORNER, 3)
	assert_eq(_groups(result), [], "row, column and box hold a repeat")
	assert_true(result.applied)


func test_replace_fixes_a_group() -> void:
	var session: GameSession = F.session_with_holes([CORNER, MIDDLE])
	F.place(session, CORNER, 3)
	var result: ActionResult = F.place(session, CORNER, 7)
	assert_eq(_groups(result), [0, 9, 18], "a replace that completes groups reports them")


func test_replace_in_a_complete_group_breaks_it_and_reports_none() -> void:
	var session: GameSession = F.session_with_holes([CORNER, MIDDLE])
	F.place(session, CORNER, 7)
	var broke: ActionResult = F.place(session, CORNER, 1)
	assert_eq(_groups(broke), [])
	var again: ActionResult = F.place(session, CORNER, 7)
	assert_eq(_groups(again), [0, 9, 18], "complete again after being broken")
	var same: ActionResult = F.place(session, CORNER, 7)
	assert_false(same.applied, "the same digit again does nothing")
	assert_eq(_groups(same), [])


func test_erase_undo_and_cross_report_none() -> void:
	var session: GameSession = F.session_with_holes([CORNER, MIDDLE])
	F.place(session, CORNER, 7)
	assert_eq(_groups(F.erase_at(session, CORNER)), [])
	var undone: ActionResult = session.undo()
	assert_true(undone.applied)
	assert_eq(_groups(undone), [], "undo of an erase brings the digit back and reports none")
	F.place(session, CORNER, 7)
	assert_eq(_groups(F.cross(session, MIDDLE, 4)), [])
	assert_eq(_groups(session.undo()), [])
	assert_eq(_groups(session.undo()), [])


func test_closing_the_last_cell_reports_groups_and_completes() -> void:
	var session: GameSession = F.session_with_holes([CORNER])
	var result: ActionResult = F.place(session, CORNER, 7)
	assert_true(result.completed)
	assert_eq(_groups(result), [0, 9, 18])


func test_auto_cross_does_not_change_groups() -> void:
	var session: GameSession = F.session_with_holes([CORNER, MIDDLE])
	session.set_auto_cross(true)
	assert_eq(_groups(F.place(session, CORNER, 7)), [0, 9, 18])


func test_lessons_report_groups_too() -> void:
	var board: Board = Board.create(F.solution_b())
	board.givens[CORNER] = 0
	board.digits[CORNER] = 0
	var session: GameSession = GameSession.for_lesson(board, GameSession.Mode.PLACE, CORNER)
	var result: ActionResult = session.press_digit(7)
	assert_true(result.applied)
	assert_eq(_groups(result), [0, 9, 18])
	assert_false(result.completed, "a lesson never completes")


# daily_date -------------------------------------------------------------------

func test_daily_date_default_and_round_trip() -> void:
	var session: GameSession = F.session_b(false)
	assert_eq(session.daily_date, "")
	assert_eq(session.to_dict()["daily"], "")
	session.daily_date = "2026-12-02"
	var loaded: GameSession = GameSession.from_dict(_json(session.to_dict()))
	assert_true(loaded != null)
	assert_eq(loaded.daily_date, "2026-12-02")
	var snapshot: Dictionary = GameSession.snapshot_to_dict(session.save_snapshot())
	assert_eq(snapshot["daily"], "2026-12-02")
	assert_eq(snapshot, session.to_dict())
	var plain: GameSession = GameSession.from_dict(_json(F.session_b(false).to_dict()))
	assert_eq(plain.daily_date, "")


func test_old_save_without_daily_key() -> void:
	var data: Dictionary = F.session_b(false).to_dict()
	data.erase("daily")
	var loaded: GameSession = GameSession.from_dict(_json(data))
	assert_true(loaded != null)
	assert_eq(loaded.daily_date, "")


func test_bad_daily_value_is_refused() -> void:
	for bad: Variant in ["2026-13-01", "2026-1-5", 20261202, null, true, [], "x", "2199-12-32"]:
		var data: Dictionary = F.session_b(false).to_dict()
		data["daily"] = bad
		assert_eq(GameSession.from_dict(_json(data)), null, str(bad))


# Settings ---------------------------------------------------------------------

func test_every_skin_id_loads() -> void:
	assert_eq(Settings.SKIN_IDS.size(), 5)
	for id: StringName in [&"pop_light", &"pop_dark", &"pop_mint", &"pop_grape", &"pop_ocean"]:
		assert_true(Settings.SKIN_IDS.has(id))
		var loaded: Settings = Settings.from_dict({"skin_id": String(id)})
		assert_eq(loaded.skin_id, id)
		assert_eq(Settings.from_dict(_json(loaded.to_dict())).skin_id, id)
	assert_eq(Settings.from_dict({"skin_id": "pop_neon"}).skin_id, &"pop_light", "unknown falls back")
	assert_eq(Settings.from_dict({"skin_id": 3}).skin_id, &"pop_light")


func test_faint_candidates() -> void:
	assert_false(Settings.new().faint_candidates, "off by default")
	var settings: Settings = Settings.new()
	settings.faint_candidates = true
	assert_eq(settings.to_dict()["faint_candidates"], true)
	assert_true(Settings.from_dict(_json(settings.to_dict())).faint_candidates, "round trip")
	assert_false(Settings.from_dict(Settings.new().to_dict()).faint_candidates)
	var old: Dictionary = settings.to_dict()
	old.erase("faint_candidates")
	assert_false(Settings.from_dict(old).faint_candidates, "an older file has no key")
	for bad: Variant in [1, "true", null, 1.0, [], {}]:
		var data: Dictionary = settings.to_dict()
		data["faint_candidates"] = bad
		var loaded: Settings = Settings.from_dict(data)
		assert_false(loaded.faint_candidates, "wrong type %s" % str(bad))
		assert_eq(loaded.sound, true)
	assert_false(Settings.from_dict(null).faint_candidates)


# Stats and CompletionResult ---------------------------------------------------

func test_total_completed() -> void:
	var stats: Stats = Stats.new()
	assert_eq(stats.total_completed(), 0)
	stats.record_start(0)
	stats.record_completion(0, 100, 50)
	stats.record_start(4)
	stats.record_completion(4, 100, 50)
	stats.record_start(4)
	stats.record_completion(4, 100, 50)
	assert_eq(stats.total_completed(), 3)
	assert_eq(Stats.from_dict(_json(stats.to_dict())).total_completed(), 3)
	stats.reset(-1)
	assert_eq(stats.total_completed(), 0)


func test_completion_result_defaults() -> void:
	var result: CompletionResult = CompletionResult.new()
	assert_eq(result.rank, 0)
	assert_eq(result.total_score, 0)
	assert_eq(result.daily_date, "")
	assert_eq(result.streak, 0)
	assert_false(result.first_solve_of_day)
	assert_eq(result.new_trophies.size(), 0)
	result.new_trophies.append(&"speedy")
	assert_eq(result.new_trophies.size(), 1)
