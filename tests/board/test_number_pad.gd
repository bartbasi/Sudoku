extends "res://tests/unit_test.gd"
## NumberPad: taps mapped to signals through the touch areas, the mode, Undo and
## Redo state it shows, the lock, the faces lessons point at, the layouts of
## DESIGN_SYSTEM.md 12.2 (tool row, mode buttons hidden, entry screen) and the
## held digit key.

const Fx := preload("res://tests/board/board_fixtures.gd")

const CONTROLS: Array[StringName] = [
	&"pad:1", &"pad:2", &"pad:3", &"pad:4", &"pad:5", &"pad:6", &"pad:7", &"pad:8", &"pad:9",
	&"place", &"cross_out", &"undo", &"redo", &"erase",
]

## The accepted exception of ARCHITECTURE.md 18.4: on the smallest phone only
## (a column under 320 dp) the three tools have touch areas 42.7 by 48.
const NARROW_TOOL_TOUCH: float = 42.6

var pad: NumberPad
var log: Array[String] = []


## A pad as PlayArea lays it out for a content column content_w wide with
## keys key_h tall.
func _build(content_w: float = 344.0, key_h: float = 64.0) -> void:
	pad = NumberPad.new()
	pad.skin = Fx.light()
	pad.theme = ThemeFactory.build(Fx.light())
	Fx.root().add_child(pad)
	pad.size = Vector2(content_w + 8.0, 3.0 * key_h + 16.0 + 8.0)
	pad.digit_pressed.connect(func(d: int) -> void: log.append("digit %d" % d))
	pad.mode_pressed.connect(func() -> void: log.append("mode"))
	pad.erase_pressed.connect(func() -> void: log.append("erase"))
	pad.undo_pressed.connect(func() -> void: log.append("undo"))
	pad.redo_pressed.connect(func() -> void: log.append("redo"))


func _local_center(control: StringName) -> Vector2:
	return pad.get_global_transform().affine_inverse() * pad.control_rect_global(control).get_center()


func test_each_key_emits_its_signal() -> void:
	_build()
	pad.set_undo_enabled(true)
	pad.set_redo_enabled(true)
	for d: int in range(1, 10):
		pad._gui_input(Fx.press(_local_center(StringName("pad:%d" % d))))
	pad._gui_input(Fx.press(_local_center(&"erase")))
	pad._gui_input(Fx.press(_local_center(&"undo")))
	pad._gui_input(Fx.press(_local_center(&"redo")))
	pad._gui_input(Fx.press(_local_center(&"cross_out")))
	var expected: Array[String] = ["digit 1", "digit 2", "digit 3", "digit 4", "digit 5", "digit 6", "digit 7", "digit 8", "digit 9", "erase", "undo", "redo", "mode"]
	assert_eq(log, expected)


func test_digits_sit_in_phone_order() -> void:
	_build()
	var one: Rect2 = pad.control_rect_global(&"pad:1")
	var three: Rect2 = pad.control_rect_global(&"pad:3")
	var seven: Rect2 = pad.control_rect_global(&"pad:7")
	assert_true(three.position.x > one.position.x, "1 2 3 across the top")
	assert_true(is_equal_approx(three.position.y, one.position.y))
	assert_true(seven.position.y > one.position.y, "7 8 9 at the bottom")


func test_only_the_mode_that_is_off_switches() -> void:
	_build()
	pad.tap(_local_center(&"place"))
	assert_true(log.is_empty(), "Place is already on")
	pad.tap(_local_center(&"cross_out"))
	assert_eq(log, ["mode"] as Array[String])
	pad.set_mode(GameSession.Mode.CROSS_OUT)
	log.clear()
	pad.tap(_local_center(&"cross_out"))
	assert_true(log.is_empty(), "Cross Out is already on")
	pad.tap(_local_center(&"place"))
	assert_eq(log, ["mode"] as Array[String])


