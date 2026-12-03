extends "res://tests/unit_test.gd"
## Version 1.1 in the controller and the view: the pad's counts kept in step
## with the board, the group flash and its sounds, the win instead of a flash,
## the light ring, and the two PlayArea switches.

const Fx := preload("res://tests/board/board_fixtures.gd")

var session: GameSession
var view: BoardView
var pad: NumberPad
var controller: BoardController
var audio: Fx.FakeAudio


func _build(new_session: GameSession, counts: bool = false) -> void:
	session = new_session
	view = BoardView.new()
	view.skin = Fx.light()
	view.size = Vector2(344, 344)
	pad = NumberPad.new()
	pad.skin = Fx.light()
	controller = BoardController.new()
	audio = Fx.FakeAudio.new()
	controller.audio = audio
	controller.show_counts = counts
	for node: Node in [view, pad, controller, audio]:
		Fx.root().add_child(node)
	controller.setup(session, view, pad)


## A session on the solution of Position B with only these cells empty.
func _with_empty(cells: Array[int]) -> GameSession:
	var givens: PackedInt32Array = Fx.grid(Fx.SOLUTION_B)
	for cell: int in cells:
		givens[cell] = 0
	return GameSession.create("1.0.3", 0, givens, Fx.grid(Fx.SOLUTION_B), false)


func _place(cell: int) -> void:
	controller.handle(BoardAction.create(BoardAction.Kind.CELL, cell))
	controller.handle(BoardAction.create(BoardAction.Kind.PAD, -1, Fx.solution_digit(cell)))


func _group_steps() -> Dictionary[int, int]:
	var out: Dictionary[int, int] = {}
	for effect: CellEffect in view.running_effects():
		if effect.kind == CellEffect.Kind.GROUP:
			out[effect.cell] = effect.step
	return out


func _group_effects() -> Array[CellEffect]:
	var out: Array[CellEffect] = []
	for effect: CellEffect in view.running_effects():
		if effect.kind == CellEffect.Kind.GROUP:
			out.append(effect)
	return out


# Counts ----------------------------------------------------------------------------

func test_counts_start_at_9_minus_the_digits_on_the_board() -> void:
	_build(Fx.session_b(), true)
	# Position B holds one each of 9, 3, 4, 6, 2, 4 and 3: two 3s, two 4s.
	assert_eq(pad.remaining(1), 9)
	assert_eq(pad.remaining(2), 8)
	assert_eq(pad.remaining(3), 7)
	assert_eq(pad.remaining(4), 7)
	assert_eq(pad.remaining(6), 8)
	assert_eq(pad.remaining(9), 8)


func test_counts_follow_place_replace_erase_and_undo() -> void:
	_build(Fx.session_b(), true)
	controller.handle(BoardAction.create(BoardAction.Kind.CELL, 40))
	controller.handle(BoardAction.create(BoardAction.Kind.PAD, -1, 8))
	assert_eq(pad.remaining(8), 8, "a place counts")
	controller.handle(BoardAction.create(BoardAction.Kind.PAD, -1, 5))
	assert_eq(pad.remaining(8), 9, "a replace gives the old digit back")
	assert_eq(pad.remaining(5), 8)
	controller.handle(BoardAction.create(BoardAction.Kind.ERASE))
	assert_eq(pad.remaining(5), 9, "erase gives the digit back")
	controller.handle(BoardAction.create(BoardAction.Kind.UNDO))
	assert_eq(pad.remaining(5), 8, "undo of the erase takes it again")
	controller.handle(BoardAction.create(BoardAction.Kind.UNDO))
	assert_eq(pad.remaining(5), 9)
	assert_eq(pad.remaining(8), 8, "and undo of the replace brings the 8 back")


func test_counts_follow_changes_the_controller_did_not_cause() -> void:
	_build(Fx.session_b(), true)
	session.select(40)
	session.press_digit(8)
	assert_eq(pad.remaining(8), 8, "the session's own board_changed is enough")


