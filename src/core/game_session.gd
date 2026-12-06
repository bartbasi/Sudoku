class_name GameSession
extends RefCounted
## The whole state of one puzzle or one lesson board, and every rule that
## changes it (GDD sections 2 to 10 and 12).
##
## Signal order: board_changed always comes first, then selection_changed,
## hint_changed, score_changed, undo_available_changed,
## redo_available_changed and mistakes_changed as they apply, then
## puzzle_over, and completed or full_board_conflict last. State is fully
## updated before the first signal, so a listener that saves on board_changed
## already sees is_completed and is_over.
##
## The session reads the solution only for strict mode's mistakes (GDD 25),
## and otherwise stores it for hints.
## A lesson session (level -1) keeps Auto Cross off, is never strict and has
## no timer, score, hints or completion (GDD 15.4).
## An own puzzle (GDD 27) has a custom puzzle id, its grade 0 to 5 in level,
## and no score: score, hint cost, time bonus and final score are 0.

const DataCheck := preload("res://src/core/data_check.gd")

enum Mode { PLACE = 0, CROSS_OUT = 1 }

## Upper bound for a saved timer: about 31 years.
const MAX_ELAPSED := 1.0e9
const MAX_PUZZLE_ID_LENGTH := DataCheck.MAX_PUZZLE_ID_LENGTH
## The third mistake ends a strict puzzle (GDD 25.2).
const MAX_MISTAKES := 3
## An own puzzle's hints are free and not capped by score; the count stops here.
const MAX_OWN_HINTS := 999

signal board_changed(cells: PackedInt32Array)
signal selection_changed(cell: int)
signal mode_changed(mode: int)
signal score_changed(score: int)
signal hint_changed(hint: Hint)
signal undo_available_changed(available: bool)
signal redo_available_changed(available: bool)
signal mistakes_changed(count: int)
signal puzzle_over()
signal full_board_conflict()
signal completed(final_seconds: int, final_score: int)

var puzzle_id: String = ""
## 0 to 4, or the grade 0 to 5 for an own puzzle (is_own), or -1 for a lesson.
var level: int = -1
var solution: PackedInt32Array = PackedInt32Array()
var board: Board = null
var mode: int = Mode.PLACE
var selected: int = -1
var auto_cross: bool = false
var elapsed: float = 0.0
var hints_bought: int = 0
var hint: Hint = null
var is_completed: bool = false
## The date of a daily puzzle, "" for any other puzzle. Set by App right after
## create(). Saved as "daily"; from_dict() takes a missing key as "".
var daily_date: String = ""
## Fixed when the session is made, saved, never changed afterwards (GDD 25.1).
var strict: bool = false
## Wrong digits placed in a strict puzzle. Only ever goes up (GDD 25.2).
var mistakes: int = 0

var _undo: Array[UndoStep] = []
## Memory only: what Undo took, newest last (GDD 24). Never saved.
var _redo: Array[UndoStep] = []


## A new puzzle: no cell selected, Place mode, timer at 0, no hints. With
## Auto Cross on, its rules run at once (not an undo step). Returns null if
## the level is not 0 to 4, the id is an own puzzle's id, givens is not a
## grid, or solution is not a complete solution that agrees with every given.
static func create(new_puzzle_id: String, new_level: int, givens: PackedInt32Array, new_solution: PackedInt32Array, new_auto_cross: bool, new_strict: bool = false) -> GameSession:
	if not Levels.is_valid(new_level) or DataCheck.is_custom_id(new_puzzle_id):
		return null
	return _make(new_puzzle_id, new_level, givens, new_solution, new_auto_cross, new_strict)


## An own puzzle (GDD 27). Null unless grade is 0 to 5, custom_id is "c" and
## 81 digits that equal givens, and the solution fits the givens.
static func create_own(custom_id: String, grade: int, givens: PackedInt32Array, new_solution: PackedInt32Array, new_auto_cross: bool, new_strict: bool = false) -> GameSession:
	if not Levels.is_grade(grade) or not DataCheck.is_custom_id(custom_id):
		return null
	if not Sudoku.is_grid(givens) or DataCheck.ints_to_text(givens) != custom_id.substr(1):
		return null
	return _make(custom_id, grade, givens, new_solution, new_auto_cross, new_strict)


