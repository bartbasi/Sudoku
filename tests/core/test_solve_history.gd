extends "res://tests/unit_test.gd"
## SolveHistory: the last 20 times of each level (GDD 30, AT-154).


func _json(value: Variant) -> Variant:
	return JSON.parse_string(JSON.stringify(value))


func test_empty() -> void:
	var history: SolveHistory = SolveHistory.new()
	for level: int in Levels.COUNT:
		assert_eq(history.times(level).size(), 0)
	assert_eq(history.times(9).size(), 0)
	assert_eq(history.times(-1).size(), 0)
	var dict: Dictionary = history.to_dict()
	assert_eq((dict["levels"] as Array).size(), 5)


func test_keeps_the_last_twenty_oldest_first() -> void:
	# AT-154: 25 Easy times 1000, 999, ... 976. The first five are dropped.
	var history: SolveHistory = SolveHistory.new()
	for i: int in 25:
		history.add(Levels.EASY, 1000 - i)
	var easy: PackedInt32Array = history.times(Levels.EASY)
	assert_eq(easy.size(), 20)
	assert_eq(easy[0], 995)
	assert_eq(easy[1], 994)
	assert_eq(easy[19], 976)
	history.add(Levels.BEGINNER, 300)
	assert_eq(history.times(Levels.BEGINNER), PackedInt32Array([300]))
	assert_eq(history.times(Levels.EASY).size(), 20, "another level changes nothing here")
	assert_eq(history.times(Levels.MEDIUM).size(), 0)


func test_the_21st_drops_the_oldest() -> void:
	var history: SolveHistory = SolveHistory.new()
	for i: int in 20:
		history.add(Levels.HARD, i + 1)
	assert_eq(history.times(Levels.HARD)[0], 1)
	history.add(Levels.HARD, 500)
	var hard: PackedInt32Array = history.times(Levels.HARD)
	assert_eq(hard.size(), SolveHistory.PER_LEVEL)
	assert_eq(hard[0], 2)
	assert_eq(hard[19], 500)


func test_ignored_and_held_values() -> void:
	var history: SolveHistory = SolveHistory.new()
	history.add(5, 100)
	history.add(-1, 100)
	history.add(99, 100)
	for level: int in Levels.COUNT:
		assert_eq(history.times(level).size(), 0)
	history.add(Levels.EASY, -30)
	history.add(Levels.EASY, 5000000000)
	assert_eq(history.times(Levels.EASY), PackedInt32Array([0, ScoreEntry.MAX_SECONDS]))


func test_times_is_a_copy() -> void:
	var history: SolveHistory = SolveHistory.new()
	history.add(Levels.EASY, 100)
	var copy: PackedInt32Array = history.times(Levels.EASY)
	copy.append(7)
	copy[0] = 1
	assert_eq(history.times(Levels.EASY), PackedInt32Array([100]))


func test_clear() -> void:
	var history: SolveHistory = SolveHistory.new()
	for level: int in Levels.COUNT:
		history.add(level, 100 + level)
	history.clear()
	for level: int in Levels.COUNT:
		assert_eq(history.times(level).size(), 0)
	history.add(Levels.EASY, 5)
	assert_eq(history.times(Levels.EASY), PackedInt32Array([5]), "usable after clear")


func test_round_trip_and_size() -> void:
	var history: SolveHistory = SolveHistory.new()
	for level: int in Levels.COUNT:
		for i: int in 25:
			history.add(level, 99999 + i * 1000)
	var text: String = JSON.stringify(history.to_dict())
	assert_true(text.length() < 1500, "about 1 KB, got %d" % text.length())
	var loaded: SolveHistory = SolveHistory.from_dict(_json(history.to_dict()))
	for level: int in Levels.COUNT:
		assert_eq(loaded.times(level), history.times(level))
	assert_eq(loaded.to_dict(), history.to_dict())


func test_damaged_file() -> void:
	# AT-154: 25 times, a negative time, and a level that is not one of the five.
	var many: Array = []
	for i: int in 25:
		many.append(1000 - i)
	var data: Dictionary = {"levels": [many, [-5, 30, "x", 2.5, null, 40.0, 1.0e12, [1]], [], [], []]}
	var loaded: SolveHistory = SolveHistory.from_dict(_json(data))
	var first: PackedInt32Array = loaded.times(0)
	assert_eq(first.size(), 20)
	assert_eq(first[0], 995)
	assert_eq(first[19], 976)
	assert_eq(loaded.times(1), PackedInt32Array([30, 40]), "invalid values are dropped, valid kept")
	# Invalid values do not take a slot of the 20.
	var mixed: Array = []
	for i: int in 30:
		mixed.append(i + 1)
		mixed.append(-1)
	var cut: SolveHistory = SolveHistory.from_dict({"levels": [mixed, [], [], [], []]})
	var kept: PackedInt32Array = cut.times(0)
	assert_eq(kept.size(), 20)
	assert_eq(kept[0], 11)
	assert_eq(kept[19], 30)
	# A level 9 (six lists, or a list that is not a list) empties the whole file.
	assert_eq(SolveHistory.from_dict({"levels": [many, [], [], [], [], many]}).times(0).size(), 0)
	assert_eq(SolveHistory.from_dict({"levels": [many, [], [], [], "x"]}).times(0).size(), 0)
	assert_eq(SolveHistory.from_dict({"levels": [many, [], [], []]}).times(0).size(), 0)


func test_junk_never_crashes() -> void:
	for junk: Variant in [null, 5, "x", [], {}, {"levels": 3}, {"levels": {}}, {"levels": null}, {"history": []}, true]:
		var loaded: SolveHistory = SolveHistory.from_dict(junk)
		assert_ne(loaded, null)
		for level: int in Levels.COUNT:
			assert_eq(loaded.times(level).size(), 0)
	# A huge damaged list is cut without trouble.
	var huge: Array = []
	for i: int in 50000:
		huge.append(i)
	var loaded_huge: SolveHistory = SolveHistory.from_dict({"levels": [huge, [], [], [], []]})
	assert_eq(loaded_huge.times(0).size(), 20)
	assert_eq(loaded_huge.times(0)[19], 49999)


func test_the_same_daily_twice_is_two_entries() -> void:
	# AT-154: a replayed daily counts again, as in Completed and the Top 10.
	var history: SolveHistory = SolveHistory.new()
	history.add(Levels.HARD, 600)
	history.add(Levels.HARD, 600)
	assert_eq(history.times(Levels.HARD), PackedInt32Array([600, 600]))
