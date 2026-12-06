extends "res://tests/unit_test.gd"
## Levels.BEYOND and the grade helpers (GDD 27.4; ARCHITECTURE 18.2).


func test_beyond_is_not_a_level() -> void:
	assert_eq(Levels.BEYOND, 5)
	assert_eq(Levels.COUNT, 5)
	assert_false(Levels.is_valid(5))
	assert_eq(Levels.name_of(5), "")
	# The tables indexed by level answer "nothing" for 5.
	assert_eq(Scoring.points(5), 0)
	assert_eq(Scoring.hint_cost(5), 0)
	assert_eq(Scoring.par_seconds(5), 0)
	assert_eq(Scoring.time_bonus(5, 10), 0)
	assert_eq(Scoring.final_score(5, 0, 10), 0)
	assert_eq(Stars.for_result(5, 10, 0), 0)
	assert_eq(Stats.new().completed_count(5), 0)
	var daily: DailyLog = DailyLog.new()
	assert_false(daily.record("2026-12-05", 5, 10, 10, "2026-12-05"))
	var history: SolveHistory = SolveHistory.new()
	history.add(5, 10)
	assert_eq(history.times(5).size(), 0)


func test_is_grade() -> void:
	for grade: int in range(0, 6):
		assert_true(Levels.is_grade(grade), "grade %d" % grade)
	for grade: int in [-1, 6, 9, -100]:
		assert_false(Levels.is_grade(grade), "grade %d" % grade)


func test_grade_name_and_tag() -> void:
	var names: Array[String] = ["Beginner", "Easy", "Medium", "Hard", "Expert"]
	for grade: int in 5:
		assert_eq(Levels.grade_name(grade), names[grade])
		assert_eq(Levels.grade_tag(grade), names[grade])
	assert_eq(Levels.grade_name(5), "Beyond Expert")
	assert_eq(Levels.grade_tag(5), "Beyond")
	for grade: int in [-1, 6, 77]:
		assert_eq(Levels.grade_name(grade), "")
		assert_eq(Levels.grade_tag(grade), "")


func test_custom_id_shape_and_none_technique() -> void:
	var digits: String = "0".repeat(81)
	assert_true(DataCheck_.is_custom_id("c" + digits))
	assert_true(DataCheck_.is_custom_id("c" + "123456789".repeat(9)))
	for bad: Variant in ["", "c", "c" + "0".repeat(80), "c" + "0".repeat(82), "C" + digits, "d" + digits,
			"1" + digits, "c" + "0".repeat(80) + "x", "c" + "0".repeat(80) + ".", "c" + "0".repeat(80) + " ",
			"c" + "0".repeat(40) + "٣" + "0".repeat(40), 5, null, [], &"c", 1.5]:
		assert_false(DataCheck_.is_custom_id(bad), "%s" % str(bad).substr(0, 20))
	# An ordinary id is not a custom id and the reverse.
	assert_false(DataCheck_.is_custom_id("1.0.7"))
	assert_false(DataCheck_.is_puzzle_id("c" + digits))
	# Hint accepts the technique id "none" with no cells.
	assert_true(Hint.TECHNIQUE_IDS.has("none"))
	var hint: Hint = Hint.new()
	hint.technique = &"none"
	hint.text = "There is no simple step here. This puzzle needs a technique beyond Expert."
	var loaded: Hint = Hint.from_dict(JSON.parse_string(JSON.stringify(hint.to_dict())))
	assert_ne(loaded, null)
	assert_eq(loaded.technique, &"none")
	assert_eq(loaded.placement_cell, -1)
	assert_eq(loaded.targets.size(), 0)
	assert_eq(loaded.eliminations.size(), 0)
	var bad_hint: Dictionary = hint.to_dict()
	bad_hint["technique"] = "nope"
	assert_eq(Hint.from_dict(bad_hint), null)


const DataCheck_ := preload("res://src/core/data_check.gd")
