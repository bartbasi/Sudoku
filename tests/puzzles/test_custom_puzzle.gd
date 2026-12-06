extends "res://tests/unit_test.gd"
## CustomPuzzle.check(), ids, and hints on a custom puzzle.


func _count(g: PackedInt32Array) -> int:
	var n: int = 0
	for v: int in g:
		if v != 0:
			n += 1
	return n


## An Expert puzzle with givens taken away, in a seeded random order, while it
## keeps exactly one solution, until the technique solver can no longer finish.
func _beyond_givens() -> PackedInt32Array:
	var puzzle: Puzzle = PuzzleSource.get_puzzle(4, 3)
	var g: PackedInt32Array = puzzle.givens.duplicate()
	var order: Array[int] = []
	for i: int in 81:
		if g[i] != 0:
			order.append(i)
	var rng: SeededRng = SeededRng.new(11)
	for i: int in range(order.size() - 1, 0, -1):
		var j: int = rng.next_int(i + 1)
		var tmp: int = order[i]
		order[i] = order[j]
		order[j] = tmp
	for cell: int in order:
		if _count(g) <= CustomPuzzle.MIN_GIVENS:
			break
		var saved: int = g[cell]
		g[cell] = 0
		if Solver.count_solutions(g, 2) != 1:
			g[cell] = saved
			continue
		if not TechniqueSolver.grade(g).solved:
			return g
	return PackedInt32Array()


func test_bad_input() -> void:
	var short: PackedInt32Array = PackedInt32Array()
	short.resize(80)
	assert_eq(CustomPuzzle.check(short).status, CustomPuzzle.BAD_INPUT)
	assert_eq(CustomPuzzle.check(PackedInt32Array()).status, CustomPuzzle.BAD_INPUT)
	var long: PackedInt32Array = PackedInt32Array()
	long.resize(82)
	assert_eq(CustomPuzzle.check(long).status, CustomPuzzle.BAD_INPUT)
	var good: PackedInt32Array = PuzzleSource.get_puzzle(1, 5).givens.duplicate()
	var negative: PackedInt32Array = good.duplicate()
	negative[0] = -1
	assert_eq(CustomPuzzle.check(negative).status, CustomPuzzle.BAD_INPUT)
	var ten: PackedInt32Array = good.duplicate()
	ten[40] = 10
	assert_eq(CustomPuzzle.check(ten).status, CustomPuzzle.BAD_INPUT)
	assert_true(CustomPuzzle.check(ten).puzzle == null)


func test_too_few() -> void:
	var g: PackedInt32Array = PuzzleSource.get_puzzle(0, 5).givens.duplicate()
	var kept: int = 0
	for i: int in 81:
		if g[i] != 0:
			kept += 1
			if kept > CustomPuzzle.MIN_GIVENS - 1:
				g[i] = 0
	assert_eq(_count(g), CustomPuzzle.MIN_GIVENS - 1)
	var result: CustomCheck = CustomPuzzle.check(g)
	assert_eq(result.status, CustomPuzzle.TOO_FEW)
	assert_true(result.puzzle == null)
	assert_eq(CustomPuzzle.check(PackedInt32Array([0] as Array[int])).status, CustomPuzzle.BAD_INPUT)
	var empty: PackedInt32Array = PackedInt32Array()
	empty.resize(81)
	assert_eq(CustomPuzzle.check(empty).status, CustomPuzzle.TOO_FEW)


func test_conflict_cells_are_exact() -> void:
	var g: PackedInt32Array = PuzzleSource.get_puzzle(1, 5).givens.duplicate()
	# Two equal digits in one row, in cells with no other conflict.
	var row_cells: Array[int] = []
	for c: int in 9:
		if g[c] == 0:
			row_cells.append(c)
	assert_true(row_cells.size() >= 2)
	# Pick a digit that is nowhere in the grid's row 0, column of either cell or their boxes.
	var found: bool = false
	for d: int in range(1, 10):
		var h: PackedInt32Array = g.duplicate()
		h[row_cells[0]] = d
		h[row_cells[1]] = d
		var bad: PackedInt32Array = CustomPuzzle._conflict_cells(h)
		var others: PackedInt32Array = PackedInt32Array()
		for i: int in 81:
			if h[i] == d:
				others.append(i)
		# Expected by brute force: every cell with an equal digit in its row, column or box.
		var expected: PackedInt32Array = PackedInt32Array()
		for i: int in 81:
			if h[i] == 0:
				continue
			for j: int in 81:
				if i != j and h[i] == h[j] and (i / 9 == j / 9 or i % 9 == j % 9 or (i / 27 == j / 27 and (i % 9) / 3 == (j % 9) / 3)):
					expected.append(i)
					break
		assert_eq(bad, expected)
		var result: CustomCheck = CustomPuzzle.check(h)
		if h != g and not expected.is_empty():
			assert_eq(result.status, CustomPuzzle.CONFLICT)
			assert_eq(result.conflict_cells, expected)
			assert_true(result.puzzle == null)
			found = true
	assert_true(found)
	# The plain case: two 5s in row 0.
	var simple: PackedInt32Array = PackedInt32Array()
	simple.resize(81)
	simple[0] = 5
	simple[8] = 5
	for i: int in 17:
		simple[40 + i] = 0
	var res: CustomCheck = CustomPuzzle.check(simple)
	assert_eq(res.status, CustomPuzzle.CONFLICT)
	assert_eq(res.conflict_cells, PackedInt32Array([0, 8]))
	# Conflicts are reported before the count of givens.
	simple[40] = 5
	simple[41] = 5
	assert_eq(CustomPuzzle.check(simple).conflict_cells, PackedInt32Array([0, 8, 40, 41]))


