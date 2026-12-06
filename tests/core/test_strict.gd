extends "res://tests/unit_test.gd"
## Strict mode (GDD 25, AT-138 to AT-141 core parts): what counts as a
## mistake, the third mistake, locking, Try again, saving and old saves.

const F := preload("res://tests/core/core_fixtures.gd")

# Position B and its solution. Row 1 of the solution is 7 3 5 1 4 6 8 9 2.
var E: int = F.rc(1, 1)    # solution 7
var FF: int = F.rc(5, 2)   # solution 2; row 5 holds the given 9 at c1
var G: int = F.rc(1, 2)    # solution 3
var H: int = F.rc(9, 9)    # solution 6
var GIVEN: int = F.rc(5, 1)


func _strict(auto_cross: bool = false) -> GameSession:
	return GameSession.create("1.0.7", Levels.BEGINNER, F.position_b_givens(), F.solution_b(), auto_cross, true)


func _hint() -> Hint:
	var h: Hint = Hint.new()
	h.technique = &"wrong_digit"
	h.text = "This 9 is not right. Erase it and look again."
	return h


func _wrong(cell: int) -> int:
	return F.solution_b()[cell] % 9 + 1


func test_a_session_is_not_strict_unless_asked() -> void:
	assert_false(F.session_b(false).strict)
	assert_false(GameSession.create("1.0.7", Levels.BEGINNER, F.position_b_givens(), F.solution_b(), false).strict)
	assert_true(_strict().strict)
	assert_eq(_strict().mistakes, 0)
	assert_false(_strict().is_over())


func test_at138_the_table_of_gdd_25_7() -> void:
	var s: GameSession = _strict(false)
	var solution: PackedInt32Array = F.solution_b()
	assert_eq(solution[E], 7)
	assert_eq(solution[FF], 2)
	assert_eq(solution[H], 6)
	# 1. A digit that is not e and clashes with nothing.
	var r1: ActionResult = F.place(s, E, 2)
	assert_true(s.board.conflict_cells().is_empty(), "it clashes with nothing")
	assert_true(r1.mistake)
	assert_false(r1.puzzle_over)
	assert_eq(s.mistakes, 1)
	assert_true(s.is_mistake_cell(E))
	assert_eq(s.mistake_cells(), PackedInt32Array([E]))
	# 2. Replace it with e.
	var r2: ActionResult = F.place(s, E, 7)
	assert_false(r2.mistake)
	assert_eq(s.mistakes, 1)
	assert_false(s.is_mistake_cell(E), "the mark is gone")
	assert_eq(s.mistake_cells().size(), 0)
	# 3. A digit that is not f and clashes with a given.
	var r3: ActionResult = F.place(s, FF, 9)
	assert_true(r3.mistake)
	assert_eq(s.mistakes, 2)
	assert_true(s.board.is_conflict(FF), "it shows the conflict look as well")
	assert_true(s.is_mistake_cell(FF), "and the mistake mark")
	# 4. Undo. 5. Redo. 6. Erase.
	s.undo()
	assert_eq(s.mistakes, 2, "Undo takes the digit but not the mistake")
	assert_eq(s.board.digit(FF), 0)
	assert_false(s.is_mistake_cell(FF))
	assert_eq(s.selected, FF)
	var back: ActionResult = s.redo()
	assert_true(back.applied)
	assert_false(back.mistake, "not counted again")
	assert_eq(s.mistakes, 2)
	assert_true(s.is_mistake_cell(FF), "the wrong digit shows again")
	F.erase_at(s, FF)
	assert_eq(s.mistakes, 2)
	# 7. Cross G's solution digit by hand, then restore it.
	assert_false(F.cross(s, G, solution[G]).mistake)
	assert_false(F.cross(s, G, solution[G]).mistake)
	assert_eq(s.mistakes, 2)
	# 8. Place G's right digit.
	assert_false(F.place(s, G, solution[G]).mistake)
	assert_eq(s.mistakes, 2)
	# 9. Turn Auto Cross on and buy a hint: it costs its usual price.
	s.set_auto_cross(true)
	assert_eq(s.mistakes, 2)
	assert_true(s.buy_hint(_hint()))
	assert_eq(s.score(), 80)
	assert_eq(s.mistakes, 2)
	assert_false(s.is_over())
	# 10. A digit in H that is not H's solution: the third mistake.
	var log: F.SignalLogV12 = F.SignalLogV12.new()
	log.watch(s)
	var r10: ActionResult = F.place(s, H, 1)
	assert_true(r10.mistake)
	assert_true(r10.puzzle_over)
	assert_eq(s.mistakes, 3)
	assert_true(s.is_over())
	assert_eq(s.board.digit(H), 1, "the wrong digit is placed and shows")
	assert_true(s.is_mistake_cell(H))
	assert_false(s.is_completed, "over and completed never happen together")


