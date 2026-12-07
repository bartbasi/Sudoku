extends SceneTree
## Layout checks for the version 1.2 menu and record screens, in a running scene
## tree, on the window shapes of DESIGN_SYSTEM.md 4.11 and 4.10: the main menu
## with Continue and the rank row, level select with its two quiet rows, the own
## puzzle entry screen, the code screen, the Scores screen with the rank strip on
## each tab (and the stars on the Top 10 rows), the Stats tab with five charts
## and the Daily screen with the saver line and a saved day. Not a test file:
## tests/ui/test_window_layout_v12_menus.gd runs this script as a child process,
## as test_window_layout_v11.gd runs window_check_v11.gd. Run it alone with:
##
##   timeout 900 godot --headless --path . --script res://tests/ui/window_check_v12_menus.gd
##
## Every window checks every screen in Pop light; a few windows also check all
## five skins. The checks: everything inside the safe rect (sideways inside its
## scroll for scrolled content), every child inside its parent, nothing tappable
## under 48 by 48 dp (the day cells are 48 tall and at least 41 wide, the named
## exception of 4.4), no text clipped or on another text, no horizontal
## scrolling, no scroll bar over content, the dialogs inside the window with
## their buttons reachable, and Back from every state. Prints one line per
## failure and exits 0 only when every check passes. Saves go to a folder of
## this run alone under user://, which is wiped before and after.
## Owner: ui-systems-dev.

const Fx := preload("res://tests/save/save_fixtures.gd")
const Model := preload("res://tools/design/layout_model.gd")
const OwnEntry := preload("res://src/ui/own_entry_screen.gd")
const CodeScr := preload("res://src/ui/code_screen.gd")
## Rects may touch; anything closer than this counts as an overlap.
const SLACK: float = 0.5
const SETTLE_FRAMES: int = 4
const WATCHDOG_SECONDS: float = 880.0
const DEFAULT_TODAY: String = "2026-12-05"
## Windows that also run every skin (the first words of their labels).
const SKIN_WINDOWS: Array[String] = ["320 x 568", "360 x 800", "inner top half", "Fold5 inner 690 x 829"]
const GRID: String = "534678912672195348198342567859761423426853791713924856961537284287419635345286179"
## The code screen's height from the top of the content, DESIGN_SYSTEM.md 12.8.
const CODE_HEIGHT: float = 242.0

## A folder of this run alone (process id and tick count), so two runs at once never share files.
var SAVE_DIR: String = "user://window_check_v12_menus_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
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
		print("window_check_v12_menus: FAIL timed out after %d s" % int(WATCHDOG_SECONDS))
		quit(2))
	_run.call_deferred()


func _run() -> void:
	Fx.wipe(SAVE_DIR)
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	var windows: Array[Shape] = _shapes()
	for window: Shape in windows:
		await _all_screens(window, &"pop_light")
		await _check_back(window)
	for window: Shape in windows:
		if not _runs_skins(window):
			continue
		for id: StringName in Settings.SKIN_IDS:
			if id == &"pop_light":
				continue
			await _all_screens(window, id)
	_end_app()
	Fx.wipe(SAVE_DIR)
	for line: String in _failures:
		print("FAIL ", line)
	print("window_check_v12_menus: %d checks, %d failed" % [_checks, _failures.size()])
	quit(0 if _failures.is_empty() else 1)


func _all_screens(window: Shape, skin_id: StringName) -> void:
	await _menu_all(window, skin_id)
	await _level_select_all(window, skin_id)
	await _entry_all(window, skin_id)
	await _code_all(window, skin_id)
	await _scores_all(window, skin_id)
	await _stats_all(window, skin_id)
	await _daily_all(window, skin_id)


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
	var inner_a: Rect2 = a.grow(-SLACK)
	var inner_b: Rect2 = b.grow(-SLACK)
	# A sliver of a label cut by its scroll has no inside to overlap with.
	if inner_a.size.x <= 0.0 or inner_a.size.y <= 0.0 or inner_b.size.x <= 0.0 or inner_b.size.y <= 0.0:
		return false
	return inner_a.intersects(inner_b)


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
			if scroller == null or _inside(rect, _rect(scroller)):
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


func _resize(screen: Control, window: Shape) -> void:
	_host.size = window.size
	(screen as UiScreen).safe_rect_override = window.safe
	_app.apply_window(window.safe)
	await _settle(screen)



# Data -------------------------------------------------------------------------------

func _career(points: int, stars: int) -> Career:
	return Career.from_dict({"points": points, "stars": stars})


## A career, a scoreboard, a history and a daily log with a saved day.
func _fill(full: bool = true) -> void:
	_app.career = _career(11230, 214)
	if not full:
		return
	var dates: Array[String] = ["2026-11-30", "2026-05-30", "2026-09-28", "", "2026-11-20", "2026-12-01", "2026-10-12", "2026-07-04", "2026-08-22", "2026-03-30"]
	for level: int in Levels.COUNT:
		var top: int = Scoring.points(level) * 2
		for i: int in 10:
			var entry: ScoreEntry = ScoreEntry.new()
			entry.level = level
			entry.score = top - 3 - i * (top / 25)
			entry.seconds = 3700 - i * 130 if i % 3 != 0 else Stars.limit_seconds(level)
			entry.hints = clampi(5 - i % 6, 0, 5) if i % 3 != 0 else 0
			entry.date = dates[i]
			entry.daily = i % 3 == 1
			_app.scoreboard.add(entry)
	var series: Array = [[], [540, 480, 510, 401, 300], [600], [3725, 2000, 1500, 2200, 1000, 1800, 900, 1200, 1100, 895], []]
	for level: int in series.size():
		for t: int in series[level] as Array:
			_app.history.add(level, t)
	# Twenty long times on Beginner (the caption with an hour in it), and Expert.
	for i: int in 20:
		_app.history.add(Levels.BEGINNER, 4000 - i * 130)
		_app.history.add(Levels.EXPERT, 3725 if i == 19 else 895 + i * 100)
	# Three days solved on time, the 4th saved and solved late, today (5 Dec) open.
	for date: String in ["2026-12-01", "2026-12-02", "2026-12-03"]:
		for level: int in 3:
			var seconds: int = Stars.limit_seconds(level)
			_app.daily.record(date, level, seconds, Scoring.points(level) + Scoring.time_bonus(level, seconds), date)
	_app.daily.record("2026-12-04", Levels.EASY, 700, 300, _today)