func test_no_solution() -> void:
	var puzzle: Puzzle = PuzzleSource.get_puzzle(1, 5)
	var done: bool = false
	for cell: int in 81:
		if puzzle.givens[cell] != 0:
			continue
		for d: int in range(1, 10):
			if d == puzzle.solution[cell]:
				continue
			var g: PackedInt32Array = puzzle.givens.duplicate()
			g[cell] = d
			if CustomPuzzle._conflict_cells(g).is_empty():
				var result: CustomCheck = CustomPuzzle.check(g)
				assert_eq(result.status, CustomPuzzle.NO_SOLUTION)
				assert_true(result.puzzle == null)
				done = true
				break
		if done:
			break
	assert_true(done)


func test_many_solutions() -> void:
	var puzzle: Puzzle = PuzzleSource.get_puzzle(2, 7)
	var g: PackedInt32Array = puzzle.givens.duplicate()
	var removed: int = 0
	for i: int in 81:
		if g[i] != 0 and _count(g) > CustomPuzzle.MIN_GIVENS:
			g[i] = 0
			removed += 1
			if Solver.count_solutions(g, 2) == 2:
				break
	assert_eq(Solver.count_solutions(g, 2), 2)
	assert_true(_count(g) >= CustomPuzzle.MIN_GIVENS)
	assert_eq(CustomPuzzle.check(g).status, CustomPuzzle.MANY_SOLUTIONS)


func test_generated_puzzles_check_ok_with_same_level() -> void:
	for level: int in 5:
		var seed_value: int = 4 if level == 4 else 100 + level
		var puzzle: Puzzle = PuzzleSource.get_puzzle(level, seed_value)
		var result: CustomCheck = CustomPuzzle.check(puzzle.givens)
		assert_eq(result.status, CustomPuzzle.OK, "level %d" % level)
		var got: Puzzle = result.puzzle
		assert_true(got != null)
		assert_eq(got.solution, puzzle.solution)
		assert_eq(got.givens, puzzle.givens)
		assert_eq(got.level, puzzle.level)
		assert_eq(got.hardest, puzzle.hardest)
		assert_eq(got.seed, 0)
		assert_eq(got.id, CustomPuzzle.id_for(puzzle.givens))


func test_check_does_not_change_its_input() -> void:
	var puzzle: Puzzle = PuzzleSource.get_puzzle(1, 9)
	var g: PackedInt32Array = puzzle.givens.duplicate()
	var result: CustomCheck = CustomPuzzle.check(g)
	result.puzzle.givens[0] = 9
	assert_eq(g, puzzle.givens)


func test_beyond() -> void:
	var g: PackedInt32Array = _beyond_givens()
	assert_false(g.is_empty())
	assert_eq(Solver.count_solutions(g, 2), 1)
	var result: CustomCheck = CustomPuzzle.check(g)
	assert_eq(result.status, CustomPuzzle.OK)
	assert_eq(result.puzzle.level, CustomPuzzle.BEYOND)
	assert_eq(result.puzzle.solution, Solver.solve(g))
	assert_ne(result.puzzle.hardest, &"")
	# Hints still work: a step or the fallback, never null, never a crash.
	var board: Board = Board.create(g)
	var hint: Hint = NextStep.find(result.puzzle.solution, board)
	assert_true(hint != null)
	assert_false(hint.targets.is_empty())


func test_beyond_hint_falls_back_to_the_first_empty_cell() -> void:
	var g: PackedInt32Array = _beyond_givens()
	var result: CustomCheck = CustomPuzzle.check(g)
	var hint: Hint = NextStep.find(result.puzzle.solution, Board.create(g))
	var first_empty: int = 0
	while g[first_empty] != 0:
		first_empty += 1
	# The solver gets stuck at once only if it has no step at all. If it has
	# one, the hint names a technique; otherwise it is the fallback.
	if hint.technique == &"fallback":
		assert_eq(hint.targets, PackedInt32Array([first_empty]))
		assert_eq(hint.text, "This cell is %d." % result.puzzle.solution[first_empty])


func test_id_round_trip() -> void:
	for level: int in 5:
		var puzzle: Puzzle = PuzzleSource.get_puzzle(level, 4 if level == 4 else 31 + level)
		var id: String = CustomPuzzle.id_for(puzzle.givens)
		assert_eq(id.length(), 82)
		assert_eq(id[0], "c")
		assert_true(CustomPuzzle.is_custom_id(id))
		assert_true(PuzzleId.parse(id).is_empty())
		var back: Puzzle = CustomPuzzle.from_id(id)
		assert_true(back != null)
		assert_eq(back.id, id)
		assert_eq(back.givens, puzzle.givens)
		assert_eq(back.solution, puzzle.solution)
		assert_eq(back.level, puzzle.level)


