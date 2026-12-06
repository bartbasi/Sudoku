extends "res://tests/unit_test.gd"
## The streak saver (GDD 31, AT-156 and AT-158 core part, ARCHITECTURE 18.2).
##
## The fast walk in DailyLog never steps through calendar days. This file holds
## the literal day by day walk of GDD 31.2 as a reference and compares the two
## on SV-1 to SV-7 and on many random logs.


# The reference: GDD 31.2, one calendar day at a time ----------------------------

class Reference extends RefCounted:
	var streak: int = 0
	var best: int = 0
	var ready: bool = true
	var since: int = 0
	var waiting: bool = false
	var saved: Dictionary = {}


## on_time: the day numbers of the on time dates. Dates after today are ignored.
static func reference_walk(on_time: Array[int], today: int) -> Reference:
	var walk: Reference = Reference.new()
	var lookup: Dictionary = {}
	var first: int = 1 << 40
	for number: int in on_time:
		if number <= today:
			lookup[number] = true
			first = mini(first, number)
	if lookup.is_empty():
		return walk
	var pending: int = -1
	for d: int in range(first, today + 1):
		if lookup.has(d):
			walk.streak += 1
			walk.best = maxi(walk.best, walk.streak)
			if not walk.ready:
				walk.since += 1
				if walk.since >= 6:
					walk.ready = true
					walk.since = 0
			if walk.waiting:
				walk.saved[pending] = true
			walk.waiting = false
		elif d == today:
			# Today, not yet solved: the day is still open. A saved day before it
			# is confirmed because the next date is today.
			if walk.waiting:
				walk.saved[pending] = true
		else:
			if walk.streak == 0:
				pass
			elif walk.waiting:
				walk.streak = 0
				walk.ready = true
				walk.since = 0
				walk.waiting = false
			elif walk.ready:
				walk.ready = false
				walk.since = 0
				walk.waiting = true
				pending = d
			else:
				walk.streak = 0
				walk.ready = true
				walk.since = 0
	return walk


static func reference_state(walk: Reference) -> int:
	if walk.waiting:
		return DailyLog.SAVER_WAITING
	if walk.ready:
		return DailyLog.SAVER_READY
	return DailyLog.SAVER_RECHARGING


static func reference_left(walk: Reference) -> int:
	return DailyLog.SAVER_RECHARGE_DAYS - walk.since if reference_state(walk) == DailyLog.SAVER_RECHARGING else 0


# Helpers -------------------------------------------------------------------------

## A log with these dates solved on the very date (on time) and these solved
## late (done, but not on time).
func _log(on_time: Array, late: Array = []) -> DailyLog:
	var daily: DailyLog = DailyLog.new()
	for date: String in on_time:
		daily.record(date, Levels.EASY, 300, 150, date)
	for date: String in late:
		# "today" is another day, so the first solve is not on time.
		daily.record(date, Levels.EASY, 300, 150, CalDate.add_days(date, 1))
	return daily


func _dates(first: String, count: int) -> Array[String]:
	var out: Array[String] = []
	for i: int in count:
		out.append(CalDate.add_days(first, i))
	return out


func _numbers(dates: Array) -> Array[int]:
	var out: Array[int] = []
	for date: String in dates:
		out.append(CalDate.day_number(date))
	return out


## The fast walk and the reference agree on everything for this log and today.
func _compare(daily: DailyLog, on_time: Array[int], today_number: int, label: String) -> void:
	var today: String = CalDate.from_day_number(today_number)
	var walk: Reference = reference_walk(on_time, today_number)
	assert_eq(daily.current_streak(today), walk.streak, "%s streak on %s" % [label, today])
	assert_eq(daily.saver_state(today), reference_state(walk), "%s state on %s" % [label, today])
	assert_eq(daily.saver_days_left(today), reference_left(walk), "%s days left on %s" % [label, today])
	var lowest: int = today_number
	for number: int in on_time:
		lowest = mini(lowest, number)
	for d: int in range(lowest - 1, today_number + 3):
		assert_eq(daily.is_saved_day(CalDate.from_day_number(d), today), walk.saved.has(d), "%s saved %d on %s" % [label, d, today])


# SV-1 to SV-7 (GDD 31.3, AT-156) ----------------------------------------------------

