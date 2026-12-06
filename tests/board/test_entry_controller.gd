extends "res://tests/unit_test.gd"
## EntryController (GDD 27.2, ARCHITECTURE.md 18.5): the entry screen's board.
## Cell first only, typed digits drawn as givens, conflicts as they are typed,
## Erase, the keys that do not exist here, and PlayArea.setup_entry.

const Fx := preload("res://tests/board/board_fixtures.gd")

var view: BoardView
var pad: NumberPad
var entry: EntryController
var changes: int = 0


func _build(start: PackedInt32Array = PackedInt32Array()) -> void:
	view = BoardView.new()
	view.skin = Fx.light()
	view.size = Vector2(344, 344)
	pad = NumberPad.new()
	pad.skin = Fx.light()
	pad.size = Vector2(352.0, 152.0)
	entry = EntryController.new()
	for node: Node in [view, pad, entry]:
		Fx.root().add_child(node)
	entry.changed.connect(func() -> void: changes += 1)
	entry.setup(view, pad, start)


func _tap_cell(cell: int) -> void:
	view.cell_pressed.emit(cell)


func _tap_digit(digit: int) -> void:
	pad.digit_pressed.emit(digit)


func _digits(values: Array[int]) -> PackedInt32Array:
	var out: PackedInt32Array = PackedInt32Array()
	out.resize(81)
	out.fill(0)
	for i: int in values.size():
		out[i] = values[i]
	return out


# The board ------------------------------------------------------------------------------

func test_setup_makes_an_empty_board_with_no_ring_and_the_pad_in_entry_mode() -> void:
	_build()
	assert_eq(entry.givens(), _digits([]))
	assert_eq(entry.digit_count(), 0)
	assert_eq(entry.selected(), -1)
	assert_false(view.show_ring)
	assert_false(view.draw_state().show_ring)
	assert_true(pad.is_entry_mode())
	assert_eq(pad.remaining(1), -1, "no counts")
	assert_true(view.session != null and view.session.board != null)


func test_a_start_board_is_kept_and_bad_input_is_ignored() -> void:
	var start: PackedInt32Array = _digits([5, 3, 0, 0, 7])
	_build(start)
	assert_eq(entry.givens(), start)
	assert_eq(entry.digit_count(), 3)
	for bad: PackedInt32Array in [PackedInt32Array([1, 2, 3]), _digits([10]), _digits([-1])]:
		var again: EntryController = EntryController.new()
		again.setup(BoardView.new(), NumberPad.new(), bad)
		assert_eq(again.givens(), _digits([]), "anything but 81 values of 0 to 9 starts empty")
		again.free()


func test_the_board_has_the_digits_as_givens() -> void:
	_build()
	_tap_cell(10)
	_tap_digit(4)
	var board: Board = view.session.board
	assert_eq(board.givens[10], 4, "written into the givens")
	assert_eq(board.digits[10], 4, "and the digits")
	assert_true(board.is_given(10))
	var state: BoardDrawState = view.draw_state()
	assert_eq(state.givens[10], 4, "the painter draws it as a given")
	assert_eq(state.digits[10], 4)


# Input ------------------------------------------------------------------------------------

func test_a_cell_tap_selects_and_the_same_cell_unselects() -> void:
	_build()
	_tap_cell(30)
	assert_eq(entry.selected(), 30)
	_tap_cell(31)
	assert_eq(entry.selected(), 31)
	_tap_cell(31)
	assert_eq(entry.selected(), -1)
	assert_eq(changes, 0, "selecting is not a change")


func test_a_digit_types_replaces_and_the_same_digit_does_nothing() -> void:
	_build()
	_tap_cell(30)
	_tap_digit(5)
	assert_eq(entry.givens()[30], 5)
	assert_eq(changes, 1)
	_tap_digit(5)
	assert_eq(changes, 1, "the same digit again does nothing")
	_tap_digit(6)
	assert_eq(entry.givens()[30], 6)
	assert_eq(changes, 2)
	assert_eq(entry.digit_count(), 1)
	assert_eq(entry.selected(), 30, "the selection stays for the next digit")


func test_a_digit_with_no_cell_selected_does_nothing() -> void:
	_build()
	_tap_digit(5)
	assert_eq(entry.digit_count(), 0)
	assert_eq(changes, 0)
	assert_eq(pad.held(), 0, "nothing is ever held here")
	_tap_cell(5)
	_tap_cell(5)
	_tap_digit(5)
	assert_eq(entry.digit_count(), 0, "unselected again: still nothing")


