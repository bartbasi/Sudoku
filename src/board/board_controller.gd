class_name BoardController extends Node
## Maps board and pad input to the session (docs/ARCHITECTURE.md section 8
## and 18.5): a cell tap selects, a digit presses it, the mode button toggles
## the mode, Erase erases, Undo undoes and Redo redoes. Every rule is the
## session's; the controller only passes taps on and shows what came back: the
## click when result.click, the matching board effect, and the pad's mode, Undo,
## Redo and lock state, kept in step with the session's signals.
##
## Digit first (GDD 23). With no cell selected a pad digit is held, and a tap
## on a cell then acts on that cell with the digit and selects nothing. A tap
## on the selected cell unselects it. The tap table lives only in handle().
## Lessons set allow_digit_first to false and keep the 1.1 rules.
##
## A gate (lessons) sees each action first. When it refuses, nothing reaches
## the session and action_rejected is emitted instead.
##
## After a place or replace it also shows the group flash and plays the group
## chime (ARCHITECTURE.md 17.6, DESIGN_SYSTEM.md 11.8), or, when the puzzle is
## solved, the completion wave and the win fanfare. With show_counts on it
## keeps the pad's digit counts in step with the board.
## Owner: board-input-dev.

signal action_applied(action: BoardAction, result: ActionResult)
signal action_rejected(action: BoardAction)     # only when a gate refuses it
signal held_digit_changed(digit: int)           # 0 when let go

## Optional: func(action: BoardAction) -> bool. Lessons set it. An invalid
## Callable lets every action through.
var gate: Callable = Callable()

## The node whose play_click() plays the click. Null means the Audio autoload.
## Tests set their own.
var audio: Node = null

## True keeps the pad's digit counts in step with the session's board (9 minus
## the cells holding the digit): on setup and on every board change, whoever
## made it. False never gives the pad counts. Setting it updates the pad at once.
var show_counts: bool = false:
	set(value):
		if show_counts == value:
			return
		show_counts = value
		_sync_counts()

## False (lessons): no digit is ever held and tapping the selected cell again
## keeps it selected; the tap goes to the gate as a CELL action, as in 1.1.
var allow_digit_first: bool = true:
	set(value):
		allow_digit_first = value
		if not value:
			release_digit()

var _session: GameSession = null
var _view: BoardView = null
var _pad: NumberPad = null
var _held: int = 0


func setup(session: GameSession, view: BoardView, pad: NumberPad) -> void:
	_unlink()
	_session = session
	_view = view
	_pad = pad
	_apply_held(0)
	if _view != null:
		_view.session = session
		_view.cell_pressed.connect(_on_cell_pressed)
	if _pad != null:
		_pad.digit_pressed.connect(_on_digit_pressed)
		_pad.mode_pressed.connect(_on_mode_pressed)
		_pad.erase_pressed.connect(_on_erase_pressed)
		_pad.undo_pressed.connect(_on_undo_pressed)
		_pad.redo_pressed.connect(_on_redo_pressed)
	if _session != null:
		_session.mode_changed.connect(_on_mode_changed)
		_session.undo_available_changed.connect(_on_undo_available_changed)
		_session.redo_available_changed.connect(_on_redo_available_changed)
		_session.selection_changed.connect(_on_selection_changed)
		_session.completed.connect(_on_completed)
		_session.puzzle_over.connect(_on_puzzle_over)
		_session.board_changed.connect(_on_board_changed)
	_sync_pad()
	if show_counts:
		_sync_counts()


## The session set up last, or null.
func session() -> GameSession:
	return _session


