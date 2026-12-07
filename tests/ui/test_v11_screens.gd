extends "res://tests/unit_test.gd"
## Version 1.1 on the existing screens (GDD 4.6, 12, 15.1, 20, 21; DESIGN_SYSTEM.md
## 11.2, 11.6, 11.7, 11.9, 11.10): the main menu's Daily and Scores, the new
## completion lines, trophy stickers and confetti, the daily level sticker, the
## Light candidates switch and five skins. Built with an AppService that is not
## an autoload, with a fixed date and a recorder as its link opener.

const Fx := preload("res://tests/save/save_fixtures.gd")
const TODAY: String = "2026-12-02"

var _dirs: Array[String] = []


func _app() -> AppService:
	var dir: String = Fx.fresh_dir("v11_screens")
	_dirs.append(dir)
	var app: AppService = AppService.new()
	app.save_dir = dir
	app.use_thread = false
	app.date_source = func() -> String: return TODAY
	app.load_all()
	app.settings.first_launch_answered = true
	return app


## [app, host] with the main menu showing, in a 360 by 800 host under the root.
func _setup() -> Array:
	var app: AppService = _app()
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


func _top(app: AppService) -> Control:
	return app.current_screen_node()


func _labels(node: Node) -> Array[Label]:
	var found: Array[Label] = []
	for child: Node in node.get_children():
		if child is Label:
			found.append(child as Label)
		found.append_array(_labels(child))
	return found


func _texts(node: Node) -> PackedStringArray:
	var texts: PackedStringArray = PackedStringArray()
	for label: Label in _labels(node):
		texts.append(label.text)
	return texts


func _result(level: int = Levels.HARD) -> CompletionResult:
	var result: CompletionResult = CompletionResult.new()
	result.level = level
	result.seconds = 1350
	result.points_after_hints = 420
	result.time_bonus = 175
	result.final_score = 595
	result.hints_used = 2
	return result


func _trophies(count: int) -> Array[StringName]:
	var ids: Array[StringName] = []
	for i: int in count:
		ids.append(Trophies.IDS[i])
	return ids


# Main menu -----------------------------------------------------------------------------

func test_main_menu_has_daily_and_scores_in_three_rows() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	var menu: Control = _top(app)
	var names: PackedStringArray = PackedStringArray()
	var box: Node = (menu.get(&"continue_button") as Button).get_parent()
	for row: Node in box.get_children():
		if row is Button:
			names.append(row.name)
		for child: Node in row.get_children():
			if child is Button:
				names.append(child.name)
	assert_eq(names, PackedStringArray(["Continue", "NewPuzzle", "Daily", "Lessons", "Scores", "Settings", "About"]))
	assert_eq((menu.get(&"daily_button") as Button).text, "DAILY")
	assert_eq((menu.get(&"scores_button") as Button).text, "SCORES")
	assert_eq(menu.get(&"daily_button").get_parent(), menu.get(&"new_button").get_parent(), "Daily beside New puzzle")
	assert_eq(menu.get(&"scores_button").get_parent(), menu.get(&"lessons_button").get_parent(), "Scores beside Lessons")
	assert_eq(menu.get(&"settings_button").get_parent(), menu.get(&"about_button").get_parent(), "Settings beside About")
	_teardown(parts)


func test_new_puzzle_is_primary_only_without_a_puzzle_in_progress() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	var menu: Control = _top(app)
	var new_button: Button = menu.get(&"new_button") as Button
	assert_eq(new_button.theme_type_variation, ThemeFactory.BUTTON_HALF_PRIMARY)
	assert_false((menu.get(&"continue_button") as Button).visible)
	assert_eq((menu.get(&"daily_button") as Button).theme_type_variation, ThemeFactory.BUTTON_HALF, "Daily stays secondary")
	app.start_new_puzzle(Levels.EASY)
	app.goto(AppService.MAIN_MENU)
	menu = _top(app)
	new_button = menu.get(&"new_button") as Button
	assert_true((menu.get(&"continue_button") as Button).visible)
	assert_eq(new_button.theme_type_variation, ThemeFactory.BUTTON_HALF, "secondary with Continue")
	assert_eq((menu.get(&"continue_button") as Button).theme_type_variation, ThemeFactory.BUTTON_PRIMARY)
	_teardown(parts)


