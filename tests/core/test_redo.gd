extends "res://tests/unit_test.gd"
## Redo (GDD 24, AT-135, AT-136, AT-137): R-1 to R-4, signals, what clears the
## list, a lesson session, and that nothing about it is saved.

const F := preload("res://tests/core/core_fixtures.gd")
const OPEN := Board.Mark.OPEN
const HAND := Board.Mark.CROSSED_HAND
const RESTORED := Board.Mark.RESTORED_HAND
const AUTO := Board.Mark.CROSSED_AUTO

var E: int = F.rc(1, 1)
var G_CELL: int = F.rc(9, 9)
var H_CELL: int = F.rc(9, 1)
var X: int = F.rc(5, 5)
var Y: int = F.rc(5, 3)
var Z: int = F.rc(1, 2)
var P: int = F.rc(5, 2)  # r5c2
var F_CELL: int = F.rc(2, 2)


func _hint() -> Hint:
	var h: Hint = Hint.new()
	h.technique = &"hidden_single"
	h.text = "A hint."
	return h


## Digits and marks, for comparing two moments of one board.
func _state(s: GameSession) -> Array:
	return [s.board.digits.duplicate(), s.board.marks.duplicate()]


## The five steps of R-1 on E and F, in Place and Cross Out.
func _r1(s: GameSession) -> void:
	F.place(s, E, 4)
	F.place(s, E, 7)
	F.erase_at(s, E)
	F.cross(s, F_CELL, 3)
	F.cross(s, F_CELL, 3)


func test_r1_five_undos_and_five_redos() -> void:
	# AT-135.
	var s: GameSession = F.session_b(false)
	assert_false(s.can_redo(), "nothing to redo at the start")
	_r1(s)
	assert_eq(s.board.mark(F_CELL, 3), RESTORED)
	assert_false(s.can_redo())
	# Five Undos.
	s.undo()
	assert_eq(s.board.mark(F_CELL, 3), HAND, "F's 3 is crossed again")
	s.undo()
	assert_eq(s.board.mark(F_CELL, 3), OPEN, "F's 3 is open")
	s.undo()
	assert_eq(s.board.digit(E), 7, "E shows 7")
	s.undo()
	assert_eq(s.board.digit(E), 4, "E shows 4")
	s.undo()
	assert_eq(s.board.digit(E), 0, "E is empty")
	assert_false(s.can_undo())
	assert_true(s.can_redo())
	# Five Redos, each selecting the cell it changed and leaving the mode alone.
	var mode: int = s.mode
	var r: ActionResult = s.redo()
	assert_true(r.applied)
	assert_eq(r.cell, E)
	assert_false(r.click, "Redo plays no sound")
	assert_eq(s.board.digit(E), 4)
	assert_eq(s.selected, E)
	r = s.redo()
	assert_eq(s.board.digit(E), 7)
	r = s.redo()
	assert_eq(s.board.digit(E), 0)
	assert_eq(r.cell, E)
	r = s.redo()
	assert_eq(s.board.mark(F_CELL, 3), HAND, "F's 3 crossed by hand")
	assert_eq(s.selected, F_CELL)
	assert_eq(r.cell, F_CELL)
	assert_true(r.changed_cells.has(F_CELL))
	r = s.redo()
	assert_eq(s.board.mark(F_CELL, 3), RESTORED, "F's 3 open again")
	assert_eq(s.mode, mode, "Redo leaves the mode alone")
	assert_false(s.can_redo(), "Redo is then disabled")
	assert_true(s.can_undo())
	var nothing: ActionResult = s.redo()
	assert_false(nothing.applied)
	assert_eq(nothing.cell, -1)
	# After two Undos and one Redo, one step is left. A new digit clears it.
	s.undo()
	s.undo()
	s.redo()
	assert_eq(s.board.mark(F_CELL, 3), HAND)
	assert_true(s.can_redo(), "one step is left to redo")
	F.place(s, G_CELL, 5)
	assert_false(s.can_redo(), "placing a digit in G clears it")