func test_set_mode_changes_the_keys_look() -> void:
	_build()
	var key: Button = pad.find_child("Digit5", true, false) as Button
	var place: Button = pad.find_child("Place", true, false) as Button
	var cross: Button = pad.find_child("CrossOut", true, false) as Button
	assert_eq(key.theme_type_variation, ThemeFactory.PAD_KEY_PLACE)
	assert_true(place.button_pressed)
	assert_false(cross.button_pressed)
	pad.set_mode(GameSession.Mode.CROSS_OUT)
	assert_eq(key.theme_type_variation, ThemeFactory.PAD_KEY_CROSS)
	assert_false(place.button_pressed)
	assert_true(cross.button_pressed)
	assert_eq(pad.mode(), GameSession.Mode.CROSS_OUT)


func test_disabled_undo_does_nothing() -> void:
	_build()
	assert_false(pad.is_undo_enabled(), "off until the session says otherwise")
	pad.tap(_local_center(&"undo"))
	assert_true(log.is_empty())
	var undo: Button = pad.find_child("Undo", true, false) as Button
	assert_true(undo.disabled, "shows the disabled look")
	pad.set_undo_enabled(true)
	assert_false(undo.disabled)
	pad.tap(_local_center(&"undo"))
	assert_eq(log, ["undo"] as Array[String])


func test_disabled_redo_does_nothing() -> void:
	_build()
	assert_false(pad.is_redo_enabled(), "off until the session says otherwise")
	pad.tap(_local_center(&"redo"))
	assert_true(log.is_empty())
	assert_eq(pad.control_at(_local_center(&"redo")), NumberPad.REDO, "still reported, for the lesson player")
	var redo: Button = pad.find_child("Redo", true, false) as Button
	assert_true(redo.disabled, "shows the disabled look")
	pad.set_redo_enabled(true)
	assert_false(redo.disabled)
	pad.tap(_local_center(&"redo"))
	assert_eq(log, ["redo"] as Array[String])
	pad.set_redo_enabled(false)
	pad.tap(_local_center(&"redo"))
	assert_eq(log, ["redo"] as Array[String], "disabled again")


func test_locked_pad_ignores_every_tap() -> void:
	_build()
	pad.set_undo_enabled(true)
	pad.set_redo_enabled(true)
	pad.set_locked(true)
	for control: StringName in CONTROLS:
		pad.tap(_local_center(control))
	assert_true(log.is_empty())


func test_touch_areas_reach_past_the_faces() -> void:
	_build(304.0, 40.0)
	var face: Rect2 = pad.control_rect_global(&"pad:5")
	var local: Rect2 = pad.get_global_transform().affine_inverse() * face
	pad.tap(Vector2(local.position.x - 3.5, local.get_center().y))
	pad.tap(Vector2(local.get_center().x, local.end.y + 3.5))
	assert_eq(log, ["digit 5", "digit 5"] as Array[String], "a slip into the gap still counts")


func test_nothing_tappable_between_digits_and_right_column() -> void:
	_build()
	var three: Rect2 = pad.control_rect_global(&"pad:3")
	var place: Rect2 = pad.control_rect_global(&"place")
	var gap: float = place.position.x - three.end.x
	assert_true(is_equal_approx(gap, Fx.light().group_gap), "group_gap between the blocks")
	var middle: Vector2 = Vector2((three.end.x + place.position.x) * 0.5, three.get_center().y)
	pad.tap(pad.get_global_transform().affine_inverse() * middle)
	assert_true(log.is_empty())


func _check_touch_areas(content_w: float, key_h: float) -> void:
	_build(content_w, key_h)
	var narrow: bool = content_w < 320.0
	var rects: Array[Rect2] = []
	for control: StringName in CONTROLS:
		var touch: Rect2 = pad.touch_rect_global(control)
		var face: Rect2 = pad.control_rect_global(control)
		var tool: bool = control == &"undo" or control == &"redo" or control == &"erase"
		var min_x: float = NARROW_TOOL_TOUCH if narrow and tool else Layout.TOUCH_MIN
		assert_true(touch.size.x >= min_x - 0.001 and touch.size.y >= Layout.TOUCH_MIN - 0.001,
			"%s touch area %s at %.0f wide" % [control, touch.size, content_w])
		assert_true(touch.encloses(face), "%s touch area holds its face" % control)
		assert_true(face.size.y >= Layout.KEY_MIN - 0.001, "%s face at least KEY_MIN tall" % control)
		assert_true(Rect2(Vector2.ZERO, pad.size).encloses(pad.get_global_transform().affine_inverse() * touch),
			"%s touch area inside the pad" % control)
		for other: Rect2 in rects:
			assert_false(touch.grow(-0.01).intersects(other), "%s overlaps another touch area" % control)
		rects.append(touch)