func test_daily_and_scores_open_their_screens() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	var menu: Control = _top(app)
	(menu.get(&"daily_button") as Button).pressed.emit()
	if ResourceLoader.exists("res://scenes/ui/daily_screen.tscn"):
		assert_eq(app.current_screen(), AppService.DAILY, "Daily opens the Daily screen")
		app.go_back()
	else:
		assert_eq(app.current_screen(), AppService.MAIN_MENU, "no Daily scene yet: nothing happens")
	assert_eq(app.current_screen(), AppService.MAIN_MENU)
	menu = _top(app)
	(menu.get(&"scores_button") as Button).pressed.emit()
	if ResourceLoader.exists("res://scenes/ui/records_screen.tscn"):
		assert_eq(app.current_screen(), AppService.RECORDS, "Scores opens the records screen")
		app.go_back()
	else:
		assert_eq(app.current_screen(), AppService.MAIN_MENU, "no records scene yet: nothing happens")
	assert_eq(app.current_screen(), AppService.MAIN_MENU)
	_teardown(parts)


func test_stats_goes_to_the_records_screen_when_it_exists() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	app.goto(AppService.STATS)
	if ResourceLoader.exists("res://scenes/ui/records_screen.tscn"):
		assert_eq(app.current_screen(), AppService.RECORDS, "Stats opens the records screen")
	else:
		assert_eq(app.current_screen(), AppService.STATS, "the old stats scene until then")
	_teardown(parts)


# Completion ----------------------------------------------------------------------------

func test_completion_without_the_new_lines_is_the_old_receipt() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	app.goto(AppService.COMPLETION, _result())
	var screen: Control = _top(app)
	assert_eq(screen.get(&"rank_value"), null, "no place line")
	assert_eq(screen.get(&"daily_value"), null, "no daily line")
	assert_eq(screen.get(&"streak_value"), null, "no streak line")
	assert_true(screen.find_child("V11Rule", true, false) == null, "no rule under the old rows")
	assert_eq((screen.get(&"trophy_stickers") as Array).size(), 0)
	assert_eq(screen.get(&"more_sticker"), null)
	assert_true(screen.find_child("Trophies", true, false) == null, "no sticker area")
	_teardown(parts)


func test_completion_top_10_place_with_and_without_a_medal() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	for rank: int in [1, 2, 3, 4, 10]:
		var result: CompletionResult = _result()
		result.rank = rank
		app.goto(AppService.COMPLETION, result)
		var screen: Control = _top(app)
		var value: Label = screen.get(&"rank_value") as Label
		assert_true(value != null, "place %d shows" % rank)
		assert_eq(value.text, "%d in Hard" % rank)
		assert_true(_texts(screen).has(ThemeFactory.display_text(ThemeFactory.CAPTION, "Top 10 place")))
		assert_true(screen.find_child("V11Rule", true, false) != null, "a rule closes the old rows")
		if rank <= 3:
			assert_true(screen.get(&"rank_medal") != null, "a medal for place %d" % rank)
		else:
			assert_eq(screen.get(&"rank_medal"), null, "no medal for place %d" % rank)
	for rank: int in [0, 11, -1]:
		var result: CompletionResult = _result()
		result.rank = rank
		app.goto(AppService.COMPLETION, result)
		assert_eq(_top(app).get(&"rank_value"), null, "rank %d shows nothing" % rank)
	_teardown(parts)


func test_completion_daily_lines() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	var result: CompletionResult = _result()
	result.daily_date = "2026-12-02"
	result.streak = 4
	app.goto(AppService.COMPLETION, result)
	var screen: Control = _top(app)
	assert_eq((screen.get(&"daily_value") as Label).text, "2 Dec 2026")
	assert_eq((screen.get(&"streak_value") as Label).text, "4 days")
	assert_eq(screen.get(&"rank_value"), null, "no place without a rank")
	assert_true(_texts(screen).has(ThemeFactory.display_text(ThemeFactory.CAPTION, "Daily puzzle")))
	assert_true(_texts(screen).has(ThemeFactory.display_text(ThemeFactory.CAPTION, "Daily streak")))
	result = _result()
	result.daily_date = "2026-12-02"
	result.streak = 1
	app.goto(AppService.COMPLETION, result)
	assert_eq((_top(app).get(&"streak_value") as Label).text, "1 day", "one day, singular")
	result = _result()
	result.daily_date = "2026-11-20"
	result.streak = 0
	app.goto(AppService.COMPLETION, result)
	screen = _top(app)
	assert_eq((screen.get(&"daily_value") as Label).text, "20 Nov 2026")
	assert_eq(screen.get(&"streak_value"), null, "the streak line shows only from 1")
	result = _result()
	result.streak = 5
	app.goto(AppService.COMPLETION, result)
	screen = _top(app)
	assert_eq(screen.get(&"daily_value"), null, "an ordinary puzzle has no daily line")
	assert_eq(screen.get(&"streak_value"), null, "and no streak line")
	_teardown(parts)


