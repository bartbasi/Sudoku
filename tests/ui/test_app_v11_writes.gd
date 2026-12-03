extends "res://tests/unit_test.gd"
## save_all writes scores.json, daily.json and trophies.json only when their
## content changed since they were written or loaded (QA 1.1 L5). A test
## deletes the files after a save to see what the next save writes back.

const Fx := preload("res://tests/save/save_fixtures.gd")
const TODAY: String = "2026-12-02"
const RECORDS: Array[String] = ["scores.json", "daily.json", "trophies.json"]


func _app(dir: String) -> AppService:
	var app: AppService = AppService.new()
	app.save_dir = dir
	app.use_thread = false
	app.date_source = func() -> String: return TODAY
	app.load_all()
	return app


func _remove_records(dir: String) -> void:
	for file_name: String in RECORDS:
		DirAccess.remove_absolute(dir.path_join(file_name))


func _present(dir: String) -> Array[String]:
	var out: Array[String] = []
	for file_name: String in RECORDS:
		if FileAccess.file_exists(dir.path_join(file_name)):
			out.append(file_name)
	return out


func test_a_pause_with_no_change_writes_none_of_the_three() -> void:
	var dir: String = Fx.fresh_dir("writes_idle")
	var app: AppService = _app(dir)
	app.save_all()
	assert_eq(_present(dir), RECORDS, "the first save writes the missing files")
	_remove_records(dir)
	app.save_all()
	app.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	assert_eq(_present(dir), [] as Array[String], "nothing changed, nothing written")
	app.free()
	# After a load of valid files the same holds.
	var first: AppService = _app(dir)
	first.save_all()
	first.free()
	var loaded: AppService = _app(dir)
	_remove_records(dir)
	loaded.save_all()
	assert_eq(_present(dir), [] as Array[String], "loaded and unchanged")
	loaded.free()
	Fx.wipe(dir)


func test_each_changed_store_is_written_alone() -> void:
	var dir: String = Fx.fresh_dir("writes_one")
	var app: AppService = _app(dir)
	app.save_all()
	_remove_records(dir)
	app.daily.record("2026-12-01", Levels.EASY, 90, 300, TODAY)
	app.save_all()
	assert_eq(_present(dir), ["daily.json"] as Array[String])
	_remove_records(dir)
	app.trophies.award(&"speedy", TODAY)
	app.save_all()
	assert_eq(_present(dir), ["trophies.json"] as Array[String])
	_remove_records(dir)
	var entry: ScoreEntry = ScoreEntry.new()
	entry.score = 100
	entry.level = Levels.EASY
	entry.seconds = 60
	entry.date = TODAY
	app.scoreboard.add(entry)
	app.save_all()
	assert_eq(_present(dir), ["scores.json"] as Array[String])
	# Written, so the next pause is quiet again.
	_remove_records(dir)
	app.save_all()
	assert_eq(_present(dir), [] as Array[String])
	app.free()
	Fx.wipe(dir)


func test_reset_stats_writes_the_scoreboard_once() -> void:
	var dir: String = Fx.fresh_dir("writes_reset")
	var app: AppService = _app(dir)
	var entry: ScoreEntry = ScoreEntry.new()
	entry.score = 100
	entry.level = Levels.EASY
	entry.seconds = 60
	entry.date = TODAY
	app.scoreboard.add(entry)
	app.save_all()
	app.reset_stats()
	var other: AppService = _app(dir)
	assert_eq(other.scoreboard.entry_count(), 0, "the cleared scoreboard is on disk")
	other.free()
	app.free()
	Fx.wipe(dir)


func test_a_completion_writes_each_store_that_changed() -> void:
	# An ordinary completion changes the scoreboard and the trophies, not the daily log.
	var dir: String = Fx.fresh_dir("writes_complete")
	var app: AppService = _app(dir)
	app.save_all()
	_remove_records(dir)
	app.start_new_puzzle(Levels.EASY)
	Fx.solve(app.session)
	app.on_puzzle_completed()
	assert_eq(_present(dir), ["scores.json", "trophies.json"] as Array[String])
	app.free()
	Fx.wipe(dir)
	# A daily completion changes all three.
	dir = Fx.fresh_dir("writes_complete_daily")
	app = _app(dir)
	app.save_all()
	_remove_records(dir)
	app.start_daily(TODAY, Levels.EASY)
	Fx.solve(app.session)
	app.on_puzzle_completed()
	assert_eq(_present(dir), RECORDS)
	# And the next pause is quiet.
	_remove_records(dir)
	app.save_all()
	assert_eq(_present(dir), [] as Array[String])
	app.free()
	Fx.wipe(dir)
