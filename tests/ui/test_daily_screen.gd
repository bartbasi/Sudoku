extends "res://tests/unit_test.gd"
## The Daily puzzles screen (GDD 18 and 21.3, DESIGN_SYSTEM.md 11.5): the
## streak card, the month calendar and its limits, the day card, the three
## taps, the wrong date message and the refresh when the date moves. Built
## with an AppService that is not an autoload and a fixed date, never the
## real clock.

const Fx := preload("res://tests/save/save_fixtures.gd")
const TODAY: String = "2026-12-02"

var _dirs: Array[String] = []
var _now: String = TODAY


func _setup(today: String = TODAY) -> Array:
	_now = today
	var dir: String = Fx.fresh_dir("daily_screen")
	_dirs.append(dir)
	var app: AppService = AppService.new()
	app.save_dir = dir
	app.use_thread = false
	app.date_source = func() -> String: return _now
	app.load_all()
	app.settings.first_launch_answered = true
	var host: Control = Control.new()
	host.theme = ThemeFactory.build(app.current_skin())
	host.size = Vector2(360, 800)
	(Engine.get_main_loop() as SceneTree).root.add_child(host)
	app.attach_host(host)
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


func _open(app: AppService) -> Control:
	app.goto(AppService.DAILY)
	assert_eq(app.current_screen(), AppService.DAILY)
	return app.current_screen_node()


func _text(variation: StringName, text: String) -> String:
	return ThemeFactory.display_text(variation, text)


func _grid(screen: Control) -> MonthGrid:
	return screen.get(&"grid") as MonthGrid


func _record(app: AppService, date: String, level: int, seconds: int, score: int, today: String = "") -> void:
	app.daily.record(date, level, seconds, score, today if today != "" else date)


# The month ----------------------------------------------------------------------------

func test_opens_on_todays_month_with_today_selected() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	var screen: Control = _open(app)
	assert_eq((screen.get(&"month_title") as Label).text, _text(ThemeFactory.VALUE, "December 2026"))
	assert_eq(screen.call(&"selected_date"), TODAY)
	var grid: MonthGrid = _grid(screen)
	assert_eq(grid.day_count(), 31)
	assert_eq(grid.cells[0].blank, true, "Monday before the 1st is blank")
	assert_eq(grid.cells[1].date, "2026-12-01", "the 1st is a Tuesday")
	assert_true(grid.cell_of(TODAY).is_selected())
	assert_true(grid.cell_of(TODAY).is_today)
	assert_eq((screen.get(&"day_heading") as Label).text, _text(ThemeFactory.VALUE, "Today"))
	_teardown(parts)


func test_day_cell_states_for_a_prepared_log() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	_record(app, "2026-12-01", Levels.EASY, 600, 300)
	for level: int in Levels.COUNT:
		_record(app, "2026-11-30", level, 600, 300)
	var screen: Control = _open(app)
	var grid: MonthGrid = _grid(screen)
	assert_true(grid.cell_of("2026-12-01").state == MonthDayCell.DONE)
	assert_true(grid.cell_of("2026-12-04").state == MonthDayCell.FUTURE)
	assert_true(grid.cell_of(TODAY).state == MonthDayCell.PAST)
	assert_true(grid.cell_of(TODAY).is_today)
	assert_true(grid.cell_of(TODAY).is_selected())
	screen.call(&"show_previous_month")
	grid = _grid(screen)
	assert_true(grid.cell_of("2026-11-30").state == MonthDayCell.ALL)
	assert_true(grid.cell_of("2026-11-29").state == MonthDayCell.PAST)
	assert_false(grid.cell_of("2026-11-29").has_glyph())
	assert_false(grid.cell_of("2026-11-30").is_selected(), "the selected day is in the other month")
	_teardown(parts)


func test_a_future_day_cannot_be_selected() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	var screen: Control = _open(app)
	var cell: MonthDayCell = _grid(screen).cell_of("2026-12-03")
	cell.pressed.emit()
	assert_eq(screen.call(&"selected_date"), TODAY, "tapping tomorrow does nothing")
	screen.call(&"select_date", "2026-12-03")
	assert_eq(screen.call(&"selected_date"), TODAY)
	screen.call(&"select_date", "2025-12-31")
	assert_eq(screen.call(&"selected_date"), TODAY, "nor a date before January 2026")
	screen.call(&"select_date", "nonsense")
	assert_eq(screen.call(&"selected_date"), TODAY)
	_teardown(parts)