func test_completion_rank_and_daily_lines_together_in_order() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	var result: CompletionResult = _result()
	result.rank = 3
	result.daily_date = "2026-12-02"
	result.streak = 4
	app.goto(AppService.COMPLETION, result)
	var screen: Control = _top(app)
	var rank: Node = screen.find_child("Rank", true, false)
	var daily: Node = screen.find_child("Daily", true, false)
	var streak: Node = screen.find_child("Streak", true, false)
	assert_eq(rank.get_index() + 1, daily.get_index(), "Daily puzzle right under Top 10 place")
	assert_eq(daily.get_index() + 1, streak.get_index(), "Daily streak right under Daily puzzle")
	var hints_line: Node = (screen.get(&"hints_value") as Label).get_parent()
	assert_true(hints_line.get_index() < rank.get_index(), "after the old rows")
	_teardown(parts)


func _sticker_texts(screen: Control) -> PackedStringArray:
	var texts: PackedStringArray = PackedStringArray()
	for sticker: Control in screen.get(&"trophy_stickers"):
		var labels: Array[Label] = _labels(sticker)
		texts.append(labels[0].text)
	return texts


func test_completion_trophy_stickers_and_their_limit() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	# 4 trophies or fewer: every name shows. 5 or more: three names and "And N
	# more", N at least 2 (DESIGN_SYSTEM.md 11.6).
	for count: int in [0, 1, 2, 3, 4, 5, 7, 9]:
		var result: CompletionResult = _result()
		result.new_trophies = _trophies(count)
		app.goto(AppService.COMPLETION, result)
		var screen: Control = _top(app)
		var shown: int = count if count <= 4 else 3
		assert_eq((screen.get(&"trophy_stickers") as Array).size(), shown, "%d earned, %d stickers" % [count, shown])
		var texts: PackedStringArray = _sticker_texts(screen)
		for i: int in shown:
			var expected: String = ThemeFactory.display_text(ThemeFactory.STICKER_LABEL, "New trophy: %s" % Trophies.title_of(Trophies.IDS[i]))
			assert_eq(texts[i], expected, "sticker %d in Trophies order" % i)
		var more: Control = screen.get(&"more_sticker") as Control
		if count > 4:
			assert_true(more != null, "an And N more sticker")
			assert_true(count - 3 >= 2, "N is at least 2")
			assert_eq(_labels(more)[0].text, ThemeFactory.display_text(ThemeFactory.CELEBRATE_STICKER_LABEL, "And %d more" % (count - 3)))
		else:
			assert_eq(more, null, "no more sticker with four trophies or fewer")
	_teardown(parts)


func test_completion_trophy_stickers_come_before_the_receipt() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	var result: CompletionResult = _result()
	result.new_trophies = _trophies(4)
	app.goto(AppService.COMPLETION, result)
	var screen: Control = _top(app)
	var body: Node = screen.find_child("ReceiptBody", true, false)
	# 1.2 (GDD 32.4): the stars row comes first, then the stickers, then the receipt.
	assert_eq(body.get_child(0).name, &"StarsBox", "the stars row is the first thing in the scroll")
	assert_eq(body.get_child(1).name, &"Trophies", "the stickers follow the stars")
	assert_eq(body.get_child(2).name, &"Receipt", "the receipt follows")
	var holder: VBoxContainer = body.get_child(1).get_child(0) as VBoxContainer
	assert_eq(holder.get_theme_constant(&"separation"), roundi((screen as UiScreen).skin().space_s), "8 dp between stickers since 1.2 (ARCHITECTURE 18.12)")
	assert_eq(UiSizes.TROPHY_BADGE, 24.0)
	# Sticker i slams in at TROPHY_STAGGER x (i + 1); its room is there from the first frame.
	for sticker: Control in screen.get(&"trophy_stickers"):
		assert_true(sticker.get_parent().custom_minimum_size.y > 0.0, "its room is kept from the first frame")
	_teardown(parts)


