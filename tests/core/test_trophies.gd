extends "res://tests/unit_test.gd"
## Trophies and TrophyRules (ARCHITECTURE 17.4).


func _json(value: Variant) -> Variant:
	return JSON.parse_string(JSON.stringify(value))


func _last(level: int, seconds: int, hints: int, final_score: int) -> CompletionResult:
	var last: CompletionResult = CompletionResult.new()
	last.level = level
	last.seconds = seconds
	last.hints_used = hints
	last.final_score = final_score
	return last


func _stats(counts: Array[int]) -> Stats:
	var stats: Stats = Stats.new()
	for level: int in counts.size():
		for i: int in counts[level]:
			stats.record_start(level)
			stats.record_completion(level, 100, 50)
	return stats


func _rules(stats: Stats, daily: DailyLog = null, finished: int = 0, count: int = 5, last: CompletionResult = null) -> Array[StringName]:
	return TrophyRules.earned_now(stats, daily if daily != null else DailyLog.new(), finished, count, last)


func _has(list: Array[StringName], id: StringName) -> bool:
	return list.has(id)


func test_ids_and_texts() -> void:
	assert_eq(Trophies.IDS.size(), 20)
	assert_eq(Trophies.TABLE.size(), 20)
	for i: int in 20:
		var id: StringName = Trophies.IDS[i]
		assert_eq(Trophies.TABLE[i][0], id, "table order matches IDS")
		assert_true(Trophies.title_of(id) != "")
		assert_true(Trophies.description_of(id) != "")
		assert_false("--" in Trophies.description_of(id))
		assert_false("—" in Trophies.description_of(id))
	assert_eq(Trophies.title_of(&"speedy"), "Speedy")
	assert_eq(Trophies.title_of(&"high_score"), "Four digits")
	assert_eq(Trophies.title_of(&"nope"), "")
	assert_eq(Trophies.description_of(&"nope"), "")


func test_award() -> void:
	var t: Trophies = Trophies.new()
	assert_false(t.is_earned(&"first_solve"))
	assert_true(t.award(&"first_solve", "2026-12-02"))
	assert_false(t.award(&"first_solve", "2026-12-03"), "once")
	assert_eq(t.earned_date(&"first_solve"), "2026-12-02", "the first date stays")
	assert_false(t.award(&"unknown", "2026-12-02"))
	assert_true(t.award(&"speedy", ""))
	assert_eq(t.earned_date(&"speedy"), "")
	assert_true(t.is_earned(&"speedy"))
	assert_true(t.award(&"graduate", "garbage"))
	assert_eq(t.earned_date(&"graduate"), "", "an invalid date is stored as none")
	assert_eq(t.earned_count(), 3)
	assert_eq(t.earned_date(&"solved_10"), "")


func test_round_trip() -> void:
	var t: Trophies = Trophies.new()
	t.award(&"solve_hard", "2026-12-02")
	t.award(&"full_month", "")
	var loaded: Trophies = Trophies.from_dict(_json(t.to_dict()))
	assert_eq(loaded.earned_count(), 2)
	assert_eq(loaded.earned_date(&"solve_hard"), "2026-12-02")
	assert_true(loaded.is_earned(&"full_month"))
	assert_eq(loaded.to_dict(), t.to_dict())


func test_from_dict_junk() -> void:
	for junk: Variant in [null, 3, "x", [], {}, {"earned": []}, {"earned": "x"}]:
		var t: Trophies = Trophies.from_dict(junk)
		assert_true(t != null)
		assert_eq(t.earned_count(), 0)
	var t2: Trophies = Trophies.from_dict({"earned": {
		"first_solve": "2026-12-02", "mystery": "2026-12-02", "speedy": "2026-99-99", "solved_10": 5, "solved_50": null,
	}})
	assert_eq(t2.earned_count(), 4, "the unknown id is dropped")
	assert_false(t2.is_earned(&"mystery"))
	assert_eq(t2.earned_date(&"speedy"), "", "the bad date is dropped, the trophy kept")
	assert_eq(t2.earned_date(&"first_solve"), "2026-12-02")


func test_nothing_at_the_start() -> void:
	assert_eq(_rules(Stats.new()).size(), 0)
	assert_eq(TrophyRules.earned_now(null, null, 0, 0, null).size(), 0)


