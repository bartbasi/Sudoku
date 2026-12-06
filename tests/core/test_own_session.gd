extends "res://tests/unit_test.gd"
## An own puzzle's session (GDD 27, AT-143 and AT-145 core parts, AT-146 core
## part): no score, free hints, grades 0 to 5, saving, counts_for_records.

const F := preload("res://tests/core/core_fixtures.gd")
const DataCheck_ := preload("res://src/core/data_check.gd")


func _id(givens: PackedInt32Array) -> String:
	return "c" + DataCheck_.ints_to_text(givens)


func _own(grade: int, auto_cross: bool = false, strict: bool = false) -> GameSession:
	var givens: PackedInt32Array = F.position_b_givens()
	return GameSession.create_own(_id(givens), grade, givens, F.solution_b(), auto_cross, strict)


## An own puzzle that is the solution with these cells left empty.
func _own_with_holes(holes: Array[int], grade: int = Levels.MEDIUM, strict: bool = false) -> GameSession:
	var solution: PackedInt32Array = F.solution_b()
	var givens: PackedInt32Array = solution.duplicate()
	for cell: int in holes:
		givens[cell] = 0
	return GameSession.create_own(_id(givens), grade, givens, solution, false, strict)


func _hint() -> Hint:
	var h: Hint = Hint.new()
	h.technique = &"hidden_single"
	h.text = "A hint."
	return h


func test_every_grade_makes_a_session() -> void:
	var names: Array[String] = ["Beginner", "Easy", "Medium", "Hard", "Expert", "Beyond Expert"]
	for grade: int in range(0, 6):
		var s: GameSession = _own(grade)
		assert_ne(s, null, "grade %d" % grade)
		assert_true(s.is_own())
		assert_eq(s.level, grade)
		assert_eq(s.level_label(), names[grade])
		assert_false(s.counts_for_records(), "an own puzzle of grade %d earns nothing" % grade)
		assert_eq(s.puzzle_id.length(), 82)
		assert_false(s.strict)


func test_no_score_and_free_hints_for_every_grade() -> void:
	for grade: int in range(0, 6):
		var s: GameSession = _own(grade)
		assert_eq(s.score(), 0, "no score, grade %d" % grade)
		assert_eq(s.hint_cost(), 0)
		assert_eq(s.time_bonus(), 0)
		assert_eq(s.final_score(), 0)
		assert_true(s.can_buy_hint(), "the Hint button is never disabled by a score")
		for i: int in 3:
			assert_true(s.buy_hint(_hint()))
			assert_eq(s.score(), 0)
			assert_eq(s.hints_bought, i + 1)
			assert_false(s.can_buy_hint(), "disabled while a hint is on screen")
			s.close_hint()
			assert_true(s.can_buy_hint())
		assert_eq(s.hints_bought, 3, "hints used, for the completion screen")


func test_hints_stop_at_999_not_at_5() -> void:
	var s: GameSession = _own(Levels.HARD)
	for i: int in 6:
		assert_true(s.buy_hint(_hint()), "hint %d is past the ordinary cap of 5" % (i + 1))
		s.close_hint()
	assert_eq(s.hints_bought, 6)
	s.hints_bought = GameSession.MAX_OWN_HINTS - 1
	assert_true(s.buy_hint(_hint()))
	s.close_hint()
	assert_eq(s.hints_bought, GameSession.MAX_OWN_HINTS)
	assert_false(s.can_buy_hint(), "the count stops at 999")
	assert_false(s.buy_hint(_hint()))
	assert_eq(s.hints_bought, 999)
	assert_eq(s.score(), 0)


func test_an_ordinary_puzzle_is_unchanged() -> void:
	var s: GameSession = F.session_b(false)
	assert_false(s.is_own())
	assert_true(s.counts_for_records())
	assert_eq(s.level_label(), "Beginner")
	assert_eq(s.score(), 100)
	assert_eq(s.hint_cost(), 20)
	for i: int in 5:
		assert_true(s.buy_hint(_hint()))
		s.close_hint()
	assert_eq(s.score(), 0)
	assert_false(s.can_buy_hint(), "five hints use all the points")
	var hard: GameSession = GameSession.create("1.3.9", Levels.HARD, F.position_b_givens(), F.solution_b(), false)
	assert_eq(hard.level_label(), "Hard")
	assert_eq(hard.hint_cost(), 140)


func test_completion_gives_no_score_even_after_time() -> void:
	var a: int = F.rc(1, 1)
	var b: int = F.rc(1, 2)
	var s: GameSession = _own_with_holes([a, b], Levels.BEGINNER)
	s.add_time(70.0)
	var seen: Array = []
	s.completed.connect(func(seconds: int, score: int) -> void: seen.append([seconds, score]))
	var solution: PackedInt32Array = F.solution_b()
	F.place(s, a, solution[a])
	var r: ActionResult = F.place(s, b, solution[b])
	assert_true(r.completed)
	assert_true(s.is_completed)
	assert_eq(seen, [[70, 0]])
	assert_eq(s.elapsed_seconds(), 70)
	assert_eq(s.time_bonus(), 0, "a fast own puzzle earns nothing")
	assert_eq(s.final_score(), 0)
	assert_eq(s.score(), 0)
	assert_false(s.counts_for_records())
	# The same board as an ordinary Beginner puzzle does score.
	var ordinary: GameSession = F.session_with_holes([a, b])
	ordinary.add_time(70.0)
	F.place(ordinary, a, solution[a])
	F.place(ordinary, b, solution[b])
	assert_true(ordinary.final_score() > 100)


