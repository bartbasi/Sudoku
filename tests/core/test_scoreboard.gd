extends "res://tests/unit_test.gd"
## ScoreEntry and Scoreboard (ARCHITECTURE 17.2, GDD 17).


func _entry(score: int, seconds: int, level: int = Levels.EASY, date: String = "2026-12-02", daily: bool = false, hints: int = 0) -> ScoreEntry:
	var e: ScoreEntry = ScoreEntry.new()
	e.score = score
	e.level = level
	e.seconds = seconds
	e.hints = hints
	e.date = date
	e.daily = daily
	return e


func _json(value: Variant) -> Variant:
	return JSON.parse_string(JSON.stringify(value))


func test_order_score_then_time_then_earlier() -> void:
	var board: Scoreboard = Scoreboard.new()
	assert_eq(board.add(_entry(150, 300)), 1)
	assert_eq(board.add(_entry(180, 400)), 1, "higher score goes first")
	assert_eq(board.add(_entry(150, 250)), 2, "same score, shorter time goes first")
	var tie: ScoreEntry = _entry(150, 250, Levels.EASY, "2026-12-03")
	assert_eq(board.add(tie), 3, "a full tie stays below the earlier entry")
	var list: Array[ScoreEntry] = board.top(Levels.EASY)
	assert_eq(list.size(), 4)
	assert_eq(list[0].score, 180)
	assert_eq(list[1].seconds, 250)
	assert_eq(list[1].date, "2026-12-02")
	assert_eq(list[2].date, "2026-12-03")
	assert_eq(list[3].seconds, 300)


func test_cut_at_ten_and_total() -> void:
	var board: Scoreboard = Scoreboard.new()
	for i: int in 10:
		assert_eq(board.add(_entry(100 + i, 100)), 1)
	assert_eq(board.top(Levels.EASY).size(), 10)
	assert_eq(board.add(_entry(50, 100)), 0, "too low for the list")
	assert_eq(board.add(_entry(100, 100)), 0, "ties the tenth, earlier stays")
	assert_eq(board.add(_entry(200, 100)), 1)
	assert_eq(board.top(Levels.EASY).size(), 10)
	var lowest: ScoreEntry = board.top(Levels.EASY)[9]
	assert_eq(lowest.score, 101, "the old tenth fell off")
	var expected: int = 50 + 100 + 200
	for i: int in 10:
		expected += 100 + i
	assert_eq(board.total_score(), expected, "every add counts, even one that missed the list")
	assert_eq(board.entry_count(), 10)


func test_levels_and_overall() -> void:
	var board: Scoreboard = Scoreboard.new()
	board.add(_entry(90, 100, Levels.BEGINNER))
	board.add(_entry(900, 100, Levels.EXPERT))
	board.add(_entry(300, 100, Levels.MEDIUM))
	board.add(_entry(300, 100, Levels.HARD))
	assert_eq(board.top(Levels.BEGINNER).size(), 1)
	assert_eq(board.top(Levels.EASY).size(), 0)
	assert_eq(board.top(-1).size(), 0)
	assert_eq(board.top(5).size(), 0)
	var all: Array[ScoreEntry] = board.top_overall()
	assert_eq(all.size(), 4)
	assert_eq(all[0].score, 900)
	assert_eq(all[1].level, Levels.MEDIUM, "the tie across levels: added earlier first")
	assert_eq(all[2].level, Levels.HARD)
	assert_eq(all[3].score, 90)


func test_overall_cut_at_ten() -> void:
	var board: Scoreboard = Scoreboard.new()
	for level: int in Levels.COUNT:
		for i: int in 5:
			board.add(_entry(10 * (level + 1) + i, 100, level))
	assert_eq(board.entry_count(), 25)
	var all: Array[ScoreEntry] = board.top_overall()
	assert_eq(all.size(), 10)
	assert_eq(all[0].score, 54)
	for i: int in 9:
		assert_true(all[i].score >= all[i + 1].score)


