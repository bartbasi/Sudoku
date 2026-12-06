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

const SAVER_READY := 0
## A day was saved and today is still open.
const SAVER_WAITING := 1
const SAVER_RECHARGING := 2
## On time days after a save before the saver is ready again.
const SAVER_RECHARGE_DAYS := 6

## date -> PackedInt32Array of 11: [on_time, score0, seconds0, ..., score4, seconds4]
## with -1, -1 for a level not solved.
var _days: Dictionary = {}

## Bumped whenever a date is added, so the cached walks know they are stale.
var _version: int = 0
var _numbers: PackedInt32Array = PackedInt32Array()
var _numbers_version: int = -1
var _today_walk: _Walk = null
var _today_walk_number: int = -1
var _today_walk_version: int = -1
var _all_walk: _Walk = null
var _all_walk_version: int = -1
## How many walks have run. A test reads it to prove the cache.
var _walk_count: int = 0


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
		_version += 1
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


# The streak saver (GDD 31) ----------------------------------------------------
#
# The walk of GDD 31.2 steps through every calendar day. This one never does:
# it sorts the on time day numbers and looks at each pair of neighbors and the
# gap between them, so its cost depends on the number of on time days and not
# on the dates (a 4000 day log stays fast). Nothing is stored for the saver; it
# is worked out from the log and today, and cached on (today, _version).

## The streak as GDD 31.2 gives it after walking to today: s after the walk.
## 0 for an invalid today.
func current_streak(today: String) -> int:
	if not CalDate.is_valid(today):
		return 0
	return _walk_to(CalDate.day_number(today)).streak


## The best streak after the walk. The same for any today on or after the
## last on time date, so it takes none.
func best_streak() -> int:
	return _walk_all().best


## A confirmed saved day (GDD 31.2): a past day with no on time solve that the
## saver covered, whose next day is an on time day or today. False for an
## invalid date or today.
func is_saved_day(date: String, today: String) -> bool:
	if not CalDate.is_valid(date) or not CalDate.is_valid(today):
		return false
	return _walk_to(CalDate.day_number(today)).saved.has(CalDate.day_number(date))


## SAVER_WAITING when a day was saved and today is still open, else
## SAVER_READY when the saver is ready, else SAVER_RECHARGING. An invalid today
## has no walk and reads as ready.
func saver_state(today: String) -> int:
	if not CalDate.is_valid(today):
		return SAVER_READY
	var walk: _Walk = _walk_to(CalDate.day_number(today))
	if walk.waiting:
		return SAVER_WAITING
	if walk.ready:
		return SAVER_READY
	return SAVER_RECHARGING


## SAVER_RECHARGE_DAYS minus the days solved since the save while recharging,
## else 0.
func saver_days_left(today: String) -> int:
	if saver_state(today) != SAVER_RECHARGING:
		return 0
	return SAVER_RECHARGE_DAYS - _walk_to(CalDate.day_number(today)).solved_since


## The state of one walk.
class _Walk extends RefCounted:
	var streak: int = 0
	var best: int = 0
	var ready: bool = true
	var solved_since: int = 0
	var waiting: bool = false
	## Day number -> true, for the confirmed saved days.
	var saved: Dictionary = {}


## The walk up to today, which is open (dates after it are ignored).
func _walk_to(today_number: int) -> _Walk:
	if _today_walk != null and _today_walk_number == today_number and _today_walk_version == _version:
		return _today_walk
	_today_walk = _run_walk(today_number, true)
	_today_walk_number = today_number
	_today_walk_version = _version
	return _today_walk


## The walk over every on time date, with no today (only best_streak reads it).
func _walk_all() -> _Walk:
	if _all_walk != null and _all_walk_version == _version:
		return _all_walk
	_all_walk = _run_walk(CalDate.LAST_DAY_NUMBER, false)
	_all_walk_version = _version
	return _all_walk


func _run_walk(limit: int, until_today: bool) -> _Walk:
	_walk_count += 1
	var walk: _Walk = _Walk.new()
	var numbers: PackedInt32Array = _on_time_numbers()
	var previous: int = -1
	for number: int in numbers:
		if number > limit:
			break
		if previous >= 0:
			_pass_gap(walk, previous, number - previous - 1, false)
		_solve_day(walk)
		previous = number
	if until_today and previous >= 0 and limit > previous:
		_pass_gap(walk, previous, limit - previous - 1, true)
	return walk


## One on time day.
func _solve_day(walk: _Walk) -> void:
	walk.streak += 1
	walk.best = maxi(walk.best, walk.streak)
	if not walk.ready:
		walk.solved_since += 1
		if walk.solved_since >= SAVER_RECHARGE_DAYS:
			walk.ready = true
			walk.solved_since = 0
	walk.waiting = false


## The missed days after the on time day `after`: `missed` of them. The next day
## is an on time day, or (today_open) today, which is still open.
func _pass_gap(walk: _Walk, after: int, missed: int, today_open: bool) -> void:
	if missed <= 0 or walk.streak == 0:
		return
	if not walk.ready:
		# The first missed day ends the streak; the rest change nothing.
		_end_streak(walk)
		return
	# The first missed day is saved.
	walk.ready = false
	walk.solved_since = 0
	if missed >= 2:
		# The second missed day in a row ends the streak, and the saved day was
		# never confirmed by a solve.
		_end_streak(walk)
		return
	# Exactly one missed day: its next day is an on time day or today.
	walk.saved[after + 1] = true
	walk.waiting = today_open


func _end_streak(walk: _Walk) -> void:
	walk.streak = 0
	walk.ready = true
	walk.solved_since = 0
	walk.waiting = false


## The day numbers of the on time dates, ascending. Cached on _version.
func _on_time_numbers() -> PackedInt32Array:
	if _numbers_version == _version:
		return _numbers
	var found: PackedInt32Array = PackedInt32Array()
	for date: String in _days:
		var row: PackedInt32Array = _days[date]
		if row[0] == 1:
			found.append(CalDate.day_number(date))
	found.sort()
	_numbers = found
	_numbers_version = _version
	return _numbers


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
	_version += 1
