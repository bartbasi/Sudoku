extends SceneTree
## Review captures for version 1.2 in any window size and skin. Not a test.
## Needs a window (headless has no renderer):
##
##   timeout 300 godot --path . --script res://tools/design/review_capture.gd -- 690x829 pop_light entry,play,completion
##
## Arguments: window size, skin id (pop_light, pop_dark, pop_mint, pop_grape,
## pop_ocean), a comma list of: menu, entry, play, completion, scores, stats,
## daily, lessons, lesson6, code. Writes build/v12/review/<size>-<skin>-<name>.png
## (git ignored). Saves go to user://review_capture, wiped first.
## Owner: senior-graphic-designer.

const OUT_DIR: String = "res://build/v12/review/"
const SAVE_DIR: String = "user://review_capture"
const TODAY: String = "2026-12-05"
const GRID: String = "534678912672195348198342567859761423426853791713924856961537284287419635345286179"

var _size: Vector2i = Vector2i(360, 800)
var _skin_id: StringName = &"pop_light"
var _only: PackedStringArray = PackedStringArray()
var _app: AppService = null


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0 and args[0].contains("x"):
		var parts: PackedStringArray = args[0].split("x")
		_size = Vector2i(parts[0].to_int(), parts[1].to_int())
	if args.size() > 1:
		_skin_id = StringName(args[1])
	if args.size() > 2:
		_only = args[2].split(",")
	_run.call_deferred()


func _want(name: String) -> bool:
	return _only.is_empty() or _only.has(name)


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	if DirAccess.dir_exists_absolute(SAVE_DIR):
		for file: String in DirAccess.get_files_at(SAVE_DIR):
			DirAccess.remove_absolute(SAVE_DIR.path_join(file))
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	root.size = _size
	root.content_scale_size = _size
	DisplayServer.window_set_size(_size)
	_app = root.get_node_or_null(^"App") as AppService
	_app.save_dir = SAVE_DIR
	_app.use_thread = false
	_app.date_source = func() -> String: return TODAY
	_app.link_opener = func(_url: String) -> void: pass
	_app.load_all()
	_app.settings.first_launch_answered = true
	_app.settings.strict_mode = true
	_app.set_skin(_skin_id)
	await process_frame
	var host: Control = (load("res://scenes/ui/main.tscn") as PackedScene).instantiate() as Control
	root.add_child(host)
	await _frames(60)
	_fill()

	if _want("menu"):
		_app.goto(AppService.MAIN_MENU)
		await _shot("menu")
	if _want("entry"):
		_app.goto(AppService.OWN_ENTRY)
		var entry: Control = _app.current_screen_node()
		var area: PlayArea = entry.get(&"area") as PlayArea
		var digits: PackedInt32Array = PackedInt32Array()
		digits.resize(Sudoku.CELLS)
		digits.fill(0)
		for i: int in 30:
			digits[i * 2] = GRID.unicode_at(i * 2) - 48
		(entry.get(&"entry") as EntryController).set_givens(digits)
		area.view.cell_pressed.emit(5)
		await _shot("entry")
		digits[1] = digits[0]
		(entry.get(&"entry") as EntryController).set_givens(digits)
		entry.call(&"start")
		await _shot("entry_clash")
		_app.go_back()
	if _want("play"):
		_app.abandon_puzzle()
		_app.start_new_puzzle(Levels.MEDIUM)
		_wrong(_app.session, 1)
		_app.session.add_time(768.0)
		await _frames(10)
		var play: PlayArea = _app.current_screen_node().get(&"play_area") as PlayArea
		play.controller.handle(BoardAction.create(BoardAction.Kind.PAD, -1, 5))
		await _shot("play")
		_app.abandon_puzzle()
		_app.goto(AppService.MAIN_MENU)
	if _want("completion"):
		var result: CompletionResult = CompletionResult.new()
		result.level = Levels.HARD
		result.seconds = 1350
		result.points_after_hints = 420
		result.time_bonus = 175
		result.final_score = 595
		result.hints_used = 2
		result.stars = 2
		result.rank_before = 2
		result.rank_after = 3
		result.strict = true
		result.mistakes = 1
		result.rank = 3
		result.new_trophies = [&"speedy", &"streak_3"]
		result.code = PuzzleCode.encode(PuzzleId.make(Levels.HARD, 12345))
		_app.goto(AppService.COMPLETION, result)
		await _frames(150)
		await _shot("completion")
		var scroll: ScrollContainer = _app.current_screen_node().get(&"receipt_scroll") as ScrollContainer
		scroll.scroll_vertical = 100000
		await _shot("completion_scrolled")
		_app.goto(AppService.MAIN_MENU)
	if _want("scores"):
		_app.goto(AppService.RECORDS)
		await _shot("scores")
		_app.go_back()
	if _want("stats"):
		_app.goto(AppService.RECORDS, &"stats")
		await _settle()
		var body: ScrollContainer = _app.current_screen_node().get(&"stats_body") as ScrollContainer
		var charts: Array[Node] = body.find_children("*", "ProgressChart", true, false)
		var n: int = 0
		for chart: Node in charts:
			if n == 1 or n == 3:
				var c: Control = chart as Control
				body.scroll_vertical = maxi(0, int(c.global_position.y - body.global_position.y) + body.scroll_vertical - 70)
				await _shot("stats_chart%d" % n)
			n += 1
		_app.go_back()
	if _want("daily"):
		_app.goto(AppService.DAILY)
		await _shot("daily")
		_app.go_back()
	if _want("lessons"):
		for i: int in range(1, 9):
			_app.lessons.mark_finished("lesson_%02d" % i)
		_app.goto(AppService.LESSONS)
		await _shot("lessons")
		var list: ScrollContainer = _app.current_screen_node().find_children("*", "ScrollContainer", true, false)[0] as ScrollContainer
		list.scroll_vertical = 100000
		await _shot("lessons_end")
		_app.go_back()
	if _want("lesson6"):
		var lesson: Object = _app.call(&"_find_lesson", "lesson_06") as Object
		_app.goto(AppService.LESSON, lesson)
		await _settle()
		var player: Control = _app.current_screen_node()
		var screens: Array = lesson.get(&"screens") as Array
		player.call(&"show_screen", screens.size() - 1)
		await _frames(10)
		await _shot("lesson6_last")
		var lesson_area: PlayArea = player.get(&"area") as PlayArea
		lesson_area.controller.handle(BoardAction.create(BoardAction.Kind.MODE))
		lesson_area.controller.handle(BoardAction.create(BoardAction.Kind.CELL, 27))
		lesson_area.controller.handle(BoardAction.create(BoardAction.Kind.PAD, -1, 8))
		await _shot("lesson6_praise")
		_app.go_back()
	if _want("code"):
		_app.goto(AppService.CODE)
		var code: Control = _app.current_screen_node()
		code.call(&"type_text", "k7q29")
		var fields: Array[Node] = code.find_children("*", "LineEdit", true, false)
		if not fields.is_empty():
			(fields[0] as LineEdit).grab_focus()
		await _shot("code_focus")
	quit()


