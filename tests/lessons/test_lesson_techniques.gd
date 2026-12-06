extends "res://tests/unit_test.gd"
## Proofs for lessons 6 to 8 (docs/LESSONS.md section 9). For every screen:
## the board is legal and is a piece of the lesson's solution; no preset cross
## removes a solution digit and every preset on a crossing screen is ruled out
## by the board; on a crossing screen the lesson's technique is really there on
## the ring as shown, and the crosses the player makes are exactly what it
## removes; on the final screen the cell is not a single before the crosses
## and is a naked single after them.

const Lx := preload("res://tests/lessons/lesson_fixtures.gd")
const Proof := preload("res://tests/lessons/lesson_proof.gd")

const NUMBERS: Array[int] = [6, 7, 8]
## The rule: no lesson's final cell may be reachable by plain singles
## elsewhere on the board before the technique is used, or the lesson would not
## need its technique. This list holds the lesson numbers allowed to break the
## rule, and it stays empty. A lesson that breaks it fails this test.
const REACHED_BY_SINGLES: Array[int] = []


func test_boards_are_legal_and_agree_with_the_solution() -> void:
	for number: int in NUMBERS:
		var lesson: Lesson = Lx.lesson(number)
		assert_ne(lesson, null)
		assert_true(Sudoku.is_complete_solution(lesson.solution), "%s solution" % lesson.id)
		for i: int in lesson.screens.size():
			var where: String = "%s screen %d" % [lesson.id, i + 1]
			var screen: LessonScreen = lesson.screens[i]
			var grid: PackedInt32Array = screen.position()
			assert_eq(screen.build_board().conflict_cells().size(), 0, where + ": no repeated digit")
			assert_true(Solver.count_solutions(grid, 1) >= 1, where + ": can be completed")
			for cell: int in Sudoku.CELLS:
				if grid[cell] != 0 and grid[cell] != lesson.solution[cell]:
					fail("%s: %s is not the solution's digit" % [where, LessonLibrary.cell_name(cell)])
			var ring: PackedInt32Array = Proof.ring_of(screen)
			assert_eq(ring.size(), Sudoku.CELLS, where + ": the ring loads in the solver")


func test_boards_are_not_puzzles_and_need_not_be_unique() -> void:
	# LESSONS.md section 8, item 8: at least one solution is the rule, and the
	# lesson's grid is one of them. These boards have many (found by the solver
	# when the test was written), so the single below follows from the ring,
	# not from the board having one answer.
	for number: int in NUMBERS:
		var lesson: Lesson = Lx.lesson(number)
		for screen: LessonScreen in lesson.screens:
			var grid: PackedInt32Array = lesson.solution.duplicate()
			var agrees: bool = true
			for cell: int in Sudoku.CELLS:
				agrees = agrees and (screen.position()[cell] == 0 or screen.position()[cell] == grid[cell])
			assert_true(agrees, "%s: the lesson's grid completes every screen's board" % lesson.id)


func test_presets_never_remove_the_solution_digit() -> void:
	for number: int in NUMBERS:
		var lesson: Lesson = Lx.lesson(number)
		for i: int in lesson.screens.size():
			var screen: LessonScreen = lesson.screens[i]
			for index: int in screen.crossed:
				var cell: int = index / 9
				var d: int = index % 9 + 1
				assert_ne(d, lesson.solution[cell], "%s screen %d: %s has its own digit %d crossed" % [lesson.id, i + 1, LessonLibrary.cell_name(cell), d])


func test_crossing_screens_have_their_technique_and_the_crosses_follow_from_it() -> void:
	for number: int in NUMBERS:
		var lesson: Lesson = Lx.lesson(number)
		var technique: StringName = Proof.TECHNIQUE_OF[number]
		var crossing: int = 0
		for i: int in lesson.screens.size():
			var screen: LessonScreen = lesson.screens[i]
			var crosses: Array[Vector2i] = Proof.crosses_of(screen)
			if crosses.is_empty():
				continue
			crossing += 1
			var where: String = "%s screen %d (%s)" % [lesson.id, i + 1, technique]
			var board: Board = screen.build_board()
			for index: int in screen.crossed:
				assert_true(board.is_ruled_out(index / 9, index % 9 + 1), where + ": the preset cross of %d in %s is ruled out by the board" % [index % 9 + 1, LessonLibrary.cell_name(index / 9)])
			var ring: PackedInt32Array = Proof.ring(board)
			var found: Proof.Pattern = null
			for pattern: Proof.Pattern in Proof.patterns(technique, ring):
				var all: bool = true
				for cross: Vector2i in crosses:
					all = all and pattern.gives(cross.x, cross.y)
				if all:
					found = pattern
					break
			assert_ne(found, null, where + ": one occurrence of the technique removes every cross the player makes")
			if found == null:
				continue
			# The screen asks for every elimination of that occurrence, no fewer and no more.
			assert_eq(found.eliminations.size(), crosses.size(), where + ": the occurrence removes exactly the crosses asked for")
			# The marked cells of the first screen on this board are the pattern's cells.
			var first: LessonScreen = _first_on_board(lesson, i)
			var marked: PackedInt32Array = first.marked_cells.duplicate()
			var cells: PackedInt32Array = found.cells.duplicate()
			marked.sort()
			cells.sort()
			assert_eq(cells, marked, where + ": the cells the lesson marks first are the pattern's cells")
			for cross: Vector2i in crosses:
				assert_ne(cross.y, lesson.solution[cross.x], where + ": no cross removes the solution digit")
				assert_true(ring[cross.x] & (1 << (cross.y - 1)) != 0, where + ": the digit is open in the ring before the cross")
		assert_eq(crossing, 2 if number < 8 else 1, "lesson %d has its crossing screens" % number)


