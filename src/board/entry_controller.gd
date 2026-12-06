class_name EntryController extends Node
## The board of the "Your own puzzle" entry screen (docs/ARCHITECTURE.md 18.5,
## GDD 27.2), built from the same BoardView and NumberPad as play.
##
## It owns a board with no ring and no counts. A typed digit is written into
## both board.givens and board.digits, so the painter draws it as a given. The
## board is wrapped in a lesson session (no mode, no hint, no score) only so the
## view gets the selection, the row, column and box, and the same digit
## highlight from the session. The conflict look comes from the board's own
## conflict_cells as the digits are typed.
##
## Input is cell first. A cell tap selects it, a tap on the selected cell
## unselects it. A digit tap with a cell selected types that digit (the same
## digit again does nothing); with none selected it does nothing. Erase clears
## the selected cell. No mode, no hold, no Undo, no Redo, no hint, no sound.
## Owner: board-input-dev.

## A digit was typed, replaced or erased. Not sent by set_givens or clear_all.
signal changed()

var _session: GameSession = null
var _view: BoardView = null
var _pad: NumberPad = null


## Makes the entry board from start (81 values 0 to 9; anything else is
## ignored and the board starts empty) and shows it in view, with pad in entry
## mode. Calling it again moves the controller to the new view and pad.
func setup(view: BoardView, pad: NumberPad, start: PackedInt32Array = PackedInt32Array()) -> void:
	_unlink()
	_view = view
	_pad = pad
	var board: Board = Board.create(start)
	if board == null:
		board = Board.create(_empty())
	_session = GameSession.for_lesson(board, GameSession.Mode.PLACE, -1)
	if _view != null:
		_view.show_ring = false
		_view.held_digit = 0
		_view.session = _session
		_view.cell_pressed.connect(_on_cell_pressed)
	if _pad != null:
		_pad.set_entry_mode(true)
		_pad.set_remaining(PackedInt32Array())
		_pad.set_locked(false)
		_pad.digit_pressed.connect(_on_digit_pressed)
		_pad.erase_pressed.connect(_on_erase_pressed)
	_refresh()


## A copy of the 81 typed digits.
func givens() -> PackedInt32Array:
	if _session == null:
		return _empty()
	return _session.board.givens.duplicate()


## Replaces every typed digit. False and no change unless values is 81 numbers
## from 0 to 9. The selection stays.
func set_givens(values: PackedInt32Array) -> bool:
	if _session == null or not Sudoku.is_grid(values):
		return false
	_write(values)
	_refresh()
	return true


func digit_count() -> int:
	var count: int = 0
	for digit: int in givens():
		if digit != 0:
			count += 1
	return count


## Board.conflict_cells() of the typed digits, ascending.
func conflict_cells() -> PackedInt32Array:
	if _session == null:
		return PackedInt32Array()
	return _session.board.conflict_cells()


## The selected cell, or -1.
func selected() -> int:
	return _session.selected if _session != null else -1


## Empties the board and the selection, for after a puzzle starts from it.
func clear_all() -> void:
	if _session == null:
		return
	_write(_empty())
	_session.clear_selection()
	_refresh()


func _write(values: PackedInt32Array) -> void:
	var board: Board = _session.board
	board.givens = values.duplicate()
	board.digits = values.duplicate()


func _empty() -> PackedInt32Array:
	var out: PackedInt32Array = PackedInt32Array()
	out.resize(Sudoku.CELLS)
	out.fill(0)
	return out


func _refresh() -> void:
	if _view != null and is_instance_valid(_view):
		_view.refresh()


func _on_cell_pressed(cell: int) -> void:
	if _session == null:
		return
	if cell == _session.selected:
		_session.clear_selection()
	else:
		_session.select(cell)


func _on_digit_pressed(digit: int) -> void:
	var cell: int = selected()
	if not Sudoku.is_cell(cell) or digit < 1 or digit > 9 or _session.board.givens[cell] == digit:
		return
	_session.board.givens[cell] = digit
	_session.board.digits[cell] = digit
	_refresh()
	changed.emit()


func _on_erase_pressed() -> void:
	var cell: int = selected()
	if not Sudoku.is_cell(cell) or _session.board.givens[cell] == 0:
		return
	_session.board.givens[cell] = 0
	_session.board.digits[cell] = 0
	_refresh()
	changed.emit()


func _unlink() -> void:
	if _view != null and is_instance_valid(_view) and _view.cell_pressed.is_connected(_on_cell_pressed):
		_view.cell_pressed.disconnect(_on_cell_pressed)
	if _pad != null and is_instance_valid(_pad):
		if _pad.digit_pressed.is_connected(_on_digit_pressed):
			_pad.digit_pressed.disconnect(_on_digit_pressed)
		if _pad.erase_pressed.is_connected(_on_erase_pressed):
			_pad.erase_pressed.disconnect(_on_erase_pressed)
