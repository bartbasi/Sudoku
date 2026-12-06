extends UiScreen
## The play screen (GDD 3 to 12, DESIGN_SYSTEM.md 7.5 to 7.8): the HUD
## header row, PlayArea (board, pad, controller) with the level sticker in
## its band, the hint panel, the full board message and the pause menu.
##
## It drives the timer: add_time() runs in _process only while this screen
## shows with nothing over the board. The hint panel and the full board
## message do not stop it; the pause menu and any other screen do (GDD 8).
## Back opens the pause menu, and in the pause menu Back resumes.
##
## Version 1.2 (GDD 25, 26, 27 and 32.8): a strict puzzle shows its three
## mistake marks in the band beside the level sticker; Show timer off empties
## the time place and an own puzzle empties the score place (both keep the
## row's geometry); an own puzzle's hints are free and its Hint falls back to
## "no simple step"; the third mistake opens the Puzzle over screen
## Motion.PUZZLE_OVER_WAIT later, so the wrong digit and the third mark show first.
##
## The pause menu's About opens the About screen over this one, and its Buy
## me a coffee hands the support page to the browser (GDD 15.7); the puzzle
## stays paused for both, and neither does anything while a puzzle is being
## made. The coffee cup in the band, under Pause, pauses first and then
## opens the support page; it hides while the hint panel or the full board
## message covers Pause, and the pause menu and the too small message draw
## over it.
## Owner: ui-systems-dev.

const PlayAreaScene := preload("res://scenes/board/play_area.tscn")
const FULL_BOARD_TEXT: String = "The board is full, but some digits clash. Fix the marked cells."

var session: GameSession = null
var hud: PlayHud = null
var play_area: PlayArea = null
var level_sticker: Control = null
## The three lives of a strict puzzle, beside the level sticker; hidden in a
## puzzle that is not strict (GDD 25.3).
var mistake_marks: MistakeMarks = null
## The coffee cup (GDD 15.7): an icon button in a 48 dp touch area in the
## band, under Pause. coffee_button is its face.
var coffee_touch: Control = null
var coffee_button: Button = null
var hint_panel: HintPanel = null
var board_message: PanelContainer = null
var pause_menu: PauseMenu = null
## Where the hint panel and the full board message sit: the info zone.
var zone: ZoneBox = null
## Set at completion: what the completion screen will show.
var completion: CompletionResult = null