## The engine caps hints at 5, so a row of 12 hints is put on a row by hand.
func _stress_rows(body: ScoresTopBody) -> void:
	for info: Dictionary in body.rows:
		var detail: Label = info["detail"] as Label
		detail.text = "Beginner, 1:01:40, 12 hints, 30 May 2026"
		(info["score"] as Label).text = "1997"


func _digits(text: String) -> PackedInt32Array:
	var out: PackedInt32Array = PackedInt32Array()
	for i: int in text.length():
		out.append(text.unicode_at(i) - 48)
	return out


# The main menu ------------------------------------------------------------------------

func _menu_all(window: Shape, skin_id: StringName) -> void:
	for with_continue: bool in [true, false]:
		_new_app(window, skin_id)
		_fill(false)
		if with_continue:
			_app.start_new_puzzle(Levels.EASY)
		_app.goto(AppService.MAIN_MENU)
		var screen: Control = await _fit(window)
		_menu_checks(screen, window, _where(window, skin_id, "main menu%s" % (", Continue" if with_continue else "")), with_continue)
	# The widest rank row: the longest title, and a star count of seven digits.
	_new_app(window, skin_id)
	_app.career = _career(1000000, 9999)
	_app.start_new_puzzle(Levels.EXPERT)
	_app.goto(AppService.MAIN_MENU)
	var widest: Control = await _fit(window)
	_menu_checks(widest, window, _where(window, skin_id, "main menu, Grandmaster, 9999 stars"), true)


func _menu_checks(screen: Control, window: Shape, where: String, with_continue: bool) -> void:
	_scan([screen.get(&"column")], window, where)
	var row: RankRow = screen.get(&"rank_row") as RankRow
	var hero: HeroIcon = screen.find_child("Hero", true, false) as HeroIcon
	var row_rect: Rect2 = _rect(row)
	var below: float = hero.gap if hero.gap_below < 0.0 else hero.gap_below
	_ok(hero.size.y - hero.gap - below >= UiSizes.HERO_MIN - SLACK, "%s: the hero keeps its 64 dp (box %.1f)" % [where, hero.size.y - hero.gap - below])
	_ok(not _overlap(row_rect, _rect(hero)), "%s: the rank row %s is clear of the hero %s" % [where, row_rect, _rect(hero)])
	_ok(row.visible and row_rect.size.y >= MenuSizes.EMBLEM_MENU - SLACK, "%s: the rank row shows, %.1f tall" % [where, row_rect.size.y])
	_ok(row.rank_part.title.text != "" and row.stars_part.count.text != "", "%s: the rank row has its words" % where)
	var buttons: Array[Button] = [screen.get(&"new_button"), screen.get(&"daily_button"), screen.get(&"lessons_button"), screen.get(&"scores_button"), screen.get(&"settings_button"), screen.get(&"about_button")]
	if with_continue:
		buttons.append(screen.get(&"continue_button") as Button)
	for button: Button in buttons:
		_ok(_rect(button).size.y >= Layout.BUTTON_TALL - SLACK, "%s: %s keeps its size, %.1f tall" % [where, button.name, _rect(button).size.y])
	_ok((screen.get(&"continue_button") as Button).visible == with_continue, "%s: Continue shows only with a puzzle" % where)
	_ok(_find_scroll(screen) == null, "%s: nothing scrolls" % where)
	# The row sits above the buttons (stacked) or under the hero in the left half.
	var halves: HalvesBox = screen.get(&"halves") as HalvesBox
	var first_button: Rect2 = _rect(screen.get(&"continue_button") as Button) if with_continue else _rect(screen.get(&"new_button") as Button)
	if not halves.is_side():
		_ok(row_rect.end.y <= first_button.position.y + SLACK, "%s: the rank row is above the buttons" % where)
	else:
		_ok(row_rect.end.x <= first_button.position.x + SLACK, "%s: the rank row is in the left half" % where)


func _find_scroll(node: Node) -> ScrollContainer:
	for child: Node in node.get_children():
		if child is ScrollContainer:
			return child as ScrollContainer
		var inner: ScrollContainer = _find_scroll(child)
		if inner != null:
			return inner
	return null


# Level select -------------------------------------------------------------------------