func test_id_for_rejects_bad_input() -> void:
	assert_eq(CustomPuzzle.id_for(PackedInt32Array()), "")
	var g: PackedInt32Array = PackedInt32Array()
	g.resize(81)
	g[3] = 10
	assert_eq(CustomPuzzle.id_for(g), "")


func test_is_custom_id() -> void:
	assert_false(CustomPuzzle.is_custom_id(""))
	assert_false(CustomPuzzle.is_custom_id("1.2.3"))
	assert_false(CustomPuzzle.is_custom_id("c"))
	assert_false(CustomPuzzle.is_custom_id("c" + "0".repeat(80)))
	assert_false(CustomPuzzle.is_custom_id("c" + "0".repeat(82)))
	assert_false(CustomPuzzle.is_custom_id("d" + "0".repeat(81)))
	assert_true(CustomPuzzle.is_custom_id("c" + "0".repeat(81)))


func test_from_id_rejects_bad_ids() -> void:
	var puzzle: Puzzle = PuzzleSource.get_puzzle(1, 9)
	var id: String = CustomPuzzle.id_for(puzzle.givens)
	assert_true(CustomPuzzle.from_id(id) != null)
	var bad: Array[String] = [
		"", "c", "1.2.3", "d" + id.substr(1), id.substr(0, 81), id + "0",
		"C" + id.substr(1),
		id.substr(0, 10) + "x" + id.substr(11),
		id.substr(0, 10) + "-" + id.substr(11),
		id.substr(0, 10) + " " + id.substr(11),
		id.substr(0, 10) + "é" + id.substr(11),
		id.substr(0, 10) + "٤" + id.substr(11),
		"c" + "0".repeat(81),
		"c" + "5".repeat(81),
	]
	for text: String in bad:
		assert_true(CustomPuzzle.from_id(text) == null, text)
	# One digit changed to make a row conflict.
	var conflict: String = id
	for i: int in 81:
		if puzzle.givens[i] == 0 and i % 9 != 0:
			var digit: int = puzzle.givens[0]
			if digit != 0:
				conflict = id.substr(0, i + 1) + str(digit) + id.substr(i + 2)
				break
	assert_ne(conflict, id)
	assert_true(CustomPuzzle.from_id(conflict) == null)
	# Many solutions: remove a given that makes the puzzle ambiguous.
	var g: PackedInt32Array = puzzle.givens.duplicate()
	for i: int in 81:
		if g[i] != 0 and _count(g) > CustomPuzzle.MIN_GIVENS:
			g[i] = 0
			if Solver.count_solutions(g, 2) == 2:
				break
	assert_true(CustomPuzzle.from_id(CustomPuzzle.id_for(g)) == null)
	# No solution: too few givens too.
	assert_true(CustomPuzzle.from_id("c" + "0".repeat(81)) == null)


func test_work_cap_is_respected() -> void:
	# Solver level: a tiny cap on a real puzzle gives -1, a roomy one the count.
	var puzzle: Puzzle = PuzzleSource.get_puzzle(3, 12)
	assert_eq(Solver.count_solutions_capped(puzzle.givens, 2, 3), -1)
	assert_eq(Solver.count_solutions_capped(puzzle.givens, 2, 0), 1)
	assert_eq(Solver.count_solutions_capped(puzzle.givens, 2, 100000), 1)
	# Reaching the limit wins over the cap: a sparse grid has many solutions.
	var sparse: PackedInt32Array = PackedInt32Array()
	sparse.resize(81)
	for i: int in 9:
		sparse[i] = i + 1
	assert_eq(Solver.count_solutions_capped(sparse, 2, 1000), 2)
	# The uncapped entry points are unchanged.
	assert_eq(Solver.count_solutions(puzzle.givens, 2), 1)


## Three 17 given grids found by our own search with no direct conflict, on
## which the capped search gives up (see docs/GENERATION_TIMING.md).
const SLOW_GRIDS: Array[String] = [
	"010800000000000963000050007090400500600900000000000020008060000000000049000000000",
	"008095000000080000001300000800009000003000002009000010030400000006000009700000000",
	"000003000000480000093000050000705008000030000000008000000070000000040290070000004",
]


func test_too_long_on_a_grid_that_defeats_the_search() -> void:
	for text: String in SLOW_GRIDS:
		var g: PackedInt32Array = PackedInt32Array()
		for i: int in 81:
			g.append(text.unicode_at(i) - 48)
		assert_true(_count(g) >= CustomPuzzle.MIN_GIVENS)
		var result: CustomCheck = CustomPuzzle.check(g)
		assert_eq(result.status, CustomPuzzle.TOO_LONG, text)
		assert_true(result.puzzle == null)
		assert_true(CustomPuzzle.from_id("c" + text) == null)