static func _make(new_puzzle_id: String, new_level: int, givens: PackedInt32Array, new_solution: PackedInt32Array, new_auto_cross: bool, new_strict: bool) -> GameSession:
	if not _solution_fits(new_solution, givens):
		return null
	var session: GameSession = GameSession.new()
	session.puzzle_id = new_puzzle_id
	session.level = new_level
	session.solution = new_solution.duplicate()
	session.board = Board.create(givens)
	session.auto_cross = new_auto_cross
	session.strict = new_strict
	if new_auto_cross:
		session._run_auto_cross()
	return session


## Try again (GDD 25.5): the same puzzle id, level, solution, givens, strict
## mode and daily date as a new session. Empty ring, no digits typed, no
## mistakes, timer at 0, no hints, empty undo and redo lists, Place mode,
## nothing selected. Null for a lesson session.
func fresh_copy(new_auto_cross: bool) -> GameSession:
	if level < 0 or board == null:
		return null
	var session: GameSession = GameSession.new()
	session.puzzle_id = puzzle_id
	session.level = level
	session.solution = solution.duplicate()
	session.board = Board.create(board.givens)
	session.auto_cross = new_auto_cross
	session.strict = strict
	session.daily_date = daily_date
	if new_auto_cross:
		session._run_auto_cross()
	return session


## Wraps a lesson board as it is (not copied). An invalid mode becomes Place
## and an invalid selection becomes -1. Null if board is null.
static func for_lesson(lesson_board: Board, new_mode: int, new_selected: int) -> GameSession:
	if lesson_board == null:
		return null
	var session: GameSession = GameSession.new()
	session.board = lesson_board
	session.mode = new_mode if new_mode == Mode.CROSS_OUT else Mode.PLACE
	session.selected = new_selected if Sudoku.is_cell(new_selected) else -1
	return session


# Selection and mode -----------------------------------------------------------

## An own puzzle: its id is "c" and 81 digits. level then holds the grade.
func is_own() -> bool:
	return DataCheck.is_custom_id(puzzle_id)


## "Beginner" to "Expert" for an ordinary puzzle, "Beginner" to "Beyond Expert"
## for an own one, "" for a lesson.
func level_label() -> String:
	if is_own():
		return Levels.grade_name(level)
	return Levels.name_of(level)


## True for a puzzle that earns records: not a lesson and not an own puzzle.
## The only guard for stats, Started, the scoreboard, career, history,
## trophies, the daily log and the last level.
func counts_for_records() -> bool:
	return level >= 0 and not is_own()


## The third mistake was made (strict only). The board is locked.
func is_over() -> bool:
	return strict and mistakes >= MAX_MISTAKES


## Strict, not a given, holds a digit, and it differs from the solution.
func is_mistake_cell(cell: int) -> bool:
	if not strict or board == null or not Sudoku.is_cell(cell) or solution.size() != Sudoku.CELLS:
		return false
	if board.givens[cell] != 0:
		return false
	var digit: int = board.digits[cell]
	return digit != 0 and digit != solution[cell]


## Every cell for which is_mistake_cell holds, ascending.
func mistake_cells() -> PackedInt32Array:
	var out: PackedInt32Array = PackedInt32Array()
	if not strict or board == null:
		return out
	for cell: int in Sudoku.CELLS:
		if is_mistake_cell(cell):
			out.append(cell)
	return out


## Completed or over: no input is taken.
func _is_locked() -> bool:
	return is_completed or is_over()


## Selects any cell, given or not (GDD 2.2). Ignored outside 0 to 80 and
## once the puzzle is complete or over.
func select(cell: int) -> void:
	if _is_locked() or not Sudoku.is_cell(cell) or cell == selected:
		return
	selected = cell
	selection_changed.emit(selected)


## Nothing is selected afterwards (GDD 23.2). Ignored when nothing is selected
## and once the puzzle is complete or over. Lessons never call it.
func clear_selection() -> void:
	if _is_locked() or selected == -1:
		return
	selected = -1
	selection_changed.emit(selected)


## Not an undo step; the board and selection stay (GDD 3.3).
func set_mode(new_mode: int) -> void:
	if _is_locked() or (new_mode != Mode.PLACE and new_mode != Mode.CROSS_OUT) or new_mode == mode:
		return
	mode = new_mode
	mode_changed.emit(mode)


func toggle_mode() -> void:
	set_mode(Mode.CROSS_OUT if mode == Mode.PLACE else Mode.PLACE)


# Actions ----------------------------------------------------------------------

