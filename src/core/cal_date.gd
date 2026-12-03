class_name CalDate
extends RefCounted
## Calendar dates as "YYYY-MM-DD" strings (ARCHITECTURE 17.2). Pure integer
## math with the Gregorian leap year rule: no Time singleton, no engine clock.
## Valid dates compare correctly as plain strings (a < b).

const MIN_YEAR := 2000
const MAX_YEAR := 2199

const _MONTH_NAMES: Array[String] = [
	"January", "February", "March", "April", "May", "June",
	"July", "August", "September", "October", "November", "December",
]
const _CUMULATIVE_DAYS: Array[int] = [0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334]


## A String (not a StringName) of exactly the form YYYY-MM-DD, naming a real
## day from MIN_YEAR to MAX_YEAR.
static func is_valid(date: Variant) -> bool:
	return _parse(date).size() == 3


## "" when it is not a real day in range.
static func make(year: int, month: int, day: int) -> String:
	if year < MIN_YEAR or year > MAX_YEAR or month < 1 or month > 12:
		return ""
	if day < 1 or day > days_in_month(year, month):
		return ""
	return "%04d-%02d-%02d" % [year, month, day]


static func year_of(date: String) -> int:
	var parts: PackedInt32Array = _parse(date)
	return parts[0] if parts.size() == 3 else 0


static func month_of(date: String) -> int:
	var parts: PackedInt32Array = _parse(date)
	return parts[1] if parts.size() == 3 else 0


static func day_of(date: String) -> int:
	var parts: PackedInt32Array = _parse(date)
	return parts[2] if parts.size() == 3 else 0


## Days since 2000-01-01, which is 0. -1 when invalid.
static func day_number(date: String) -> int:
	var parts: PackedInt32Array = _parse(date)
	if parts.size() != 3:
		return -1
	var year: int = parts[0]
	var before: int = year - MIN_YEAR
	# Leap days in the years from 2000 up to the year before this one.
	var days: int = before * 365 + _leap_years_before(year)
	days += _CUMULATIVE_DAYS[parts[1] - 1]
	if parts[1] > 2 and _is_leap(year):
		days += 1
	return days + parts[2] - 1


## "" when out of range.
static func from_day_number(number: int) -> String:
	if number < 0 or number > day_number_of_last_day():
		return ""
	var year: int = MIN_YEAR + number / 366
	# The estimate never overshoots; step forward to the right year.
	while year < MAX_YEAR and day_number(make(year + 1, 1, 1)) <= number:
		year += 1
	var left: int = number - day_number(make(year, 1, 1))
	for month: int in range(1, 13):
		var length: int = days_in_month(year, month)
		if left < length:
			return make(year, month, left + 1)
		left -= length
	return ""


## "" when the input is invalid or the result leaves the range.
static func add_days(date: String, days: int) -> String:
	var number: int = day_number(date)
	if number < 0:
		return ""
	# Guard against overflow from absurd inputs.
	if absi(days) > 1000000:
		return ""
	return from_day_number(number + days)


## 0 Monday to 6 Sunday; -1 when invalid. 2000-01-01 was a Saturday (5).
static func weekday(date: String) -> int:
	var number: int = day_number(date)
	if number < 0:
		return -1
	return (5 + number) % 7


## 0 when the month is not 1 to 12.
static func days_in_month(year: int, month: int) -> int:
	if month < 1 or month > 12:
		return 0
	if month == 2:
		return 29 if _is_leap(year) else 28
	return 30 if month in [4, 6, 9, 11] else 31


static func month_name(month: int) -> String:
	if month < 1 or month > 12:
		return ""
	return _MONTH_NAMES[month - 1]


static func short_month_name(month: int) -> String:
	if month < 1 or month > 12:
		return ""
	return _MONTH_NAMES[month - 1].substr(0, 3)


## "2 Dec 2026"; "" when invalid.
static func label(date: String) -> String:
	var parts: PackedInt32Array = _parse(date)
	if parts.size() != 3:
		return ""
	return "%d %s %d" % [parts[2], short_month_name(parts[1]), parts[0]]


## The day number of MAX_YEAR-12-31.
static func day_number_of_last_day() -> int:
	return (MAX_YEAR - MIN_YEAR + 1) * 365 + _leap_years_before(MAX_YEAR + 1) - 1


static func _is_leap(year: int) -> bool:
	return (year % 4 == 0 and year % 100 != 0) or year % 400 == 0


## Leap years from MIN_YEAR up to, not including, year.
static func _leap_years_before(year: int) -> int:
	var last: int = year - 1
	var first: int = MIN_YEAR - 1
	return (last / 4 - last / 100 + last / 400) - (first / 4 - first / 100 + first / 400)


## [year, month, day] for a valid date, otherwise an empty array.
static func _parse(date: Variant) -> PackedInt32Array:
	if typeof(date) != TYPE_STRING:
		return PackedInt32Array()
	var text: String = date
	if text.length() != 10:
		return PackedInt32Array()
	var values: PackedInt32Array = PackedInt32Array([0, 0, 0])
	for i: int in 10:
		var code: int = text.unicode_at(i)
		if i == 4 or i == 7:
			if code != 45:
				return PackedInt32Array()
			continue
		if code < 48 or code > 57:
			return PackedInt32Array()
		var slot: int = 0 if i < 4 else (1 if i < 7 else 2)
		values[slot] = values[slot] * 10 + (code - 48)
	if values[0] < MIN_YEAR or values[0] > MAX_YEAR or values[1] < 1 or values[1] > 12:
		return PackedInt32Array()
	if values[2] < 1 or values[2] > days_in_month(values[0], values[1]):
		return PackedInt32Array()
	return values