## Runs one action as if it had been tapped: the gate, then the session. The
## tap table of GDD 23.2 and 23.3 lives here and nowhere else.
func handle(action: BoardAction) -> void:
	if _session == null or action == null:
		return
	# A cell tapped with a digit held acts on that cell. It is not shown to the
	# gate: only a play session holds a digit (lessons turn allow_digit_first off).
	var held_tap: bool = action.kind == BoardAction.Kind.CELL and _held != 0 and allow_digit_first
	if not held_tap and gate.is_valid() and not bool(gate.call(action)):
		action_rejected.emit(action)
		return
	var board: Board = _session.board
	var digits_before: PackedInt32Array = board.digits.duplicate() if board != null else PackedInt32Array()
	var marks_before: PackedByteArray = board.marks.duplicate() if board != null else PackedByteArray()
	var result: ActionResult = ActionResult.new()
	var acted: bool = false
	match action.kind:
		BoardAction.Kind.CELL:
			if held_tap:
				result = _session.press_digit_at(action.cell, _held)
				acted = true
			else:
				var was: int = _session.selected
				if allow_digit_first and action.cell == was and was != -1:
					_session.clear_selection()
				else:
					_session.select(action.cell)
				result.applied = _session.selected != was
		BoardAction.Kind.PAD:
			if allow_digit_first and not Sudoku.is_cell(_session.selected):
				_toggle_hold(action.digit)
			else:
				result = _session.press_digit(action.digit)
				acted = true
		BoardAction.Kind.MODE:
			var old_mode: int = _session.mode
			_session.toggle_mode()
			result.applied = _session.mode != old_mode
		BoardAction.Kind.ERASE:
			result = _session.erase()
			acted = true
		BoardAction.Kind.UNDO:
			result = _session.undo()
			acted = true
		BoardAction.Kind.REDO:
			result = _session.redo()
			acted = true
	if result.applied and action.kind in [BoardAction.Kind.UNDO, BoardAction.Kind.REDO]:
		release_digit()
	var places: bool = action.kind == BoardAction.Kind.PAD or held_tap
	var placed: bool = places and acted and result.applied and _placed_digit(digits_before, result.cell)
	if acted and result.applied:
		_start_effect(digits_before, marks_before, result, placed)
	if result.click:
		_play_click()
	if placed:
		_play_celebration(result)
	action_applied.emit(action, result)


## The digit held now, 0 for none (GDD 23).
func held_digit() -> int:
	return _held


## Lets go of a held digit; the pad and the view follow.
func release_digit() -> void:
	_apply_held(0)


## Redo as the pad's Redo key does it.
func redo() -> void:
	handle(BoardAction.create(BoardAction.Kind.REDO))


## A pad digit with nothing selected: holds it, lets go when it is the held
## one, or holds the other one instead (GDD 23.2). Nothing is held once the
## puzzle is finished or over.
func _toggle_hold(digit: int) -> void:
	if _session.is_completed or _session.is_over() or digit < 1 or digit > 9:
		return
	_apply_held(0 if digit == _held else digit)


func _apply_held(digit: int) -> void:
	if _pad != null and is_instance_valid(_pad):
		_pad.set_held(digit)
	if _view != null and is_instance_valid(_view):
		_view.held_digit = digit
	if digit == _held:
		return
	_held = digit
	held_digit_changed.emit(digit)