func test_a_digit_placed_nine_times_is_done_and_never_below_zero() -> void:
	var empties: Array[int] = []
	for cell: int in 81:
		if Fx.solution_digit(cell) == 7:
			empties.append(cell)
	_build(_with_empty(empties), true)
	assert_eq(pad.remaining(7), 9)
	for cell: int in empties.slice(0, 8):
		_place(cell)
	assert_eq(pad.remaining(7), 1)
	_place(empties[8])
	assert_eq(pad.remaining(7), 0)
	var key: Button = pad.find_child("Digit7", true, false) as Button
	assert_eq(key.theme_type_variation, ThemeFactory.PAD_KEY_PLACE_DONE)


func test_a_board_with_too_many_of_a_digit_stops_at_zero() -> void:
	_build(Fx.session_b(), true)
	session.board.digits[0] = 4
	session.board.digits[1] = 4
	session.board.digits[2] = 4
	session.board.digits[3] = 4
	session.board.digits[5] = 4
	session.board.digits[6] = 4
	session.board.digits[7] = 4
	session.board.digits[8] = 4
	session.board.digits[9] = 4
	session.board.digits[10] = 4
	session.board_changed.emit(PackedInt32Array([0]))
	assert_eq(pad.remaining(4), 0, "never under 0")


func test_the_controller_stays_silent_when_show_counts_is_false() -> void:
	_build(Fx.session_b(), false)
	assert_eq(pad.remaining(1), -1)
	_place_any()
	assert_eq(pad.remaining(1), -1, "no counts after a placement either")
	assert_eq(pad.remaining(8), -1)


func _place_any() -> void:
	controller.handle(BoardAction.create(BoardAction.Kind.CELL, 40))
	controller.handle(BoardAction.create(BoardAction.Kind.PAD, -1, 8))


func test_show_counts_can_be_turned_on_and_off() -> void:
	_build(Fx.session_b(), false)
	controller.show_counts = true
	assert_eq(pad.remaining(1), 9, "on at once")
	controller.show_counts = false
	assert_eq(pad.remaining(1), -1, "off hides them at once")
	_place_any()
	assert_eq(pad.remaining(8), -1)
	controller.show_counts = true
	assert_eq(pad.remaining(8), 8, "back on with the board as it is now")


func test_play_area_set_show_counts() -> void:
	var area: PlayArea = PlayArea.new()
	area.skin = Fx.light()
	Fx.root().add_child(area)
	area.setup(Fx.session_b())
	assert_eq(area.pad.remaining(1), -1, "lessons keep the pad as it was")
	area.set_show_counts(true)
	assert_true(area.controller.show_counts)
	assert_eq(area.pad.remaining(1), 9)
	area.set_show_counts(false)
	assert_eq(area.pad.remaining(1), -1)


# The group flash -------------------------------------------------------------------

func test_a_completed_row_flashes_its_nine_cells_with_steps() -> void:
	# Empties 0 and 9 (column 0 and box 0 stay open) and 80.
	_build(_with_empty([0, 9, 80]))
	_place(0)
	var steps: Dictionary[int, int] = _group_steps()
	assert_eq(steps.size(), 9)
	for col: int in 9:
		assert_eq(steps[col], col, "row 0, placed at the left end, step %d" % col)
	assert_eq(audio.groups, 1)
	assert_eq(audio.wins, 0)


func test_the_step_counts_from_the_placed_cell_not_from_the_left() -> void:
	# Row 4 (cells 36 to 44) completed by cell 40; 31 in column 4 and 80 keep the rest open.
	_build(_with_empty([40, 31, 80]))
	_place(40)
	var steps: Dictionary[int, int] = _group_steps()
	assert_eq(steps.size(), 9, "only the row: box 4 and column 4 hold the empty 31")
	assert_eq(steps[40], 0)
	assert_eq(steps[39], 1)
	assert_eq(steps[41], 1)
	assert_eq(steps[36], 4)
	assert_eq(steps[44], 4)


func test_a_completed_column_flashes_top_to_bottom() -> void:
	# Column 0 done; row 0 stays open through 3, box 0 through 10.
	_build(_with_empty([0, 3, 10, 80]))
	_place(0)
	var steps: Dictionary[int, int] = _group_steps()
	assert_eq(steps.size(), 9)
	for row: int in 9:
		assert_eq(steps[row * 9], row)