## Place mode places or replaces; Cross Out mode crosses or restores (GDD 3.2).
func press_digit(d: int) -> ActionResult:
	return press_digit_at(selected, d)


## What press_digit does, on cell instead of the selected cell, and without
## changing the selection. Used for a held digit (GDD 23.3). result.cell is
## the cell acted on.
func press_digit_at(cell: int, d: int) -> ActionResult:
	if not _can_act_on(cell) or d < 1 or d > 9:
		return ActionResult.new()
	if board.is_given(cell):
		return ActionResult.new()
	var current: int = board.digits[cell]
	var step: UndoStep = UndoStep.new()
	step.cell = cell
	if mode == Mode.PLACE:
		if current == d:
			return ActionResult.new()
		step.kind = UndoStep.Kind.PLACE if current == 0 else UndoStep.Kind.REPLACE
		step.old_digit = current
		step.new_digit = d
		board.digits[cell] = d
		if auto_cross:
			step.mark_changes = _run_auto_cross()
		return _finish_step(step)
	if current != 0:
		return ActionResult.new()
	var index: int = cell * 9 + d - 1
	var before: int = board.marks[index]
	var after: int = Board.Mark.RESTORED_HAND
	step.kind = UndoStep.Kind.RESTORE
	if before == Board.Mark.OPEN or before == Board.Mark.RESTORED_HAND:
		after = Board.Mark.CROSSED_HAND
		step.kind = UndoStep.Kind.CROSS
	board.marks[index] = after
	step.mark_changes = PackedInt32Array([index, before, after])
	return _finish_step(step)


## Removes a placed digit; the ring shows again (GDD 3.2 and 4.3).
func erase() -> ActionResult:
	if not _can_act_on(selected):
		return ActionResult.new()
	var cell: int = selected
	if board.is_given(cell) or board.digits[cell] == 0:
		return ActionResult.new()
	var step: UndoStep = UndoStep.new()
	step.kind = UndoStep.Kind.ERASE
	step.cell = cell
	step.old_digit = board.digits[cell]
	step.new_digit = 0
	board.digits[cell] = 0
	if auto_cross:
		step.mark_changes = _run_auto_cross()
	return _finish_step(step)


## Reverses the latest step exactly, then runs Auto Cross if it is on
## (GDD 5.4 and 7.2). Selects the step's cell, keeps the mode, closes a hint.
## The step goes on the redo list. A mistake already counted stays counted.
func undo() -> ActionResult:
	var result: ActionResult = ActionResult.new()
	if not can_undo():
		return result
	var step: UndoStep = _undo.pop_back()
	var had_redo: bool = not _redo.is_empty()
	_redo.append(step)
	result.cell = step.cell
	board.digits[step.cell] = step.old_digit
	var changes: PackedInt32Array = step.mark_changes
	var i: int = changes.size() - 3
	while i >= 0:
		board.marks[changes[i]] = changes[i + 1]
		i -= 3
	var extra: PackedInt32Array = PackedInt32Array()
	if auto_cross:
		extra = _run_auto_cross()
	result.applied = true
	result.changed_cells = _cells_of(step.cell, changes + extra)
	var selection_moved: bool = selected != step.cell
	selected = step.cell
	result.hint_closed = _drop_hint()
	board_changed.emit(result.changed_cells)
	if selection_moved:
		selection_changed.emit(selected)
	if result.hint_closed:
		hint_changed.emit(null)
	if _undo.is_empty():
		undo_available_changed.emit(false)
	if not had_redo:
		redo_available_changed.emit(true)
	return result


func can_undo() -> bool:
	return board != null and not _is_locked() and not _undo.is_empty()


## An unlocked board with a non empty redo list (GDD 24).
func can_redo() -> bool:
	return board != null and not _is_locked() and not _redo.is_empty()


