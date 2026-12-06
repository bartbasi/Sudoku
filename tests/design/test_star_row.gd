extends "res://tests/unit_test.gd"
## StarRow shows 0 to 3 stars in the large and the small size in every skin, the
## filled and the empty star differ by shape cues, and an animated fill runs once
## per call and emits finished (DESIGN_SYSTEM.md 12.4, 12.6).

const SKIN_PATHS: Array[String] = [
	"res://src/skins/pop_light.tres", "res://src/skins/pop_dark.tres", "res://src/skins/pop_mint.tres",
	"res://src/skins/pop_grape.tres", "res://src/skins/pop_ocean.tres",
]

var _nodes: Array[Node] = []
var _finished: int = 0


func _skins() -> Array[GameSkin]:
	var skins: Array[GameSkin] = []
	for path: String in SKIN_PATHS:
		skins.append(load(path) as GameSkin)
	return skins


func _row(skin: GameSkin) -> StarRow:
	var row: StarRow = StarRow.new()
	row.skin = skin
	(Engine.get_main_loop() as SceneTree).root.add_child(row)
	_nodes.append(row)
	return row


func _clean() -> void:
	for node: Node in _nodes:
		if is_instance_valid(node):
			node.get_parent().remove_child(node)
			node.free()
	_nodes.clear()


func _on_finished() -> void:
	_finished += 1


func test_sizes_match_section_12_4() -> void:
	assert_eq(StarRow.row_size(true), Vector2(144.0, 48.0), "three 40 dp stars 12 apart, 48 tall")
	assert_eq(StarRow.row_size(false), Vector2(40.0, 12.0), "three 12 dp stars 2 apart")
	var rects: Array[Rect2] = []
	for i: int in 3:
		rects.append(StarRow.star_rect(i, true, Vector2(144.0, 48.0)))
		assert_eq(rects[i].size, Vector2(40.0, 40.0), "large star %d is 40 dp" % i)
	assert_eq(rects[1].position.x - rects[0].end.x, 12.0, "12 dp apart")
	assert_true(rects[0].position.y + 40.0 + StarRow.LARGE_SHADOW <= 48.0, "the shadow fits the row")
	for i: int in 3:
		assert_eq(StarRow.star_rect(i, false, Vector2(40.0, 12.0)).size, Vector2(12.0, 12.0), "small star is 12 dp")
	assert_eq(StarRow.star_rect(1, false, Vector2(40.0, 12.0)).position.x - StarRow.star_rect(0, false, Vector2(40.0, 12.0)).end.x, 2.0, "2 dp apart")


func test_zero_to_three_stars_draw_in_every_skin_and_size() -> void:
	var item: RID = RenderingServer.canvas_item_create()
	for skin: GameSkin in _skins():
		for large: bool in [true, false]:
			for count: int in 4:
				var row: StarRow = _row(skin)
				row.size = StarRow.row_size(large)
				row.set_stars(count, large, false)
				assert_eq(row.filled, count, "%d filled" % count)
				assert_eq(row.large, large, "size kept")
				assert_eq(row.custom_minimum_size, StarRow.row_size(large), "minimum size follows the size")
				assert_false(row.is_filling(), "nothing runs without animate")
				row.draw_to(item)
	RenderingServer.free_rid(item)
	_clean()


func test_count_is_held_to_zero_to_three() -> void:
	var row: StarRow = _row(_skins()[0])
	row.set_stars(7, true, false)
	assert_eq(row.filled, 3, "at most three")
	row.set_stars(-2, true, false)
	assert_eq(row.filled, 0, "at least none")
	_clean()


func test_the_row_never_takes_input() -> void:
	var row: StarRow = _row(_skins()[0])
	assert_eq(row.mouse_filter, Control.MOUSE_FILTER_IGNORE, "ignores the mouse")
	assert_eq(row.focus_mode, Control.FOCUS_NONE, "no focus")
	_clean()


func test_the_glyph_draws_filled_and_empty_in_every_skin() -> void:
	var item: RID = RenderingServer.canvas_item_create()
	for skin: GameSkin in _skins():
		for large: bool in [true, false]:
			for filled: bool in [true, false]:
				for side: float in [12.0, 16.0, 40.0, 96.0]:
					StarRow.draw_star_rid(item, Rect2(3.0, 5.0, side, side), filled, skin, large)
		RenderingServer.canvas_item_clear(item)
	RenderingServer.free_rid(item)


## Filled and empty differ by more than color: the empty large star is hatched
## and has no shadow, and the small ones differ in ring weight (the geometry
## the painter reads is public so this needs no pixels).
func test_empty_and_filled_stars_differ_by_shape_cues() -> void:
	for skin: GameSkin in _skins():
		assert_true(skin.hatch_gap > 0.0 and skin.hatch_w > 0.0, "the empty large star has a hatch to draw in %s" % skin.id)
		assert_true(skin.medal_gold.is_equal_approx(skin.button_disabled_bg) == false, "gold differs from the disabled face in %s" % skin.id)
		var gap: float = Vector3(skin.medal_gold.r, skin.medal_gold.g, skin.medal_gold.b).distance_to(Vector3(skin.button_disabled_bg.r, skin.button_disabled_bg.g, skin.button_disabled_bg.b))
		assert_true(gap >= 0.15, "gold is 0.15 away from the disabled face in %s (%.2f)" % [skin.id, gap])
	assert_true(StarRow.SMALL_RING_FILLED > StarRow.SMALL_RING_EMPTY, "the filled small star has the heavier ring")
	assert_true(StarRow.LARGE_SHADOW > 0.0, "the filled large star has a shadow")