func _level_select_all(window: Shape, skin_id: StringName) -> void:
	_new_app(window, skin_id)
	_fill(false)
	_app.goto(AppService.LEVEL_SELECT)
	var screen: Control = await _fit(window)
	var where: String = _where(window, skin_id, "level select")
	_scan([screen.get(&"column")], window, where)
	_check_back_button(screen, window, where)
	var scroll: ScrollContainer = _find_scroll(screen.get(&"column")) as ScrollContainer
	var view: Rect2 = _rect(scroll)
	var needs: float = (scroll.get_child(0) as Control).get_combined_minimum_size().y
	var bar: VScrollBar = scroll.get_v_scroll_bar()
	_ok(bar.visible == (needs > view.size.y + SLACK), "%s: the list scrolls only when too short (content %.1f, view %.1f)" % [where, needs, view.size.y])
	for button: Button in screen.get(&"level_buttons"):
		_ok(_rect(button).size.y >= UiSizes.ROW - SLACK, "%s: a level row keeps its 64 dp, %.1f" % [where, _rect(button).size.y])
	var own: Button = screen.get(&"own_button") as Button
	var code: Button = screen.get(&"code_button") as Button
	_ok(_rect(own).size.y >= MenuSizes.QUIET_ROW_H - SLACK and _rect(code).size.y >= MenuSizes.QUIET_ROW_H - SLACK, "%s: the quiet rows are 48 tall" % where)
	var last_level: Rect2 = _rect((screen.get(&"level_buttons") as Array)[Levels.COUNT - 1] as Button)
	_ok(absf((_rect(own).position.y - last_level.end.y) - (MenuSizes.QUIET_GAP + _skin.shadow_offset * 0.0)) <= 5.0 or window.size.y < 400.0, "%s: about 16 dp before the quiet rows" % where)
	# 12.8: at 320 by 568 it scrolls by about 56 dp and "Your own puzzle" shows whole.
	if window.label.begins_with("320 x 568"):
		_ok(needs - view.size.y <= 66.0 and needs - view.size.y > 0.0, "%s: scrolls by 66 dp or less, %.1f" % [where, needs - view.size.y])
		_ok(_rect(own).end.y <= view.end.y + SLACK, "%s: Your own puzzle shows whole" % where)
	if window.size.y >= 700.0:
		_ok(not bar.visible, "%s: nothing scrolls on a tall window" % where)
	# Scrolled to the end, both quiet rows are reachable.
	scroll.scroll_vertical = 100000
	await _settle(screen)
	_ok(_rect(code).end.y <= view.end.y + SLACK and _rect(own).position.y >= view.position.y - SLACK, "%s: both quiet rows are reachable at the end" % where)


# The own puzzle entry screen -----------------------------------------------------------

func _open_entry(window: Shape, skin_id: StringName, digits: int, in_progress: bool = false) -> Control:
	_new_app(window, skin_id)
	_fill(false)
	if in_progress:
		_app.start_new_puzzle(Levels.EASY)
	var typed: PackedInt32Array = _digits(GRID)
	for i: int in range(digits, Sudoku.CELLS):
		typed[i] = 0
	_app.own_entry = typed
	_app.goto(AppService.LEVEL_SELECT)
	_app.goto(AppService.OWN_ENTRY)
	return await _fit(window)


func _entry_all(window: Shape, skin_id: StringName) -> void:
	var screen: Control = await _open_entry(window, skin_id, 0)
	_entry_checks(screen, window, _where(window, skin_id, "entry, empty"))
	# A board with digits and the longest message (two lines).
	screen = await _open_entry(window, skin_id, 30)
	var message: MessageLine = screen.get(&"message") as MessageLine
	message.show_text(OwnEntry.OWN_MESSAGES[CustomPuzzle.CONFLICT])
	await _settle(screen)
	_entry_checks(screen, window, _where(window, skin_id, "entry, 30 digits, the clash message"))
	message.show_text(OwnEntry.message_for(CustomPuzzle.TOO_FEW, 16))
	await _settle(screen)
	_entry_checks(screen, window, _where(window, skin_id, "entry, the count message"))
	message.show_text(OwnEntry.OWN_MESSAGES[CustomPuzzle.TOO_LONG])
	await _settle(screen)
	_entry_checks(screen, window, _where(window, skin_id, "entry, the fifth message"))
	# The dialog, over a puzzle in progress.
	var asked: Control = await _open_entry(window, skin_id, 81, true)
	var full: PackedInt32Array = _digits("530070000600195000098000060800060003400803001700020006060000280000419005000080079")
	(asked.get(&"entry") as EntryController).set_givens(full)
	asked.call(&"start")
	await _settle(asked)
	var confirm: ConfirmDialog = asked.get(&"confirm") as ConfirmDialog
	_ok(confirm.is_open(), "%s: the dialog opens" % _where(window, skin_id, "entry"))
	_rest([confirm.card, confirm.scrim])
	_scan_confirm(confirm, window, _where(window, skin_id, "entry, the dialog"))