func test_a_tap_on_a_past_day_selects_it_and_the_day_card_follows() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	var screen: Control = _open(app)
	_grid(screen).cell_of("2026-11-30" if false else "2026-12-01").pressed.emit()
	assert_eq(screen.call(&"selected_date"), "2026-12-01")
	assert_true(_grid(screen).cell_of("2026-12-01").is_selected())
	assert_false(_grid(screen).cell_of(TODAY).is_selected())
	assert_eq((screen.get(&"day_heading") as Label).text, _text(ThemeFactory.VALUE, "1 Dec 2026"))
	# Tapping the selected day again keeps it selected.
	_grid(screen).cell_of("2026-12-01").pressed.emit()
	assert_true(_grid(screen).cell_of("2026-12-01").is_selected())
	_teardown(parts)


func test_month_buttons_and_their_limits() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	var screen: Control = _open(app)
	var prev: Button = screen.get(&"prev_button")
	var next: Button = screen.get(&"next_button")
	var title: Label = screen.get(&"month_title")
	assert_true(next.disabled, "the next button is off in the month of today")
	assert_false(prev.disabled)
	next.pressed.emit()
	assert_eq(title.text, _text(ThemeFactory.VALUE, "December 2026"), "no month after today's")
	prev.pressed.emit()
	assert_eq(title.text, _text(ThemeFactory.VALUE, "November 2026"))
	assert_false(next.disabled)
	for i: int in 9:
		prev.pressed.emit()
	assert_eq(title.text, _text(ThemeFactory.VALUE, "February 2026"))
	assert_false(prev.disabled)
	prev.pressed.emit()
	assert_eq(title.text, _text(ThemeFactory.VALUE, "January 2026"))
	assert_true(prev.disabled, "the previous button is off in January 2026")
	prev.pressed.emit()
	assert_eq(title.text, _text(ThemeFactory.VALUE, "January 2026"), "nothing before January 2026")
	assert_eq(_grid(screen).cells[3].date, "2026-01-01", "January 2026 starts under Thu")
	next.pressed.emit()
	assert_eq(title.text, _text(ThemeFactory.VALUE, "February 2026"))
	_teardown(parts)


func test_navigation_across_a_year_change() -> void:
	var parts: Array = _setup("2027-02-10")
	var app: AppService = parts[0]
	var screen: Control = _open(app)
	var title: Label = screen.get(&"month_title")
	assert_eq(title.text, _text(ThemeFactory.VALUE, "February 2027"))
	screen.call(&"show_previous_month")
	assert_eq(title.text, _text(ThemeFactory.VALUE, "January 2027"))
	screen.call(&"show_previous_month")
	assert_eq(title.text, _text(ThemeFactory.VALUE, "December 2026"), "back over the new year")
	screen.call(&"show_next_month")
	screen.call(&"show_next_month")
	assert_eq(title.text, _text(ThemeFactory.VALUE, "February 2027"))
	screen.call(&"show_next_month")
	assert_eq(title.text, _text(ThemeFactory.VALUE, "February 2027"), "never past today's month")
	for i: int in 13:
		screen.call(&"show_previous_month")
	assert_eq(title.text, _text(ThemeFactory.VALUE, "January 2026"))
	assert_true((screen.get(&"prev_button") as Button).disabled)
	_teardown(parts)


func test_the_month_buttons_have_48_dp_touch_areas() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	var screen: Control = _open(app)
	for button: Button in [screen.get(&"prev_button"), screen.get(&"next_button")]:
		var area: Control = button.get_parent() as Control
		assert_true(area.get_combined_minimum_size().x >= Layout.TOUCH_MIN)
		assert_true(area.get_combined_minimum_size().y >= Layout.TOUCH_MIN)
	for row: Button in screen.get(&"level_buttons") as Array[Button]:
		assert_true(row.custom_minimum_size.y >= Layout.TOUCH_MIN)
	_teardown(parts)


# The streak card -----------------------------------------------------------------------

func test_streak_card_texts() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	var screen: Control = _open(app)
	var streak: Label = screen.get(&"streak_value")
	var best: Label = screen.get(&"best_value")
	assert_eq(streak.text, _text(ThemeFactory.VALUE, "0 days"))
	assert_eq(best.text, _text(ThemeFactory.VALUE, "0 days"))
	_record(app, TODAY, Levels.EASY, 600, 300)
	app.records_changed.emit()
	assert_eq(streak.text, _text(ThemeFactory.VALUE, "1 day"), "the card follows records_changed")
	assert_eq(best.text, _text(ThemeFactory.VALUE, "1 day"))
	for day: String in ["2026-11-28", "2026-11-29", "2026-11-30", "2026-12-01"]:
		_record(app, day, Levels.EASY, 600, 300)
	app.records_changed.emit()
	assert_eq(streak.text, _text(ThemeFactory.VALUE, "5 days"))
	assert_eq(best.text, _text(ThemeFactory.VALUE, "5 days"))
	_teardown(parts)


