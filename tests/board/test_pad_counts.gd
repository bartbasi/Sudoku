extends "res://tests/unit_test.gd"
## NumberPad digit counts (DESIGN_SYSTEM.md 11.7): shown, hidden, the done
## look, safe handling of bad input, and the count fitting every key size.

const Fx := preload("res://tests/board/board_fixtures.gd")

## The digit's ink box on a key (11.7): about 15 dp wide and 18.5 tall, centered.
const DIGIT_INK: Vector2 = Vector2(15.0, 18.5)
## The least clear space between a count's ink and the digit's ink (11.7).
const CLEAR: float = 4.0
## What the keys of 48.0 dp give (a 304 and a 320 dp column, DESIGN_SYSTEM.md
## 12.2): the check and the count end 13 and 14 dp from the face's left edge
## (the measured count digit is 7.0 wide, 11.7 assumed 6.4) and the digit's ink
## starts 16.5 dp in, so 3.5 dp. 4 dp needs a key of 49.0 dp, which the 12.2
## rule gives from a 323 dp column. Reported to the Development Manager; this
## test pins the number so it cannot get worse.
const CLEAR_AT_48: float = 3.5

var area: PlayArea
var pad: NumberPad
var log: Array[String] = []


func _build(w: float = 360.0, h: float = 800.0, top: float = 32.0, bottom: float = 24.0) -> void:
	var skin: GameSkin = Fx.light()
	area = PlayArea.new()
	area.skin = skin
	area.theme = ThemeFactory.build(skin)
	area.header_height = Layout.HEADER_ROW
	Fx.root().add_child(area)
	area.position = Vector2(0.0, top)
	area.size = Vector2(w, h - top - bottom)
	area.notification(Control.NOTIFICATION_RESIZED)
	pad = area.pad
	pad.digit_pressed.connect(func(d: int) -> void: log.append("digit %d" % d))


func _key(digit: int) -> Button:
	return pad.find_child("Digit%d" % digit, true, false) as Button


func _counts(values: Array[int]) -> PackedInt32Array:
	return PackedInt32Array(values)


func _some() -> PackedInt32Array:
	return _counts([9, 8, 7, 6, 5, 4, 3, 0, 1])


func test_counts_are_hidden_by_default() -> void:
	_build()
	for d: int in range(1, 10):
		assert_eq(pad.remaining(d), -1)
		assert_false(pad.count_rect_global(d).has_area(), "no count rect while hidden")
		assert_eq(_key(d).theme_type_variation, ThemeFactory.PAD_KEY_PLACE)


func test_set_remaining_shows_each_digits_count() -> void:
	_build()
	pad.set_remaining(_some())
	assert_eq(pad.remaining(1), 9)
	assert_eq(pad.remaining(5), 5)
	assert_eq(pad.remaining(8), 0)
	assert_eq(pad.remaining(9), 1)
	assert_eq(pad.remaining(0), -1, "no digit 0")
	assert_eq(pad.remaining(10), -1, "no digit 10")


func test_empty_array_hides_the_counts_again() -> void:
	_build()
	pad.set_remaining(_some())
	pad.set_remaining(PackedInt32Array())
	assert_eq(pad.remaining(1), -1)
	assert_eq(_key(8).theme_type_variation, ThemeFactory.PAD_KEY_PLACE, "the done look goes with the counts")


func test_a_wrong_sized_array_hides_the_counts() -> void:
	_build()
	pad.set_remaining(_some())
	pad.set_remaining(_counts([1, 2, 3]))
	assert_eq(pad.remaining(1), -1)
	pad.set_remaining(_some())
	pad.set_remaining(_counts([1, 2, 3, 4, 5, 6, 7, 8, 9, 9]))
	assert_eq(pad.remaining(1), -1, "ten values are not nine")


