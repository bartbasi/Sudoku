extends "res://tests/unit_test.gd"
## The Mistake corner mark (DESIGN_SYSTEM.md 12.3, BoardDrawState.mistakes) and
## the held digit look (12.2: same_digit cells, nothing selected, no peers).
## Drawing needs a renderer, so these check what the painter decides to draw:
## the cell flag, the fill under it and the triangle's points.

const GIVEN_CELL: int = 10
const CELL: int = 40
const OTHER_CELL: int = 41
const SKIN_PATHS: Array[String] = [
	"res://src/skins/pop_light.tres",
	"res://src/skins/pop_dark.tres",
	"res://src/skins/pop_mint.tres",
	"res://src/skins/pop_grape.tres",
	"res://src/skins/pop_ocean.tres",
]


func _state() -> BoardDrawState:
	var state: BoardDrawState = BoardDrawState.new()
	state.digits.resize(81)
	state.givens.resize(81)
	state.marks.resize(729)
	state.digits[GIVEN_CELL] = 3
	state.givens[GIVEN_CELL] = 3
	state.digits[CELL] = 7
	state.digits[OTHER_CELL] = 7
	return state


func _painter(state: BoardDrawState, skin: GameSkin) -> BoardPainter:
	var painter: BoardPainter = BoardPainter.new()
	painter._skin = skin
	painter._read_state(state)
	return painter


## A painter set to draw at one pixel per dp, a 360 px board (40 px cells).
func _sized(state: BoardDrawState, skin: GameSkin, pitch: float) -> BoardPainter:
	var painter: BoardPainter = _painter(state, skin)
	painter._scale = 1.0
	painter._snap = true
	painter._origin = Vector2.ZERO
	painter._square = Rect2(0.0, 0.0, pitch * 9.0, pitch * 9.0)
	painter._pitch = pitch
	return painter


## The state of CELL for each of the seven fills, in BoardPainter.Fill order.
func _state_for_fill(fill: int) -> BoardDrawState:
	var state: BoardDrawState = _state()
	match fill:
		BoardPainter.Fill.SELECTED:
			state.selected = CELL
		BoardPainter.Fill.CONFLICT:
			state.conflicts = PackedInt32Array([CELL])
		BoardPainter.Fill.HINT_TARGET:
			state.hint_targets = PackedInt32Array([CELL])
		BoardPainter.Fill.HINT_REASON:
			state.hint_reasons = PackedInt32Array([CELL])
		BoardPainter.Fill.SAME_DIGIT:
			state.same_digit = PackedInt32Array([CELL])
		BoardPainter.Fill.PEER:
			state.peers = PackedInt32Array([CELL])
	return state


func test_mistakes_defaults_to_empty() -> void:
	assert_eq(BoardDrawState.new().mistakes.size(), 0)


func test_the_skins_hold_the_mistake_tokens() -> void:
	for path: String in SKIN_PATHS:
		var skin: GameSkin = load(path) as GameSkin
		assert_true(skin != null, path)
		if skin == null:
			continue
		assert_ne(skin.mistake_mark, skin.mistake_mark_ink, path)
		assert_true(skin.mistake_mark.a == 1.0 and skin.pad_key_held_bg.a == 1.0, path)
		assert_ne(skin.mistake_mark, skin.conflict_mark, path)


func test_the_mark_is_drawn_on_every_fill_in_every_skin_and_changes_no_fill() -> void:
	for path: String in SKIN_PATHS:
		var skin: GameSkin = load(path) as GameSkin
		for fill: int in BoardPainter.Fill.size():
			var plain: BoardPainter = _painter(_state_for_fill(fill), skin)
			var state: BoardDrawState = _state_for_fill(fill)
			state.mistakes = PackedInt32Array([CELL])
			var marked: BoardPainter = _painter(state, skin)
			var label: String = "%s fill %d" % [path, fill]
			if fill != BoardPainter.Fill.PLAIN:
				assert_eq(marked._fills[CELL], fill, "%s: the fill is the one asked for" % label)
			assert_true((marked._flags[CELL] & BoardPainter.F_MISTAKE) != 0, "%s: the mark is drawn" % label)
			assert_eq(marked._fills[CELL], plain._fills[CELL], "%s: the mark does not change the fill" % label)
			assert_eq(marked._fills, plain._fills, "%s: no other cell changes" % label)
			assert_eq(marked._flags[OTHER_CELL] & BoardPainter.F_MISTAKE, 0, "%s: only the listed cell" % label)


