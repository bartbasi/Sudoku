extends "res://tests/unit_test.gd"
## Stars (GDD 29.1, AT-150).

## level, seconds, hints, final score, stars: every row of the GDD 29.1 table.
const TABLE: Array = [
	[0, 210, 0, 156, 3],
	[0, 360, 0, 125, 3],
	[0, 361, 0, 124, 2],
	[1, 540, 1, 210, 2],
	[2, 900, 0, 500, 3],
	[2, 901, 0, 499, 2],
	[2, 1500, 0, 400, 2],
	[3, 1350, 2, 595, 2],
	[3, 1350, 0, 875, 3],
	[0, 420, 5, 12, 1],
	[4, 2400, 0, 1111, 2],
	[4, 2025, 0, 1250, 3],
	[2, 900, 3, 260, 1],
]


func test_limits() -> void:
	var limits: Array[int] = [360, 540, 900, 1350, 2025]
	for level: int in Levels.COUNT:
		assert_eq(Stars.limit_seconds(level), limits[level])
	assert_eq(Stars.limit_seconds(-1), 0)
	assert_eq(Stars.limit_seconds(5), 0)
	assert_eq(Stars.limit_seconds(99), 0)


func test_every_row_of_the_table() -> void:
	for row: Array in TABLE:
		var level: int = row[0]
		var seconds: int = row[1]
		var hints: int = row[2]
		assert_eq(Scoring.final_score(level, hints, seconds), row[3], "score of %s" % str(row))
		assert_eq(Stars.for_result(level, seconds, hints), row[4], "stars of %s" % str(row))


func test_every_row_again_from_the_score_alone() -> void:
	# A daily result stores only the score and the time (GDD 29.1).
	for row: Array in TABLE:
		var level: int = row[0]
		assert_eq(Stars.hints_from_score(level, row[1], row[3]), row[2], "hints of %s" % str(row))
		assert_eq(Stars.for_daily(level, row[1], row[3]), row[4], "daily stars of %s" % str(row))


func test_the_two_daily_examples() -> void:
	assert_eq(Stars.hints_from_score(Levels.HARD, 1350, 595), 2)
	assert_eq(Stars.for_daily(Levels.HARD, 1350, 595), 2)
	assert_eq(Scoring.time_bonus(Levels.HARD, 1200), 233)
	assert_eq(Stars.hints_from_score(Levels.HARD, 1200, 933), 0)
	assert_eq(Stars.for_daily(Levels.HARD, 1200, 933), 3)


func test_an_unrecoverable_score_is_one_star() -> void:
	# Not a whole number of hints.
	assert_eq(Stars.hints_from_score(Levels.MEDIUM, 900, 123), -1)
	assert_eq(Stars.for_daily(Levels.MEDIUM, 900, 123), 1)
	# A score above what the level and time allow (negative hints).
	assert_eq(Stars.hints_from_score(Levels.MEDIUM, 900, 501), -1)
	assert_eq(Stars.for_daily(Levels.MEDIUM, 900, 501), 1)
	# More than five hints.
	assert_eq(Stars.hints_from_score(Levels.MEDIUM, 2000, -80), -1)
	assert_eq(Stars.hints_from_score(Levels.BEGINNER, 4000, 0), 5, "five hints use all the points")
	assert_eq(Stars.hints_from_score(Levels.BEGINNER, 4000, -20), -1, "six hints")
	assert_eq(Stars.for_daily(Levels.BEGINNER, 4000, -20), 1)
	# An invalid level has no hint cost and no stars.
	assert_eq(Stars.hints_from_score(5, 100, 100), -1)
	assert_eq(Stars.hints_from_score(-1, 100, 100), -1)
	assert_eq(Stars.for_daily(5, 100, 100), 0)


func test_over_par_has_no_time_bonus() -> void:
	for level: int in Levels.COUNT:
		var seconds: int = Scoring.par_seconds(level) + 500
		var score: int = Scoring.points(level)
		assert_eq(Stars.hints_from_score(level, seconds, score), 0)
		assert_eq(Stars.for_daily(level, seconds, score), 2, "slow and clean is 2 stars")
		var after_two: int = score - 2 * Scoring.hint_cost(level)
		assert_eq(Stars.hints_from_score(level, seconds, after_two), 2)
		assert_eq(Stars.for_daily(level, seconds, after_two), 2)


func test_the_second_either_side_of_each_limit() -> void:
	for level: int in Levels.COUNT:
		var limit: int = Stars.limit_seconds(level)
		assert_eq(Stars.for_result(level, limit - 1, 0), 3)
		assert_eq(Stars.for_result(level, limit, 0), 3, "exactly the limit counts")
		assert_eq(Stars.for_result(level, limit + 1, 0), 2, "one second more does not")
		assert_eq(Stars.for_result(level, 0, 0), 3)
		# Hints: time matters only for the third star.
		assert_eq(Stars.for_result(level, limit, 1), 2)
		assert_eq(Stars.for_result(level, limit, 2), 2)
		assert_eq(Stars.for_result(level, limit, 3), 1)
		assert_eq(Stars.for_result(level, limit + 1000, 3), 1)
		assert_eq(Stars.for_result(level, limit + 1000, 2), 2)


func test_clamps_and_invalid_levels() -> void:
	assert_eq(Stars.for_result(Levels.EASY, -50, 0), 3, "a negative time counts as 0")
	assert_eq(Stars.for_result(Levels.EASY, 100, -4), 3, "negative hints count as 0")
	assert_eq(Stars.for_result(Levels.EASY, 100, 99), 1, "hints are held to 5")
	for level: int in [-1, 5, 6, 100]:
		assert_eq(Stars.for_result(level, 10, 0), 0)
		assert_eq(Stars.for_daily(level, 10, 100), 0)


func test_a_result_is_always_one_to_three_stars() -> void:
	for level: int in Levels.COUNT:
		for seconds: int in [0, 1, 400, 1000, 5000, 99999]:
			for hints: int in 6:
				var stars: int = Stars.for_result(level, seconds, hints)
				assert_true(stars >= 1 and stars <= 3)
				var score: int = Scoring.final_score(level, hints, seconds)
				assert_eq(Stars.for_daily(level, seconds, score), stars, "level %d t %d n %d" % [level, seconds, hints])