func test_streak_counts_from_yesterday_before_playing_today() -> void:
	# GDD S-1: four on time days, today not played yet.
	var parts: Array = _setup()
	var app: AppService = parts[0]
	for day: String in ["2026-11-28", "2026-11-29", "2026-11-30", "2026-12-01"]:
		_record(app, day, Levels.EASY, 600, 300)
	var screen: Control = _open(app)
	assert_eq((screen.get(&"streak_value") as Label).text, _text(ThemeFactory.VALUE, "4 days"))
	assert_eq((screen.get(&"best_value") as Label).text, _text(ThemeFactory.VALUE, "4 days"))
	_teardown(parts)


func test_static_texts() -> void:
	var script: GDScript = load("res://src/ui/daily_screen.gd") as GDScript
	assert_eq(script.call(&"day_count_text", 0), "0 days")
	assert_eq(script.call(&"day_count_text", 1), "1 day")
	assert_eq(script.call(&"day_count_text", 4), "4 days")
	assert_eq(script.call(&"solved_text", 595, 1350), "Solved: 595 points, 22:30")
	assert_eq(script.call(&"solved_text", 1, 65), "Solved: 1 point, 1:05")
	assert_eq(script.call(&"solved_text", 1000, 3725), "Solved: 1000 points, 1:02:05")


# The day card -------------------------------------------------------------------------------

func test_day_card_heading_for_today_and_another_date() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	var screen: Control = _open(app)
	var heading: Label = screen.get(&"day_heading")
	assert_eq(heading.text, _text(ThemeFactory.VALUE, "Today"))
	screen.call(&"select_date", "2026-01-05")
	assert_eq(heading.text, _text(ThemeFactory.VALUE, "5 Jan 2026"))
	screen.call(&"select_date", TODAY)
	assert_eq(heading.text, _text(ThemeFactory.VALUE, "Today"))
	_teardown(parts)


func test_five_level_rows_with_pips() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	var screen: Control = _open(app)
	var rows: Array[Button] = screen.get(&"level_buttons")
	assert_eq(rows.size(), 5)
	for level: int in Levels.COUNT:
		assert_eq(String(rows[level].name), Levels.name_of(level))
		assert_eq(rows[level].theme_type_variation, ThemeFactory.LIST_BUTTON)
		assert_eq(rows[level].custom_minimum_size.y, UiSizes.ROW)
		var pips: Array[Node] = rows[level].find_children("*", "LevelPips", true, false)
		assert_eq(pips.size(), 1)
		assert_eq((pips[0] as LevelPips).level, level)
	_teardown(parts)


func test_the_three_captions() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	_record(app, TODAY, Levels.HARD, 1350, 595)
	var screen: Control = _open(app)
	var captions: Array[Label] = screen.get(&"captions")
	var icons: Array[IconView] = screen.get(&"caption_icons")
	assert_eq(captions[Levels.BEGINNER].text, _text(ThemeFactory.BODY_SMALL, "Not solved yet"))
	assert_false(icons[Levels.BEGINNER].visible, "no icon when not solved")
	assert_eq(captions[Levels.HARD].text, _text(ThemeFactory.BODY_SMALL, "Solved: 595 points, 22:30"))
	assert_true(icons[Levels.HARD].visible)
	assert_eq(icons[Levels.HARD].icon, Icons.CHECK)
	# A daily in progress: Easy today.
	app.start_daily(TODAY, Levels.EASY)
	screen = _open(app)
	captions = screen.get(&"captions")
	icons = screen.get(&"caption_icons")
	assert_eq(captions[Levels.EASY].text, _text(ThemeFactory.BODY_SMALL, "In progress"))
	assert_true(icons[Levels.EASY].visible)
	assert_eq(icons[Levels.EASY].icon, Icons.PLAY)
	assert_eq(captions[Levels.HARD].text, _text(ThemeFactory.BODY_SMALL, "Solved: 595 points, 22:30"))
	_teardown(parts)


func test_in_progress_wins_over_solved_and_one_point() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	_record(app, TODAY, Levels.EASY, 65, 1)
	var screen: Control = _open(app)
	assert_eq((screen.get(&"captions") as Array[Label])[Levels.EASY].text, _text(ThemeFactory.BODY_SMALL, "Solved: 1 point, 1:05"))
	app.start_daily(TODAY, Levels.EASY)
	screen = _open(app)
	assert_eq((screen.get(&"captions") as Array[Label])[Levels.EASY].text, _text(ThemeFactory.BODY_SMALL, "In progress"), "a replay shows In progress")
	_teardown(parts)


