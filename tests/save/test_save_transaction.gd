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
	assert_eq(SaveStore.read(dir.path_join("settings.json"), SaveStore.MAX_BYTES_OTHER), {"n": "0"}, "only the six named files can be replaced")
	SaveStore.write(dir.path_join(SaveTransaction.MARKER_FILE), {"files": "stats.json"}, SaveStore.MAX_BYTES_OTHER)
	SaveTransaction.recover(dir)
	assert_false(FileAccess.file_exists(dir.path_join(SaveTransaction.MARKER_FILE)))
	Fx.wipe(dir)


func test_an_oversized_file_is_left_out_and_the_rest_commits() -> void:
	var dir: String = Fx.fresh_dir("tx_big")
	SaveStore.write(dir.path_join("scores.json"), {"n": "0"}, SaveStore.MAX_BYTES_OTHER)
	var files: Dictionary = {"stats.json": {"n": "1"}, "scores.json": {"big": "x".repeat(300)}}
	var written: Array[String] = []
	assert_eq(SaveTransaction.run(dir, files, 100, -1, written), SaveTransaction.DONE)
	assert_eq(written, ["stats.json"] as Array[String], "only the file that was written is reported")
	assert_eq(SaveStore.read(dir.path_join("stats.json"), 100), {"n": "1"})
	assert_eq(SaveStore.read(dir.path_join("scores.json"), SaveStore.MAX_BYTES_OTHER), {"n": "0"}, "the older file stays")
	assert_eq(SaveTransaction.run(dir, {"scores.json": {"big": "x".repeat(300)}}, 100), SaveTransaction.FAILED)
	Fx.wipe(dir)


func _names_in(dir: String) -> Array:
	var names: Array = Array(DirAccess.get_files_at(dir))
	names.sort()
	return names


func test_a_failed_rename_in_run_leaves_no_staged_file_and_the_fallback_is_the_truth() -> void:
	var dir: String = Fx.fresh_dir("tx_run_fail")
	SaveStore.write(dir.path_join("scores.json"), {"n": "0"}, SaveStore.MAX_BYTES_OTHER)
	# A folder named stats.json makes that one rename fail.
	DirAccess.make_dir_absolute(dir.path_join("stats.json"))
	var files: Dictionary = {"stats.json": {"n": "1"}, "scores.json": {"n": "2"}}
	assert_eq(SaveTransaction.run(dir, files, SaveStore.MAX_BYTES_OTHER), SaveTransaction.FAILED)
	assert_false(FileAccess.file_exists(dir.path_join(SaveTransaction.MARKER_FILE)), "no marker")
	for file_name: String in SaveTransaction.FILES:
		assert_false(FileAccess.file_exists(SaveTransaction.staged_path(dir, file_name)), "no staged " + file_name)
	# The caller writes everything itself. The folder is cleared so its write works.
	DirAccess.remove_absolute(dir.path_join("stats.json"))
	for file_name: String in files:
		SaveStore.write(dir.path_join(file_name), files[file_name] as Dictionary, SaveStore.MAX_BYTES_OTHER)
	var before: Array = _names_in(dir)
	SaveTransaction.recover(dir)
	SaveTransaction.recover(dir)
	assert_eq(_names_in(dir), before, "a following start changes nothing")
	assert_eq(SaveStore.read(dir.path_join("stats.json"), SaveStore.MAX_BYTES_OTHER), {"n": "1"})
	assert_eq(SaveStore.read(dir.path_join("scores.json"), SaveStore.MAX_BYTES_OTHER), {"n": "2"})
	assert_eq(before.size(), 2)
	Fx.wipe(dir)