func test_completion_trophy_sticker_holds_an_earned_badge_and_wraps() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	var result: CompletionResult = _result()
	result.new_trophies = [&"streak_3"]
	app.goto(AppService.COMPLETION, result)
	var screen: Control = _top(app)
	var sticker: Control = (screen.get(&"trophy_stickers") as Array)[0] as Control
	var badges: Array[Node] = sticker.find_children("*", "BadgeView", true, false)
	assert_eq(badges.size(), 1)
	assert_true((badges[0] as BadgeView).earned)
	assert_eq((badges[0] as BadgeView).trophy_id, &"streak_3")
	var label: Label = _labels(sticker)[0]
	assert_eq(label.autowrap_mode, TextServer.AUTOWRAP_WORD_SMART, "the longest title wraps")
	# At the smallest window the column is 272 dp wide: the label gets 204.
	var body: Control = screen.find_child("ReceiptBody", true, false) as Control
	body.size = Vector2(272.0, body.size.y)
	screen.call(&"_fit_receipt")
	assert_true(label.custom_minimum_size.x <= UiSizes.TROPHY_LABEL_W, "the label is at most 204 dp wide")
	_teardown(parts)


func test_completion_confetti_is_thrown_once_and_never_takes_a_tap() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	app.goto(AppService.COMPLETION, _result())
	var screen: Control = _top(app)
	var confetti: Confetti = screen.get(&"confetti") as Confetti
	assert_true(confetti != null, "the screen has confetti")
	# The test runner has no running tree, where the screen throws nothing; the
	# throw itself is checked in a running tree by window_check.gd.
	assert_eq(confetti.mouse_filter, Control.MOUSE_FILTER_IGNORE, "never takes a tap")
	assert_eq(confetti.focus_mode, Control.FOCUS_NONE)
	assert_eq(screen.get_child(screen.get_child_count() - 1), confetti, "the last child, so it draws on top")
	confetti.burst()
	assert_true(confetti.is_running(), "it can be thrown")
	# The buttons work from the first frame, with the confetti flying.
	assert_false((screen.get(&"play_again_button") as Button).disabled)
	(screen.get(&"play_again_button") as Button).pressed.emit()
	assert_true(app.has_puzzle_in_progress(), "Play again works at once")
	_teardown(parts)


func test_completion_confetti_does_not_start_again_when_the_screen_comes_back() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	app.goto(AppService.COMPLETION, _result())
	var screen: Control = _top(app)
	var confetti: Confetti = screen.get(&"confetti") as Confetti
	confetti.burst()
	for i: int in 40:
		confetti.advance(0.1)
	assert_false(confetti.is_running(), "it ends by itself")
	# About opens over the completion screen and Back returns to it.
	app.goto(AppService.ABOUT)
	app.go_back()
	assert_eq(_top(app), screen, "the same screen")
	assert_false(confetti.is_running(), "no second burst")
	screen.call(&"on_shown")
	assert_false(confetti.is_running(), "no second burst on_shown")
	_teardown(parts)


func test_play_again_after_a_daily_puzzle_starts_an_ordinary_one() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	var result: CompletionResult = _result(Levels.MEDIUM)
	result.daily_date = "2026-11-20"
	result.streak = 2
	app.goto(AppService.COMPLETION, result)
	(_top(app).get(&"play_again_button") as Button).pressed.emit()
	assert_true(app.has_puzzle_in_progress())
	assert_eq(app.session.level, Levels.MEDIUM, "at the same level")
	assert_eq(app.session.daily_date, "", "an ordinary puzzle")
	_teardown(parts)