func build() -> void:
	var s: GameSkin = skin()
	session = app.session if app != null else null

	play_area = PlayAreaScene.instantiate() as PlayArea
	play_area.name = "PlayArea"
	if not is_inside_tree() or get_node_or_null(^"/root/Skins") == null:
		play_area.skin = s
	play_area.header_height = Layout.HEADER_ROW
	add_child(play_area)
	play_area.resized.connect(_place_band_items)
	# The digit keys show how many of each digit are missing (GDD 20.1). Lessons
	# never call this (ARCHITECTURE 17.6).
	play_area.set_show_counts(true)
	_apply_show_candidates()
	if app != null:
		app.settings_changed.connect(_apply_show_candidates)
		app.settings_changed.connect(_apply_header_settings)

	hud = PlayHud.new()
	hud.name = "Hud"
	hud.setup(s)
	hud.hint_pressed.connect(buy_hint)
	hud.pause_pressed.connect(show_pause)
	add_child(hud)

	# A daily puzzle's sticker reads "Daily Hard" (GDD 21.5).
	if session != null:
		level_sticker = PauseMenu.level_sticker(session, s)
	else:
		level_sticker = UiKit.sticker(ThemeFactory.STICKER, ThemeFactory.STICKER_LABEL, "", s.sticker_tilt)
	level_sticker.name = "LevelSticker"
	add_child(level_sticker)
	# Side by side the sticker is placed from its right end, so place it
	# again when its size changes (the theme or the level name arrives).
	level_sticker.minimum_size_changed.connect(_place_band_items)

	# Strict puzzles only (GDD 25.3). Never takes a tap.
	mistake_marks = MistakeMarks.new()
	mistake_marks.name = "MistakeMarks"
	mistake_marks.visible = session != null and session.strict
	add_child(mistake_marks)

	# Before the info zone and the pause menu, so both draw over it.
	var cup: UiKit.TouchTarget = UiKit.icon_button(Icons.COFFEE)
	cup.name = "Coffee"
	coffee_touch = cup
	coffee_button = cup.button
	coffee_button.name = "CoffeeButton"
	coffee_button.pressed.connect(coffee_cup)
	add_child(cup)

	zone = ZoneBox.new()
	zone.name = "InfoZone"
	add_child(zone)
	hint_panel = HintPanel.new()
	hint_panel.name = "HintPanel"
	hint_panel.setup(s)
	hint_panel.close_pressed.connect(_on_hint_close)
	zone.add_child(hint_panel)

	board_message = UiKit.panel(ThemeFactory.BOARD_MESSAGE)
	board_message.name = "BoardMessage"
	board_message.mouse_filter = Control.MOUSE_FILTER_STOP
	var message: Label = UiKit.label(ThemeFactory.BODY_SMALL, FULL_BOARD_TEXT, true)
	message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	board_message.add_child(message)
	board_message.visible = false
	zone.add_child(board_message)
	hint_panel.visibility_changed.connect(_update_cup)
	board_message.visibility_changed.connect(_update_cup)
	_update_cup()

	pause_menu = PauseMenu.new()
	pause_menu.name = "PauseMenu"
	pause_menu.setup(s)
	pause_menu.app = app
	pause_menu.resume_pressed.connect(resume)
	pause_menu.settings_pressed.connect(func() -> void: app.goto(AppService.SETTINGS))
	pause_menu.menu_pressed.connect(func() -> void: app.goto(AppService.MAIN_MENU))
	pause_menu.about_pressed.connect(_on_about)
	pause_menu.coffee_pressed.connect(_on_coffee)
	add_child(pause_menu)

	resized.connect(_layout)
	if session == null:
		return
	if app != null and app.audio != null:
		play_area.controller.audio = app.audio
	play_area.setup(session)
	play_area.controller.action_applied.connect(_on_action_applied)
	session.hint_changed.connect(_on_hint_changed)
	session.score_changed.connect(_on_score_changed)
	session.full_board_conflict.connect(_on_full_board_conflict)
	session.completed.connect(_on_completed)
	session.puzzle_over.connect(_on_puzzle_over)
	session.mistakes_changed.connect(_on_mistakes_changed)
	mistake_marks.set_count(session.mistakes, false)
	hud.bind(session)
	_apply_header_settings()
	if session.hint != null:
		hint_panel.show_hint(session.hint)
	_layout()


## Show candidates (GDD 4.5): the setting decides whether the rings and the
## mode buttons show. App switches a Cross out session to Place first.
func _apply_show_candidates() -> void:
	if app == null:
		return
	play_area.set_show_candidates(app.settings.show_candidates)
	# Light candidates (GDD 4.6): only how the ring is drawn (ARCHITECTURE 17.10).
	play_area.set_faint_candidates(app.settings.faint_candidates)


## Show timer (GDD 26) and the empty score place of an own puzzle (GDD 27.5):
## the HUD keeps its geometry, so nothing moves. Runs at once on settings_changed,
## also for the open pause menu.
func _apply_header_settings() -> void:
	if hud == null:
		return
	hud.set_time_visible(app == null or app.settings.show_timer)
	hud.set_score_visible(session == null or not session.is_own())
	if pause_menu != null and app != null:
		pause_menu.set_show_timer(app.settings.show_timer)


func _process(delta: float) -> void:
	if is_timer_running():
		session.add_time(delta)
		hud.update_time()


## The timer runs while this screen shows, the puzzle is not finished and
## the pause menu is closed (GDD 8).
func is_timer_running() -> bool:
	return session != null and not session.is_completed and not session.is_over() \
		and _is_showing() and not pause_menu.is_open()


## This screen and every parent are visible: no other screen covers it.
func _is_showing() -> bool:
	var at: Node = self
	while at != null:
		var item: CanvasItem = at as CanvasItem
		if item != null and not item.visible:
			return false
		at = at.get_parent()
	return true