func test_another_dates_rows_follow_the_selected_day() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	_record(app, "2026-11-30", Levels.MEDIUM, 900, 410)
	var screen: Control = _open(app)
	screen.call(&"show_previous_month")
	_grid(screen).cell_of("2026-11-30").pressed.emit()
	var captions: Array[Label] = screen.get(&"captions")
	assert_eq(captions[Levels.MEDIUM].text, _text(ThemeFactory.BODY_SMALL, "Solved: 410 points, 15:00"))
	assert_eq(captions[Levels.EASY].text, _text(ThemeFactory.BODY_SMALL, "Not solved yet"))
	assert_eq((screen.get(&"day_heading") as Label).text, _text(ThemeFactory.VALUE, "30 Nov 2026"))
	_teardown(parts)


# Tapping a level row ----------------------------------------------------------------------

func test_tap_with_no_puzzle_starts_the_daily() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	app.settings.last_level = Levels.HARD
	var screen: Control = _open(app)
	(screen.get(&"level_buttons") as Array[Button])[Levels.MEDIUM].pressed.emit()
	assert_true(app.has_puzzle_in_progress())
	assert_eq(app.session.daily_date, TODAY)
	assert_eq(app.session.level, Levels.MEDIUM)
	assert_eq(app.session.puzzle_id, DailyPuzzle.puzzle_id_for(TODAY, Levels.MEDIUM))
	assert_eq(app.settings.last_level, Levels.HARD, "a daily leaves the last level alone")
	assert_eq(app.current_screen(), AppService.PLAY)
	_teardown(parts)


func test_tap_on_another_date_starts_that_dates_puzzle() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	var screen: Control = _open(app)
	screen.call(&"select_date", "2026-03-15")
	(screen.get(&"level_buttons") as Array[Button])[Levels.BEGINNER].pressed.emit()
	assert_eq(app.session.daily_date, "2026-03-15")
	assert_eq(app.session.puzzle_id, DailyPuzzle.puzzle_id_for("2026-03-15", Levels.BEGINNER))
	_teardown(parts)


func test_tap_on_the_daily_in_progress_resumes_without_a_dialog() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	app.start_daily(TODAY, Levels.EASY)
	var session: GameSession = app.session
	var started: int = app.stats.started(Levels.EASY)
	var screen: Control = _open(app)
	(screen.get(&"level_buttons") as Array[Button])[Levels.EASY].pressed.emit()
	assert_false((screen.get(&"confirm") as ConfirmDialog).is_open(), "no dialog")
	assert_eq(app.current_screen(), AppService.PLAY)
	assert_eq(app.session, session, "the same puzzle")
	assert_eq(app.stats.started(Levels.EASY), started, "stats do not change")
	_teardown(parts)


func test_tap_with_another_puzzle_asks_with_the_daily_wording() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	app.start_new_puzzle(Levels.HARD)
	var old: GameSession = app.session
	var screen: Control = _open(app)
	var confirm: ConfirmDialog = screen.get(&"confirm")
	(screen.get(&"level_buttons") as Array[Button])[Levels.BEGINNER].pressed.emit()
	assert_true(confirm.is_open())
	assert_eq(confirm.body.text, "Your Hard puzzle is in progress. Start the Beginner daily puzzle for 2 Dec 2026? The current one will count as started, not completed.")
	assert_eq(confirm.cancel_button.text, _text(ThemeFactory.BUTTON_SECONDARY, "Keep playing"))
	assert_eq(confirm.confirm_button.text, _text(ThemeFactory.BUTTON_DANGER, "Start new"))
	assert_eq(app.session, old, "nothing changed yet")
	_teardown(parts)


func test_the_dialog_names_the_chosen_date() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	app.start_daily("2026-12-01", Levels.EXPERT)
	var screen: Control = _open(app)
	screen.call(&"select_date", "2026-11-09")
	(screen.get(&"level_buttons") as Array[Button])[Levels.EASY].pressed.emit()
	var confirm: ConfirmDialog = screen.get(&"confirm")
	assert_eq(confirm.body.text, "Your Expert puzzle is in progress. Start the Easy daily puzzle for 9 Nov 2026? The current one will count as started, not completed.")
	_teardown(parts)


func test_keep_playing_changes_nothing() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	app.start_new_puzzle(Levels.HARD)
	var old: GameSession = app.session
	var screen: Control = _open(app)
	var confirm: ConfirmDialog = screen.get(&"confirm")
	(screen.get(&"level_buttons") as Array[Button])[Levels.BEGINNER].pressed.emit()
	confirm.cancel_button.pressed.emit()
	assert_false(confirm.is_open())
	assert_eq(app.session, old)
	assert_eq(app.session.daily_date, "")
	assert_eq(app.current_screen(), AppService.PLAY, "Keep playing returns to the puzzle")
	assert_eq(app.stats.started(Levels.BEGINNER), 0)
	_teardown(parts)


