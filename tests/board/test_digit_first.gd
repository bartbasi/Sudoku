extends "res://tests/unit_test.gd"
## Digit first input (GDD 23, ARCHITECTURE.md 18.5): the tap table of 23.2 and
## 23.3 row by row, DF-1 and DF-2, what lets go of the digit, and the lesson
## switch (allow_digit_first false).

const Fx := preload("res://tests/board/board_fixtures.gd")

## Position B: r5c5 is empty, r5c1 (cell 36) is a given 9, r4c4 (30) a given 2.
const A: int = 20
const B: int = 25
const C: int = 40
const D: int = 41
const GIVEN: int = 36

var rig: Fx.Rig


func _rig(session: GameSession = null, digit_first: bool = true) -> Fx.Rig:
	rig = Fx.Rig.new(session if session != null else Fx.session_b(), digit_first)
	return rig


## How many undo steps the session holds, found by undoing a copy of nothing:
## the pad's Undo state and a count of real undos on a scratch session.
func _undo_count(session: GameSession) -> int:
	var copy: GameSession = GameSession.from_dict(session.to_dict())
	var count: int = 0
	while copy.can_undo():
		copy.undo()
		count += 1
	return count


# Holding ----------------------------------------------------------------------

func test_a_pad_digit_with_nothing_selected_is_held() -> void:
	_rig()
	rig.tap_digit(7)
	assert_eq(rig.controller.held_digit(), 7)
	assert_eq(rig.pad.held(), 7, "the key looks held")
	assert_eq(rig.view.held_digit, 7, "the board lights the 7s")
	assert_eq(rig.held_log, [7] as Array[int])
	assert_eq(rig.session.selected, -1)
	assert_false(rig.results[0].applied, "the session did nothing")
	assert_eq(rig.audio.clicks, 0, "holding makes no sound")
	assert_false(rig.session.can_undo(), "and no undo step")


func test_the_same_digit_lets_go_and_another_replaces_it() -> void:
	_rig()
	rig.tap_digit(7)
	rig.tap_digit(3)
	assert_eq(rig.controller.held_digit(), 3)
	assert_eq(rig.pad.held(), 3)
	rig.tap_digit(3)
	assert_eq(rig.controller.held_digit(), 0)
	assert_eq(rig.pad.held(), 0)
	assert_eq(rig.view.held_digit, 0)
	assert_eq(rig.held_log, [7, 3, 0] as Array[int], "one signal per change")


func test_release_digit_lets_go_and_tells_the_pad_and_the_view() -> void:
	_rig()
	rig.tap_digit(5)
	rig.controller.release_digit()
	assert_eq(rig.controller.held_digit(), 0)
	assert_eq(rig.pad.held(), 0)
	assert_eq(rig.view.held_digit, 0)
	rig.controller.release_digit()
	assert_eq(rig.held_log, [5, 0] as Array[int], "nothing to let go of is no signal")


func test_a_done_key_can_be_held() -> void:
	_rig()
	rig.controller.show_counts = true
	var done_digit: int = 9
	# Every 9 on the board: place the missing ones through the session.
	var solution: PackedInt32Array = Fx.grid(Fx.SOLUTION_B)
	for cell: int in 81:
		if solution[cell] == done_digit and rig.session.board.digit(cell) == 0:
			rig.session.select(cell)
			rig.session.press_digit(done_digit)
	rig.session.clear_selection()
	assert_eq(rig.pad.remaining(done_digit), 0)
	rig.tap_digit(done_digit)
	assert_eq(rig.controller.held_digit(), done_digit, "count 0 holds like any other key (GDD 23.5)")
	assert_eq((rig.pad.find_child("Digit9", true, false) as Button).theme_type_variation, ThemeFactory.PAD_KEY_PLACE_DONE_HELD)


# The table of 23.2 -----------------------------------------------------------------

func test_row_a_cell_is_selected_a_pad_digit_acts_on_it_and_nothing_is_held() -> void:
	_rig()
	rig.tap_cell(C)
	rig.tap_digit(8)
	assert_eq(rig.session.board.digit(C), 8)
	assert_eq(rig.controller.held_digit(), 0)
	assert_eq(rig.session.selected, C, "the selection stays, as in 1.1")
	assert_eq(rig.audio.clicks, 1)


