class_name DailyLog
extends RefCounted
## Which daily puzzles were solved (GDD 18, ARCHITECTURE 17.2).
##
## A date is done when at least one of its five puzzles is solved. A date is
## "on time" when its first solve was recorded with date == today; only on
## time dates count for the streak.
##
## Saved form, kept small on purpose (4000 dates stay under 256 KiB):
##   {"days": [[day_number, flags, packed, ...], ...]}
## One inner array per date, ascending by day_number (CalDate.day_number).
## flags = on_time (bit 0) + (mask of solved levels << 1), the mask having bit
## l set when level l is solved. After flags come one packed value per set
## mask bit, lowest level first: packed = score * 100000 + seconds, with the
## seconds capped at MAX_SECONDS.

const DataCheck := preload("res://src/core/data_check.gd")

const MAX_DAYS := 4000
## Seconds kept per result (about 27 hours); longer times are stored as this.
const MAX_SECONDS := 99999
const _PACK := 100000

## date -> PackedInt32Array of 11: [on_time, score0, seconds0, ..., score4, seconds4]
## with -1, -1 for a level not solved.
var _days: Dictionary = {}


## Keeps the better result for that date and level (higher score, then shorter
## time). The date becomes on time only if this is its first solve and
## date == today. Returns true when this is the date's first solve. Ignored
## (false) for an invalid date or level, or once MAX_DAYS other dates are
## stored. Score is clamped to twice the level's points, seconds to 0 to
## MAX_SECONDS.
func record(date: String, level: int, seconds: int, score: int, today: String) -> bool:
	if not CalDate.is_valid(date) or not Levels.is_valid(level):
		return false
	var first: bool = not _days.has(date)
	if first and _days.size() >= MAX_DAYS:
		return false
	var secs: int = clampi(seconds, 0, MAX_SECONDS)
	var points: int = clampi(score, 0, 2 * Scoring.points(level))
	var row: PackedInt32Array
	if first:
		row = PackedInt32Array()
		row.resize(11)
		row.fill(-1)
		row[0] = 1 if (date == today and CalDate.is_valid(today)) else 0
		_days[date] = row
	else:
		row = _days[date]
	var old_score: int = row[1 + level * 2]
	var old_secs: int = row[2 + level * 2]
	var better: bool = old_score < 0 or points > old_score or (points == old_score and secs < old_secs)
	if better:
		row[1 + level * 2] = points
		row[2 + level * 2] = secs
	return first


func is_done(date: String) -> bool:
	return _days.has(date)


func is_on_time(date: String) -> bool:
	if not _days.has(date):
		return false
	var row: PackedInt32Array = _days[date]
	return row[0] == 1


func is_level_done(date: String, level: int) -> bool:
	return best_score(date, level) >= 0


## 0 to 5.
func levels_done(date: String) -> int:
	var count: int = 0
	for level: int in Levels.COUNT:
		if is_level_done(date, level):
			count += 1
	return count


## -1 when not solved.
func best_score(date: String, level: int) -> int:
	if not _days.has(date) or not Levels.is_valid(level):
		return -1
	var row: PackedInt32Array = _days[date]
	return row[1 + level * 2]


## -1 when not solved.
func best_seconds(date: String, level: int) -> int:
	if not _days.has(date) or not Levels.is_valid(level):
		return -1
	var row: PackedInt32Array = _days[date]
	return row[2 + level * 2]


func days_done() -> int:
	return _days.size()


func days_done_in_month(year: int, month: int) -> int:
	if year < 0 or year > 9999 or month < 1 or month > 12:
		return 0
	var prefix: String = "%04d-%02d-" % [year, month]
	var count: int = 0
	for date: String in _days:
		if date.begins_with(prefix):
			count += 1
	return count


## Every day of that month is done.
func is_month_full(year: int, month: int) -> bool:
	var length: int = CalDate.days_in_month(year, month)
	return length > 0 and days_done_in_month(year, month) == length