## The effect that shows what the action did to the cell it acted on, which is
## result.cell (undo and redo act on the step's cell, a held digit tap on the
## tapped cell). Undo therefore plays the effect of the reverse action
## (DESIGN_SYSTEM.md 6), and redo the effect of the action itself.
## A finished puzzle plays the completion wave over every cell instead.
func _start_effect(digits_before: PackedInt32Array, marks_before: PackedByteArray, result: ActionResult, placed: bool) -> void:
	if _view == null:
		return
	var board: Board = _session.board
	if result.completed:
		for cell: int in Sudoku.CELLS:
			_view.play_effect(CellEffect.Kind.COMPLETE, cell, board.digits[cell])
		return
	var cell: int = result.cell
	if not Sudoku.is_cell(cell) or digits_before.size() != Sudoku.CELLS:
		return
	var old_digit: int = digits_before[cell]
	var new_digit: int = board.digits[cell]
	if new_digit != 0 and new_digit != old_digit:
		_view.play_effect(CellEffect.Kind.PLACE, cell, new_digit)
		if placed:
			_start_group_effects(cell, result.completed_groups)
		return
	if new_digit == 0 and old_digit != 0:
		_view.play_effect(CellEffect.Kind.ERASE, cell, old_digit)
		return
	if new_digit != 0:
		return
	# A ring change in an empty cell. The effects animate the hand X, so only
	# a change to or from a hand cross gets one; an Auto Cross slash
	# appearing or going (undoing a restore of it, say) changes at once.
	for d: int in range(1, 10):
		var index: int = cell * 9 + d - 1
		var before: int = marks_before[index]
		var after: int = board.marks[index]
		if before == after:
			continue
		if after == Board.Mark.CROSSED_HAND:
			_view.play_effect(CellEffect.Kind.CROSS, cell, d)
		elif before == Board.Mark.CROSSED_HAND:
			_view.play_effect(CellEffect.Kind.RESTORE, cell, d)
		return


## True when the action left a new digit in the cell it acted on: a place or
## a replace, not a cross, a restore or a removal.
func _placed_digit(digits_before: PackedInt32Array, cell: int) -> bool:
	if not Sudoku.is_cell(cell) or digits_before.size() != Sudoku.CELLS or _session.board == null:
		return false
	var now: int = _session.board.digits[cell]
	return now != 0 and now != digits_before[cell]


## The group flash: every cell of every completed group, once, with its
## distance from the placed cell along its group (a cell in two groups takes
## the smaller). Motion adds the start delay.
func _start_group_effects(placed_cell: int, groups: PackedInt32Array) -> void:
	var steps: Dictionary[int, int] = {}
	for group: int in groups:
		var cells: PackedInt32Array = Sudoku.group_cells(group)
		var at: int = cells.find(placed_cell)
		if at < 0:
			continue
		for i: int in cells.size():
			var step: int = absi(i - at)
			if not steps.has(cells[i]) or step < steps[cells[i]]:
				steps[cells[i]] = step
	var ordered: Array[int] = []
	ordered.assign(steps.keys())
	ordered.sort()
	for cell: int in ordered:
		_view.play_effect(CellEffect.Kind.GROUP, cell, _session.board.digits[cell], steps[cell])


## The win fanfare for a solved puzzle, or else the group chime once for any
## number of completed groups.
func _play_celebration(result: ActionResult) -> void:
	if result.completed:
		_call_audio(&"play_win")
	elif not result.completed_groups.is_empty():
		_call_audio(&"play_group")


func _play_click() -> void:
	_call_audio(&"play_click")


func _call_audio(method: StringName) -> void:
	var player: Node = audio
	if player == null and is_inside_tree():
		player = get_node_or_null(^"/root/Audio")
	if player != null and player.has_method(method):
		player.call(method)


func _sync_pad() -> void:
	if _pad == null:
		return
	if _session == null:
		_pad.set_mode(GameSession.Mode.PLACE)
		_pad.set_undo_enabled(false)
		_pad.set_redo_enabled(false)
		_pad.set_locked(true)
		return
	_pad.set_mode(_session.mode)
	_pad.set_undo_enabled(_session.can_undo())
	_pad.set_redo_enabled(_session.can_redo())
	_pad.set_locked(_session.is_completed or _session.is_over())


func _sync_counts() -> void:
	if _pad == null:
		return
	var counts: PackedInt32Array = PackedInt32Array()
	if show_counts and _session != null and _session.board != null:
		var held: PackedInt32Array = _session.board.digit_counts()
		counts.resize(9)
		for d: int in range(1, 10):
			counts[d - 1] = maxi(0, 9 - held[d])
	_pad.set_remaining(counts)


