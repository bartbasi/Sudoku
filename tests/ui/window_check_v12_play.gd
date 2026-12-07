extends SceneTree
## Layout checks for the 1.2 play side screens on the window shapes of
## DESIGN_SYSTEM.md 4.11 and 4.10, in a running scene tree: the play screen in a
## strict puzzle (the Redo key, the mistake marks, a held digit; also with Show
## candidates and Show timer off, a daily and an own puzzle), the pause menu with
## the code row and the Mistakes line, the completion screen in its worst case
## (three stars, Rank up, four stickers, a strict receipt, the code block), the
## own puzzle completion, Puzzle over and the Settings screen. Not a test file:
## tests/ui/test_window_layout_v12_play.gd runs this script as a child process.
## Run it alone with:
##
##   timeout 900 godot --headless --path . --script res://tests/ui/window_check_v12_play.gd
##
## Every window checks every screen in Pop light; a few windows also check all
## five skins. The checks: everything inside the safe rect (sideways inside its
## scroll for scrolled content), every child inside its parent, nothing tappable
## under 48 by 48 dp (the one accepted exception: Undo, Redo and Erase are 42.7
## by 48 in a pad column under 320 dp), no text clipped or on another text, no
## horizontal scrolling, no scroll bar over content. Prints one line per failure
## and exits 0 only when every check passes. Saves go to user://, wiped before
## and after.
## Owner: ui-systems-dev.

const Fx := preload("res://tests/save/save_fixtures.gd")
const Model := preload("res://tools/design/layout_model.gd")
const DataCheck := preload("res://src/core/data_check.gd")
## Rects may touch; anything closer than this counts as an overlap.
const SLACK: float = 0.5
const SETTLE_FRAMES: int = 4
const WATCHDOG_SECONDS: float = 880.0
const TODAY: String = "2026-12-02"
## Windows that also run every skin (the first words of their labels).
const SKIN_WINDOWS: Array[String] = ["320 x 568", "360 x 800", "inner top half", "Fold5 inner 690 x 829"]
## The accepted exception: the three tools in a column under 320 dp.
const NARROW_TOOL_TOUCH: float = 42.6
const TOOLS: Array[StringName] = [&"undo", &"redo", &"erase"]
const PAD_CONTROLS: Array[StringName] = [
	&"pad:1", &"pad:2", &"pad:3", &"pad:4", &"pad:5", &"pad:6", &"pad:7", &"pad:8", &"pad:9",
	&"place", &"cross_out", &"undo", &"redo", &"erase",
]

var SAVE_DIR: String = "user://window_check_v12_play_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
var _failures: PackedStringArray = PackedStringArray()
var _checks: int = 0
var _app: AppService = null
var _host: Control = null
var _skin: GameSkin = null
var _links: PackedStringArray = PackedStringArray()


class Shape extends RefCounted:
	var label: String
	var size: Vector2
	var safe: Rect2
	var expected: int = -1


func _initialize() -> void:
	create_timer(WATCHDOG_SECONDS).timeout.connect(func() -> void:
		print("window_check_v12_play: FAIL timed out after %d s" % int(WATCHDOG_SECONDS))
		quit(2))
	_run.call_deferred()


func _run() -> void:
	Fx.wipe(SAVE_DIR)
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	var windows: Array[Shape] = _shapes()
	for window: Shape in windows:
		await _all_screens(window, &"pop_light")
	for window: Shape in windows:
		if not _runs_skins(window):
			continue
		for id: StringName in Settings.SKIN_IDS:
			if id != &"pop_light":
				await _all_screens(window, id)
	await _check_completion_arrival()
	await _check_back_behaviour(windows[0])
	_end_app()
	Fx.wipe(SAVE_DIR)
	for line: String in _failures:
		print("FAIL ", line)
	print("window_check_v12_play: %d checks, %d failed" % [_checks, _failures.size()])
	quit(0 if _failures.is_empty() else 1)


func _all_screens(window: Shape, skin_id: StringName) -> void:
	for kind: StringName in [&"strict", &"daily", &"plain", &"own"]:
		await _check_play(window, skin_id, kind)
	for kind: StringName in [&"strict", &"own", &"own_beginner", &"hidden"]:
		await _check_pause(window, skin_id, kind)
	await _check_completion(window, skin_id)
	await _check_own_completion(window, skin_id, Levels.BEYOND)
	await _check_puzzle_over(window, skin_id)
	await _check_settings(window, skin_id)


