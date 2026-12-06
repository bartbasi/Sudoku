extends "res://tests/unit_test.gd"
## DailyLog (ARCHITECTURE 17.2, GDD 18): records, streaks, months, size, junk.


func _json(value: Variant) -> Variant:
	return JSON.parse_string(JSON.stringify(value))


## Solves one level of a date on that very date (on time).
func _on_time(daily: DailyLog, date: String, level: int = Levels.EASY) -> bool:
	return daily.record(date, level, 300, 150, date)


func test_record_and_queries() -> void:
	var daily: DailyLog = DailyLog.new()
	assert_false(daily.is_done("2026-12-02"))
	assert_eq(daily.levels_done("2026-12-02"), 0)
	assert_eq(daily.best_score("2026-12-02", 1), -1)
	assert_eq(daily.best_seconds("2026-12-02", 1), -1)
	assert_true(daily.record("2026-12-02", Levels.EASY, 300, 150, "2026-12-02"), "first solve of the date")
	assert_false(daily.record("2026-12-02", Levels.HARD, 900, 400, "2026-12-02"), "not the first")
	assert_true(daily.is_done("2026-12-02"))
	assert_true(daily.is_level_done("2026-12-02", Levels.EASY))
	assert_true(daily.is_level_done("2026-12-02", Levels.HARD))
	assert_false(daily.is_level_done("2026-12-02", Levels.BEGINNER))
	assert_eq(daily.levels_done("2026-12-02"), 2)
	assert_eq(daily.best_score("2026-12-02", Levels.EASY), 150)
	assert_eq(daily.best_seconds("2026-12-02", Levels.EASY), 300)
	assert_eq(daily.days_done(), 1)
	assert_eq(daily.best_score("2026-12-02", 9), -1)


func test_better_result_replaces_worse_only() -> void:
	var daily: DailyLog = DailyLog.new()
	daily.record("2026-12-02", Levels.EASY, 300, 150, "2026-12-02")
	daily.record("2026-12-02", Levels.EASY, 100, 140, "2026-12-02")
	assert_eq(daily.best_score("2026-12-02", Levels.EASY), 150, "a lower score does not replace")
	assert_eq(daily.best_seconds("2026-12-02", Levels.EASY), 300)
	daily.record("2026-12-02", Levels.EASY, 250, 150, "2026-12-02")
	assert_eq(daily.best_seconds("2026-12-02", Levels.EASY), 250, "same score, shorter time wins")
	daily.record("2026-12-02", Levels.EASY, 400, 150, "2026-12-02")
	assert_eq(daily.best_seconds("2026-12-02", Levels.EASY), 250)
	daily.record("2026-12-02", Levels.EASY, 900, 180, "2026-12-02")
	assert_eq(daily.best_score("2026-12-02", Levels.EASY), 180, "higher score wins even when slower")
	assert_eq(daily.best_seconds("2026-12-02", Levels.EASY), 900)


func test_invalid_records_are_ignored() -> void:
	var daily: DailyLog = DailyLog.new()
	assert_false(daily.record("2026-1-5", 1, 10, 10, "2026-12-02"))
	assert_false(daily.record("2026-12-02", 5, 10, 10, "2026-12-02"))
	assert_false(daily.record("2026-12-02", -1, 10, 10, "2026-12-02"))
	assert_eq(daily.days_done(), 0)


func test_on_time_needs_first_solve_today() -> void:
	var daily: DailyLog = DailyLog.new()
	assert_true(daily.record("2026-11-20", Levels.EASY, 300, 150, "2026-12-02"), "played late")
	assert_true(daily.is_done("2026-11-20"))
	assert_false(daily.is_on_time("2026-11-20"))
	# Solving it again on the date itself never makes it on time.
	daily.record("2026-11-20", Levels.HARD, 300, 150, "2026-11-20")
	assert_false(daily.is_on_time("2026-11-20"))
	# An on time date stays on time when more levels come in later.
	_on_time(daily, "2026-12-02")
	daily.record("2026-12-02", Levels.HARD, 300, 150, "2026-12-05")
	assert_true(daily.is_on_time("2026-12-02"))
	assert_false(daily.is_on_time("2026-12-09"))
	# An invalid today never makes a date on time.
	daily.record("2026-12-03", Levels.EASY, 300, 150, "")
	assert_false(daily.is_on_time("2026-12-03"))


func test_streaks() -> void:
	var daily: DailyLog = DailyLog.new()
	assert_eq(daily.current_streak("2026-12-02"), 0)
	assert_eq(daily.best_streak(), 0)
	_on_time(daily, "2026-12-01")
	_on_time(daily, "2026-12-02")
	_on_time(daily, "2026-12-03")
	assert_eq(daily.current_streak("2026-12-03"), 3)
	assert_eq(daily.current_streak("2026-12-04"), 3, "today not done yet: count from yesterday")
	# One missed day is saved (GDD 31): 4 Dec is saved and 5 Dec is still open.
	assert_eq(daily.current_streak("2026-12-05"), 3, "one missed day is saved")
	assert_eq(daily.current_streak("2026-12-06"), 0, "two missed days break it")
	assert_eq(daily.best_streak(), 3)
	assert_eq(daily.current_streak("junk"), 0)
	assert_eq(daily.current_streak(""), 0)