func test_completion_menu_and_back_keep_their_behavior() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	var result: CompletionResult = _result()
	result.rank = 1
	result.new_trophies = _trophies(2)
	app.goto(AppService.COMPLETION, result)
	(_top(app).get(&"menu_button") as Button).pressed.emit()
	assert_eq(app.current_screen(), AppService.MAIN_MENU)
	app.goto(AppService.COMPLETION, result)
	app.go_back()
	assert_eq(app.current_screen(), AppService.MAIN_MENU)
	_teardown(parts)


# Play screen ---------------------------------------------------------------------------

func _sticker_label_text(sticker: Control) -> String:
	return _labels(sticker)[0].text


func test_daily_level_sticker_reads_daily_and_the_level() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	app.start_daily("2026-11-20", Levels.HARD)
	app.goto(AppService.PLAY)
	var screen: Control = _top(app)
	var sticker: Control = screen.get(&"level_sticker") as Control
	assert_eq(_sticker_label_text(sticker), ThemeFactory.display_text(ThemeFactory.CELEBRATE_STICKER_LABEL, "Daily Hard"))
	var face: PanelContainer = sticker.get_node(^"Face") as PanelContainer
	assert_eq(face.theme_type_variation, ThemeFactory.CELEBRATE_STICKER, "the pink sticker")
	assert_eq(sticker.find_children("*", "IconView", true, false).size(), 1, "with a calendar icon")
	assert_eq((sticker.find_children("*", "IconView", true, false)[0] as IconView).icon, Icons.CALENDAR)
	# The pause menu shows the same sticker.
	screen.call(&"show_pause")
	var pause: PauseMenu = screen.get(&"pause_menu") as PauseMenu
	var paused: Control = pause.level_box.get_child(0) as Control
	assert_eq(_sticker_label_text(paused), _sticker_label_text(sticker))
	assert_eq((paused.get_node(^"Face") as PanelContainer).theme_type_variation, ThemeFactory.CELEBRATE_STICKER)
	_teardown(parts)


func test_ordinary_level_sticker_is_the_level_alone() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	app.start_new_puzzle(Levels.MEDIUM)
	app.goto(AppService.PLAY)
	var screen: Control = _top(app)
	var sticker: Control = screen.get(&"level_sticker") as Control
	assert_eq(UiKit.sticker_label(sticker).text, "MEDIUM")
	assert_eq((sticker.get_node(^"Face") as PanelContainer).theme_type_variation, ThemeFactory.STICKER)
	screen.call(&"show_pause")
	var pause: PauseMenu = screen.get(&"pause_menu") as PauseMenu
	assert_eq(UiKit.sticker_label(pause.level_box.get_child(0) as Control).text, "MEDIUM")
	_teardown(parts)


func test_play_screen_turns_the_pad_counts_on() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	app.start_new_puzzle(Levels.EASY)
	app.goto(AppService.PLAY)
	var area: PlayArea = _top(app).get(&"play_area") as PlayArea
	assert_true(area.controller.show_counts, "counts on in a puzzle")
	var missing: int = 0
	for digit: int in range(1, 10):
		assert_true(area.pad.remaining(digit) >= 0, "digit %d shows a count" % digit)
		missing += area.pad.remaining(digit)
	var empty: int = 0
	for cell: int in Sudoku.CELLS:
		if app.session.board.digit(cell) == 0:
			empty += 1
	assert_eq(missing, empty, "the counts add up to the empty cells")
	_teardown(parts)


func test_play_screen_applies_light_candidates_on_open_and_on_change() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	app.start_new_puzzle(Levels.EASY)
	app.goto(AppService.PLAY)
	var area: PlayArea = _top(app).get(&"play_area") as PlayArea
	assert_false(area.view.faint_ring, "off by default")
	app.set_faint_candidates(true)
	assert_true(area.view.faint_ring, "on at once, with the puzzle open")
	app.goto(AppService.MAIN_MENU)
	app.goto(AppService.PLAY)
	area = _top(app).get(&"play_area") as PlayArea
	assert_true(area.view.faint_ring, "applied when the screen opens")
	app.set_show_candidates(false)
	assert_true(area.view.faint_ring, "kept with Show candidates off")
	app.set_faint_candidates(false)
	assert_false(area.view.faint_ring)
	_teardown(parts)


# Settings ------------------------------------------------------------------------------