func _runs_skins(window: Shape) -> bool:
	for prefix: String in SKIN_WINDOWS:
		if window.label.contains(prefix):
			return true
	return false


# Helpers ----------------------------------------------------------------------------------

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


func _tilted(node: Control) -> Rect2:
	return _local(node.get_global_transform() * Rect2(Vector2.ZERO, node.size))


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


func _new_app(window: Shape, skin_id: StringName, strict: bool = true) -> void:
	_end_app()
	Fx.wipe(SAVE_DIR)
	_links.clear()
	_app = AppService.new()
	_app.save_dir = SAVE_DIR
	_app.use_thread = false
	_app.date_source = func() -> String: return TODAY
	_app.link_opener = func(url: String) -> void: _links.append(url)
	_app.clipboard_setter = func(_text: String) -> void: pass
	_app.load_all()
	_app.settings.first_launch_answered = true
	_app.settings.strict_mode = strict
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
	if screen.has_method(&"relayout"):
		screen.call(&"relayout")
	for i: int in SETTLE_FRAMES:
		await process_frame
	if screen.has_method(&"relayout"):
		screen.call(&"relayout")
	await process_frame


func _where(window: Shape, skin_id: StringName, what: String) -> String:
	var tag: String = "" if skin_id == &"pop_light" else " [%s]" % skin_id
	return "%s%s, %s" % [window.label, tag, what]


func _collect(node: Node, out: Array[Control]) -> void:
	for child: Node in node.get_children():
		var control: Control = child as Control
		if control == null or not control.visible:
			continue
		out.append(control)
		_collect(control, out)


func _under_tilt(control: Control, roots: Array) -> bool:
	var at: Node = control.get_parent()
	while at != null and not roots.has(at):
		var item: Control = at as Control
		if item != null and not is_zero_approx(item.rotation):
			return true
		at = at.get_parent()
	return false


func _scroller_of(control: Control, roots: Array) -> ScrollContainer:
	var at: Node = control.get_parent()
	while at != null and not roots.has(at):
		if at is ScrollContainer:
			return at as ScrollContainer
		at = at.get_parent()
	return null


## Everything under the roots: inside the safe rect (sideways inside its scroll
## when scrolled), inside its parent, tappable things 48 by 48 or more, text that
## fits its box and stays off other text, no scroll bar over content.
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
		# Inside a tilted sticker a child's global rect is not its place on screen;
		# only its text fit is checked.
		if _under_tilt(control, roots):
			if control is Label:
				var inner: Label = control as Label
				var inner_need: Vector2 = inner.get_combined_minimum_size()
				_ok(inner_need.x <= inner.size.x + SLACK and inner_need.y <= inner.size.y + SLACK, "%s: the text '%s' needs %s but has %s (clipped)" % [where, inner.text, inner_need, inner.size])
			continue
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
	_ok(_inside(view, window.safe), "%s: the scroll %s inside the safe rect" % [where, view])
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


func _check_touch_areas(buttons: Array[Button], where: String) -> void:
	var rects: Array[Rect2] = []
	var names: Array[String] = []
	for button: Button in buttons:
		var touch: Rect2 = _touch(button)
		_ok(touch.size.x >= Layout.TOUCH_MIN - SLACK and touch.size.y >= Layout.TOUCH_MIN - SLACK, "%s: %s touch area %s is 48 by 48 or more" % [where, button.name, touch.size])
		for i: int in rects.size():
			_ok(not _overlap(touch, rects[i]), "%s: %s %s overlaps %s %s" % [where, button.name, touch, names[i], rects[i]])
		rects.append(touch)
		names.append(String(button.name))


func _check_text_overlap(labels: Array[Label], seen: Array[Rect2], where: String) -> void:
	for i: int in labels.size():
		_checks += 1
		for j: int in range(i + 1, labels.size()):
			if _overlap(seen[i], seen[j]):
				_failures.append("%s: the text '%s' %s overlaps '%s' %s" % [where, labels[i].text, seen[i], labels[j].text, seen[j]])


## A real puzzle's givens, for an own puzzle.
func _own_givens() -> PackedInt32Array:
	return PuzzleSource.get_puzzle(Levels.BEGINNER, 7).givens


func _place_wrong(session: GameSession, count: int) -> void:
	var made: int = 0
	for cell: int in Sudoku.CELLS:
		if made >= count:
			break
		if session.board.digits[cell] == 0:
			session.select(cell)
			session.press_digit(session.solution[cell] % 9 + 1)
			made += 1
	session.clear_selection()