func test_row_a_cell_is_selected_another_cell_selects_and_the_same_cell_unselects() -> void:
	_rig()
	rig.tap_cell(C)
	rig.tap_cell(D)
	assert_eq(rig.session.selected, D)
	rig.tap_cell(D)
	assert_eq(rig.session.selected, -1, "the selected cell again: nothing selected")
	assert_true(rig.results[2].applied)
	assert_eq(rig.audio.clicks, 0)
	assert_true(rig.view.draw_state().peers.is_empty())


func test_row_nothing_selected_nothing_held_a_cell_selects() -> void:
	_rig()
	rig.tap_cell(C)
	assert_eq(rig.session.selected, C)
	assert_eq(rig.controller.held_digit(), 0)


func test_unselecting_then_a_digit_holds_it() -> void:
	_rig()
	rig.tap_cell(C)
	rig.tap_cell(C)
	rig.tap_digit(5)
	assert_eq(rig.controller.held_digit(), 5, "GDD 23.8: the double tap risk")
	assert_eq(rig.session.board.digit(C), 0)


func test_row_a_digit_is_held_a_cell_acts_and_is_not_selected() -> void:
	_rig()
	rig.tap_digit(7)
	rig.tap_cell(A)
	assert_eq(rig.session.board.digit(A), 7)
	assert_eq(rig.session.selected, -1, "C is not selected")
	assert_eq(rig.controller.held_digit(), 7, "and the digit stays held")
	assert_eq(rig.results[1].cell, A)
	assert_eq(rig.applied[1].kind, BoardAction.Kind.CELL)


# DF-1, Place mode -------------------------------------------------------------------

func test_df_1() -> void:
	_rig()
	var session: GameSession = rig.session
	rig.tap_digit(7)
	assert_eq(rig.pad.held(), 7)
	# They tap the empty A: 7 is placed, the click plays, one undo step, nothing selected.
	rig.tap_cell(A)
	assert_eq(session.board.digit(A), 7)
	assert_eq(rig.audio.clicks, 1)
	assert_eq(_undo_count(session), 1)
	assert_eq(session.selected, -1)
	assert_eq(rig.last_effect().kind, CellEffect.Kind.PLACE)
	assert_eq(rig.last_effect().cell, A, "the effect is on the tapped cell, not the (absent) selection")
	# Another empty cell.
	rig.tap_cell(B)
	assert_eq(session.board.digit(B), 7)
	assert_eq(_undo_count(session), 2)
	# A cell with a placed 4: replaced by 7.
	rig.tap_digit(4)
	rig.tap_cell(C)
	assert_eq(session.board.digit(C), 4)
	rig.tap_digit(7)
	rig.tap_cell(C)
	assert_eq(session.board.digit(C), 7, "replaced")
	assert_eq(rig.audio.clicks, 4)
	assert_eq(_undo_count(session), 4)
	# A given: nothing happens, no sound, no effect, the digit stays held.
	var clicks: int = rig.audio.clicks
	var effects: int = rig.view.running_effects().size()
	rig.tap_cell(GIVEN)
	assert_eq(session.board.digit(GIVEN), 9)
	assert_false(rig.results[rig.results.size() - 1].applied)
	assert_eq(rig.audio.clicks, clicks, "a tap where nothing happens plays nothing")
	assert_eq(rig.view.running_effects().size(), effects)
	assert_eq(rig.controller.held_digit(), 7)
	# A cell that holds the same digit: nothing happens.
	rig.tap_cell(A)
	assert_eq(rig.audio.clicks, clicks)
	assert_eq(_undo_count(session), 4)
	# 3 held instead of 7; a cell holding 7 is replaced by 3.
	rig.tap_digit(3)
	assert_eq(rig.pad.held(), 3)
	rig.tap_cell(A)
	assert_eq(session.board.digit(A), 3)
	# 3 again lets go; a cell tap selects, as always.
	rig.tap_digit(3)
	assert_eq(rig.controller.held_digit(), 0)
	rig.tap_cell(A)
	assert_eq(session.selected, A)
	assert_eq(session.board.digit(A), 3, "selecting changes nothing")


# DF-2, Cross Out mode ------------------------------------------------------------------