func test_touch_areas_at_320_wide() -> void:
	_check_touch_areas(304.0, 40.0)


func test_touch_areas_at_336_wide() -> void:
	_check_touch_areas(320.0, 40.0)


func test_touch_areas_at_360_wide() -> void:
	_check_touch_areas(344.0, 64.0)


func test_touch_areas_on_a_tablet() -> void:
	_check_touch_areas(600.0, 64.0)


## The measured sizes of DESIGN_SYSTEM.md 12.2: a digit key, the right column
## and a tool face for each column width.
func test_the_pad_sizes_follow_12_2() -> void:
	var table: Array[Array] = [
		# column, key width, right column, tool face width, tool touch width
		[304.0, 48.0, 120.0, 104.0 / 3.0, 104.0 / 3.0 + 8.0],
		[320.0, 48.0, 136.0, 40.0, 48.0],
		[344.0, 56.0, 136.0, 40.0, 48.0],
	]
	for row: Array in table:
		_build(row[0], 40.0)
		var label: String = "%.0f column" % row[0]
		assert_true(absf(pad.control_rect_global(&"pad:1").size.x - float(row[1])) < 0.01, "%s: key %s" % [label, pad.control_rect_global(&"pad:1").size])
		assert_true(absf(pad.control_rect_global(&"place").size.x - float(row[2])) < 0.01, "%s: right column %s" % [label, pad.control_rect_global(&"place").size])
		for control: StringName in [&"undo", &"redo", &"erase"] as Array[StringName]:
			assert_true(absf(pad.control_rect_global(control).size.x - float(row[3])) < 0.01, "%s: %s face %s" % [label, control, pad.control_rect_global(control).size])
			assert_true(absf(pad.touch_rect_global(control).size.x - float(row[4])) < 0.01, "%s: %s touch %s" % [label, control, pad.touch_rect_global(control).size])
		var undo: Rect2 = pad.control_rect_global(&"undo")
		var redo: Rect2 = pad.control_rect_global(&"redo")
		var erase: Rect2 = pad.control_rect_global(&"erase")
		var gap: float = Fx.light().space_s
		assert_true(is_equal_approx(redo.position.x - undo.end.x, gap) and is_equal_approx(erase.position.x - redo.end.x, gap), label + ": 8 dp between the tools")
		assert_true(is_equal_approx(undo.position.x, pad.control_rect_global(&"place").position.x), label + ": tools start at the column's left")
		assert_true(is_equal_approx(erase.end.x, pad.control_rect_global(&"place").end.x), label + ": tools end at the column's right")
		assert_true(is_equal_approx(undo.position.y, pad.control_rect_global(&"pad:7").position.y), label + ": level with the bottom digit row")
		assert_true(undo.position.x > pad.control_rect_global(&"pad:3").end.x, label + ": Undo, Redo, Erase in that order")


func test_mode_rect_spans_both_mode_buttons() -> void:
	_build()
	var both: Rect2 = pad.control_rect_global(&"mode")
	assert_true(both.encloses(pad.control_rect_global(&"place")))
	assert_true(both.encloses(pad.control_rect_global(&"cross_out")))
	assert_true(pad.control_rect_global(&"pad").encloses(pad.control_rect_global(&"pad:9")))
	assert_eq(pad.control_rect_global(&"pad:0"), Rect2())
	assert_eq(pad.control_rect_global(&"pad:x"), Rect2())
	assert_eq(pad.control_rect_global(&"hint"), Rect2())