func test_skipped_day_and_best_after_a_break() -> void:
	var daily: DailyLog = DailyLog.new()
	for date: String in ["2026-12-01", "2026-12-02", "2026-12-03", "2026-12-06", "2026-12-07"]:
		_on_time(daily, date)
	assert_eq(daily.best_streak(), 3)
	assert_eq(daily.current_streak("2026-12-07"), 2)
	assert_eq(daily.current_streak("2026-12-08"), 2)
	_on_time(daily, "2026-12-08")
	assert_eq(daily.current_streak("2026-12-08"), 3)
	assert_eq(daily.best_streak(), 3)
	_on_time(daily, "2026-12-09")
	assert_eq(daily.best_streak(), 4)


func test_old_day_played_late_does_not_count() -> void:
	var daily: DailyLog = DailyLog.new()
	_on_time(daily, "2026-12-01")
	_on_time(daily, "2026-12-03")
	daily.record("2026-12-02", Levels.EASY, 300, 150, "2026-12-03")
	assert_true(daily.is_done("2026-12-02"))
	# 2 Dec is not on time, so it is a missed day; the saver covers it (GDD 31.2).
	assert_eq(daily.current_streak("2026-12-03"), 2, "the late day does not join the run; the saver covers it")
	assert_eq(daily.best_streak(), 2)
	assert_eq(daily.days_done(), 3)


func test_streak_across_year_and_leap_day() -> void:
	var daily: DailyLog = DailyLog.new()
	for date: String in ["2023-12-31", "2024-01-01"]:
		_on_time(daily, date)
	assert_eq(daily.current_streak("2024-01-01"), 2)
	var leap: DailyLog = DailyLog.new()
	for date: String in ["2024-02-28", "2024-02-29", "2024-03-01"]:
		_on_time(leap, date)
	assert_eq(leap.best_streak(), 3)
	assert_eq(leap.current_streak("2024-03-01"), 3)


func test_streak_at_start_of_range() -> void:
	var daily: DailyLog = DailyLog.new()
	_on_time(daily, "2000-01-01")
	assert_eq(daily.current_streak("2000-01-01"), 1, "no day before the range, no crash")


func test_month_counts() -> void:
	var daily: DailyLog = DailyLog.new()
	assert_false(daily.has_full_month())
	for day: int in range(1, 31):
		daily.record(CalDate.make(2026, 11, day), Levels.EASY, 100, 100, "2026-12-02")
	assert_eq(daily.days_done_in_month(2026, 11), 30)
	assert_true(daily.is_month_full(2026, 11), "November has 30 days, played late is fine")
	assert_true(daily.has_full_month())
	assert_false(daily.is_month_full(2026, 12))
	assert_eq(daily.days_done_in_month(2026, 12), 0)
	assert_false(daily.is_month_full(2026, 13))
	assert_false(daily.is_month_full(2026, 0))


func test_a_month_one_day_short() -> void:
	var daily: DailyLog = DailyLog.new()
	for day: int in range(1, 31):
		if day != 17:
			_on_time(daily, CalDate.make(2026, 12, day))
	assert_false(daily.has_full_month())
	_on_time(daily, "2026-12-17")
	assert_false(daily.has_full_month(), "December has 31 days")
	_on_time(daily, "2026-12-31")
	assert_true(daily.has_full_month())


func test_leap_february_needs_29() -> void:
	var daily: DailyLog = DailyLog.new()
	for day: int in range(1, 29):
		_on_time(daily, CalDate.make(2024, 2, day))
	assert_false(daily.is_month_full(2024, 2))
	_on_time(daily, "2024-02-29")
	assert_true(daily.is_month_full(2024, 2))
	var plain: DailyLog = DailyLog.new()
	for day: int in range(1, 29):
		_on_time(plain, CalDate.make(2025, 2, day))
	assert_true(plain.has_full_month())


func test_round_trip() -> void:
	var daily: DailyLog = DailyLog.new()
	daily.record("2026-12-01", Levels.BEGINNER, 90, 150, "2026-12-01")
	daily.record("2026-12-01", Levels.EXPERT, 2000, 1500, "2026-12-01")
	daily.record("2026-11-20", Levels.MEDIUM, 700, 380, "2026-12-02")
	daily.record("2026-12-02", Levels.HARD, 0, 0, "2026-12-02")
	var loaded: DailyLog = DailyLog.from_dict(_json(daily.to_dict()))
	assert_eq(loaded.days_done(), 3)
	assert_eq(loaded.best_score("2026-12-01", Levels.EXPERT), 1500)
	assert_eq(loaded.best_seconds("2026-12-01", Levels.EXPERT), 2000)
	assert_eq(loaded.best_score("2026-12-01", Levels.BEGINNER), 150)
	assert_eq(loaded.best_score("2026-12-01", Levels.EASY), -1)
	assert_true(loaded.is_on_time("2026-12-01"))
	assert_false(loaded.is_on_time("2026-11-20"))
	assert_eq(loaded.best_score("2026-11-20", Levels.MEDIUM), 380)
	assert_eq(loaded.best_score("2026-12-02", Levels.HARD), 0, "a zero score is still solved")
	assert_true(loaded.is_level_done("2026-12-02", Levels.HARD))
	assert_eq(loaded.to_dict(), daily.to_dict())


