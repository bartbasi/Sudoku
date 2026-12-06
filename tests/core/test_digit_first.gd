extends "res://tests/unit_test.gd"
## press_digit_at and clear_selection (GDD 23, AT-131 to AT-133 core parts,
## DF-1 and DF-2).

const F := preload("res://tests/core/core_fixtures.gd")
const OPEN := Board.Mark.OPEN
const HAND := Board.Mark.CROSSED_HAND
const AUTO := Board.Mark.CROSSED_AUTO

var C1: int = F.rc(3, 3)
var C2: int = F.rc(3, 8)
var C3: int = F.rc(5, 5)  # X in Position B
var GIVEN: int = F.rc(5, 1)


func test_df1_place_with_a_held_digit() -> void:
	var s: GameSession = F.session_b(false)
	assert_eq(s.selected, -1)
	var log: F.SignalLogV12 = F.SignalLogV12.new()
	log.watch(s)
	# 7 in the empty r3c3.
	var r: ActionResult = s.press_digit_at(C1, 7)
	assert_true(r.applied)
	assert_true(r.click, "the click")
	assert_eq(r.cell, C1)
	assert_eq(s.board.digit(C1), 7)
	assert_eq(s.selected, -1, "nothing is selected afterwards")
	assert_true(log.events.has("board"))
	assert_false(log.events.any(func(e: String) -> bool: return e.begins_with("selection")), "no selection signal")
	# One undo step.
	s.undo()
	assert_eq(s.board.digit(C1), 0)
	assert_false(s.can_undo())
	s.redo()
	# Another empty cell, then replace a placed 4 by 7.
	assert_true(s.press_digit_at(C2, 7).applied)
	F.place(s, C3, 4)
	s.clear_selection()
	var replaced: ActionResult = s.press_digit_at(C3, 7)
	assert_true(replaced.applied)
	assert_eq(s.board.digit(C3), 7)
	assert_eq(s.selected, -1)
	# A given: nothing happens. The same digit: nothing happens.
	var steps: int = _undo_count(s)
	var on_given: ActionResult = s.press_digit_at(GIVEN, 7)
	assert_false(on_given.applied)
	assert_eq(on_given.cell, -1)
	assert_false(on_given.click)
	assert_false(s.press_digit_at(C1, 7).applied, "a cell holding 7")
	assert_eq(_undo_count(s), steps)
	# 3 then replaces C1's 7 by 3, and 3 again does nothing.
	assert_true(s.press_digit_at(C1, 3).applied)
	assert_eq(s.board.digit(C1), 3)
	assert_false(s.press_digit_at(C1, 3).applied)


func test_df2_cross_out_with_a_held_digit() -> void:
	var s: GameSession = F.session_b(false)
	s.set_mode(GameSession.Mode.CROSS_OUT)
	var cell: int = F.rc(2, 2)
	var r: ActionResult = s.press_digit_at(cell, 4)
	assert_true(r.applied)
	assert_true(r.click)
	assert_eq(r.cell, cell)
	assert_eq(s.board.mark(cell, 4), HAND)
	assert_true(s.press_digit_at(F.rc(2, 6), 4).applied)
	assert_true(s.press_digit_at(F.rc(2, 9), 4).applied)
	var restore: ActionResult = s.press_digit_at(cell, 4)
	assert_true(restore.applied)
	assert_eq(s.board.mark(cell, 4), Board.Mark.RESTORED_HAND, "its 4 is restored")
	assert_eq(s.selected, -1)
	# A cell holding a digit, and a given: nothing happens.
	s.set_mode(GameSession.Mode.PLACE)
	s.press_digit_at(F.rc(9, 9), 5)
	s.set_mode(GameSession.Mode.CROSS_OUT)
	var steps: int = _undo_count(s)
	assert_false(s.press_digit_at(F.rc(9, 9), 4).applied)
	assert_false(s.press_digit_at(GIVEN, 4).applied)
	assert_eq(_undo_count(s), steps)
	# Each of the three crosses and the restore is one step, with the mode kept.
	assert_eq(s.mode, GameSession.Mode.CROSS_OUT)


func test_it_does_not_touch_the_selection() -> void:
	var s: GameSession = F.session_b(false)
	s.select(C1)
	var log: F.SignalLogV12 = F.SignalLogV12.new()
	log.watch(s)
	s.press_digit_at(C2, 6)
	assert_eq(s.selected, C1, "the selected cell stays")
	assert_eq(s.board.digit(C2), 6)
	assert_eq(s.board.digit(C1), 0)
	assert_false(log.events.any(func(e: String) -> bool: return e.begins_with("selection")))


