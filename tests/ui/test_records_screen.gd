extends "res://tests/unit_test.gd"
## The Scores screen: tabs, the Top 10 list and its stepper, the total, the
## empty state and the Stats tab. Built with an AppService that is not an
## autoload, as tests/ui/test_screens.gd does.

const Fx := preload("res://tests/save/save_fixtures.gd")

var _dirs: Array[String] = []


func _setup() -> Array:
	var dir: String = Fx.fresh_dir("records")
	_dirs.append(dir)
	var app: AppService = AppService.new()
	app.save_dir = dir
	app.use_thread = false
	app.load_all()
	app.date_source = func() -> String: return "2026-12-02"
	app.settings.first_launch_answered = true
	var host: Control = Control.new()
	host.theme = ThemeFactory.build(app.current_skin())
	host.size = Vector2(360, 800)
	(Engine.get_main_loop() as SceneTree).root.add_child(host)
	app.attach_host(host)
	app.goto(AppService.MAIN_MENU)
	return [app, host]


func _teardown(parts: Array) -> void:
	var app: AppService = parts[0]
	var host: Control = parts[1]
	host.get_parent().remove_child(host)
	host.free()
	app.free()
	for dir: String in _dirs:
		Fx.wipe(dir)
	_dirs.clear()


func _open(app: AppService, payload: Variant = null) -> UiScreen:
	app.goto(AppService.RECORDS, payload)
	return app.current_screen_node() as UiScreen


func _entry(level: int, score: int, seconds: int, hints: int, date: String, daily: bool = false) -> ScoreEntry:
	var entry: ScoreEntry = ScoreEntry.new()
	entry.level = level
	entry.score = score
	entry.seconds = seconds
	entry.hints = hints
	entry.date = date
	entry.daily = daily
	return entry


func _shown_bodies(screen: UiScreen) -> Array[StringName]:
	var out: Array[StringName] = []
	var bodies: Dictionary = screen.get(&"bodies")
	for key: StringName in bodies:
		if (bodies[key] as Control).visible:
			out.append(key)
	return out


func test_opens_on_top_10_by_default_and_for_null() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	var screen: UiScreen = _open(app)
	assert_eq(app.current_screen(), AppService.RECORDS)
	assert_eq(screen.get(&"tab"), &"scores")
	assert_eq(_shown_bodies(screen), [&"scores"] as Array[StringName])
	app.go_back()
	screen = _open(app, &"nonsense")
	assert_eq(screen.get(&"tab"), &"scores", "an unknown payload opens Top 10")
	_teardown(parts)


func test_payload_picks_the_tab() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	var screen: UiScreen = _open(app, &"stats")
	assert_eq(_shown_bodies(screen), [&"stats"] as Array[StringName])
	app.go_back()
	screen = _open(app, &"trophies")
	assert_eq(_shown_bodies(screen), [&"trophies"] as Array[StringName])
	app.go_back()
	screen = _open(app, &"scores")
	assert_eq(_shown_bodies(screen), [&"scores"] as Array[StringName])
	_teardown(parts)


func test_title_and_tab_texts() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	var screen: UiScreen = _open(app)
	var buttons: Dictionary = screen.get(&"tab_buttons")
	assert_eq((buttons[&"scores"] as Button).text.to_lower(), "top 10")
	assert_eq((buttons[&"stats"] as Button).text.to_lower(), "stats")
	assert_eq((buttons[&"trophies"] as Button).text.to_lower(), "trophies")
	for key: StringName in buttons:
		assert_eq((buttons[key] as Button).theme_type_variation, ThemeFactory.TAB_BUTTON)
	var found: bool = false
	for label: Node in screen.find_children("*", "Label", true, false):
		if (label as Label).text.to_lower() == "scores":
			found = true
	assert_true(found, "the title says Scores")
	_teardown(parts)