## Back: opens the pause menu, or resumes from it. Ignored once the puzzle
## is finished or over and the next screen is on its way.
func handle_back() -> bool:
	if session == null or session.is_completed or session.is_over():
		return true
	if pause_menu.is_open():
		resume()
	else:
		show_pause()
	return true


## Opens the pause menu: the board hides on this frame (GDD 8). App calls it
## when the app goes to the background or loses focus.
func show_pause() -> void:
	if session == null or session.is_completed or session.is_over() or pause_menu.is_open():
		return
	play_area.visible = false
	level_sticker.visible = false
	mistake_marks.visible = false
	pause_menu.show_for(session, app == null or app.settings.show_timer)
	if app != null:
		app.save_session()


## True while the pause menu is open.
func is_paused() -> bool:
	return pause_menu != null and pause_menu.is_open()


func resume() -> void:
	if not pause_menu.is_open():
		return
	play_area.visible = true
	level_sticker.visible = true
	mistake_marks.visible = session != null and session.strict
	pause_menu.close()


func on_shown() -> void:
	hud.refresh()


## About from the pause menu opens over this screen, which hides, so the
## timer stays stopped; Back comes back to the pause menu (GDD 15.7).
func _on_about() -> void:
	if app != null and not app.is_generating():
		app.goto(AppService.ABOUT)


## The coffee cup (GDD 15.7): first exactly what Pause does (the timer
## stops, the board hides, the pause menu opens, the puzzle is saved), then
## the support page goes to the browser, so coming back shows the pause
## menu. Ignored while a puzzle is being made and once the puzzle is
## finished.
func coffee_cup() -> void:
	if app == null or app.is_generating() or session == null or session.is_completed or session.is_over():
		return
	show_pause()
	app.open_support_page()


## The cup is covered exactly when Pause is: the hint panel and the full
## board message cover the header row, so the cup hides with them, even
## where a short panel would leave the band showing.
func _update_cup() -> void:
	coffee_touch.visible = not hint_panel.visible and not board_message.visible


## Buy me a coffee from the pause menu: the puzzle is already paused.
func _on_coffee() -> void:
	if app != null and not app.is_generating():
		app.open_support_page()


## The Hint button: finds the next step and buys it (ARCHITECTURE section
## 11). NextStep.find is fast enough for the main thread.
func buy_hint() -> void:
	if session == null or not session.can_buy_hint():
		return
	_close_board_message()
	var before: int = session.score()
	# An own puzzle never gets the fallback digit (GDD 27.5): with no step to
	# show, the hint says so and marks no cell.
	var hint: Hint = NextStep.find(session.solution, session.board, not session.is_own())
	if session.buy_hint(hint):
		hud.animate_score(before, session.score())
	hud.refresh()


## Hands the completion to App at once (stats, the save deleted), then shows
## the completion screen when the board's wave is over (GDD 12).
func finish_completion() -> void:
	if completion == null or app == null:
		return
	app.goto(AppService.COMPLETION, completion)


func _on_completed(_seconds: int, _score: int) -> void:
	hint_panel.visible = false
	_close_board_message()
	hud.refresh()
	if app == null:
		return
	completion = app.on_puzzle_completed()
	if is_inside_tree():
		var wave: float = Motion.COMPLETE_WAVE + Motion.COMPLETE_STAGGER * 16.0
		get_tree().create_timer(wave).timeout.connect(finish_completion)


## The third mistake (GDD 25.4): the board is locked and App has deleted the
## save already. The Puzzle over screen opens Motion.PUZZLE_OVER_WAIT later, so
## the wrong digit and the third filled mark are seen first.
func _on_puzzle_over() -> void:
	hint_panel.visible = false
	_close_board_message()
	hud.refresh()
	if app != null and is_inside_tree():
		get_tree().create_timer(Motion.PUZZLE_OVER_WAIT).timeout.connect(open_puzzle_over)


## Opens the Puzzle over screen, unless this screen was left in the meantime.
func open_puzzle_over() -> void:
	if app == null or session == null or not session.is_over():
		return
	if app.current_screen_node() != self:
		return
	app.goto(AppService.PUZZLE_OVER)


func _on_mistakes_changed(count: int) -> void:
	mistake_marks.set_count(count, true)


