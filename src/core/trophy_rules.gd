class_name TrophyRules
extends RefCounted
## Which trophies hold right now (ARCHITECTURE 17.4). Pure: the caller awards
## the ones not yet earned.

## Graduate is lessons 1 to 5 only (GDD 22.1). The caller passes
## lessons.finished_among(1, 5) and lesson_count = GRADUATE_LESSONS, so lessons
## 6 to 8 can never give it. The streak trophies read DailyLog.best_streak(),
## which counts the streak saver.
const GRADUATE_LESSONS := 5


## Every trophy whose condition holds, in Trophies.IDS order. last is the
## puzzle just completed, or null (after a lesson, at startup); the trophies
## that depend on it are then not earned. A null stats or daily counts as
## empty. With lesson_count 0, graduate is not earned.
static func earned_now(stats: Stats, daily: DailyLog, lessons_finished: int, lesson_count: int, last: CompletionResult) -> Array[StringName]:
	var stats_now: Stats = stats if stats != null else Stats.new()
	var daily_now: DailyLog = daily if daily != null else DailyLog.new()
	var total: int = stats_now.total_completed()
	var best: int = daily_now.best_streak()
	var all_levels: bool = true
	for level: int in Levels.COUNT:
		if stats_now.completed_count(level) < 1:
			all_levels = false
	var met: Dictionary = {
		&"first_solve": total >= 1,
		&"solve_beginner": stats_now.completed_count(Levels.BEGINNER) >= 1,
		&"solve_easy": stats_now.completed_count(Levels.EASY) >= 1,
		&"solve_medium": stats_now.completed_count(Levels.MEDIUM) >= 1,
		&"solve_hard": stats_now.completed_count(Levels.HARD) >= 1,
		&"solve_expert": stats_now.completed_count(Levels.EXPERT) >= 1,
		&"all_levels": all_levels,
		&"no_hints": last != null and last.hints_used == 0,
		&"expert_no_hints": last != null and last.level == Levels.EXPERT and last.hints_used == 0,
		&"speedy": last != null and Levels.is_valid(last.level) and last.seconds * 2 <= Scoring.par_seconds(last.level),
		&"high_score": last != null and last.final_score >= 1000,
		&"solved_10": total >= 10,
		&"solved_50": total >= 50,
		&"solved_100": total >= 100,
		&"daily_first": daily_now.days_done() >= 1,
		&"streak_3": best >= 3,
		&"streak_7": best >= 7,
		&"streak_30": best >= 30,
		&"full_month": daily_now.has_full_month(),
		&"graduate": lesson_count > 0 and lessons_finished >= lesson_count,
	}
	var out: Array[StringName] = []
	for id: StringName in Trophies.IDS:
		if met[id]:
			out.append(id)
	return out
