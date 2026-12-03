extends "res://tests/unit_test.gd"
## CalDate (ARCHITECTURE 17.2): known facts, round trips and rejects.


func test_epoch_and_weekday() -> void:
	assert_eq(CalDate.day_number("2000-01-01"), 0)
	assert_eq(CalDate.weekday("2000-01-01"), 5, "a Saturday")
	assert_eq(CalDate.weekday("2026-12-02"), 2, "a Wednesday")
	assert_eq(CalDate.weekday("2024-02-29"), 3, "a Thursday")
	assert_eq(CalDate.weekday("2001-01-01"), 0, "a Monday")
	assert_eq(CalDate.day_number("2001-01-01"), 366, "2000 was a leap year")
	assert_eq(CalDate.day_number("2000-03-01"), 60)


func test_validity() -> void:
	assert_true(CalDate.is_valid("2024-02-29"))
	assert_false(CalDate.is_valid("2023-02-29"))
	assert_false(CalDate.is_valid("2100-02-29"), "2100 is not a leap year")
	assert_true(CalDate.is_valid("2000-02-29"))
	assert_true(CalDate.is_valid("2000-01-01"))
	assert_true(CalDate.is_valid("2199-12-31"))
	assert_false(CalDate.is_valid("1999-12-31"))
	assert_false(CalDate.is_valid("2200-01-01"))
	assert_true(CalDate.is_valid("2026-04-30"))
	assert_false(CalDate.is_valid("2026-04-31"))


func test_rejects() -> void:
	for bad: Variant in ["2026-1-5", "2026-13-01", "2026-00-10", "2026-12-00", "2026-12-32", "", "2026/12/02",
			"2026-12-02 ", " 2026-12-02", "2026-12-0a", "2026-12-021", "+026-12-02", "２０２６-12-02"]:
		assert_false(CalDate.is_valid(bad), "bad: %s" % str(bad))
	assert_false(CalDate.is_valid(20261202))
	assert_false(CalDate.is_valid(null))
	assert_false(CalDate.is_valid([]))
	assert_false(CalDate.is_valid(&"2026-12-02"), "a StringName is not a String")
	assert_eq(CalDate.day_number("2026-1-5"), -1)
	assert_eq(CalDate.weekday("junk"), -1)
	assert_eq(CalDate.year_of("junk"), 0)
	assert_eq(CalDate.month_of("junk"), 0)
	assert_eq(CalDate.day_of("junk"), 0)
	assert_eq(CalDate.label("junk"), "")
	assert_eq(CalDate.add_days("junk", 1), "")


func test_make_and_parts() -> void:
	assert_eq(CalDate.make(2026, 12, 2), "2026-12-02")
	assert_eq(CalDate.make(2023, 2, 29), "")
	assert_eq(CalDate.make(1999, 1, 1), "")
	assert_eq(CalDate.make(2026, 13, 1), "")
	assert_eq(CalDate.make(2026, 0, 1), "")
	assert_eq(CalDate.year_of("2026-12-02"), 2026)
	assert_eq(CalDate.month_of("2026-12-02"), 12)
	assert_eq(CalDate.day_of("2026-12-02"), 2)


func test_round_trip_across_year_ends() -> void:
	for date: String in ["2000-01-01", "2000-12-31", "2001-01-01", "2023-12-31", "2024-01-01", "2024-02-29",
			"2024-12-31", "2025-01-01", "2026-12-31", "2027-01-01", "2099-12-31", "2100-01-01", "2100-03-01", "2199-12-31"]:
		var number: int = CalDate.day_number(date)
		assert_true(number >= 0, date)
		assert_eq(CalDate.from_day_number(number), date)
	# Every day number from 0 up, stepping, matches the next date.
	var previous: String = "2000-01-01"
	for number: int in range(1, 3000):
		var date: String = CalDate.from_day_number(number)
		assert_eq(CalDate.day_number(date), number)
		assert_true(previous < date, "dates compare as strings")
		previous = date