func test_sv1_one_missed_day_is_saved() -> void:
	var on_time: Array = ["2026-11-28", "2026-11-29", "2026-11-30", "2026-12-01"]
	var daily: DailyLog = _log(on_time)
	# 2 Dec, before playing.
	assert_eq(daily.current_streak("2026-12-02"), 4)
	assert_eq(daily.best_streak(), 4)
	assert_eq(daily.saver_state("2026-12-02"), DailyLog.SAVER_READY)
	assert_false(daily.is_saved_day("2026-12-02", "2026-12-02"))
	# 3 Dec, before playing: 2 Dec is saved and today is open.
	assert_eq(daily.current_streak("2026-12-03"), 4)
	assert_eq(daily.best_streak(), 4)
	assert_eq(daily.saver_state("2026-12-03"), DailyLog.SAVER_WAITING)
	assert_eq(daily.saver_days_left("2026-12-03"), 0)
	assert_true(daily.is_saved_day("2026-12-02", "2026-12-03"))
	# After solving 3 Dec.
	daily.record("2026-12-03", Levels.EASY, 300, 150, "2026-12-03")
	assert_eq(daily.current_streak("2026-12-03"), 5)
	assert_eq(daily.best_streak(), 5)
	assert_true(daily.is_saved_day("2026-12-02", "2026-12-03"))
	assert_eq(daily.saver_state("2026-12-03"), DailyLog.SAVER_RECHARGING)
	assert_eq(daily.saver_days_left("2026-12-03"), 5, "back after 5 more days")
	# The day after, solved: 2 of 6.
	daily.record("2026-12-04", Levels.EASY, 300, 150, "2026-12-04")
	assert_eq(daily.saver_days_left("2026-12-04"), 4)
	assert_eq(daily.current_streak("2026-12-04"), 6)
	# Days that were not saved.
	assert_false(daily.is_saved_day("2026-12-01", "2026-12-04"))
	assert_false(daily.is_saved_day("2026-12-03", "2026-12-04"))


func test_sv2_year_end() -> void:
	var daily: DailyLog = _log(["2026-12-29", "2026-12-30", "2026-12-31", "2027-01-02"])
	assert_eq(daily.current_streak("2027-01-02"), 4)
	assert_eq(daily.best_streak(), 4)
	assert_true(daily.is_saved_day("2027-01-01", "2027-01-02"))
	assert_false(daily.is_saved_day("2026-12-31", "2027-01-02"))


func test_sv3_month_end_and_leap_day() -> void:
	var feb: DailyLog = _log(["2027-02-26", "2027-02-27", "2027-03-01"])
	assert_eq(feb.current_streak("2027-03-01"), 3)
	assert_true(feb.is_saved_day("2027-02-28", "2027-03-01"), "February 2027 has 28 days")
	var leap: DailyLog = _log(["2028-02-27", "2028-02-28", "2028-03-01"])
	assert_eq(leap.current_streak("2028-03-01"), 3)
	assert_true(leap.is_saved_day("2028-02-29", "2028-03-01"), "2028 is a leap year")
	assert_false(leap.is_saved_day("2028-02-28", "2028-03-01"))


func test_sv4_two_missed_days() -> void:
	var daily: DailyLog = _log(["2026-12-10", "2026-12-11"])
	# 13 Dec, before playing: 12 Dec is saved, waiting.
	assert_eq(daily.current_streak("2026-12-13"), 2)
	assert_eq(daily.best_streak(), 2)
	assert_eq(daily.saver_state("2026-12-13"), DailyLog.SAVER_WAITING)
	assert_true(daily.is_saved_day("2026-12-12", "2026-12-13"))
	# 14 Dec: 13 Dec was the second missed day. The streak ended.
	assert_eq(daily.current_streak("2026-12-14"), 0)
	assert_eq(daily.best_streak(), 2)
	assert_false(daily.is_saved_day("2026-12-12", "2026-12-14"), "not confirmed")
	assert_false(daily.is_saved_day("2026-12-13", "2026-12-14"))
	assert_eq(daily.saver_state("2026-12-14"), DailyLog.SAVER_READY, "ready for the next streak")
	assert_eq(daily.saver_days_left("2026-12-14"), 0)