func test_erase_clears_the_selected_cell_only() -> void:
	_build()
	_tap_cell(30)
	_tap_digit(5)
	pad.erase_pressed.emit()
	assert_eq(entry.digit_count(), 0)
	assert_eq(changes, 2)
	pad.erase_pressed.emit()
	assert_eq(changes, 2, "an empty cell: nothing to erase")
	_tap_cell(30)
	pad.erase_pressed.emit()
	assert_eq(changes, 2, "nothing selected: nothing happens")


func test_a_clash_shows_the_conflict_look_as_it_is_typed() -> void:
	_build()
	_tap_cell(0)
	_tap_digit(7)
	assert_true(entry.conflict_cells().is_empty())
	_tap_cell(8)
	_tap_digit(7)
	assert_eq(entry.conflict_cells(), PackedInt32Array([0, 8]), "both cells of the row, ascending")
	assert_eq(view.draw_state().conflicts, PackedInt32Array([0, 8]))
	_tap_digit(3)
	assert_true(entry.conflict_cells().is_empty(), "replaced: the clash is gone")


func test_the_highlights_follow_the_selection() -> void:
	_build()
	_tap_cell(0)
	_tap_digit(7)
	_tap_cell(80)
	_tap_digit(7)
	_tap_cell(0)
	_tap_cell(0)
	_tap_cell(80)
	var state: BoardDrawState = view.draw_state()
	assert_eq(state.selected, 80)
	assert_eq(state.peers, Sudoku.peers(80), "row, column and box")
	assert_eq(state.same_digit, PackedInt32Array([0]), "the same digit")
	assert_eq(state.mistakes.size(), 0, "no mistakes here")
	assert_true(state.hint_targets.is_empty())


func test_no_sound_no_effects_and_no_undo() -> void:
	_build()
	_tap_cell(0)
	_tap_digit(1)
	assert_true(view.running_effects().is_empty())
	assert_false(pad.is_undo_enabled())
	assert_false(pad.is_redo_enabled())
	assert_eq(view.session.mode, GameSession.Mode.PLACE)
	assert_false(view.session.can_undo())


func test_the_keys_that_do_not_exist_here_do_nothing() -> void:
	_build()
	_tap_cell(0)
	_tap_digit(1)
	var before: PackedInt32Array = entry.givens()
	pad.undo_pressed.emit()
	pad.redo_pressed.emit()
	pad.mode_pressed.emit()
	assert_eq(entry.givens(), before)
	assert_eq(changes, 1)
	# And a tap on the pad where UNDO, REDO and the mode buttons were hits no tool.
	for control: StringName in [&"undo", &"redo", &"place", &"cross_out"] as Array[StringName]:
		assert_eq(pad.touch_rect_global(control), Rect2(), "%s has no touch area" % control)


# Whole board calls ------------------------------------------------------------------------

func test_set_givens_replaces_and_refuses_bad_input() -> void:
	_build()
	var values: PackedInt32Array = _digits([1, 2, 3, 4])
	assert_true(entry.set_givens(values))
	assert_eq(entry.givens(), values)
	assert_eq(view.session.board.digits, values, "the digits follow")
	assert_eq(changes, 0, "set_givens is not a typed change")
	var count: int = view._redraw_requests
	assert_false(entry.set_givens(PackedInt32Array([1, 2, 3])))
	assert_false(entry.set_givens(_digits([10])))
	assert_false(entry.set_givens(_digits([-1])))
	assert_eq(entry.givens(), values, "no change")
	assert_eq(view._redraw_requests, count)


func test_givens_is_a_copy() -> void:
	_build()
	var copy: PackedInt32Array = entry.givens()
	copy[0] = 9
	assert_eq(entry.givens()[0], 0)
	var values: PackedInt32Array = _digits([1])
	entry.set_givens(values)
	values[0] = 5
	assert_eq(entry.givens()[0], 1, "set_givens takes a copy too")


