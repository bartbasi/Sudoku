extends SceneTree
## Layout checks for the two 1.1 screens, the Scores screen (three tabs, the
## trophy detail) and the Daily screen (one and two columns, months of 28, 30
## and 31 days, the wrong date message, the confirm dialog), on the window
## shapes of DESIGN_SYSTEM.md 4.11 and 4.10, in a running scene tree. Not a
## test file: tests/ui/test_window_layout_v11.gd runs this script as a child
## process, as test_window_layout.gd runs window_check.gd. Run it alone with:
##
##   timeout 600 godot --headless --path . --script res://tests/ui/window_check_v11.gd
##
## Every window checks both screens in Pop light; a few windows also check all
## five skins. The checks: everything inside the safe rect (sideways inside
## its scroll for scrolled content), every child inside its parent, nothing
## tappable under 48 by 48 dp (the day cells are 48 tall and at least 41 wide,
## the named exception of 4.4), no text clipped or on another text, no
## horizontal scrolling, no scroll bar over content, the dialogs inside the
## window with their buttons reachable, and Back from every state. Prints one
## line per failure and exits 0 only when every check passes. Saves go to
## user://window_check_v11, which is wiped before and after.
## Owner: ui-systems-dev.

const Fx := preload("res://tests/save/save_fixtures.gd")
const Model := preload("res://tools/design/layout_model.gd")
## Rects may touch; anything closer than this counts as an overlap.
const SLACK: float = 0.5
const SETTLE_FRAMES: int = 4
const WATCHDOG_SECONDS: float = 560.0
const DEC_END: String = "2026-12-31"
const DEFAULT_TODAY: String = "2026-12-02"
## Windows that also run every skin (the first words of their labels).
const SKIN_WINDOWS: Array[String] = ["320 x 568", "360 x 800", "inner top half", "Fold5 inner 690 x 829"]

## A folder of this run alone (process id and tick count), so two runs at once never share files.
var SAVE_DIR: String = "user://window_check_v11_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
var _failures: PackedStringArray = PackedStringArray()
var _checks: int = 0
var _app: AppService = null
var _host: Control = null
var _skin: GameSkin = null
var _today: String = DEFAULT_TODAY


class Shape extends RefCounted:
	var label: String
	var size: Vector2
	var safe: Rect2
	var expected: int = -1


func _initialize() -> void:
	create_timer(WATCHDOG_SECONDS).timeout.connect(func() -> void:
		print("window_check_v11: FAIL timed out after %d s" % int(WATCHDOG_SECONDS))
		quit(2))
	_run.call_deferred()


func _run() -> void:
	Fx.wipe(SAVE_DIR)
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	var windows: Array[Shape] = _shapes()
	for window: Shape in windows:
		await _scores_all(window, &"pop_light")
		await _daily_all(window, &"pop_light")
		await _check_back(window)
	for window: Shape in windows:
		if not _runs_skins(window):
			continue
		for id: StringName in Settings.SKIN_IDS:
			if id == &"pop_light":
				continue
			await _scores_all(window, id)
			await _daily_all(window, id)
	await _check_switch()
	_end_app()
	Fx.wipe(SAVE_DIR)
	for line: String in _failures:
		print("FAIL ", line)
	print("window_check_v11: %d checks, %d failed" % [_checks, _failures.size()])
	quit(0 if _failures.is_empty() else 1)


func _runs_skins(window: Shape) -> bool:
	for prefix: String in SKIN_WINDOWS:
		if window.label.contains(prefix):
			return true
	return false


# Checks and helpers -----------------------------------------------------------------

func _ok(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)


func _inside(inner: Rect2, outer: Rect2) -> bool:
	return outer.grow(SLACK).encloses(inner)


func _overlap(a: Rect2, b: Rect2) -> bool:
	return a.grow(-SLACK).intersects(b.grow(-SLACK))


func _local(global: Rect2) -> Rect2:
	return _host.get_global_transform().affine_inverse() * global


func _rect(node: Control) -> Rect2:
	return _host.get_global_transform().affine_inverse() * node.get_global_rect()


func _touch(button: Control) -> Rect2:
	var parent: Control = button.get_parent() as Control
	if parent != null and parent.get(&"button") == button:
		return _rect(parent)
	return _rect(button)


func _shape(label: String, w: float, h: float, top: float, bottom: float, expected: int) -> Shape:
	var out: Shape = Shape.new()
	out.label = label
	out.size = Vector2(w, h)
	out.safe = Rect2(0.0, top, w, h - top - bottom)
	out.expected = expected
	return out


func _shapes() -> Array[Shape]:
	var out: Array[Shape] = []
	var all: Array = Model.screens()
	all.append_array(Model.window_screens())
	for s: Model.Screen in all:
		if s.expected != Layout.Arrangement.TOO_SMALL:
			out.append(_shape(s.label, s.w, s.h, s.top, s.bottom, s.expected))
	return out