func test_sv5_a_second_miss_too_soon() -> void:
	var on_time: Array = ["2026-12-01", "2026-12-02", "2026-12-03", "2026-12-04", "2026-12-05", "2026-12-07", "2026-12-08"]
	var daily: DailyLog = _log(on_time)
	assert_eq(daily.current_streak("2026-12-10"), 0)
	assert_eq(daily.best_streak(), 7)
	assert_true(daily.is_saved_day("2026-12-06", "2026-12-10"), "7 Dec confirmed it")
	assert_false(daily.is_saved_day("2026-12-09", "2026-12-10"))
	assert_eq(daily.saver_state("2026-12-10"), DailyLog.SAVER_READY)
	# On 9 Dec itself the streak was still alive and today was open.
	assert_eq(daily.current_streak("2026-12-09"), 7, "alive on 9 Dec, which is still open")
	assert_eq(daily.saver_state("2026-12-09"), DailyLog.SAVER_RECHARGING)
	assert_eq(daily.saver_days_left("2026-12-09"), 4, "2 of 6 solved since the save")


func test_sv6_the_saver_comes_back() -> void:
	var on_time: Array = _dates("2026-12-01", 5) + _dates("2026-12-07", 6) + ["2026-12-14"]
	var daily: DailyLog = _log(on_time)
	assert_eq(daily.current_streak("2026-12-14"), 12)
	assert_eq(daily.best_streak(), 12)
	assert_true(daily.is_saved_day("2026-12-06", "2026-12-14"))
	assert_true(daily.is_saved_day("2026-12-13", "2026-12-14"))
	for date: String in _dates("2026-12-01", 14):
		if date != "2026-12-06" and date != "2026-12-13":
			assert_false(daily.is_saved_day(date, "2026-12-14"), date)
	assert_eq(daily.saver_state("2026-12-14"), DailyLog.SAVER_RECHARGING)
	assert_eq(daily.saver_days_left("2026-12-14"), 5)
	# 13 Dec is today and open, and 12 Dec was solved: nothing is waiting.
	assert_eq(daily.saver_state("2026-12-13"), DailyLog.SAVER_READY)
	assert_eq(daily.current_streak("2026-12-13"), 11)


func test_sv7_a_late_solve_changes_nothing() -> void:
	var daily: DailyLog = _log(["2026-11-28", "2026-11-29", "2026-11-30", "2026-12-01", "2026-12-03"])
	# The player solves the daily of 2 Dec late, on 3 Dec.
	daily.record("2026-12-02", Levels.EASY, 300, 150, "2026-12-03")
	assert_true(daily.is_done("2026-12-02"))
	assert_false(daily.is_on_time("2026-12-02"))
	assert_eq(daily.current_streak("2026-12-03"), 5)
	assert_eq(daily.best_streak(), 5)
	assert_true(daily.is_saved_day("2026-12-02", "2026-12-03"), "done and saved")
	assert_eq(daily.saver_days_left("2026-12-03"), 5)
	# Solving it late the day before it was saved (still open) changes nothing either.
	var before: DailyLog = _log(["2026-11-28", "2026-11-29", "2026-11-30", "2026-12-01"])
	before.record("2026-12-02", Levels.HARD, 300, 150, "2026-12-03")
	assert_eq(before.current_streak("2026-12-03"), 4)
	assert_eq(before.saver_state("2026-12-03"), DailyLog.SAVER_WAITING)


# More rules from AT-156 ----------------------------------------------------------------

func test_a_missed_day_with_no_streak_is_not_saved() -> void:
	var empty: DailyLog = DailyLog.new()
	assert_eq(empty.current_streak("2026-12-05"), 0)
	assert_eq(empty.best_streak(), 0)
	assert_eq(empty.saver_state("2026-12-05"), DailyLog.SAVER_READY)
	assert_eq(empty.saver_days_left("2026-12-05"), 0)
	assert_false(empty.is_saved_day("2026-12-04", "2026-12-05"))
	# A streak that ended, then days with nothing: still ready, nothing saved.
	var ended: DailyLog = _log(["2026-12-01"])
	assert_eq(ended.current_streak("2026-12-08"), 0)
	assert_eq(ended.saver_state("2026-12-08"), DailyLog.SAVER_READY)
	for date: String in _dates("2026-12-01", 9):
		assert_false(ended.is_saved_day(date, "2026-12-08"), date)
	# Only late solves: no streak at all, nothing saved.
	var late: DailyLog = _log([], ["2026-12-01", "2026-12-03"])
	assert_eq(late.current_streak("2026-12-04"), 0)
	assert_eq(late.best_streak(), 0)
	assert_eq(late.saver_state("2026-12-04"), DailyLog.SAVER_READY)
	assert_false(late.is_saved_day("2026-12-02", "2026-12-04"))