func test_the_mark_shows_with_a_conflict_and_keeps_the_conflict() -> void:
	for path: String in SKIN_PATHS:
		var skin: GameSkin = load(path) as GameSkin
		var state: BoardDrawState = _state()
		state.conflicts = PackedInt32Array([CELL])
		state.mistakes = PackedInt32Array([CELL])
		var painter: BoardPainter = _painter(state, skin)
		var flags: int = painter._flags[CELL]
		assert_true((flags & BoardPainter.F_MISTAKE) != 0, "%s: mark" % path)
		assert_true((flags & BoardPainter.F_CONFLICT) != 0, "%s: conflict bar" % path)
		assert_eq(painter._fills[CELL], BoardPainter.Fill.CONFLICT, "%s: conflict fill" % path)


func test_the_mark_is_never_drawn_on_a_given() -> void:
	for path: String in SKIN_PATHS:
		var skin: GameSkin = load(path) as GameSkin
		var state: BoardDrawState = _state()
		state.mistakes = PackedInt32Array([GIVEN_CELL, -1, 81, 200])
		var painter: BoardPainter = _painter(state, skin)
		for cell: int in BoardPainter.CELLS:
			assert_eq(painter._flags[cell] & BoardPainter.F_MISTAKE, 0, "%s: cell %d" % [path, cell])


func test_the_triangle_sits_in_the_top_right_corner() -> void:
	var skin: GameSkin = load(SKIN_PATHS[0]) as GameSkin
	# A 37.4 dp cell (the judged one): legs 0.26 x 37.4 = 9.7, rounded to 10 px.
	var side: float = 37.4
	var painter: BoardPainter = _sized(_state(), skin, side)
	var origin: Vector2 = painter._cell_origin(CELL)
	var points: PackedVector2Array = painter._mistake_triangle(CELL)
	assert_eq(points.size(), 3)
	assert_eq(points[0], Vector2(roundf(origin.x + side - 2.0), roundf(origin.y + 2.0)), "right angle 2 dp in from both edges")
	assert_eq(points[1], points[0] + Vector2(-10.0, 0.0), "leg along the top edge")
	assert_eq(points[2], points[0] + Vector2(0.0, 10.0), "leg down the right edge")


func test_the_legs_are_clamped_to_7_and_14_dp() -> void:
	var skin: GameSkin = load(SKIN_PATHS[0]) as GameSkin
	var small: BoardPainter = _sized(_state(), skin, 20.0)
	var small_points: PackedVector2Array = small._mistake_triangle(CELL)
	assert_eq(small_points[0].x - small_points[1].x, 7.0, "least 7 dp")
	var large: BoardPainter = _sized(_state(), skin, 90.0)
	var large_points: PackedVector2Array = large._mistake_triangle(CELL)
	assert_eq(large_points[0].x - large_points[1].x, 14.0, "most 14 dp")
	assert_eq(large_points[2].y - large_points[0].y, 14.0, "both legs equal")


func test_the_triangle_scales_with_the_density() -> void:
	var skin: GameSkin = load(SKIN_PATHS[0]) as GameSkin
	var painter: BoardPainter = _sized(_state(), skin, 37.4 * 3.0)
	painter._scale = 3.0
	var points: PackedVector2Array = painter._mistake_triangle(CELL)
	assert_eq(points[0].x - points[1].x, roundf(9.724 * 3.0), "the legs are 9.7 dp at 3 px per dp")
	var origin: Vector2 = painter._cell_origin(CELL)
	assert_eq(points[0].x, roundf(origin.x + painter._pitch - 6.0), "the inset is 2 dp = 6 px")


func test_a_held_digit_is_the_same_digit_fill_with_nothing_selected() -> void:
	for path: String in SKIN_PATHS:
		var skin: GameSkin = load(path) as GameSkin
		var state: BoardDrawState = _state()
		state.selected = -1
		state.same_digit = PackedInt32Array([CELL, OTHER_CELL])
		var painter: BoardPainter = _painter(state, skin)
		for cell: int in BoardPainter.CELLS:
			var want: int = BoardPainter.Fill.SAME_DIGIT if cell == CELL or cell == OTHER_CELL else BoardPainter.Fill.PLAIN
			assert_eq(painter._fills[cell], want, "%s: cell %d fill" % [path, cell])
			assert_eq(painter._flags[cell] & BoardPainter.F_SELECTED, 0, "%s: cell %d is not selected" % [path, cell])
		assert_eq(painter._fill_color(painter._fills[CELL]), skin.cell_same_digit_bg, "%s: the Same digit fill" % path)