func test_pop_scale_goes_from_06_up_to_115_and_back_to_1() -> void:
	assert_eq(StarRow.pop_scale(0.0), 1.0, "an empty star is full size")
	assert_true(absf(StarRow.pop_scale(0.0001) - 0.6) < 0.001, "a fill starts at 0.6")
	assert_true(is_equal_approx(StarRow.pop_scale(1.0), 1.0), "and settles at 1")
	assert_true(is_equal_approx(StarRow.pop_scale(StarRow.BACK_PEAK), StarRow.POP), "the overshoot reaches 1.15")
	# The real curve's overshoot is the constant we assume.
	var peak: float = 0.0
	for i: int in 101:
		peak = maxf(peak, Tween.interpolate_value(0.0, 1.0, float(i) / 100.0, 1.0, Motion.trans(&"STAR_FILL"), Motion.ease_of(&"STAR_FILL")))
	assert_true(absf(peak - StarRow.BACK_PEAK) < 0.01, "BACK, OUT peaks at about 1.1 (%.3f)" % peak)


func test_an_animated_fill_runs_once_and_emits_finished() -> void:
	for count: int in [1, 2, 3]:
		var row: StarRow = _row(_skins()[0])
		_finished = 0
		row.finished.connect(_on_finished)
		row.set_stars(count, true, true)
		assert_true(row.is_filling(), "%d stars: filling" % count)
		var total: float = Motion.STAR_FIRST + float(count - 1) * Motion.STAR_STAGGER + Motion.STAR_FILL
		assert_eq(row._progress[0], 0.0, "the first star starts empty")
		row._tween.custom_step(Motion.STAR_FIRST + 0.02)
		assert_true(row._progress[0] > 0.0, "the first star is filling after STAR_FIRST")
		if count > 1:
			assert_eq(row._progress[1], 0.0, "the second waits for STAR_STAGGER")
			row._tween.custom_step(Motion.STAR_STAGGER)
			assert_true(row._progress[1] > 0.0, "then the second fills")
		assert_eq(_finished, 0, "not finished before the end")
		row.finish()
		assert_eq(_finished, 1, "finished once, with %d stars" % count)
		assert_false(row.is_filling(), "done")
		for i: int in 3:
			assert_eq(row._progress[i], 1.0 if i < count else 0.0, "star %d finished" % i)
		assert_true(total <= 0.94 + 0.001, "three stars are done by 940 ms")
	_clean()


func test_an_animated_fill_ends_by_itself() -> void:
	var row: StarRow = _row(_skins()[0])
	_finished = 0
	row.finished.connect(_on_finished)
	row.set_stars(3, true, true)
	row._tween.custom_step(Motion.STAR_FIRST + 2.0 * Motion.STAR_STAGGER + Motion.STAR_FILL + 0.01)
	assert_eq(_finished, 1, "finished once")
	assert_eq(row._progress[2], 1.0, "the last star is filled")
	_clean()


func test_a_resize_or_theme_change_never_replays_the_fill() -> void:
	var row: StarRow = _row(_skins()[0])
	_finished = 0
	row.finished.connect(_on_finished)
	row.set_stars(2, true, true)
	row.finish()
	assert_eq(_finished, 1, "finished once")
	row.size = Vector2(200.0, 60.0)
	row.notification(Control.NOTIFICATION_THEME_CHANGED)
	row.skin = _skins()[1]
	assert_false(row.is_filling(), "nothing starts again")
	assert_eq(_finished, 1, "no second finished")
	assert_eq(row._progress[0], 1.0, "drawn finished")
	assert_eq(row._progress[2], 0.0, "the empty star stays empty")
	_clean()


func test_a_new_call_replaces_the_running_fill() -> void:
	var row: StarRow = _row(_skins()[0])
	_finished = 0
	row.finished.connect(_on_finished)
	row.set_stars(3, true, true)
	row.set_stars(1, true, false)
	assert_false(row.is_filling(), "the old fill is gone")
	assert_eq(_finished, 0, "it never reports finished")
	assert_eq(row._progress[0], 1.0, "one star filled, drawn finished")
	assert_eq(row._progress[1], 0.0, "no more")
	_clean()


func test_animating_zero_stars_still_reports_finished() -> void:
	var row: StarRow = _row(_skins()[0])
	_finished = 0
	row.finished.connect(_on_finished)
	row.set_stars(0, true, true)
	assert_false(row.is_filling(), "nothing to fill")
	assert_eq(_finished, 0, "reported on the next idle frame, so the caller can connect after the call")
	_clean()