## Puts back the newest step Undo took, exactly: the digit change and every
## recorded mark change, Auto Cross changes included, whether Auto Cross is on
## or not. Then, if Auto Cross is on, its rules run again as after an undo.
## Selects the step's cell, closes a hint. No click, no completed groups, never
## counts a mistake, never completes the puzzle: a full board with a clash
## gives full_board_conflict, as a placement does (GDD 24.5).
func redo() -> ActionResult:
	var result: ActionResult = ActionResult.new()
	if not can_redo():
		return result
	var step: UndoStep = _redo.pop_back()
	var had_undo: bool = not _undo.is_empty()
	_undo.append(step)
	board.digits[step.cell] = step.new_digit
	var changes: PackedInt32Array = step.mark_changes
	for i: int in range(0, changes.size(), 3):
		board.marks[changes[i]] = changes[i + 2]
	var extra: PackedInt32Array = PackedInt32Array()
	if auto_cross:
		extra = _run_auto_cross()
	result.applied = true
	result.cell = step.cell
	result.changed_cells = _cells_of(step.cell, changes + extra)
	var selection_moved: bool = selected != step.cell
	selected = step.cell
	result.hint_closed = _drop_hint()
	var is_placement: bool = step.kind == UndoStep.Kind.PLACE or step.kind == UndoStep.Kind.REPLACE
	if is_placement and board.is_full() and not board.conflict_cells().is_empty():
		result.full_board_conflict = true
	board_changed.emit(result.changed_cells)
	if selection_moved:
		selection_changed.emit(selected)
	if result.hint_closed:
		hint_changed.emit(null)
	if not had_undo:
		undo_available_changed.emit(true)
	if _redo.is_empty():
		redo_available_changed.emit(false)
	if result.full_board_conflict:
		full_board_conflict.emit()
	return result


## Turning Auto Cross on runs its rules now; turning it off changes nothing
## (GDD 5.1). Never an undo step. Ignored by lesson sessions, where Auto
## Cross is always off (GDD 15.4). After completion or the end of a strict
## puzzle only the flag changes.
func set_auto_cross(on: bool) -> void:
	if level < 0:
		return
	auto_cross = on
	if not on or _is_locked() or board == null:
		return
	var changes: PackedInt32Array = _run_auto_cross()
	if not changes.is_empty():
		board_changed.emit(_cells_of(-1, changes))


# Timer ------------------------------------------------------------------------

## Ignored after completion or the end of a strict puzzle, in lessons, and for
## a negative or non-finite value.
func add_time(seconds: float) -> void:
	if level < 0 or _is_locked() or not is_finite(seconds) or seconds <= 0.0:
		return
	elapsed = minf(elapsed + seconds, MAX_ELAPSED)


func elapsed_seconds() -> int:
	return int(floorf(elapsed))


# Score and hints --------------------------------------------------------------

## The live score S (GDD 9.2). 0 in lessons and for an own puzzle (GDD 27.5).
func score() -> int:
	if level < 0 or is_own():
		return 0
	return Scoring.live_score(level, hints_bought)


## 0 for an own puzzle: its hints are free (GDD 27.5).
func hint_cost() -> int:
	if is_own():
		return 0
	return Scoring.hint_cost(level)


## GDD 10.4: a puzzle, not complete or over, no hint on screen, and score >=
## cost. For an own puzzle the score is never read: only the count caps it.
func can_buy_hint() -> bool:
	if level < 0 or board == null or _is_locked() or hint != null:
		return false
	if is_own():
		return hints_bought < MAX_OWN_HINTS
	return hints_bought < Scoring.MAX_HINTS and score() >= hint_cost()


## Charges one hint and shows it. Not an undo step.
func buy_hint(new_hint: Hint) -> bool:
	if new_hint == null or not can_buy_hint():
		return false
	hints_bought += 1
	hint = new_hint
	hint_changed.emit(hint)
	score_changed.emit(score())
	return true


func close_hint() -> void:
	if _drop_hint():
		hint_changed.emit(null)


## T, after completion. 0 before, and always 0 for an own puzzle.
func time_bonus() -> int:
	if not is_completed or is_own():
		return 0
	return Scoring.time_bonus(level, elapsed_seconds())


## F = S + T, after completion. 0 before, and always 0 for an own puzzle.
func final_score() -> int:
	if not is_completed or is_own():
		return 0
	return Scoring.final_score(level, hints_bought, elapsed_seconds())


# Highlights -------------------------------------------------------------------

func peer_cells() -> PackedInt32Array:
	return Sudoku.peers(selected)


## Every other cell holding the selected cell's digit (GDD 2.3).
func same_digit_cells() -> PackedInt32Array:
	var out: PackedInt32Array = PackedInt32Array()
	if board == null:
		return out
	var value: int = board.digit(selected)
	if value == 0:
		return out
	for cell: int in Sudoku.CELLS:
		if cell != selected and board.digits[cell] == value:
			out.append(cell)
	return out


# Saving -----------------------------------------------------------------------