func test_a_non_strict_puzzle_never_counts() -> void:
	var s: GameSession = F.session_b(false)
	for cell: int in [E, FF, G, H]:
		var r: ActionResult = F.place(s, cell, _wrong(cell))
		assert_false(r.mistake)
		assert_false(r.puzzle_over)
		assert_false(s.is_mistake_cell(cell))
	assert_eq(s.mistakes, 0)
	assert_eq(s.mistake_cells().size(), 0)
	assert_false(s.is_over())


func test_the_counting_rules() -> void:
	var s: GameSession = _strict()
	var solution: PackedInt32Array = F.solution_b()
	# A right digit counts nothing.
	assert_false(F.place(s, E, solution[E]).mistake)
	# Replacing a right digit with a wrong one counts.
	assert_true(F.place(s, E, _wrong(E)).mistake)
	assert_eq(s.mistakes, 1)
	# Replacing a wrong digit with another wrong digit counts again.
	var other: int = _wrong(E) % 9 + 1
	if other == solution[E]:
		other = other % 9 + 1
	assert_true(F.place(s, E, other).mistake)
	assert_eq(s.mistakes, 2)
	# The same digit again does nothing and counts nothing.
	assert_false(F.place(s, E, other).applied)
	assert_eq(s.mistakes, 2)
	# A given never counts.
	assert_false(F.place(s, GIVEN, 1).applied)
	assert_eq(s.mistakes, 2)
	# Crossing or restoring the solution digit, an erase, a hint: nothing.
	F.cross(s, G, solution[G])
	F.cross(s, G, solution[G])
	F.erase_at(s, E)
	s.buy_hint(_hint())
	assert_eq(s.mistakes, 2)
	# Auto Cross trusts every digit, wrong ones too, and counts nothing.
	s.set_auto_cross(true)
	F.place(s, F.rc(7, 7), solution[F.rc(7, 7)])
	assert_eq(s.mistakes, 2)


func test_mistake_cells_are_ascending_and_skip_givens() -> void:
	var s: GameSession = _strict()
	F.place(s, H, 1)
	F.place(s, E, 2)
	F.place(s, F.rc(4, 1), _wrong(F.rc(4, 1)))
	var cells: PackedInt32Array = s.mistake_cells()
	assert_eq(cells, PackedInt32Array([E, F.rc(4, 1), H]))
	assert_false(s.is_mistake_cell(GIVEN))
	assert_false(s.is_mistake_cell(-1))
	assert_false(s.is_mistake_cell(81))
	assert_false(s.is_mistake_cell(F.rc(9, 1)), "an empty cell")


func test_signals_and_their_order() -> void:
	var s: GameSession = _strict()
	s.select(E)
	var log: F.SignalLogV12 = F.SignalLogV12.new()
	log.watch(s)
	s.press_digit(2)
	assert_eq(log.events, ["board", "undo:true", "mistakes:1"])
	log.events.clear()
	s.undo()
	assert_eq(log.events, ["board", "undo:false", "redo:true"], "Undo emits no mistake signal")
	log.events.clear()
	s.redo()
	assert_eq(log.events, ["board", "undo:true", "redo:false"], "nor does Redo")
	log.events.clear()
	F.place(s, G, _wrong(G))
	assert_eq(log.events, ["selection:%d" % G, "board", "mistakes:2"])
	log.events.clear()
	F.place(s, H, 1)
	# State is complete before the first signal; over comes last of the three.
	assert_eq(log.events, ["selection:%d" % H, "board", "undo:false", "mistakes:3", "over"])
	assert_true(s.is_over())