func test_a_completed_box_flashes_in_reading_order() -> void:
	# Box 0 done; row 0 stays open through 3, column 0 through 27.
	_build(_with_empty([0, 3, 27, 80]))
	_place(0)
	var steps: Dictionary[int, int] = _group_steps()
	var box: PackedInt32Array = Sudoku.group_cells(0)
	assert_eq(steps.size(), 9)
	for i: int in 9:
		assert_eq(steps[box[i]], i)


func test_two_groups_at_once_flash_the_shared_cell_once() -> void:
	# Row 0 and box 0 done together; column 0 stays open through 27.
	_build(_with_empty([0, 27, 80]))
	_place(0)
	var effects: Array[CellEffect] = _group_effects()
	var seen: Dictionary[int, int] = {}
	for effect: CellEffect in effects:
		seen[effect.cell] = seen.get(effect.cell, 0) + 1
	for cell: int in seen:
		assert_eq(seen[cell], 1, "cell %d flashes once" % cell)
	assert_eq(effects.size(), 15, "the row's nine and the box's other six")
	assert_eq(audio.groups, 1, "one chime however many groups")
	assert_eq(audio.wins, 0)


func test_a_cell_in_two_groups_takes_the_smaller_step() -> void:
	# Column 0 and box 0 done together; row 0 stays open through 3.
	_build(_with_empty([0, 3, 80]))
	_place(0)
	var steps: Dictionary[int, int] = _group_steps()
	assert_eq(steps[9], 1, "column step 1, box step 3")
	assert_eq(steps[18], 2, "column step 2, box step 6")
	assert_eq(steps[1], 1, "box step 1")
	assert_eq(steps[27], 3, "column only")
	assert_eq(audio.groups, 1)


func test_three_groups_at_once_flash_every_cell_once() -> void:
	_build(_with_empty([0, 80]))
	_place(0)
	var effects: Array[CellEffect] = _group_effects()
	assert_eq(effects.size(), 21, "row 0, column 0 and box 0 share only cell 0 and cells 1, 2, 9, 18 and so on")
	var seen: Dictionary[int, bool] = {}
	for effect: CellEffect in effects:
		assert_false(seen.has(effect.cell), "cell %d once" % effect.cell)
		seen[effect.cell] = true
	assert_eq(audio.groups, 1)


func test_the_flash_effects_carry_the_cells_digits() -> void:
	_build(_with_empty([0, 9, 80]))
	_place(0)
	for effect: CellEffect in _group_effects():
		assert_eq(effect.digit, Fx.solution_digit(effect.cell))


func test_the_placed_cell_keeps_its_place_effect() -> void:
	_build(_with_empty([0, 9, 80]))
	_place(0)
	var kinds: Array[int] = []
	for effect: CellEffect in view.running_effects():
		if effect.cell == 0:
			kinds.append(effect.kind)
	assert_true(kinds.has(CellEffect.Kind.PLACE), "the digit still lands")
	assert_true(kinds.has(CellEffect.Kind.GROUP), "then the flash")


func test_the_group_flash_waits_for_the_place_effect_and_its_step() -> void:
	_build(_with_empty([0, 9, 80]))
	_place(0)
	for effect: CellEffect in _group_effects():
		var wait: float = Motion.effect_delay(effect)
		assert_true(is_equal_approx(wait, Motion.PLACE + float(effect.step) * Motion.GROUP_STAGGER))
		assert_true(wait + Motion.GROUP_FLASH <= 0.4, "inside the 400 ms rule")


func test_the_click_still_plays_for_the_placement_before_the_chime() -> void:
	_build(_with_empty([0, 9, 80]))
	_place(0)
	assert_eq(audio.log, ["click", "group"] as Array[String])


func test_a_placement_that_completes_nothing_has_no_flash_and_no_chime() -> void:
	_build(Fx.session_b())
	_place_any()
	assert_true(_group_effects().is_empty())
	assert_eq(audio.groups, 0)
	assert_eq(audio.wins, 0)
	assert_eq(audio.clicks, 1)


