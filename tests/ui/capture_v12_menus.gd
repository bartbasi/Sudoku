extends SceneTree
## Screenshots of the version 1.2 menu and record screens: the main menu with
## the rank row, level select, the own puzzle entry screen with a clash message,
## the code screen with a code typed, the Scores Top 10 tab with the strip and
## stars, the Stats tab with its charts and the Daily screen with a saved day.
## Not a test file. Needs a window (headless mode has no renderer):
##
##   timeout 300 godot --path . --script res://tests/ui/capture_v12_menus.gd -- 360x800
##   timeout 300 godot --path . --script res://tests/ui/capture_v12_menus.gd -- 320x568 pop_light entry,code
##
## Arguments: the window size, the skin id (Pop light by default), a
## comma list of screens (all by default) and a folder name under build/v12/
## (none by default). Writes build/v12/[folder/]<size>-<skin>-<screen>.png.
## Saves go to user://v12_capture, which is wiped first.
## Owner: ui-systems-dev.

const SAVE_DIR: String = "user://v12_capture"
const TODAY: String = "2026-12-05"
const GRID: String = "534678912672195348198342567859761423426853791713924856961537284287419635345286179"

var _out_dir: String = "res://build/v12/"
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
	if args.size() > 3 and args[3].is_valid_filename():
		_out_dir = "res://build/v12/%s/" % args[3]
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out_dir))
	_wipe(SAVE_DIR)
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	root.size = _size
	root.content_scale_size = _size
	DisplayServer.window_set_size(_size)
	_app = root.get_node_or_null(^"App") as AppService
	_app.save_dir = SAVE_DIR
	_app.use_thread = false
	_app.date_source = func() -> String: return TODAY
	_app.load_all()
	_app.settings.first_launch_answered = true
	_app.set_skin(_skin_id)
	await process_frame
	var host: Control = (load("res://scenes/ui/main.tscn") as PackedScene).instantiate() as Control
	root.add_child(host)
	await _settle()
	_fill()

	_app.goto(AppService.MAIN_MENU)
	await _shot("main_menu_rank")
	_app.start_new_puzzle(Levels.MEDIUM)
	_app.session.add_time(768.0)
	_app.goto(AppService.MAIN_MENU)
	await _shot("main_menu_continue")
	_app.goto(AppService.LEVEL_SELECT)
	await _shot("level_select")

	_app.goto(AppService.OWN_ENTRY)
	var entry: Control = _app.current_screen_node()
	var area: PlayArea = entry.get(&"area") as PlayArea
	var digits: PackedInt32Array = PackedInt32Array()
	digits.resize(Sudoku.CELLS)
	digits.fill(0)
	var grid: PackedInt32Array = PackedInt32Array()
	for i: int in GRID.length():
		grid.append(GRID.unicode_at(i) - 48)
	for i: int in 30:
		digits[i * 2] = grid[i * 2]
	(entry.get(&"entry") as EntryController).set_givens(digits)
	area.view.cell_pressed.emit(5)
	await _shot("entry_digits")
	digits[1] = digits[0]
	(entry.get(&"entry") as EntryController).set_givens(digits)
	entry.call(&"start")
	await _shot("entry_clash")
	_app.go_back()

	_app.goto(AppService.CODE)
	var code: Control = _app.current_screen_node()
	code.call(&"type_text", "k7q29fxm")
	await _shot("code")
	(code.get(&"field") as LineEdit).grab_focus()
	await _shot("code_focus")
	(code.get(&"field") as LineEdit).release_focus()
	(code.get(&"message") as MessageLine).show_text("That code does not match a puzzle. Check it and try again.")
	await _shot("code_message")
	_app.go_back()
	_app.go_back()

	_app.goto(AppService.RECORDS)
	await _shot("scores_top10")
	_app.go_back()
	_app.goto(AppService.RECORDS, &"stats")
	await _shot("stats_charts")
	var body: ScrollContainer = _app.current_screen_node().get(&"stats_body") as ScrollContainer
	body.scroll_vertical = 700
	await _shot("stats_charts_scrolled")
	_app.go_back()

	_app.goto(AppService.DAILY)
	await _shot("daily")
	_app.go_back()
	quit()


func _fill() -> void:
	_app.career = Career.from_dict({"points": 11230, "stars": 214})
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
	# Beginner none, Easy five, Medium one, Hard ten, Expert none.
	var series: Array = [[], [540, 480, 510, 401, 300], [600], [3725, 2000, 1500, 2200, 1000, 1800, 900, 1200, 1100, 895], []]
	for level: int in series.size():
		for t: int in series[level] as Array:
			_app.history.add(level, t)
	# Three days solved, one saved, today open: the saver waits.
	for date: String in ["2026-12-01", "2026-12-02", "2026-12-03"]:
		for level: int in 3:
			var seconds: int = Stars.limit_seconds(level)
			_app.daily.record(date, level, seconds, Scoring.points(level) + Scoring.time_bonus(level, seconds), date)
	_app.daily.record("2026-12-04", Levels.EASY, 700, 300, TODAY)


func _settle() -> void:
	for i: int in 60:
		await process_frame


func _shot(screen: String) -> void:
	if not _only.is_empty() and not _only.has(screen) and not _only.has(screen.get_slice("_", 0)):
		return
	await _settle()
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var path: String = _out_dir +"%dx%d-%s-%s.png" % [_size.x, _size.y, _skin_id, screen]
	image.save_png(ProjectSettings.globalize_path(path))
	print("wrote ", path)


func _wipe(dir: String) -> void:
	if not DirAccess.dir_exists_absolute(dir):
		return
	for file: String in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(file))