func test_the_timer_runs_for_an_own_puzzle() -> void:
	var s: GameSession = _own(Levels.EASY)
	s.add_time(12.5)
	assert_eq(s.elapsed_seconds(), 12)


func test_create_own_refuses_bad_input() -> void:
	var givens: PackedInt32Array = F.position_b_givens()
	var good_id: String = _id(givens)
	var solution: PackedInt32Array = F.solution_b()
	assert_ne(GameSession.create_own(good_id, 0, givens, solution, false), null)
	# Grades outside 0 to 5.
	for grade: int in [-1, 6, 9, -50]:
		assert_eq(GameSession.create_own(good_id, grade, givens, solution, false), null, "grade %d" % grade)
	# An id that is not a custom id.
	for bad_id: String in ["", "1.0.7", "c", "c" + "0".repeat(80), "c" + "0".repeat(82), "d" + good_id.substr(1), good_id.substr(1), "c" + "x".repeat(81)]:
		assert_eq(GameSession.create_own(bad_id, 0, givens, solution, false), null, bad_id.substr(0, 12))
	# The 81 digits of the id must equal the givens.
	var other: PackedInt32Array = givens.duplicate()
	other[F.rc(1, 1)] = 5
	assert_eq(GameSession.create_own(_id(other), 0, givens, solution, false), null)
	assert_eq(GameSession.create_own(good_id, 0, other, solution, false), null)
	# Givens that are not a grid.
	assert_eq(GameSession.create_own(good_id, 0, PackedInt32Array([1, 2, 3]), solution, false), null)
	# A solution that does not fit the givens, or is not complete.
	var wrong: PackedInt32Array = solution.duplicate()
	wrong[F.rc(5, 1)] = 1
	assert_eq(GameSession.create_own(good_id, 0, givens, wrong, false), null)
	assert_eq(GameSession.create_own(good_id, 0, givens, PackedInt32Array(), false), null)
	assert_eq(GameSession.create_own(good_id, 0, givens, F.empty_grid(), false), null)


func test_create_refuses_a_custom_id_and_grade_5() -> void:
	var givens: PackedInt32Array = F.position_b_givens()
	assert_eq(GameSession.create(_id(givens), Levels.EASY, givens, F.solution_b(), false), null, "an ordinary session is never an own one")
	assert_eq(GameSession.create("1.0.7", Levels.BEYOND, givens, F.solution_b(), false), null, "Beyond is not a level")
	assert_eq(GameSession.create("1.0.7", 6, givens, F.solution_b(), false), null)


func test_auto_cross_and_strict_in_an_own_puzzle() -> void:
	var s: GameSession = _own(Levels.MEDIUM, true, true)
	assert_true(s.strict)
	assert_true(s.auto_cross)
	assert_eq(s.board.mark(F.rc(5, 5), 9), Board.Mark.CROSSED_AUTO)
	# It counts mistakes and ends at the third, with nothing to record.
	var e: int = F.rc(1, 1)
	var g: int = F.rc(1, 2)
	var h: int = F.rc(9, 9)
	F.place(s, e, 2)
	F.place(s, g, 4)
	var r: ActionResult = F.place(s, h, 1)
	assert_true(r.puzzle_over)
	assert_true(s.is_over())
	assert_false(s.counts_for_records())
	var retry: GameSession = s.fresh_copy(false)
	assert_true(retry.is_own())
	assert_eq(retry.puzzle_id, s.puzzle_id)
	assert_eq(retry.level, Levels.MEDIUM)
	assert_true(retry.strict)
	assert_eq(retry.mistakes, 0)


func test_save_round_trip_for_every_grade() -> void:
	for grade: int in range(0, 6):
		var s: GameSession = _own(grade, grade % 2 == 0, grade % 3 == 0)
		F.place(s, F.rc(1, 1), 7)
		F.cross(s, F.rc(2, 2), 3)
		s.add_time(61.0)
		s.buy_hint(_hint())
		s.close_hint()
		s.buy_hint(_hint())
		var dict: Dictionary = JSON.parse_string(JSON.stringify(s.to_dict()))
		var loaded: GameSession = GameSession.from_dict(dict)
		assert_ne(loaded, null, "grade %d" % grade)
		assert_true(loaded.is_own())
		assert_eq(loaded.puzzle_id, s.puzzle_id)
		assert_eq(loaded.level, grade)
		assert_eq(loaded.hints_bought, 2)
		assert_eq(loaded.strict, s.strict)
		assert_eq(loaded.board.digits, s.board.digits)
		assert_eq(loaded.board.marks, s.board.marks)
		assert_eq(loaded.elapsed_seconds(), 61)
		assert_ne(loaded.hint, null)
		assert_eq(loaded.score(), 0)
		assert_false(loaded.counts_for_records())
		assert_eq(JSON.stringify(loaded.to_dict()), JSON.stringify(s.to_dict()))
		assert_eq(JSON.stringify(GameSession.snapshot_to_dict(s.save_snapshot())), JSON.stringify(s.to_dict()))


