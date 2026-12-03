class_name DailyPuzzle
extends RefCounted
## The daily puzzle picker (ARCHITECTURE 17.3).
##
## THE MAPPING IS FOREVER. The same date and level must give the same puzzle
## on every device and in every later version, because a daily date is
## compared and remembered by its puzzle. Never change the rule below. A fixed
## copy of some seeds in tests/puzzles/test_daily_puzzle.gd catches any change.
##
## Rule, Beginner to Hard (levels 0 to 3):
##   SeededRng.new(CalDate.day_number(date) * 8 + level).next_u32()
## The RNG scrambles its seed, so the 4 levels of one date and the same level
## on neighboring dates get unrelated seeds.
## Rule, Expert (level 4):
##   1 + (CalDate.day_number(date) % PuzzleSource.EXPERT_BANK_SIZE)
## which is always a bank seed.
##
## No Nodes, no files, no singletons, no clock. Safe on a worker thread.

const FIRST_DATE := "2026-01-01"
const LEVEL_COUNT: int = 5
const EXPERT: int = 4


## The puzzle seed for a date and level, or -1 for an invalid date or level.
static func seed_for(date: String, level: int) -> int:
	var number: int = CalDate.day_number(date)
	if number < 0 or level < 0 or level >= LEVEL_COUNT:
		return -1
	if level == EXPERT:
		return 1 + (number % PuzzleSource.EXPERT_BANK_SIZE)
	var rng: SeededRng = SeededRng.new(number * 8 + level)
	return rng.next_u32()


## The ordinary puzzle id for the day's puzzle, or "" when invalid.
static func puzzle_id_for(date: String, level: int) -> String:
	var seed_value: int = seed_for(date, level)
	if seed_value < 0:
		return ""
	return PuzzleId.make(level, seed_value)


## True when both dates are valid and FIRST_DATE <= date <= today.
static func is_playable(date: String, today: String) -> bool:
	if not CalDate.is_valid(date) or not CalDate.is_valid(today):
		return false
	return date >= FIRST_DATE and date <= today
