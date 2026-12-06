extends "res://tests/unit_test.gd"
## PracticePuzzle: every seed in the tables is a Medium puzzle that really
## uses its technique.

const TECHNIQUES: Array[StringName] = [&"pointing", &"claiming", &"naked_pair"]


func test_tables_have_enough_seeds_without_repeats() -> void:
	for technique: StringName in TECHNIQUES:
		var table: PackedInt64Array = PracticePuzzle.seeds_for(technique)
		assert_true(table.size() >= 300, "%s has %d seeds" % [technique, table.size()])
		var seen: Dictionary = {}
		for seed_value: int in table:
			assert_true(seed_value >= 0 and seed_value <= PuzzleId.MAX_SEED, str(seed_value))
			assert_false(seen.has(seed_value), "%s repeats %d" % [technique, seed_value])
			seen[seed_value] = true


func test_every_seed_uses_its_technique_at_medium() -> void:
	for technique: StringName in TECHNIQUES:
		for seed_value: int in PracticePuzzle.seeds_for(technique):
			var puzzle: Puzzle = PuzzleSource.get_puzzle(2, seed_value)
			assert_eq(puzzle.level, 2)
			assert_eq(puzzle.id, PuzzleId.make(2, seed_value))
			var grade: GradeResult = TechniqueSolver.grade(puzzle.givens)
			assert_true(grade.solved, "%s seed %d" % [technique, seed_value])
			assert_eq(grade.level, 2, "%s seed %d" % [technique, seed_value])
			assert_true(int(grade.technique_counts.get(technique, 0)) >= 1, "%s seed %d" % [technique, seed_value])


func test_seed_for_is_deterministic_and_comes_from_the_table() -> void:
	for technique: StringName in TECHNIQUES:
		var table: PackedInt64Array = PracticePuzzle.seeds_for(technique)
		for start: int in [0, 1, 2, 319, 320, 123456789, PuzzleId.MAX_SEED, -1, -987654321]:
			var a: int = PracticePuzzle.seed_for(technique, start)
			assert_eq(a, PracticePuzzle.seed_for(technique, start))
			assert_true(table.has(a), "%s start %d" % [technique, start])
		assert_eq(PracticePuzzle.seed_for(technique, 0), table[0])
		assert_eq(PracticePuzzle.seed_for(technique, 1), table[1])


func test_different_starts_give_different_seeds() -> void:
	var seen: Dictionary = {}
	for start: int in 50:
		seen[PracticePuzzle.seed_for(&"pointing", start)] = true
	assert_eq(seen.size(), 50)


func test_unknown_technique_gives_minus_one() -> void:
	for technique: StringName in [&"", &"hidden_single", &"naked_single", &"x_wing", &"Pointing", &"nope"]:
		assert_eq(PracticePuzzle.seed_for(technique, 5), -1, str(technique))
		assert_true(PracticePuzzle.seeds_for(technique).is_empty())