func test_a_failed_rename_in_recover_is_given_up_and_the_rest_finishes() -> void:
	var dir: String = Fx.fresh_dir("tx_recover_fail")
	SaveStore.write(dir.path_join("scores.json"), {"n": "0"}, SaveStore.MAX_BYTES_OTHER)
	DirAccess.make_dir_absolute(dir.path_join("stats.json"))
	SaveStore.write(SaveTransaction.staged_path(dir, "stats.json"), {"n": "1"}, SaveStore.MAX_BYTES_OTHER)
	SaveStore.write(SaveTransaction.staged_path(dir, "scores.json"), {"n": "2"}, SaveStore.MAX_BYTES_OTHER)
	SaveStore.write(dir.path_join(SaveTransaction.MARKER_FILE), {"files": ["stats.json", "scores.json"]}, SaveStore.MAX_BYTES_OTHER)
	SaveTransaction.recover(dir)
	assert_eq(SaveStore.read(dir.path_join("scores.json"), SaveStore.MAX_BYTES_OTHER), {"n": "2"}, "the other file is finished")
	assert_eq(_names_in(dir), ["scores.json"], "no marker or staged file remains")
	SaveTransaction.recover(dir)
	assert_eq(_names_in(dir), ["scores.json"], "a second start is clean")
	assert_eq(SaveStore.read(dir.path_join("scores.json"), SaveStore.MAX_BYTES_OTHER), {"n": "2"})
	DirAccess.remove_absolute(dir.path_join("stats.json"))
	Fx.wipe(dir)


func _six() -> Dictionary:
	return {
		"stats.json": {"n": "1"}, "scores.json": {"n": "2"}, "daily.json": {"n": "3"},
		"trophies.json": {"n": "4"}, "career.json": {"n": "5"}, "history.json": {"n": "6"},
	}


func test_career_and_history_are_committed_with_the_other_four() -> void:
	var dir: String = Fx.fresh_dir("tx_six")
	assert_eq(SaveTransaction.run(dir, _six(), SaveStore.MAX_BYTES_OTHER), SaveTransaction.DONE)
	for file_name: String in _six():
		assert_eq(SaveStore.read(dir.path_join(file_name), SaveStore.MAX_BYTES_OTHER), _six()[file_name], file_name)
	assert_eq(DirAccess.get_files_at(dir).size(), 6, "no marker or staged file left")
	Fx.wipe(dir)


func test_every_stop_point_of_six_files_recovers_to_old_or_new() -> void:
	# Six staged files, the marker, six renames, the marker delete: 14 steps.
	for stop: int in range(0, 16):
		var dir: String = Fx.fresh_dir("tx_six_stop")
		var old: Dictionary = {}
		for file_name: String in _six():
			old[file_name] = {"n": "0"}
			SaveStore.write(dir.path_join(file_name), old[file_name] as Dictionary, SaveStore.MAX_BYTES_OTHER)
		SaveTransaction.run(dir, _six(), SaveStore.MAX_BYTES_OTHER, stop)
		SaveTransaction.recover(dir)
		SaveTransaction.recover(dir)
		var new_count: int = 0
		var old_count: int = 0
		for file_name: String in _six():
			var now: Variant = SaveStore.read(dir.path_join(file_name), SaveStore.MAX_BYTES_OTHER)
			if now == _six()[file_name]:
				new_count += 1
			elif now == old[file_name]:
				old_count += 1
		assert_true(new_count == 6 or old_count == 6, "stop %d: all six new or all six old (%d new, %d old)" % [stop, new_count, old_count])
		assert_eq(new_count == 6, stop >= 7, "stop %d: the marker (step 7) is the commit point" % stop)
		assert_eq(DirAccess.get_files_at(dir).size(), 6, "stop %d leaves only the six files" % stop)
		Fx.wipe(dir)


func test_a_marker_may_name_career_and_history_but_nothing_else_new() -> void:
	var dir: String = Fx.fresh_dir("tx_names")
	SaveStore.write(dir.path_join("career.json"), {"n": "0"}, SaveStore.MAX_BYTES_OTHER)
	SaveStore.write(SaveTransaction.staged_path(dir, "career.json"), {"n": "9"}, SaveStore.MAX_BYTES_OTHER)
	SaveStore.write(SaveTransaction.staged_path(dir, "puzzle.json"), {"n": "x"}, SaveStore.MAX_BYTES_OTHER)
	SaveStore.write(dir.path_join(SaveTransaction.MARKER_FILE), {"files": ["career.json", "puzzle.json"]}, SaveStore.MAX_BYTES_OTHER)
	SaveTransaction.recover(dir)
	assert_eq(SaveStore.read(dir.path_join("career.json"), SaveStore.MAX_BYTES_OTHER), {"n": "9"})
	assert_false(FileAccess.file_exists(dir.path_join("puzzle.json")), "puzzle.json can never be put in place by a marker")
	Fx.wipe(dir)