func test_values_are_clamped_to_0_to_9() -> void:
	_build()
	pad.set_remaining(_counts([-4, 12, 9, 0, 1, 100, -1, 5, 3]))
	assert_eq(pad.remaining(1), 0)
	assert_eq(pad.remaining(2), 9)
	assert_eq(pad.remaining(3), 9)
	assert_eq(pad.remaining(6), 9)
	assert_eq(pad.remaining(7), 0)


func test_zero_takes_the_done_look_in_both_modes() -> void:
	_build()
	pad.set_remaining(_some())
	assert_eq(_key(8).theme_type_variation, ThemeFactory.PAD_KEY_PLACE_DONE)
	assert_eq(_key(7).theme_type_variation, ThemeFactory.PAD_KEY_PLACE)
	pad.set_mode(GameSession.Mode.CROSS_OUT)
	assert_eq(_key(8).theme_type_variation, ThemeFactory.PAD_KEY_CROSS_DONE)
	assert_eq(_key(7).theme_type_variation, ThemeFactory.PAD_KEY_CROSS)
	pad.set_mode(GameSession.Mode.PLACE)
	assert_eq(_key(8).theme_type_variation, ThemeFactory.PAD_KEY_PLACE_DONE)
	pad.set_remaining(_counts([1, 1, 1, 1, 1, 1, 1, 1, 1]))
	assert_eq(_key(8).theme_type_variation, ThemeFactory.PAD_KEY_PLACE, "a digit that needs one again is not done")


func test_a_done_key_still_works() -> void:
	_build()
	pad.set_remaining(_some())
	var done: Vector2 = pad.get_global_transform().affine_inverse() * pad.control_rect_global(&"pad:8").get_center()
	pad._gui_input(Fx.press(done))
	assert_eq(log, ["digit 8"] as Array[String])
	assert_eq(pad.control_at(done), &"pad:8", "same touch area")
	assert_true(pad.touch_rect_global(&"pad:8").size.x >= 48.0 and pad.touch_rect_global(&"pad:8").size.y >= 48.0)


func test_counts_do_not_change_the_layout_or_the_touch_areas() -> void:
	_build()
	var faces: Dictionary[StringName, Rect2] = {}
	var touch: Dictionary[StringName, Rect2] = {}
	for control: StringName in [&"pad:1", &"pad:5", &"pad:9", &"place", &"undo", &"erase"]:
		faces[control] = pad.control_rect_global(control)
		touch[control] = pad.touch_rect_global(control)
	pad.set_remaining(_some())
	for control: StringName in faces:
		assert_eq(pad.control_rect_global(control), faces[control])
		assert_eq(pad.touch_rect_global(control), touch[control])


func test_the_counts_follow_a_hidden_mode_toggle() -> void:
	_build()
	pad.set_remaining(_some())
	pad.set_mode_visible(false)
	assert_eq(pad.remaining(8), 0)
	assert_true(pad.count_rect_global(8).has_area())
	_check_fit(pad, "mode buttons hidden")


func test_the_overlay_draws_nothing_and_asks_for_nothing_while_hidden() -> void:
	_build()
	var overlay: Control = pad.find_child("Counts", true, false) as Control
	assert_true(overlay != null)
	assert_eq(overlay.mouse_filter, Control.MOUSE_FILTER_IGNORE)
	assert_false(pad.is_processing(), "the pad is idle until a key is pressed")


# The fit of 11.7 -----------------------------------------------------------------