func test_a_replace_that_completes_a_group_flashes() -> void:
	# Cell 0 holds a wrong digit; replacing it with the right one completes row 0.
	var session_x: GameSession = _with_empty([0, 9, 80])
	session_x.board.digits[0] = 1
	_build(session_x)
	controller.handle(BoardAction.create(BoardAction.Kind.CELL, 0))
	controller.handle(BoardAction.create(BoardAction.Kind.PAD, -1, Fx.solution_digit(0)))
	assert_eq(_group_steps().size(), 9)
	assert_eq(audio.groups, 1)


func test_erase_and_undo_start_no_group_effect() -> void:
	_build(_with_empty([0, 9, 80]))
	_place(0)
	# Let every running effect end, then erase.
	for effect: CellEffect in view.running_effects():
		view._end_effect(effect, null)
	assert_true(view.running_effects().is_empty())
	controller.handle(BoardAction.create(BoardAction.Kind.ERASE))
	assert_true(_group_effects().is_empty())
	controller.handle(BoardAction.create(BoardAction.Kind.UNDO))
	assert_true(_group_effects().is_empty())
	assert_eq(audio.groups, 1, "only the placement chimed")


func test_the_placement_that_solves_the_puzzle_waves_and_wins() -> void:
	_build(Fx.one_left(40))
	_place(40)
	assert_true(session.is_completed)
	assert_true(_group_effects().is_empty(), "no group flash under the wave")
	var waves: int = 0
	for effect: CellEffect in view.running_effects():
		if effect.kind == CellEffect.Kind.COMPLETE:
			waves += 1
	assert_eq(waves, 81)
	assert_eq(audio.wins, 1)
	assert_eq(audio.groups, 0)
	assert_eq(audio.log, ["click", "win"] as Array[String], "the click first, then the fanfare")


func test_effects_in_a_new_input_replace_running_ones_at_once() -> void:
	_build(_with_empty([0, 9, 80]))
	_place(0)
	view.play_effect(CellEffect.Kind.ERASE, 0, 3)
	var on_cell: Array[int] = []
	for effect: CellEffect in view.running_effects():
		if effect.cell == 0:
			on_cell.append(effect.kind)
	assert_eq(on_cell, [CellEffect.Kind.ERASE] as Array[int], "a new kind ends both the place and the flash there")


func test_play_effect_passes_the_step_through() -> void:
	_build(Fx.session_b())
	view.play_effect(CellEffect.Kind.GROUP, 4, 3, 5)
	var effect: CellEffect = view.running_effects()[0]
	assert_eq(effect.step, 5)
	view.play_effect(CellEffect.Kind.PLACE, 5, 3)
	assert_eq(view.running_effects()[1].step, 0, "the step defaults to 0")
	view.play_effect(CellEffect.Kind.GROUP, 6, 3, 99)
	assert_eq(view.running_effects()[2].step, 8, "a wild step is clamped to 0 to 8")


func test_a_group_flash_ends_by_itself_and_waits_on_nothing() -> void:
	_build(Fx.session_b())
	view.play_effect(CellEffect.Kind.GROUP, 4, 3, 8)
	assert_eq(view.running_effects().size(), 1)
	# Input is taken at once while the flash is still waiting to start.
	view.cell_pressed.emit(40)
	assert_eq(session.selected, 40)


# Light candidates ------------------------------------------------------------------

func test_faint_ring_reaches_the_state_and_redraws() -> void:
	_build(Fx.session_b())
	assert_false(view.faint_ring)
	assert_false(view.draw_state().faint_ring)
	var before: int = view._redraw_requests
	view.faint_ring = true
	assert_true(view.draw_state().faint_ring)
	assert_eq(view._redraw_requests, before + 1)
	view.faint_ring = true
	assert_eq(view._redraw_requests, before + 1, "no redraw when nothing changed")
	view.faint_ring = false
	assert_false(view.draw_state().faint_ring)


func test_play_area_set_faint_candidates() -> void:
	var area: PlayArea = PlayArea.new()
	area.skin = Fx.light()
	Fx.root().add_child(area)
	assert_false(area.view.faint_ring, "lessons never call it, so the ring stays at full strength")
	area.set_faint_candidates(true)
	assert_true(area.view.faint_ring)
	area.set_faint_candidates(false)
	assert_false(area.view.faint_ring)