# The play screen ---------------------------------------------------------------------------

func _start_play(kind: StringName) -> void:
	match kind:
		&"daily":
			_app.start_daily("2026-11-20", Levels.BEGINNER)
		&"own":
			_app.start_own(_own_givens())
			_app.start_checked_own()
		_:
			_app.start_new_puzzle(Levels.MEDIUM)


func _check_play(window: Shape, skin_id: StringName, kind: StringName) -> void:
	_new_app(window, skin_id, kind != &"plain")
	_start_play(kind)
	var session: GameSession = _app.session
	if kind == &"plain":
		# Show candidates and Show timer off, in a puzzle that is not strict.
		_app.set_show_candidates(false)
		_app.set_show_timer(false)
	else:
		_place_wrong(session, 1)
	session.add_time(3725.0)
	var screen: Control = await _fit(window)
	var where: String = _where(window, skin_id, "play (%s)" % kind)
	var area: PlayArea = screen.get(&"play_area") as PlayArea
	var hud: PlayHud = screen.get(&"hud") as PlayHud
	var marks: MistakeMarks = screen.get(&"mistake_marks") as MistakeMarks
	hud.refresh()
	# A digit held on the pad, with nothing selected.
	area.controller.handle(BoardAction.create(BoardAction.Kind.PAD, -1, 5))
	await process_frame
	_ok(area.controller.held_digit() == 5 and area.pad.held() == 5, "%s: a digit is held" % where)
	var arrangement: int = area.arrangement()
	_ok(arrangement == window.expected, "%s: arrangement %d, 4.11 says %d" % [where, arrangement, window.expected])
	var content: Rect2 = window.safe.grow(-_skin.page_margin)
	var board: Rect2 = _rect(area.view)
	var band: Rect2 = _local(area.band_rect_global())
	var header: Rect2 = _rect(hud)
	var sticker_holder: Control = screen.get(&"level_sticker") as Control
	var sticker: Rect2 = _tilted(sticker_holder.get_node(^"Face") as Control)
	var cup: Rect2 = _touch(screen.get(&"coffee_button") as Control)
	var pause_rect: Rect2 = _rect(hud.pause_touch)
	var faces: Rect2 = _local(area.pad.control_rect_global(&"pad:1").merge(area.pad.control_rect_global(&"erase")))
	var keys: Rect2 = Rect2(faces.position, faces.size + Vector2(_skin.shadow_offset, _skin.shadow_offset))
	_ok(_inside(sticker, band), "%s: the sticker %s inside the band %s" % [where, sticker, band])
	_ok(not _overlap(sticker, board) and not _overlap(sticker, cup) and not _overlap(sticker, keys), "%s: the sticker %s stays off the board, the cup and the keys" % [where, sticker])
	_ok(_inside(header, content) and is_equal_approx(header.size.y, Layout.HEADER_ROW), "%s: the header row %s" % [where, header])

	# The mistake marks (12.3): only in a strict puzzle, beside the sticker.
	var strict: bool = session.strict
	_ok(marks.visible == strict, "%s: the marks show exactly in a strict puzzle" % where)
	if strict:
		var mark_rect: Rect2 = _rect(marks)
		_ok(is_equal_approx(mark_rect.size.x, 56.0) and is_equal_approx(mark_rect.size.y, 16.0), "%s: the marks are 56 by 16, not %s" % [where, mark_rect.size])
		_ok(_inside(mark_rect, band) and _inside(mark_rect, window.safe), "%s: the marks %s inside the band %s" % [where, mark_rect, band])
		_ok(not _overlap(mark_rect, sticker) and not _overlap(mark_rect, cup) and not _overlap(mark_rect, board) and not _overlap(mark_rect, keys) and not _overlap(mark_rect, header), "%s: the marks %s overlap the sticker %s, the cup %s, the board or the keys" % [where, mark_rect, sticker, cup])
		_ok(absf(mark_rect.get_center().y - sticker.get_center().y) <= 1.5, "%s: the marks' center is on the sticker's" % where)
		_ok(marks.count == session.mistakes and marks.count == 1, "%s: one mark filled" % where)
		if arrangement == Layout.Arrangement.SIDE:
			_ok(mark_rect.end.x <= sticker.position.x - _skin.space_s + 1.5, "%s: side by side the marks are left of the sticker, 8 dp off" % where)
			_ok(cup.end.x <= mark_rect.position.x + SLACK, "%s: the cup is left of the marks" % where)
		else:
			_ok(mark_rect.position.x >= sticker.end.x + _skin.space_s - 1.5, "%s: stacked the marks are right of the sticker, 8 dp off" % where)
			_ok(mark_rect.end.x <= cup.position.x + SLACK, "%s: the marks end %.1f before the cup at %.1f" % [where, mark_rect.end.x, cup.position.x])

	# The header row keeps its places (12.12): hide the time, then the score.
	var before: Array[Rect2] = [_rect(hud.hint_touch), _rect(hud.time_block), _rect(hud.score_block), _rect(hud.pause_touch)]
	var items: Array[Control] = [hud.hint_touch, hud.time_block, hud.score_block, hud.pause_touch]
	for i: int in items.size():
		for j: int in range(i + 1, items.size()):
			_ok(not _overlap(before[i], before[j]), "%s: %s overlaps %s in the header row" % [where, items[i].name, items[j].name])
		_ok(_inside(before[i], header), "%s: %s %s inside the header row %s" % [where, items[i].name, before[i], header])
	hud.set_time_visible(false)
	hud.set_score_visible(false)
	await process_frame
	await process_frame
	for i: int in items.size():
		_ok(_rect(items[i]).is_equal_approx(before[i]), "%s: %s moved when the time and score places were emptied" % [where, items[i].name])
	hud.set_time_visible(_app.settings.show_timer)
	hud.set_score_visible(not session.is_own())
	_ok(is_equal_approx(hud.time_block.modulate.a, 1.0 if _app.settings.show_timer else 0.0), "%s: the time place follows Show timer" % where)
	if session.is_own():
		_ok(hud.score_block.modulate.a == 0.0, "%s: an own puzzle's score place is empty" % where)

	# The touch areas of the header row and the pad (the pad keys are in the board tests).
	_scan([hud], window, where)
	_ok(_touch(hud.hint_button).size.x >= 47.5 and _touch(hud.pause_button).size.y >= 47.5, "%s: Hint and Pause have 48 dp touch areas" % where)
	var narrow: bool = faces.size.x < 316.0 - 0.01
	for control: StringName in PAD_CONTROLS:
		var touch: Rect2 = _local(area.pad.touch_rect_global(control))
		if touch.size == Vector2.ZERO:
			_ok(control == &"place" or control == &"cross_out", "%s: the pad control %s has a touch area" % [where, control])
			continue
		var min_x: float = NARROW_TOOL_TOUCH if narrow and control in TOOLS else Layout.TOUCH_MIN
		_ok(touch.size.x >= min_x - 0.01 and touch.size.y >= Layout.TOUCH_MIN - 0.01, "%s: %s touch area %s under %s by 48" % [where, control, touch.size, min_x])
		_ok(_inside(touch, window.safe), "%s: the %s touch area %s inside the safe rect" % [where, control, touch])
	_ok(area.pad.control_rect_global(&"redo").has_area() and area.pad.control_rect_global(&"undo").has_area(), "%s: Undo and Redo are on the pad" % where)
	var mode_shown: bool = area.pad.control_rect_global(&"place").has_area()
	_ok(mode_shown == _app.settings.show_candidates, "%s: the mode buttons show exactly with Show candidates (%s)" % [where, mode_shown])
	var undo: Rect2 = _local(area.pad.touch_rect_global(&"undo"))
	var redo: Rect2 = _local(area.pad.touch_rect_global(&"redo"))
	var erase: Rect2 = _local(area.pad.touch_rect_global(&"erase"))
	_ok(not _overlap(undo, redo) and not _overlap(redo, erase) and not _overlap(undo, erase), "%s: Undo, Redo and Erase do not overlap" % where)
	_ok(absf(undo.size.x - redo.size.x) <= 0.1 and absf(undo.size.y - redo.size.y) <= 0.1, "%s: Redo is the size of Undo" % where)


