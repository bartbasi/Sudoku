extends "res://tests/unit_test.gd"
## ProgressChart (DESIGN_SYSTEM.md 12.10, GDD 30.3): heights, the fastest mark,
## the dot positions for each case, and drawing in every skin.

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


func _chart(skin: GameSkin, width: float) -> ProgressChart:
	var chart: ProgressChart = ProgressChart.new()
	chart.skin = skin
	chart.size = Vector2(width, 56.0)
	(Engine.get_main_loop() as SceneTree).root.add_child(chart)
	_nodes.append(chart)
	return chart


func _clean() -> void:
	for node: Node in _nodes:
		if is_instance_valid(node):
			node.get_parent().remove_child(node)
			node.free()
	_nodes.clear()


func test_heights_for_the_gdd_example() -> void:
	var heights: PackedFloat32Array = ProgressChart.heights(PackedInt32Array([540, 480, 510, 401, 300]))
	var expected: Array[float] = [0.0, 0.25, 0.125, 0.579, 1.0]
	assert_eq(heights.size(), 5, "one height per time")
	for i: int in 5:
		assert_true(absf(heights[i] - expected[i]) < 0.001, "height %d is %.3f, wanted %.3f" % [i, heights[i], expected[i]])


func test_equal_times_sit_in_the_middle() -> void:
	var heights: PackedFloat32Array = ProgressChart.heights(PackedInt32Array([420, 420, 420]))
	assert_eq(heights.size(), 3, "one each")
	for h: float in heights:
		assert_eq(h, 0.5, "the middle")
	assert_eq(ProgressChart.heights(PackedInt32Array([420, 420])), PackedFloat32Array([0.5, 0.5]), "two equal")


func test_one_and_no_values() -> void:
	assert_eq(ProgressChart.heights(PackedInt32Array()).size(), 0, "none: no heights")
	assert_eq(ProgressChart.heights(PackedInt32Array([300])), PackedFloat32Array([0.5]), "one value is in the middle")
	assert_eq(ProgressChart.fastest_index(PackedInt32Array()), -1, "none: -1")
	assert_eq(ProgressChart.fastest_index(PackedInt32Array([300])), 0, "one: that one")


func test_the_fastest_is_marked_and_a_tie_marks_the_newest() -> void:
	assert_eq(ProgressChart.fastest_index(PackedInt32Array([540, 480, 510, 401, 300])), 4, "the newest here")
	assert_eq(ProgressChart.fastest_index(PackedInt32Array([540, 300, 510, 401, 600])), 1, "in the middle")
	assert_eq(ProgressChart.fastest_index(PackedInt32Array([300, 500, 300, 600])), 2, "a tie: the newest of the fastest")
	assert_eq(ProgressChart.fastest_index(PackedInt32Array([420, 420, 420])), 2, "all equal: the newest")


func test_dots_spread_from_margin_to_margin_and_by_height() -> void:
	var plot: Vector2 = Vector2(272.0, 56.0)
	var points: PackedVector2Array = ProgressChart.dot_positions(PackedInt32Array([540, 480, 510, 401, 300]), plot)
	assert_eq(points.size(), 5, "five dots")
	assert_eq(points[0].x, 15.0, "the first at the left inset")
	assert_eq(points[4].x, 257.0, "the last at the right inset")
	assert_true(is_equal_approx(points[1].x - points[0].x, 60.5), "even spacing")
	assert_eq(points[0].y, 41.0, "the slowest at the bottom inset")
	assert_eq(points[4].y, 15.0, "the fastest at the top inset")
	assert_true(points[3].y < points[1].y, "faster is higher")
	var flat: PackedVector2Array = ProgressChart.dot_positions(PackedInt32Array([420, 420, 420]), plot)
	for p: Vector2 in flat:
		assert_eq(p.y, 28.0, "a flat line in the middle")
	var one: PackedVector2Array = ProgressChart.dot_positions(PackedInt32Array([420]), plot)
	assert_eq(one.size(), 1, "one dot")
	assert_eq(one[0], Vector2(136.0, 28.0), "in the middle, both ways")
	assert_eq(ProgressChart.dot_positions(PackedInt32Array(), plot).size(), 0, "none: no dots")


