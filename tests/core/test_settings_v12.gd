extends "res://tests/unit_test.gd"
## Settings for 1.2: strict_mode and show_timer (GDD 25.1, 26; AT-140, AT-142,
## AT-159 core parts).


func _json(value: Variant) -> Variant:
	return JSON.parse_string(JSON.stringify(value))


func test_defaults() -> void:
	var settings: Settings = Settings.new()
	assert_false(settings.strict_mode, "Strict mode is off at first")
	assert_true(settings.show_timer, "Show timer is on at first")
	var dict: Dictionary = settings.to_dict()
	assert_eq(dict["strict_mode"], false)
	assert_eq(dict["show_timer"], true)


func test_round_trip() -> void:
	var settings: Settings = Settings.new()
	settings.strict_mode = true
	settings.show_timer = false
	settings.sound = false
	settings.auto_cross = true
	settings.last_level = Levels.HARD
	var loaded: Settings = Settings.from_dict(_json(settings.to_dict()))
	assert_true(loaded.strict_mode)
	assert_false(loaded.show_timer)
	assert_false(loaded.sound)
	assert_true(loaded.auto_cross)
	assert_eq(loaded.last_level, Levels.HARD)
	assert_eq(loaded.to_dict(), settings.to_dict())


func test_a_1_1_file_has_neither_key() -> void:
	var old: Dictionary = {
		"sound": false, "skin_id": "pop_dark", "auto_cross": true, "first_launch_answered": true,
		"last_level": 3, "show_candidates": false, "faint_candidates": true,
	}
	var loaded: Settings = Settings.from_dict(_json(old))
	assert_false(loaded.strict_mode)
	assert_true(loaded.show_timer)
	assert_false(loaded.sound, "the other settings load as saved")
	assert_eq(loaded.skin_id, &"pop_dark")
	assert_true(loaded.auto_cross)
	assert_eq(loaded.last_level, Levels.HARD)
	assert_false(loaded.show_candidates)
	assert_true(loaded.faint_candidates)


func test_wrong_types_take_the_default() -> void:
	for bad: Variant in ["true", "false", [], {}, 1, 0, 1.0, null]:
		var loaded: Settings = Settings.from_dict({"strict_mode": bad, "show_timer": bad, "sound": false})
		assert_false(loaded.strict_mode, "strict_mode %s" % str(bad))
		assert_true(loaded.show_timer, "show_timer %s" % str(bad))
		assert_false(loaded.sound, "the others still load")
	# A good false next to a damaged other value still loads.
	var mixed: Settings = Settings.from_dict({"strict_mode": true, "show_timer": "no"})
	assert_true(mixed.strict_mode)
	assert_true(mixed.show_timer)