func test_settings_light_candidates_row() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	app.goto(AppService.SETTINGS)
	var screen: Control = _top(app)
	var switch: CheckButton = screen.get(&"faint_candidates_switch") as CheckButton
	assert_eq(switch.text, ThemeFactory.display_text(ThemeFactory.HEADING, "Light candidates"))
	assert_eq(switch.theme_type_variation, ThemeFactory.SWITCH)
	assert_false(switch.button_pressed, "off by default")
	var line: Label = switch.get_parent().get_child(1) as Label
	assert_eq(line.text, "Draws the candidate ring in light grey, so the big digits stand out. Your marks stay.")
	assert_eq(line.theme_type_variation, ThemeFactory.BODY_MUTED)
	var rows: Node = (screen.find_child("Sound", true, false) as Control).get_parent()
	var names: PackedStringArray = PackedStringArray()
	for child: Node in rows.get_children():
		names.append(child.name)
	var at: int = names.find("ShowCandidates")
	assert_eq(names[at + 1], "LightCandidates", "between Show candidates and Auto Cross")
	assert_eq(names[at + 2], "AutoCross")
	switch.button_pressed = true
	assert_true(app.settings.faint_candidates, "the switch sets the setting")
	assert_true(app.settings.sound and app.settings.show_candidates and not app.settings.auto_cross, "nothing else changed")
	app.set_faint_candidates(false)
	assert_false(switch.button_pressed, "the switch follows the setting")
	_teardown(parts)


func test_settings_light_candidates_is_saved() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	app.goto(AppService.SETTINGS)
	(_top(app).get(&"faint_candidates_switch") as CheckButton).button_pressed = true
	var again: AppService = AppService.new()
	again.save_dir = app.save_dir
	again.use_thread = false
	again.load_all()
	assert_true(again.settings.faint_candidates, "still on after a restart")
	again.free()
	_teardown(parts)


func test_settings_has_five_skins_in_two_columns_and_switches_to_each() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	app.goto(AppService.SETTINGS)
	var screen: Control = _top(app)
	var skins: Dictionary = screen.get(&"skin_buttons")
	assert_eq(skins.size(), 5)
	var grid: GridContainer = screen.find_child("Skins", true, false) as GridContainer
	assert_eq(grid.columns, 2, "two columns")
	assert_eq(grid.get_child_count(), 5)
	for i: int in 5:
		assert_eq(String(grid.get_child(i).name), String(Settings.SKIN_IDS[i]), "in the order of Settings.SKIN_IDS")
	assert_true((skins[&"pop_light"] as Button).button_pressed, "Light first and selected")
	for id: StringName in Settings.SKIN_IDS:
		(skins[id] as Button).pressed.emit()
		assert_eq(app.settings.skin_id, id, "switched to %s" % id)
		assert_eq(app.current_skin().id, id)
		for other: StringName in Settings.SKIN_IDS:
			assert_eq((skins[other] as Button).button_pressed, other == id, "only %s is selected" % id)
	_teardown(parts)


func test_settings_skin_names_are_light_dark_mint_grape_ocean() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	app.goto(AppService.SETTINGS)
	var names: PackedStringArray = PackedStringArray()
	var grid: Node = _top(app).find_child("Skins", true, false)
	for card: Node in grid.get_children():
		var texts: PackedStringArray = _texts(card)
		names.append(texts[0])
	assert_eq(names, PackedStringArray([
		ThemeFactory.display_text(ThemeFactory.HEADING, "Light"), ThemeFactory.display_text(ThemeFactory.HEADING, "Dark"),
		ThemeFactory.display_text(ThemeFactory.HEADING, "Mint"), ThemeFactory.display_text(ThemeFactory.HEADING, "Grape"),
		ThemeFactory.display_text(ThemeFactory.HEADING, "Ocean")]))
	_teardown(parts)


func test_reset_dialog_names_scores() -> void:
	var parts: Array = _setup()
	var app: AppService = parts[0]
	app.goto(AppService.SETTINGS)
	var screen: Control = _top(app)
	(screen.get(&"reset_button") as Button).pressed.emit()
	var confirm: ConfirmDialog = screen.get(&"confirm") as ConfirmDialog
	assert_true(confirm.is_open())
	assert_eq(confirm.body.text, "Reset all stats and scores? This cannot be undone.")
	_teardown(parts)
