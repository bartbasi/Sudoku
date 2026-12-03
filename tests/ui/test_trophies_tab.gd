extends "res://tests/unit_test.gd"
## The Trophies tab of the Scores screen: the count line, the twenty badges in
## order, the earned state of each, and the detail dialog.

const Fx := preload("res://tests/save/save_fixtures.gd")

var _dirs: Array[String] = []


func _setup() -> Array:
	var dir: String = Fx.fresh_dir("trophies_tab")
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


func _open(app: AppService) -> UiScreen:
	app.goto(AppService.RECORDS, &"trophies")
	return app.current_screen_node() as UiScreen


func test_count_line_and_hint_line() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	var screen: UiScreen = _open(app)
	var body: TrophyBody = screen.get(&"trophy_body")
	assert_eq(body.count_label.text.to_lower(), "0 of 20")
	assert_eq(body.hint_label.text, "Tap a trophy to see how to earn it.")
	app.trophies.award(&"first_solve", "2026-12-02")
	app.trophies.award(&"speedy", "2026-12-02")
	app.trophies.award(&"graduate", "")
	app.records_changed.emit()
	assert_eq(body.count_label.text.to_lower(), "3 of 20")
	assert_eq(body.count_bar.value, 3.0)
	assert_eq(body.count_bar.max_value, 20.0)
	_teardown(parts)


func test_twenty_badges_in_order_with_titles() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	var screen: UiScreen = _open(app)
	var body: TrophyBody = screen.get(&"trophy_body")
	assert_eq(body.cells.size(), 20)
	assert_eq(body.badges.size(), 20)
	assert_eq(body.grid.get_child_count(), 20)
	for i: int in 20:
		var id: StringName = Trophies.IDS[i]
		assert_eq(body.grid.get_child(i), body.cells[i], "cell %d is in order" % i)
		assert_eq(body.badges[i].trophy_id, id)
		assert_eq(body.titles[i].text.to_lower(), Trophies.title_of(id).to_lower())
		assert_eq(body.cells[i].theme_type_variation, ThemeFactory.BADGE_BUTTON)
		assert_true(body.cells[i].custom_minimum_size.y >= 48.0, "a cell is a real touch target")
		assert_false(body.badges[i].earned, "nothing earned yet")
	_teardown(parts)


func test_earned_state_follows_the_trophies() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	app.trophies.award(&"solve_hard", "2026-12-02")
	app.trophies.award(&"streak_7", "2026-12-01")
	var screen: UiScreen = _open(app)
	var body: TrophyBody = screen.get(&"trophy_body")
	for i: int in 20:
		var id: StringName = Trophies.IDS[i]
		assert_eq(body.badges[i].earned, id == &"solve_hard" or id == &"streak_7", String(id))
	app.trophies.award(&"first_solve", "2026-12-02")
	screen.on_shown()
	assert_true(body.badges[0].earned, "on_shown refreshes")
	_teardown(parts)


func test_columns_by_width() -> void:
	assert_eq(TrophyBody.columns_for(304.0), 4)
	assert_eq(TrophyBody.columns_for(379.0), 4)
	assert_eq(TrophyBody.columns_for(380.0), 5)
	assert_eq(TrophyBody.columns_for(423.0), 5)


func test_detail_of_an_earned_trophy() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	app.trophies.award(&"speedy", "2026-12-02")
	var screen: UiScreen = _open(app)
	var body: TrophyBody = screen.get(&"trophy_body")
	var detail: TrophyDialog = screen.get(&"detail")
	assert_false(detail.is_open())
	body.cells[Trophies.IDS.find(&"speedy")].pressed.emit()
	assert_true(detail.is_open())
	assert_eq(detail.title_label.text.to_lower(), "speedy")
	assert_eq(detail.description_label.text, "Solve a puzzle in half its par time or less.")
	assert_true(detail.date_label.visible)
	assert_eq(detail.date_label.text.to_lower(), "earned 2 dec 2026")
	assert_true(detail.badge.earned)
	assert_eq(detail.badge.trophy_id, &"speedy")
	_teardown(parts)