func test_press_digit_is_press_digit_at_the_selected_cell() -> void:
	var a: GameSession = F.session_b(true)
	var b: GameSession = F.session_b(true)
	a.select(C1)
	b.select(C1)
	var ra: ActionResult = a.press_digit(5)
	var rb: ActionResult = b.press_digit_at(C1, 5)
	assert_eq(ra.applied, rb.applied)
	assert_eq(ra.cell, C1)
	assert_eq(rb.cell, C1)
	assert_eq(ra.changed_cells, rb.changed_cells)
	assert_eq(a.board.digits, b.board.digits)
	assert_eq(a.board.marks, b.board.marks)
	# With nothing selected, press_digit does nothing and reports no cell.
	var none: GameSession = F.session_b(false)
	var r: ActionResult = none.press_digit(5)
	assert_false(r.applied)
	assert_eq(r.cell, -1)


func test_bad_cells_and_digits() -> void:
	var s: GameSession = F.session_b(false)
	for cell: int in [-1, 81, 200, -50]:
		assert_false(s.press_digit_at(cell, 5).applied, "cell %d" % cell)
	for d: int in [0, 10, -1, 99]:
		assert_false(s.press_digit_at(C1, d).applied, "digit %d" % d)
	assert_false(s.can_undo())


func test_auto_cross_rides_in_the_same_step() -> void:
	# AT-132: with Auto Cross on, a held digit's placement crosses the peers'
	# candidates in the same undo step.
	var s: GameSession = F.session_b(true)
	var e: int = F.rc(1, 1)
	assert_eq(s.board.mark(F.rc(1, 3), 4), AUTO, "r1c3 already has 4 ruled out by r1c5")
	var r: ActionResult = s.press_digit_at(e, 2)
	assert_true(r.applied)
	assert_eq(s.board.mark(F.rc(1, 7), 2), AUTO, "a peer in the row")
	assert_eq(s.board.mark(F.rc(7, 1), 2), AUTO, "a peer in the column")
	assert_eq(s.board.mark(F.rc(2, 2), 2), AUTO, "a peer in the box")
	assert_eq(_undo_count(s), 1)
	s.undo()
	assert_eq(s.board.mark(F.rc(1, 7), 2), OPEN, "one undo takes the lot back")
	assert_eq(s.board.mark(F.rc(2, 2), 2), OPEN)


func test_a_hint_closes_on_a_held_placement() -> void:
	var s: GameSession = F.session_b(false)
	var hint: Hint = Hint.new()
	hint.technique = &"hidden_single"
	assert_true(s.buy_hint(hint))
	var log: F.SignalLogV12 = F.SignalLogV12.new()
	log.watch(s)
	var r: ActionResult = s.press_digit_at(C1, 2)
	assert_true(r.hint_closed)
	assert_eq(s.hint, null)
	assert_true(log.events.has("hint:null"))
	# A cross leaves the hint alone.
	var again: Hint = Hint.new()
	again.technique = &"hidden_single"
	s.buy_hint(again)
	s.set_mode(GameSession.Mode.CROSS_OUT)
	s.press_digit_at(C2, 2)
	assert_ne(s.hint, null)


func test_completed_groups_and_completion_with_a_held_digit() -> void:
	var solution: PackedInt32Array = F.solution_b()
	var a: int = F.rc(1, 1)
	var b: int = F.rc(1, 2)
	var s: GameSession = F.session_with_holes([a, b])
	var first: ActionResult = s.press_digit_at(a, solution[a])
	assert_eq(first.completed_groups.size(), 1, "only column 1 is full")
	assert_false(first.completed)
	var last: ActionResult = s.press_digit_at(b, solution[b])
	assert_true(last.completed)
	assert_true(s.is_completed)
	assert_eq(last.completed_groups.size(), 3, "box, row and column of the last cell")
	assert_false(s.press_digit_at(a, 9).applied, "a completed board takes nothing")


func test_clear_selection() -> void:
	var s: GameSession = F.session_b(false)
	var log: F.SignalLogV12 = F.SignalLogV12.new()
	log.watch(s)
	s.clear_selection()
	assert_eq(log.events.size(), 0, "nothing selected: ignored")
	s.select(C1)
	log.events.clear()
	s.clear_selection()
	assert_eq(s.selected, -1)
	assert_eq(log.events, ["selection:-1"])
	log.events.clear()
	s.clear_selection()
	assert_eq(log.events.size(), 0, "ignored the second time")
	# Selecting the same cell again works after a clear.
	s.select(C1)
	assert_eq(log.events, ["selection:%d" % C1])
	assert_false(s.can_undo(), "not an undo step")
	assert_eq(s.mode, GameSession.Mode.PLACE)


func test_clear_selection_ignored_when_locked() -> void:
	var solution: PackedInt32Array = F.solution_b()
	var a: int = F.rc(1, 1)
	var s: GameSession = F.session_with_holes([a])
	s.select(a)
	s.press_digit(solution[a])
	assert_true(s.is_completed)
	s.clear_selection()
	assert_eq(s.selected, a, "a completed puzzle keeps its selection")
	s.select(F.rc(4, 4))
	assert_eq(s.selected, a, "select is ignored too")


func _undo_count(s: GameSession) -> int:
	var count: int = 0
	var copy: GameSession = GameSession.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	while copy != null and copy.can_undo():
		copy.undo()
		count += 1
	return count