func test_df_2() -> void:
	_rig()
	var session: GameSession = rig.session
	var start_marks: PackedByteArray = session.board.marks.duplicate()
	rig.pad.mode_pressed.emit()
	assert_eq(session.mode, GameSession.Mode.CROSS_OUT)
	rig.tap_digit(4)
	assert_eq(rig.pad.held(), 4)
	assert_eq((rig.pad.find_child("Digit4", true, false) as Button).theme_type_variation, ThemeFactory.PAD_KEY_CROSS_HELD)
	var cells: Array[int] = [A, B, 29]
	for cell: int in cells:
		rig.tap_cell(cell)
		assert_eq(session.board.mark(cell, 4), Board.Mark.CROSSED_HAND, "4 of %d crossed by hand" % cell)
		assert_eq(rig.last_effect().kind, CellEffect.Kind.CROSS)
		assert_eq(rig.last_effect().cell, cell)
	assert_eq(rig.audio.clicks, 3)
	assert_eq(session.selected, -1)
	# Tapped again, its 4 is restored.
	rig.tap_cell(A)
	assert_eq(session.board.mark(A, 4), Board.Mark.RESTORED_HAND)
	assert_eq(rig.last_effect().kind, CellEffect.Kind.RESTORE)
	assert_eq(rig.audio.clicks, 4)
	# A cell holding a digit: nothing happens.
	var clicks: int = rig.audio.clicks
	rig.tap_cell(GIVEN)
	assert_eq(session.board.mark(GIVEN, 4), Board.Mark.OPEN)
	assert_eq(rig.audio.clicks, clicks)
	assert_eq(_undo_count(session), 4, "each of the three crosses and the restore is one undo step")
	assert_eq(rig.controller.held_digit(), 4)
	# Undoing all of it brings the ring back as it was.
	var copy: GameSession = GameSession.from_dict(session.to_dict())
	while copy.can_undo():
		copy.undo()
	assert_eq(copy.board.marks, start_marks)


func test_a_mode_tap_keeps_the_hold_in_both_directions() -> void:
	_rig()
	rig.tap_digit(6)
	rig.pad.mode_pressed.emit()
	assert_eq(rig.controller.held_digit(), 6)
	rig.pad.mode_pressed.emit()
	assert_eq(rig.controller.held_digit(), 6)
	assert_eq(rig.pad.held(), 6)
	assert_eq(rig.held_log, [6] as Array[int], "the hold never changed")


func test_show_candidates_off_every_tap_places() -> void:
	_rig()
	rig.pad.set_mode_visible(false)
	rig.tap_digit(2)
	rig.tap_cell(A)
	rig.tap_cell(B)
	assert_eq(rig.session.board.digit(A), 2)
	assert_eq(rig.session.board.digit(B), 2)


# The other controls (23.4) ------------------------------------------------------------

func test_erase_does_nothing_while_a_digit_is_held() -> void:
	_rig()
	rig.tap_cell(A)
	rig.tap_digit(7)            # cell first: places 7
	rig.tap_cell(A)             # unselects
	assert_eq(rig.session.selected, -1)
	rig.tap_digit(3)
	assert_eq(rig.controller.held_digit(), 3)
	var steps: int = _undo_count(rig.session)
	rig.pad.erase_pressed.emit()
	assert_eq(rig.session.board.digit(A), 7, "nothing is erased")
	assert_eq(_undo_count(rig.session), steps)
	assert_eq(rig.controller.held_digit(), 3, "and the digit stays held")
	assert_eq(rig.audio.clicks, 1)


func test_undo_does_its_step_selects_the_cell_and_lets_go() -> void:
	_rig()
	rig.tap_digit(7)
	rig.tap_cell(A)
	rig.tap_cell(B)
	rig.pad.undo_pressed.emit()
	assert_eq(rig.session.board.digit(B), 0, "F is empty")
	assert_eq(rig.session.selected, B, "and selected")
	assert_eq(rig.controller.held_digit(), 0, "7 is not held")
	assert_eq(rig.pad.held(), 0)
	assert_eq(rig.view.held_digit, 0)
	# GDD 23.8: tapping 7 now places 7 in F again.
	rig.tap_digit(7)
	assert_eq(rig.session.board.digit(B), 7)
	assert_eq(rig.controller.held_digit(), 0)


func test_redo_does_its_step_selects_the_cell_and_lets_go() -> void:
	_rig()
	rig.tap_digit(7)
	rig.tap_cell(A)
	rig.tap_cell(B)
	rig.pad.undo_pressed.emit()
	rig.session.clear_selection()
	rig.tap_digit(2)
	assert_eq(rig.controller.held_digit(), 2)
	rig.pad.redo_pressed.emit()
	assert_eq(rig.session.board.digit(B), 7)
	assert_eq(rig.session.selected, B)
	assert_eq(rig.controller.held_digit(), 0)


