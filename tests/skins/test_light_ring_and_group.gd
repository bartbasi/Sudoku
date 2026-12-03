extends "res://tests/unit_test.gd"
## BoardDrawState.faint_ring (ARCHITECTURE 17.10, DESIGN_SYSTEM.md 11.9) and
## CellEffect.Kind.GROUP (11.8). Drawing needs a renderer, so these check the
## decisions the painter draws from: which color each part of the ring gets,
## and what a GROUP effect would draw at a given progress.

const CELL: int = 40
const EMPTY_CELL: int = 41
const SKIN_PATHS: Array[String] = [
	"res://src/skins/pop_light.tres",
	"res://src/skins/pop_dark.tres",
	"res://src/skins/pop_mint.tres",
	"res://src/skins/pop_grape.tres",
	"res://src/skins/pop_ocean.tres",
]


func _state(faint: bool) -> BoardDrawState:
	var state: BoardDrawState = BoardDrawState.new()
	state.digits.resize(81)
	state.givens.resize(81)
	state.marks.resize(729)
	state.digits[CELL] = 7
	state.faint_ring = faint
	return state


func _painter(state: BoardDrawState, skin: GameSkin) -> BoardPainter:
	var painter: BoardPainter = BoardPainter.new()
	painter._skin = skin
	painter._read_state(state)
	return painter


func _group(cell: int, digit: int, progress: float) -> CellEffect:
	var effect: CellEffect = CellEffect.new()
	effect.cell = cell
	effect.digit = digit
	effect.kind = CellEffect.Kind.GROUP
	effect.progress = progress
	return effect


func test_faint_ring_defaults_to_false() -> void:
	assert_false(BoardDrawState.new().faint_ring)


func test_ring_uses_the_normal_tokens_when_not_faint() -> void:
	for path: String in SKIN_PATHS:
		var skin: GameSkin = load(path) as GameSkin
		var painter: BoardPainter = _painter(_state(false), skin)
		assert_eq(painter._ring_open_color(), skin.candidate_open, path)
		assert_eq(painter._ring_crossed_color(), skin.candidate_crossed, path)
		assert_eq(painter._ring_hand_x_color(), skin.cross_mark_hand, path)
		assert_eq(painter._ring_slash_color(), skin.cross_mark_auto, path)


func test_ring_uses_the_faint_tokens_when_faint() -> void:
	for path: String in SKIN_PATHS:
		var skin: GameSkin = load(path) as GameSkin
		var painter: BoardPainter = _painter(_state(true), skin)
		assert_eq(painter._ring_open_color(), skin.faint_candidate_open, path)
		assert_eq(painter._ring_crossed_color(), skin.faint_candidate_crossed, path)
		assert_eq(painter._ring_hand_x_color(), skin.faint_cross_mark_hand, path)
		assert_eq(painter._ring_slash_color(), skin.faint_cross_mark_auto, path)
		assert_ne(painter._ring_open_color(), skin.candidate_open, "%s: the faint open color is lighter" % path)


func test_faint_ring_changes_no_look_and_leaves_hint_chips_alone() -> void:
	var state: BoardDrawState = _state(false)
	state.marks[EMPTY_CELL * 9 + 1] = BoardPainter.MARK_CROSSED_HAND
	state.marks[EMPTY_CELL * 9 + 3] = BoardPainter.MARK_CROSSED_AUTO
	state.hint_crosses = PackedInt32Array([EMPTY_CELL * 9 + 4])
	var skin: GameSkin = load(SKIN_PATHS[0]) as GameSkin
	var plain: BoardPainter = _painter(state, skin)
	state.faint_ring = true
	var faint: BoardPainter = _painter(state, skin)
	for index: int in BoardPainter.MARKS:
		assert_eq(faint._candidate_look(index), plain._candidate_look(index), "look of candidate %d" % index)
	assert_eq(faint._candidate_look(EMPTY_CELL * 9 + 4), BoardPainter.Look.HINT_CHIP, "the hint cross stays a chip")
	# The chip is drawn from hint_cross_bg and cell_bg, which the ring helpers never return.
	for color: Color in [faint._ring_open_color(), faint._ring_crossed_color(), faint._ring_hand_x_color(), faint._ring_slash_color()]:
		assert_ne(color, skin.hint_cross_bg)
	# Digits and conflicts do not use the ring tokens.
	assert_eq(faint._digit_color(CELL, 7), plain._digit_color(CELL, 7), "placed digit color")


func test_group_draws_a_digit_cell_and_not_an_empty_one() -> void:
	var skin: GameSkin = load(SKIN_PATHS[0]) as GameSkin
	var painter: BoardPainter = _painter(_state(false), skin)
	assert_eq(painter._group_digit(_group(CELL, 0, 0.5)), 7, "the board's digit")
	assert_eq(painter._group_digit(_group(EMPTY_CELL, 0, 0.5)), 0, "no digit, nothing to draw")
	assert_eq(painter._group_digit(_group(EMPTY_CELL, 4, 0.5)), 4, "the effect's own digit when the board has none")


func test_group_alpha_is_one_arch_and_nothing_at_the_ends() -> void:
	var skin: GameSkin = load(SKIN_PATHS[0]) as GameSkin
	var painter: BoardPainter = _painter(_state(false), skin)
	assert_eq(painter._group_alpha(0.0), 0.0, "nothing at 0")
	assert_eq(painter._group_alpha(1.0), 0.0, "nothing at 1")
	assert_eq(painter._group_alpha(-0.5), 0.0, "nothing before 0")
	assert_eq(painter._group_alpha(1.5), 0.0, "nothing after 1")
	assert_true(is_equal_approx(painter._group_alpha(0.5), 0.9), "0.9 at the middle")
	assert_true(is_equal_approx(painter._group_alpha(0.25), painter._group_alpha(0.75)), "symmetric")
	assert_true(painter._group_alpha(0.1) < painter._group_alpha(0.4), "rising")


func test_group_scale_and_digit_flip() -> void:
	var skin: GameSkin = load(SKIN_PATHS[0]) as GameSkin
	var painter: BoardPainter = _painter(_state(false), skin)
	assert_eq(painter._group_scale(0.0), 1.0)
	assert_true(is_equal_approx(painter._group_scale(0.5), 1.08), "1.08 at the middle")
	assert_true(is_equal_approx(painter._group_scale(1.0), 1.0))
	assert_eq(painter._group_digit_color(CELL, 7, 0.9), skin.cell_bg, "digit in cell_bg on the dark block")
	assert_eq(painter._group_digit_color(CELL, 7, 0.46), skin.cell_bg, "just above the flip")
	assert_eq(painter._group_digit_color(CELL, 7, 0.45), skin.digit_placed, "at the flip it is its own color")
	assert_eq(painter._group_digit_color(CELL, 7, 0.1), skin.digit_placed, "its own color before the flip")