func test_solve_trophies() -> void:
	var r: Array[StringName] = _rules(_stats([0, 1, 0, 0, 0]))
	assert_eq(str(r), str([&"first_solve", &"solve_easy"]))
	for level: int in Levels.COUNT:
		var counts: Array[int] = [0, 0, 0, 0, 0]
		counts[level] = 1
		var got: Array[StringName] = _rules(_stats(counts))
		var id: StringName = [&"solve_beginner", &"solve_easy", &"solve_medium", &"solve_hard", &"solve_expert"][level]
		assert_true(_has(got, id), str(id))
		assert_false(_has(got, &"all_levels"))
	var every: Array[StringName] = _rules(_stats([1, 1, 1, 1, 1]))
	assert_true(_has(every, &"all_levels"))
	assert_false(_has(_rules(_stats([1, 1, 1, 1, 0])), &"all_levels"))


func test_totals() -> void:
	assert_false(_has(_rules(_stats([9, 0, 0, 0, 0])), &"solved_10"))
	assert_true(_has(_rules(_stats([4, 3, 2, 1, 0])), &"solved_10"))
	assert_false(_has(_rules(_stats([49, 0, 0, 0, 0])), &"solved_50"))
	assert_true(_has(_rules(_stats([20, 20, 5, 5, 0])), &"solved_50"))
	assert_false(_has(_rules(_stats([50, 49, 0, 0, 0])), &"solved_100"))
	assert_true(_has(_rules(_stats([50, 50, 0, 0, 0])), &"solved_100"))
	assert_true(_has(_rules(_stats([50, 50, 0, 0, 0])), &"solved_10"))


func test_last_puzzle_trophies() -> void:
	var stats: Stats = _stats([1, 1, 1, 1, 1])
	assert_true(_has(_rules(stats, null, 0, 5, _last(Levels.EASY, 600, 0, 100)), &"no_hints"))
	assert_false(_has(_rules(stats, null, 0, 5, _last(Levels.EASY, 600, 1, 100)), &"no_hints"))
	assert_false(_has(_rules(stats, null, 0, 5, null), &"no_hints"), "needs a puzzle just solved")
	assert_true(_has(_rules(stats, null, 0, 5, _last(Levels.EXPERT, 600, 0, 100)), &"expert_no_hints"))
	assert_false(_has(_rules(stats, null, 0, 5, _last(Levels.EXPERT, 600, 2, 100)), &"expert_no_hints"))
	assert_false(_has(_rules(stats, null, 0, 5, _last(Levels.HARD, 600, 0, 100)), &"expert_no_hints"))
	assert_false(_has(_rules(stats, null, 0, 5, null), &"expert_no_hints"))


func test_speedy_and_high_score() -> void:
	var stats: Stats = _stats([1, 0, 0, 0, 0])
	# Beginner par is 480 seconds: half is 240, inclusive.
	assert_true(_has(_rules(stats, null, 0, 5, _last(Levels.BEGINNER, 240, 0, 100)), &"speedy"))
	assert_true(_has(_rules(stats, null, 0, 5, _last(Levels.BEGINNER, 100, 0, 100)), &"speedy"))
	assert_false(_has(_rules(stats, null, 0, 5, _last(Levels.BEGINNER, 241, 0, 100)), &"speedy"))
	assert_true(_has(_rules(stats, null, 0, 5, _last(Levels.EXPERT, 1350, 0, 100)), &"speedy"), "par 2700")
	assert_false(_has(_rules(stats, null, 0, 5, _last(Levels.EXPERT, 1351, 0, 100)), &"speedy"))
	assert_false(_has(_rules(stats, null, 0, 5, null), &"speedy"))
	assert_true(_has(_rules(stats, null, 0, 5, _last(Levels.EXPERT, 5000, 0, 1000)), &"high_score"))
	assert_true(_has(_rules(stats, null, 0, 5, _last(Levels.EXPERT, 5000, 0, 1500)), &"high_score"))
	assert_false(_has(_rules(stats, null, 0, 5, _last(Levels.EXPERT, 5000, 0, 999)), &"high_score"))
	assert_false(_has(_rules(stats, null, 0, 5, null), &"high_score"))


func test_daily_trophies() -> void:
	var daily: DailyLog = DailyLog.new()
	assert_false(_has(_rules(Stats.new(), daily), &"daily_first"))
	daily.record("2026-12-01", 0, 100, 100, "2026-12-02")
	assert_true(_has(_rules(Stats.new(), daily), &"daily_first"), "a late solve still counts as done")
	assert_false(_has(_rules(Stats.new(), daily), &"streak_3"))
	for day: int in range(1, 31):
		daily.record(CalDate.make(2026, 11, day), 0, 100, 100, CalDate.make(2026, 11, day))
	var got: Array[StringName] = _rules(Stats.new(), daily)
	assert_true(_has(got, &"streak_3"))
	assert_true(_has(got, &"streak_7"))
	assert_true(_has(got, &"streak_30"))
	assert_true(_has(got, &"full_month"))