func test_add_ignores_invalid_entries() -> void:
	var board: Scoreboard = Scoreboard.new()
	assert_eq(board.add(null), 0)
	assert_eq(board.add(_entry(-5, 10)), 0)
	assert_eq(board.add(_entry(201, 10, Levels.BEGINNER)), 0, "above twice the level's points")
	assert_eq(board.add(_entry(10, 10, 9)), 0)
	assert_eq(board.add(_entry(10, 10, Levels.EASY, "2026-13-40")), 0)
	assert_eq(board.total_score(), 0)
	assert_eq(board.entry_count(), 0)


func test_add_keeps_its_own_copy() -> void:
	var board: Scoreboard = Scoreboard.new()
	var e: ScoreEntry = _entry(100, 100)
	board.add(e)
	e.score = 999
	assert_eq(board.top(Levels.EASY)[0].score, 100)


func test_entry_without_a_date_is_fine() -> void:
	var board: Scoreboard = Scoreboard.new()
	assert_eq(board.add(_entry(100, 100, Levels.EASY, "")), 1)


func test_reset() -> void:
	var board: Scoreboard = Scoreboard.new()
	board.add(_entry(100, 100))
	board.reset()
	assert_eq(board.total_score(), 0)
	assert_eq(board.entry_count(), 0)
	assert_eq(board.top_overall().size(), 0)
	assert_eq(board.add(_entry(100, 100)), 1)


func test_round_trip() -> void:
	var board: Scoreboard = Scoreboard.new()
	board.add(_entry(150, 300, Levels.EASY, "2026-12-02", true, 1))
	board.add(_entry(150, 300, Levels.HARD, "2026-12-03"))
	board.add(_entry(150, 300, Levels.EASY, ""))
	board.add(_entry(10, 5, Levels.BEGINNER))
	for i: int in 12:
		board.add(_entry(60 + i, 100, Levels.MEDIUM))
	var loaded: Scoreboard = Scoreboard.from_dict(_json(board.to_dict()))
	assert_eq(loaded.total_score(), board.total_score())
	assert_eq(loaded.entry_count(), board.entry_count())
	for level: int in Levels.COUNT:
		var a: Array[ScoreEntry] = board.top(level)
		var b: Array[ScoreEntry] = loaded.top(level)
		assert_eq(a.size(), b.size())
		for i: int in a.size():
			assert_eq(a[i].to_dict(), b[i].to_dict())
	var all_a: Array[ScoreEntry] = board.top_overall()
	var all_b: Array[ScoreEntry] = loaded.top_overall()
	for i: int in all_a.size():
		assert_eq(all_a[i].to_dict(), all_b[i].to_dict(), "overall order survives, ties included")
	assert_true(loaded.top(Levels.EASY)[0].daily)
	assert_eq(loaded.top(Levels.EASY)[0].hints, 1)


func test_from_dict_junk_is_an_empty_board() -> void:
	for junk: Variant in [null, 5, "x", [], {}, {"entries": "x"}, {"total": "x", "entries": null}]:
		var board: Scoreboard = Scoreboard.from_dict(junk)
		assert_true(board != null)
		assert_eq(board.total_score(), 0)
		assert_eq(board.entry_count(), 0)


func test_entry_from_dict_rejects() -> void:
	var good: Dictionary = {"s": 100, "l": 1, "t": 60, "h": 0, "d": "2026-12-02", "y": 0}
	assert_true(ScoreEntry.from_dict(good) != null)
	assert_true(ScoreEntry.from_dict(_json(good)) != null, "floats without fraction are fine")
	var cases: Array[Dictionary] = [
		{"s": "100"}, {"s": -1}, {"s": 100.5}, {"s": 401}, {"l": 5}, {"l": -1}, {"l": "1"}, {"l": 1.5},
		{"t": -1}, {"t": 1000000001}, {"t": 1.5}, {"t": null}, {"h": 6}, {"h": -1}, {"h": true},
		{"d": 20261202}, {"d": "2026-1-5"}, {"d": null}, {"y": 2}, {"y": true}, {"y": "1"},
	]
	for change: Dictionary in cases:
		var bad: Dictionary = good.duplicate()
		for key: Variant in change:
			bad[key] = change[key]
		assert_eq(ScoreEntry.from_dict(bad), null, str(change))
	for key: String in ["s", "l", "t", "h", "d", "y"]:
		var missing: Dictionary = good.duplicate()
		missing.erase(key)
		assert_eq(ScoreEntry.from_dict(missing), null, "missing " + key)
	assert_eq(ScoreEntry.from_dict(null), null)
	assert_eq(ScoreEntry.from_dict([]), null)
	var ceiling: Dictionary = {"s": 2000, "l": 4, "t": 0, "h": 5, "d": "", "y": 1}
	assert_true(ScoreEntry.from_dict(ceiling) != null, "twice the points is allowed")
	ceiling["s"] = 2001
	assert_eq(ScoreEntry.from_dict(ceiling), null)


