extends "res://tests/unit_test.gd"
## Every icon of ARCHITECTURE section 7 exists, builds real shapes that stay
## inside their square at small and large sizes, and draws without error in
## the button colors of all five skins, as a direct draw, a texture and an
## IconView.

const CONTRACT: Array[StringName] = [
	&"undo", &"erase", &"mode_place", &"mode_cross_out", &"hint", &"pause",
	&"play", &"settings", &"back", &"close", &"check", &"lock", &"coffee",
	&"trophy", &"calendar", &"flame", &"star", &"medal", &"next", &"redo", &"shield",
]
const SIDES: Array[float] = [10.0, 20.0, 24.0, 48.0, 96.0, 512.0]
const SKIN_PATHS: Array[String] = [
	"res://src/skins/pop_light.tres", "res://src/skins/pop_dark.tres", "res://src/skins/pop_mint.tres",
	"res://src/skins/pop_grape.tres", "res://src/skins/pop_ocean.tres",
]


func _skins() -> Array[GameSkin]:
	var skins: Array[GameSkin] = []
	for path: String in SKIN_PATHS:
		skins.append(load(path) as GameSkin)
	return skins


func test_icon_list_matches_the_contract() -> void:
	assert_eq(Icons.ALL.size(), CONTRACT.size(), "twenty-one icons")
	for icon: StringName in CONTRACT:
		assert_true(Icons.has_icon(icon), "has %s" % icon)


func test_coffee_icon_is_a_mug_with_steam() -> void:
	assert_eq(Icons.COFFEE, &"coffee", "the HUD reads Icons.COFFEE")
	assert_true(Icons.has_icon(Icons.COFFEE), "has coffee")
	for side: float in [Icons.SIZE_BUTTON, Icons.SIZE_ICON_BUTTON, 48.0]:
		var rect: Rect2 = Rect2(0.0, 0.0, side, side)
		var shapes: Array[PackedVector2Array] = Icons.polygons(Icons.COFFEE, rect)
		assert_true(shapes.size() > 3, "body, handle and steam at %d" % side)
		var top: float = side
		var bottom: float = 0.0
		var right: float = 0.0
		for shape: PackedVector2Array in shapes:
			for point: Vector2 in shape:
				assert_true(rect.has_point(point) or rect.grow(0.01).has_point(point), "inside at %d" % side)
				top = minf(top, point.y)
				bottom = maxf(bottom, point.y)
				right = maxf(right, point.x)
		# Steam rises well above the mug and the handle reaches past its side.
		assert_true(top < 0.1 * side, "steam near the top at %d" % side)
		assert_true(bottom > 0.85 * side, "foot near the bottom at %d" % side)
		assert_true(right > 0.8 * side, "handle at the right at %d" % side)
	var texture: Texture2D = Icons.texture(Icons.COFFEE, Icons.SIZE_ICON_BUTTON)
	assert_eq(texture.get_width(), 24, "coffee texture at the icon button size")


func test_stroke_and_sizes_match_section_4_1() -> void:
	assert_eq(Icons.STROKE, 0.14, "stroke is 0.14 of the side")
	assert_eq(Icons.SIZE_BUTTON, 20.0, "20 dp in buttons")
	assert_eq(Icons.SIZE_ICON_BUTTON, 24.0, "24 dp in icon buttons")


func test_icons_stay_inside_their_square_at_every_size() -> void:
	for icon: StringName in Icons.ALL:
		for side: float in SIDES:
			var rect: Rect2 = Rect2(13.0, 7.5, side, side)
			var shapes: Array[PackedVector2Array] = Icons.polygons(icon, rect)
			assert_true(shapes.size() > 0, "%s at %d has shapes" % [icon, side])
			var area: float = 0.0
			for shape: PackedVector2Array in shapes:
				assert_true(shape.size() >= 3, "%s at %d: every shape is a polygon" % [icon, side])
				for point: Vector2 in shape:
					assert_true(rect.grow(0.01).has_point(point), "%s at %d: %s lies outside %s" % [icon, side, point, rect])
				area += absf(_area(shape))
			# Ink covers a real share of the square, so it reads at a glance.
			assert_true(area > 0.08 * side * side, "%s at %d covers %.0f percent" % [icon, side, 100.0 * area / (side * side)])