## Everything in GDD 14 for a puzzle in progress, undo history and the hint
## on screen included. The score is stored as hints_bought. The redo list and
## a held digit are never saved (GDD 24.4, 23.1).
## For a large history on the main thread, use save_snapshot() and
## snapshot_to_dict() instead.
func to_dict() -> Dictionary:
	var steps: Array = []
	for step: UndoStep in _undo:
		steps.append(step.to_dict())
	return {
		"puzzle_id": puzzle_id,
		"level": level,
		"solution": DataCheck.ints_to_text(solution),
		"board": board.to_dict() if board != null else null,
		"mode": mode,
		"selected": selected,
		"auto_cross": auto_cross,
		"elapsed": elapsed,
		"hints_bought": hints_bought,
		"hint": hint.to_dict() if hint != null else null,
		"undo": steps,
		"daily": daily_date,
		"strict": strict,
		"mistakes": mistakes,
	}


## to_dict() with "undo" holding a shallow copy of the UndoStep objects
## instead of their dictionaries. Cheap enough for the main thread at any
## history length: the rest of to_dict() is small and fixed in size.
## Pass the result to snapshot_to_dict(), on any thread, to get to_dict().
func save_snapshot() -> Dictionary:
	return {
		"puzzle_id": puzzle_id,
		"level": level,
		"solution": DataCheck.ints_to_text(solution),
		"board": board.to_dict() if board != null else null,
		"mode": mode,
		"selected": selected,
		"auto_cross": auto_cross,
		"elapsed": elapsed,
		"hints_bought": hints_bought,
		"hint": hint.to_dict() if hint != null else null,
		"undo": _undo.duplicate(),
		"daily": daily_date,
		"strict": strict,
		"mistakes": mistakes,
	}


## Turns a save_snapshot() into exactly what to_dict() returned at that
## moment. Safe on a worker thread while the session keeps playing: the
## snapshot owns its own list, and a recorded UndoStep is never changed
## (undo only pops it, and Auto Cross reruns record their changes in new
## steps or nowhere). Returns a new dictionary; the snapshot is not changed.
## Steps that are already dictionaries are kept as they are.
static func snapshot_to_dict(snapshot: Dictionary) -> Dictionary:
	var out: Dictionary = snapshot.duplicate()
	var steps: Array = []
	var items: Variant = snapshot.get("undo")
	if typeof(items) == TYPE_ARRAY:
		for item: Variant in items as Array:
			if item is UndoStep:
				steps.append((item as UndoStep).to_dict())
			else:
				steps.append(item)
	out["undo"] = steps
	return out


## A puzzle in progress, or null if anything is missing or invalid. Checks
## types and ranges, that the solution is complete and agrees with the
## givens, that the board is not already solved, that no undo step touches a
## given, and that undoing every step in turn leads back to the givens.
static func from_dict(data: Variant) -> GameSession:
	if typeof(data) != TYPE_DICTIONARY:
		return null
	var dict: Dictionary = data
	var id_value: Variant = dict.get("puzzle_id")
	var own: bool = DataCheck.is_custom_id(id_value)
	if not own and not DataCheck.is_puzzle_id(id_value):
		return null
	var level_value: Variant = dict.get("level")
	if not DataCheck.int_in(level_value, 0, Levels.BEYOND if own else Levels.COUNT - 1):
		return null
	var new_board: Board = Board.from_dict(dict.get("board"))
	if new_board == null or new_board.is_solved():
		return null
	# An own puzzle's id is its 81 digits, so they must be the board's givens.
	if own and DataCheck.ints_to_text(new_board.givens) != String(id_value).substr(1):
		return null
	# "strict" and "mistakes" are missing in 1.1 saves: not strict, no mistakes.
	var strict_value: Variant = dict.get("strict", false)
	if typeof(strict_value) != TYPE_BOOL:
		return null
	var mistakes_value: Variant = dict.get("mistakes", 0)
	if not DataCheck.int_in(mistakes_value, 0, MAX_MISTAKES - 1):
		return null
	if int(mistakes_value) > 0 and not strict_value:
		return null
	var new_solution: PackedInt32Array = DataCheck.text_to_ints(dict.get("solution"), Sudoku.CELLS, 9)
	if not _solution_fits(new_solution, new_board.givens):
		return null
	var mode_value: Variant = dict.get("mode")
	var selected_value: Variant = dict.get("selected")
	var auto_value: Variant = dict.get("auto_cross")
	var elapsed_value: Variant = dict.get("elapsed")
	var hints_value: Variant = dict.get("hints_bought")
	if not DataCheck.int_in(mode_value, Mode.PLACE, Mode.CROSS_OUT):
		return null
	if not DataCheck.int_in(selected_value, -1, Sudoku.CELLS - 1):
		return null
	if typeof(auto_value) != TYPE_BOOL:
		return null
	if not DataCheck.number_in(elapsed_value, 0.0, MAX_ELAPSED):
		return null
	if not DataCheck.int_in(hints_value, 0, MAX_OWN_HINTS if own else Scoring.MAX_HINTS):
		return null
	var new_hint: Hint = null
	var hint_value: Variant = dict.get("hint")
	if hint_value != null:
		new_hint = Hint.from_dict(hint_value)
		if new_hint == null:
			return null
	var steps: Variant = _read_undo(dict.get("undo"), new_board)
	if steps == null:
		return null
	# "daily" is missing in older saves; that means an ordinary puzzle.
	var daily_value: Variant = dict.get("daily", "")
	if typeof(daily_value) != TYPE_STRING:
		return null
	if daily_value != "" and not CalDate.is_valid(daily_value):
		return null
	var session: GameSession = GameSession.new()
	session.puzzle_id = id_value
	session.level = int(level_value)
	session.solution = new_solution
	session.board = new_board
	session.mode = int(mode_value)
	session.selected = int(selected_value)
	session.auto_cross = auto_value
	session.elapsed = float(elapsed_value)
	session.hints_bought = int(hints_value)
	session.hint = new_hint
	session._undo = steps
	session.daily_date = daily_value
	session.strict = strict_value
	session.mistakes = int(mistakes_value)
	return session