func test_from_dict_drops_bad_entries_and_sorts() -> void:
	var data: Dictionary = {
		"total": 0,
		"entries": [
			{"s": 100, "l": 1, "t": 90, "h": 0, "d": "", "y": 0},
			{"s": -4, "l": 1, "t": 90, "h": 0, "d": "", "y": 0},
			"junk",
			{"s": 300, "l": 1, "t": 90, "h": 0, "d": "", "y": 0},
			{"s": 100, "l": 1, "t": 60, "h": 0, "d": "", "y": 0},
		],
	}
	var board: Scoreboard = Scoreboard.from_dict(data)
	var list: Array[ScoreEntry] = board.top(Levels.EASY)
	assert_eq(list.size(), 3)
	assert_eq(list[0].score, 300)
	assert_eq(list[1].seconds, 60)
	assert_eq(list[2].seconds, 90)
	assert_eq(board.total_score(), 500, "a total below the sum is raised to it")


func test_from_dict_too_many_entries_cut_to_ten() -> void:
	var items: Array = []
	for i: int in 30:
		items.append({"s": 10 + i, "l": 2, "t": 5, "h": 0, "d": "", "y": 0})
	var board: Scoreboard = Scoreboard.from_dict({"total": 0, "entries": items})
	var list: Array[ScoreEntry] = board.top(Levels.MEDIUM)
	assert_eq(list.size(), 10)
	assert_eq(list[0].score, 39)
	assert_eq(list[9].score, 30)
	var many: Array = []
	for i: int in 5000:
		many.append({"s": 10, "l": 0, "t": 5, "h": 0, "d": "", "y": 0})
	assert_eq(Scoreboard.from_dict({"entries": many}).entry_count(), 10)


func test_from_dict_total_rules() -> void:
	var one: Array = [{"s": 100, "l": 1, "t": 5, "h": 0, "d": "", "y": 0}]
	assert_eq(Scoreboard.from_dict({"total": 5000, "entries": one}).total_score(), 5000, "a larger total is kept")
	assert_eq(Scoreboard.from_dict({"total": -5, "entries": one}).total_score(), 100)
	assert_eq(Scoreboard.from_dict({"total": 12.5, "entries": one}).total_score(), 100)
	assert_eq(Scoreboard.from_dict({"total": "9", "entries": one}).total_score(), 100)
	assert_eq(Scoreboard.from_dict({"total": 1e300, "entries": one}).total_score(), 100)
	assert_eq(Scoreboard.from_dict({"total": 5000.0}).total_score(), 5000)


func test_total_is_capped() -> void:
	var data: Dictionary = {"total": _max_exact(), "entries": []}
	var board: Scoreboard = Scoreboard.from_dict(data)
	assert_eq(board.total_score(), _max_exact())
	board.add(_entry(100, 5))
	assert_eq(board.total_score(), _max_exact())


func _max_exact() -> int:
	return 9007199254740991


func test_saved_form_is_small() -> void:
	var board: Scoreboard = Scoreboard.new()
	for level: int in Levels.COUNT:
		for i: int in 10:
			board.add(_entry(Scoring.points(level) + i, 1000 + i, level, "2026-12-02", true, 2))
	assert_true(JSON.stringify(board.to_dict()).length() < 6000)