func test_a_date_after_today_is_ignored() -> void:
	var daily: DailyLog = _log(["2026-12-01", "2026-12-02", "2026-12-04"])
	assert_eq(daily.current_streak("2026-12-02"), 2, "4 Dec has not happened")
	assert_false(daily.is_saved_day("2026-12-03", "2026-12-02"))
	assert_eq(daily.current_streak("2026-12-03"), 2)
	assert_eq(daily.saver_state("2026-12-03"), DailyLog.SAVER_READY)
	assert_eq(daily.current_streak("2026-12-04"), 3)
	assert_true(daily.is_saved_day("2026-12-03", "2026-12-04"))
	assert_false(daily.is_saved_day("2026-12-04", "2026-12-03"), "a date after today is never saved")
	# A today before every on time date.
	assert_eq(daily.current_streak("2026-11-20"), 0)
	assert_eq(daily.saver_state("2026-11-20"), DailyLog.SAVER_READY)
	# The best streak looks at every on time date, whatever today is.
	assert_eq(daily.best_streak(), 3)


func test_invalid_dates() -> void:
	var daily: DailyLog = _log(["2026-12-01", "2026-12-02"])
	assert_eq(daily.current_streak("junk"), 0)
	assert_eq(daily.current_streak(""), 0)
	assert_eq(daily.saver_state(""), DailyLog.SAVER_READY)
	assert_eq(daily.saver_days_left("junk"), 0)
	assert_false(daily.is_saved_day("junk", "2026-12-04"))
	assert_false(daily.is_saved_day("2026-12-03", "junk"))
	assert_false(daily.is_saved_day("", ""))
	assert_eq(daily.best_streak(), 2)


func test_recharge_takes_exactly_six_days() -> void:
	# 1 Dec solved, 2 Dec saved, then 3 Dec on: 1 of 6 ... 6 of 6.
	var dates: Array = ["2026-12-01", "2026-12-03", "2026-12-04", "2026-12-05", "2026-12-06", "2026-12-07"]
	var daily: DailyLog = _log(dates)
	assert_eq(daily.saver_state("2026-12-07"), DailyLog.SAVER_RECHARGING)
	assert_eq(daily.saver_days_left("2026-12-07"), 1, "five days solved since the save")
	daily.record("2026-12-08", Levels.EASY, 300, 150, "2026-12-08")
	assert_eq(daily.saver_state("2026-12-08"), DailyLog.SAVER_READY, "the sixth day brings it back")
	assert_eq(daily.saver_days_left("2026-12-08"), 0)
	assert_eq(daily.current_streak("2026-12-08"), 7)
	# And a missed day now is saved again: 9 Dec is missed, 10 Dec is open.
	assert_eq(daily.current_streak("2026-12-09"), 7)
	assert_eq(daily.saver_state("2026-12-09"), DailyLog.SAVER_READY)
	assert_eq(daily.saver_state("2026-12-10"), DailyLog.SAVER_WAITING)
	assert_eq(daily.current_streak("2026-12-10"), 7)
	assert_true(daily.is_saved_day("2026-12-09", "2026-12-10"))
	var after_gap: DailyLog = _log(dates + ["2026-12-08", "2026-12-10"])
	assert_eq(after_gap.current_streak("2026-12-10"), 8)
	assert_true(after_gap.is_saved_day("2026-12-09", "2026-12-10"))


func test_a_miss_before_the_saver_is_back_ends_the_streak() -> void:
	# Saved on 2 Dec, then 3 to 7 solved (5 days), 8 Dec missed: not ready, the streak ends.
	var dates: Array = ["2026-12-01", "2026-12-03", "2026-12-04", "2026-12-05", "2026-12-06", "2026-12-07"]
	var daily: DailyLog = _log(dates)
	assert_eq(daily.current_streak("2026-12-08"), 6)
	assert_eq(daily.current_streak("2026-12-09"), 0)
	assert_eq(daily.best_streak(), 6)
	assert_false(daily.is_saved_day("2026-12-08", "2026-12-09"))
	assert_true(daily.is_saved_day("2026-12-02", "2026-12-09"), "2 Dec stays confirmed")
	assert_eq(daily.saver_state("2026-12-09"), DailyLog.SAVER_READY, "every new streak starts with it ready")