## A fresh app and host for window in the given skin, with no puzzle, the offer
## answered and the clock at today.
func _new_app(window: Shape, skin_id: StringName = &"pop_light", today: String = DEFAULT_TODAY) -> void:
	_end_app()
	Fx.wipe(SAVE_DIR)
	_today = today
	_app = AppService.new()
	_app.save_dir = SAVE_DIR
	_app.use_thread = false
	_app.date_source = func() -> String: return _today
	_app.load_all()
	_app.settings.first_launch_answered = true
	_app.skins = root.get_node_or_null(^"Skins")
	_app.set_skin(skin_id)
	_skin = _app.current_skin()
	_host = Control.new()
	_host.name = "WindowCheckHost"
	_host.theme = ThemeFactory.build(_skin)
	_host.size = window.size
	root.add_child(_host)
	_app.attach_host(_host)


func _end_app() -> void:
	if _host != null:
		root.remove_child(_host)
		_host.free()
		_host = null
	if _app != null:
		_app.free()
		_app = null


func _fit(window: Shape) -> Control:
	var screen: UiScreen = _app.current_screen_node() as UiScreen
	screen.safe_rect_override = window.safe
	_app.apply_window(window.safe)
	await _settle(screen)
	return screen


func _settle(screen: Control) -> void:
	screen.position = Vector2.ZERO
	for tween: Tween in get_processed_tweens():
		tween.kill()
	screen.modulate.a = 1.0
	for i: int in SETTLE_FRAMES:
		await process_frame
	await process_frame


## A dialog's appear motion was cut short by the settle: put it at rest.
func _rest(dialog_parts: Array) -> void:
	for item: Variant in dialog_parts:
		var node: CanvasItem = item as CanvasItem
		if node != null:
			node.modulate.a = 1.0
			node.set(&"scale", Vector2.ONE)


func _where(window: Shape, skin_id: StringName, what: String) -> String:
	var tag: String = "" if skin_id == &"pop_light" else " [%s]" % skin_id
	return "%s%s, %s" % [window.label, tag, what]


# The generic scan ---------------------------------------------------------------------

func _collect(node: Node, out: Array[Control]) -> void:
	for child: Node in node.get_children():
		var control: Control = child as Control
		if control == null or not control.visible:
			continue
		out.append(control)
		_collect(control, out)


func _scroller_of(control: Control, roots: Array) -> ScrollContainer:
	var at: Node = control.get_parent()
	while at != null and not roots.has(at):
		if at is ScrollContainer:
			return at as ScrollContainer
		at = at.get_parent()
	return null


## Everything under the roots: inside the safe rect (sideways inside its scroll
## when scrolled), inside its parent, tappable things 48 by 48 or more, text
## that fits its box and stays off other text, no scroll bar over content.
func _scan(roots: Array, window: Shape, where: String) -> void:
	var all: Array[Control] = []
	for item: Variant in roots:
		_collect(item as Node, all)
	var labels: Array[Label] = []
	var seen_rects: Array[Rect2] = []
	var buttons: Array[Button] = []
	for control: Control in all:
		var rect: Rect2 = _rect(control)
		if rect.size.x <= 0.0 or rect.size.y <= 0.0:
			continue
		var tilted: bool = not is_zero_approx(control.rotation)
		if tilted:
			rect = _local(control.get_global_transform() * Rect2(Vector2.ZERO, control.size))
		var scroller: ScrollContainer = _scroller_of(control, roots)
		if scroller != null:
			var view: Rect2 = _rect(scroller)
			_ok(rect.position.x >= view.position.x - SLACK and rect.end.x <= view.end.x + SLACK,
				"%s: %s %s sticks out sideways from its scroll %s" % [where, control.name, rect, view])
		else:
			_ok(_inside(rect, window.safe), "%s: %s %s inside the safe rect %s" % [where, control.name, rect, window.safe])
		var parent: Control = control.get_parent() as Control
		if parent != null and not roots.has(parent) and not tilted:
			var parent_rect: Rect2 = _rect(parent)
			if parent is ScrollContainer:
				_ok(rect.position.x >= parent_rect.position.x - SLACK and rect.end.x <= parent_rect.end.x + SLACK,
					"%s: %s %s wider than its scroll %s" % [where, control.name, rect, parent_rect])
			else:
				_ok(_inside(rect, parent_rect), "%s: %s %s sticks out of its parent %s %s" % [where, control.name, rect, parent.name, parent_rect])
		if control is ScrollContainer:
			_check_scroll(control as ScrollContainer, window, where)
		if control is Label:
			var label: Label = control as Label
			var need: Vector2 = label.get_combined_minimum_size()
			_ok(need.x <= rect.size.x + SLACK and need.y <= rect.size.y + SLACK, "%s: the text '%s' needs %s but has %s (clipped)" % [where, label.text, need, rect.size])
			var seen: Rect2 = rect if scroller == null else rect.intersection(_rect(scroller))
			if seen.has_area() and seen.intersects(window.safe):
				labels.append(label)
				seen_rects.append(seen)
		elif control is Button:
			var button: Button = control as Button
			buttons.append(button)
			var holds: Vector2 = button.get_combined_minimum_size()
			_ok(holds.x <= rect.size.x + SLACK, "%s: the button '%s' %s needs %.1f wide, has %.1f" % [where, button.name, button.text, holds.x, rect.size.x])
	_check_touch_areas(buttons, where)
	_check_text_overlap(labels, seen_rects, where)