func test_twenty_dots_stay_clear_of_each_other() -> void:
	var times: PackedInt32Array = PackedInt32Array()
	for i: int in 20:
		times.append(300 + (i * 37) % 200)
	var points: PackedVector2Array = ProgressChart.dot_positions(times, Vector2(272.0, 56.0))
	assert_true(absf(points[1].x - points[0].x - 12.74) < 0.05, "about 12.7 dp apart at 20 results in a 272 dp plot")
	assert_true(12.73 - ProgressChart.DOT >= 6.5, "6.5 dp clear")


## The star (the biggest mark) keeps 8 dp from the plot border in every case.
func test_the_star_keeps_the_margin_from_the_border() -> void:
	var plot: Vector2 = Vector2(272.0, 56.0)
	var twenty: PackedInt32Array = PackedInt32Array()
	for i: int in 20:
		twenty.append(300 + (i * 37) % 200)
	var cases: Array[PackedInt32Array] = [
		PackedInt32Array([420]), PackedInt32Array([540, 480, 510, 401, 300]), twenty,
		PackedInt32Array([420, 420, 420]), PackedInt32Array([300, 500, 300, 600]),
		PackedInt32Array([300, 400, 500, 600, 700]),
	]
	var half: float = ProgressChart.STAR_SIDE * 0.5
	for times: PackedInt32Array in cases:
		for p: Vector2 in ProgressChart.dot_positions(times, plot):
			assert_true(p.x - half >= ProgressChart.MARGIN - 0.001, "left clear at %s" % p)
			assert_true(plot.x - p.x - half >= ProgressChart.MARGIN - 0.001, "right clear at %s" % p)
			assert_true(p.y - half >= ProgressChart.MARGIN - 0.001, "top clear at %s" % p)
			assert_true(plot.y - p.y - half >= ProgressChart.MARGIN - 0.001, "bottom clear at %s" % p)


func test_more_than_twenty_keep_the_newest() -> void:
	var chart: ProgressChart = _chart(_skins()[0], 272.0)
	var times: PackedInt32Array = PackedInt32Array()
	for i: int in 25:
		times.append(1000 - i)
	chart.set_times(times)
	var kept: PackedInt32Array = chart.times()
	assert_eq(kept.size(), 20, "20 kept")
	assert_eq(kept[19], 1000 - 24, "the newest is last")
	assert_eq(kept[0], 1000 - 5, "the oldest of the kept")
	_clean()


func test_every_case_draws_in_every_skin_and_width() -> void:
	var cases: Array[PackedInt32Array] = [
		PackedInt32Array(), PackedInt32Array([300]), PackedInt32Array([300, 400]),
		PackedInt32Array([540, 480, 510, 401, 300]), PackedInt32Array([420, 420, 420, 420]),
		PackedInt32Array([300, 500, 300, 600, 300]),
	]
	var twenty: PackedInt32Array = PackedInt32Array()
	for i: int in 20:
		twenty.append(300 + (i * 37) % 200)
	cases.append(twenty)
	var item: RID = RenderingServer.canvas_item_create()
	for skin: GameSkin in _skins():
		for width: float in [272.0, 304.0, 560.0]:
			for times: PackedInt32Array in cases:
				var chart: ProgressChart = _chart(skin, width)
				chart.set_times(times)
				chart.draw_to(item)
	RenderingServer.free_rid(item)
	_clean()


func test_the_chart_never_takes_input_and_is_56_tall() -> void:
	var chart: ProgressChart = _chart(_skins()[0], 272.0)
	assert_eq(chart.mouse_filter, Control.MOUSE_FILTER_IGNORE, "ignores the mouse")
	assert_eq(chart.custom_minimum_size.y, 56.0, "the plot is 56 dp tall")
	_clean()