func test_a_change_redraws_the_view() -> void:
	_build()
	_tap_cell(0)
	var count: int = view._redraw_requests
	_tap_digit(1)
	assert_true(view._redraw_requests > count, "refresh() after a typed digit")
	count = view._redraw_requests
	pad.erase_pressed.emit()
	assert_true(view._redraw_requests > count, "and after an erase")
	count = view._redraw_requests
	entry.set_givens(_digits([2]))
	assert_true(view._redraw_requests > count)


func test_clear_all_empties_the_board_and_the_selection() -> void:
	_build()
	_tap_cell(0)
	_tap_digit(1)
	_tap_cell(1)
	_tap_digit(2)
	entry.clear_all()
	assert_eq(entry.digit_count(), 0)
	assert_eq(entry.selected(), -1)
	assert_eq(view.draw_state().givens, _digits([]))
	assert_eq(changes, 2, "clear_all is not a typed change")


func test_set_up_again_follows_the_new_view_and_pad() -> void:
	_build()
	var other_view: BoardView = BoardView.new()
	var other_pad: NumberPad = NumberPad.new()
	Fx.root().add_child(other_view)
	Fx.root().add_child(other_pad)
	entry.setup(other_view, other_pad)
	_tap_cell(0)
	_tap_digit(1)
	assert_eq(entry.digit_count(), 0, "the old view and pad are no longer listened to")
	other_view.cell_pressed.emit(0)
	other_pad.digit_pressed.emit(1)
	assert_eq(entry.digit_count(), 1)
	assert_true(other_pad.is_entry_mode())
	other_view.free()
	other_pad.free()


# PlayArea.setup_entry and footer_height ----------------------------------------------------

func _area(w: float, h: float, footer: float) -> PlayArea:
	var skin: GameSkin = Fx.light()
	var area: PlayArea = PlayArea.new()
	area.skin = skin
	area.theme = ThemeFactory.build(skin)
	area.header_height = Layout.HEADER_ROW
	area.footer_height = footer
	Fx.root().add_child(area)
	area.position = Vector2(0.0, 32.0)
	area.size = Vector2(w, h - 32.0 - 24.0)
	area.notification(Control.NOTIFICATION_RESIZED)
	return area


func test_setup_entry_wires_the_area() -> void:
	var area: PlayArea = _area(360.0, 800.0, 0.0)
	var own: EntryController = EntryController.new()
	area.setup_entry(own)
	assert_eq(own.get_parent(), area, "the area keeps the controller")
	assert_true(area.pad.is_entry_mode())
	assert_false(area.view.show_ring)
	assert_true(area.view.session != null)
	area.view.cell_pressed.emit(4)
	area.pad.digit_pressed.emit(6)
	assert_eq(own.givens()[4], 6)
	assert_true(own.set_givens(_digits([9])), "the screen then sets the digits it kept")
	assert_eq(area.view.draw_state().digits[0], 9)
	area.free()


func test_footer_height_leaves_a_strip_at_the_bottom() -> void:
	var plain: PlayArea = _area(360.0, 800.0, 0.0)
	assert_eq(plain.footer_rect().size.y, 0.0)
	var board_plain: float = plain.view.board_square().size.x
	plain.free()
	var area: PlayArea = _area(360.0, 800.0, 72.0)
	var footer: Rect2 = area.footer_rect_global()
	var skin: GameSkin = Fx.light()
	assert_eq(footer.size.y, 72.0)
	assert_true(absf(footer.end.y - (800.0 - 24.0 - skin.page_margin)) < 0.001, "at the bottom of the content box")
	assert_true(absf(footer.size.x - area.band_rect().size.x) < 0.001, "as wide as the column")
	assert_true(area.pad.get_global_rect().end.y <= footer.position.y + 0.001, "the pad ends above it")
	assert_true(area.view.board_square().size.x <= board_plain + 0.001)
	area.footer_height = -4.0
	assert_eq(area.footer_height, 0.0, "below zero counts as zero")
	assert_eq(area.footer_rect().size.y, 0.0)
	area.free()


func test_footer_in_the_small_window_keeps_the_board_over_the_floor() -> void:
	var area: PlayArea = _area(320.0, 568.0, 0.0)
	area.header_height = 48.0
	var own: EntryController = EntryController.new()
	area.setup_entry(own)
	assert_eq(area.arrangement(), Layout.Arrangement.STACKED)
	assert_true(area.view.board_square().size.x >= Layout.BOARD_MIN - 0.001, "board %s" % area.view.board_square())
	area.free()