# The pause menu ------------------------------------------------------------------------------

func _check_pause(window: Shape, skin_id: StringName, kind: StringName) -> void:
	_new_app(window, skin_id, kind != &"hidden")
	match kind:
		&"own", &"own_beginner":
			_app.start_own(_own_givens())
			_app.start_checked_own()
			# The longest line: "Your own puzzle: Beyond Expert" wraps to two.
			# An ordinary grade ("Beginner" is the longest) stays on one line.
			_app.session.level = Levels.BEYOND if kind == &"own" else Levels.BEGINNER
		_:
			# A daily puzzle, so the code is the same on every run.
			_app.start_daily(TODAY, Levels.HARD)
	if kind == &"hidden":
		_app.set_show_timer(false)
	if _app.session.strict:
		_place_wrong(_app.session, 2)
	var screen: Control = _app.current_screen_node()
	screen.call(&"show_pause")
	screen = await _fit(window)
	var pause: PauseMenu = screen.get(&"pause_menu") as PauseMenu
	await _settle(screen)
	pause.modulate.a = 1.0
	var where: String = _where(window, skin_id, "pause menu (%s)" % kind)
	_scan([pause.halves], window, where)
	var info: Rect2 = _rect(pause.halves.get_child(0) as Control)
	var second: Rect2 = _rect(pause.halves.get_child(1) as Control)
	_ok(not _overlap(info, second), "%s: the group %s and the buttons %s do not overlap" % [where, info, second])
	var side: bool = window.expected == Layout.Arrangement.SIDE
	_ok(pause.halves.is_side() == side, "%s: two halves only side by side" % where)
	_ok(pause.shrink_step >= 0 and pause.shrink_step <= 3, "%s: shrink step %d" % [where, pause.shrink_step])
	if side:
		_ok(pause.shrink_step == 1 or pause.shrink_step == 0, "%s: side by side no step beyond the title" % where)
	var strict: bool = _app.session.strict
	_ok(pause.mistakes_row.visible == strict, "%s: the Mistakes line shows exactly in a strict puzzle" % where)
	if strict:
		_ok(pause.mistakes_label.text == "Mistakes: 2 of 3" and pause.mistake_marks.count == 2, "%s: Mistakes: 2 of 3 with two marks" % where)
		_ok(_inside(_rect(pause.mistake_marks), window.safe) and not _overlap(_rect(pause.mistake_marks), _rect(pause.mistakes_label)), "%s: the marks sit beside the line" % where)
	if kind == &"own_beginner":
		var own_label: Label = UiKit.sticker_label(pause.level_box.get_child(0) as Control)
		# Stacked, every window is wide enough. In the smallest side by side
		# window the left half is a little too narrow, and the sticker may wrap.
		if not side:
			_ok(own_label.get_line_count() == 1, "%s: Your own puzzle: Beginner is on one line (%d)" % [where, own_label.get_line_count()])
		var sticker_rect: Rect2 = _rect(pause.level_box)
		var time_rect: Rect2 = _rect(pause.time_label)
		_ok(not _overlap(sticker_rect, time_rect), "%s: the time %s and the sticker %s do not overlap" % [where, time_rect, sticker_rect])
		_ok(_inside(time_rect, window.safe), "%s: the time is inside the safe area" % where)
	var has_code: bool = kind != &"own" and kind != &"own_beginner"
	_ok(pause.code_block.visible == has_code, "%s: the code row shows exactly for an ordinary puzzle" % where)
	if has_code:
		var plate: Rect2 = _rect(pause.code_block.plate)
		var copy: Rect2 = _rect(pause.code_block.copy_button)
		_ok(not _overlap(plate, copy) and plate.end.x <= copy.position.x + SLACK, "%s: the plate is left of Copy" % where)
		_ok(is_equal_approx(plate.size.y, 48.0) and copy.size.y >= 47.5 and copy.size.x >= 109.5, "%s: the plate is 48 tall and Copy 110 by 48 (%s, %s)" % [where, plate.size, copy.size])
		_ok(pause.code_block.code_label.fitted_size() >= CodeLabel.MIN_SIZE, "%s: the code fits its plate" % where)
		var label_rect: Rect2 = _rect(pause.code_block.code_label)
		var shown: String = pause.code_block.code_label.code()
		_ok(label_rect.size.x >= CodeLabel.code_width(shown.substr(0, 4), shown.substr(5), CodeLabel.MIN_SIZE) - SLACK, "%s: the compact code %s needs %.1f at 18 dp, has %.1f" % [where, shown, CodeLabel.code_width(shown.substr(0, 4), shown.substr(5), CodeLabel.MIN_SIZE), label_rect.size.x])
		# A typical code fits every window; the widest possible one fits a 304 dp column.
		var avail: float = label_rect.size.x
		_ok(avail >= CodeLabel.code_width("K7Q2", "9FXM", CodeLabel.MIN_SIZE) - SLACK, "%s: K7Q2-9FXM needs %.1f at 18 dp, the plate has %.1f" % [where, CodeLabel.code_width("K7Q2", "9FXM", CodeLabel.MIN_SIZE), avail])
		if window.size.x >= 320.0 and not side:
			_ok(avail >= CodeLabel.code_width("WWWW", "WWWW", CodeLabel.MIN_SIZE) - SLACK, "%s: WWWW-WWWW needs %.1f at 18 dp, the plate has %.1f" % [where, CodeLabel.code_width("WWWW", "WWWW", CodeLabel.MIN_SIZE), avail])
	else:
		_ok(pause.code_block.visible == false, "%s: no code block" % where)
	_ok(pause.time_label.visible == (kind != &"hidden"), "%s: the time shows exactly with Show timer" % where)
	for button: Button in [pause.resume_button, pause.settings_button, pause.menu_button, pause.about_button]:
		_ok(_rect(button).size.y >= 47.5, "%s: %s keeps a 48 dp face at least" % [where, button.name])