## Every count and every check inside its key face, at least CLEAR from the
## digit's ink, with its left edge in from the face by 6 dp (a count) or 5 dp
## (a check, 8 dp square, centered on the count's ink band).
func _check_fit(on: NumberPad, label: String, clear: float = CLEAR) -> void:
	for counts: PackedInt32Array in [_some(), _counts([5, 5, 5, 5, 5, 5, 5, 5, 5]), _counts([0, 0, 0, 0, 0, 0, 0, 0, 0])]:
		on.set_remaining(counts)
		for d: int in range(1, 10):
			var face: Rect2 = on.control_rect_global(StringName("pad:%d" % d))
			var count: Rect2 = on.count_rect_global(d)
			assert_true(face.encloses(count), "%s: the count of %d sits inside its face (%s in %s)" % [label, d, count, face])
			var digit: Rect2 = Rect2(face.get_center() - DIGIT_INK * 0.5, DIGIT_INK)
			assert_false(count.grow(clear - 0.001).intersects(digit), "%s: the count or check on %d keeps %.1f dp from the digit (%s, %s)" % [label, d, clear, count, digit])
			if on.remaining(d) == 0:
				assert_true(absf(count.size.x - 8.0) < 0.01 and absf(count.size.y - 8.0) < 0.01, "%s: the check is 8 dp" % label)
				assert_true(absf(count.position.x - face.position.x - 5.0) < 0.01, "%s: the check starts 5 dp in" % label)
				assert_true(absf(count.get_center().y - face.position.y - 8.9) < 0.01, "%s: the check is centered on the count's ink band" % label)
			else:
				assert_true(count.position.x - face.position.x >= 6.0 - 0.01, "%s: the count starts 6 dp in" % label)
				# The Cross Out stripe is at the top right: the count stays left of it.
				assert_true(count.end.x < face.end.x - 20.0, "%s: the count is clear of the stripe corner" % label)


func test_the_count_fits_at_320_by_568() -> void:
	_build(320.0, 568.0, 32.0, 24.0)
	var face: Rect2 = pad.control_rect_global(&"pad:1")
	assert_true(face.size.y >= 40.0 - 0.01 and face.size.y < 40.5, "the smallest key is 40 dp tall")
	assert_true(absf(pad.control_rect_global(&"pad:1").size.x - 48.0) < 0.01, "the keys are 48 wide")
	_check_fit(pad, "320 by 568", CLEAR_AT_48)
	pad.set_mode(GameSession.Mode.CROSS_OUT)
	_check_fit(pad, "320 by 568 Cross Out", CLEAR_AT_48)


func test_the_count_fits_at_336_by_600() -> void:
	_build(336.0, 600.0, 32.0, 24.0)
	assert_true(absf(pad.control_rect_global(&"pad:1").size.x - 48.0) < 0.01, "the keys are still 48 wide")
	_check_fit(pad, "336 by 600", CLEAR_AT_48)
	pad.set_mode(GameSession.Mode.CROSS_OUT)
	_check_fit(pad, "336 by 600 Cross Out", CLEAR_AT_48)


func test_the_count_fits_at_360_by_800() -> void:
	_build(360.0, 800.0, 32.0, 24.0)
	_check_fit(pad, "360 by 800")
	pad.set_mode(GameSession.Mode.CROSS_OUT)
	_check_fit(pad, "360 by 800 Cross Out")


func test_the_count_fits_on_the_largest_keys() -> void:
	_build(1024.0, 1366.0, 24.0, 24.0)
	_check_fit(pad, "1024 by 1366")
	pad.set_mode(GameSession.Mode.CROSS_OUT)
	_check_fit(pad, "1024 by 1366 Cross Out")


func test_the_count_fits_side_by_side() -> void:
	_build(690.0, 400.0, 32.0, 0.0)
	_check_fit(pad, "690 by 400")


func test_the_count_fits_with_the_mode_buttons_hidden() -> void:
	_build(320.0, 568.0, 32.0, 24.0)
	pad.set_mode_visible(false)
	_check_fit(pad, "320 by 568, no mode buttons", CLEAR_AT_48)
	pad.set_mode(GameSession.Mode.CROSS_OUT)
	_check_fit(pad, "320 by 568, no mode buttons, Cross Out", CLEAR_AT_48)