func test_whole_range_round_trip() -> void:
	var last: int = CalDate.day_number("2199-12-31")
	assert_eq(CalDate.from_day_number(last), "2199-12-31")
	assert_eq(CalDate.from_day_number(last + 1), "")
	assert_eq(CalDate.from_day_number(-1), "")
	for number: int in range(0, last + 1, 97):
		assert_eq(CalDate.day_number(CalDate.from_day_number(number)), number)


func test_add_days() -> void:
	assert_eq(CalDate.add_days("2026-12-02", 0), "2026-12-02")
	assert_eq(CalDate.add_days("2026-12-02", 1), "2026-12-03")
	assert_eq(CalDate.add_days("2026-12-31", 1), "2027-01-01")
	assert_eq(CalDate.add_days("2026-01-01", -1), "2025-12-31")
	assert_eq(CalDate.add_days("2026-01-31", 1), "2026-02-01")
	assert_eq(CalDate.add_days("2026-02-28", 1), "2026-03-01")
	assert_eq(CalDate.add_days("2024-02-28", 1), "2024-02-29")
	assert_eq(CalDate.add_days("2024-02-28", 2), "2024-03-01")
	assert_eq(CalDate.add_days("2024-03-01", -1), "2024-02-29")
	assert_eq(CalDate.add_days("2026-12-02", 365), "2027-12-02")
	assert_eq(CalDate.add_days("2024-01-01", 366), "2025-01-01")
	assert_eq(CalDate.add_days("2000-01-01", -1), "", "leaves the range")
	assert_eq(CalDate.add_days("2199-12-31", 1), "", "leaves the range")
	assert_eq(CalDate.add_days("2026-12-02", 9223372036854775807), "", "huge values are refused")


func test_days_in_month_and_names() -> void:
	assert_eq(CalDate.days_in_month(2024, 2), 29)
	assert_eq(CalDate.days_in_month(2023, 2), 28)
	assert_eq(CalDate.days_in_month(2100, 2), 28)
	assert_eq(CalDate.days_in_month(2000, 2), 29)
	assert_eq(CalDate.days_in_month(2026, 4), 30)
	assert_eq(CalDate.days_in_month(2026, 12), 31)
	assert_eq(CalDate.days_in_month(2026, 0), 0)
	assert_eq(CalDate.days_in_month(2026, 13), 0)
	assert_eq(CalDate.month_name(1), "January")
	assert_eq(CalDate.month_name(12), "December")
	assert_eq(CalDate.month_name(0), "")
	assert_eq(CalDate.short_month_name(12), "Dec")
	assert_eq(CalDate.short_month_name(9), "Sep")
	assert_eq(CalDate.short_month_name(13), "")
	assert_eq(CalDate.label("2026-12-02"), "2 Dec 2026")
	assert_eq(CalDate.label("2026-01-15"), "15 Jan 2026")


## Slow reference: step day by day from 2000-01-01 with the leap year rule.
func test_matches_slow_reference_for_every_day() -> void:
	var year: int = 2000
	var month: int = 1
	var day: int = 1
	var last: int = CalDate.day_number_of_last_day()
	var bad: int = 0
	for number: int in last + 1:
		var text: String = "%04d-%02d-%02d" % [year, month, day]
		if CalDate.from_day_number(number) != text or CalDate.day_number(text) != number:
			bad += 1
			if bad < 3:
				fail("day %d should be %s, got %s and %d" % [number, text, CalDate.from_day_number(number), CalDate.day_number(text)])
		day += 1
		var leap: bool = (year % 4 == 0 and year % 100 != 0) or year % 400 == 0
		var length: int = 28 + (1 if leap else 0) if month == 2 else (30 if month in [4, 6, 9, 11] else 31)
		if day > length:
			day = 1
			month += 1
			if month > 12:
				month = 1
				year += 1
	assert_eq(bad, 0)
	assert_eq(year, 2200)
	assert_eq(month, 1)
	assert_eq(day, 1)
	assert_eq(CalDate.from_day_number(last + 1), "")
	assert_eq(CalDate.from_day_number(-1), "")


func test_last_day_constant() -> void:
	assert_eq(CalDate.day_number("2199-12-31"), CalDate.day_number_of_last_day())
	assert_eq(CalDate.from_day_number(CalDate.day_number_of_last_day()), "2199-12-31")
