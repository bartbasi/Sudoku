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
## Stars.for_result, 1 to 3. 0 for an own puzzle (GDD 29.1).
var stars: int = 0
## Career.rank() before this completion was added, and after. "Rank up" shows
## when rank_after is higher (GDD 29.7).
var rank_before: int = 0
var rank_after: int = 0
## The puzzle was strict, and its mistakes (GDD 25.6).
var strict: bool = false
var mistakes: int = 0
## PuzzleCode.encode(puzzle_id); "" for an own puzzle (GDD 28).
var code: String = ""
## Set for an own puzzle. Then level is -1, so nothing can index by it, and
## own_level is the grade 0 to 5 (GDD 27.5).
var own: bool = false
var own_level: int = -1
