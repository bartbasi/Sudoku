extends RefCounted
## Machine proofs for lessons 6 to 8 (pointing, claiming, naked pair), shared
## by the lesson data tests. Not a test file (no test_ prefix).
##
## The ring a screen shows is the digits its peers allow, minus the crosses the
## screen presets. TechniqueSolver.load_state builds exactly that. TechniqueSolver
## cannot be asked for one named technique at one place (find_step always tries
## the easier techniques first and returns the first step it meets), so the
## three patterns are written here straight from GDD 11.3 and read over the
## solver's candidate masks.

## The technique each lesson teaches, by lesson number. Lessons 1 to 5 have
## none: their crosses are always ruled out by a digit in a peer.
const TECHNIQUE_OF: Dictionary[int, StringName] = {
	6: &"pointing",
	7: &"claiming",
	8: &"naked_pair",
}


## One occurrence of a pattern: the cells that make it, its digits as a mask
## (bit d - 1), and the eliminations it gives as Vector2i(cell, digit).
class Pattern extends RefCounted:
	var cells: PackedInt32Array = PackedInt32Array()
	var digits: int = 0
	var eliminations: Array[Vector2i] = []

	func gives(cell: int, digit: int) -> bool:
		return eliminations.has(Vector2i(cell, digit))


## Candidate masks (81 values, 0 for a filled cell) of a board as it is now:
## every digit no peer holds, minus every digit crossed by hand. Empty array
## if the board is not a valid position.
static func ring(board: Board) -> PackedInt32Array:
	var masks: PackedInt32Array = PackedInt32Array()
	masks.resize(Sudoku.CELLS)
	for cell: int in Sudoku.CELLS:
		var mask: int = 511
		for d: int in range(1, 10):
			if board.is_crossed(cell, d):
				mask &= ~(1 << (d - 1))
		masks[cell] = mask
	var solver: TechniqueSolver = TechniqueSolver.new()
	if not solver.load_state(board.digits.duplicate(), masks):
		return PackedInt32Array()
	return solver.get_candidates()


## The ring a screen starts with.
static func ring_of(screen: LessonScreen) -> PackedInt32Array:
	return ring(screen.build_board())


static func group_cells(group: int) -> PackedInt32Array:
	var out: PackedInt32Array = PackedInt32Array()
	for cell: int in Sudoku.CELLS:
		var in_group: bool = false
		if group < 9:
			in_group = Sudoku.row(cell) == group
		elif group < 18:
			in_group = Sudoku.col(cell) == group - 9
		else:
			in_group = Sudoku.box(cell) == group - 18
		if in_group:
			out.append(cell)
	return out


static func popcount(mask: int) -> int:
	var count: int = 0
	while mask != 0:
		count += mask & 1
		mask >>= 1
	return count


## Every occurrence of the technique on this ring.
static func patterns(technique: StringName, cand: PackedInt32Array) -> Array[Pattern]:
	match technique:
		&"pointing":
			return _pointing(cand)
		&"claiming":
			return _claiming(cand)
		&"naked_pair":
			return _naked_pairs(cand)
	return []


## GDD 11.3, pointing: in a box every cell with candidate d lies in one row
## (or column), and d is still a candidate in that line outside the box.
static func _pointing(cand: PackedInt32Array) -> Array[Pattern]:
	var out: Array[Pattern] = []
	for box: int in 9:
		var cells: PackedInt32Array = group_cells(18 + box)
		for d: int in range(1, 10):
			var where: PackedInt32Array = _with_digit(cells, cand, d)
			if where.is_empty():
				continue
			for line_group: int in [where_row_group(where), where_col_group(where)]:
				if line_group < 0:
					continue
				var pattern: Pattern = Pattern.new()
				pattern.cells = where
				pattern.digits = 1 << (d - 1)
				for cell: int in group_cells(line_group):
					if Sudoku.box(cell) != box and cand[cell] & pattern.digits != 0:
						pattern.eliminations.append(Vector2i(cell, d))
				if not pattern.eliminations.is_empty():
					out.append(pattern)
	return out