func test_texts_come_from_the_theme_roles() -> void:
	_build()
	assert_eq((pad.find_child("Place", true, false) as Button).text, "PLACE")
	assert_eq((pad.find_child("CrossOut", true, false) as Button).text, "CROSS OUT")
	for node_name: String in ["Undo", "Redo", "Erase"]:
		var button: Button = pad.find_child(node_name, true, false) as Button
		assert_eq(button.text, "", "%s is icon only beside the mode buttons" % node_name)
		assert_eq(button.tooltip_text, node_name.to_upper())
	pad.set_mode_visible(false)
	assert_eq((pad.find_child("Undo", true, false) as Button).text, "UNDO")
	assert_eq((pad.find_child("Redo", true, false) as Button).text, "REDO")
	assert_eq((pad.find_child("Erase", true, false) as Button).text, "ERASE")


func test_scene_file_gives_a_number_pad() -> void:
	var node: Node = (load("res://scenes/board/number_pad.tscn") as PackedScene).instantiate()
	assert_true(node is NumberPad)
	node.free()



func test_the_tools_are_icon_only_24_dp_beside_the_mode_buttons() -> void:
	_build(304.0, 40.0)
	for node_name: String in ["Undo", "Redo", "Erase"]:
		var button: Button = pad.find_child(node_name, true, false) as Button
		assert_true(button.expand_icon, node_name)
		assert_eq(button.icon_alignment, HORIZONTAL_ALIGNMENT_CENTER, node_name)
		assert_eq(button.vertical_icon_alignment, VERTICAL_ALIGNMENT_CENTER, node_name)
		assert_eq(button.get_theme_constant(&"icon_max_width"), 24, "%s icon is 24 dp" % node_name)
		assert_eq(button.theme_type_variation, ThemeFactory.PAD_ACTION, node_name)
		var face: Rect2 = pad.control_rect_global(StringName(node_name.to_lower()))
		assert_true(absf(button.size.x - face.size.x) < 0.01 and absf(button.size.y - face.size.y) < 0.01,
			"%s button is as big as its face (%s against %s)" % [node_name, button.size, face.size])
	assert_eq((pad.find_child("Redo", true, false) as Button).icon.get_size(), Icons.texture(Icons.REDO, Icons.SIZE_ICON_BUTTON).get_size(), "the 24 dp icon")


## DESIGN_SYSTEM.md 12.2, the pad with Show candidates off: UNDO and REDO on
## top, ERASE below. The smallest UNDO or REDO face content (icon over the
## caption, UNDO needs 47) and ERASE (icon beside the caption, 71 by 28).
const HIDDEN_TOP_NEEDS: Vector2 = Vector2(47.0, 28.0)
const HIDDEN_ERASE_NEEDS: Vector2 = Vector2(71.0, 28.0)


func _faces_now() -> Dictionary[StringName, Rect2]:
	var faces: Dictionary[StringName, Rect2] = {}
	for control: StringName in CONTROLS + ([&"mode", &"pad"] as Array[StringName]):
		faces[control] = pad.control_rect_global(control)
	return faces