func test_icons_center_in_a_wide_rect() -> void:
	var shapes: Array[PackedVector2Array] = Icons.polygons(Icons.CLOSE, Rect2(0.0, 0.0, 100.0, 20.0))
	for shape: PackedVector2Array in shapes:
		for point: Vector2 in shape:
			assert_true(point.x >= 40.0 and point.x <= 60.0, "drawn in the centered square")


func test_every_icon_has_its_own_shape() -> void:
	var seen: Dictionary[String, StringName] = {}
	for icon: StringName in Icons.ALL:
		var key: String = var_to_str(Icons.polygons(icon, Rect2(0, 0, 24, 24)))
		assert_false(seen.has(key), "%s looks the same as %s" % [icon, seen.get(key, &"")])
		seen[key] = icon


func test_unknown_icon_draws_nothing() -> void:
	assert_eq(Icons.polygons(&"no_such_icon", Rect2(0, 0, 24, 24)).size(), 0, "nothing for an unknown name")


func test_every_icon_draws_in_both_skins() -> void:
	var item: RID = RenderingServer.canvas_item_create()
	for skin: GameSkin in _skins():
		var colors: Array[Color] = [skin.button_text, skin.button_primary_text, skin.button_disabled_text, skin.mode_toggle_active_text, skin.sticker_text]
		for icon: StringName in Icons.ALL:
			for color: Color in colors:
				for side: float in SIDES:
					Icons.draw_rid(item, icon, Rect2(0, 0, side, side), color)
			var texture: Texture2D = Icons.texture(icon, Icons.SIZE_BUTTON)
			assert_eq(texture.get_width(), 20, "%s texture width" % icon)
			assert_eq(texture.get_height(), 20, "%s texture height" % icon)
			texture.draw(item, Vector2.ZERO, skin.button_text)
			texture.draw_rect(item, Rect2(0, 0, 24, 24), false, skin.button_text)
		RenderingServer.canvas_item_clear(item)
	RenderingServer.free_rid(item)


func test_icon_view_follows_its_button_and_theme() -> void:
	var root: Window = (Engine.get_main_loop() as SceneTree).root
	for skin: GameSkin in _skins():
		var button: Button = Button.new()
		button.theme = ThemeFactory.build(skin)
		button.theme_type_variation = ThemeFactory.PAD_ACTION
		var view: IconView = IconView.new()
		view.icon = Icons.UNDO
		view.theme_type_variation = ThemeFactory.PAD_ACTION
		button.add_child(view)
		root.add_child(button)
		assert_eq(view.mouse_filter, Control.MOUSE_FILTER_IGNORE, "an icon never takes taps")
		assert_eq(view.icon_color(), skin.button_text, "normal color in %s" % skin.id)
		button.disabled = true
		assert_eq(view.icon_color(), skin.button_disabled_text, "disabled color in %s" % skin.id)
		root.remove_child(button)
		button.free()


func _area(points: PackedVector2Array) -> float:
	var total: float = 0.0
	for i: int in points.size():
		var a: Vector2 = points[i]
		var b: Vector2 = points[(i + 1) % points.size()]
		total += a.x * b.y - b.x * a.y
	return total * 0.5


func test_new_icons_have_their_constants() -> void:
	var names: Dictionary[StringName, StringName] = {
		Icons.TROPHY: &"trophy", Icons.CALENDAR: &"calendar", Icons.FLAME: &"flame",
		Icons.STAR: &"star", Icons.MEDAL: &"medal", Icons.NEXT: &"next",
	}
	for constant: StringName in names:
		assert_eq(constant, names[constant], "constant for %s" % names[constant])
		assert_true(Icons.has_icon(constant), "has %s" % constant)