func test_signals_with_a_redo_list_and_a_third_mistake() -> void:
	var s: GameSession = _strict()
	F.place(s, E, 2)
	F.place(s, G, _wrong(G))
	s.undo()
	s.select(H)
	var log: F.SignalLogV12 = F.SignalLogV12.new()
	log.watch(s)
	s.press_digit(1)
	# board, undo, redo (the list was not empty), mistakes, over.
	assert_eq(log.events, ["board", "undo:false", "redo:false", "mistakes:3", "over"])


func test_state_is_final_before_the_first_signal() -> void:
	var s: GameSession = _strict()
	F.place(s, E, 2)
	F.place(s, G, _wrong(G))
	var seen: Array[int] = []
	s.board_changed.connect(func(_cells: PackedInt32Array) -> void: seen.append(s.mistakes))
	s.puzzle_over.connect(func() -> void: seen.append(100 if s.is_over() else -100))
	F.place(s, H, 1)
	assert_eq(seen, [3, 100], "mistakes was already 3 at board_changed, and is_over at puzzle_over")


func test_an_over_session_is_locked() -> void:
	var s: GameSession = _over_session()
	assert_true(s.is_over())
	var elapsed: float = s.elapsed
	var digits: PackedInt32Array = s.board.digits.duplicate()
	var marks: PackedByteArray = s.board.marks.duplicate()
	var selected: int = s.selected
	var mode: int = s.mode
	var hints: int = s.hints_bought
	s.select(F.rc(4, 4))
	assert_eq(s.selected, selected)
	s.clear_selection()
	assert_eq(s.selected, selected)
	s.set_mode(GameSession.Mode.CROSS_OUT)
	s.toggle_mode()
	assert_eq(s.mode, mode)
	assert_false(s.press_digit(5).applied)
	assert_false(s.press_digit_at(F.rc(2, 2), 5).applied)
	assert_false(s.erase().applied)
	assert_false(s.undo().applied)
	assert_false(s.redo().applied)
	assert_false(s.buy_hint(_hint()))
	assert_false(s.can_buy_hint())
	s.add_time(30.0)
	assert_eq(s.elapsed, elapsed, "the timer stops")
	assert_false(s.can_undo())
	assert_false(s.can_redo())
	assert_eq(s.board.digits, digits)
	assert_eq(s.board.marks, marks)
	assert_eq(s.hints_bought, hints)
	assert_eq(s.mistakes, 3, "it only goes up")
	# Auto Cross can still be switched, as the flag, without changing the board.
	s.set_auto_cross(true)
	assert_eq(s.board.marks, marks)


func _over_session() -> GameSession:
	var s: GameSession = _strict()
	F.place(s, E, 2)
	F.place(s, G, _wrong(G))
	F.place(s, H, 1)
	s.add_time(12.0)
	return s


func test_a_hint_on_screen_closes_with_the_third_mistake() -> void:
	var s: GameSession = _strict()
	F.place(s, E, 2)
	F.place(s, G, _wrong(G))
	s.buy_hint(_hint())
	assert_ne(s.hint, null)
	var r: ActionResult = F.place(s, H, 1)
	assert_true(r.hint_closed)
	assert_eq(s.hint, null)
	assert_true(r.puzzle_over)