func test_saved_hints_to_999_for_an_own_puzzle_only() -> void:
	var own: Dictionary = JSON.parse_string(JSON.stringify(_own(Levels.EASY).to_dict()))
	for count: int in [0, 6, 500, 999]:
		own["hints_bought"] = count
		assert_ne(GameSession.from_dict(own), null, "%d hints" % count)
	for count: int in [1000, -1, 5000]:
		own["hints_bought"] = count
		assert_eq(GameSession.from_dict(own), null, "%d hints" % count)
	var plain: Dictionary = JSON.parse_string(JSON.stringify(F.session_b(false).to_dict()))
	plain["hints_bought"] = 5
	assert_ne(GameSession.from_dict(plain), null)
	plain["hints_bought"] = 6
	assert_eq(GameSession.from_dict(plain), null, "the ordinary cap is still 5")


func test_saved_level_ranges() -> void:
	var own: Dictionary = JSON.parse_string(JSON.stringify(_own(Levels.EASY).to_dict()))
	for grade: int in range(0, 6):
		own["level"] = grade
		assert_ne(GameSession.from_dict(own), null, "own grade %d" % grade)
	for bad: Variant in [-1, 6, 1.5, "2", null]:
		own["level"] = bad
		assert_eq(GameSession.from_dict(own), null, "own level %s" % str(bad))
	var plain: Dictionary = JSON.parse_string(JSON.stringify(F.session_b(false).to_dict()))
	plain["level"] = 5
	assert_eq(GameSession.from_dict(plain), null, "an ordinary puzzle has no grade 5")


func test_a_damaged_own_puzzle_is_refused() -> void:
	var good: Dictionary = JSON.parse_string(JSON.stringify(_own(Levels.MEDIUM).to_dict()))
	assert_ne(GameSession.from_dict(good), null)
	var givens_text: String = String(good["puzzle_id"]).substr(1)
	var cases: Array[String] = [
		"",
		"c",
		"c" + givens_text.substr(0, 80),
		"c" + givens_text + "0",
		"C" + givens_text,
		"c" + givens_text.substr(0, 80) + "x",
		"c" + givens_text.substr(0, 80) + "-",
		"c" + "0".repeat(81),  # the right shape, but not the board's givens
		"c" + givens_text.substr(0, 40) + "9" + givens_text.substr(41),
		"1.0.7" + "0".repeat(77),
		"c" + givens_text + "." + "1".repeat(20),
	]
	for bad_id: String in cases:
		var bad: Dictionary = good.duplicate(true)
		bad["puzzle_id"] = bad_id
		assert_eq(GameSession.from_dict(bad), null, "id %s" % bad_id.substr(0, 20))
	# A digit mismatch the other way: the id fine, the board's givens changed.
	var changed: Dictionary = good.duplicate(true)
	var board: Dictionary = changed["board"]
	var text: String = String(board["givens"])
	var cell: int = F.rc(1, 1)
	board["givens"] = text.substr(0, cell) + "5" + text.substr(cell + 1)
	assert_eq(GameSession.from_dict(changed), null)
	# An ordinary id of 82 characters, and a number, are no id at all.
	var number: Dictionary = good.duplicate(true)
	number["puzzle_id"] = 7
	assert_eq(GameSession.from_dict(number), null)


func test_the_none_hint_is_a_hint_like_any_other() -> void:
	var s: GameSession = _own(Levels.BEYOND)
	var none: Hint = Hint.new()
	none.technique = &"none"
	none.text = "There is no simple step here. This puzzle needs a technique beyond Expert."
	assert_true(s.buy_hint(none))
	assert_eq(s.hints_bought, 1, "still counted")
	assert_eq(s.score(), 0)
	var loaded: GameSession = GameSession.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	assert_ne(loaded, null)
	assert_eq(loaded.hint.technique, &"none")
	assert_eq(loaded.hint.placement_cell, -1)


func test_counts_for_records_is_the_one_guard() -> void:
	assert_true(F.session_b(false).counts_for_records())
	assert_true(GameSession.create("1.4.2", Levels.EXPERT, F.position_b_givens(), F.solution_b(), false).counts_for_records())
	var lesson: GameSession = GameSession.for_lesson(Board.create(F.position_b_givens()), GameSession.Mode.PLACE, -1)
	assert_false(lesson.counts_for_records())
	assert_eq(lesson.level_label(), "")
	# Every grade 0 to 4 is a valid level, so the level number alone cannot be the guard.
	for grade: int in range(0, 5):
		var s: GameSession = _own(grade)
		assert_true(Levels.is_valid(s.level))
		assert_false(s.counts_for_records())
	assert_false(_own(Levels.BEYOND).counts_for_records())
	var empty: GameSession = GameSession.new()
	assert_false(empty.counts_for_records())
	assert_eq(empty.level_label(), "")