func test_size_limit_and_size() -> void:
	var daily: DailyLog = DailyLog.new()
	var date: String = "2026-01-01"
	for i: int in DailyLog.MAX_DAYS:
		for level: int in Levels.COUNT:
			assert_true(daily.record(date, level, 99999, 2 * Scoring.points(level), date) or level > 0)
		date = CalDate.add_days(date, 1)
	assert_eq(daily.days_done(), DailyLog.MAX_DAYS)
	assert_false(daily.record(date, Levels.EASY, 10, 10, date), "the 4001st date is refused")
	assert_false(daily.is_done(date))
	assert_false(daily.record("2026-01-01", Levels.EASY, 1, 400, date), "not a first solve")
	assert_eq(daily.best_seconds("2026-01-01", Levels.EASY), 1, "an existing date still accepts results")
	var size: int = JSON.stringify(daily.to_dict()).length()
	assert_true(size < 256 * 1024, "worst case is %d bytes" % size)
	var loaded: DailyLog = DailyLog.from_dict(_json(daily.to_dict()))
	assert_eq(loaded.days_done(), DailyLog.MAX_DAYS)
	assert_eq(loaded.best_score("2026-01-01", Levels.EXPERT), 2000)


func test_from_dict_junk() -> void:
	for junk: Variant in [null, 5, "x", [], {}, {"days": "x"}, {"days": {}}, {"days": [1, "a", null, []]}]:
		var daily: DailyLog = DailyLog.from_dict(junk)
		assert_true(daily != null)
		assert_eq(daily.days_done(), 0)


func test_from_dict_drops_bad_days_keeps_good() -> void:
	var good_day: int = CalDate.day_number("2026-12-01")
	var days: Array = [
		[good_day, 1 + (1 << 1), 150 * 100000 + 300],        # fine: level 0, on time (score 150 is above Beginner's 200? no, below)
		[-1, 3, 100],                                          # negative day
		[CalDate.day_number_of_last_day() + 1, 3, 100],        # past the range
		[good_day + 1, 0, 100],                                # no level solved
		[good_day + 2, 3],                                     # missing packed value
		[good_day + 3, 3, 100, 100],                           # extra packed value
		[good_day + 4, 2 + 2, 201 * 100000],                   # score above twice Easy's 400? no: level 1 allows 400
		[good_day + 5, 2, 201 * 100000],                       # level 0, score 201 above 200
		[good_day + 6, 64, 100],                               # level mask beyond five levels
		[good_day + 7, 3.5, 100],                              # fractional flags
		"junk",
		[good_day, 3, 90 * 100000 + 10],                       # repeated date
		[good_day + 8, 3, 1.5],                                # fractional packed
		[good_day + 9, 3, "100"],                              # wrong type
		[good_day + 10, 3, -1],                                # negative packed
	]
	var daily: DailyLog = DailyLog.from_dict({"days": days})
	assert_true(daily.is_on_time("2026-12-01"))
	assert_eq(daily.best_score("2026-12-01", Levels.BEGINNER), 150)
	assert_eq(daily.best_seconds("2026-12-01", Levels.BEGINNER), 300, "the repeat was dropped")
	assert_true(daily.is_done(CalDate.add_days("2026-12-01", 4)), "201 is fine for Easy")
	assert_false(daily.is_done(CalDate.add_days("2026-12-01", 5)))
	assert_eq(daily.days_done(), 2)


func test_load_4000_day_log() -> void:
	var source: DailyLog = DailyLog.new()
	var last: int = 4099
	for i: int in DailyLog.MAX_DAYS:
		var date: String = CalDate.from_day_number(last - i)
		assert_true(source.record(date, i % Levels.COUNT, 100 + i, 50, date))
	var loaded: DailyLog = DailyLog.from_dict(_json(source.to_dict()))
	assert_eq(loaded.days_done(), DailyLog.MAX_DAYS)
	var today: String = CalDate.from_day_number(last)
	assert_eq(loaded.current_streak(today), DailyLog.MAX_DAYS)
	assert_eq(loaded.best_streak(), DailyLog.MAX_DAYS)
	assert_true(loaded.has_full_month())
	assert_eq(loaded.to_dict(), source.to_dict())
	for i: int in [0, 1, 1234, 3999]:
		var date: String = CalDate.from_day_number(last - i)
		assert_true(loaded.is_on_time(date))
		assert_true(loaded.is_level_done(date, i % Levels.COUNT))
		assert_eq(loaded.best_seconds(date, i % Levels.COUNT), 100 + i)
	assert_false(loaded.is_done(CalDate.from_day_number(last + 1)))