func test_a_failed_undo_keeps_the_hold() -> void:
	_rig()
	rig.tap_digit(7)
	rig.pad.undo_pressed.emit()
	assert_eq(rig.controller.held_digit(), 7, "nothing to undo, nothing changes")


func test_a_hint_and_other_state_keep_the_hold() -> void:
	_rig()
	rig.tap_digit(7)
	var hint: Hint = Hint.new()
	hint.targets = PackedInt32Array([C])
	assert_true(rig.session.buy_hint(hint))
	assert_eq(rig.controller.held_digit(), 7, "a hint keeps it")
	rig.tap_cell(A)
	assert_eq(rig.session.board.digit(A), 7)
	assert_eq(rig.session.hint, null, "a placement closes the hint, as always (GDD 10.2)")
	assert_eq(rig.controller.held_digit(), 7)


func test_a_cell_selected_by_anyone_lets_go() -> void:
	_rig()
	rig.tap_digit(7)
	rig.session.select(C)
	assert_eq(rig.controller.held_digit(), 0, "a cell and a held digit never exist together")
	assert_eq(rig.pad.held(), 0)


func test_a_new_session_starts_with_nothing_held() -> void:
	_rig()
	rig.tap_digit(7)
	rig.controller.setup(Fx.session_b(), rig.view, rig.pad)
	assert_eq(rig.controller.held_digit(), 0)
	assert_eq(rig.pad.held(), 0)
	assert_eq(rig.view.held_digit, 0)


# Completion and the end of a strict puzzle (23.6) ------------------------------------

func test_completion_lets_go() -> void:
	_rig(Fx.one_left(0))
	var digit: int = Fx.solution_digit(0)
	rig.tap_digit(digit)
	assert_eq(rig.controller.held_digit(), digit)
	rig.tap_cell(0)
	assert_true(rig.session.is_completed)
	assert_eq(rig.controller.held_digit(), 0)
	assert_eq(rig.pad.held(), 0)
	assert_eq(rig.view.held_digit, 0)
	assert_true(rig.pad.is_locked())
	assert_eq(rig.audio.wins, 1)
	assert_eq(rig.effect_kinds().size(), 81, "the wave runs over every cell")
	rig.tap_digit(3)
	assert_eq(rig.controller.held_digit(), 0, "nothing is held on a finished board")


func _strict(empty_cells: Array[int]) -> GameSession:
	var givens: PackedInt32Array = Fx.grid(Fx.SOLUTION_B)
	for cell: int in empty_cells:
		givens[cell] = 0
	return GameSession.create("1.0.4", 0, givens, Fx.grid(Fx.SOLUTION_B), false, true)


func test_a_held_digit_counts_a_strict_mistake_and_the_third_lets_go() -> void:
	var empty: Array[int] = [0, 1, 2, 3, 4, 5]
	_rig(_strict(empty))
	var wrong: int = 1 if Fx.solution_digit(0) != 1 else 2
	rig.tap_digit(wrong)
	rig.tap_cell(0)
	assert_eq(rig.session.mistakes, 1)
	assert_true(rig.results[1].mistake)
	assert_eq(rig.view.draw_state().mistakes, PackedInt32Array([0]), "the cell shows the Mistake mark at once")
	rig.tap_cell(1)
	rig.tap_cell(2)
	assert_eq(rig.session.mistakes, 3)
	assert_true(rig.session.is_over())
	assert_true(rig.results[3].puzzle_over)
	assert_eq(rig.controller.held_digit(), 0, "the third mistake lets go")
	assert_eq(rig.pad.held(), 0)
	assert_true(rig.pad.is_locked(), "the pad is locked")
	rig.tap_digit(4)
	assert_eq(rig.controller.held_digit(), 0, "nothing is held once the puzzle is over")


# Effects and sounds (18.5) ------------------------------------------------------------