func _fill() -> void:
	_app.career = Career.from_dict({"points": 21930, "stars": 214})
	for level: int in Levels.COUNT:
		var top: int = Scoring.points(level)
		for i: int in 6:
			var entry: ScoreEntry = ScoreEntry.new()
			entry.level = level
			entry.hints = i % 4
			entry.seconds = Stars.limit_seconds(level) + (0 if i % 3 == 0 else 200 * i)
			entry.score = top - entry.hints * Scoring.hint_cost(level) - i
			entry.date = "2026-11-%02d" % (10 + i)
			entry.daily = i == 2
			_app.scoreboard.add(entry)
	var series: Array = [[], [540, 480, 510, 401, 300], [600], [3725, 2000, 1500, 2200, 1000, 1800, 900, 1200, 1100, 895], [1500, 1400, 1450, 1300, 1380, 1250, 1100, 1180, 1000, 1050, 990, 1010, 900, 950, 880, 870, 860, 900, 840, 830, 820]]
	for level: int in series.size():
		for t: int in series[level] as Array:
			_app.history.add(level, t)
	for date: String in ["2026-12-01", "2026-12-02", "2026-12-03"]:
		for level: int in 3:
			var seconds: int = Stars.limit_seconds(level)
			_app.daily.record(date, level, seconds, Scoring.points(level) + Scoring.time_bonus(level, seconds), date)
	_app.daily.record("2026-12-04", Levels.EASY, 700, 300, TODAY)


func _wrong(session: GameSession, count: int) -> void:
	var made: int = 0
	for cell: int in Sudoku.CELLS:
		if made >= count:
			break
		if session.board.digits[cell] == 0:
			session.select(cell)
			session.press_digit(session.solution[cell] % 9 + 1)
			made += 1
	session.clear_selection()


func _frames(count: int) -> void:
	for i: int in count:
		await process_frame


func _settle() -> void:
	await _frames(50)


func _shot(name: String) -> void:
	await _settle()
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var path: String = OUT_DIR + "%dx%d-%s-%s.png" % [_size.x, _size.y, _skin_id, name]
	image.save_png(ProjectSettings.globalize_path(path))
	print("wrote ", path)
