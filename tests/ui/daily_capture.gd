extends SceneTree
## Screenshots of the Daily screen in Pop light with a sample log. Not a test
## file. Needs a window (headless mode has no renderer):
##
##   timeout 300 godot --path . --script res://tests/ui/daily_capture.gd
##
## Writes build/ui/daily/<w>x<h>-<name>.png at 360 by 800, 320 by 568,
## 690 by 400 and 690 by 829 (the two column layout), and the confirm dialog at 360 by 800. Saves go to
## user://daily_capture/, which is wiped first.

const OUT_DIR: String = "res://build/ui/daily/"
const SAVE_DIR: String = "user://daily_capture"
const SIZES: Array[Vector2i] = [Vector2i(360, 800), Vector2i(320, 568), Vector2i(690, 400), Vector2i(690, 829)]
const TODAY: String = "2026-12-09"

var _app: AppService = null
var _size: Vector2i = Vector2i(360, 800)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	_wipe(SAVE_DIR)
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	_resize(SIZES[0])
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
	_app.date_source = func() -> String: return TODAY
	_app.load_all()
	_app.set_skin(&"pop_light")
	_app.settings.first_launch_answered = true
	await process_frame
	var host: Control = (load("res://scenes/ui/main.tscn") as PackedScene).instantiate() as Control
	root.add_child(host)
	await _settle()

	# A streak of four on time days up to yesterday, a spread of older days,
	# and one day with all five levels.
	for day: String in ["2026-12-05", "2026-12-06", "2026-12-07", "2026-12-08"]:
		_app.daily.record(day, Levels.EASY, 900, 310, day)
	for day: String in ["2026-12-01", "2026-12-02", "2026-11-20"]:
		_app.daily.record(day, Levels.MEDIUM, 1100, 420, day)
	for level: int in Levels.COUNT:
		_app.daily.record("2026-12-03", level, 800 + level * 100, 200 + level * 100, "2026-12-03")
	_app.daily.record(TODAY, Levels.HARD, 1350, 595, TODAY)
	_app.start_daily(TODAY, Levels.EASY)

	for window: Vector2i in SIZES:
		_resize(window)
		_app.goto(AppService.DAILY)
		await _shot("daily")
		var screen: Control = _app.current_screen_node()
		for scroll: Node in screen.find_children("*", "ScrollContainer", true, false):
			(scroll as ScrollContainer).scroll_vertical = 100000
		await _shot("daily-scrolled")
	_resize(SIZES[0])
	_app.goto(AppService.DAILY)
	var screen_now: Control = _app.current_screen_node()
	screen_now.call(&"select_date", "2026-12-03")
	(screen_now.get(&"level_buttons") as Array[Button])[Levels.BEGINNER].pressed.emit()
	await _shot("dialog")
	(screen_now.get(&"confirm") as ConfirmDialog).cancel()
	_app.abandon_puzzle()
	_wipe(SAVE_DIR)
	quit(0)


func _resize(window: Vector2i) -> void:
	_size = window
	DisplayServer.window_set_size(window)
	root.size = window
	root.content_scale_size = window


func _settle() -> void:
	for i: int in 40:
		await process_frame


func _shot(name_of_shot: String) -> void:
	await _settle()
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var path: String = OUT_DIR + "%dx%d-%s.png" % [_size.x, _size.y, name_of_shot]
	image.save_png(ProjectSettings.globalize_path(path))
	print("wrote ", path)


func _wipe(dir: String) -> void:
	if not DirAccess.dir_exists_absolute(dir):
		return
	for file: String in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(file))