func test_back_and_the_scrim_mean_keep_playing() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	app.start_new_puzzle(Levels.HARD)
	var old: GameSession = app.session
	var screen: Control = _open(app)
	var confirm: ConfirmDialog = screen.get(&"confirm")
	(screen.get(&"level_buttons") as Array[Button])[Levels.BEGINNER].pressed.emit()
	app.go_back()
	assert_false(confirm.is_open(), "Back closes the dialog")
	assert_eq(app.session, old)
	assert_eq(app.current_screen(), AppService.PLAY)
	screen = _open(app)
	confirm = screen.get(&"confirm")
	(screen.get(&"level_buttons") as Array[Button])[Levels.BEGINNER].pressed.emit()
	var tap: InputEventMouseButton = InputEventMouseButton.new()
	tap.button_index = MOUSE_BUTTON_LEFT
	tap.pressed = false
	confirm.scrim.gui_input.emit(tap)
	assert_false(confirm.is_open(), "a tap on the scrim closes it")
	assert_eq(app.session, old)
	assert_eq(app.current_screen(), AppService.PLAY)
	_teardown(parts)


func test_start_new_abandons_and_starts_the_daily() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	app.start_new_puzzle(Levels.HARD)
	var old: GameSession = app.session
	var last: int = app.settings.last_level
	var screen: Control = _open(app)
	screen.call(&"select_date", "2026-12-01")
	(screen.get(&"level_buttons") as Array[Button])[Levels.BEGINNER].pressed.emit()
	(screen.get(&"confirm") as ConfirmDialog).confirm_button.pressed.emit()
	assert_ne(app.session, old, "the old puzzle was abandoned")
	assert_eq(app.session.daily_date, "2026-12-01")
	assert_eq(app.session.level, Levels.BEGINNER)
	assert_eq(app.session.puzzle_id, DailyPuzzle.puzzle_id_for("2026-12-01", Levels.BEGINNER))
	assert_eq(app.settings.last_level, last, "a daily leaves the last level alone")
	assert_eq(app.stats.started(Levels.HARD), 1, "the abandoned one stays counted as started")
	assert_eq(app.stats.started(Levels.BEGINNER), 1)
	assert_eq(app.current_screen(), AppService.PLAY)
	_teardown(parts)


func test_start_new_is_safe_when_the_date_moved_while_the_dialog_was_open() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	app.start_new_puzzle(Levels.HARD)
	var old: GameSession = app.session
	var screen: Control = _open(app)
	(screen.get(&"level_buttons") as Array[Button])[Levels.BEGINNER].pressed.emit()
	_now = "2026-12-01"
	(screen.get(&"confirm") as ConfirmDialog).confirm_button.pressed.emit()
	assert_eq(app.session, old, "a daily that cannot start never costs the player the puzzle")
	_teardown(parts)


func test_the_dialog_closes_as_keep_playing_when_the_date_turns_wrong() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	app.start_new_puzzle(Levels.HARD)
	var old: GameSession = app.session
	var screen: Control = _open(app)
	(screen.get(&"level_buttons") as Array[Button])[Levels.BEGINNER].pressed.emit()
	var confirm: ConfirmDialog = screen.get(&"confirm")
	assert_true(confirm.is_open())
	_now = "2025-01-01"
	app.app_resumed.emit()
	assert_true(screen.call(&"shows_wrong_date"))
	assert_false(confirm.is_open(), "the dialog closes with the wrong date message")
	assert_eq(app.session, old, "the puzzle in progress is untouched")
	assert_eq(app.current_screen(), AppService.PLAY, "as Keep playing")
	_teardown(parts)


func test_the_dialog_closes_when_its_date_is_no_longer_playable() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	app.start_new_puzzle(Levels.HARD)
	var screen: Control = _open(app)
	(screen.get(&"level_buttons") as Array[Button])[Levels.BEGINNER].pressed.emit()
	var confirm: ConfirmDialog = screen.get(&"confirm")
	_now = "2026-12-01"
	app.app_resumed.emit()
	assert_false(confirm.is_open(), "the chosen day is after the new today")
	_teardown(parts)


func test_taps_are_ignored_while_a_puzzle_is_being_made() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	var screen: Control = _open(app)
	app.set(&"_holding", true)
	assert_true(app.is_generating())
	(screen.get(&"level_buttons") as Array[Button])[Levels.EASY].pressed.emit()
	assert_false(app.has_puzzle_in_progress())
	assert_eq(app.current_screen(), AppService.DAILY)
	app.set(&"_holding", false)
	app.start_new_puzzle(Levels.HARD)
	screen = _open(app)
	app.set(&"_holding", true)
	(screen.get(&"level_buttons") as Array[Button])[Levels.EASY].pressed.emit()
	assert_false((screen.get(&"confirm") as ConfirmDialog).is_open(), "no dialog while making a puzzle")
	app.set(&"_holding", false)
	_teardown(parts)