func _entry_checks(screen: Control, window: Shape, where: String) -> void:
	var scroll: ScrollContainer = screen.get(&"scroll") as ScrollContainer
	var area: PlayArea = screen.get(&"area") as PlayArea
	var view: Rect2 = _rect(scroll)
	var side: bool = window.expected == Layout.Arrangement.SIDE
	_scan([screen.get(&"host")], window, where)
	_check_back_button(screen, window, where)
	var board: Rect2 = _rect(area.view)
	var pad: Rect2 = _rect(area.pad)
	var message: Rect2 = _rect(screen.get(&"message") as Control)
	var start: Rect2 = _rect(screen.get(&"start_button") as Control)
	var title: Rect2 = _rect(screen.get(&"title_row") as Control)
	var help: Rect2 = _rect(screen.get(&"help_label") as Control)
	var note: Control = screen.get(&"note_label") as Control
	_ok(area.arrangement() == window.expected, "%s: the arrangement is %d, %d expected" % [where, area.arrangement(), window.expected])
	# Everything but the note shows without scrolling (12.9).
	for part: Dictionary in [{"n": "title", "r": title}, {"n": "help", "r": help}, {"n": "board", "r": board}, {"n": "message", "r": message}, {"n": "pad", "r": pad}, {"n": "Start", "r": start}]:
		_ok(_inside(part["r"], view), "%s: the %s %s shows without scrolling in %s" % [where, part["n"], part["r"], view])
	var over: float = _skin.line_outer_w + _skin.shadow_offset
	_ok(board.size.x - over >= (Layout.LESSON_BOARD_FLOOR if window.size.y >= 560.0 or window.size.x >= 560.0 else 216.0) - SLACK, "%s: the board is %.1f, 220 or more" % [where, board.size.x - over])
	var pad_body: Rect2 = pad.grow(-4.0) if side else pad
	_ok(not _overlap(board, pad) and not _overlap(board, message) and not _overlap(message, pad_body), "%s: board %s, message %s and pad %s do not overlap" % [where, board, message, pad])
	_ok(not _overlap(title, help) and not _overlap(help, board) and not _overlap(title, board), "%s: title, help and board do not overlap" % where)
	_ok(not _overlap(start, pad) or _inside(start, pad), "%s: Start %s sits in the pad %s" % [where, start, pad])
	if side:
		_ok(message.position.x >= board.end.x - SLACK, "%s: the message is in the right column" % where)
	else:
		_ok(message.position.y >= board.end.y - SLACK and message.end.y <= pad.position.y + SLACK, "%s: the message is between the board and the pad" % where)
		_ok(is_equal_approx(message.size.y, MenuSizes.MESSAGE_H), "%s: the message strip is 36 tall" % where)
	_ok(is_equal_approx(title.size.y, Layout.HEADER_ROW), "%s: the title row is 48 tall" % where)
	# Touch areas: the digits, Erase and Start.
	for control: StringName in [&"pad:1", &"pad:2", &"pad:3", &"pad:4", &"pad:5", &"pad:6", &"pad:7", &"pad:8", &"pad:9", NumberPad.ERASE]:
		var touch: Rect2 = _local(area.pad.touch_rect_global(control))
		_ok(touch.size.x >= Layout.TOUCH_MIN - SLACK and touch.size.y >= Layout.TOUCH_MIN - SLACK, "%s: %s touch area %s is 48 by 48 or more" % [where, control, touch.size])
		_ok(not _overlap(touch, start), "%s: %s touch area %s is clear of Start %s" % [where, control, touch, start])
	_ok(start.size.x >= Layout.TOUCH_MIN - SLACK and start.size.y >= Layout.TOUCH_MIN - SLACK, "%s: Start %s is 48 by 48 or more" % [where, start.size])
	_ok(absf(start.position.y - _local(area.pad.control_rect_global(NumberPad.START)).position.y) <= SLACK, "%s: Start is where the pad keeps its place for it" % where)
	_ok(_local(area.pad.control_rect_global(NumberPad.ERASE)).end.y <= start.position.y + SLACK, "%s: Start is under Erase" % where)
	# The message text fits its strip.
	var text: Label = (screen.get(&"message") as MessageLine).label
	if text.visible:
		_ok(text.get_line_count() <= 2, "%s: the message is %d lines" % [where, text.get_line_count()])
	# The note: under the pad when there is room, else under the fold, reachable.
	var note_rect: Rect2 = _rect(note)
	_ok(note.get_combined_minimum_size().y <= note_rect.size.y + SLACK, "%s: the note fits its box" % where)
	_ok(not _overlap(note_rect, pad) and not _overlap(note_rect, start), "%s: the note %s is clear of the pad and Start" % [where, note_rect])
	if _inside(note_rect, view):
		_ok(note_rect.position.y >= pad.end.y - SLACK, "%s: the note is under the pad" % where)
	else:
		_ok(note_rect.position.y >= view.end.y - SLACK, "%s: the note is under the fold" % where)
		_ok(scroll.get_v_scroll_bar().max_value - scroll.get_v_scroll_bar().page + 1.0 >= note_rect.end.y - view.end.y - 2.0, "%s: scrolling reaches the whole note" % where)
	if window.size.y >= 700.0 and window.size.x <= 420.0:
		_ok(_inside(note_rect, view), "%s: nothing scrolls on a tall window, the note shows" % where)
	if window.label.begins_with("320 x 568"):
		var hidden: float = note_rect.end.y + _skin.page_margin - view.end.y
		_ok(hidden > 0.0 and hidden <= 70.0, "%s: scrolls by about 59 dp to reach the note, %.1f" % [where, hidden])


# The code screen -----------------------------------------------------------------------

func _open_code(window: Shape, skin_id: StringName, in_progress: bool = false) -> Control:
	_new_app(window, skin_id)
	_fill(false)
	if in_progress:
		_app.start_new_puzzle(Levels.HARD)
	_app.goto(AppService.LEVEL_SELECT)
	_app.goto(AppService.CODE)
	return await _fit(window)