## A held key keeps its count where it was on the face (DESIGN_SYSTEM.md
## 12.2): it moves with the sunk face, still inside it and clear of the bar.
func test_a_held_key_keeps_its_count_and_bar_apart() -> void:
	_build(360.0, 800.0, 32.0, 24.0)
	pad.set_remaining(_some())
	var before: Rect2 = pad.count_rect_global(3)
	var face: Rect2 = pad.control_rect_global(&"pad:3")
	pad.set_held(3)
	var after: Rect2 = pad.count_rect_global(3)
	var shift: float = Fx.light().shadow_offset
	assert_true(absf(after.position.x - before.position.x - shift) < 0.01 and absf(after.position.y - before.position.y - shift) < 0.01,
		"the count sinks with the face: %s to %s" % [before, after])
	var bar: Rect2 = pad.held_bar_rect_global()
	assert_false(after.grow(2.0).intersects(bar), "count and bar do not touch")
	assert_true(face.grow(shift).encloses(after), "the count is inside the sunk face")


# Undo and the celebrations (GDD 20.2, 20.3) -----------------------------------------

## GDD 20.2: erase and undo never flash; 20.3: the chime and the fanfare belong
## to the placement. The core agrees: an undo returns no completed groups and
## cannot finish the puzzle, so the board plays neither a flash, a chime, a
## wave nor a fanfare for it.
func test_undo_that_puts_a_digit_back_celebrates_nothing() -> void:
	var givens: PackedInt32Array = Fx.grid(Fx.SOLUTION_B)
	for cell: int in [0, 9, 80]:
		givens[cell] = 0
	var session: GameSession = GameSession.create("1.0.3", 0, givens, Fx.grid(Fx.SOLUTION_B), false)
	session.select(0)
	var placed: ActionResult = session.press_digit(Fx.solution_digit(0))
	assert_false(placed.completed_groups.is_empty(), "the placement completes row 0")
	session.erase()
	var undone: ActionResult = session.undo()
	assert_true(undone.applied)
	assert_eq(session.board.digit(0), Fx.solution_digit(0), "the digit is back")
	assert_true(undone.completed_groups.is_empty(), "an undo returns no completed groups")
	assert_false(undone.completed, "and does not complete the puzzle")
	assert_false(session.is_completed)


func test_the_board_plays_no_chime_or_fanfare_for_an_undo() -> void:
	var givens: PackedInt32Array = Fx.grid(Fx.SOLUTION_B)
	givens[0] = 0
	givens[80] = 0
	var session: GameSession = GameSession.create("1.0.3", 0, givens, Fx.grid(Fx.SOLUTION_B), false)
	var view: BoardView = BoardView.new()
	view.skin = Fx.light()
	view.size = Vector2(344, 344)
	var npad: NumberPad = NumberPad.new()
	npad.skin = Fx.light()
	var controller: BoardController = BoardController.new()
	var audio: Fx.FakeAudio = Fx.FakeAudio.new()
	controller.audio = audio
	for node: Node in [view, npad, controller, audio]:
		Fx.root().add_child(node)
	controller.setup(session, view, npad)
	controller.handle(BoardAction.create(BoardAction.Kind.CELL, 0))
	controller.handle(BoardAction.create(BoardAction.Kind.PAD, -1, Fx.solution_digit(0)))
	for effect: CellEffect in view.running_effects():
		view._end_effect(effect, null)
	controller.handle(BoardAction.create(BoardAction.Kind.ERASE))
	controller.handle(BoardAction.create(BoardAction.Kind.UNDO))
	assert_eq(session.board.digit(0), Fx.solution_digit(0), "the digit is back")
	assert_eq(audio.log, ["click", "group"] as Array[String], "only the placement sounded")
	assert_eq(audio.wins, 0)
	for effect: CellEffect in view.running_effects():
		assert_ne(effect.kind, CellEffect.Kind.COMPLETE, "no completion wave")
		assert_ne(effect.kind, CellEffect.Kind.GROUP, "no group flash")
	for node: Node in [view, npad, controller, audio]:
		node.free()