# The completion screen -------------------------------------------------------------------------

func _worst_result() -> CompletionResult:
	var result: CompletionResult = CompletionResult.new()
	result.level = Levels.EXPERT
	result.seconds = 3725
	result.points_after_hints = 1000
	result.time_bonus = 400
	result.final_score = 1400
	result.hints_used = 5
	result.new_best = Stats.NEW_BEST_TIME | Stats.NEW_BEST_SCORE
	result.rank = 3
	result.daily_date = "2026-12-02"
	result.streak = 4
	result.new_trophies = [&"speedy", &"streak_3", &"solved_10", &"graduate"]
	result.stars = 3
	result.rank_before = 8
	result.rank_after = 9
	result.strict = true
	result.mistakes = 2
	result.code = PuzzleCode.encode(PuzzleId.make(Levels.HARD, 12345))
	return result


func _check_completion(window: Shape, skin_id: StringName) -> void:
	_new_app(window, skin_id)
	_app.goto(AppService.COMPLETION, _worst_result())
	var screen: Control = await _fit(window)
	var where: String = _where(window, skin_id, "completion")
	_scan([screen.get(&"halves") as Control], window, where)
	var scroll: ScrollContainer = screen.get(&"receipt_scroll") as ScrollContainer
	var view: Rect2 = _rect(scroll)
	var stars: StarRow = screen.get(&"star_row") as StarRow
	_ok(stars != null and stars.filled == 3, "%s: three stars" % where)
	var stars_rect: Rect2 = _rect(stars)
	_ok(_inside(stars_rect, view) and is_equal_approx(stars_rect.size.x, 144.0) and stars_rect.size.y >= 47.5, "%s: the stars row %s is whole in the scroll's view %s without scrolling" % [where, stars_rect, view])
	var rank: Control = screen.get(&"rank_up_sticker") as Control
	_ok(rank != null, "%s: the Rank up sticker" % where)
	if rank != null:
		var face: Rect2 = _tilted(rank.get_node(^"Face") as Control)
		_ok(_inside(face, view), "%s: the Rank up line %s is whole in the view %s without scrolling" % [where, face, view])
		_ok(face.position.y >= stars_rect.end.y - SLACK, "%s: Rank up comes under the stars" % where)
		var label: Label = rank.find_children("*", "Label", true, false)[0] as Label
		_ok(label.text == ThemeFactory.display_text(ThemeFactory.CELEBRATE_STICKER_LABEL, "Rank up: Grandmaster"), "%s: the Rank up words" % where)
	if window.label.contains("360 x 800"):
		for sticker: Control in screen.get(&"trophy_stickers"):
			_ok(_inside(_tilted(sticker.get_node(^"Face") as Control), view), "%s: the four trophy stickers show without scrolling at 360 by 800" % where)
	var receipt: Control = screen.find_child("Receipt", true, false) as Control
	var block: CodeBlock = screen.get(&"code_block") as CodeBlock
	_ok(block != null and _rect(block).position.y >= _rect(receipt).end.y - SLACK, "%s: the code block is under the receipt" % where)
	_ok((screen.get(&"mistakes_value") as Label).text == "2 of 3", "%s: Mistakes 2 of 3" % where)
	_ok(_rect(block.copy_button).size.y >= 47.5 and _rect(block.plate).size.y >= 47.5, "%s: Copy and the plate are 48 tall" % where)
	var buttons: Rect2 = _rect(screen.get(&"play_again_button") as Control)
	var content: Rect2 = window.safe.grow(-_skin.page_margin)
	_ok(_touch(screen.get(&"coffee_button") as Control).end.y >= content.end.y - 1.0, "%s: Buy me a coffee is pinned at the bottom" % where)
	_ok(view.end.y <= buttons.position.y + SLACK, "%s: the scroll sits above the buttons" % where)
	var burst: Rect2 = _rect(screen.find_child("Starburst", true, false) as Control)
	_ok(not _overlap(burst, view), "%s: the starburst stays off the scroll" % where)
	# Design finding B: shown with room, hidden when squeezed to the sticker.
	var burst_node: Starburst = screen.find_child("Starburst", true, false) as Starburst
	var solved_rect: Rect2 = _tilted(screen.find_child("Solved", true, false).get_node(^"Face") as Control)
	_ok(not burst_node.is_star_shown() or burst.size.y >= solved_rect.size.y + 39.0, "%s: a shown starburst %s is about the sticker %s plus 40 dp tall" % [where, burst.size, solved_rect.size])
	_ok(burst_node.is_star_shown() or burst.size.y < solved_rect.size.y + 41.0, "%s: a hidden starburst %s was too short" % [where, burst.size])