func _code_all(window: Shape, skin_id: StringName) -> void:
	var screen: Control = await _open_code(window, skin_id)
	_code_checks(screen, window, _where(window, skin_id, "code, empty"))
	screen.call(&"type_text", "k7q29fxm")
	await _settle(screen)
	_code_checks(screen, window, _where(window, skin_id, "code, typed"))
	(screen.get(&"message") as MessageLine).show_text(CodeScr.NO_MATCH_TEXT)
	await _settle(screen)
	_code_checks(screen, window, _where(window, skin_id, "code, the two line message"))
	screen.call(&"type_text", "")
	screen.call(&"start")
	await _settle(screen)
	_code_checks(screen, window, _where(window, skin_id, "code, the shape message"))
	var asked: Control = await _open_code(window, skin_id, true)
	asked.call(&"type_text", PuzzleCode.encode(PuzzleId.make(Levels.EASY, 77)))
	asked.call(&"start")
	await _settle(asked)
	var confirm: ConfirmDialog = asked.get(&"confirm") as ConfirmDialog
	_ok(confirm.is_open(), "%s: the dialog opens" % _where(window, skin_id, "code"))
	_rest([confirm.card, confirm.scrim])
	_scan_confirm(confirm, window, _where(window, skin_id, "code, the dialog"))


func _code_checks(screen: Control, window: Shape, where: String) -> void:
	_scan([screen.get(&"column")], window, where)
	_check_back_button(screen, window, where)
	var field: Rect2 = _rect(screen.get(&"field") as Control)
	var message: Rect2 = _rect(screen.get(&"message") as Control)
	var start: Rect2 = _rect(screen.get(&"start_button") as Control)
	var top: float = window.safe.position.y + _skin.page_margin
	_ok(field.size.y >= MenuSizes.CODE_FIELD_H - SLACK, "%s: the field is 68 tall, %.1f" % [where, field.size.y])
	_ok(not _overlap(field, message) and not _overlap(message, start) and not _overlap(field, start), "%s: field, message and Start do not overlap" % where)
	_ok(field.end.y <= message.position.y + SLACK and message.end.y <= start.position.y + SLACK, "%s: field, message, Start in order" % where)
	_ok(is_equal_approx(message.size.y, MenuSizes.MESSAGE_H), "%s: the message is 36 tall always" % where)
	# Design finding A: focus sinks the face one shadow offset right and down, so
	# that room is kept inside the scroll area.
	var view: Rect2 = _rect(screen.get(&"scroll") as Control)
	_ok(field.end.x + _skin.shadow_offset <= view.end.x + SLACK and field.end.y + _skin.shadow_offset <= view.end.y + SLACK, "%s: the focused field %s keeps its sink inside the scroll %s" % [where, field, view])
	_ok(start.end.y <= top + CODE_HEIGHT + _skin.shadow_offset + SLACK, "%s: Start ends at %.1f, inside the top %.0f dp above the keyboard" % [where, start.end.y - top, CODE_HEIGHT])
	_ok(start.size.y >= Layout.TOUCH_MIN - SLACK, "%s: Start is 48 tall or more" % where)
	var text: Label = (screen.get(&"message") as MessageLine).label
	if text.visible:
		_ok(text.get_line_count() <= 2, "%s: the message is %d lines" % [where, text.get_line_count()])
	_ok(_find_scroll(screen.get(&"column")) == null or not _find_scroll(screen.get(&"column")).get_v_scroll_bar().visible, "%s: nothing scrolls" % where)


# The Scores screen ----------------------------------------------------------------------

func _open_scores(window: Shape, skin_id: StringName, career: Career, payload: Variant = null) -> Control:
	_new_app(window, skin_id)
	_fill(true)
	_app.career = career
	_app.goto(AppService.RECORDS, payload)
	return await _fit(window)


func _scores_all(window: Shape, skin_id: StringName) -> void:
	var careers: Array = [
		[_career(11230, 214), "Specialist, 214 stars"],
		[_career(0, 0), "Rookie, no stars"],
		[_career(150000, 0), "Champion, the long second line"],
		[_career(1000000, 9999), "Grandmaster, the largest numbers"],
	]
	for item: Variant in careers:
		var pair: Array = item as Array
		for tab: StringName in [&"scores", &"stats", &"trophies"]:
			var screen: Control = await _open_scores(window, skin_id, pair[0] as Career, tab)
			_strip_checks(screen, window, _where(window, skin_id, "scores %s, %s" % [tab, pair[1]]))
	var top: Control = await _open_scores(window, skin_id, _career(11230, 214))
	var body: ScoresTopBody = top.get(&"top_body") as ScoresTopBody
	_scan_rows(top, body, window, _where(window, skin_id, "scores, top 10, stars on the rows"))
	_stress_rows(body)
	await _settle(top)
	_scan_rows(top, body, window, _where(window, skin_id, "scores, top 10, 12 hints"))
	body.set_level_index(Levels.COUNT)
	await _settle(top)
	_scan_rows(top, body, window, _where(window, skin_id, "scores, top 10, Expert"))