func test_replaying_a_solved_daily_asks_only_when_another_puzzle_is_in_progress() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	_record(app, TODAY, Levels.EASY, 600, 300)
	var screen: Control = _open(app)
	(screen.get(&"level_buttons") as Array[Button])[Levels.EASY].pressed.emit()
	assert_true(app.is_daily_in_progress(TODAY, Levels.EASY), "a solved daily starts again, no dialog")
	_teardown(parts)


# The wrong date -------------------------------------------------------------------------------

func test_wrong_date_shows_only_the_message() -> void:
	for bad: String in ["", "2025-12-31", "not a date", "2026-02-30"]:
		var parts: Array = _setup(bad)
		var app: AppService = parts[0]
		var screen: Control = _open(app)
		var message: Label = screen.get(&"message")
		assert_true(message.visible, "message for '%s'" % bad)
		assert_eq(message.text, "The phone's date looks wrong. Daily puzzles need a date from 1 Jan 2026 or later.")
		assert_false(screen.call(&"shows_content"), "no streak card, calendar or rows for '%s'" % bad)
		assert_true(screen.call(&"shows_wrong_date"))
		assert_eq(screen.call(&"selected_date"), "")
		# Nothing can start from a hidden row, and the screen still works.
		(screen.get(&"level_buttons") as Array[Button])[Levels.EASY].pressed.emit()
		assert_false(app.has_puzzle_in_progress())
		screen.call(&"show_next_month")
		screen.call(&"show_previous_month")
		_teardown(parts)


func test_the_message_leaves_when_the_date_becomes_readable() -> void:
	var parts: Array = _setup("")
	var app: AppService = parts[0]
	var screen: Control = _open(app)
	assert_true(screen.call(&"shows_wrong_date"))
	_now = TODAY
	screen.call(&"on_shown")
	assert_false(screen.call(&"shows_wrong_date"))
	assert_true(screen.call(&"shows_content"))
	assert_eq(screen.call(&"selected_date"), TODAY)
	_teardown(parts)


func test_first_day_of_2026_works() -> void:
	var parts: Array = _setup("2026-01-01")
	var app: AppService = parts[0]
	var screen: Control = _open(app)
	assert_false(screen.call(&"shows_wrong_date"))
	assert_true((screen.get(&"prev_button") as Button).disabled)
	assert_true((screen.get(&"next_button") as Button).disabled)
	assert_eq((screen.get(&"day_heading") as Label).text, _text(ThemeFactory.VALUE, "Today"))
	_teardown(parts)


# Refresh ---------------------------------------------------------------------------------------

func test_refresh_when_the_date_moves_to_the_next_day() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	var screen: Control = _open(app)
	_now = "2026-12-03"
	screen.call(&"on_shown")
	var grid: MonthGrid = _grid(screen)
	assert_true(grid.cell_of("2026-12-03").is_today)
	assert_false(grid.cell_of("2026-12-03").disabled, "the new day opened")
	assert_false(grid.cell_of(TODAY).is_today)
	assert_eq(screen.call(&"selected_date"), TODAY, "a selection in the past stays")
	assert_eq((screen.get(&"day_heading") as Label).text, _text(ThemeFactory.VALUE, "2 Dec 2026"))
	assert_true(grid.cell_of("2026-12-04").disabled)
	_teardown(parts)


func test_refresh_when_the_date_moves_to_the_next_month() -> void:
	var parts: Array = _setup("2026-12-31")
	var app: AppService = parts[0]
	var screen: Control = _open(app)
	assert_true((screen.get(&"next_button") as Button).disabled)
	_now = "2027-01-01"
	screen.call(&"on_shown")
	assert_false((screen.get(&"next_button") as Button).disabled, "January 2027 can be shown now")
	screen.call(&"show_next_month")
	assert_eq((screen.get(&"month_title") as Label).text, _text(ThemeFactory.VALUE, "January 2027"))
	assert_true(_grid(screen).cell_of("2027-01-01").is_today)
	_teardown(parts)


func test_refresh_when_the_date_moves_back() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	var screen: Control = _open(app)
	assert_eq(screen.call(&"selected_date"), TODAY)
	_now = "2026-11-20"
	screen.call(&"on_shown")
	assert_eq(screen.call(&"selected_date"), "2026-11-20", "a selection after today falls back to today")
	assert_eq((screen.get(&"month_title") as Label).text, _text(ThemeFactory.VALUE, "November 2026"), "and the month follows")
	assert_eq((screen.get(&"day_heading") as Label).text, _text(ThemeFactory.VALUE, "Today"))
	assert_true((screen.get(&"next_button") as Button).disabled)
	assert_true(_grid(screen).cell_of("2026-11-21").disabled)
	_teardown(parts)