# Internals --------------------------------------------------------------------

func _can_act_on(cell: int) -> bool:
	return board != null and not _is_locked() and Sudoku.is_cell(cell)


## Records a step that was just applied, decides completion and mistakes, and
## emits. A new step clears the redo list (GDD 24.3).
func _finish_step(step: UndoStep) -> ActionResult:
	var result: ActionResult = ActionResult.new()
	var had_undo: bool = not _undo.is_empty()
	var had_redo: bool = not _redo.is_empty()
	_undo.append(step)
	_redo.clear()
	result.applied = true
	result.cell = step.cell
	var is_digit_step: bool = step.kind == UndoStep.Kind.PLACE or step.kind == UndoStep.Kind.REPLACE or step.kind == UndoStep.Kind.ERASE
	var is_placement: bool = step.kind == UndoStep.Kind.PLACE or step.kind == UndoStep.Kind.REPLACE
	result.click = step.kind != UndoStep.Kind.ERASE
	result.changed_cells = _cells_of(step.cell, step.mark_changes)
	if is_placement:
		result.completed_groups = _groups_completed_by(step)
	if is_digit_step:
		result.hint_closed = _drop_hint()
	if is_placement and level >= 0 and board.is_full():
		if board.conflict_cells().is_empty():
			is_completed = true
			result.completed = true
		else:
			result.full_board_conflict = true
	# A wrong digit in a strict puzzle is a mistake (GDD 25.2). A placement that
	# completes the board is a solution, so it is never one (a puzzle has one
	# solution, so this only matters for a board that has several).
	if strict and is_placement and not result.completed and step.new_digit != solution[step.cell]:
		mistakes += 1
		result.mistake = true
		result.puzzle_over = mistakes >= MAX_MISTAKES
	board_changed.emit(result.changed_cells)
	if result.hint_closed:
		hint_changed.emit(null)
	if result.completed or result.puzzle_over:
		undo_available_changed.emit(false)
	elif not had_undo:
		undo_available_changed.emit(true)
	if had_redo:
		redo_available_changed.emit(false)
	if result.mistake:
		mistakes_changed.emit(mistakes)
	if result.puzzle_over:
		puzzle_over.emit()
	if result.completed:
		completed.emit(elapsed_seconds(), final_score())
	elif result.full_board_conflict:
		full_board_conflict.emit()
	return result


