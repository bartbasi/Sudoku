class_name Career
extends RefCounted
## Lifetime points, lifetime stars and the player rank (GDD 29.3 to 29.7).
## Both counters only go up. Reset stats keeps them.
##
## Saved form: {"points": n, "stars": n}

const RANK_COUNT := 10
const RANK_FROM: PackedInt32Array = [0, 500, 2000, 5000, 10000, 20000, 40000, 80000, 150000, 300000]
const STAR_POINTS := 50
## Caps: sums stop at them and never wrap.
const MAX_POINTS := 1000000000000
const MAX_STARS := 1000000000
## The most one completion can add to the points (twice the top level's
## points, the bound the daily log uses); a larger value is held to it.
const MAX_SCORE := 2000
const MAX_STARS_PER_PUZZLE := 3

const _TITLES: PackedStringArray = [
	"Rookie", "Apprentice", "Puzzler", "Solver", "Adept",
	"Specialist", "Veteran", "Master", "Champion", "Grandmaster",
]

var _points: int = 0
var _stars: int = 0


func lifetime_points() -> int:
	return _points


func lifetime_stars() -> int:
	return _stars


## score is held to 0 to 2000 and stars to 0 to 3, then both are added with
## the caps.
func add(score: int, stars: int) -> void:
	_points = mini(_points + clampi(score, 0, MAX_SCORE), MAX_POINTS)
	_stars = mini(_stars + clampi(stars, 0, MAX_STARS_PER_PUZZLE), MAX_STARS)


## Lifetime points plus STAR_POINTS for each lifetime star.
func rank_points() -> int:
	return _points + STAR_POINTS * _stars


## 0 to 9.
func rank() -> int:
	return rank_of(rank_points())


## What is still missing for the next rank. 0 at the top rank.
func points_to_next() -> int:
	var current: int = rank()
	if current >= RANK_COUNT - 1:
		return 0
	return RANK_FROM[current + 1] - rank_points()


## The highest rank whose RANK_FROM is at most rank_points. 0 for a negative
## number.
static func rank_of(points: int) -> int:
	var found: int = 0
	for r: int in RANK_COUNT:
		if RANK_FROM[r] <= points:
			found = r
	return found


## "Rookie" to "Grandmaster"; "" outside 0 to 9.
static func rank_title(rank_index: int) -> String:
	if rank_index < 0 or rank_index >= RANK_COUNT:
		return ""
	return _TITLES[rank_index]


## RANK_FROM[rank]; -1 outside 0 to 9.
static func rank_from(rank_index: int) -> int:
	if rank_index < 0 or rank_index >= RANK_COUNT:
		return -1
	return RANK_FROM[rank_index]


func to_dict() -> Dictionary:
	return {"points": _points, "stars": _stars}


## Never null. Not a Dictionary, a missing key, a value that is not a whole
## number or a negative number rejects the whole file: the result is
## from_total(fallback_total). A number above its cap is held to the cap.
static func from_dict(data: Variant, fallback_total: int = 0) -> Career:
	if typeof(data) != TYPE_DICTIONARY:
		return from_total(fallback_total)
	var dict: Dictionary = data
	var points: int = _count_from(dict.get("points"), MAX_POINTS)
	var stars: int = _count_from(dict.get("stars"), MAX_STARS)
	if points < 0 or stars < 0:
		return from_total(fallback_total)
	var career: Career = Career.new()
	career._points = points
	career._stars = stars
	return career


## Lifetime points from the 1.1 scoreboard total, 0 stars (GDD 29.6).
static func from_total(total_score: int) -> Career:
	var career: Career = Career.new()
	career._points = clampi(total_score, 0, MAX_POINTS)
	return career


## A whole number from 0 up, held to the cap; -1 for anything else. JSON gives
## floats, so a float with no fraction counts. The range check on a float comes
## before the conversion, so NaN, infinity and huge values never reach it.
static func _count_from(value: Variant, cap: int) -> int:
	if typeof(value) == TYPE_INT:
		var whole: int = value
		if whole < 0:
			return -1
		return mini(whole, cap)
	if typeof(value) == TYPE_FLOAT:
		var number: float = value
		if not is_finite(number) or number != floorf(number) or number < 0.0:
			return -1
		if number >= float(cap):
			return cap
		return int(number)
	return -1