func _unlink() -> void:
	if _view != null and is_instance_valid(_view) and _view.cell_pressed.is_connected(_on_cell_pressed):
		_view.cell_pressed.disconnect(_on_cell_pressed)
	if _pad != null and is_instance_valid(_pad):
		if _pad.digit_pressed.is_connected(_on_digit_pressed):
			_pad.digit_pressed.disconnect(_on_digit_pressed)
		if _pad.mode_pressed.is_connected(_on_mode_pressed):
			_pad.mode_pressed.disconnect(_on_mode_pressed)
		if _pad.erase_pressed.is_connected(_on_erase_pressed):
			_pad.erase_pressed.disconnect(_on_erase_pressed)
		if _pad.undo_pressed.is_connected(_on_undo_pressed):
			_pad.undo_pressed.disconnect(_on_undo_pressed)
		if _pad.redo_pressed.is_connected(_on_redo_pressed):
			_pad.redo_pressed.disconnect(_on_redo_pressed)
	if _session != null:
		if _session.mode_changed.is_connected(_on_mode_changed):
			_session.mode_changed.disconnect(_on_mode_changed)
		if _session.undo_available_changed.is_connected(_on_undo_available_changed):
			_session.undo_available_changed.disconnect(_on_undo_available_changed)
		if _session.redo_available_changed.is_connected(_on_redo_available_changed):
			_session.redo_available_changed.disconnect(_on_redo_available_changed)
		if _session.selection_changed.is_connected(_on_selection_changed):
			_session.selection_changed.disconnect(_on_selection_changed)
		if _session.puzzle_over.is_connected(_on_puzzle_over):
			_session.puzzle_over.disconnect(_on_puzzle_over)
		if _session.completed.is_connected(_on_completed):
			_session.completed.disconnect(_on_completed)
		if _session.board_changed.is_connected(_on_board_changed):
			_session.board_changed.disconnect(_on_board_changed)


func _on_cell_pressed(cell: int) -> void:
	handle(BoardAction.create(BoardAction.Kind.CELL, cell))


func _on_digit_pressed(digit: int) -> void:
	handle(BoardAction.create(BoardAction.Kind.PAD, -1, digit))


func _on_mode_pressed() -> void:
	handle(BoardAction.create(BoardAction.Kind.MODE))


func _on_erase_pressed() -> void:
	handle(BoardAction.create(BoardAction.Kind.ERASE))


func _on_undo_pressed() -> void:
	handle(BoardAction.create(BoardAction.Kind.UNDO))


func _on_redo_pressed() -> void:
	handle(BoardAction.create(BoardAction.Kind.REDO))


func _on_mode_changed(mode: int) -> void:
	if _pad != null:
		_pad.set_mode(mode)


func _on_undo_available_changed(_available: bool) -> void:
	# Ask the session rather than trust the flag: after completion it is false.
	if _pad != null and _session != null:
		_pad.set_undo_enabled(_session.can_undo())


func _on_redo_available_changed(_available: bool) -> void:
	if _pad != null and _session != null:
		_pad.set_redo_enabled(_session.can_redo())


## A cell and a held digit never exist together (GDD 23.1): whoever selects a
## cell lets go of the digit.
func _on_selection_changed(cell: int) -> void:
	if Sudoku.is_cell(cell) and _held != 0:
		release_digit()


func _on_board_changed(_cells: PackedInt32Array) -> void:
	if show_counts:
		_sync_counts()


func _on_completed(_seconds: int, _score: int) -> void:
	release_digit()
	if _pad != null:
		_pad.set_locked(true)
		_pad.set_undo_enabled(false)
		_pad.set_redo_enabled(false)


## The third mistake (GDD 25.4): the board is locked, nothing stays held.
func _on_puzzle_over() -> void:
	release_digit()
	if _pad != null:
		_pad.set_locked(true)
		_pad.set_undo_enabled(false)
		_pad.set_redo_enabled(false)
