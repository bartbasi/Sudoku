extends "res://tests/unit_test.gd"
## DailyPuzzle (ARCHITECTURE 17.3). The literal seeds below are a fixed copy:
## the mapping is forever, so a failure here means a daily puzzle changed.

# date, then seeds for levels 0 to 4 (Beginner to Expert).
const FIXED: Array = [
	["2026-01-01", [2850484823, 2802421183, 121161104, 582461736, 498]],
	["2026-12-02", [3970639861, 3198334735, 2627021251, 546190755, 833]],
	["2027-02-28", [1094910311, 1252282229, 148112726, 2576913527, 921]],
	["2028-02-29", [759204477, 547667590, 1120707167, 1830650903, 287]],
]


func test_fixed_seeds() -> void:
	for entry: Array in FIXED:
		var date: String = entry[0]
		var seeds: Array = entry[1]
		for level: int in 5:
			assert_eq(DailyPuzzle.seed_for(date, level), seeds[level], "%s level %d" % [date, level])


func test_puzzle_ids_match_seeds() -> void:
	for entry: Array in FIXED:
		var date: String = entry[0]
		for level: int in 5:
			assert_eq(DailyPuzzle.puzzle_id_for(date, level), PuzzleId.make(level, DailyPuzzle.seed_for(date, level)))


func test_puzzles_have_level_and_id() -> void:
	for date: String in ["2026-01-01", "2026-12-02"]:
		for level: int in 5:
			var puzzle: Puzzle = PuzzleSource.get_puzzle(level, DailyPuzzle.seed_for(date, level))
			assert_true(puzzle != null, "%s level %d made" % [date, level])
			if puzzle == null:
				continue
			assert_eq(puzzle.level, level)
			assert_eq(puzzle.id, DailyPuzzle.puzzle_id_for(date, level))


func test_levels_differ_on_one_date() -> void:
	for entry: Array in FIXED:
		var seen: Dictionary = {}
		for level: int in 4:
			seen[DailyPuzzle.seed_for(entry[0], level)] = true
		assert_eq(seen.size(), 4, "four unrelated seeds for " + String(entry[0]))


func test_consecutive_dates_differ() -> void:
	var date: String = "2026-12-01"
	for i: int in 40:
		var next: String = CalDate.add_days(date, 1)
		for level: int in 5:
			assert_ne(DailyPuzzle.seed_for(date, level), DailyPuzzle.seed_for(next, level), "%s level %d" % [date, level])
		date = next


func test_expert_seeds_are_bank_seeds() -> void:
	var date: String = DailyPuzzle.FIRST_DATE
	for i: int in 1200:
		var value: int = DailyPuzzle.seed_for(date, 4)
		assert_true(value >= 1 and value <= PuzzleSource.EXPERT_BANK_SIZE, date)
		date = CalDate.add_days(date, 1)


func test_invalid_inputs() -> void:
	assert_eq(DailyPuzzle.seed_for("2026-13-01", 0), -1)
	assert_eq(DailyPuzzle.seed_for("", 0), -1)
	assert_eq(DailyPuzzle.seed_for("2026-02-29", 1), -1)
	assert_eq(DailyPuzzle.seed_for("2026-12-02", -1), -1)
	assert_eq(DailyPuzzle.seed_for("2026-12-02", 5), -1)
	assert_eq(DailyPuzzle.puzzle_id_for("nope", 0), "")
	assert_eq(DailyPuzzle.puzzle_id_for("2026-12-02", 9), "")


func test_is_playable() -> void:
	var today: String = "2026-12-02"
	assert_false(DailyPuzzle.is_playable("2025-12-31", today), "day before first date")
	assert_true(DailyPuzzle.is_playable(DailyPuzzle.FIRST_DATE, today))
	assert_true(DailyPuzzle.is_playable(today, today))
	assert_false(DailyPuzzle.is_playable("2026-12-03", today), "tomorrow")
	assert_false(DailyPuzzle.is_playable("2026-02-30", today))
	assert_false(DailyPuzzle.is_playable("garbage", today))
	assert_false(DailyPuzzle.is_playable("2026-06-01", "garbage"))
	assert_false(DailyPuzzle.is_playable("2026-06-01", ""))
	assert_true(DailyPuzzle.is_playable(DailyPuzzle.FIRST_DATE, DailyPuzzle.FIRST_DATE))