func _check_scroll(scroll: ScrollContainer, window: Shape, where: String) -> void:
	var view: Rect2 = _rect(scroll)
	_ok(_inside(view, window.safe) or _scroll_in_dialog(scroll), "%s: the scroll %s inside the safe rect" % [where, view])
	_ok(scroll.horizontal_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED, "%s: %s does not scroll sideways" % [where, scroll.name])
	if scroll.get_child_count() == 0:
		return
	var content: Control = scroll.get_child(0) as Control
	if content == null or not content.visible:
		return
	var inner: Rect2 = _rect(content)
	_ok(inner.size.x <= view.size.x + SLACK, "%s: %s content %.1f wider than the scroll %.1f" % [where, scroll.name, inner.size.x, view.size.x])
	var bar: VScrollBar = scroll.get_v_scroll_bar()
	if bar.visible:
		var bar_rect: Rect2 = _rect(bar)
		_ok(inner.end.x <= bar_rect.position.x + SLACK, "%s: the scroll bar %s sits over the content of %s (ends at %.1f)" % [where, bar_rect, scroll.name, inner.end.x])


func _scroll_in_dialog(scroll: ScrollContainer) -> bool:
	return scroll.get_parent() != null and scroll.get_parent().get_parent() is PanelContainer


func _check_touch_areas(buttons: Array[Button], where: String) -> void:
	var rects: Array[Rect2] = []
	var names: Array[String] = []
	for button: Button in buttons:
		if button is MonthDayCell:
			var cell: Rect2 = _rect(button)
			_ok(cell.size.y >= Layout.TOUCH_MIN - SLACK and cell.size.x >= DailySizes.DAY_MIN_W - SLACK, "%s: day cell %s is 48 tall and 41 wide or more" % [where, cell.size])
			continue
		var touch: Rect2 = _touch(button)
		_ok(touch.size.x >= Layout.TOUCH_MIN - SLACK and touch.size.y >= Layout.TOUCH_MIN - SLACK, "%s: %s touch area %s is 48 by 48 or more" % [where, button.name, touch.size])
		for i: int in rects.size():
			_ok(not _overlap(touch, rects[i]), "%s: %s %s overlaps %s %s" % [where, button.name, touch, names[i], rects[i]])
		rects.append(touch)
		names.append(String(button.name))


## Text on text: the parts of two labels that show (a label in a scroll is cut
## to the scroll's view) never overlap. One check per label.
func _check_text_overlap(labels: Array[Label], seen: Array[Rect2], where: String) -> void:
	for i: int in labels.size():
		_checks += 1
		for j: int in range(i + 1, labels.size()):
			if _overlap(seen[i], seen[j]):
				_failures.append("%s: the text '%s' %s overlaps '%s' %s" % [where, labels[i].text, seen[i], labels[j].text, seen[j]])


func _check_back_button(screen: Control, window: Shape, where: String) -> void:
	var back: Control = screen.find_child("Back", true, false) as Control
	_ok(back != null and _inside(_rect(back), window.safe), "%s: the title row's Back inside the safe rect" % where)
	if back != null:
		_ok(_rect(back).size.x >= Layout.TOUCH_MIN - SLACK and _rect(back).size.y >= Layout.TOUCH_MIN - SLACK, "%s: Back is 48 by 48" % where)


# Scores -------------------------------------------------------------------------------

func _fill_scores(full: bool) -> void:
	if not full:
		return
	var dates: Array[String] = ["2026-11-30", "2026-05-30", "2026-09-28", "", "2026-11-20", "2026-12-01", "2026-10-12", "2026-07-04", "2026-08-22", "2026-03-30"]
	for level: int in Levels.COUNT:
		var top: int = Scoring.points(level) * 2
		for i: int in 10:
			var entry: ScoreEntry = ScoreEntry.new()
			entry.level = level
			entry.score = top - 3 - i * (top / 25)
			entry.seconds = 3700 - i * 130
			entry.hints = clampi(5 - i % 6, 0, 5)
			entry.date = dates[i]
			entry.daily = i % 3 == 1
			_app.scoreboard.add(entry)
	for id: StringName in Trophies.IDS:
		_app.trophies.award(id, "2026-12-02")
	_app.stats.record_start(Levels.EASY)
	_app.stats.record_completion(Levels.EASY, 410, 552)
	_app.stats.record_start(Levels.EXPERT)
	_app.stats.record_completion(Levels.EXPERT, 1997, 3700)


## The engine caps hints at 5, so a row of 12 hints is put on a row by hand.
func _stress_rows(body: ScoresTopBody) -> void:
	for info: Dictionary in body.rows:
		var detail: Label = info["detail"] as Label
		detail.text = "Beginner, 1:01:40, 12 hints, 30 May 2026"
		(info["score"] as Label).text = "1997"


func _open_scores(window: Shape, skin_id: StringName, full: bool, payload: Variant = null) -> Control:
	_new_app(window, skin_id)
	_fill_scores(full)
	_app.goto(AppService.RECORDS, payload)
	return await _fit(window)