func _check_hidden_layout(content_w: float, key_h: float) -> void:
	_build(content_w, key_h)
	var shown: Dictionary[StringName, Rect2] = _faces_now()
	var pad_rect: Rect2 = pad.get_global_rect()
	pad.set_mode_visible(false)
	var label: String = "%.0f wide, keys %.0f" % [content_w, key_h]
	assert_eq(pad.get_global_rect(), pad_rect, "pad rect unchanged at " + label)
	for d: int in range(1, 10):
		var key: StringName = StringName("pad:%d" % d)
		assert_eq(pad.control_rect_global(key), shown[key], "%s unchanged at %s" % [key, label])
	for control: StringName in [&"mode", &"place", &"cross_out"] as Array[StringName]:
		assert_eq(pad.control_rect_global(control), Rect2(), "%s has no face while hidden" % control)
		assert_eq(pad.touch_rect_global(control), Rect2(), "%s has no touch area while hidden" % control)
	var gap: float = Fx.light().space_s
	var k: float = shown[&"pad:1"].size.y
	var column: Rect2 = shown[&"mode"].merge(shown[&"undo"]).merge(shown[&"erase"])
	var undo: Rect2 = pad.control_rect_global(&"undo")
	var redo: Rect2 = pad.control_rect_global(&"redo")
	var erase: Rect2 = pad.control_rect_global(&"erase")
	var top_w: float = (column.size.x - gap) * 0.5
	for face: Rect2 in [undo, redo]:
		assert_true(is_equal_approx(face.size.x, top_w), "UNDO and REDO share the column less a gap at " + label)
		assert_true(is_equal_approx(face.size.y, 1.5 * k + 0.5 * gap), "1.5 keys plus half a gap tall at " + label)
		assert_true(face.size.x >= HIDDEN_TOP_NEEDS.x and face.size.y >= HIDDEN_TOP_NEEDS.y,
			"face %s holds its content at %s" % [face.size, label])
	assert_true(is_equal_approx(undo.position.x, column.position.x), "UNDO at the column's left at " + label)
	assert_true(is_equal_approx(redo.end.x, column.end.x), "REDO at the column's right at " + label)
	assert_true(is_equal_approx(redo.position.x - undo.end.x, gap), "space_s between UNDO and REDO at " + label)
	assert_true(is_equal_approx(erase.position.x, column.position.x) and is_equal_approx(erase.size.x, column.size.x), "ERASE full width at " + label)
	assert_true(is_equal_approx(erase.size.y, 1.5 * k + 0.5 * gap), "ERASE 1.5 keys plus half a gap tall at " + label)
	assert_true(erase.size.x >= HIDDEN_ERASE_NEEDS.x and erase.size.y >= HIDDEN_ERASE_NEEDS.y, "ERASE %s holds its content at %s" % [erase.size, label])
	assert_true(is_equal_approx(undo.position.y, shown[&"pad:1"].position.y), "UNDO lines up with the 1 2 3 row")
	assert_true(is_equal_approx(erase.end.y, shown[&"pad:9"].end.y), "ERASE lines up with the 7 8 9 row")
	assert_true(is_equal_approx(erase.position.y - undo.end.y, gap), "space_s between the rows")
	var rects: Array[Rect2] = []
	for control: StringName in CONTROLS:
		if control == &"place" or control == &"cross_out":
			continue
		var touch: Rect2 = pad.touch_rect_global(control)
		assert_true(touch.size.x >= Layout.TOUCH_MIN - 0.001 and touch.size.y >= Layout.TOUCH_MIN - 0.001,
			"%s touch area %s at %s" % [control, touch.size, label])
		assert_true(touch.encloses(pad.control_rect_global(control)), "%s touch area holds its face" % control)
		assert_true(pad_rect.encloses(touch), "%s touch area inside the pad" % control)
		for other: Rect2 in rects:
			assert_false(touch.grow(-0.01).intersects(other), "%s overlaps another touch area at %s" % [control, label])
		rects.append(touch)
	pad.set_mode_visible(true)
	assert_eq(_faces_now(), shown, "showing the mode buttons again restores every face at " + label)


func test_hidden_mode_layout_at_320_wide() -> void:
	_check_hidden_layout(304.0, 40.0)


func test_hidden_mode_layout_at_360_wide() -> void:
	_check_hidden_layout(344.0, 64.0)


func test_hidden_mode_layout_on_a_tablet() -> void:
	_check_hidden_layout(600.0, 64.0)


func test_hidden_mode_buttons_hide_and_take_no_taps() -> void:
	_build()
	var place: Button = pad.find_child("Place", true, false) as Button
	var cross: Button = pad.find_child("CrossOut", true, false) as Button
	var where_cross: Vector2 = _local_center(&"cross_out")
	pad.set_undo_enabled(true)
	pad.set_redo_enabled(true)
	pad.set_mode_visible(false)
	assert_false(pad.is_mode_visible())
	assert_false(place.visible)
	assert_false(cross.visible)
	pad.tap(_local_center(&"undo"))
	pad.tap(_local_center(&"redo"))
	pad.tap(_local_center(&"erase"))
	pad.tap(_local_center(&"pad:4"))
	assert_eq(log, ["undo", "redo", "erase", "digit 4"] as Array[String], "the tools now cover where the mode buttons were")
	log.clear()
	pad.tap(Vector2(pad.control_rect_global(&"erase").get_center().x, where_cross.y))
	assert_eq(log, ["erase"] as Array[String], "where Cross Out was is now Erase, never a mode change")
	pad.set_mode_visible(true)
	assert_true(place.visible and cross.visible)
	log.clear()
	pad.tap(where_cross)
	assert_eq(log, ["mode"] as Array[String], "the mode buttons work again")


