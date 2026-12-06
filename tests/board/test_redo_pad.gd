extends "res://tests/unit_test.gd"
## Redo on the pad and in the controller (GDD 24, ARCHITECTURE.md 18.5): the
## key follows the session's redo list, a tap goes through the gate as REDO,
## redo plays the effect of the step it puts back and no sound, and a counted
## mistake redraws at once.

const Fx := preload("res://tests/board/board_fixtures.gd")

const E: int = 40
const F: int = 41

var rig: Fx.Rig


func _rig(session: GameSession = null) -> Fx.Rig:
	rig = Fx.Rig.new(session if session != null else Fx.session_b())
	return rig


# The key follows the session -----------------------------------------------------------

func test_redo_is_disabled_until_something_was_undone() -> void:
	_rig()
	assert_false(rig.pad.is_redo_enabled())
	rig.tap_cell(E)
	rig.tap_digit(4)
	assert_false(rig.pad.is_redo_enabled(), "a new step leaves nothing to redo")
	rig.pad.undo_pressed.emit()
	assert_true(rig.pad.is_redo_enabled())
	assert_false((rig.pad.find_child("Redo", true, false) as Button).disabled, "the hatch goes")
	rig.pad.redo_pressed.emit()
	assert_false(rig.pad.is_redo_enabled(), "redone: the list is empty again")
	assert_true(rig.pad.is_undo_enabled())


func test_a_new_step_clears_the_key() -> void:
	_rig()
	rig.tap_cell(E)
	rig.tap_digit(4)
	rig.pad.undo_pressed.emit()
	assert_true(rig.pad.is_redo_enabled())
	rig.tap_digit(5)
	assert_false(rig.pad.is_redo_enabled(), "any new undo step clears the redo list (GDD 24.3)")
	rig.pad.undo_pressed.emit()
	assert_true(rig.pad.is_redo_enabled())
	rig.session.select(F)
	rig.pad.mode_pressed.emit()
	assert_true(rig.pad.is_redo_enabled(), "selecting and a mode switch do not clear it")


func test_several_undos_several_redos() -> void:
	_rig()
	rig.tap_cell(E)
	rig.tap_digit(4)
	rig.tap_digit(7)
	rig.pad.erase_pressed.emit()
	for i: int in 3:
		rig.pad.undo_pressed.emit()
	assert_eq(rig.session.board.digit(E), 0)
	for i: int in 3:
		assert_true(rig.pad.is_redo_enabled())
		rig.pad.redo_pressed.emit()
	assert_eq(rig.session.board.digit(E), 0, "erased again after three redos")
	assert_false(rig.pad.is_redo_enabled())


func test_a_tap_on_the_disabled_key_does_nothing() -> void:
	_rig()
	rig.tap_cell(E)
	rig.tap_digit(4)
	var count: int = rig.applied.size()
	rig.pad.size = Vector2(352.0, 152.0)
	var at: Vector2 = rig.pad.get_global_transform().affine_inverse() * rig.pad.control_rect_global(&"redo").get_center()
	rig.pad.tap(at)
	assert_eq(rig.applied.size(), count, "no action, no gate call")
	assert_eq(rig.session.board.digit(E), 4)


func test_the_key_taps_into_the_controller() -> void:
	_rig()
	rig.pad.size = Vector2(352.0, 152.0)
	rig.tap_cell(E)
	rig.tap_digit(4)
	rig.pad.undo_pressed.emit()
	var at: Vector2 = rig.pad.get_global_transform().affine_inverse() * rig.pad.control_rect_global(&"redo").get_center()
	rig.pad.tap(at)
	assert_eq(rig.session.board.digit(E), 4, "put back")
	assert_eq(rig.applied[rig.applied.size() - 1].kind, BoardAction.Kind.REDO)


func test_a_session_set_up_with_a_redo_step_shows_the_key() -> void:
	var session: GameSession = Fx.session_b()
	session.select(E)
	session.press_digit(4)
	session.undo()
	_rig(session)
	assert_true(rig.pad.is_redo_enabled(), "setup reads can_redo")


func test_a_lesson_never_enables_redo() -> void:
	var board: Board = Board.create(Fx.position_b())
	_rig(GameSession.for_lesson(board, GameSession.Mode.PLACE, E))
	rig.controller.allow_digit_first = false
	assert_false(rig.pad.is_redo_enabled())
	rig.tap_digit(4)
	assert_false(rig.pad.is_redo_enabled())
	rig.controller.redo()
	assert_false(rig.results[rig.results.size() - 1].applied, "nothing to redo in a lesson")


func test_completion_and_the_end_of_a_strict_puzzle_disable_redo() -> void:
	_rig(Fx.one_left(0))
	rig.tap_cell(0)
	rig.tap_digit(Fx.solution_digit(0))
	assert_true(rig.session.is_completed)
	assert_false(rig.pad.is_redo_enabled())
	assert_false(rig.pad.is_undo_enabled())


# Redo through the gate ------------------------------------------------------------------

func test_redo_goes_through_the_gate_as_redo() -> void:
	_rig()
	rig.tap_cell(E)
	rig.tap_digit(4)
	rig.pad.undo_pressed.emit()
	var seen: Array[BoardAction] = []
	rig.controller.gate = func(action: BoardAction) -> bool:
		seen.append(action)
		return false
	rig.controller.redo()
	assert_eq(seen.size(), 1)
	assert_eq(seen[0].kind, BoardAction.Kind.REDO)
	assert_eq(rig.rejected.size(), 1)
	assert_eq(rig.session.board.digit(E), 0, "refused: nothing redone")
	assert_true(rig.session.can_redo())
	rig.controller.gate = func(_action: BoardAction) -> bool: return true
	rig.controller.redo()
	assert_eq(rig.session.board.digit(E), 4)