## The groups (box, row, column of the step's cell, ascending) that hold nine
## different digits now and did not before the step. Reads digits only.
func _groups_completed_by(step: UndoStep) -> PackedInt32Array:
	var out: PackedInt32Array = PackedInt32Array()
	var cell: int = step.cell
	var groups: Array[int] = [Sudoku.box(cell), 9 + Sudoku.row(cell), 18 + Sudoku.col(cell)]
	for group: int in groups:
		if not board.is_group_complete(group):
			continue
		board.digits[cell] = step.old_digit
		var was_complete: bool = board.is_group_complete(group)
		board.digits[cell] = step.new_digit
		if not was_complete:
			out.append(group)
	return out


func _drop_hint() -> bool:
	if hint == null:
		return false
	hint = null
	return true


## Applies Auto Cross rules 1 and 2 to every candidate of every non-given
## cell, rings under placed digits included (GDD 5.1). Rule 3: hand marks
## never change. Returns the changes as triples (index, old, new).
func _run_auto_cross() -> PackedInt32Array:
	var changes: PackedInt32Array = PackedInt32Array()
	# How many cells of each row, column and box hold each digit.
	var counts: PackedInt32Array = PackedInt32Array()
	counts.resize(Sudoku.GROUPS * 10)
	counts.fill(0)
	var digits: PackedInt32Array = board.digits
	for cell: int in Sudoku.CELLS:
		var value: int = digits[cell]
		if value != 0:
			counts[Sudoku.box(cell) * 10 + value] += 1
			counts[(9 + Sudoku.row(cell)) * 10 + value] += 1
			counts[(18 + Sudoku.col(cell)) * 10 + value] += 1
	for cell: int in Sudoku.CELLS:
		if board.givens[cell] != 0:
			continue
		var box_base: int = Sudoku.box(cell) * 10
		var row_base: int = (9 + Sudoku.row(cell)) * 10
		var col_base: int = (18 + Sudoku.col(cell)) * 10
		var own: int = digits[cell]
		for d: int in range(1, 10):
			var index: int = cell * 9 + d - 1
			var before: int = board.marks[index]
			if before != Board.Mark.OPEN and before != Board.Mark.CROSSED_AUTO:
				continue
			# The cell's own digit never rules out its own candidate.
			var self_count: int = 1 if own == d else 0
			var ruled_out: bool = counts[box_base + d] > self_count \
				or counts[row_base + d] > self_count or counts[col_base + d] > self_count
			var after: int = Board.Mark.CROSSED_AUTO if ruled_out else Board.Mark.OPEN
			if after != before:
				board.marks[index] = after
				changes.append(index)
				changes.append(before)
				changes.append(after)
	return changes


## The cell (if any) plus every cell named in mark change triples, ascending.
static func _cells_of(cell: int, changes: PackedInt32Array) -> PackedInt32Array:
	var flagged: PackedByteArray = PackedByteArray()
	flagged.resize(Sudoku.CELLS)
	flagged.fill(0)
	if Sudoku.is_cell(cell):
		flagged[cell] = 1
	for i: int in range(0, changes.size(), 3):
		flagged[changes[i] / 9] = 1
	var out: PackedInt32Array = PackedInt32Array()
	for c: int in Sudoku.CELLS:
		if flagged[c] == 1:
			out.append(c)
	return out


static func _solution_fits(grid: PackedInt32Array, givens: PackedInt32Array) -> bool:
	if not Sudoku.is_complete_solution(grid) or not Sudoku.is_grid(givens):
		return false
	for cell: int in Sudoku.CELLS:
		if givens[cell] != 0 and givens[cell] != grid[cell]:
			return false
	return true


## Reads the undo history and checks it against the board: no step touches a
## given, and walking back from the current digits through every step gives
## each step's new digit before it and ends at the givens. Null if invalid.
static func _read_undo(value: Variant, on_board: Board) -> Variant:
	if typeof(value) != TYPE_ARRAY:
		return null
	var items: Array = value
	var steps: Array[UndoStep] = []
	for item: Variant in items:
		var step: UndoStep = UndoStep.from_dict(item)
		if step == null or on_board.givens[step.cell] != 0:
			return null
		for i: int in range(0, step.mark_changes.size(), 3):
			if on_board.givens[step.mark_changes[i] / 9] != 0:
				return null
		steps.append(step)
	var work: PackedInt32Array = on_board.digits.duplicate()
	var k: int = steps.size() - 1
	while k >= 0:
		var step: UndoStep = steps[k]
		if work[step.cell] != step.new_digit:
			return null
		work[step.cell] = step.old_digit
		k -= 1
	if work != on_board.givens:
		return null
	return steps