func _strip_checks(screen: Control, window: Shape, where: String) -> void:
	var layout: RecordsLayout = screen.get(&"layout") as RecordsLayout
	var strip: RankStrip = screen.get(&"rank_strip") as RankStrip
	_scan([layout], window, where)
	_check_back_button(screen, window, where)
	var strip_rect: Rect2 = _rect(strip)
	var title: Control = layout.get_child(0) as Control
	var tabs: Control = layout.get_child(1) as Control
	var title_rect: Rect2 = _rect(title)
	_ok(strip.visible and strip_rect.size.y >= 40.0, "%s: the strip shows, %.1f tall" % [where, strip_rect.size.y])
	_ok(strip_rect.size.y <= 2.0 * 17.0 + 24.0 + MenuSizes.STRIP_LINE_GAP + 4.0, "%s: the strip is at most two lines under the emblem, %.1f" % [where, strip_rect.size.y])
	if layout.is_side():
		_ok(strip_rect.position.y >= title_rect.position.y - SLACK and strip_rect.end.y <= title_rect.end.y + SLACK, "%s: the strip sits in the title row" % where)
		_ok(strip_rect.end.x <= _rect(layout).end.x + SLACK, "%s: the strip ends at the right edge" % where)
		var title_label: Control = title.get_child(1) as Control
		_ok(_rect(title_label).end.x <= strip_rect.position.x + SLACK, "%s: the strip is right of the title" % where)
		_ok(absf(strip_rect.end.x - _rect(layout).end.x) <= SLACK, "%s: the strip is right aligned" % where)
		_ok(_rect(tabs).position.y >= title_rect.end.y - SLACK, "%s: the rail starts under the title row" % where)
	else:
		_ok(strip_rect.position.y >= title_rect.end.y - SLACK, "%s: the strip is under the title row" % where)
		_ok(strip_rect.end.y <= _rect(tabs).position.y + SLACK, "%s: the strip is above the tabs" % where)
		_ok(absf(strip_rect.size.x - _rect(layout).size.x) <= SLACK, "%s: the strip is the column wide, %s against %s" % [where, strip_rect.size.x, _rect(layout).size.x])
	var parts: Array[Control] = [strip.rank_part, strip.stars_part]
	_ok(not _overlap(_rect(parts[0]), _rect(parts[1])), "%s: the rank and the stars do not overlap" % where)
	_ok(_rect(strip.points_line).position.y >= _rect(strip.rank_part).end.y - SLACK, "%s: the points line is under the rank" % where)
	_ok(strip.points_line.get_line_count() <= 2, "%s: line 2 is %d lines" % [where, strip.points_line.get_line_count()])


## Every Top 10 row: the stars sit between the score and the daily tag, clear
## of both and of the place box, and nothing is pushed off the row.
func _scan_rows(screen: Control, body: ScoresTopBody, window: Shape, where: String) -> void:
	_scan([screen.get(&"layout")], window, where)
	for info: Dictionary in body.rows:
		var stars: StarRow = info["stars"] as StarRow
		var score: Label = info["score"] as Label
		var detail: Label = info["detail"] as Label
		var place: int = info["place"]
		if not stars.is_visible_in_tree():
			continue
		var s: Rect2 = _rect(stars)
		_ok(not _overlap(s, _rect(score)), "%s: row %d: the stars %s are clear of the score %s" % [where, place, s, _rect(score)])
		_ok(s.position.x >= _rect(score).end.x - SLACK, "%s: row %d: the stars are right of the score" % [where, place])
		_ok(absf(s.size.x - 40.0) <= SLACK and absf(s.size.y - 12.0) <= SLACK, "%s: row %d: the small group is 40 by 12, %s" % [where, place, s.size])
		if info["daily"] != null:
			_ok(s.end.x <= _rect(info["daily"] as Control).position.x + SLACK, "%s: row %d: the stars end before the Daily tag" % [where, place])
		_ok(_rect(score).end.x <= _rect(detail).end.x + SLACK, "%s: row %d: the score stays on the row" % [where, place])
		_ok(score.get_combined_minimum_size().x <= _rect(score).size.x + SLACK, "%s: row %d: the score is not squeezed" % [where, place])


# The Stats tab --------------------------------------------------------------------------

func _stats_all(window: Shape, skin_id: StringName) -> void:
	var screen: Control = await _open_scores(window, skin_id, _career(11230, 214), &"stats")
	var where: String = _where(window, skin_id, "stats, five charts")
	var body: StatsBody = screen.get(&"stats_body") as StatsBody
	_stats_checks(screen, body, window, where)
	# Scrolled to the Progress heading, the middle and the end.
	for at: int in [600, 1400, 100000]:
		body.scroll_vertical = at
		await _settle(screen)
		_stats_checks(screen, body, window, "%s, scrolled to %d" % [where, at])
	var empty: Control = await _open_scores(window, skin_id, _career(0, 0), &"stats")
	_app.history.clear()
	_app.stats_changed.emit()
	await _settle(empty)
	_stats_checks(empty, empty.get(&"stats_body") as StatsBody, window, _where(window, skin_id, "stats, nothing solved"))


func _stats_checks(screen: Control, body: StatsBody, window: Shape, where: String) -> void:
	_scan([screen.get(&"layout")], window, where)
	var view: Rect2 = _rect(body)
	for level: int in Levels.COUNT:
		var chart: ProgressChart = body.charts[level]
		var caption: Label = body.chart_captions[level]
		var card: Control = chart.get_parent().get_parent() as Control
		_ok(card.name == "Chart" + Levels.name_of(level), "%s: card %s is the %s card" % [where, card.name, Levels.name_of(level)])
		_ok(_rect(caption).size.x > 0.0 and caption.get_line_count() <= 2, "%s: the %s caption is %d lines" % [where, Levels.name_of(level), caption.get_line_count()])
		_ok(_inside(_rect(caption), _rect(card)), "%s: the caption of %s is inside its card" % [where, Levels.name_of(level)])
		_ok(caption.get_combined_minimum_size().y <= _rect(caption).size.y + SLACK, "%s: the caption of %s is not clipped" % [where, Levels.name_of(level)])
		if chart.visible:
			var plot: Rect2 = _rect(chart)
			_ok(absf(plot.size.y - ProgressChart.PLOT_H) <= SLACK, "%s: the %s plot is 56 tall, %.1f" % [where, Levels.name_of(level), plot.size.y])
			_ok(_inside(plot, _rect(card)) and plot.end.y <= _rect(caption).position.y + SLACK, "%s: the %s plot is in its card above the caption" % [where, Levels.name_of(level)])
		else:
			_ok(body.charts[level].times().is_empty() or not body.charts[level].visible, "%s: the %s chart hides with no times" % [where, Levels.name_of(level)])
	var squares: Rect2 = _rect(body.lesson_squares)
	_ok(_inside(squares, _rect(body.lesson_squares.get_parent() as Control)), "%s: the eight lesson squares fit their card (%.1f)" % [where, squares.size.x])
	_ok(body.lesson_squares.total == 8 and squares.size.x >= 8.0 * UiSizes.LESSON_SQUARE, "%s: eight squares" % where)
	var bar: VScrollBar = body.get_v_scroll_bar()
	if bar.visible:
		_ok(_rect(body.progress_heading).size.x > 0.0, "%s: the heading has a size" % where)
	_ok(_rect(body.progress_heading).size.y >= 0.0 and view.size.x > 0.0, "%s: the body has a view" % where)