func test_next_is_back_mirrored() -> void:
	for side: float in [24.0, 96.0]:
		var rect: Rect2 = Rect2(0.0, 0.0, side, side)
		var back: Array[PackedVector2Array] = Icons.polygons(Icons.BACK, rect)
		var next: Array[PackedVector2Array] = Icons.polygons(Icons.NEXT, rect)
		assert_eq(back.size(), next.size(), "same number of strokes at %d" % side)
		# The arrowhead tip of BACK is at x 0.24 and of NEXT at x 0.76.
		var back_left: float = side
		var next_right: float = 0.0
		for shape: PackedVector2Array in back:
			for point: Vector2 in shape:
				back_left = minf(back_left, point.x)
		for shape: PackedVector2Array in next:
			for point: Vector2 in shape:
				next_right = maxf(next_right, point.x)
		assert_true(absf((side - next_right) - back_left) < 0.05 * side, "the arrow points the other way at %d" % side)


func test_star_is_one_pointed_shape_with_the_tip_up() -> void:
	var rect: Rect2 = Rect2(0.0, 0.0, 240.0, 240.0)
	var top: float = 240.0
	var bottom: float = 0.0
	for shape: PackedVector2Array in Icons.polygons(Icons.STAR, rect):
		for point: Vector2 in shape:
			top = minf(top, point.y)
			bottom = maxf(bottom, point.y)
	assert_true(absf(top - 26.0) < 1.0, "the tip is 2.6 units from the top, at %.1f" % top)
	assert_true(bottom > 200.0 and bottom < 215.0, "two feet near 20.7 units, at %.1f" % bottom)


func test_redo_is_undo_mirrored() -> void:
	assert_eq(Icons.REDO, &"redo", "constant")
	assert_eq(Icons.ALL.size(), 21, "21 icons since 1.2")
	for side: float in [24.0, 96.0]:
		var rect: Rect2 = Rect2(0.0, 0.0, side, side)
		var undo: Array[PackedVector2Array] = Icons.polygons(Icons.UNDO, rect)
		var redo: Array[PackedVector2Array] = Icons.polygons(Icons.REDO, rect)
		assert_eq(undo.size(), redo.size(), "same number of strokes at %d" % side)
		var undo_left: float = side
		var redo_right: float = 0.0
		var undo_area: float = 0.0
		var redo_area: float = 0.0
		for shape: PackedVector2Array in undo:
			undo_area += absf(_area(shape))
			for point: Vector2 in shape:
				undo_left = minf(undo_left, point.x)
		for shape: PackedVector2Array in redo:
			redo_area += absf(_area(shape))
			for point: Vector2 in shape:
				redo_right = maxf(redo_right, point.x)
		assert_true(absf((side - redo_right) - undo_left) < 0.01 * side, "the arrow curls the other way at %d" % side)
		assert_true(absf(undo_area - redo_area) < 0.01 * side * side, "same ink at %d" % side)


func test_shield_is_an_outline_with_a_diamond_core() -> void:
	assert_eq(Icons.SHIELD, &"shield", "constant")
	var rect: Rect2 = Rect2(0.0, 0.0, 240.0, 240.0)
	var shapes: Array[PackedVector2Array] = Icons.polygons(Icons.SHIELD, rect)
	# Seven strokes of the closed outline and the core.
	assert_eq(shapes.size(), 8, "seven outline segments and one core")
	var core: PackedVector2Array = shapes[shapes.size() - 1]
	assert_eq(core.size(), 4, "the core is a diamond")
	assert_true(absf(absf(_area(core)) - 0.5 * 6.0 * 7.0 * 100.0) < 1.0, "the diamond of 6 by 7 units")


func test_new_icons_draw_in_all_five_skins() -> void:
	var item: RID = RenderingServer.canvas_item_create()
	for skin: GameSkin in _skins():
		for icon: StringName in [Icons.REDO, Icons.SHIELD]:
			for color: Color in [skin.button_text, skin.text, skin.sticker_text, skin.celebrate_text, skin.mode_toggle_active_text, skin.button_disabled_text]:
				for side: float in SIDES:
					assert_true(Icons.polygons(icon, Rect2(0, 0, side, side)).size() > 0, "%s has shapes at %d in %s" % [icon, side, skin.id])
					Icons.draw_rid(item, icon, Rect2(0, 0, side, side), color)
		RenderingServer.canvas_item_clear(item)
	RenderingServer.free_rid(item)