func _check_own_completion(window: Shape, skin_id: StringName, grade: int) -> void:
	_new_app(window, skin_id)
	var result: CompletionResult = CompletionResult.new()
	result.own = true
	result.own_level = grade
	result.level = -1
	result.seconds = 3725
	result.hints_used = 12
	_app.goto(AppService.COMPLETION, result)
	var screen: Control = await _fit(window)
	var where: String = _where(window, skin_id, "own puzzle completion")
	_scan([screen.get(&"halves") as Control], window, where)
	_ok(screen.get(&"play_again_button") == null and screen.get(&"star_row") == null and screen.get(&"code_block") == null, "%s: the short form has no Play again, stars or code" % where)
	var menu: Button = screen.get(&"menu_button") as Button
	var coffee: Button = screen.get(&"coffee_button") as Button
	_ok(_touch(menu).size.y >= 47.5 and _touch(coffee).size.y >= 47.5, "%s: Menu and Buy me a coffee are tappable" % where)
	_ok(_touch(coffee).position.y >= _rect(menu).end.y - SLACK, "%s: Buy me a coffee under Menu" % where)
	var scroll: ScrollContainer = screen.get(&"receipt_scroll") as ScrollContainer
	if window.expected != Layout.Arrangement.SIDE:
		var note: Control = screen.get(&"own_note") as Control
		_ok(_inside(_rect(note), _rect(scroll)), "%s: the note %s shows whole in the view %s" % [where, _rect(note), _rect(scroll)])
		if window.label.contains("320 x 568"):
			_ok(scroll.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED or scroll.get_v_scroll_bar().max_value <= scroll.get_v_scroll_bar().page + 0.5, "%s: nothing scrolls at 320 by 568 (12.6)" % where)
	_ok(screen.find_child("Solved", true, false) != null, "%s: SOLVED! stays" % where)