func test_switching_tabs_shows_one_body_and_marks_the_button() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	var screen: UiScreen = _open(app)
	var buttons: Dictionary = screen.get(&"tab_buttons")
	(buttons[&"trophies"] as Button).pressed.emit()
	assert_eq(_shown_bodies(screen), [&"trophies"] as Array[StringName])
	assert_true((buttons[&"trophies"] as Button).button_pressed)
	assert_false((buttons[&"scores"] as Button).button_pressed)
	(buttons[&"stats"] as Button).pressed.emit()
	assert_eq(_shown_bodies(screen), [&"stats"] as Array[StringName])
	(buttons[&"scores"] as Button).pressed.emit()
	assert_eq(_shown_bodies(screen), [&"scores"] as Array[StringName])
	_teardown(parts)


func test_each_tab_keeps_its_own_state() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	app.scoreboard.add(_entry(Levels.HARD, 500, 1000, 0, "2026-12-01"))
	var screen: UiScreen = _open(app)
	var top: ScoresTopBody = screen.get(&"top_body")
	top.set_level_index(4)
	screen.call(&"select_tab", &"trophies")
	screen.call(&"select_tab", &"scores")
	assert_eq(top.level_index, 4, "the stepper keeps its level")
	_teardown(parts)


func test_top_10_rows_for_several_entries() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	app.scoreboard.add(_entry(Levels.HARD, 595, 1350, 2, "2026-12-02"))
	app.scoreboard.add(_entry(Levels.MEDIUM, 420, 900, 1, "2026-11-30", true))
	app.scoreboard.add(_entry(Levels.EASY, 210, 540, 0, ""))
	app.scoreboard.add(_entry(Levels.BEGINNER, 12, 420, 5, "2026-01-05"))
	var screen: UiScreen = _open(app)
	var top: ScoresTopBody = screen.get(&"top_body")
	assert_eq(top.rows.size(), 4)
	assert_eq((top.rows[0]["score"] as Label).text, "595")
	assert_eq((top.rows[0]["detail"] as Label).text, "Hard, 22:30, 2 hints, 2 Dec 2026")
	assert_true(top.rows[0]["daily"] == null, "an ordinary puzzle has no Daily tag")
	assert_eq((top.rows[1]["score"] as Label).text, "420")
	assert_eq((top.rows[1]["detail"] as Label).text, "Medium, 15:00, 1 hint, 30 Nov 2026", "one hint is singular")
	assert_true(top.rows[1]["daily"] != null, "a daily puzzle has the tag")
	assert_eq((top.rows[1]["daily"] as Label).text.to_lower(), "daily")
	assert_eq((top.rows[2]["detail"] as Label).text, "Easy, 9:00, 0 hints", "no date, no date part")
	assert_eq((top.rows[3]["detail"] as Label).text, "Beginner, 7:00, 5 hints, 5 Jan 2026")
	_teardown(parts)


func test_places_and_medals() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	for i: int in 5:
		app.scoreboard.add(_entry(Levels.EASY, 100 + i * 10, 600, 0, "2026-12-01"))
	var screen: UiScreen = _open(app)
	var top: ScoresTopBody = screen.get(&"top_body")
	var scores: Array[String] = []
	for row: Dictionary in top.rows:
		scores.append((row["score"] as Label).text)
	assert_eq(scores, ["140", "130", "120", "110", "100"] as Array[String], "best first")
	for i: int in 5:
		var row: Dictionary = top.rows[i]
		assert_eq(row["place"], i + 1)
		if i < 3:
			assert_true(row["medal"] is ScoresMedal, "place %d has a medal" % (i + 1))
			assert_eq((row["medal"] as ScoresMedal).place, i + 1)
			assert_true(row["number"] == null)
		else:
			assert_true(row["medal"] == null, "place %d has no medal" % (i + 1))
			assert_eq((row["number"] as Label).text, str(i + 1))
	_teardown(parts)


