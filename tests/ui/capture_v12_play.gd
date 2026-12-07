extends SceneTree
## Screenshots of the 1.2 play side screens. Not a test file: the runner only runs
## tests/<area>/test_*.gd. Needs a window (headless mode has no renderer):
##
##   timeout 300 godot --path . --script res://tests/ui/capture_v12_play.gd -- 360x800
##   timeout 300 godot --path . --script res://tests/ui/capture_v12_play.gd -- 320x568
##   timeout 300 godot --path . --script res://tests/ui/capture_v12_play.gd -- 360x800 fix
##   (the second argument names another folder under build/v12/)
##
## Writes build/v12/b1/<size>-<skin>-<screen>.png: the play screen in a strict
## puzzle with one mistake and a digit held (Pop light and Pop dark), the pause
## menu with the code and the Mistakes line, the completion screen with three
## stars and Rank up, an own puzzle's completion, Puzzle over and the Settings
## rows (the top and the new rows). Saves go to user://v12_play_capture, wiped
## first, so real saves are untouched.
## Owner: ui-systems-dev.

const SAVE_DIR: String = "user://v12_play_capture"

## Where the captures go; a second argument ("fix") names another folder under
## build/v12/.
var _out_dir: String = "res://build/v12/b1/"
var _size: Vector2i = Vector2i(360, 800)
var _app: AppService = null
var _skins: Node = null


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0 and args[0].contains("x"):
		var parts: PackedStringArray = args[0].split("x")
		_size = Vector2i(parts[0].to_int(), parts[1].to_int())
	if args.size() > 1 and args[1].is_valid_filename():
		_out_dir = "res://build/v12/%s/" % args[1]
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out_dir))
	if DirAccess.dir_exists_absolute(SAVE_DIR):
		for file: String in DirAccess.get_files_at(SAVE_DIR):
			DirAccess.remove_absolute(SAVE_DIR.path_join(file))
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	root.size = _size
	root.content_scale_size = _size
	DisplayServer.window_set_size(_size)
	_skins = root.get_node_or_null(^"Skins")
	if _skins == null:
		_skins = (load("res://src/skins/skin_service.gd") as GDScript).new() as Node
		_skins.name = "Skins"
		root.add_child(_skins)
	_app = root.get_node_or_null(^"App") as AppService
	if _app == null:
		_app = AppService.new()
		_app.name = "App"
		root.add_child(_app)
	_app.save_dir = SAVE_DIR
	_app.use_thread = false
	_app.link_opener = func(_url: String) -> void: pass
	_app.load_all()
	_app.settings.first_launch_answered = true
	_app.settings.strict_mode = true
	_app.set_skin(&"pop_light")
	await process_frame
	var host: Control = (load("res://scenes/ui/main.tscn") as PackedScene).instantiate() as Control
	root.add_child(host)
	await _frames(30)

	for skin: StringName in [&"pop_light", &"pop_dark"]:
		_app.set_skin(skin)
		_app.abandon_puzzle()
		_app.start_new_puzzle(Levels.MEDIUM)
		_wrong(_app.session, 1)
		_app.session.add_time(768.0)
		await _frames(10)
		var area: PlayArea = _app.current_screen_node().get(&"play_area") as PlayArea
		area.controller.handle(BoardAction.create(BoardAction.Kind.PAD, -1, 5))
		await _shot(skin, "play_strict_held")
	_app.set_skin(&"pop_light")

	_app.abandon_puzzle()
	_app.start_new_puzzle(Levels.EASY)
	_wrong(_app.session, 1)
	_app.session.add_time(380.0)
	await _frames(10)
	_app.current_screen_node().call(&"show_pause")
	await _shot(&"pop_light", "pause_code")

	_app.abandon_puzzle()
	_app.start_own(PuzzleSource.get_puzzle(Levels.BEGINNER, 7).givens)
	_app.start_checked_own()
	await _frames(10)
	_app.current_screen_node().call(&"show_pause")
	await _shot(&"pop_light", "pause_own")
	_app.abandon_puzzle()

	var result: CompletionResult = CompletionResult.new()
	result.level = Levels.HARD
	result.seconds = 1350
	result.points_after_hints = 420
	result.time_bonus = 175
	result.final_score = 595
	# Stars come from the score and the time (GDD 29.1): two hints cost the third
	# star, so this sample has 2 stars, as GDD 29's example does.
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
	await _shot(&"pop_light", "completion", 150)
	var scroll: ScrollContainer = _app.current_screen_node().get(&"receipt_scroll") as ScrollContainer
	scroll.scroll_vertical = 100000
	await _shot(&"pop_light", "completion_scrolled", 10)

	# Three stars need no hint: the whole points and the bonus.
	var clean: CompletionResult = CompletionResult.new()
	clean.level = Levels.HARD
	clean.seconds = 1350
	clean.points_after_hints = 700
	clean.time_bonus = 175
	clean.final_score = 875
	clean.hints_used = 0
	clean.stars = 3
	clean.rank_before = 2
	clean.rank_after = 3
	clean.strict = true
	clean.mistakes = 1
	clean.rank = 3
	clean.new_trophies = [&"speedy", &"streak_3"]
	clean.code = PuzzleCode.encode(PuzzleId.make(Levels.HARD, 12345))
	_app.goto(AppService.COMPLETION, clean)
	await _shot(&"pop_light", "completion_three_stars", 150)

	var own: CompletionResult = CompletionResult.new()
	own.own = true
	own.own_level = Levels.BEYOND
	own.level = -1
	own.seconds = 70
	own.hints_used = 2
	_app.goto(AppService.COMPLETION, own)
	await _shot(&"pop_light", "completion_own", 90)

	_app.start_new_puzzle(Levels.EASY)
	_wrong(_app.session, 3)
	_app.current_screen_node().call(&"open_puzzle_over")
	await _shot(&"pop_light", "puzzle_over", 30)

	_app.goto(AppService.SETTINGS)
	await _shot(&"pop_light", "settings_top", 30)
	var settings: Control = _app.current_screen_node()
	var strict_card: Control = settings.find_child("StrictMode", true, false) as Control
	var list: ScrollContainer = settings.find_children("*", "ScrollContainer", true, false)[0] as ScrollContainer
	list.scroll_vertical = int(strict_card.position.y) - 8
	await _shot(&"pop_light", "settings_rows", 20)
	quit(0)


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


func _shot(skin: StringName, screen: String, frames: int = 40) -> void:
	await _frames(frames)
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var path: String = _out_dir + "%dx%d-%s-%s.png" % [_size.x, _size.y, skin, screen]
	image.save_png(ProjectSettings.globalize_path(path))
	print("wrote ", path)