# AT-158: a 1.1 log under the saver ---------------------------------------------------------

func test_a_1_1_log_gets_the_saver() -> void:
	# 20 to 24 Nov, none on 25 Nov, 26 to 30 Nov. 1.1 showed a best of 5.
	var on_time: Array = _dates("2026-11-20", 5) + _dates("2026-11-26", 5)
	var daily: DailyLog = _log(on_time)
	assert_eq(daily.best_streak(), 10)
	assert_true(daily.is_saved_day("2026-11-25", "2026-12-02"))
	assert_eq(daily.current_streak("2026-12-02"), 0, "the saver had only 5 days back by 1 Dec")
	assert_eq(daily.saver_state("2026-12-02"), DailyLog.SAVER_READY)
	# 30 Nov was the last solve: on 1 Dec the streak is alive.
	assert_eq(daily.current_streak("2026-12-01"), 10)
	# 26 to 30 Nov, 1 Dec missed, today 2 Dec: the streak comes back.
	var second: DailyLog = _log(_dates("2026-11-26", 5))
	assert_eq(second.current_streak("2026-12-02"), 5)
	assert_eq(second.saver_state("2026-12-02"), DailyLog.SAVER_WAITING)
	assert_true(second.is_saved_day("2026-12-01", "2026-12-02"))
	second.record("2026-12-02", Levels.EASY, 300, 150, "2026-12-02")
	assert_eq(second.current_streak("2026-12-02"), 6)
	# Last on time day 29 Nov, 30 Nov and 1 Dec missed: 0 days.
	var third: DailyLog = _log(_dates("2026-11-25", 5))
	assert_eq(third.current_streak("2026-12-02"), 0)
	assert_eq(third.best_streak(), 5)
	assert_false(third.is_saved_day("2026-11-30", "2026-12-02"))


# The fast walk against the literal walk -----------------------------------------------------

func test_sv_logs_against_the_reference() -> void:
	var logs: Dictionary = {
		"SV-1": _dates("2026-11-28", 4) + ["2026-12-03"],
		"SV-2": ["2026-12-29", "2026-12-30", "2026-12-31", "2027-01-02"],
		"SV-3a": ["2027-02-26", "2027-02-27", "2027-03-01"],
		"SV-3b": ["2028-02-27", "2028-02-28", "2028-03-01"],
		"SV-4": ["2026-12-10", "2026-12-11"],
		"SV-5": _dates("2026-12-01", 5) + ["2026-12-07", "2026-12-08"],
		"SV-6": _dates("2026-12-01", 5) + _dates("2026-12-07", 6) + ["2026-12-14"],
		"SV-7": _dates("2026-11-28", 4) + ["2026-12-03"],
		"1.1 log": _dates("2026-11-20", 5) + _dates("2026-11-26", 5),
	}
	for label: String in logs:
		var dates: Array[String] = []
		dates.assign(logs[label])
		var daily: DailyLog = _log(dates)
		if label == "SV-7":
			daily.record("2026-12-02", Levels.EASY, 300, 150, "2026-12-03")
		var numbers: Array[int] = _numbers(dates)
		var first: int = numbers.min()
		var last: int = numbers.max()
		for today_number: int in range(first - 2, last + 12):
			_compare(daily, numbers, today_number, label)
		assert_eq(daily.best_streak(), reference_walk(numbers, last).best, "%s best" % label)


func test_random_logs_against_the_reference() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 20261205
	for trial: int in 250:
		var start: int = rng.randi_range(8000, 8100)
		var span: int = rng.randi_range(1, 70)
		var chance: float = rng.randf_range(0.2, 0.97)
		var on_time_numbers: Array[int] = []
		var daily: DailyLog = DailyLog.new()
		for n: int in range(start, start + span):
			var roll: float = rng.randf()
			if roll < chance:
				daily.record(CalDate.from_day_number(n), Levels.EASY, 300, 150, CalDate.from_day_number(n))
				on_time_numbers.append(n)
			elif roll < chance + 0.05:
				# Done late: a missed day as far as the streak goes.
				daily.record(CalDate.from_day_number(n), Levels.EASY, 300, 150, CalDate.from_day_number(n + 3))
		if on_time_numbers.is_empty():
			continue
		for today_number: int in range(start - 1, start + span + 5):
			_compare(daily, on_time_numbers, today_number, "random %d" % trial)
		var last: int = on_time_numbers.max()
		assert_eq(daily.best_streak(), reference_walk(on_time_numbers, last).best, "random %d best" % trial)