func _scan_scores(screen: Control, window: Shape, where: String) -> void:
	var detail: TrophyDialog = screen.get(&"detail") as TrophyDialog
	var roots: Array = [screen.get(&"layout")]
	if detail.is_open():
		# The card covers the body: the body was checked before it opened.
		_rest([detail.card, detail.scrim])
		roots = [detail.card]
		var card: Rect2 = _rect(detail.card)
		var content: Rect2 = window.safe.grow(-_skin.page_margin)
		_ok(_inside(card, window.safe), "%s: the detail card %s inside the safe rect" % [where, card])
		_ok(card.size.y <= content.size.y + SLACK and card.size.x <= UiSizes.DIALOG_MAX_W + SLACK, "%s: the detail card %s within 328 wide and the content box" % [where, card.size])
		_ok(_inside(_rect(detail.close_button), card) and _rect(detail.close_button).size.y >= Layout.TOUCH_MIN - SLACK, "%s: Close on the card, 48 tall" % where)
	_scan(roots, window, where)
	var layout: RecordsLayout = screen.get(&"layout") as RecordsLayout
	_ok(layout.is_side() == (window.expected == Layout.Arrangement.SIDE), "%s: the tabs are a rail only side by side" % where)
	_check_back_button(screen, window, where)
	var tabs: Dictionary = screen.get(&"tab_buttons")
	var tab_rects: Array[Rect2] = []
	for id: StringName in tabs:
		var rect: Rect2 = _touch(tabs[id] as Control)
		tab_rects.append(rect)
	_ok(not _overlap(tab_rects[0], tab_rects[1]) and not _overlap(tab_rects[1], tab_rects[2]), "%s: the tab buttons do not overlap" % where)
	if layout.is_side():
		_ok(tab_rects[0].end.x <= _rect(screen.get(&"top_body") as Control).position.x + SLACK or not (screen.get(&"top_body") as Control).visible, "%s: the rail is left of the body" % where)


func _scan_top(screen: Control, window: Shape, where: String, expect_rows: int) -> void:
	var body: ScoresTopBody = screen.get(&"top_body") as ScoresTopBody
	_scan_scores(screen, window, where)
	_ok(body.rows.size() == expect_rows, "%s: %d rows, expected %d" % [where, body.rows.size(), expect_rows])
	_ok(body.total_value.is_visible_in_tree(), "%s: the total shows" % where)
	if body.list_scroll.visible:
		_ok(_rect(body.total_value).position.y >= _rect(body.list_scroll).end.y - SLACK, "%s: the total sits under the list, fixed" % where)
	else:
		_ok(body.empty_box.visible and _inside(_rect(body.empty_label), _rect(body.empty_box)), "%s: the empty text shows inside its box" % where)
	_ok(_touch(body.prev_button).size.y >= Layout.TOUCH_MIN - SLACK and _touch(body.next_button).size.y >= Layout.TOUCH_MIN - SLACK, "%s: the stepper buttons are 48 tall" % where)
	_ok(body.prev_button.disabled == (body.level_index <= 0) and body.next_button.disabled == (body.level_index >= Levels.COUNT), "%s: the stepper stops at both ends" % where)


func _scores_all(window: Shape, skin_id: StringName) -> void:
	var screen: Control = await _open_scores(window, skin_id, true)
	var body: ScoresTopBody = screen.get(&"top_body") as ScoresTopBody
	_scan_top(screen, window, _where(window, skin_id, "scores, top 10, all levels"), 10)
	_stress_rows(body)
	await _settle(screen)
	_scan_top(screen, window, _where(window, skin_id, "scores, top 10, all levels, 12 hints"), 10)
	for index: int in [Levels.COUNT, 1]:
		body.set_level_index(index)
		await _settle(screen)
		_scan_top(screen, window, _where(window, skin_id, "scores, top 10, %s" % ScoresTopBody.value_text(index)), 10)
		_stress_rows(body)
		await _settle(screen)
		_scan_top(screen, window, _where(window, skin_id, "scores, top 10, %s, 12 hints" % ScoresTopBody.value_text(index)), 10)
	screen.call(&"select_tab", &"stats")
	await _settle(screen)
	_scan_scores(screen, window, _where(window, skin_id, "scores, stats"))
	screen.call(&"select_tab", &"trophies")
	await _settle(screen)
	var where: String = _where(window, skin_id, "scores, trophies, all earned")
	_scan_scores(screen, window, where)
	_check_trophy_grid(screen, where)
	screen.call(&"show_trophy", &"streak_30")
	await _settle(screen)
	_scan_scores(screen, window, _where(window, skin_id, "scores, trophy detail, earned"))

	var empty: Control = await _open_scores(window, skin_id, false)
	var empty_body: ScoresTopBody = empty.get(&"top_body") as ScoresTopBody
	_scan_top(empty, window, _where(window, skin_id, "scores, top 10, empty"), 0)
	empty_body.set_level_index(Levels.COUNT)
	await _settle(empty)
	_scan_top(empty, window, _where(window, skin_id, "scores, top 10, empty, Expert"), 0)
	empty.call(&"select_tab", &"stats")
	await _settle(empty)
	_scan_scores(empty, window, _where(window, skin_id, "scores, stats, nothing played"))
	empty.call(&"select_tab", &"trophies")
	await _settle(empty)
	where = _where(window, skin_id, "scores, trophies, none earned")
	_scan_scores(empty, window, where)
	_check_trophy_grid(empty, where)
	empty.call(&"show_trophy", &"graduate")
	await _settle(empty)
	_scan_scores(empty, window, _where(window, skin_id, "scores, trophy detail, locked"))
	empty.call(&"show_trophy", &"streak_3")
	await _settle(empty)
	_scan_scores(empty, window, _where(window, skin_id, "scores, trophy detail, locked, three in a row"))