func test_the_final_cell_is_a_single_only_after_the_crosses() -> void:
	for number: int in NUMBERS:
		var lesson: Lesson = Lx.lesson(number)
		var finals: int = 0
		for i: int in lesson.screens.size():
			var screen: LessonScreen = lesson.screens[i]
			if screen.technique == &"":
				continue
			finals += 1
			var where: String = "%s screen %d" % [lesson.id, i + 1]
			var place: Vector2i = Proof.placement_of(screen)
			var cell: int = place.x
			var d: int = place.y
			var bit: int = 1 << (d - 1)
			assert_eq(d, lesson.solution[cell], where + ": the solution's digit")
			assert_eq(screen.technique, &"naked_single", where + ": names naked_single")
			# After: the ring the screen starts with leaves one candidate.
			var after: PackedInt32Array = Proof.ring_of(screen)
			assert_eq(after[cell], bit, where + ": a naked single in the ring as shown")
			# Before: the previous screen's ring, same board, before the crosses.
			assert_true(i > 0, where + ": a crossing screen comes first")
			var previous: LessonScreen = lesson.screens[i - 1]
			assert_eq(previous.givens, screen.givens, where + ": the same board as the screen before")
			var crosses: Array[Vector2i] = Proof.crosses_of(previous)
			assert_false(crosses.is_empty(), where + ": the screen before makes the crosses")
			var before: PackedInt32Array = Proof.ring_of(previous)
			assert_true(Proof.popcount(before[cell]) > 1, where + ": not a naked single before the crosses")
			assert_true(before[cell] & bit != 0)
			for group: int in [Sudoku.row(cell), 9 + Sudoku.col(cell), 18 + Sudoku.box(cell)]:
				var count: int = 0
				for member: int in Proof.group_cells(group):
					if before[member] & bit != 0:
						count += 1
				assert_true(count > 1, "%s: %d is not a hidden single in group %d before the crosses" % [where, d, group])
			# The crosses are what turn the ring into the final one, nothing else.
			var applied: PackedInt32Array = before.duplicate()
			for cross: Vector2i in crosses:
				applied[cross.x] &= ~(1 << (cross.y - 1))
			assert_eq(applied, after, where + ": the previous ring plus the crosses is this screen's ring")
			# The engine agrees, from the digits alone, that nothing places it yet.
			for technique: StringName in [&"last_empty_cell", &"hidden_single", &"naked_single"]:
				assert_false(NextStep.placements_by(screen.position(), technique).has(place), "%s: %s does not find it on the digits alone" % [where, technique])
		assert_eq(finals, 2 if number < 8 else 1, "lesson %d has its final placements" % number)


func test_the_solver_places_the_target_by_singles_alone_only_where_known() -> void:
	# The same fact through TechniqueSolver itself: load the ring before the
	# crosses and apply every single it finds. The target cell is not a single
	# on the screen (tested above); this asks whether other singles lead to it.
	for number: int in NUMBERS:
		var lesson: Lesson = Lx.lesson(number)
		for i: int in lesson.screens.size():
			var screen: LessonScreen = lesson.screens[i]
			if screen.technique == &"":
				continue
			var place: Vector2i = Proof.placement_of(screen)
			var board: Board = lesson.screens[i - 1].build_board()
			var solver: TechniqueSolver = TechniqueSolver.new()
			assert_true(solver.load_state(board.digits.duplicate(), Proof.ring(board)))
			var reached: bool = false
			var step: int = solver.find_step(1)
			while step != TechniqueSolver.NO_STEP:
				reached = reached or solver.step_cell() == place.x
				solver.apply_step()
				step = solver.find_step(1)
			assert_eq(reached, REACHED_BY_SINGLES.has(number), "%s screen %d: placed by singles alone" % [lesson.id, i + 1])


func _first_on_board(lesson: Lesson, index: int) -> LessonScreen:
	var board: PackedInt32Array = lesson.screens[index].givens
	for screen: LessonScreen in lesson.screens:
		if screen.givens == board:
			return screen
	return lesson.screens[index]