func test_hidden_tools_put_the_icon_where_12_2_says() -> void:
	_build(304.0, 40.0)
	pad.set_mode_visible(false)
	for node_name: String in ["Undo", "Redo", "Erase"]:
		var button: Button = pad.find_child(node_name, true, false) as Button
		if node_name == "Erase":
			assert_eq(button.vertical_icon_alignment, VERTICAL_ALIGNMENT_CENTER, node_name)
			assert_eq(button.icon_alignment, HORIZONTAL_ALIGNMENT_LEFT, node_name)
		else:
			assert_eq(button.vertical_icon_alignment, VERTICAL_ALIGNMENT_TOP, "%s icon over the caption" % node_name)
			assert_eq(button.icon_alignment, HORIZONTAL_ALIGNMENT_CENTER, node_name)
		assert_eq(button.theme_type_variation, ThemeFactory.PAD_ACTION, "same variation, no new style")
		assert_true(button.expand_icon, node_name)
		assert_true(button.clip_text, node_name)
		var face: Vector2 = pad.control_rect_global(StringName(node_name.to_lower())).size
		assert_true(button.get_combined_minimum_size().y <= face.y + 0.001, "%s content fits the face height" % node_name)
		assert_true(button.get_combined_minimum_size().x <= face.x + 0.001, "%s content fits the face width (%s in %s)" % [node_name, button.get_combined_minimum_size(), face])
	pad.set_mode_visible(true)
	for node_name: String in ["Undo", "Redo", "Erase"]:
		var button: Button = pad.find_child(node_name, true, false) as Button
		assert_eq(button.text, "", "%s back to icon only" % node_name)
		assert_eq(button.vertical_icon_alignment, VERTICAL_ALIGNMENT_CENTER, node_name)


func test_hidden_undo_and_redo_stay_disabled_until_the_session_allows() -> void:
	_build()
	pad.set_mode_visible(false)
	pad.tap(_local_center(&"undo"))
	pad.tap(_local_center(&"redo"))
	assert_true(log.is_empty())
	assert_true((pad.find_child("Undo", true, false) as Button).disabled)
	assert_true((pad.find_child("Redo", true, false) as Button).disabled)


# The held digit (GDD 23.5, DESIGN_SYSTEM.md 12.2) --------------------------------

func _key(digit: int) -> Button:
	return pad.find_child("Digit%d" % digit, true, false) as Button


func test_nothing_is_held_by_default() -> void:
	_build()
	assert_eq(pad.held(), 0)
	for d: int in range(1, 10):
		assert_eq(_key(d).theme_type_variation, ThemeFactory.PAD_KEY_PLACE)
	assert_false(pad.held_bar_rect_global().has_area())


func test_a_held_key_takes_the_held_look_of_the_mode() -> void:
	_build()
	pad.set_held(4)
	assert_eq(pad.held(), 4)
	assert_eq(_key(4).theme_type_variation, ThemeFactory.PAD_KEY_PLACE_HELD)
	assert_eq(_key(5).theme_type_variation, ThemeFactory.PAD_KEY_PLACE, "only one key")
	pad.set_mode(GameSession.Mode.CROSS_OUT)
	assert_eq(pad.held(), 4, "a mode switch keeps the hold")
	assert_eq(_key(4).theme_type_variation, ThemeFactory.PAD_KEY_CROSS_HELD)
	assert_eq(_key(5).theme_type_variation, ThemeFactory.PAD_KEY_CROSS)
	pad.set_mode(GameSession.Mode.PLACE)
	assert_eq(_key(4).theme_type_variation, ThemeFactory.PAD_KEY_PLACE_HELD)


