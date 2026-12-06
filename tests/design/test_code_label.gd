extends "res://tests/unit_test.gd"
## CodeLabel (DESIGN_SYSTEM.md 12.8): the code in the code role with a drawn hyphen,
## stepping its size down to fit and never wrapping.

const SKIN_PATHS: Array[String] = [
	"res://src/skins/pop_light.tres", "res://src/skins/pop_dark.tres", "res://src/skins/pop_mint.tres",
	"res://src/skins/pop_grape.tres", "res://src/skins/pop_ocean.tres",
]
## The worst letters: four of the widest characters in each group.
const WIDEST: String = "WWWW-WWWW"

var _nodes: Array[Node] = []


func _skins() -> Array[GameSkin]:
	var skins: Array[GameSkin] = []
	for path: String in SKIN_PATHS:
		skins.append(load(path) as GameSkin)
	return skins


func _label(skin: GameSkin, width: float) -> CodeLabel:
	var label: CodeLabel = CodeLabel.new()
	label.skin = skin
	label.size = Vector2(width, 26.0)
	(Engine.get_main_loop() as SceneTree).root.add_child(label)
	_nodes.append(label)
	return label


func _clean() -> void:
	for node: Node in _nodes:
		if is_instance_valid(node):
			node.get_parent().remove_child(node)
			node.free()
	_nodes.clear()


func test_the_code_is_shown_in_capitals_with_a_hyphen_between_the_groups() -> void:
	var label: CodeLabel = _label(_skins()[0], 304.0)
	label.set_code("k7q2-9fxm")
	assert_eq(label.code(), "K7Q2-9FXM", "capitals, hyphen kept")
	label.set_code("K7Q29FXM")
	assert_eq(label.code(), "K7Q2-9FXM", "the hyphen goes after the fourth character")
	label.set_code(" k7q2 - 9fxm ")
	assert_eq(label.code(), "K7Q2-9FXM", "spaces are ignored")
	label.set_code("")
	assert_eq(label.code(), "", "nothing for an empty code")
	label.set_code("AB")
	assert_eq(label.code(), "AB", "a short code has no hyphen")
	_clean()


func test_a_typical_code_fits_at_full_size_and_the_widest_steps_down() -> void:
	var first: String = "WWWW"
	var second: String = "WWWW"
	assert_eq(CodeLabel.fit_size("K7Q2", "9FXM", 304.0), 26, "a typical code is 26 dp at 304")
	assert_eq(CodeLabel.fit_size(first, second, 304.0), 26, "even four wide letters fit 304 dp")
	assert_true(CodeLabel.code_width(first, second, 26) <= 272.0, "and the 272 dp column")
	# Narrow it until it must step down, two dp at a time, never under 18.
	var seen: Dictionary[int, bool] = {}
	for width: int in range(120, 304, 4):
		var fitted: int = CodeLabel.fit_size(first, second, float(width))
		assert_true(fitted >= 18 and fitted <= 26 and fitted % 2 == 0, "size %d is 18 to 26 in steps of 2" % fitted)
		seen[fitted] = true
		if fitted > 18:
			assert_true(CodeLabel.code_width(first, second, fitted) <= float(width), "%d dp fits %d dp" % [fitted, width])
	assert_true(seen.size() > 2, "it uses several steps")
	assert_eq(CodeLabel.fit_size(first, second, 10.0), 18, "18 is the floor, it never wraps")


func test_the_label_fits_304_dp_and_never_wraps() -> void:
	for skin: GameSkin in _skins():
		var label: CodeLabel = _label(skin, 304.0)
		label.set_code(WIDEST)
		assert_true(label.fitted_size() == 26, "fits at 26 dp in 304 dp wide, %s" % skin.id)
		var text_size: int = label.fitted_size()
		assert_true(CodeLabel.code_width("WWWW", "WWWW", text_size) <= 304.0, "the code is no wider than the label")
		# Narrow: still one line. The drawing is one string per group at one baseline.
		label.size = Vector2(200.0, 26.0)
		assert_true(label.fitted_size() < 26, "steps down at 200 dp")
		assert_eq(label.custom_minimum_size.y, 26.0, "one line tall")
	_clean()


func test_it_draws_in_every_skin_and_width() -> void:
	var item: RID = RenderingServer.canvas_item_create()
	for skin: GameSkin in _skins():
		for width: float in [120.0, 186.0, 272.0, 304.0, 560.0]:
			for code: String in ["", "K7Q2", "K7Q2-9FXM", WIDEST]:
				var label: CodeLabel = _label(skin, width)
				label.set_code(code)
				label.draw_to(item)
	RenderingServer.free_rid(item)
	_clean()


func test_the_label_never_takes_input() -> void:
	var label: CodeLabel = _label(_skins()[0], 304.0)
	assert_eq(label.mouse_filter, Control.MOUSE_FILTER_IGNORE, "ignores the mouse")
	assert_eq(label.focus_mode, Control.FOCUS_NONE, "no focus")
	_clean()


func test_the_bar_is_10_by_4_with_7_dp_each_side() -> void:
	assert_eq(CodeLabel.BAR_W, 10.0, "10 dp wide")
	assert_eq(CodeLabel.BAR_H, 4.0, "4 dp tall")
	assert_eq(CodeLabel.BAR_GAP, 7.0, "7 dp each side")
	var with_second: float = CodeLabel.code_width("K7Q2", "9FXM", 26)
	var alone: float = CodeLabel.code_width("K7Q2", "", 26) + CodeLabel.code_width("9FXM", "", 26)
	assert_true(is_equal_approx(with_second - alone, 24.0), "the bar and its gaps add 24 dp")