func _on_action_applied(_action: BoardAction, result: ActionResult) -> void:
	# The full board message closes at the player's next action (GDD 6.3),
	# not at the placement that opened it.
	if not result.full_board_conflict:
		_close_board_message()


func _on_full_board_conflict() -> void:
	hint_panel.visible = false
	UiKit.panel_in(board_message)
	_layout()


func _close_board_message() -> void:
	UiKit.panel_out(board_message)


func _on_hint_changed(hint: Hint) -> void:
	if hint != null:
		hint_panel.show_hint(hint)
		_layout()
	else:
		UiKit.panel_out(hint_panel)
	hud.refresh()


func _on_hint_close() -> void:
	if session != null:
		session.close_hint()


func _on_score_changed(_score: int) -> void:
	hud.refresh()


## PlayArea takes the whole safe rect and lays out the arrangement of
## DESIGN_SYSTEM.md 4.11 in it (page_margin inside); the HUD, the level
## sticker and the panels follow its rects. It runs again on every resize,
## and nothing about the puzzle changes with it (GDD 2.4).
func relayout() -> void:
	_layout()


func _layout() -> void:
	if play_area == null:
		return
	var safe: Rect2 = UiKit.safe_rect_local(self)
	play_area.position = safe.position
	play_area.size = safe.size
	# Setting the same size again sends no resize, so place the rest here too.
	_place_band_items()


## The HUD sits in PlayArea's header row, mirrored when side by side. The
## band is mirrored with it: the coffee cup sits at the top of the band,
## right under Pause (the right end stacked, the left end, next to the
## board, side by side), and the level sticker at the other end, space_s
## above the board's left end (stacked) or the pad's right end (side by
## side). The hint panel and the
## full board message cover the info zone: the header row and the band, down
## to space_s above the board or the pad, never a cell.
func _place_band_items() -> void:
	if play_area == null:
		return
	var s: GameSkin = skin()
	var to_local: Transform2D = get_global_transform().affine_inverse()
	var header: Rect2 = to_local * play_area.header_rect_global()
	var side: bool = play_area.arrangement() == Layout.Arrangement.SIDE
	hud.set_mirrored(side)
	hud.position = header.position
	hud.size = header.size
	var band: Rect2 = to_local * play_area.band_rect_global()
	var sticker_size: Vector2 = level_sticker.get_combined_minimum_size()
	level_sticker.size = sticker_size
	var sticker_x: float = band.end.x - s.space_s - sticker_size.x if side else band.position.x + s.space_s
	level_sticker.position = Vector2(sticker_x, band.end.y - s.space_s - sticker_size.y)
	# The coffee cup right under Pause, at the top of the band: the right end
	# stacked, the left end (next to the board) side by side.
	_place_mistake_marks(side, band, s)
	var cup_size: Vector2 = coffee_touch.get_combined_minimum_size()
	coffee_touch.size = cup_size
	var cup_x: float = header.position.x if side else header.end.x - cup_size.x
	coffee_touch.position = Vector2(cup_x, band.position.y)
	var info: Rect2 = to_local * play_area.info_zone_rect_global()
	zone.position = info.position
	zone.size = info.size
	hint_panel.max_height = zone.size.y


## The three marks sit on the level sticker's row, space_s from its tilted
## edge, their vertical center on the sticker's center: to the right of the
## sticker stacked, to the left of it side by side, where the band is mirrored
## and the sticker is at its right end (DESIGN_SYSTEM.md 12.3).
func _place_mistake_marks(side: bool, _band: Rect2, s: GameSkin) -> void:
	var marks: Vector2 = MistakeMarks.control_size(false)
	mistake_marks.size = marks
	var center: Vector2 = level_sticker.position + level_sticker.size * 0.5
	var half: float = tilted_width(level_sticker.size, s.sticker_tilt) * 0.5
	var x: float = center.x - half - s.space_s - marks.x if side else center.x + half + s.space_s
	mistake_marks.position = Vector2(x, center.y - marks.y * 0.5)


## The width a face of size takes when tilted by tilt degrees.
static func tilted_width(size: Vector2, tilt: float) -> float:
	var angle: float = deg_to_rad(absf(tilt))
	return size.x * cos(angle) + size.y * sin(angle)
