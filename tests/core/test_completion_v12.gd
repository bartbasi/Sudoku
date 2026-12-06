extends "res://tests/unit_test.gd"
## ActionResult and CompletionResult members for 1.2, and the completion
## numbers App builds from core (GDD 29, 30; AT-150 to AT-154 as they are
## core). App itself is tested in tests/ui.

const F := preload("res://tests/core/core_fixtures.gd")


func test_action_result_defaults() -> void:
	var r: ActionResult = ActionResult.new()
	assert_eq(r.cell, -1)
	assert_false(r.mistake)
	assert_false(r.puzzle_over)
	assert_false(r.applied)
	# Nothing applied leaves the cell at -1 for every action.
	var s: GameSession = F.session_b(false)
	assert_eq(s.press_digit(5).cell, -1)
	assert_eq(s.erase().cell, -1)
	assert_eq(s.undo().cell, -1)
	assert_eq(s.redo().cell, -1)


func test_the_cell_of_every_action() -> void:
	var s: GameSession = F.session_b(false)
	var cell: int = F.rc(3, 3)
	assert_eq(F.place(s, cell, 4).cell, cell)
	assert_eq(F.cross(s, F.rc(2, 2), 4).cell, F.rc(2, 2))
	assert_eq(F.erase_at(s, cell).cell, cell)
	assert_eq(s.undo().cell, cell, "the step's cell for Undo")
	assert_eq(s.undo().cell, F.rc(2, 2))
	assert_eq(s.redo().cell, F.rc(2, 2), "and for Redo")


func test_completion_result_defaults() -> void:
	var r: CompletionResult = CompletionResult.new()
	assert_eq(r.stars, 0)
	assert_eq(r.rank_before, 0)
	assert_eq(r.rank_after, 0)
	assert_false(r.strict)
	assert_eq(r.mistakes, 0)
	assert_eq(r.code, "")
	assert_false(r.own)
	assert_eq(r.own_level, -1)
	# The 1.1 members keep their defaults.
	assert_eq(r.level, 0)
	assert_eq(r.final_score, 0)
	assert_eq(r.new_trophies.size(), 0)


## What App does for a session that counts, in the order of ARCHITECTURE 18.7,
## using only core. The numbers are those of AT-152.
func test_the_completion_numbers_as_app_builds_them() -> void:
	var career: Career = Career.new()
	var history: SolveHistory = SolveHistory.new()
	# Beginner in 3:30 with no hint: score 156, 3 stars, rookie still.
	var first: CompletionResult = CompletionResult.new()
	first.level = Levels.BEGINNER
	first.seconds = 210
	first.hints_used = 0
	first.final_score = Scoring.final_score(first.level, first.hints_used, first.seconds)
	assert_eq(first.final_score, 156)
	first.stars = Stars.for_result(first.level, first.seconds, first.hints_used)
	first.rank_before = career.rank()
	career.add(first.final_score, first.stars)
	first.rank_after = career.rank()
	history.add(first.level, first.seconds)
	assert_eq(first.stars, 3)
	assert_eq(first.rank_before, 0)
	assert_eq(first.rank_after, 0, "no Rank up line")
	assert_eq(career.rank_points(), 306)
	assert_eq(career.points_to_next(), 194)
	# Medium in 15:00 with one hint: 420 and 2 stars, a rank up to Apprentice.
	var second: CompletionResult = CompletionResult.new()
	second.level = Levels.MEDIUM
	second.seconds = 900
	second.hints_used = 1
	second.final_score = Scoring.final_score(second.level, second.hints_used, second.seconds)
	assert_eq(second.final_score, 420)
	second.stars = Stars.for_result(second.level, second.seconds, second.hints_used)
	second.rank_before = career.rank()
	career.add(second.final_score, second.stars)
	second.rank_after = career.rank()
	history.add(second.level, second.seconds)
	assert_eq(second.stars, 2)
	assert_true(second.rank_after > second.rank_before, "Rank up")
	assert_eq(Career.rank_title(second.rank_after), "Apprentice")
	assert_eq(career.rank_points(), 826)
	assert_eq(career.lifetime_stars(), 5)
	assert_eq(history.times(Levels.MEDIUM), PackedInt32Array([900]))


func test_a_session_gives_its_numbers_for_the_result() -> void:
	var solution: PackedInt32Array = F.solution_b()
	var a: int = F.rc(1, 1)
	var s: GameSession = F.session_with_holes([a], Levels.MEDIUM)
	s.add_time(600.0)
	s.select(a)
	s.press_digit(solution[a])
	assert_true(s.is_completed)
	assert_true(s.counts_for_records())
	assert_eq(s.final_score(), 400 + 200, "no hints, 600 s of 1200 s par")
	assert_eq(Stars.for_result(s.level, s.elapsed_seconds(), s.hints_bought), 3)
	assert_eq(Stars.for_daily(s.level, s.elapsed_seconds(), s.final_score()), 3)


func test_an_own_session_gives_nothing_to_record() -> void:
	var solution: PackedInt32Array = F.solution_b()
	var a: int = F.rc(1, 1)
	var givens: PackedInt32Array = solution.duplicate()
	givens[a] = 0
	var id: String = "c" + "".join(Array(givens).map(func(d: int) -> String: return str(d)))
	var s: GameSession = GameSession.create_own(id, Levels.EXPERT, givens, solution, false)
	s.add_time(5.0)
	s.select(a)
	s.press_digit(solution[a])
	assert_true(s.is_completed)
	assert_false(s.counts_for_records(), "App never reaches stats, scores, career, history or trophies")
	assert_eq(s.final_score(), 0)
	assert_eq(s.level_label(), "Expert")
	assert_eq(s.hints_bought, 0)