## GDD 11.3, claiming: in a row (or column) every cell with candidate d lies in
## one box, and d is still a candidate in that box outside the line.
static func _claiming(cand: PackedInt32Array) -> Array[Pattern]:
	var out: Array[Pattern] = []
	for line_group: int in range(0, 18):
		var cells: PackedInt32Array = group_cells(line_group)
		for d: int in range(1, 10):
			var where: PackedInt32Array = _with_digit(cells, cand, d)
			if where.is_empty():
				continue
			var box: int = Sudoku.box(where[0])
			var same_box: bool = true
			for cell: int in where:
				same_box = same_box and Sudoku.box(cell) == box
			if not same_box:
				continue
			var pattern: Pattern = Pattern.new()
			pattern.cells = where
			pattern.digits = 1 << (d - 1)
			for cell: int in group_cells(18 + box):
				if not cells.has(cell) and cand[cell] & pattern.digits != 0:
					pattern.eliminations.append(Vector2i(cell, d))
			if not pattern.eliminations.is_empty():
				out.append(pattern)
	return out


## GDD 11.3, naked pair: two empty cells in one group whose candidates are
## exactly the same two digits; both digits go from every other cell of every
## group the two cells share.
static func _naked_pairs(cand: PackedInt32Array) -> Array[Pattern]:
	var out: Array[Pattern] = []
	for a: int in Sudoku.CELLS:
		if popcount(cand[a]) != 2:
			continue
		for b: int in range(a + 1, Sudoku.CELLS):
			if cand[b] != cand[a]:
				continue
			var pattern: Pattern = Pattern.new()
			pattern.cells = PackedInt32Array([a, b])
			pattern.digits = cand[a]
			var shared: Array[int] = []
			if Sudoku.row(a) == Sudoku.row(b):
				shared.append(Sudoku.row(a))
			if Sudoku.col(a) == Sudoku.col(b):
				shared.append(9 + Sudoku.col(a))
			if Sudoku.box(a) == Sudoku.box(b):
				shared.append(18 + Sudoku.box(a))
			for group: int in shared:
				for cell: int in group_cells(group):
					if cell == a or cell == b:
						continue
					for d: int in range(1, 10):
						var found: Vector2i = Vector2i(cell, d)
						if pattern.digits & (1 << (d - 1)) != 0 and cand[cell] & (1 << (d - 1)) != 0 \
								and not pattern.eliminations.has(found):
							pattern.eliminations.append(found)
			if not pattern.eliminations.is_empty():
				out.append(pattern)
	return out


static func _with_digit(cells: PackedInt32Array, cand: PackedInt32Array, d: int) -> PackedInt32Array:
	var out: PackedInt32Array = PackedInt32Array()
	for cell: int in cells:
		if cand[cell] & (1 << (d - 1)) != 0:
			out.append(cell)
	return out


## The row group (0 to 8) all of these cells lie in, or -1.
static func where_row_group(cells: PackedInt32Array) -> int:
	for cell: int in cells:
		if Sudoku.row(cell) != Sudoku.row(cells[0]):
			return -1
	return Sudoku.row(cells[0])


## The column group (9 to 17) all of these cells lie in, or -1.
static func where_col_group(cells: PackedInt32Array) -> int:
	for cell: int in cells:
		if Sudoku.col(cell) != Sudoku.col(cells[0]):
			return -1
	return 9 + Sudoku.col(cells[0])


## The crosses a screen's answer makes, in order, as Vector2i(cell, digit):
## each pad tap made in Cross Out mode on a digit that is open when it is made.
static func crosses_of(screen: LessonScreen) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var board: Board = screen.build_board()
	var mode: int = screen.mode
	var selected: int = screen.selected
	for step: BoardAction in screen.steps:
		match step.kind:
			BoardAction.Kind.MODE:
				mode = GameSession.Mode.CROSS_OUT if mode == GameSession.Mode.PLACE else GameSession.Mode.PLACE
			BoardAction.Kind.CELL:
				selected = step.cell
			BoardAction.Kind.PAD:
				if mode == GameSession.Mode.CROSS_OUT and Sudoku.is_cell(selected) and board.digit(selected) == 0:
					if not board.is_crossed(selected, step.digit):
						out.append(Vector2i(selected, step.digit))
					board.marks[selected * 9 + step.digit - 1] = Board.Mark.CROSSED_HAND
	return out


## The placement a screen's answer makes (x = cell, y = digit), or (-1, 0).
static func placement_of(screen: LessonScreen) -> Vector2i:
	var mode: int = screen.mode
	var selected: int = screen.selected
	for step: BoardAction in screen.steps:
		match step.kind:
			BoardAction.Kind.MODE:
				mode = GameSession.Mode.CROSS_OUT if mode == GameSession.Mode.PLACE else GameSession.Mode.PLACE
			BoardAction.Kind.CELL:
				selected = step.cell
			BoardAction.Kind.PAD:
				if mode == GameSession.Mode.PLACE:
					return Vector2i(selected, step.digit)
	return Vector2i(-1, 0)