func test_a_wrong_digit_never_completes() -> void:
	var solution: PackedInt32Array = F.solution_b()
	var a: int = F.rc(1, 1)
	var b: int = F.rc(1, 2)
	var givens: PackedInt32Array = solution.duplicate()
	givens[a] = 0
	givens[b] = 0
	var s: GameSession = GameSession.create("1.0.7", Levels.BEGINNER, givens, solution, false, true)
	F.place(s, a, solution[a])
	var r: ActionResult = F.place(s, b, _wrong(b))
	assert_true(r.mistake)
	assert_true(r.full_board_conflict)
	assert_false(r.completed)
	assert_false(s.is_completed)
	assert_eq(s.mistakes, 1)
	# The right digit then completes with no mistake.
	var done: ActionResult = F.place(s, b, solution[b])
	assert_true(done.completed)
	assert_false(done.mistake)
	assert_eq(s.mistakes, 1)
	assert_false(s.is_over())


func test_fresh_copy_is_try_again() -> void:
	# AT-139 (core): strict, a daily date and 2 mistakes, then a third.
	var s: GameSession = _strict(true)
	s.daily_date = "2026-12-05"
	F.place(s, E, 2)
	F.place(s, G, _wrong(G))
	s.set_mode(GameSession.Mode.CROSS_OUT)
	s.add_time(100.0)
	s.buy_hint(_hint())
	F.place(s, H, 1)
	assert_true(s.is_over())
	var retry: GameSession = s.fresh_copy(false)
	assert_ne(retry, null)
	assert_false(retry == s, "not the same object")
	assert_eq(retry.puzzle_id, s.puzzle_id)
	assert_eq(retry.level, s.level)
	assert_eq(retry.daily_date, "2026-12-05")
	assert_true(retry.strict)
	assert_eq(retry.mistakes, 0)
	assert_false(retry.is_over())
	assert_eq(retry.solution, s.solution)
	assert_eq(retry.board.givens, s.board.givens)
	assert_eq(retry.board.digits, retry.board.givens, "no digits typed")
	assert_eq(retry.elapsed, 0.0)
	assert_eq(retry.hints_bought, 0)
	assert_eq(retry.hint, null)
	assert_eq(retry.mode, GameSession.Mode.PLACE)
	assert_eq(retry.selected, -1)
	assert_false(retry.can_undo())
	assert_false(retry.can_redo())
	assert_eq(retry.score(), 100, "the full points")
	assert_false(retry.auto_cross, "the new session takes the setting it is given")
	# Its ring is empty: every candidate open.
	for cell: int in 81:
		for d: int in range(1, 10):
			assert_eq(retry.board.mark(cell, d), Board.Mark.OPEN)
	# The first session is untouched.
	assert_true(s.is_over())
	assert_eq(s.mistakes, 3)
	# And with Auto Cross on the rules run at once, as for a new puzzle.
	var with_auto: GameSession = s.fresh_copy(true)
	assert_true(with_auto.auto_cross)
	assert_eq(with_auto.board.mark(F.rc(5, 5), 9), Board.Mark.CROSSED_AUTO)
	assert_false(with_auto.can_undo())
	# The copy can be played.
	assert_true(F.place(retry, E, 7).applied)
	assert_eq(retry.board.digit(E), 7)


func test_fresh_copy_of_a_lesson_is_null() -> void:
	var lesson: GameSession = GameSession.for_lesson(Board.create(F.position_b_givens()), GameSession.Mode.PLACE, -1)
	assert_eq(lesson.fresh_copy(false), null)


func test_redo_of_a_wrong_digit_does_not_count_again() -> void:
	# AT-141: Undo removes the digit and its mark, the count stays 1, Redo puts it back with the count still 1.
	var s: GameSession = _strict()
	F.place(s, E, 2)
	assert_eq(s.mistakes, 1)
	s.undo()
	assert_eq(s.mistakes, 1)
	assert_false(s.is_mistake_cell(E))
	s.redo()
	assert_eq(s.mistakes, 1)
	assert_true(s.is_mistake_cell(E))
	s.undo()
	s.redo()
	s.undo()
	s.redo()
	assert_eq(s.mistakes, 1)


