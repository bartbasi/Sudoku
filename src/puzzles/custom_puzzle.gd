class_name CustomPuzzle
extends RefCounted
## A puzzle the player typed in from a newspaper or a book (docs/ARCHITECTURE.md
## section 18). check() proves it has exactly one solution and grades it with
## the technique solver. Only static functions, safe on a worker thread.
##
## The ID of a custom puzzle is "c" followed by its 81 givens as digits, so a
## save needs nothing else. PuzzleId.parse() does not accept it.
##
## check() always ends: the uniqueness search stops after MAX_NODES nodes and
## answers TOO_LONG. Measured worst case: docs/GENERATION_TIMING.md.

const Tables := preload("res://src/puzzles/grid_tables.gd")

const OK: int = 0
const BAD_INPUT: int = 1
const TOO_FEW: int = 2
const CONFLICT: int = 3
const NO_SOLUTION: int = 4
const MANY_SOLUTIONS: int = 5
const TOO_LONG: int = 6

## The level of a puzzle the technique solver cannot finish. Levels 0 to 4 are
## the ordinary ones.
const BEYOND: int = 5
const MIN_GIVENS: int = 17
## The search work cap, in nodes of Solver.
const MAX_NODES: int = 200000
const ID_PREFIX: String = "c"
const ID_LENGTH: int = 82


## Checks 81 typed in givens (0 for an empty cell). The order of the checks:
## BAD_INPUT, CONFLICT, TOO_FEW, then the search.
static func check(givens: PackedInt32Array) -> CustomCheck:
	var out: CustomCheck = CustomCheck.new()
	if givens.size() != Tables.CELL_COUNT:
		return out
	var count: int = 0
	for value: int in givens:
		if value < 0 or value > 9:
			return out
		if value != 0:
			count += 1
	out.conflict_cells = _conflict_cells(givens)
	if not out.conflict_cells.is_empty():
		out.status = CONFLICT
		return out
	if count < MIN_GIVENS:
		out.status = TOO_FEW
		return out
	var solutions: int = Solver.count_solutions_capped(givens, 2, MAX_NODES)
	if solutions < 0:
		out.status = TOO_LONG
		return out
	if solutions == 0:
		out.status = NO_SOLUTION
		return out
	if solutions > 1:
		out.status = MANY_SOLUTIONS
		return out
	var solution: PackedInt32Array = Solver.solve(givens)
	if solution.size() != Tables.CELL_COUNT:
		out.status = NO_SOLUTION
		return out
	var grade: GradeResult = TechniqueSolver.grade(givens)
	var puzzle: Puzzle = Puzzle.new()
	puzzle.id = id_for(givens)
	puzzle.level = grade.level if grade.solved else BEYOND
	puzzle.seed = 0
	puzzle.givens = givens.duplicate()
	puzzle.solution = solution
	puzzle.hardest = grade.hardest
	out.puzzle = puzzle
	out.status = OK
	return out


## "c" and the 81 digits in reading order. Only for 81 values of 0 to 9;
## anything else gives "".
static func id_for(givens: PackedInt32Array) -> String:
	if givens.size() != Tables.CELL_COUNT:
		return ""
	var text: String = ID_PREFIX
	for value: int in givens:
		if value < 0 or value > 9:
			return ""
		text += char(48 + value)
	return text


## Cheap test: the right length and first character. Says nothing about the
## digits or whether the puzzle is valid.
static func is_custom_id(id: String) -> bool:
	return id.length() == ID_LENGTH and id.unicode_at(0) == 99


## The puzzle for a custom ID, or null unless the ID is exactly "c" and 81
## ASCII digits and check() says OK. Safe on untrusted text.
static func from_id(id: String) -> Puzzle:
	if not is_custom_id(id):
		return null
	var givens: PackedInt32Array = PackedInt32Array()
	givens.resize(Tables.CELL_COUNT)
	for i: int in Tables.CELL_COUNT:
		var code: int = id.unicode_at(i + 1)
		if code < 48 or code > 57:
			return null
		givens[i] = code - 48
	var result: CustomCheck = check(givens)
	if result.status != OK:
		return null
	return result.puzzle


## Every cell that has an equal digit in its row, column or box, ascending.
static func _conflict_cells(givens: PackedInt32Array) -> PackedInt32Array:
	var out: PackedInt32Array = PackedInt32Array()
	for i: int in Tables.CELL_COUNT:
		var digit: int = givens[i]
		if digit == 0:
			continue
		for p: int in 20:
			var peer: int = Tables.PEERS[i * 20 + p]
			if givens[peer] == digit:
				out.append(i)
				break
	return out