func test_the_month_in_view_falls_back_when_it_leaves_the_range() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	var screen: Control = _open(app)
	_now = "2026-12-02"
	screen.call(&"show_previous_month")
	screen.call(&"select_date", "2026-11-10")
	_now = "2026-10-15"
	screen.call(&"on_shown")
	assert_eq((screen.get(&"month_title") as Label).text, _text(ThemeFactory.VALUE, "October 2026"))
	assert_eq(screen.call(&"selected_date"), "2026-10-15")
	_teardown(parts)


func test_refresh_follows_the_session_and_records() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	var screen: Control = _open(app)
	var captions: Array[Label] = screen.get(&"captions")
	assert_eq(captions[Levels.HARD].text, _text(ThemeFactory.BODY_SMALL, "Not solved yet"))
	_record(app, TODAY, Levels.HARD, 1350, 595)
	app.records_changed.emit()
	assert_eq(captions[Levels.HARD].text, _text(ThemeFactory.BODY_SMALL, "Solved: 595 points, 22:30"))
	assert_true(_grid(screen).cell_of(TODAY).state == MonthDayCell.DONE)
	_teardown(parts)


func test_it_sets_only_theme_variations() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	var screen: Control = _open(app)
	_check_no_look_overrides(screen)
	_teardown(parts)


func _check_no_look_overrides(node: Node) -> void:
	var control: Control = node as Control
	if control != null:
		for prop: Dictionary in control.get_property_list():
			var prop_name: String = prop["name"]
			if prop_name.begins_with("theme_override_colors/") or prop_name.begins_with("theme_override_fonts/") or prop_name.begins_with("theme_override_font_sizes/") or prop_name.begins_with("theme_override_styles/"):
				if control.get(prop_name) != null:
					fail("%s sets %s" % [control.name, prop_name])
	for child: Node in node.get_children():
		_check_no_look_overrides(child)


# Two columns in wide windows (DESIGN_SYSTEM.md 11.5) ---------------------------------------

func test_the_plan_for_a_narrow_content_box_is_one_centered_column() -> void:
	var plan: DailyLayout.Plan = DailyLayout.plan(Rect2(8.0, 40.0, 344.0, 700.0), 48.0, 8.0)
	assert_false(plan.wide)
	assert_eq(plan.one, Rect2(8.0, 96.0, 344.0, 644.0))
	assert_eq(plan.title, Rect2(8.0, 40.0, 344.0, 48.0))
	var broad: DailyLayout.Plan = DailyLayout.plan(Rect2(0.0, 0.0, 640.0, 400.0), 48.0, 8.0)
	assert_false(broad.wide, "640 is still one column: the two columns need 652")
	assert_eq(broad.one.size.x, 600.0, "one column at most 600 wide")
	assert_eq(broad.one.position.x, 20.0, "centered")


func test_the_plan_for_a_wide_content_box_is_two_columns_centered_as_a_group() -> void:
	assert_false(DailyLayout.wide_for(651.9))
	assert_true(DailyLayout.wide_for(652.0))
	var fold: DailyLayout.Plan = DailyLayout.plan(Rect2(8.0, 40.0, 674.0, 700.0), 48.0, 8.0)
	assert_true(fold.wide)
	assert_eq(fold.left, Rect2(8.0, 96.0, 358.0, 644.0), "674 wide: the left column is 358")
	assert_eq(fold.right, Rect2(382.0, 96.0, 300.0, 644.0), "the right column gets the rest, 300")
	assert_eq(fold.title, Rect2(8.0, 40.0, 674.0, 48.0), "the title row spans the group")
	var least: DailyLayout.Plan = DailyLayout.plan(Rect2(0.0, 0.0, 652.0, 400.0), 48.0, 8.0)
	assert_eq(least.left.size.x, 336.0)
	assert_eq(least.right.size.x, 300.0)
	var tablet: DailyLayout.Plan = DailyLayout.plan(Rect2(8.0, 0.0, 1008.0, 1000.0), 48.0, 8.0)
	assert_eq(tablet.left.size.x, 360.0, "the left column stops at 360")
	assert_eq(tablet.right.size.x, 600.0, "the right column stops at 600")
	assert_eq(tablet.left.position.x, 8.0 + (1008.0 - 976.0) / 2.0, "the group is centered")
	assert_eq(tablet.right.position.x - tablet.left.end.x, 16.0, "16 dp between the columns")


## Sizes the screen and sorts its layout at once, as a frame would.
func _resize_screen(screen: Control, size: Vector2) -> void:
	(screen as UiScreen).safe_rect_override = Rect2(Vector2.ZERO, size)
	var layout: DailyLayout = screen.get(&"layout")
	# No frame runs here: give the layout its size by hand.
	layout.set_anchors_preset(Control.PRESET_TOP_LEFT)
	layout.position = Vector2.ZERO
	layout.size = size
	layout.notification(Container.NOTIFICATION_SORT_CHILDREN)