func test_the_mode_is_saved_and_a_save_round_trips() -> void:
	var s: GameSession = _strict(true)
	F.place(s, E, 2)
	F.place(s, G, _wrong(G))
	var dict: Dictionary = s.to_dict()
	assert_eq(dict["strict"], true)
	assert_eq(dict["mistakes"], 2)
	var loaded: GameSession = GameSession.from_dict(JSON.parse_string(JSON.stringify(dict)))
	assert_ne(loaded, null)
	assert_true(loaded.strict)
	assert_eq(loaded.mistakes, 2)
	assert_true(loaded.is_mistake_cell(E))
	assert_false(loaded.is_over())
	# It still ends at the third.
	var r: ActionResult = F.place(loaded, H, 1)
	assert_true(r.puzzle_over)
	assert_true(loaded.is_over())
	# The snapshot gives the same keys and values.
	var snap: Dictionary = GameSession.snapshot_to_dict(s.save_snapshot())
	assert_eq(JSON.stringify(snap), JSON.stringify(s.to_dict()))
	assert_true(s.save_snapshot().has("strict") and s.save_snapshot().has("mistakes"))
	# A non-strict puzzle saves strict false and 0.
	var plain: Dictionary = F.session_b(false).to_dict()
	assert_eq(plain["strict"], false)
	assert_eq(plain["mistakes"], 0)


func test_a_1_1_save_loads_as_an_ordinary_puzzle() -> void:
	var s: GameSession = F.session_b(false)
	F.place(s, E, 7)
	var old: Dictionary = JSON.parse_string(JSON.stringify(s.to_dict()))
	old.erase("strict")
	old.erase("mistakes")
	var loaded: GameSession = GameSession.from_dict(old)
	assert_ne(loaded, null)
	assert_false(loaded.strict)
	assert_eq(loaded.mistakes, 0)
	assert_false(loaded.is_over())
	assert_false(loaded.is_own())
	assert_eq(loaded.level, Levels.BEGINNER)
	assert_eq(loaded.puzzle_id, "1.0.7")
	assert_eq(loaded.board.digit(E), 7)
	assert_true(loaded.counts_for_records())
	# Only one of the two keys missing is fine too.
	var only_strict: Dictionary = JSON.parse_string(JSON.stringify(_strict().to_dict()))
	only_strict.erase("mistakes")
	assert_ne(GameSession.from_dict(only_strict), null)
	var only_mistakes: Dictionary = JSON.parse_string(JSON.stringify(F.session_b(false).to_dict()))
	only_mistakes.erase("strict")
	assert_ne(GameSession.from_dict(only_mistakes), null)


func test_damaged_strict_and_mistakes_reject_the_save() -> void:
	var strict_dict: Dictionary = JSON.parse_string(JSON.stringify(_strict().to_dict()))
	var plain_dict: Dictionary = JSON.parse_string(JSON.stringify(F.session_b(false).to_dict()))
	assert_ne(GameSession.from_dict(strict_dict), null)
	for bad: Variant in [1, 0, "true", "false", [], {}, null, 1.0]:
		var d: Dictionary = strict_dict.duplicate(true)
		d["strict"] = bad
		assert_eq(GameSession.from_dict(d), null, "strict = %s" % str(bad))
	for bad: Variant in [3, 4, -1, 99, 1.5, "1", [], null, true]:
		var d: Dictionary = strict_dict.duplicate(true)
		d["mistakes"] = bad
		assert_eq(GameSession.from_dict(d), null, "mistakes = %s" % str(bad))
	for good: Variant in [0, 1, 2, 2.0]:
		var d: Dictionary = strict_dict.duplicate(true)
		d["mistakes"] = good
		assert_ne(GameSession.from_dict(d), null, "mistakes = %s" % str(good))
	# Mistakes above 0 with strict off: an over or damaged save.
	for count: int in [1, 2]:
		var d: Dictionary = plain_dict.duplicate(true)
		d["mistakes"] = count
		assert_eq(GameSession.from_dict(d), null, "%d mistakes, not strict" % count)
	# An over session is never saved, so a saved 3 is invalid.
	var over: Dictionary = JSON.parse_string(JSON.stringify(_over_session().to_dict()))
	assert_eq(int(over["mistakes"]), 3)
	assert_eq(GameSession.from_dict(over), null)