## The twenty trophy cells: the columns, every title in two lines at most and
## inside its 68 dp wrap width, neighbors in one row apart.
func _check_trophy_grid(screen: Control, where: String) -> void:
	var body: TrophyBody = screen.get(&"trophy_body") as TrophyBody
	var columns: int = TrophyBody.columns_for(_rect(body).size.x)
	_ok(body.grid.columns == columns, "%s: %d columns, %d expected for %.0f wide" % [where, body.grid.columns, columns, _rect(body).size.x])
	_ok(body.cells.size() == Trophies.IDS.size(), "%s: twenty cells" % where)
	for i: int in body.titles.size():
		var label: Label = body.titles[i]
		var id: StringName = Trophies.IDS[i]
		_ok(label.get_line_count() <= 2, "%s: the title of %s wraps to %d lines" % [where, id, label.get_line_count()])
		var rect: Rect2 = _rect(label)
		# 68 dp, or 8 dp under a cell narrower than 76 (the scroll bar takes some).
		var cell_w: float = body.grid.size.x / float(columns)
		var wrap: float = clampf(cell_w - RecordsSizes.TITLE_SIDE, RecordsSizes.TITLE_WRAP_MIN, RecordsSizes.TITLE_WRAP)
		_ok(absf(rect.size.x - wrap) <= SLACK, "%s: the title of %s is %.1f wide, %.1f expected in a %.1f cell" % [where, id, rect.size.x, wrap, cell_w])
		var font: Font = label.get_theme_font(&"font")
		var size: int = label.get_theme_font_size(&"font_size")
		for word: String in label.text.split(" "):
			var width: float = font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size).x
			_ok(width <= rect.size.x + SLACK, "%s: the word '%s' of %s is %.1f wide, over its %.1f wrap" % [where, word, id, width, rect.size.x])
		_ok(_inside(rect, _rect(body.cells[i])), "%s: the title of %s inside its cell" % [where, id])
		if i + 1 < body.titles.size() and (i + 1) % columns != 0:
			var gap: float = _rect(body.titles[i + 1]).position.x - rect.end.x
			_ok(gap >= 7.5, "%s: titles of %s and %s are %.1f apart, 8 or more expected" % [where, id, Trophies.IDS[i + 1], gap])
		_ok(_rect(body.cells[i]).size.x >= Layout.TOUCH_MIN - SLACK and _rect(body.cells[i]).size.y >= 84.0 - SLACK, "%s: the cell of %s is %s, 48 wide and 84 tall at least" % [where, id, _rect(body.cells[i]).size])


# Daily --------------------------------------------------------------------------------

## A month of the calendar: its rows, the seven columns, the cells' size and
## the weekday names above them.
func _check_month(screen: Control, window: Shape, where: String, rows: int, days: int) -> void:
	var grid: MonthGrid = screen.get(&"grid") as MonthGrid
	_ok(grid.row_count() == rows, "%s: %d week rows, %d expected" % [where, grid.row_count(), rows])
	_ok(grid.day_count() == days, "%s: %d days, %d expected" % [where, grid.day_count(), days])
	var shown: Rect2 = _rect(grid)
	var cell_w: float = (shown.size.x + 6.0) / 7.0
	_ok(cell_w >= DailySizes.DAY_MIN_W - SLACK, "%s: a day cell is %.1f wide, 41 or more expected" % [where, cell_w])
	_ok(absf(shown.size.y - (rows * DailySizes.DAY_H + (rows - 1) * DailySizes.CELL_OVERLAP)) <= 1.5, "%s: the grid is %.1f tall for %d rows" % [where, shown.size.y, rows])
	var heads: Control = (screen.get(&"month_card") as Control).find_child("Weekdays", true, false) as Control
	_ok(heads != null and _rect(heads).end.y <= shown.position.y + SLACK, "%s: the weekday names sit above the grid" % where)
	for i: int in heads.get_child_count():
		var head: Control = heads.get_child(i) as Control
		var column: float = shown.position.x + float(i) * (shown.size.x - 6.0) / 7.0 + float(i)
		_ok(absf(_rect(head).get_center().x - (column + cell_w * 0.5)) <= 3.0, "%s: the weekday name %d is over its column" % [where, i])
	_scan([screen.get(&"layout")], window, where)


func _fill_daily() -> void:
	# December is fully solved, today (31 Dec) has Beginner and Expert done.
	for day: int in range(1, 31):
		var date: String = "2026-12-%02d" % day
		for level: int in Levels.COUNT:
			_app.daily.record(date, level, 600 + level * 90, 90 + level * 40, date)
	_app.daily.record(DEC_END, Levels.BEGINNER, 540, 100, DEC_END)
	_app.daily.record(DEC_END, Levels.EXPERT, 3725, 1000, DEC_END)
	for day: int in range(1, 31):
		_app.daily.record("2026-11-%02d" % day, Levels.EASY, 700, 150, "2026-11-%02d" % day)
	_app.start_daily(DEC_END, Levels.MEDIUM)