# Puzzle over -------------------------------------------------------------------------------------

func _check_puzzle_over(window: Shape, skin_id: StringName) -> void:
	_new_app(window, skin_id)
	_app.start_new_puzzle(Levels.EASY)
	_place_wrong(_app.session, 3)
	_ok(_app.has_over_puzzle(), "%s: the third mistake ended the puzzle" % _where(window, skin_id, "Puzzle over"))
	_app.current_screen_node().call(&"open_puzzle_over")
	var screen: Control = await _fit(window)
	var where: String = _where(window, skin_id, "Puzzle over")
	_ok(_app.current_screen() == AppService.PUZZLE_OVER, "%s: the screen is open" % where)
	var halves: HalvesBox = screen.get(&"halves") as HalvesBox
	_scan([halves], window, where)
	_ok(halves.is_side() == (window.expected == Layout.Arrangement.SIDE), "%s: two halves only side by side" % where)
	var marks: Rect2 = _rect(screen.get(&"marks") as Control)
	_ok(is_equal_approx(marks.size.x, 100.0) and is_equal_approx(marks.size.y, 28.0), "%s: the marks are 100 by 28, not %s" % [where, marks.size])
	var message: Rect2 = _rect(halves.get_child(0) as Control)
	var buttons: Rect2 = _rect(halves.get_child(1) as Control)
	_ok(not _overlap(message, buttons), "%s: the message and the buttons do not overlap" % where)
	var try_rect: Rect2 = _touch(screen.get(&"try_button") as Control)
	var new_rect: Rect2 = _touch(screen.get(&"new_button") as Control)
	_ok(try_rect.size.y >= 47.5 and new_rect.size.y >= 47.5 and not _overlap(try_rect, new_rect), "%s: both buttons are tappable and apart" % where)
	_ok(try_rect.position.y < new_rect.position.y, "%s: Try again first" % where)
	_ok(screen.find_child("CoffeeButton", true, false) == null, "%s: no Buy me a coffee" % where)


