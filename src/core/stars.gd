class_name Stars
extends RefCounted
## The stars of a solved puzzle, 1 to 3 (GDD 29.1). They depend only on the
## level, the final time and the number of hints, so they are always worked
## out and never stored.


## The slowest time that still earns 3 stars: three quarters of the par time.
## 0 for an invalid level.
static func limit_seconds(level: int) -> int:
	return Scoring.par_seconds(level) * 3 / 4


## 0 for an invalid level. Else: 3 or more hints give 1 star; no hint and a
## time of at most limit_seconds give 3; anything else gives 2. A negative
## time counts as 0 and hints are held to 0 to 5.
static func for_result(level: int, seconds: int, hints: int) -> int:
	if not Levels.is_valid(level):
		return 0
	var n: int = clampi(hints, 0, Scoring.MAX_HINTS)
	if n >= 3:
		return 1
	if n == 0 and maxi(seconds, 0) <= limit_seconds(level):
		return 3
	return 2


## The hints a daily result must have used, from its score and time alone:
## n = (points + time_bonus - score) / hint_cost. -1 when that is not a whole
## number from 0 to 5 (and for an invalid level).
static func hints_from_score(level: int, seconds: int, score: int) -> int:
	var cost: int = Scoring.hint_cost(level)
	if cost <= 0:
		return -1
	var spent: int = Scoring.points(level) + Scoring.time_bonus(level, seconds) - score
	if spent < 0 or spent % cost != 0:
		return -1
	var n: int = spent / cost
	if n > Scoring.MAX_HINTS:
		return -1
	return n


## The stars of a daily result, which stores no hints (GDD 29.1). 1 when the
## hints cannot be worked out; 0 for an invalid level.
static func for_daily(level: int, seconds: int, score: int) -> int:
	if not Levels.is_valid(level):
		return 0
	var hints: int = hints_from_score(level, seconds, score)
	if hints < 0:
		return 1
	return for_result(level, seconds, hints)