func test_a_wide_window_moves_the_parts_into_two_columns_and_back() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	var screen: Control = _open(app)
	var one: Control = screen.get(&"one_scroll")
	var left: Control = screen.get(&"left_scroll")
	var right: Control = screen.get(&"right_scroll")
	var streak: Control = screen.get(&"streak_card")
	var month: Control = screen.get(&"month_card")
	var day: Control = screen.get(&"day_block")
	_resize_screen(screen, Vector2(360, 800))
	assert_false((screen.get(&"layout") as DailyLayout).is_wide())
	assert_eq(streak.get_parent().get_parent(), one)
	assert_eq(day.get_parent().get_parent(), one)
	assert_true(one.visible and not left.visible and not right.visible)
	_resize_screen(screen, Vector2(690, 829))
	assert_true((screen.get(&"layout") as DailyLayout).is_wide())
	assert_eq(streak.get_parent().get_parent(), left)
	assert_eq(month.get_parent().get_parent(), left)
	assert_eq(day.get_parent().get_parent(), right)
	assert_true(left.visible and right.visible and not one.visible)
	assert_eq(streak.get_index(), 0, "streak first in the left column")
	assert_eq(month.get_index(), 1, "then the month")
	_resize_screen(screen, Vector2(360, 800))
	assert_eq(streak.get_parent().get_parent(), one)
	assert_eq(streak.get_index(), 0)
	assert_eq(month.get_index(), 1)
	assert_eq(day.get_index(), 2)
	assert_eq(one.get_child(0).get_child(3).name, &"ShadowRoom", "the shadow room stays last")
	_teardown(parts)


func test_the_switch_keeps_the_selected_day_the_month_the_dialog_and_the_scroll() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	app.start_new_puzzle(Levels.HARD)
	var screen: Control = _open(app)
	_resize_screen(screen, Vector2(700, 420))
	assert_true((screen.get(&"layout") as DailyLayout).is_wide())
	screen.call(&"show_previous_month")
	screen.call(&"select_date", "2026-11-09")
	var confirm: ConfirmDialog = screen.get(&"confirm")
	(screen.get(&"level_buttons") as Array[Button])[Levels.EASY].pressed.emit()
	assert_true(confirm.is_open())
	var title: String = (screen.get(&"month_title") as Label).text
	for width: float in [640.0, 700.0, 360.0, 1000.0]:
		_resize_screen(screen, Vector2(width, 420))
		assert_eq(screen.call(&"selected_date"), "2026-11-09", "selected day kept at %.0f" % width)
		assert_eq((screen.get(&"month_title") as Label).text, title, "month kept at %.0f" % width)
		assert_true(confirm.is_open(), "dialog kept at %.0f" % width)
		assert_true(_grid(screen).cell_of("2026-11-09").is_selected(), "selected look kept at %.0f" % width)
		assert_eq((screen.get(&"day_heading") as Label).text, _text(ThemeFactory.VALUE, "9 Nov 2026"))
	assert_eq((screen.get(&"layout") as DailyLayout).is_wide(), true)
	# The dialog still works after the switch: Start new starts the Easy daily.
	confirm.confirm_button.pressed.emit()
	assert_eq(app.session.daily_date, "2026-11-09")
	assert_eq(app.session.level, Levels.EASY)
	_teardown(parts)


func test_a_wrong_date_message_shows_in_both_layouts() -> void:
	var parts: Array = _setup("2025-12-31")
	var app: AppService = parts[0]
	var screen: Control = _open(app)
	for width: float in [360.0, 800.0]:
		_resize_screen(screen, Vector2(width, 600))
		assert_true(screen.call(&"shows_wrong_date"))
		assert_false((screen.get(&"one_scroll") as Control).visible)
		assert_false((screen.get(&"left_scroll") as Control).visible)
		assert_false((screen.get(&"right_scroll") as Control).visible)
	_teardown(parts)


func test_refresh_when_the_app_comes_back_to_the_front() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	var screen: Control = _open(app)
	# Out of range selection is the case that must move; Today is selected.
	_now = "2026-12-03"
	app.app_resumed.emit()
	var grid: MonthGrid = _grid(screen)
	assert_true(grid.cell_of("2026-12-03").is_today, "the new day is today after the app resumes")
	assert_false(grid.cell_of("2026-12-03").disabled)
	assert_eq(screen.call(&"selected_date"), TODAY, "the selected date is kept")
	# The real notifications end in the same signal.
	_now = "2026-12-04"
	app.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	assert_true(grid.cell_of("2026-12-04").is_today)
	_now = "2026-12-05"
	app.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	assert_true(grid.cell_of("2026-12-05").is_today)
	_teardown(parts)