# Settings -----------------------------------------------------------------------------------------

func _check_settings(window: Shape, skin_id: StringName) -> void:
	_new_app(window, skin_id)
	_app.goto(AppService.SETTINGS)
	var screen: Control = await _fit(window)
	var where: String = _where(window, skin_id, "settings")
	_scan([screen.column], window, where)
	for switch_name: StringName in [&"strict_mode_switch", &"show_timer_switch"]:
		var switch: CheckButton = screen.get(switch_name) as CheckButton
		_ok(switch.is_visible_in_tree(), "%s: %s is in the list" % [where, switch_name])


# Behaviour in a running tree -----------------------------------------------------------------------

## The news arrives one thing at a time: the stars fill, then Rank up and the
## trophy stickers (12.6). The stars never fill again after a window change or
## Buy me a coffee.
func _check_completion_arrival() -> void:
	var window: Shape = _shape("360 x 800 arrival", 360.0, 800.0, 32.0, 24.0, Layout.Arrangement.STACKED)
	_new_app(window, &"pop_light")
	_app.goto(AppService.COMPLETION, _worst_result())
	var screen: UiScreen = _app.current_screen_node() as UiScreen
	screen.safe_rect_override = window.safe
	_app.apply_window(window.safe)
	for i: int in 3:
		await process_frame
	var stars: StarRow = screen.get(&"star_row") as StarRow
	var rank: Control = screen.get(&"rank_up_sticker") as Control
	var where: String = "arrival"
	_ok(stars.is_filling(), "%s: the stars fill when the screen opens" % where)
	_ok(rank.modulate.a == 0.0, "%s: Rank up waits for the last star" % where)
	for sticker: Control in screen.get(&"trophy_stickers"):
		_ok(sticker.modulate.a == 0.0, "%s: the trophy stickers wait for the last star" % where)
	stars.finish()
	await create_timer(1.3).timeout
	_ok(not stars.is_filling(), "%s: the fill is over" % where)
	_ok(rank.modulate.a >= 0.99, "%s: Rank up has arrived (%.2f)" % [where, rank.modulate.a])
	for sticker: Control in screen.get(&"trophy_stickers"):
		_ok(sticker.modulate.a >= 0.99, "%s: the trophy stickers have arrived (%.2f)" % [where, sticker.modulate.a])
	# A new window shape and Buy me a coffee do not fill the stars again.
	_app.apply_window(Rect2(0, 0, 320, 568))
	(screen.get(&"coffee_button") as Button).pressed.emit()
	for i: int in 4:
		await process_frame
	_ok(not stars.is_filling(), "%s: the stars never fill again" % where)
	_ok(stars.filled == 3, "%s: still three stars" % where)
	_ok(_links.size() == 1, "%s: Buy me a coffee opened the page once" % where)


func _check_back_behaviour(window: Shape) -> void:
	var where: String = "Back"
	_new_app(window, &"pop_light")
	_app.start_new_puzzle(Levels.EASY)
	_place_wrong(_app.session, 3)
	_app.current_screen_node().call(&"open_puzzle_over")
	await _fit(window)
	_app.go_back()
	_ok(_app.current_screen() == AppService.MAIN_MENU, "%s: Back on Puzzle over opens the main menu" % where)
	_app.goto(AppService.COMPLETION, _worst_result())
	await _fit(window)
	_app.go_back()
	_ok(_app.current_screen() == AppService.MAIN_MENU, "%s: Back on the completion screen opens the main menu" % where)
	_app.start_new_puzzle(Levels.EASY)
	var screen: Control = _app.current_screen_node()
	_app.go_back()
	_ok((screen.get(&"pause_menu") as PauseMenu).is_open(), "%s: Back on the play screen opens the pause menu" % where)
	_app.go_back()
	_ok(not (screen.get(&"pause_menu") as PauseMenu).is_open(), "%s: Back in the pause menu resumes" % where)