func _open_daily(window: Shape, skin_id: StringName, today: String = DEC_END, fill: bool = true) -> Control:
	_new_app(window, skin_id, today)
	if fill:
		_fill_daily()
	_app.goto(AppService.DAILY)
	return await _fit(window)


func _daily_layout_checks(screen: Control, window: Shape, where: String) -> void:
	var layout: DailyLayout = screen.get(&"layout") as DailyLayout
	var content: Rect2 = window.safe.grow(-_skin.page_margin)
	var wide: bool = content.size.x >= DailySizes.WIDE_FROM
	_ok(layout.is_wide() == wide, "%s: two columns exactly from %.0f wide (content %.0f)" % [where, DailySizes.WIDE_FROM, content.size.x])
	var one: Control = screen.get(&"one_scroll") as Control
	var left: Control = screen.get(&"left_scroll") as Control
	var right: Control = screen.get(&"right_scroll") as Control
	var streak: Control = screen.get(&"streak_card") as Control
	var month: Control = screen.get(&"month_card") as Control
	var day: Control = screen.get(&"day_block") as Control
	var title: Rect2 = _rect(screen.find_child("Back", true, false).get_parent() as Control)
	_ok(is_equal_approx(title.size.y, Layout.HEADER_ROW), "%s: the title row is 48 tall" % where)
	if not wide:
		_ok(one.visible and not left.visible and not right.visible, "%s: one column shows, the two column scrolls do not" % where)
		var view: Rect2 = _rect(one)
		_ok(view.size.x <= Layout.COLUMN_MAX + SLACK, "%s: one column at most 600 wide, %.1f" % [where, view.size.x])
		_ok(absf((view.position.x - content.position.x) - (content.end.x - view.end.x)) <= SLACK, "%s: the column is centered" % where)
		for part: Control in [streak, month, day]:
			_ok(part.get_parent().get_parent() == one, "%s: %s is in the one column" % [where, part.name])
		_ok(_rect(streak).end.y <= _rect(month).position.y + SLACK and _rect(month).end.y <= _rect(day).position.y + SLACK, "%s: streak, month, day block in order" % where)
		_ok(title.position.y + title.size.y <= view.position.y + SLACK, "%s: the title row above the column" % where)
		return
	_ok(not one.visible and left.visible and right.visible, "%s: the two columns show, the one column does not" % where)
	var left_view: Rect2 = _rect(left)
	var right_view: Rect2 = _rect(right)
	_ok(streak.get_parent().get_parent() == left and month.get_parent().get_parent() == left, "%s: streak card and month in the left column" % where)
	_ok(day.get_parent().get_parent() == right, "%s: the day block in the right column" % where)
	_ok(left_view.size.x >= DailySizes.LEFT_MIN - SLACK and left_view.size.x <= DailySizes.LEFT_MAX + SLACK, "%s: left column %.1f wide, 336 to 360" % [where, left_view.size.x])
	_ok(right_view.size.x >= DailySizes.RIGHT_MIN - SLACK and right_view.size.x <= Layout.COLUMN_MAX + SLACK, "%s: right column %.1f wide, 300 or more" % [where, right_view.size.x])
	_ok(absf(right_view.position.x - left_view.end.x - Layout.SIDE_GAP) <= SLACK, "%s: 16 dp between the columns, %.1f" % [where, right_view.position.x - left_view.end.x])
	_ok(absf((left_view.position.x - content.position.x) - (content.end.x - right_view.end.x)) <= SLACK, "%s: the group is centered" % where)
	_ok(absf(left_view.position.y - right_view.position.y) <= SLACK and absf(left_view.size.y - right_view.size.y) <= SLACK, "%s: both columns start and end together" % where)
	_ok(title.position.y + title.size.y <= left_view.position.y + SLACK, "%s: the title row above both columns" % where)
	_ok(absf(title.position.x - left_view.position.x) <= SLACK, "%s: the title row starts with the group" % where)
	# A column scrolls only when its content is taller than its view.
	for pair: Array in [[left as ScrollContainer, left_view], [right as ScrollContainer, right_view]]:
		var scroll: ScrollContainer = pair[0] as ScrollContainer
		var view: Rect2 = pair[1] as Rect2
		var needs: float = (scroll.get_child(0) as Control).get_combined_minimum_size().y
		var bar: VScrollBar = scroll.get_v_scroll_bar()
		if window.label.contains("690 x 829"):
			_ok(not bar.visible and needs <= view.size.y + SLACK, "%s: at 690 by 829 %s shows whole with no scrolling (needs %.1f of %.1f)" % [where, scroll.name, needs, view.size.y])
		_ok(bar.visible == (needs > view.size.y + SLACK), "%s: %s scrolls only when too short (content %.1f, view %.1f, bar %s)" % [where, scroll.name, needs, view.size.y, bar.visible])