func test_ties_keep_the_scoreboard_order() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	app.scoreboard.add(_entry(Levels.MEDIUM, 400, 1500, 0, "2026-12-01"))
	app.scoreboard.add(_entry(Levels.MEDIUM, 400, 1440, 0, "2026-12-02"))
	var screen: UiScreen = _open(app)
	var top: ScoresTopBody = screen.get(&"top_body")
	assert_eq((top.rows[0]["detail"] as Label).text, "Medium, 24:00, 0 hints, 2 Dec 2026")
	assert_eq((top.rows[1]["detail"] as Label).text, "Medium, 25:00, 0 hints, 1 Dec 2026")
	_teardown(parts)


func test_stepper_walks_the_levels_and_stops_at_the_ends() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	app.scoreboard.add(_entry(Levels.HARD, 595, 1350, 2, "2026-12-02"))
	app.scoreboard.add(_entry(Levels.EASY, 210, 540, 1, "2026-12-01"))
	var screen: UiScreen = _open(app)
	var top: ScoresTopBody = screen.get(&"top_body")
	var names: Array[String] = ["All levels", "Beginner", "Easy", "Medium", "Hard", "Expert"]
	assert_eq(top.level_index, 0)
	assert_eq(top.stepper_value.text.to_lower(), "all levels")
	assert_true(top.prev_button.disabled, "the left arrow is off on All levels")
	assert_false(top.next_button.disabled)
	for i: int in names.size():
		assert_eq(top.stepper_value.text.to_lower(), names[i].to_lower())
		assert_eq(top.level_index, i)
		top.next_button.pressed.emit()
	assert_eq(top.level_index, 5, "the right arrow stops on Expert")
	assert_true(top.next_button.disabled)
	assert_false(top.prev_button.disabled)
	top.prev_button.pressed.emit()
	assert_eq(top.stepper_value.text.to_lower(), "hard")
	assert_eq(top.rows.size(), 1)
	assert_eq((top.rows[0]["score"] as Label).text, "595")
	top.prev_button.pressed.emit()
	top.prev_button.pressed.emit()
	assert_eq(top.stepper_value.text.to_lower(), "easy")
	assert_eq(top.rows.size(), 1)
	assert_eq((top.rows[0]["score"] as Label).text, "210")
	_teardown(parts)


func test_empty_state_and_total_in_every_view() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	app.scoreboard.add(_entry(Levels.HARD, 595, 1350, 2, "2026-12-02"))
	var screen: UiScreen = _open(app)
	var top: ScoresTopBody = screen.get(&"top_body")
	assert_false(top.empty_box.visible)
	assert_true(top.list_scroll.visible)
	assert_eq(top.total_caption.text.to_lower(), "total score")
	assert_eq(top.total_value.text, "595")
	top.set_level_index(1)
	assert_eq(top.rows.size(), 0)
	assert_true(top.empty_box.visible, "one level with nothing shows the empty text")
	assert_false(top.list_scroll.visible)
	assert_eq(top.empty_label.text, "No scores yet. Solve a puzzle to get on the board.")
	assert_eq(top.total_value.text, "595", "the total shows in every view")
	_teardown(parts)


func test_nothing_at_all_reads_zero() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	var screen: UiScreen = _open(app)
	var top: ScoresTopBody = screen.get(&"top_body")
	assert_true(top.empty_box.visible)
	assert_eq(top.total_value.text, "0")
	assert_eq(top.rows.size(), 0)
	_teardown(parts)


func test_refresh_on_records_changed_and_on_shown() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	var screen: UiScreen = _open(app)
	var top: ScoresTopBody = screen.get(&"top_body")
	assert_eq(top.rows.size(), 0)
	app.scoreboard.add(_entry(Levels.EASY, 210, 540, 1, "2026-12-01"))
	app.records_changed.emit()
	assert_eq(top.rows.size(), 1)
	assert_eq(top.total_value.text, "210")
	app.scoreboard.add(_entry(Levels.EASY, 300, 540, 0, "2026-12-01"))
	screen.on_shown()
	assert_eq(top.rows.size(), 2)
	assert_eq(top.total_value.text, "510")
	app.scoreboard.reset()
	app.stats_changed.emit()
	assert_eq(top.rows.size(), 0, "Reset stats empties the list")
	assert_eq(top.total_value.text, "0")
	_teardown(parts)