func test_a_held_placement_flashes_the_group_and_chimes_once() -> void:
	var givens: PackedInt32Array = Fx.grid(Fx.SOLUTION_B)
	for cell: int in [0, 9, 80]:
		givens[cell] = 0
	var session: GameSession = GameSession.create("1.0.3", 0, givens, Fx.grid(Fx.SOLUTION_B), false)
	_rig(session)
	rig.tap_digit(Fx.solution_digit(0))
	rig.tap_cell(0)
	assert_eq(rig.audio.log, ["click", "group"] as Array[String])
	var groups: int = 0
	var places: int = 0
	for effect: CellEffect in rig.view.running_effects():
		if effect.kind == CellEffect.Kind.GROUP:
			groups += 1
		if effect.kind == CellEffect.Kind.PLACE:
			places += 1
			assert_eq(effect.cell, 0)
	assert_true(groups > 0, "the completed row flashes")
	assert_eq(places, 1)


func test_cross_out_with_a_held_digit_ignores_a_cell_holding_a_digit() -> void:
	_rig()
	rig.tap_cell(C)
	rig.tap_digit(8)
	rig.tap_cell(C)           # unselect
	rig.pad.mode_pressed.emit()
	rig.tap_digit(8)
	var clicks: int = rig.audio.clicks
	var effects: int = rig.view.running_effects().size()
	rig.tap_cell(C)           # holds a placed 8, Cross Out: nothing happens
	assert_eq(rig.audio.clicks, clicks)
	assert_eq(rig.view.running_effects().size(), effects)
	assert_eq(rig.session.board.mark(C, 8), Board.Mark.OPEN)


# The board draws it (GDD 23.5) ---------------------------------------------------------

func test_a_held_digit_lights_every_cell_holding_it_and_nothing_else() -> void:
	_rig()
	rig.tap_digit(9)
	var state: BoardDrawState = rig.view.draw_state()
	assert_eq(state.selected, -1)
	assert_true(state.peers.is_empty(), "no row, column or box")
	var nines: PackedInt32Array = PackedInt32Array()
	for cell: int in 81:
		if rig.session.board.digit(cell) == 9:
			nines.append(cell)
	assert_eq(state.same_digit, nines, "every cell holding 9, givens included")
	assert_true(nines.has(GIVEN))


# Lessons (23.7) -------------------------------------------------------------------------

func test_with_digit_first_off_nothing_is_ever_held() -> void:
	var board: Board = Board.create(Fx.position_b())
	_rig(GameSession.for_lesson(board, GameSession.Mode.PLACE, -1), false)
	var seen: Array[BoardAction] = []
	rig.controller.gate = func(action: BoardAction) -> bool:
		seen.append(action)
		return true
	rig.tap_digit(7)
	assert_eq(rig.controller.held_digit(), 0)
	assert_eq(rig.pad.held(), 0)
	assert_eq(seen.size(), 1)
	assert_eq(seen[0].kind, BoardAction.Kind.PAD, "it reaches the gate as a PAD action")
	assert_eq(seen[0].digit, 7)
	assert_true(rig.held_log.is_empty())
	assert_eq(rig.audio.clicks, 0, "and does nothing")


func test_with_digit_first_off_the_selected_cell_stays_selected_and_reaches_the_gate() -> void:
	var board: Board = Board.create(Fx.position_b())
	_rig(GameSession.for_lesson(board, GameSession.Mode.PLACE, C), false)
	var seen: Array[BoardAction] = []
	rig.controller.gate = func(action: BoardAction) -> bool:
		seen.append(action)
		return true
	rig.tap_cell(C)
	assert_eq(rig.session.selected, C)
	assert_eq(seen.size(), 1)
	assert_eq(seen[0].kind, BoardAction.Kind.CELL)
	assert_eq(seen[0].cell, C)
	assert_false(rig.results[0].applied)


func test_turning_digit_first_off_lets_go() -> void:
	_rig()
	rig.tap_digit(7)
	rig.controller.allow_digit_first = false
	assert_eq(rig.controller.held_digit(), 0)
	assert_eq(rig.pad.held(), 0)
	rig.tap_digit(7)
	assert_eq(rig.controller.held_digit(), 0)


func test_a_gate_never_sees_a_held_cell_tap() -> void:
	_rig()
	rig.tap_digit(7)
	var seen: Array[BoardAction] = []
	rig.controller.gate = func(action: BoardAction) -> bool:
		seen.append(action)
		return false
	rig.tap_cell(A)
	assert_true(seen.is_empty(), "lessons never hold, so a gate is not asked about a held tap")
	assert_eq(rig.session.board.digit(A), 7)
