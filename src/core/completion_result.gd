class_name CompletionResult
extends RefCounted
## What the completion screen shows (GDD 12). App fills it.

var level: int = 0
var seconds: int = 0
var points_after_hints: int = 0
var time_bonus: int = 0
var final_score: int = 0
var hints_used: int = 0
## Stats.NEW_BEST_* bits.
var new_best: int = 0
## Place 1 to 10 on the level's scoreboard list, 0 when it did not make it.
var rank: int = 0
## Scoreboard.total_score() after this puzzle.
var total_score: int = 0
## Set for a daily puzzle, "" otherwise.
var daily_date: String = ""
## DailyLog.current_streak(today) after this puzzle, for a daily puzzle.
var streak: int = 0
## For a daily puzzle: the date was not done before.
var first_solve_of_day: bool = false
## Trophies earned by this completion, in Trophies.IDS order.
var new_trophies: Array[StringName] = []
