extends SceneTree
## Screenshots of the version 1.2 play area pad: a held digit (Place, Cross Out
## on a done key, and with the mode buttons hidden) with the Redo key enabled,
## and the entry screen's pad. Not a test file. Needs a window (headless has no
## renderer):
##
##   timeout 300 godot --path . --script res://tests/board/v12_capture.gd
##
## Writes build/v12/fix/v12-*.png at one pixel per dp. build/ is git ignored.

const Fx := preload("res://tests/board/board_fixtures.gd")

const OUT_DIR: String = "res://build/v12/fix/"
const SCREENS: Array[Vector4] = [Vector4(360, 800, 32, 24), Vector4(320, 568, 32, 24)]

var _started: bool = false


func _process(_delta: float) -> bool:
	if not _started:
		_started = true
		_run()
	return false


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	for screen: Vector4 in SCREENS:
		await _capture(screen, "place-held", false, 4, false)
		await _capture(screen, "cross-held-done", true, 5, false)
		await _capture(screen, "hidden-held", false, 4, true)
		await _capture_entry(screen)
	quit(0)


func _set_window(size: Vector2i) -> void:
	DisplayServer.window_set_size(size)
	for _i: int in 3:
		await process_frame
	ScreenMetrics.apply_dp_scale(root)
	await process_frame


func _capture(screen: Vector4, name: String, cross: bool, held: int, hidden: bool) -> void:
	await _set_window(Vector2i(int(screen.x), int(screen.y)))
	var skin: GameSkin = Fx.light()
	var page: Panel = Panel.new()
	page.theme = ThemeFactory.build(skin)
	page.theme_type_variation = ThemeFactory.PAGE
	page.size = Vector2(screen.x, screen.y)
	root.add_child(page)
	var area: PlayArea = PlayArea.new()
	area.skin = skin
	page.add_child(area)
	area.header_height = Layout.HEADER_ROW
	area.position = Vector2(0.0, screen.z)
	area.size = Vector2(screen.x, screen.y - screen.z - screen.w)
	var session: GameSession = _session(cross)
	area.setup(session)
	area.set_show_counts(true)
	area.set_show_candidates(not hidden)
	area.controller.audio = Fx.FakeAudio.new()
	area.add_child(area.controller.audio)
	area.controller.release_digit()
	session.undo()
	session.clear_selection()
	area.pad.digit_pressed.emit(held)
	for _i: int in 6:
		await process_frame
	var image: Image = root.get_texture().get_image()
	var path: String = "%sv12-%dx%d-%s.png" % [OUT_DIR, int(screen.x), int(screen.y), name]
	image.save_png(path)
	print("Wrote %s (%d by %d px)" % [path, image.get_width(), image.get_height()])
	page.free()


## The entry screen's pad with a stand-in START, a few typed digits and a message.
func _capture_entry(screen: Vector4) -> void:
	await _set_window(Vector2i(int(screen.x), int(screen.y)))
	var skin: GameSkin = Fx.light()
	var page: Panel = Panel.new()
	page.theme = ThemeFactory.build(skin)
	page.theme_type_variation = ThemeFactory.PAGE
	page.size = Vector2(screen.x, screen.y)
	root.add_child(page)
	var area: PlayArea = PlayArea.new()
	area.skin = skin
	page.add_child(area)
	area.header_height = Layout.HEADER_ROW
	area.footer_height = 56.0
	area.note_height = 36.0
	area.position = Vector2(0.0, screen.z)
	area.size = Vector2(screen.x, screen.y - screen.z - screen.w)
	var entry: EntryController = EntryController.new()
	area.setup_entry(entry)
	var digits: PackedInt32Array = PackedInt32Array()
	digits.resize(Sudoku.CELLS)
	digits.fill(0)
	for i: int in 12:
		digits[i * 7] = 1 + i % 9
	entry.set_givens(digits)
	area.view.cell_pressed.emit(5)
	var start: Panel = Panel.new()
	start.theme_type_variation = ThemeFactory.PAD_ACTION
	start.position = area.footer_rect_global().position
	start.size = area.footer_rect_global().size
	page.add_child(start)
	var note: Label = Label.new()
	note.text = "Stand-in message strip"
	note.position = area.note_rect_global().position
	note.size = area.note_rect_global().size
	page.add_child(note)
	for _i: int in 6:
		await process_frame
	var image: Image = root.get_texture().get_image()
	var path: String = "%sv12-%dx%d-entry.png" % [OUT_DIR, int(screen.x), int(screen.y)]
	image.save_png(path)
	print("Wrote %s (%d by %d px)" % [path, image.get_width(), image.get_height()])
	page.free()


## A puzzle with every 1, 5 and 9 placed (those keys read done) and some of
## the others, one empty cell selected.
func _session(cross: bool) -> GameSession:
	var puzzle: Puzzle = PuzzleSource.get_puzzle(Levels.EASY, 7)
	var session: GameSession = GameSession.create(puzzle.id, puzzle.level, puzzle.givens, puzzle.solution, false)
	var placed: int = 0
	for cell: int in Sudoku.CELLS:
		if session.board.digit(cell) != 0:
			continue
		var d: int = puzzle.solution[cell]
		if d == 1 or d == 5 or d == 9 or (d == 3 and placed % 2 == 0):
			session.select(cell)
			session.press_digit(d)
			placed += 1
	for cell: int in Sudoku.CELLS:
		if session.board.digit(cell) == 0:
			session.select(cell)
			break
	session.set_mode(GameSession.Mode.CROSS_OUT if cross else GameSession.Mode.PLACE)
	return session