func _daily_all(window: Shape, skin_id: StringName) -> void:
	var screen: Control = await _open_daily(window, skin_id)
	var where: String = _where(window, skin_id, "daily, December")
	_daily_layout_checks(screen, window, where)
	_check_month(screen, window, where, 5, 31)
	_check_back_button(screen, window, where)
	# The level rows: solved, in progress and not solved all show.
	var captions: Array = screen.get(&"captions")
	var texts: Array[String] = []
	for caption: Label in captions:
		texts.append(caption.text)
	_ok(texts.has(ThemeFactory.display_text(ThemeFactory.BODY_SMALL, "Solved: 1000 points, 1:02:05")), "%s: the longest solved caption shows" % where)
	_ok(texts.has(ThemeFactory.display_text(ThemeFactory.BODY_SMALL, "In progress")) and texts.has(ThemeFactory.display_text(ThemeFactory.BODY_SMALL, "Not solved yet")), "%s: in progress and not solved show" % where)
	# Selecting another day updates the day block in place and moves no scroll.
	var left: ScrollContainer = screen.get(&"left_scroll") as ScrollContainer
	var layout: DailyLayout = screen.get(&"layout") as DailyLayout
	if layout.is_wide():
		left.scroll_vertical = 30
		await _settle(screen)
	var before: int = left.scroll_vertical
	screen.call(&"select_date", "2026-12-10")
	await _settle(screen)
	_ok(screen.call(&"selected_date") == "2026-12-10", "%s: a day selects" % where)
	if layout.is_wide():
		_ok(left.scroll_vertical == before, "%s: selecting a day leaves the left column's scroll at %d, it is %d" % [where, before, left.scroll_vertical])
	_check_month(screen, window, _where(window, skin_id, "daily, 10 December selected"), 5, 31)
	# The months of 30, 28, 31 and 30 days, starting on a Sunday and a Monday.
	var expected: Array = [[11, 6, 30, "November, 30 days from a Sunday"], [6, 5, 30, "June, 30 days from a Monday"], [3, 6, 31, "March, 31 days from a Sunday"], [2, 5, 28, "February, 28 days from a Sunday"], [1, 5, 31, "January, the first month"]]
	for item: Variant in expected:
		var row: Array = item as Array
		while int(screen.get(&"_month")) > int(row[0]):
			screen.call(&"show_previous_month")
		await _settle(screen)
		_check_month(screen, window, _where(window, skin_id, "daily, " + String(row[3])), int(row[1]), int(row[2]))
	_ok((screen.get(&"prev_button") as Button).disabled, "%s: Previous is off at January 2026" % where)
	while int(screen.get(&"_month")) < 12:
		screen.call(&"show_next_month")
	await _settle(screen)
	_ok((screen.get(&"next_button") as Button).disabled, "%s: Next is off at the month of today" % where)
	# The dialog: another puzzle (Medium, in progress) is asked about.
	screen.call(&"select_date", "2026-12-10")
	screen.call(&"choose", Levels.BEGINNER)
	await _settle(screen)
	var confirm: ConfirmDialog = screen.get(&"confirm") as ConfirmDialog
	_ok(confirm.is_open(), "%s: the dialog opens" % where)
	_rest([confirm.card, confirm.scrim])
	_scan_confirm(confirm, window, _where(window, skin_id, "daily, confirm dialog"))
	_scan([screen.get(&"layout")], window, _where(window, skin_id, "daily, under the dialog"))

	var wrong: Control = await _open_daily(window, skin_id, "2025-12-31", false)
	var message: Label = wrong.get(&"message") as Label
	where = _where(window, skin_id, "daily, wrong date")
	_ok(message.visible and not (wrong.get(&"one_scroll") as Control).visible and not (wrong.get(&"left_scroll") as Control).visible, "%s: only the message shows" % where)
	_scan([wrong.get(&"layout")], window, where)
	_check_back_button(wrong, window, where)
	_ok(_inside(_rect(message), window.safe), "%s: the message inside the safe rect" % where)

	var fresh: Control = await _open_daily(window, skin_id, DEFAULT_TODAY, false)
	where = _where(window, skin_id, "daily, nothing solved, 2 December")
	_daily_layout_checks(fresh, window, where)
	_check_month(fresh, window, where, 5, 31)


func _scan_confirm(dialog: ConfirmDialog, window: Shape, where: String) -> void:
	var card: Rect2 = _rect(dialog.card)
	var content: Rect2 = window.safe.grow(-_skin.page_margin)
	_ok(_inside(card, window.safe), "%s: the card %s inside the safe rect" % [where, card])
	_ok(card.size.y <= content.size.y + SLACK and card.size.x <= UiSizes.DIALOG_MAX_W + SLACK, "%s: the card %s within 328 wide and the content box" % [where, card.size])
	for button: Button in [dialog.cancel_button, dialog.confirm_button]:
		_ok(_inside(_rect(button), card) and _inside(_rect(button), window.safe), "%s: %s on the card and in the window" % [where, button.name])
		_ok(_rect(button).size.y >= Layout.TOUCH_MIN - SLACK and _rect(button).size.x >= Layout.TOUCH_MIN - SLACK, "%s: %s is 48 by 48 or more" % [where, button.name])
	_ok(not _overlap(_rect(dialog.cancel_button), _rect(dialog.confirm_button)), "%s: the buttons do not overlap" % where)
	_ok(not _overlap(_rect(dialog.body_scroll), _rect(dialog.cancel_button)), "%s: the text stays above the buttons" % where)
	_ok(_inside(_rect(dialog.body_scroll), card), "%s: the text on the card" % where)


# Back ---------------------------------------------------------------------------------

