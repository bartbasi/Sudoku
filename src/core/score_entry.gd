class_name ScoreEntry
extends RefCounted
## One final score on the scoreboard (ARCHITECTURE 17.2).
##
## Saved form (short keys, to keep the file small):
##   {"s": score, "l": level, "t": seconds, "h": hints, "d": date, "y": 0 or 1}

const DataCheck := preload("res://src/core/data_check.gd")

const MAX_SECONDS := 1000000000
const MAX_HINTS := 5

var score: int = 0
var level: int = 0
var seconds: int = 0
var hints: int = 0
## A CalDate string, or "" when the clock gave none.
var date: String = ""
var daily: bool = false

## Position in the order entries were added, set by Scoreboard. Not saved
## directly; the saved list is written in this order.
var _order: int = 0


## Level 0 to 4, score 0 to twice the level's points (the best final score is
## the points plus a time bonus under the points), seconds 0 to 1e9, hints
## 0 to 5, date "" or valid.
func is_valid() -> bool:
	if not Levels.is_valid(level):
		return false
	if score < 0 or score > 2 * Scoring.points(level):
		return false
	if seconds < 0 or seconds > MAX_SECONDS or hints < 0 or hints > MAX_HINTS:
		return false
	return date == "" or CalDate.is_valid(date)


func copy() -> ScoreEntry:
	var other: ScoreEntry = ScoreEntry.new()
	other.score = score
	other.level = level
	other.seconds = seconds
	other.hints = hints
	other.date = date
	other.daily = daily
	other._order = _order
	return other


func to_dict() -> Dictionary:
	return {"s": score, "l": level, "t": seconds, "h": hints, "d": date, "y": 1 if daily else 0}


## Null if anything is missing or out of range. Floats with no fraction are
## accepted (JSON gives floats).
static func from_dict(data: Variant) -> ScoreEntry:
	if typeof(data) != TYPE_DICTIONARY:
		return null
	var dict: Dictionary = data
	if not DataCheck.int_in(dict.get("l"), 0, Levels.COUNT - 1):
		return null
	var entry: ScoreEntry = ScoreEntry.new()
	entry.level = int(dict["l"])
	if not DataCheck.int_in(dict.get("s"), 0, 2 * Scoring.points(entry.level)):
		return null
	if not DataCheck.int_in(dict.get("t"), 0, MAX_SECONDS):
		return null
	if not DataCheck.int_in(dict.get("h"), 0, MAX_HINTS):
		return null
	if not DataCheck.int_in(dict.get("y"), 0, 1):
		return null
	var date_value: Variant = dict.get("d")
	if typeof(date_value) != TYPE_STRING:
		return null
	var date_text: String = date_value
	if date_text != "" and not CalDate.is_valid(date_text):
		return null
	entry.score = int(dict["s"])
	entry.seconds = int(dict["t"])
	entry.hints = int(dict["h"])
	entry.date = date_text
	entry.daily = int(dict["y"]) == 1
	return entry
