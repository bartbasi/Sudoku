extends "res://tests/unit_test.gd"
## SaveTransaction: several files commit together or not at all.

const Fx := preload("res://tests/save/save_fixtures.gd")


func _files() -> Dictionary:
	return {"stats.json": {"n": "1"}, "scores.json": {"n": "2"}}


func test_a_whole_run_replaces_the_files_and_leaves_nothing_behind() -> void:
	var dir: String = Fx.fresh_dir("tx_whole")
	SaveStore.write(dir.path_join("stats.json"), {"n": "0"}, SaveStore.MAX_BYTES_OTHER)
	assert_eq(SaveTransaction.run(dir, _files(), SaveStore.MAX_BYTES_OTHER), SaveTransaction.DONE)
	assert_eq(SaveStore.read(dir.path_join("stats.json"), SaveStore.MAX_BYTES_OTHER), {"n": "1"})
	assert_eq(SaveStore.read(dir.path_join("scores.json"), SaveStore.MAX_BYTES_OTHER), {"n": "2"})
	assert_eq(DirAccess.get_files_at(dir).size(), 2)
	Fx.wipe(dir)


func test_every_stop_point_recovers_to_old_or_new() -> void:
	# Two staged files, the marker, two renames, the marker delete: 6 steps.
	for stop: int in range(0, 8):
		var dir: String = Fx.fresh_dir("tx_stop")
		SaveStore.write(dir.path_join("stats.json"), {"n": "0"}, SaveStore.MAX_BYTES_OTHER)
		SaveStore.write(dir.path_join("scores.json"), {"n": "0"}, SaveStore.MAX_BYTES_OTHER)
		SaveTransaction.run(dir, _files(), SaveStore.MAX_BYTES_OTHER, stop)
		SaveTransaction.recover(dir)
		SaveTransaction.recover(dir)
		var stats: Variant = SaveStore.read(dir.path_join("stats.json"), SaveStore.MAX_BYTES_OTHER)
		var scores: Variant = SaveStore.read(dir.path_join("scores.json"), SaveStore.MAX_BYTES_OTHER)
		var new_state: bool = stats == {"n": "1"} and scores == {"n": "2"}
		var old_state: bool = stats == {"n": "0"} and scores == {"n": "0"}
		assert_true(new_state or old_state, "stop %d gives old or new, not a mix" % stop)
		assert_eq(new_state, stop >= 3, "stop %d: the marker (step 3) is the commit point" % stop)
		assert_eq(DirAccess.get_files_at(dir).size(), 2, "stop %d leaves only the two files" % stop)
		Fx.wipe(dir)


func test_a_damaged_marker_commits_nothing() -> void:
	var dir: String = Fx.fresh_dir("tx_bad_marker")
	SaveStore.write(dir.path_join("stats.json"), {"n": "0"}, SaveStore.MAX_BYTES_OTHER)
	SaveStore.write(SaveTransaction.staged_path(dir, "stats.json"), {"n": "1"}, SaveStore.MAX_BYTES_OTHER)
	Fx.write_text(dir.path_join(SaveTransaction.MARKER_FILE), "{\"format\": 1, \"da")
	SaveTransaction.recover(dir)
	assert_eq(SaveStore.read(dir.path_join("stats.json"), SaveStore.MAX_BYTES_OTHER), {"n": "0"})
	assert_false(FileAccess.file_exists(SaveTransaction.staged_path(dir, "stats.json")))
	Fx.wipe(dir)


func test_a_marker_naming_other_files_is_ignored_for_them() -> void:
	var dir: String = Fx.fresh_dir("tx_hostile_marker")
	SaveStore.write(dir.path_join("settings.json"), {"n": "0"}, SaveStore.MAX_BYTES_OTHER)
	SaveStore.write(dir.path_join("pending_settings.json"), {"n": "9"}, SaveStore.MAX_BYTES_OTHER)
	SaveStore.write(dir.path_join(SaveTransaction.MARKER_FILE), {"files": ["settings.json", "../x.json", 5, null]}, SaveStore.MAX_BYTES_OTHER)
	SaveTransaction.recover(dir)
	assert_eq(SaveStore.read(dir.path_join("settings.json"), SaveStore.MAX_BYTES_OTHER), {"n": "0"}, "only the four named files can be replaced")
	SaveStore.write(dir.path_join(SaveTransaction.MARKER_FILE), {"files": "stats.json"}, SaveStore.MAX_BYTES_OTHER)
	SaveTransaction.recover(dir)
	assert_false(FileAccess.file_exists(dir.path_join(SaveTransaction.MARKER_FILE)))
	Fx.wipe(dir)


func test_an_oversized_file_is_left_out_and_the_rest_commits() -> void:
	var dir: String = Fx.fresh_dir("tx_big")
	SaveStore.write(dir.path_join("scores.json"), {"n": "0"}, SaveStore.MAX_BYTES_OTHER)
	var files: Dictionary = {"stats.json": {"n": "1"}, "scores.json": {"big": "x".repeat(300)}}
	assert_eq(SaveTransaction.run(dir, files, 100), SaveTransaction.DONE)
	assert_eq(SaveStore.read(dir.path_join("stats.json"), 100), {"n": "1"})
	assert_eq(SaveStore.read(dir.path_join("scores.json"), SaveStore.MAX_BYTES_OTHER), {"n": "0"}, "the older file stays")
	assert_eq(SaveTransaction.run(dir, {"scores.json": {"big": "x".repeat(300)}}, 100), SaveTransaction.FAILED)
	Fx.wipe(dir)