## Back leaves each screen; a dialog closes first.
func _check_back(window: Shape) -> void:
	var where: String = "%s, Back" % window.label
	for tab: StringName in [&"scores", &"stats", &"trophies"]:
		var screen: Control = await _open_scores(window, &"pop_light", true, tab)
		_ok(screen.get(&"tab") == tab, "%s: opens on %s" % [where, tab])
		if tab == &"trophies":
			screen.call(&"show_trophy", &"speedy")
			await _settle(screen)
			_app.go_back()
			_ok(_app.current_screen() == AppService.RECORDS and not (screen.get(&"detail") as TrophyDialog).is_open(), "%s: Back closes the trophy detail first" % where)
		_app.go_back()
		_ok(_app.current_screen() == AppService.TITLE, "%s: Back on the %s tab leaves the Scores screen" % [where, tab])
	var daily: Control = await _open_daily(window, &"pop_light")
	_app.go_back()
	_ok(_app.current_screen() != AppService.DAILY, "%s: Back leaves the Daily screen" % where)
	daily = await _open_daily(window, &"pop_light")
	daily.call(&"choose", Levels.EASY)
	await _settle(daily)
	var confirm: ConfirmDialog = daily.get(&"confirm") as ConfirmDialog
	_ok(confirm.is_open(), "%s: the daily dialog is open" % where)
	var session: GameSession = _app.session
	_app.go_back()
	_ok(not confirm.is_open() and _app.current_screen() == AppService.PLAY and _app.session == session, "%s: Back on the daily dialog is Keep playing" % where)
	var wrong: Control = await _open_daily(window, &"pop_light", "2025-12-31", false)
	_ok(wrong.get(&"message") != null, "%s: the wrong date screen opens" % where)
	_app.go_back()
	_ok(_app.current_screen() == AppService.TITLE, "%s: Back leaves the wrong date screen" % where)


# The live switch ----------------------------------------------------------------------

func _resize(screen: Control, window: Shape) -> void:
	_host.size = window.size
	(screen as UiScreen).safe_rect_override = window.safe
	_app.apply_window(window.safe)
	await _settle(screen)


## A window that grows or shrinks across the two column line (a Fold opening,
## split screen) keeps the selected day, the month shown, the scroll of a
## column and an open dialog, and every layout check holds on both sides.
func _check_switch() -> void:
	var wide: Shape = _shape("700 x 420 switch", 700.0, 420.0, 0.0, 0.0, Layout.Arrangement.SIDE)
	var narrow: Shape = _shape("640 x 420 switch", 640.0, 420.0, 0.0, 0.0, Layout.Arrangement.SIDE)
	var where: String = "daily switch"
	var screen: Control = await _open_daily(wide, &"pop_light")
	var layout: DailyLayout = screen.get(&"layout") as DailyLayout
	_ok(layout.is_wide(), "%s: 700 wide is two columns" % where)
	var left: ScrollContainer = screen.get(&"left_scroll") as ScrollContainer
	var right: ScrollContainer = screen.get(&"right_scroll") as ScrollContainer
	screen.call(&"select_date", "2026-12-10")
	screen.call(&"show_previous_month")
	await _settle(screen)
	left.scroll_vertical = 60
	right.scroll_vertical = 40
	await _settle(screen)
	var left_kept: int = left.scroll_vertical
	var right_kept: int = right.scroll_vertical
	_ok(left_kept > 0 and right_kept > 0, "%s: both columns scroll in 420 dp (%d, %d)" % [where, left_kept, right_kept])
	screen.call(&"choose", Levels.EASY)
	await _settle(screen)
	var confirm: ConfirmDialog = screen.get(&"confirm") as ConfirmDialog
	_ok(confirm.is_open(), "%s: the dialog is open before the switch" % where)
	var title_before: String = (screen.get(&"month_title") as Label).text
	for step: int in 3:
		var target: Shape = narrow if step % 2 == 0 else wide
		await _resize(screen, target)
		var tag: String = "%s, step %d at %.0f wide" % [where, step, target.size.x]
		_ok(layout.is_wide() == (target == wide), "%s: %s" % [tag, "two columns" if target == wide else "one column"])
		_ok(screen.call(&"selected_date") == "2026-12-10", "%s: the selected day is kept" % tag)
		_ok((screen.get(&"month_title") as Label).text == title_before, "%s: the month shown is kept" % tag)
		_ok(confirm.is_open(), "%s: the dialog is still open" % tag)
		_ok((screen.get(&"grid") as MonthGrid).cell_of("2026-12-10") == null and (screen.get(&"grid") as MonthGrid).cell_of("2026-11-10") != null, "%s: the November grid shows" % tag)
		_rest([confirm.card, confirm.scrim])
		_scan_confirm(confirm, target, tag + ", dialog")
		_scan([screen.get(&"layout")], target, tag)
		_daily_layout_checks(screen, target, tag)
		if target == wide:
			_ok(left.scroll_vertical == left_kept and right.scroll_vertical == right_kept, "%s: the columns' scroll positions are kept (%d, %d)" % [tag, left.scroll_vertical, right.scroll_vertical])
	_ok(screen.call(&"selected_date") == "2026-12-10", "%s: still the 10th at the end" % where)
	confirm.cancel()