# The Daily screen -----------------------------------------------------------------------

func _open_daily(window: Shape, skin_id: StringName, setup: int) -> Control:
	_new_app(window, skin_id, DEFAULT_TODAY)
	_fill(false)
	match setup:
		0:
			# Waiting: three days on time, the 4th saved and solved late, 2 hours of solved rows.
			for date: String in ["2026-12-01", "2026-12-02", "2026-12-03"]:
				for level: int in 3:
					var seconds: int = Stars.limit_seconds(level)
					_app.daily.record(date, level, seconds, Scoring.points(level) + Scoring.time_bonus(level, seconds), date)
			_app.daily.record("2026-12-04", Levels.EASY, 700, 300, DEFAULT_TODAY)
			# Today: every row solved, the longest caption.
			for level: int in Levels.COUNT:
				_app.daily.record(DEFAULT_TODAY, level, 3725 if level == Levels.EXPERT else 400 + level * 90, 1000 if level == Levels.EXPERT else 300 + level * 70, DEFAULT_TODAY)
		1:
			# Waiting with the 4th saved and not solved.
			for date: String in ["2026-12-01", "2026-12-02", "2026-12-03"]:
				_app.daily.record(date, Levels.BEGINNER, 300, 90, date)
		2:
			# Ready.
			pass
		_:
			# Recharging.
			for date: String in ["2026-12-01", "2026-12-02", "2026-12-03", "2026-12-05"]:
				_app.daily.record(date, Levels.BEGINNER, 300, 90, date)
	_app.goto(AppService.DAILY)
	return await _fit(window)


func _daily_all(window: Shape, skin_id: StringName) -> void:
	for setup: int in 4:
		var screen: Control = await _open_daily(window, skin_id, setup)
		var tag: String = ["waiting, solved rows and a saved day solved late", "waiting, a saved day not solved", "ready", "recharging"][setup]
		_daily_checks(screen, window, _where(window, skin_id, "daily, " + tag), setup)
		if setup == 0:
			var list: ScrollContainer = (screen.get(&"left_scroll") as ScrollContainer) if (screen.get(&"layout") as DailyLayout).is_wide() else (screen.get(&"one_scroll") as ScrollContainer)
			list.scroll_vertical = 100000
			await _settle(screen)
			_daily_checks(screen, window, _where(window, skin_id, "daily, " + tag + ", scrolled to the end"), setup)
			# Another month, then back, keeps the marks right.
			screen.call(&"show_previous_month")
			await _settle(screen)
			_daily_checks(screen, window, _where(window, skin_id, "daily, November"), -1)