func test_undo_and_redo_across_mode_switches() -> void:
	var s: GameSession = F.session_b(false)
	F.place(s, E, 4)
	F.cross(s, F_CELL, 3)
	F.place(s, G_CELL, 9)
	assert_eq(s.mode, GameSession.Mode.PLACE)
	var all_done: Array = _state(s)
	s.undo()
	s.undo()
	s.set_mode(GameSession.Mode.CROSS_OUT)
	s.undo()
	assert_eq(s.mode, GameSession.Mode.CROSS_OUT, "Undo keeps the mode")
	s.redo()
	assert_eq(s.mode, GameSession.Mode.CROSS_OUT, "Redo keeps the mode")
	s.set_mode(GameSession.Mode.PLACE)
	s.redo()
	s.redo()
	assert_eq(s.mode, GameSession.Mode.PLACE)
	assert_eq(_state(s), all_done, "the board is exactly as before the Undos")
	assert_false(s.can_redo())


func test_r2_auto_cross_off_now_but_the_step_brings_it_back() -> void:
	# R-2: Auto Cross on, place 7 in r5c2, undo, turn Auto Cross off, redo.
	var s: GameSession = F.session_b(true)
	F.place(s, P, 7)
	for cell: int in [X, Y, Z]:
		assert_eq(s.board.mark(cell, 7), AUTO, "cell %d" % cell)
	var placed: Array = _state(s)
	s.undo()
	assert_eq(s.board.digit(P), 0)
	for cell: int in [X, Y, Z]:
		assert_eq(s.board.mark(cell, 7), OPEN)
	s.set_auto_cross(false)
	var r: ActionResult = s.redo()
	assert_eq(s.board.digit(P), 7)
	for cell: int in [X, Y, Z]:
		assert_eq(s.board.mark(cell, 7), AUTO, "crossed by Auto Cross again, as the step recorded: %d" % cell)
	assert_true(r.changed_cells.has(X) and r.changed_cells.has(Y) and r.changed_cells.has(Z))
	assert_eq(_state(s), placed)


func test_r3_the_rules_run_again_after_redo() -> void:
	# R-3: Auto Cross off, place 7, turn it on, Undo, Redo.
	var s: GameSession = F.session_b(false)
	F.place(s, P, 7)
	for cell: int in [X, Y, Z]:
		assert_eq(s.board.mark(cell, 7), OPEN, "no crosses with Auto Cross off")
	s.set_auto_cross(true)
	for cell: int in [X, Y, Z]:
		assert_eq(s.board.mark(cell, 7), AUTO)
	var before: Array = _state(s)
	s.undo()
	assert_eq(s.board.digit(P), 0)
	for cell: int in [X, Y, Z]:
		assert_eq(s.board.mark(cell, 7), OPEN, "Auto Cross runs after Undo, so the 7s open")
	s.redo()
	assert_eq(s.board.digit(P), 7)
	for cell: int in [X, Y, Z]:
		assert_eq(s.board.mark(cell, 7), AUTO, "and runs again after Redo")
	assert_eq(_state(s), before, "the ring is as before the Undo")


func test_r4_hand_marks_survive_undo_and_redo() -> void:
	# R-4: Auto Cross on, cross 1 in X by hand, place 7 in r5c2, Undo twice, Redo twice.
	var s: GameSession = F.session_b(true)
	F.cross(s, X, 1)
	F.place(s, P, 7)
	var before: Array = _state(s)
	s.undo()
	s.undo()
	assert_eq(s.board.mark(X, 1), OPEN, "the hand cross is undone with its step")
	s.redo()
	assert_eq(s.board.mark(X, 1), HAND)
	s.redo()
	assert_eq(s.board.mark(X, 1), HAND)
	assert_eq(s.board.mark(X, 7), AUTO)
	for d: int in [2, 3, 4, 6, 9]:
		assert_eq(s.board.mark(X, d), AUTO, "X has %d ruled out" % d)
	assert_eq(_state(s), before)


func test_redo_never_changes_a_hand_mark_undo_did_not_take() -> void:
	var s: GameSession = F.session_b(true)
	F.place(s, P, 7)
	s.undo()
	# The player crosses the 7 of X by hand while the step is undone... a new step
	# clears the redo list, so Redo is gone and nothing can overwrite it.
	F.cross(s, X, 7)
	assert_false(s.can_redo())
	assert_eq(s.board.mark(X, 7), HAND)
	# Restoring and then undoing leaves the list alone and the hand marks intact.
	F.cross(s, X, 5)
	s.undo()
	assert_true(s.can_redo())
	assert_eq(s.board.mark(X, 7), HAND)
	s.redo()
	assert_eq(s.board.mark(X, 7), HAND)
	assert_eq(s.board.mark(X, 5), HAND)


