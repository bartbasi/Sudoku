extends SceneTree
## Screenshots of the Scores screen (Top 10, Stats, Trophies and a trophy
## detail) in Pop light with sample data, at 360 by 800, 320 by 568 and
## 690 by 400. Not a test file. Needs a window:
##
##   timeout 300 godot --path . --script res://tests/ui/records_capture.gd
##
## Writes build/ui/records/<size>-<what>.png. Saves go to user://records_capture.

const OUT_DIR: String = "res://build/ui/records/"
const SAVE_DIR: String = "user://records_capture"
const SIZES: Array[Vector2i] = [Vector2i(360, 800), Vector2i(320, 568), Vector2i(690, 400)]

var _app: AppService = null


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	var skins: Node = root.get_node_or_null(^"Skins")
	if skins == null:
		skins = (load("res://src/skins/skin_service.gd") as GDScript).new() as Node
		skins.name = "Skins"
		root.add_child(skins)
	_app = root.get_node_or_null(^"App") as AppService
	if _app == null:
		_app = AppService.new()
		_app.name = "App"
		root.add_child(_app)
	_app.save_dir = SAVE_DIR
	_app.use_thread = false
	_app.load_all()
	_app.set_skin(&"pop_light")
	_app.date_source = func() -> String: return "2026-12-02"
	_fill()
	for size: Vector2i in SIZES:
		root.size = size
		root.content_scale_size = size
		DisplayServer.window_set_size(size)
		await process_frame
		var host: Control = (load("res://scenes/ui/main.tscn") as PackedScene).instantiate() as Control
		root.add_child(host)
		await _settle()
		_app.goto(AppService.RECORDS)
		await _shot(size, "top10")
		var screen: Control = _app.current_screen_node()
		screen.get(&"top_body").call(&"set_level_index", 4)
		await _shot(size, "top10-hard")
		screen.get(&"top_body").call(&"set_level_index", 1)
		await _shot(size, "top10-empty")
		screen.call(&"select_tab", &"stats")
		await _shot(size, "stats")
		screen.call(&"select_tab", &"trophies")
		await _shot(size, "trophies")
		screen.call(&"show_trophy", &"speedy")
		await _shot(size, "detail")
		screen.call(&"show_trophy", &"streak_30")
		await _shot(size, "detail-locked")
		host.queue_free()
		await _settle()
	quit()


func _fill() -> void:
	var list: Array = [
		[Levels.HARD, 595, 1350, 2, "2026-12-02", false],
		[Levels.MEDIUM, 580, 665, 0, "2026-11-30", true],
		[Levels.EASY, 410, 552, 1, "2026-11-28", false],
		[Levels.EXPERT, 380, 3700, 3, "", false],
		[Levels.BEGINNER, 199, 40, 0, "2026-11-20", true],
		[Levels.EASY, 160, 700, 1, "2026-11-19", false],
		[Levels.MEDIUM, 150, 1800, 2, "2026-11-18", false],
		[Levels.BEGINNER, 120, 300, 0, "2026-11-17", false],
		[Levels.BEGINNER, 100, 320, 0, "2026-11-16", false],
		[Levels.EASY, 90, 800, 4, "2026-11-15", false],
		[Levels.HARD, 80, 2000, 5, "2026-11-14", false],
	]
	for row: Array in list:
		var entry: ScoreEntry = ScoreEntry.new()
		entry.level = row[0]
		entry.score = row[1]
		entry.seconds = row[2]
		entry.hints = row[3]
		entry.date = row[4]
		entry.daily = row[5]
		_app.scoreboard.add(entry)
	for id: StringName in [&"first_solve", &"solve_easy", &"solve_hard", &"speedy", &"no_hints", &"solved_10", &"streak_3"]:
		_app.trophies.award(id, "2026-12-02")
	_app.stats.record_start(Levels.EASY)
	_app.stats.record_completion(Levels.EASY, 410, 552)


func _settle() -> void:
	for i: int in 40:
		await process_frame


func _shot(size: Vector2i, what: String) -> void:
	await _settle()
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var path: String = OUT_DIR + "%dx%d-%s.png" % [size.x, size.y, what]
	image.save_png(ProjectSettings.globalize_path(path))
	print("wrote ", path)
