extends "res://tests/unit_test.gd"
## MistakeMarks: the three lives of a strict puzzle (DESIGN_SYSTEM.md 12.3, 12.7).
## 56 by 16 dp, or 100 by 28 dp for the Puzzle over screen; a ring when empty and a
## disc with an X when filled; the fill animates once per new mark.

const SKIN_PATHS: Array[String] = [
	"res://src/skins/pop_light.tres", "res://src/skins/pop_dark.tres", "res://src/skins/pop_mint.tres",
	"res://src/skins/pop_grape.tres", "res://src/skins/pop_ocean.tres",
]

var _nodes: Array[Node] = []


func _skins() -> Array[GameSkin]:
	var skins: Array[GameSkin] = []
	for path: String in SKIN_PATHS:
		skins.append(load(path) as GameSkin)
	return skins


func _marks(skin: GameSkin, large: bool = false) -> MistakeMarks:
	var marks: MistakeMarks = MistakeMarks.new()
	marks.skin = skin
	marks.large = large
	marks.size = MistakeMarks.control_size(large)
	(Engine.get_main_loop() as SceneTree).root.add_child(marks)
	_nodes.append(marks)
	return marks


func _clean() -> void:
	for node: Node in _nodes:
		if is_instance_valid(node):
			node.get_parent().remove_child(node)
			node.free()
	_nodes.clear()


func test_sizes_match_the_design() -> void:
	assert_eq(MistakeMarks.control_size(false), Vector2(56.0, 16.0), "three 16 dp marks 4 apart")
	assert_eq(MistakeMarks.control_size(true), Vector2(100.0, 28.0), "three 28 dp marks 8 apart")
	var size: Vector2 = Vector2(56.0, 16.0)
	assert_eq(MistakeMarks.mark_rect(0, false, size), Rect2(0.0, 0.0, 16.0, 16.0), "first mark")
	assert_eq(MistakeMarks.mark_rect(2, false, size), Rect2(40.0, 0.0, 16.0, 16.0), "third mark ends at 56")
	assert_eq(MistakeMarks.mark_rect(1, true, Vector2(100.0, 28.0)).position.x, 36.0, "28 plus 8")
	var marks: MistakeMarks = _marks(_skins()[0])
	assert_eq(marks.custom_minimum_size, Vector2(56.0, 16.0), "56 by 16")
	marks.large = true
	assert_eq(marks.custom_minimum_size, Vector2(100.0, 28.0), "the large size")
	assert_eq(marks.mouse_filter, Control.MOUSE_FILTER_IGNORE, "never tappable")
	_clean()


func test_count_fills_from_the_left_and_is_held_to_three() -> void:
	var marks: MistakeMarks = _marks(_skins()[0])
	for n: int in [0, 1, 2, 3]:
		marks.set_count(n, false)
		assert_eq(marks.count, n, "count %d" % n)
		for i: int in 3:
			assert_eq(marks._progress[i], 1.0 if i < n else 0.0, "mark %d with %d filled" % [i, n])
	marks.set_count(9, false)
	assert_eq(marks.count, 3, "at most three")
	marks.set_count(-1, false)
	assert_eq(marks.count, 0, "at least none")
	_clean()


func test_every_count_draws_in_every_skin_and_size() -> void:
	var item: RID = RenderingServer.canvas_item_create()
	for skin: GameSkin in _skins():
		for large: bool in [false, true]:
			for n: int in 4:
				var marks: MistakeMarks = _marks(skin, large)
				marks.set_count(n, false)
				marks.draw_to(item)
		RenderingServer.canvas_item_clear(item)
	RenderingServer.free_rid(item)
	_clean()


func test_empty_and_filled_marks_differ_by_shape() -> void:
	for skin: GameSkin in _skins():
		assert_ne(skin.mistake_mark, skin.outline, "disc and ring colors differ in %s" % skin.id)
	# The ring is stroked on its own; the disc is one polygon with two X strokes on it. The two
	# draw calls are different kinds, so a mark is never told apart by color alone.
	assert_true(MistakeMarks.RING_W > 0.0 and MistakeMarks.X_W > 0.0, "a ring and an X")


func test_the_fill_pops_from_04_up_to_115_and_settles_at_1() -> void:
	assert_eq(MistakeMarks.pop_scale(0.0), 0.4, "starts at 0.4")
	assert_true(is_equal_approx(MistakeMarks.pop_scale(1.0), 1.0), "settles at 1")
	assert_true(is_equal_approx(MistakeMarks.pop_scale(MistakeMarks.BACK_PEAK), 1.15), "the overshoot is 1.15")


func test_a_new_mark_fills_over_mistake_fill_and_only_once() -> void:
	var marks: MistakeMarks = _marks(_skins()[0])
	marks.set_count(1, false)
	marks.set_count(2, true)
	assert_true(marks._tween != null and marks._tween.is_valid(), "a fill is running")
	assert_eq(marks._progress[0], 1.0, "the old mark stays filled")
	assert_eq(marks._progress[1], 0.0, "the new one starts as a ring")
	marks._tween.custom_step(Motion.MISTAKE_FILL * 0.5)
	assert_true(marks._progress[1] > 0.0, "turning")
	assert_eq(marks._progress[2], 0.0, "the third is untouched")
	marks._tween.custom_step(Motion.MISTAKE_FILL)
	assert_eq(marks._progress[1], 1.0, "a disc after MISTAKE_FILL")
	assert_true(marks._tween == null, "done")
	marks.set_count(2, true)
	assert_true(marks._tween == null, "the same count does not animate again")
	marks.set_count(1, true)
	assert_eq(marks._progress[1], 0.0, "a lower count shows at once")
	assert_true(marks._tween == null, "without an animation")
	_clean()


func test_finish_ends_a_fill_now() -> void:
	var marks: MistakeMarks = _marks(_skins()[0])
	marks.set_count(3, true)
	marks.finish()
	for i: int in 3:
		assert_eq(marks._progress[i], 1.0, "mark %d is a disc" % i)
	_clean()