func test_detail_of_a_trophy_not_earned() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	var screen: UiScreen = _open(app)
	var body: TrophyBody = screen.get(&"trophy_body")
	var detail: TrophyDialog = screen.get(&"detail")
	body.cells[Trophies.IDS.find(&"streak_30")].pressed.emit()
	assert_true(detail.is_open())
	assert_eq(detail.description_label.text, "Reach a daily streak of 30 days.")
	assert_eq(detail.date_label.text.to_lower(), "not earned yet")
	assert_false(detail.badge.earned)
	_teardown(parts)


func test_an_earned_trophy_without_a_date_has_no_date_line() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	app.trophies.award(&"graduate", "")
	var screen: UiScreen = _open(app)
	var detail: TrophyDialog = screen.get(&"detail")
	screen.call(&"show_trophy", &"graduate")
	assert_true(detail.is_open())
	assert_false(detail.date_label.visible)
	_teardown(parts)


func test_back_closes_the_detail_first() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	var screen: UiScreen = _open(app)
	var detail: TrophyDialog = screen.get(&"detail")
	screen.call(&"show_trophy", &"first_solve")
	assert_true(detail.is_open())
	app.go_back()
	assert_false(detail.is_open(), "Back closed the dialog")
	assert_eq(app.current_screen(), AppService.RECORDS, "and stayed on the screen")
	app.go_back()
	assert_eq(app.current_screen(), AppService.MAIN_MENU, "the next Back leaves")
	_teardown(parts)


func test_close_button_and_scrim_close_the_detail() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	var screen: UiScreen = _open(app)
	var detail: TrophyDialog = screen.get(&"detail")
	screen.call(&"show_trophy", &"first_solve")
	detail.close_button.pressed.emit()
	assert_false(detail.is_open())
	screen.call(&"show_trophy", &"first_solve")
	var tap: InputEventMouseButton = InputEventMouseButton.new()
	tap.button_index = MOUSE_BUTTON_LEFT
	tap.pressed = false
	detail.scrim.gui_input.emit(tap)
	assert_false(detail.is_open(), "a tap on the scrim closes it")
	_teardown(parts)


func test_an_unknown_trophy_opens_nothing() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	var screen: UiScreen = _open(app)
	var detail: TrophyDialog = screen.get(&"detail")
	screen.call(&"show_trophy", &"not_a_trophy")
	assert_false(detail.is_open())
	_teardown(parts)


func test_titles_wrap_at_68_dp_and_cells_are_tall_enough_for_two_lines() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	var screen: UiScreen = _open(app)
	var body: TrophyBody = screen.get(&"trophy_body")
	for i: int in body.titles.size():
		var label: Label = body.titles[i]
		assert_eq(label.custom_minimum_size.x, 68.0, "%s wraps at 68 dp" % Trophies.IDS[i])
		assert_eq(label.size_flags_horizontal, Control.SIZE_SHRINK_CENTER, "%s is centered in its cell" % Trophies.IDS[i])
		assert_true(body.cells[i].custom_minimum_size.y >= RecordsSizes.BADGE + 4.0 + 2.0 * 13.0, "%s has room for two lines" % Trophies.IDS[i])
	# A narrower cell (the scroll bar takes some of the body) narrows the wrap.
	body.grid.columns = 4
	body.grid.size = Vector2(296.0, 400.0)
	body.call(&"_fit_titles")
	assert_eq(body.titles[0].custom_minimum_size.x, 66.0, "a 74 dp cell wraps at 66")
	body.grid.size = Vector2(1000.0, 400.0)
	body.call(&"_fit_titles")
	assert_eq(body.titles[0].custom_minimum_size.x, 68.0, "never wider than 68")
	_teardown(parts)