func _daily_checks(screen: Control, window: Shape, where: String, setup: int) -> void:
	_scan([screen.get(&"layout")], window, where)
	_check_back_button(screen, window, where)
	var streak: Control = screen.get(&"streak_card") as Control
	var label: Label = screen.get(&"saver_label") as Label
	var icon: IconView = screen.get(&"saver_icon") as IconView
	var card: Rect2 = _rect(streak)
	_ok(_inside(_rect(label), card) and _inside(_rect(icon), card), "%s: the saver line is inside the streak card" % where)
	_ok(_rect(icon).end.x <= _rect(label).position.x + SLACK, "%s: the shield is left of the saver text" % where)
	_ok(label.get_line_count() <= 2, "%s: the saver text is %d lines" % [where, label.get_line_count()])
	_ok(absf(_rect(icon).size.x - MenuSizes.SAVER_ICON) <= SLACK, "%s: the saver shield is 14 dp" % where)
	_ok(_rect(label).position.y >= _rect(screen.get(&"streak_value") as Control).end.y - SLACK, "%s: the saver line is under the values" % where)
	_ok(label.text.begins_with("Streak saver") or label.text.begins_with("Yesterday"), "%s: the saver text reads '%s'" % [where, label.text])
	var grid: MonthGrid = screen.get(&"grid") as MonthGrid
	var saved: MonthDayCell = grid.cell_of("2026-12-04")
	if saved != null and setup >= 0 and setup <= 1:
		var cell: Rect2 = _rect(saved)
		var glyph: Control = saved.find_child("SavedGlyph", false, false) as Control
		_ok(saved.has_saved_mark() and _inside(_rect(glyph), cell), "%s: the saved day shows its shield inside the cell" % where)
		_ok(absf(_rect(glyph).size.x - DailySizes.GLYPH) <= SLACK, "%s: the shield is 12 dp" % where)
		_ok(_rect(glyph).position.x - cell.position.x <= DailySizes.GLYPH_INSET + SLACK + 1.0 and cell.end.y - _rect(glyph).end.y <= DailySizes.GLYPH_INSET + SLACK + 1.0, "%s: the shield is at the bottom left" % where)
		if saved.has_glyph():
			var check: Control = saved.find_child("Glyph", false, false) as Control
			_ok(not _overlap(_rect(glyph), _rect(check)), "%s: the shield and the done mark do not overlap" % where)
			_ok(_rect(check).position.x >= _rect(glyph).end.x - SLACK, "%s: the shield is left of the done mark" % where)
	if setup == 0:
		# Today's rows are all solved: each shows its stars, clear of the name and the pips.
		var stars: Array = screen.get(&"row_stars")
		var rows: Array = screen.get(&"level_buttons")
		for level: int in Levels.COUNT:
			var star_row: StarRow = stars[level] as StarRow
			if screen.call(&"selected_date") != DEFAULT_TODAY:
				break
			_ok(star_row.visible, "%s: the %s row shows its stars" % [where, Levels.name_of(level)])
			var s: Rect2 = _rect(star_row)
			var row: Rect2 = _rect(rows[level] as Control)
			_ok(_inside(s, row), "%s: the stars of %s are inside the row" % [where, Levels.name_of(level)])
			_ok(absf(s.size.x - 40.0) <= SLACK and absf(s.size.y - 12.0) <= SLACK, "%s: the small group is 40 by 12" % where)
			_ok(absf(row.size.y - UiSizes.ROW) <= SLACK, "%s: the row stays 64 tall, %.1f" % [where, row.size.y])
			for child: Node in (rows[level] as Control).get_child(0).get_children():
				if child is LevelPips:
					_ok(s.end.x + 8.0 <= _rect(child as Control).position.x + SLACK, "%s: the stars of %s are 8 dp or more from the pips" % [where, Levels.name_of(level)])


# Dialogs --------------------------------------------------------------------------------



func _check_back(window: Shape) -> void:
	var where: String = "%s, Back" % window.label
	# The entry screen: Back returns to level select and the digits stay.
	var entry: Control = await _open_entry(window, &"pop_light", 12)
	_app.go_back()
	_ok(_app.current_screen() == AppService.LEVEL_SELECT, "%s: Back on the entry screen returns to level select" % where)
	var kept: int = 0
	for digit: int in _app.own_entry:
		kept += 1 if digit != 0 else 0
	_ok(kept == 12, "%s: the 12 digits stay in the app, %d" % [where, kept])
	await process_frame
	await process_frame
	_ok(not is_instance_valid(entry) and _app.own_checked.get_connections().is_empty(), "%s: the entry screen is gone and no longer listens" % where)
	# Its dialog: Back closes the dialog first, and the player stays.
	var asked: Control = await _open_entry(window, &"pop_light", 81, true)
	(asked.get(&"entry") as EntryController).set_givens(_digits("530070000600195000098000060800060003400803001700020006060000280000419005000080079"))
	var session: GameSession = _app.session
	asked.call(&"start")
	await _settle(asked)
	var confirm: ConfirmDialog = asked.get(&"confirm") as ConfirmDialog
	_ok(confirm.is_open(), "%s: the entry dialog is open" % where)
	_app.go_back()
	_ok(not confirm.is_open() and _app.current_screen() == AppService.OWN_ENTRY and _app.session == session, "%s: Back on the entry dialog is Keep playing and stays on the entry screen" % where)
	# The code screen.
	var code: Control = await _open_code(window, &"pop_light")
	code.call(&"type_text", "k7q2")
	_app.go_back()
	_ok(_app.current_screen() == AppService.LEVEL_SELECT, "%s: Back on the code screen returns to level select" % where)
	var again: Control = await _open_code(window, &"pop_light", true)
	again.call(&"type_text", PuzzleCode.encode(PuzzleId.make(Levels.EASY, 77)))
	var held: GameSession = _app.session
	again.call(&"start")
	await _settle(again)
	var ask: ConfirmDialog = again.get(&"confirm") as ConfirmDialog
	_ok(ask.is_open(), "%s: the code dialog is open" % where)
	_app.go_back()
	_ok(not ask.is_open() and _app.current_screen() == AppService.CODE and _app.session == held, "%s: Back on the code dialog is Keep playing and stays on the code screen" % where)
	_ok((again.get(&"field") as LineEdit).text != "", "%s: the code is still typed" % where)
	# Level select goes back to the main menu.
	_new_app(window, &"pop_light")
	_app.goto(AppService.MAIN_MENU)
	_app.goto(AppService.LEVEL_SELECT)
	await _fit(window)
	_app.go_back()
	_ok(_app.current_screen() == AppService.MAIN_MENU, "%s: Back on level select returns to the main menu" % where)
	# Scores and Daily go back as before.
	for tab: StringName in [&"scores", &"stats", &"trophies"]:
		var screen: Control = await _open_scores(window, &"pop_light", _career(500, 3), tab)
		_app.go_back()
		_ok(_app.current_screen() == AppService.TITLE, "%s: Back on the %s tab leaves the Scores screen" % [where, tab])
	var daily: Control = await _open_daily(window, &"pop_light", 0)
	_app.go_back()
	_ok(_app.current_screen() != AppService.DAILY, "%s: Back leaves the Daily screen" % where)
