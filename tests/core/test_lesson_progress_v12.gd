extends "res://tests/unit_test.gd"
## LessonProgress.finished_among (GDD 22.1, AT-127 core part).


func _progress(ids: Array[String]) -> LessonProgress:
	var progress: LessonProgress = LessonProgress.new()
	for id: String in ids:
		progress.mark_finished(id)
	return progress


func test_counts_a_range() -> void:
	var progress: LessonProgress = _progress(["lesson_01", "lesson_03", "lesson_05", "lesson_06", "lesson_08"])
	assert_eq(progress.finished_among(1, 5), 3)
	assert_eq(progress.finished_among(6, 8), 2)
	assert_eq(progress.finished_among(1, 8), 5)
	assert_eq(progress.finished_among(1, 1), 1)
	assert_eq(progress.finished_among(2, 2), 0)
	assert_eq(progress.finished_among(5, 6), 2)


func test_empty_and_reversed_ranges() -> void:
	var progress: LessonProgress = _progress(["lesson_01", "lesson_02"])
	assert_eq(LessonProgress.new().finished_among(1, 99), 0)
	assert_eq(progress.finished_among(5, 1), 0, "last before first")
	assert_eq(progress.finished_among(3, 2), 0)


func test_numbers_are_held_to_1_to_99() -> void:
	var progress: LessonProgress = _progress(["lesson_00", "lesson_01", "lesson_99", "lesson_42"])
	assert_eq(progress.finished_among(-5, 200), 3, "lesson_00 is never counted")
	assert_eq(progress.finished_among(0, 0), 0)
	assert_eq(progress.finished_among(-3, 1), 1)
	assert_eq(progress.finished_among(99, 500), 1)
	assert_eq(progress.finished_among(100, 200), 0)
	assert_eq(progress.finished_among(42, 42), 1)


func test_a_file_that_lists_only_6_to_8_gives_no_graduate() -> void:
	var progress: LessonProgress = LessonProgress.from_dict({"finished": ["lesson_06", "lesson_07", "lesson_08"]})
	assert_eq(progress.finished_count(), 3)
	assert_eq(progress.finished_among(1, 5), 0)
	var got: Array[StringName] = TrophyRules.earned_now(Stats.new(), DailyLog.new(), progress.finished_among(1, 5), TrophyRules.GRADUATE_LESSONS, null)
	assert_false(got.has(&"graduate"))


func test_a_1_1_file_with_five_lessons_still_graduates() -> void:
	var progress: LessonProgress = LessonProgress.from_dict({"finished": ["lesson_01", "lesson_02", "lesson_03", "lesson_04", "lesson_05"]})
	assert_eq(progress.finished_among(1, 5), 5)
	var got: Array[StringName] = TrophyRules.earned_now(Stats.new(), DailyLog.new(), progress.finished_among(1, 5), TrophyRules.GRADUATE_LESSONS, null)
	assert_true(got.has(&"graduate"))
	# Lessons 6 to 8 on top of the five change nothing.
	progress.mark_finished("lesson_06")
	assert_eq(progress.finished_among(1, 5), 5)
	assert_eq(progress.finished_count(), 6)