## Some calendar month has every one of its days done.
func has_full_month() -> bool:
	var counts: Dictionary = {}
	for date: String in _days:
		var key: String = date.substr(0, 7)
		counts[key] = int(counts.get(key, 0)) + 1
	for key: String in counts:
		var year: int = int(key.substr(0, 4))
		var month: int = int(key.substr(5, 2))
		if int(counts[key]) == CalDate.days_in_month(year, month):
			return true
	return false


## On time days in a row ending today, or ending yesterday when today is not
## on time (not done yet). 0 for an invalid today.
func current_streak(today: String) -> int:
	if not CalDate.is_valid(today):
		return 0
	var number: int = CalDate.day_number(today)
	if not is_on_time(today):
		number -= 1
	var count: int = 0
	# One string per step and no date parsing: from_day_number is constant time
	# and gives "" below the range, which ends the loop.
	while number >= 0 and is_on_time(CalDate.from_day_number(number)):
		count += 1
		number -= 1
	return count


## The longest run of consecutive on time dates stored.
func best_streak() -> int:
	var numbers: Array[int] = []
	for date: String in _days:
		if is_on_time(date):
			numbers.append(CalDate.day_number(date))
	numbers.sort()
	var best: int = 0
	var run: int = 0
	var previous: int = -2
	for number: int in numbers:
		run = run + 1 if number == previous + 1 else 1
		best = maxi(best, run)
		previous = number
	return best


func to_dict() -> Dictionary:
	var numbers: Array[int] = []
	var by_number: Dictionary = {}
	for date: String in _days:
		var number: int = CalDate.day_number(date)
		numbers.append(number)
		by_number[number] = date
	numbers.sort()
	var days: Array = []
	for number: int in numbers:
		var row: PackedInt32Array = _days[by_number[number]]
		var mask: int = 0
		var packed: Array = []
		for level: int in Levels.COUNT:
			if row[1 + level * 2] >= 0:
				mask |= 1 << level
				packed.append(row[1 + level * 2] * _PACK + row[2 + level * 2])
		var item: Array = [number, row[0] + (mask << 1)]
		item.append_array(packed)
		days.append(item)
	return {"days": days}


## Never null. A date that is malformed, out of range, repeated or has an
## impossible score is dropped; the rest load. Only the first MAX_DAYS valid
## dates are kept.
static func from_dict(data: Variant) -> DailyLog:
	var result: DailyLog = DailyLog.new()
	if typeof(data) != TYPE_DICTIONARY:
		return result
	var days_value: Variant = (data as Dictionary).get("days")
	if typeof(days_value) != TYPE_ARRAY:
		return result
	var days: Array = days_value
	for item: Variant in days:
		if result._days.size() >= MAX_DAYS:
			break
		result._load_day(item)
	return result


func _load_day(item: Variant) -> void:
	if typeof(item) != TYPE_ARRAY:
		return
	var values: Array = item
	if values.size() < 3 or values.size() > 7:
		return
	if not DataCheck.int_in(values[0], 0, CalDate.day_number_of_last_day()):
		return
	if not DataCheck.int_in(values[1], 2, 63):
		return
	var date: String = CalDate.from_day_number(int(values[0]))
	if date == "" or _days.has(date):
		return
	var flags: int = int(values[1])
	var mask: int = flags >> 1
	if mask == 0:
		return
	var row: PackedInt32Array = PackedInt32Array()
	row.resize(11)
	row.fill(-1)
	row[0] = flags & 1
	var at: int = 2
	for level: int in Levels.COUNT:
		if mask & (1 << level) == 0:
			continue
		if at >= values.size() or not DataCheck.int_in(values[at], 0, 2 * Scoring.points(level) * _PACK + MAX_SECONDS):
			return
		var packed: int = int(values[at])
		var score: int = packed / _PACK
		if score > 2 * Scoring.points(level):
			return
		row[1 + level * 2] = score
		row[2 + level * 2] = packed % _PACK
		at += 1
	if at != values.size():
		return
	_days[date] = row