func test_stats_tab_shows_the_old_stats_numbers() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	app.stats.record_start(Levels.EASY)
	app.stats.record_start(Levels.EASY)
	app.stats.record_completion(Levels.EASY, 300, 276)
	app.stats.record_completion(Levels.EASY, 401, 208)
	app.record_lesson_finished("lesson_01")
	var screen: UiScreen = _open(app, &"stats")
	var body: StatsBody = screen.get(&"stats_body")
	var easy: Dictionary = body.values[Levels.EASY]
	assert_eq((easy["started"] as Label).text, "2")
	assert_eq((easy["completed"] as Label).text, "2")
	assert_eq((easy["best_time"] as Label).text, "5:00")
	assert_eq((easy["average_time"] as Label).text, "5:51")
	assert_eq((easy["best_score"] as Label).text, "276")
	assert_eq((body.values[Levels.HARD]["best_time"] as Label).text, "-")
	assert_eq(body.lessons_value.text, "1 of 5")
	app.stats.record_start(Levels.HARD)
	app.stats_changed.emit()
	assert_eq((body.values[Levels.HARD]["started"] as Label).text, "1", "stats_changed refreshes the tab")
	_teardown(parts)


func test_the_old_stats_screen_still_hosts_the_body() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	var screen: UiScreen = (load("res://scenes/ui/stats_screen.tscn") as PackedScene).instantiate() as UiScreen
	screen.app = app
	(parts[1] as Control).add_child(screen)
	screen.ensure_built()
	var values: Array[Dictionary] = screen.get(&"values")
	assert_eq(values.size(), Levels.COUNT)
	assert_eq((screen.get(&"bars") as Array).size(), Levels.COUNT)
	assert_eq((screen.get(&"lessons_value") as Label).text, "0 of 5")
	assert_true(screen.get(&"lesson_squares") is LessonSquares)
	app.stats.record_start(Levels.EASY)
	screen.call(&"refresh")
	assert_eq((values[Levels.EASY]["started"] as Label).text, "1")
	_teardown(parts)


func test_the_stats_entry_opens_the_stats_tab_with_the_same_members() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	app.goto(AppService.STATS)
	assert_eq(app.current_screen(), AppService.RECORDS)
	var screen: UiScreen = app.current_screen_node() as UiScreen
	assert_eq(screen.get(&"tab"), &"stats")
	assert_eq((screen.get(&"values") as Array).size(), Levels.COUNT)
	assert_eq((screen.get(&"lessons_value") as Label).text, "0 of 5")
	_teardown(parts)


func test_back_leaves_the_screen() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	_open(app)
	app.go_back()
	assert_eq(app.current_screen(), AppService.MAIN_MENU)
	_teardown(parts)


func test_no_look_overrides_and_tap_sizes() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	app.scoreboard.add(_entry(Levels.HARD, 595, 1350, 2, "2026-12-02", true))
	var screen: UiScreen = _open(app)
	_check_no_overrides(screen)
	var top: ScoresTopBody = screen.get(&"top_body")
	assert_true(top.prev_touch.get_combined_minimum_size().x >= 48.0)
	assert_true(top.prev_touch.get_combined_minimum_size().y >= 48.0)
	for tab_button: Button in (screen.get(&"tab_buttons") as Dictionary).values():
		assert_true((tab_button.get_parent() as Control).get_combined_minimum_size().y >= 48.0)
	_teardown(parts)


func _check_no_overrides(node: Node) -> void:
	var control: Control = node as Control
	if control != null:
		for prop: Dictionary in control.get_property_list():
			var prop_name: String = prop["name"]
			if prop_name.begins_with("theme_override_colors/") or prop_name.begins_with("theme_override_fonts/") or prop_name.begins_with("theme_override_font_sizes/") or prop_name.begins_with("theme_override_styles/"):
				if control.get(prop_name) != null:
					fail("%s sets %s" % [control.name, prop_name])
	for child: Node in node.get_children():
		_check_no_overrides(child)