func test_a_held_done_key_keeps_the_done_face() -> void:
	_build()
	pad.set_remaining(PackedInt32Array([9, 9, 9, 0, 9, 9, 9, 9, 9]))
	assert_eq(_key(4).theme_type_variation, ThemeFactory.PAD_KEY_PLACE_DONE)
	pad.set_held(4)
	assert_eq(_key(4).theme_type_variation, ThemeFactory.PAD_KEY_PLACE_DONE_HELD)
	pad.set_mode(GameSession.Mode.CROSS_OUT)
	assert_eq(_key(4).theme_type_variation, ThemeFactory.PAD_KEY_CROSS_DONE_HELD)
	pad.set_held(2)
	assert_eq(_key(4).theme_type_variation, ThemeFactory.PAD_KEY_CROSS_DONE, "let go: back to done")
	assert_eq(_key(2).theme_type_variation, ThemeFactory.PAD_KEY_CROSS_HELD)
	pad.set_remaining(PackedInt32Array([9, 9, 9, 1, 9, 9, 9, 9, 9]))
	pad.set_held(4)
	assert_eq(_key(4).theme_type_variation, ThemeFactory.PAD_KEY_CROSS_HELD, "no longer done")


func test_letting_go_and_bad_values() -> void:
	_build()
	pad.set_held(7)
	pad.set_held(0)
	assert_eq(pad.held(), 0)
	assert_eq(_key(7).theme_type_variation, ThemeFactory.PAD_KEY_PLACE)
	assert_false(pad.held_bar_rect_global().has_area())
	pad.set_held(10)
	assert_eq(pad.held(), 0, "10 is not a digit")
	pad.set_held(-3)
	assert_eq(pad.held(), 0)


func test_the_held_bar_sits_under_the_digit() -> void:
	for dims: Vector2 in [Vector2(304.0, 40.0), Vector2(344.0, 64.0)]:
		_build(dims.x, dims.y)
		pad.set_held(5)
		var face: Rect2 = pad.control_rect_global(&"pad:5")
		var bar: Rect2 = pad.held_bar_rect_global()
		var shift: float = Fx.light().shadow_offset
		assert_eq(bar.size, Vector2(14.0, 2.5), "14 wide, 2.5 thick")
		assert_true(absf(bar.get_center().x - (face.get_center().x + shift)) < 0.01, "centered on the sunk face")
		assert_true(absf(bar.position.y - (face.get_center().y + shift + 9.25 + 2.7)) < 0.01, "2.7 under the digit's ink: %s in %s" % [bar, face])
		assert_true(bar.end.y <= face.end.y + shift - 3.0 + 0.001, "clear of the heavy outline")
		pad.set_held(0)


func test_tapping_the_held_key_asks_the_owner_and_does_not_press_it() -> void:
	_build()
	pad.digit_pressed.connect(func(d: int) -> void: pad.set_held(0 if pad.held() == d else d))
	pad.tap(_local_center(&"pad:3"))
	assert_eq(pad.held(), 3)
	pad.tap(_local_center(&"pad:3"))
	assert_eq(pad.held(), 0)
	assert_eq(log, ["digit 3", "digit 3"] as Array[String])


# The entry screen's pad (GDD 27.2) -------------------------------------------------