func test_what_does_not_clear_the_list() -> void:
	# AT-137: none of these leaves Redo disabled.
	var s: GameSession = F.session_b(false)
	F.place(s, E, 5)
	F.place(s, F_CELL, 6)
	s.undo()
	s.undo()
	assert_true(s.can_redo())
	s.select(G_CELL)
	s.toggle_mode()
	s.toggle_mode()
	assert_true(s.buy_hint(_hint()))
	s.close_hint()
	s.set_auto_cross(true)
	s.set_auto_cross(false)
	s.press_digit_at(F.rc(5, 1), 3)  # a digit on a given
	F.tap(s, F.rc(5, 1), GameSession.Mode.PLACE, 3)
	F.erase_at(s, G_CELL)  # erase on an empty cell
	s.clear_selection()
	s.select(E)
	assert_true(s.can_redo(), "none of that cleared Redo")
	# Redo once: one step is still left.
	s.redo()
	assert_true(s.can_redo())
	# A cross in G is a new step: Redo is cleared.
	F.cross(s, G_CELL, 2)
	assert_false(s.can_redo())
	assert_false(s.redo().applied)


func test_a_press_that_applies_nothing_keeps_the_list() -> void:
	var s: GameSession = F.session_b(false)
	F.place(s, G_CELL, 1)
	F.place(s, E, 5)
	s.undo()
	assert_true(s.can_redo())
	assert_false(F.place(s, G_CELL, 1).applied, "the same digit: nothing happens")
	assert_true(s.can_redo())
	assert_false(F.tap(s, F.rc(5, 1), GameSession.Mode.PLACE, 3).applied, "a given")
	assert_true(s.can_redo())
	assert_false(F.cross(s, G_CELL, 3).applied, "cross on a cell holding a digit")
	assert_true(s.can_redo())
	assert_false(F.erase_at(s, F_CELL).applied, "erase on an empty cell")
	assert_true(s.can_redo())
	# A real step clears it.
	assert_true(F.place(s, F_CELL, 4).applied)
	assert_false(s.can_redo())


func test_signals() -> void:
	var s: GameSession = F.session_b(false)
	F.place(s, E, 4)
	F.place(s, F_CELL, 6)
	var log: F.SignalLogV12 = F.SignalLogV12.new()
	log.watch(s)
	s.undo()
	assert_eq(log.events, ["board", "redo:true"], "the first Undo makes Redo available")
	log.events.clear()
	s.undo()
	assert_eq(log.events, ["board", "selection:%d" % E, "undo:false"], "the second adds nothing for Redo")
	log.events.clear()
	# Redo: the list had two steps. The undo list was empty, so Undo comes back.
	s.redo()
	assert_eq(log.events, ["board", "undo:true"], "E was already selected by the Undo")
	log.events.clear()
	s.redo()
	assert_eq(log.events, ["board", "selection:%d" % F_CELL, "redo:false"])
	log.events.clear()
	# A new step while the list is not empty clears it, once.
	s.undo()
	log.events.clear()
	F.place(s, G_CELL, 9)
	assert_eq(log.events, ["selection:%d" % G_CELL, "board", "redo:false"])


func test_signal_order_with_a_hint_and_two_lists() -> void:
	var s: GameSession = F.session_b(false)
	F.place(s, E, 4)
	s.undo()
	s.select(F_CELL)
	s.buy_hint(_hint())
	var log: F.SignalLogV12 = F.SignalLogV12.new()
	log.watch(s)
	s.redo()
	# board_changed, selection_changed, hint_changed, undo_available_changed, redo_available_changed.
	assert_eq(log.events, ["board", "selection:%d" % E, "hint:null", "undo:true", "redo:false"])
	assert_eq(s.hint, null, "Redo closes a hint")


func test_redo_of_a_placement_does_not_click_or_count() -> void:
	var s: GameSession = F.session_b(false)
	F.place(s, E, 4)
	s.undo()
	var r: ActionResult = s.redo()
	assert_false(r.click)
	assert_eq(r.completed_groups.size(), 0, "no completed groups on Redo")
	assert_false(r.completed)
	assert_false(r.mistake)
	assert_false(r.puzzle_over)