# Effects and sounds ---------------------------------------------------------------------

func test_redo_of_a_placement_plays_place_and_no_sound() -> void:
	_rig()
	rig.tap_cell(E)
	rig.tap_digit(4)
	rig.pad.undo_pressed.emit()
	var clicks: int = rig.audio.log.size()
	for effect: CellEffect in rig.view.running_effects():
		rig.view._end_effect(effect, null)
	rig.controller.redo()
	assert_eq(rig.audio.log.size(), clicks, "redo plays no sound")
	assert_eq(rig.last_effect().kind, CellEffect.Kind.PLACE)
	assert_eq(rig.last_effect().cell, E)
	assert_eq(rig.last_effect().digit, 4)
	assert_eq(rig.session.selected, E, "the step's cell is selected")


func test_redo_of_an_erase_plays_erase() -> void:
	_rig()
	rig.tap_cell(E)
	rig.tap_digit(4)
	rig.pad.erase_pressed.emit()
	rig.pad.undo_pressed.emit()
	for effect: CellEffect in rig.view.running_effects():
		rig.view._end_effect(effect, null)
	rig.controller.redo()
	assert_eq(rig.session.board.digit(E), 0)
	assert_eq(rig.last_effect().kind, CellEffect.Kind.ERASE)
	assert_eq(rig.last_effect().digit, 4)


func test_redo_of_a_cross_and_a_restore() -> void:
	_rig()
	rig.pad.mode_pressed.emit()
	rig.tap_cell(E)
	rig.tap_digit(3)
	rig.tap_digit(3)
	rig.pad.undo_pressed.emit()
	rig.pad.undo_pressed.emit()
	for effect: CellEffect in rig.view.running_effects():
		rig.view._end_effect(effect, null)
	rig.controller.redo()
	assert_eq(rig.session.board.mark(E, 3), Board.Mark.CROSSED_HAND)
	assert_eq(rig.last_effect().kind, CellEffect.Kind.CROSS)
	for effect: CellEffect in rig.view.running_effects():
		rig.view._end_effect(effect, null)
	rig.controller.redo()
	assert_eq(rig.session.board.mark(E, 3), Board.Mark.RESTORED_HAND)
	assert_eq(rig.last_effect().kind, CellEffect.Kind.RESTORE)
	assert_eq(rig.audio.clicks, 2, "only the two taps clicked")


func test_redo_of_a_group_completing_placement_flashes_and_chimes_nothing() -> void:
	var givens: PackedInt32Array = Fx.grid(Fx.SOLUTION_B)
	for cell: int in [0, 9, 80]:
		givens[cell] = 0
	_rig(GameSession.create("1.0.3", 0, givens, Fx.grid(Fx.SOLUTION_B), false))
	rig.tap_cell(0)
	rig.tap_digit(Fx.solution_digit(0))
	assert_eq(rig.audio.log, ["click", "group"] as Array[String])
	rig.pad.undo_pressed.emit()
	for effect: CellEffect in rig.view.running_effects():
		rig.view._end_effect(effect, null)
	rig.controller.redo()
	assert_eq(rig.audio.log, ["click", "group"] as Array[String], "redo is silent")
	for effect: CellEffect in rig.view.running_effects():
		assert_ne(effect.kind, CellEffect.Kind.GROUP, "no group flash")
		assert_ne(effect.kind, CellEffect.Kind.COMPLETE, "no wave")


func test_a_failed_redo_plays_nothing() -> void:
	_rig()
	rig.controller.redo()
	assert_false(rig.results[0].applied)
	assert_true(rig.view.running_effects().is_empty())
	assert_eq(rig.audio.log.size(), 0)


# Strict mode (GDD 24.5, 25.2) ---------------------------------------------------------

func _strict_session() -> GameSession:
	var givens: PackedInt32Array = Fx.grid(Fx.SOLUTION_B)
	for cell: int in [0, 1, 2, 3]:
		givens[cell] = 0
	return GameSession.create("1.0.5", 0, givens, Fx.grid(Fx.SOLUTION_B), false, true)


func test_redo_does_not_count_a_mistake_again() -> void:
	_rig(_strict_session())
	var wrong: int = 1 if Fx.solution_digit(0) != 1 else 2
	rig.tap_cell(0)
	rig.tap_digit(wrong)
	assert_eq(rig.session.mistakes, 1)
	rig.pad.undo_pressed.emit()
	assert_eq(rig.session.mistakes, 1, "a mistake already counted stays counted")
	rig.controller.redo()
	assert_eq(rig.session.mistakes, 1)
	assert_false(rig.results[rig.results.size() - 1].mistake)
	assert_eq(rig.view.draw_state().mistakes, PackedInt32Array([0]), "the wrong digit is back and shows its mark")


func test_a_counted_mistake_redraws_the_board_at_once() -> void:
	_rig(_strict_session())
	var wrong: int = 1 if Fx.solution_digit(0) != 1 else 2
	rig.tap_cell(0)
	var count: int = rig.view._redraw_requests
	rig.tap_digit(wrong)
	assert_true(rig.view._redraw_requests > count, "the placement redraws")
	assert_eq(rig.view.draw_state().mistakes, PackedInt32Array([0]))
	rig.tap_digit(Fx.solution_digit(0))
	assert_true(rig.view.draw_state().mistakes.is_empty(), "replaced by the right digit: the mark goes")
	assert_eq(rig.session.mistakes, 1, "and the count stays")


func test_an_ordinary_puzzle_shows_no_mistake_marks() -> void:
	_rig()
	rig.tap_cell(E)
	rig.tap_digit(1)
	assert_true(rig.view.draw_state().mistakes.is_empty())