func test_streak_thresholds() -> void:
	for length: int in [2, 3, 6, 7, 29, 30]:
		var daily: DailyLog = DailyLog.new()
		var date: String = "2026-03-01"
		for i: int in length:
			daily.record(date, 0, 100, 100, date)
			date = CalDate.add_days(date, 1)
		var got: Array[StringName] = _rules(Stats.new(), daily)
		assert_eq(_has(got, &"streak_3"), length >= 3, "3 at %d" % length)
		assert_eq(_has(got, &"streak_7"), length >= 7, "7 at %d" % length)
		assert_eq(_has(got, &"streak_30"), length >= 30, "30 at %d" % length)


func test_full_month_needs_every_day() -> void:
	var daily: DailyLog = DailyLog.new()
	for day: int in range(1, 31):
		daily.record(CalDate.make(2026, 12, day), 0, 100, 100, "2026-12-31")
	assert_false(_has(_rules(Stats.new(), daily), &"full_month"), "30 of 31 days")
	daily.record("2026-12-31", 0, 100, 100, "2026-12-31")
	assert_true(_has(_rules(Stats.new(), daily), &"full_month"))


func test_graduate() -> void:
	assert_false(_has(_rules(Stats.new(), null, 4, 5), &"graduate"))
	assert_true(_has(_rules(Stats.new(), null, 5, 5), &"graduate"))
	assert_true(_has(_rules(Stats.new(), null, 6, 5), &"graduate"))
	assert_false(_has(_rules(Stats.new(), null, 0, 0), &"graduate"), "no lessons loaded is not a graduate")


func test_results_come_in_ids_order() -> void:
	var daily: DailyLog = DailyLog.new()
	for day: int in range(1, 8):
		daily.record(CalDate.make(2026, 12, day), 0, 100, 100, CalDate.make(2026, 12, day))
	var got: Array[StringName] = _rules(_stats([20, 20, 20, 20, 20]), daily, 5, 5, _last(Levels.EXPERT, 100, 0, 1500))
	var last_index: int = -1
	for id: StringName in got:
		var index: int = Trophies.IDS.find(id)
		assert_true(index > last_index)
		last_index = index
	assert_eq(got.size(), 18, "everything but full_month and streak_30")
	assert_false(_has(got, &"streak_30"))
	assert_false(_has(got, &"full_month"))


func test_descriptions_are_short_sentences() -> void:
	for row: Array in Trophies.TABLE:
		var text: String = row[2]
		assert_true(text.length() <= 60, "%s is %d characters" % [row[0], text.length()])
		assert_true(text.ends_with("."), "%s ends with a full stop" % row[0])


func test_graduate_text_and_lessons_one_to_five_only() -> void:
	# GDD 22.1, 32.9, AT-127.
	assert_eq(Trophies.description_of(&"graduate"), "Finish lessons 1 to 5.")
	assert_eq(TrophyRules.GRADUATE_LESSONS, 5)
	var lessons: LessonProgress = LessonProgress.new()
	# Lessons 8, 7 and 6 first give nothing.
	for id: String in ["lesson_08", "lesson_07", "lesson_06"]:
		lessons.mark_finished(id)
	var got: Array[StringName] = TrophyRules.earned_now(Stats.new(), DailyLog.new(), lessons.finished_among(1, 5), TrophyRules.GRADUATE_LESSONS, null)
	assert_false(_has(got, &"graduate"), "6 to 8 alone never give Graduate")
	for id: String in ["lesson_01", "lesson_02", "lesson_03", "lesson_04"]:
		lessons.mark_finished(id)
		got = TrophyRules.earned_now(Stats.new(), DailyLog.new(), lessons.finished_among(1, 5), TrophyRules.GRADUATE_LESSONS, null)
		assert_false(_has(got, &"graduate"), "still locked at %s" % id)
	lessons.mark_finished("lesson_05")
	got = TrophyRules.earned_now(Stats.new(), DailyLog.new(), lessons.finished_among(1, 5), TrophyRules.GRADUATE_LESSONS, null)
	assert_true(_has(got, &"graduate"))


func test_streak_trophies_count_the_saver() -> void:
	# GDD 31.5 and AT-158: 20 to 24 Nov, 25 Nov saved, 26 to 30 Nov: best 10.
	var daily: DailyLog = DailyLog.new()
	for day: int in range(20, 31):
		if day != 25:
			daily.record(CalDate.make(2026, 11, day), Levels.EASY, 300, 150, CalDate.make(2026, 11, day))
	assert_eq(daily.best_streak(), 10)
	var got: Array[StringName] = TrophyRules.earned_now(Stats.new(), daily, 0, TrophyRules.GRADUATE_LESSONS, null)
	assert_true(_has(got, &"streak_3"))
	assert_true(_has(got, &"streak_7"))
	assert_false(_has(got, &"streak_30"))