func test_redo_full_board_with_a_clash_does_not_complete() -> void:
	# AT-137 part 2.
	var solution: PackedInt32Array = F.solution_b()
	var a: int = F.rc(1, 1)
	var b: int = F.rc(1, 2)
	var s: GameSession = F.session_with_holes([a, b])
	F.place(s, a, solution[a])
	var wrong: int = solution[b] % 9 + 1
	var r: ActionResult = F.place(s, b, wrong)
	assert_true(r.full_board_conflict, "the full board message")
	assert_false(s.is_completed)
	s.undo()
	assert_eq(s.board.digit(b), 0)
	var log: F.SignalLogV12 = F.SignalLogV12.new()
	log.watch(s)
	var back: ActionResult = s.redo()
	assert_eq(s.board.digit(b), wrong, "the wrong digit is back")
	assert_true(back.full_board_conflict)
	assert_false(back.completed)
	assert_false(s.is_completed)
	assert_eq(log.events.back(), "full_conflict", "the full board signal comes last")
	assert_false(log.events.has("completed:0:0") or log.events.any(func(e: String) -> bool: return e.begins_with("completed")))


func test_locked_sessions_take_no_redo() -> void:
	var solution: PackedInt32Array = F.solution_b()
	var a: int = F.rc(1, 1)
	var b: int = F.rc(1, 2)
	var s: GameSession = F.session_with_holes([a, b])
	F.place(s, a, solution[a])
	F.place(s, b, solution[b])
	assert_true(s.is_completed)
	assert_false(s.can_undo())
	assert_false(s.can_redo())
	assert_false(s.redo().applied)
	# A redo list that existed before completion is not reachable after it.
	var t: GameSession = F.session_with_holes([a, b])
	F.place(t, a, solution[a])
	F.place(t, b, solution[b] % 9 + 1)
	t.undo()
	assert_true(t.can_redo())
	F.place(t, b, solution[b])
	assert_true(t.is_completed)
	assert_false(t.can_redo(), "completion locks the board, and the list was cleared by the step anyway")


func test_a_lesson_session_has_no_redo() -> void:
	var board: Board = Board.create(F.position_b_givens())
	var s: GameSession = GameSession.for_lesson(board, GameSession.Mode.PLACE, E)
	assert_false(s.can_redo())
	assert_false(s.redo().applied)
	F.place(s, E, 4)
	assert_false(s.can_redo(), "placing makes no redo list")
	s.undo()
	# Lessons never call undo, but if they did the list would exist; the rule is
	# that nothing in a lesson reaches it. A fresh lesson session starts empty.
	var fresh: GameSession = GameSession.for_lesson(Board.create(F.position_b_givens()), GameSession.Mode.PLACE, -1)
	assert_false(fresh.can_redo())
	assert_false(fresh.strict)
	assert_false(fresh.is_over())
	assert_eq(fresh.level_label(), "")
	assert_false(fresh.counts_for_records())


func test_the_redo_list_is_not_saved() -> void:
	var s: GameSession = F.session_b(true)
	F.place(s, E, 4)
	F.place(s, F_CELL, 6)
	F.place(s, G_CELL, 2)
	s.undo()
	s.undo()
	assert_true(s.can_redo())
	var dict: Dictionary = s.to_dict()
	for key: String in dict.keys():
		assert_false(key.contains("redo"), key)
	assert_eq(JSON.stringify(s.to_dict()), JSON.stringify(GameSession.snapshot_to_dict(s.save_snapshot())))
	var loaded: GameSession = GameSession.from_dict(JSON.parse_string(JSON.stringify(dict)))
	assert_ne(loaded, null)
	assert_false(loaded.can_redo(), "after a restart the list is empty")
	assert_true(loaded.can_undo(), "Undo still goes back through the saved history")
	assert_false(loaded.redo().applied)
	# fresh_copy starts empty too.
	var copy: GameSession = s.fresh_copy(false)
	assert_false(copy.can_redo())
	assert_false(copy.can_undo())
	# Undo from the loaded session goes one step at a time to the start.
	var count: int = 0
	while loaded.can_undo():
		loaded.undo()
		count += 1
	assert_eq(count, 1)
	assert_true(loaded.can_redo(), "its own undo fills a new list")