func test_a_log_changed_after_a_query_is_walked_again() -> void:
	# The cache is keyed on today and a version that record bumps.
	var daily: DailyLog = _log(["2026-12-01", "2026-12-02"])
	assert_eq(daily.current_streak("2026-12-03"), 2)
	assert_eq(daily.best_streak(), 2)
	daily.record("2026-12-03", Levels.EASY, 300, 150, "2026-12-03")
	assert_eq(daily.current_streak("2026-12-03"), 3)
	assert_eq(daily.best_streak(), 3)
	assert_eq(daily.current_streak("2026-12-02"), 2, "another today is another walk")
	# A load gives a log with its own cache.
	var loaded: DailyLog = DailyLog.from_dict(JSON.parse_string(JSON.stringify(daily.to_dict())))
	assert_eq(loaded.current_streak("2026-12-03"), 3)
	assert_eq(loaded.best_streak(), 3)
	assert_false(loaded.is_saved_day("2026-12-03", "2026-12-03"))


func test_the_calendar_costs_one_walk() -> void:
	# 42 calendar cells ask is_saved_day with the same today.
	var daily: DailyLog = _log(_dates("2026-11-01", 20))
	var walks_before: int = daily._walk_count
	for day: int in 42:
		daily.is_saved_day(CalDate.add_days("2026-11-23", day), "2026-12-05")
	assert_eq(daily._walk_count - walks_before, 1, "one walk for 42 cells")
	daily.current_streak("2026-12-05")
	daily.saver_state("2026-12-05")
	daily.saver_days_left("2026-12-05")
	assert_eq(daily._walk_count - walks_before, 1, "the other questions reuse it")
	daily.record("2026-12-05", Levels.EASY, 300, 150, "2026-12-05")
	daily.current_streak("2026-12-05")
	assert_eq(daily._walk_count - walks_before, 2, "a new date makes a new walk")


# Speed ---------------------------------------------------------------------------------------

func test_a_4000_day_log_is_fast() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 4000
	var daily: DailyLog = DailyLog.new()
	var on_time_numbers: Array[int] = []
	var number: int = 3000
	while daily.days_done() < DailyLog.MAX_DAYS:
		var date: String = CalDate.from_day_number(number)
		# Mostly solved on the day, some days late, and gaps of one or two days.
		var roll: float = rng.randf()
		if roll < 0.8:
			daily.record(date, Levels.EASY, 300, 150, date)
			on_time_numbers.append(number)
		elif roll < 0.85:
			daily.record(date, Levels.EASY, 300, 150, CalDate.from_day_number(number + 1))
		number += 1
	var today_number: int = number + 1
	var today: String = CalDate.from_day_number(today_number)
	assert_eq(daily.days_done(), DailyLog.MAX_DAYS)
	var started: int = Time.get_ticks_usec()
	var streak: int = daily.current_streak(today)
	var first_walk_ms: float = float(Time.get_ticks_usec() - started) / 1000.0
	var best: int = daily.best_streak()
	var both_ms: float = float(Time.get_ticks_usec() - started) / 1000.0
	var walk: Reference = reference_walk(on_time_numbers, today_number)
	assert_eq(streak, walk.streak)
	assert_eq(best, reference_walk(on_time_numbers, on_time_numbers.max()).best)
	# The 42 calendar cells afterwards come from the cache.
	var cells_started: int = Time.get_ticks_usec()
	for day: int in 42:
		daily.is_saved_day(CalDate.from_day_number(today_number - 41 + day), today)
	var cells_ms: float = float(Time.get_ticks_usec() - cells_started) / 1000.0
	print("  streak walk, %d days (%d on time): current %.2f ms, with best %.2f ms, 42 calendar cells %.3f ms" % [DailyLog.MAX_DAYS, on_time_numbers.size(), first_walk_ms, both_ms, cells_ms])
	assert_true(both_ms < 500.0, "a 4000 day walk took %.1f ms" % both_ms)
	assert_true(cells_ms < 50.0, "the cached cells took %.1f ms" % cells_ms)
	_compare(daily, on_time_numbers, today_number, "4000")
	_compare(daily, on_time_numbers, today_number - 1, "4000")
