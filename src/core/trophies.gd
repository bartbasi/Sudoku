class_name Trophies
extends RefCounted
## The twenty trophies the player can earn (GDD 19, ARCHITECTURE 17.4).
## Earned once, kept for good. Reset stats keeps them.
##
## Saved form: {"earned": {trophy_id: "YYYY-MM-DD" or ""}}
## The date is when it was earned, "" when earned without a date.

## Id, title, description. One row per trophy, in display order. The lead game
## designer wrote the final wording (GDD 19); descriptions are copied from there.
const TABLE: Array = [
	[&"first_solve", "First solve", "Solve your first puzzle."],
	[&"solve_beginner", "Beginner", "Solve a Beginner puzzle."],
	[&"solve_easy", "Easy", "Solve an Easy puzzle."],
	[&"solve_medium", "Medium", "Solve a Medium puzzle."],
	[&"solve_hard", "Hard", "Solve a Hard puzzle."],
	[&"solve_expert", "Expert", "Solve an Expert puzzle."],
	[&"all_levels", "Full set", "Solve a puzzle at each of the five levels."],
	[&"no_hints", "On my own", "Solve a puzzle without buying a hint."],
	[&"expert_no_hints", "Sharp mind", "Solve an Expert puzzle without buying a hint."],
	[&"speedy", "Speedy", "Solve a puzzle in half its par time or less."],
	[&"high_score", "Four digits", "Finish a puzzle with a score of 1000 or more."],
	[&"solved_10", "Ten down", "Solve 10 puzzles."],
	[&"solved_50", "Fifty club", "Solve 50 puzzles."],
	[&"solved_100", "Century", "Solve 100 puzzles."],
	[&"daily_first", "Daily player", "Solve a daily puzzle."],
	[&"streak_3", "Three in a row", "Reach a daily streak of 3 days."],
	[&"streak_7", "Full week", "Reach a daily streak of 7 days."],
	[&"streak_30", "Thirty days", "Reach a daily streak of 30 days."],
	[&"full_month", "Whole month", "Solve a daily puzzle on every day of one month."],
	[&"graduate", "Graduate", "Finish all five lessons."],
]

## The ids, in display order.
const IDS: Array[StringName] = [
	&"first_solve", &"solve_beginner", &"solve_easy", &"solve_medium", &"solve_hard",
	&"solve_expert", &"all_levels", &"no_hints", &"expert_no_hints", &"speedy",
	&"high_score", &"solved_10", &"solved_50", &"solved_100", &"daily_first",
	&"streak_3", &"streak_7", &"streak_30", &"full_month", &"graduate",
]

var _earned: Dictionary = {}  # StringName id -> String date


static func title_of(id: StringName) -> String:
	for row: Array in TABLE:
		if row[0] == id:
			return row[1]
	return ""


static func description_of(id: StringName) -> String:
	for row: Array in TABLE:
		if row[0] == id:
			return row[2]
	return ""


func is_earned(id: StringName) -> bool:
	return _earned.has(id)


## "" when not earned or earned without a date.
func earned_date(id: StringName) -> String:
	return _earned.get(id, "")


func earned_count() -> int:
	return _earned.size()


## True the first time. False for an unknown id or one already earned. A date
## that is not valid is stored as "".
func award(id: StringName, date: String) -> bool:
	if not IDS.has(id) or _earned.has(id):
		return false
	_earned[id] = date if CalDate.is_valid(date) else ""
	return true


func to_dict() -> Dictionary:
	var earned: Dictionary = {}
	for id: StringName in IDS:
		if _earned.has(id):
			earned[String(id)] = _earned[id]
	return {"earned": earned}


## Never null. An unknown id is dropped. A trophy whose date is missing or not
## valid is kept, earned without a date.
static func from_dict(data: Variant) -> Trophies:
	var trophies: Trophies = Trophies.new()
	if typeof(data) != TYPE_DICTIONARY:
		return trophies
	var earned_value: Variant = (data as Dictionary).get("earned")
	if typeof(earned_value) != TYPE_DICTIONARY:
		return trophies
	var earned: Dictionary = earned_value
	for key: Variant in earned:
		if typeof(key) != TYPE_STRING:
			continue
		var id: StringName = StringName(String(key))
		if not IDS.has(id):
			continue
		var date_value: Variant = earned[key]
		var date: String = ""
		if typeof(date_value) == TYPE_STRING and CalDate.is_valid(date_value):
			date = date_value
		trophies.award(id, date)
	return trophies