func test_entry_mode_keeps_the_digits_and_erase_only() -> void:
	_build(304.0, 40.0)
	pad.set_undo_enabled(true)
	pad.set_redo_enabled(true)
	var shown: Dictionary[StringName, Rect2] = _faces_now()
	pad.set_entry_mode(true)
	assert_true(pad.is_entry_mode())
	for d: int in range(1, 10):
		var key: StringName = StringName("pad:%d" % d)
		assert_eq(pad.control_rect_global(key), shown[key], "%s unchanged" % key)
	for control: StringName in [&"mode", &"place", &"cross_out", &"undo", &"redo"] as Array[StringName]:
		assert_eq(pad.control_rect_global(control), Rect2(), "%s has no face" % control)
		assert_eq(pad.touch_rect_global(control), Rect2(), "%s has no touch area" % control)
	for node_name: String in ["Place", "CrossOut", "Undo", "Redo"]:
		assert_false((pad.find_child(node_name, true, false) as Button).visible, node_name)
	var gap: float = Fx.light().space_s
	var k: float = shown[&"pad:1"].size.y
	var erase: Rect2 = pad.control_rect_global(&"erase")
	var start: Rect2 = pad.control_rect_global(NumberPad.START)
	assert_true(is_equal_approx(erase.size.y, 1.5 * k + 0.5 * gap), "ERASE is a tall face")
	assert_true(is_equal_approx(erase.position.y, shown[&"pad:1"].position.y), "ERASE starts level with the 1 2 3 row")
	assert_true(is_equal_approx(start.size.y, erase.size.y) and is_equal_approx(start.size.x, erase.size.x), "the free face is as big")
	assert_true(is_equal_approx(start.position.y - erase.end.y, gap), "space_s between ERASE and the free face")
	assert_true(is_equal_approx(start.end.y, shown[&"pad:9"].end.y), "the free face ends level with the 7 8 9 row")
	assert_true(start.size.x >= 116.0 and start.size.y >= 64.0, "room for the Start button: %s" % start.size)
	assert_eq(pad.touch_rect_global(NumberPad.START), Rect2(), "the pad takes no tap on it")
	var inside: Vector2 = pad.get_global_transform().affine_inverse() * start.get_center()
	assert_eq(pad.control_at(inside), &"")
	pad.tap(inside)
	assert_true(log.is_empty(), "a tap on the free face does nothing")
	pad.tap(_local_center(&"pad:2"))
	pad.tap(_local_center(&"erase"))
	assert_eq(log, ["digit 2", "erase"] as Array[String])
	pad.set_entry_mode(false)
	assert_eq(_faces_now(), shown, "leaving entry mode restores every face")


func test_entry_mode_touch_areas_are_48() -> void:
	for content_w: float in [304.0, 320.0, 344.0]:
		_build(content_w, 40.0)
		pad.set_entry_mode(true)
		for control: StringName in [&"pad:1", &"pad:5", &"pad:9", &"erase"] as Array[StringName]:
			var touch: Rect2 = pad.touch_rect_global(control)
			assert_true(touch.size.x >= Layout.TOUCH_MIN - 0.001 and touch.size.y >= Layout.TOUCH_MIN - 0.001,
				"%s touch area %s at %.0f" % [control, touch.size, content_w])
			assert_true(Rect2(Vector2.ZERO, pad.size).encloses(pad.get_global_transform().affine_inverse() * touch), "inside the pad")


func test_entry_mode_never_holds() -> void:
	_build()
	pad.set_entry_mode(true)
	pad.set_held(3)
	assert_eq(pad.held(), 0)


func test_entry_erase_is_one_centered_line_in_the_button_role() -> void:
	for content_w: float in [304.0, 320.0, 344.0]:
		_build(content_w, 40.0)
		pad.set_entry_mode(true)
		var button: Button = pad.find_child("Erase", true, false) as Button
		var line: HBoxContainer = button.find_child("EraseLine", true, false) as HBoxContainer
		var label: Label = line.find_child("Caption", true, false) as Label
		var icon: TextureRect = line.find_child("Icon", true, false) as TextureRect
		assert_true(line.visible, "the line shows in entry mode")
		assert_eq(button.text, "", "the button draws nothing itself")
		assert_eq(label.text, "ERASE")
		assert_true(label.get_theme_font_size(&"font_size") >= ThemeFactory.role_size(ThemeFactory.ROLE_PAD_CAPTION) + 1,
			"larger than the pad caption at %s" % content_w)
		assert_true(label.get_theme_font_size(&"font_size") <= ThemeFactory.role_size(ThemeFactory.ROLE_BUTTON))
		assert_true(icon.texture != null)
		var group: float = line.get_combined_minimum_size().x
		assert_true(group <= button.size.x, "the line fits the face at %s" % content_w)
		assert_eq(line.size, button.size, "the line spans the face and centers its content")
		assert_eq(line.alignment, BoxContainer.ALIGNMENT_CENTER)
		pad.set_entry_mode(false)
		assert_false(line.visible, "gone outside entry mode")
		assert_eq(button.text, "", "icon only beside the mode buttons again")
