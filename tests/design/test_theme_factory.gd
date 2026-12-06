extends "res://tests/unit_test.gd"
## ThemeFactory builds a Theme for all five skins with every style of
## DESIGN_SYSTEM.md section 5, the type roles of section 3.2, the built-in
## font only, and the button states of section 4.2.

const DesignDoc := preload("res://tests/design/design_doc.gd")
const PopBox := preload("res://src/design/pop_box.gd")
const SKIN_PATHS: Array[String] = [
	"res://src/skins/pop_light.tres", "res://src/skins/pop_dark.tres", "res://src/skins/pop_mint.tres",
	"res://src/skins/pop_grape.tres", "res://src/skins/pop_ocean.tres",
]


## Version 1.1 buttons that are flat by design (11.12): calendar cells and the trophy cell.
const FLAT_BUTTONS: Array[StringName] = [
	ThemeFactory.DAY_BUTTON, ThemeFactory.DAY_BUTTON_DONE, ThemeFactory.DAY_BUTTON_ALL, ThemeFactory.BADGE_BUTTON,
]
## Version 1.2 held keys (12.2): drawn sunk in every state but disabled.
const HELD_KEYS: Array[StringName] = [
	ThemeFactory.PAD_KEY_PLACE_HELD, ThemeFactory.PAD_KEY_CROSS_HELD,
	ThemeFactory.PAD_KEY_PLACE_DONE_HELD, ThemeFactory.PAD_KEY_CROSS_DONE_HELD,
]
## The eight variations of 12.15 and the base of each. Section 5 does not list them.
const V12_VARIATIONS: Dictionary[StringName, StringName] = {
	ThemeFactory.PAD_KEY_PLACE_HELD: &"Button", ThemeFactory.PAD_KEY_CROSS_HELD: &"Button",
	ThemeFactory.PAD_KEY_PLACE_DONE_HELD: &"Button", ThemeFactory.PAD_KEY_CROSS_DONE_HELD: &"Button",
	ThemeFactory.BUTTON_COPIED: &"Button", ThemeFactory.CODE_PLATE: &"PanelContainer",
	ThemeFactory.CODE_FIELD: &"LineEdit", ThemeFactory.RANK_TITLE: &"Label",
}


func _skins() -> Array[GameSkin]:
	var skins: Array[GameSkin] = []
	for path: String in SKIN_PATHS:
		var skin: GameSkin = load(path) as GameSkin
		assert_true(skin != null, "%s loads as a GameSkin" % path)
		if skin != null:
			skins.append(skin)
	return skins


## Section 5 rows as [constant, variation, base, look]. The first table is
## text (Label), the second panels (PanelContainer, PAGE and SCRIM Panel), the
## third controls with their own Base column.
func _style_rows() -> Array[PackedStringArray]:
	var result: Array[PackedStringArray] = []
	var tables: Array[Array] = DesignDoc.tables("## 5.")
	for t: int in tables.size():
		for cells: PackedStringArray in tables[t]:
			var constant: String = DesignDoc.code(cells[0])
			var variation: String = DesignDoc.quoted(cells[1])
			if constant.is_empty() or variation.is_empty():
				continue
			var base: String = "Label"
			var look: String = cells[cells.size() - 1]
			if t == 1:
				base = "Panel" if constant in ["PAGE", "SCRIM"] else "PanelContainer"
			elif t >= 2:
				base = cells[2].replace("(toggle)", "").strip_edges()
			result.append(PackedStringArray([constant, variation, base, look]))
	return result


func test_design_system_lists_the_styles() -> void:
	assert_eq(_style_rows().size(), 58, "section 5 has 22 text, 13 panel and 23 control styles")


func test_every_style_has_its_constant() -> void:
	var map: Dictionary = (ThemeFactory as Script).get_script_constant_map()
	var rows: Array[PackedStringArray] = _style_rows()
	for row: PackedStringArray in rows:
		assert_true(map.has(row[0]), "ThemeFactory.%s exists" % row[0])
		if map.has(row[0]):
			assert_eq(map[row[0]], StringName(row[1]), "ThemeFactory.%s" % row[0])
			assert_eq(ThemeFactory.VARIATIONS.get(StringName(row[1]), &""), StringName(row[2]), "base of %s" % row[1])
	assert_eq(ThemeFactory.VARIATIONS.size(), rows.size() + V12_VARIATIONS.size(), "no variation beyond section 5 and 12.15")


func test_every_variation_is_in_the_theme_for_both_skins() -> void:
	for skin: GameSkin in _skins():
		var theme: Theme = ThemeFactory.build(skin)
		for row: PackedStringArray in _style_rows():
			var variation: StringName = StringName(row[1])
			var base: StringName = StringName(row[2])
			var where: String = "%s in %s" % [variation, skin.id]
			assert_true(theme.is_type_variation(variation, base), "%s is a variation of %s" % [where, base])
			match base:
				&"Label":
					assert_true(theme.has_font(&"font", variation), "%s has a font" % where)
					assert_true(theme.has_font_size(&"font_size", variation), "%s has a font size" % where)
					assert_true(theme.has_color(&"font_color", variation), "%s has a font color" % where)
				&"Panel", &"PanelContainer":
					assert_true(theme.has_stylebox(&"panel", variation), "%s has a panel" % where)
				&"Button":
					for item: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed", &"disabled", &"focus"]:
						assert_true(theme.has_stylebox(item, variation), "%s has %s" % [where, item])
					for item: StringName in [&"font_color", &"font_pressed_color", &"font_disabled_color", &"icon_normal_color", &"icon_disabled_color"]:
						assert_true(theme.has_color(item, variation), "%s has %s" % [where, item])
					assert_true(theme.has_font(&"font", variation), "%s has a font" % where)
				&"CheckButton":
					for item: StringName in [&"checked", &"unchecked", &"checked_disabled", &"unchecked_disabled"]:
						assert_true(theme.has_icon(item, variation), "%s has %s" % [where, item])
				&"HSeparator":
					assert_true(theme.has_stylebox(&"separator", variation), "%s has a separator" % where)
				&"ProgressBar":
					assert_true(theme.has_stylebox(&"background", variation), "%s has a track" % where)
					assert_true(theme.has_stylebox(&"fill", variation), "%s has a fill" % where)
				_:
					fail("unexpected base %s" % base)


func test_text_styles_use_the_role_and_token_of_section_5() -> void:
	for skin: GameSkin in _skins():
		var theme: Theme = ThemeFactory.build(skin)
		for row: PackedStringArray in _style_rows():
			if row[2] != "Label":
				continue
			var variation: StringName = StringName(row[1])
			var role: StringName = StringName(row[3].get_slice(" role", 0).strip_edges())
			var token: String = DesignDoc.code(row[3])
			assert_true(ThemeFactory.ROLES.has(role), "%s names role %s" % [variation, role])
			assert_eq(ThemeFactory.VARIATION_ROLES.get(variation, &""), role, "%s role" % variation)
			assert_eq(theme.get_font_size(&"font_size", variation), ThemeFactory.role_size(role), "%s size" % variation)
			assert_eq(theme.get_color(&"font_color", variation), skin.get(token) as Color, "%s color %s in %s" % [variation, token, skin.id])


func test_button_colors_follow_the_skin() -> void:
	var pairs: Dictionary[StringName, Array] = {
		ThemeFactory.BUTTON_PRIMARY: [&"button_primary_bg", &"button_primary_text"],
		ThemeFactory.BUTTON_SECONDARY: [&"button_bg", &"button_text"],
		ThemeFactory.BUTTON_DANGER: [&"button_danger_bg", &"button_danger_text"],
		ThemeFactory.HINT_BUTTON: [&"button_primary_bg", &"button_primary_text"],
		ThemeFactory.ICON_BUTTON: [&"button_bg", &"button_text"],
		ThemeFactory.PAD_KEY_PLACE: [&"pad_key_place_bg", &"pad_key_place_text"],
		ThemeFactory.PAD_KEY_CROSS: [&"pad_key_cross_bg", &"pad_key_cross_text"],
		ThemeFactory.PAD_ACTION: [&"button_bg", &"button_text"],
		ThemeFactory.MODE_BUTTON: [&"mode_toggle_bg", &"mode_toggle_text"],
		ThemeFactory.LIST_BUTTON: [&"button_bg", &"button_text"],
	}
	for skin: GameSkin in _skins():
		var theme: Theme = ThemeFactory.build(skin)
		for type: StringName in pairs:
			var normal: PopBox = theme.get_stylebox(&"normal", type) as PopBox
			assert_true(normal != null, "%s normal is a Pop face" % type)
			if normal == null:
				continue
			assert_eq(normal.face, skin.get(pairs[type][0]) as Color, "%s face in %s" % [type, skin.id])
			assert_eq(theme.get_color(&"font_color", type), skin.get(pairs[type][1]) as Color, "%s text in %s" % [type, skin.id])
			assert_eq(theme.get_color(&"icon_normal_color", type), skin.get(pairs[type][1]) as Color, "%s icon in %s" % [type, skin.id])
		var active: PopBox = theme.get_stylebox(&"pressed", ThemeFactory.MODE_BUTTON) as PopBox
		assert_eq(active.face, skin.mode_toggle_active_bg, "active mode face")
		assert_eq(theme.get_color(&"font_pressed_color", ThemeFactory.MODE_BUTTON), skin.mode_toggle_active_text, "active mode text")


func test_button_states_differ_by_more_than_color() -> void:
	for skin: GameSkin in _skins():
		var theme: Theme = ThemeFactory.build(skin)
		for type: StringName in ThemeFactory.VARIATIONS:
			if ThemeFactory.VARIATIONS[type] != &"Button" or type in FLAT_BUTTONS or type in HELD_KEYS:
				continue
			var normal: PopBox = theme.get_stylebox(&"normal", type) as PopBox
			var pressed: PopBox = theme.get_stylebox(&"pressed", type) as PopBox
			var disabled: PopBox = theme.get_stylebox(&"disabled", type) as PopBox
			assert_eq(normal.press, 0.0, "%s raised" % type)
			assert_eq(normal.shadow, skin.shadow, "%s casts the hard shadow" % type)
			assert_eq(normal.shadow_offset, skin.shadow_offset, "%s shadow offset" % type)
			assert_eq(normal.outline, skin.outline, "%s outline" % type)
			assert_eq(pressed.press, 1.0, "%s sinks when pressed" % type)
			assert_eq(pressed.content_margin_left - normal.content_margin_left, skin.shadow_offset, "%s content moves with the face" % type)
			assert_eq(disabled.shadow.a, 0.0, "%s disabled has no shadow" % type)
			assert_eq(disabled.press, 0.0, "%s disabled face stays put" % type)
			assert_eq(disabled.hatch, skin.button_disabled_hatch, "%s disabled hatch" % type)
			assert_eq(disabled.hatch_w, skin.hatch_w, "%s hatch weight" % type)
			assert_eq(disabled.hatch_gap, skin.hatch_gap, "%s hatch gap" % type)
			assert_eq(disabled.face, skin.button_disabled_bg, "%s disabled face" % type)
			assert_eq(disabled.outline, skin.button_disabled_outline, "%s disabled outline" % type)
			assert_eq(theme.get_color(&"font_disabled_color", type), skin.button_disabled_text, "%s disabled text" % type)
			assert_eq(normal.get_minimum_size(), pressed.get_minimum_size(), "%s keeps its size when pressed" % type)


func test_cross_out_keys_carry_the_stripe_and_place_keys_do_not() -> void:
	for skin: GameSkin in _skins():
		var theme: Theme = ThemeFactory.build(skin)
		var cross: PopBox = theme.get_stylebox(&"normal", ThemeFactory.PAD_KEY_CROSS) as PopBox
		var place: PopBox = theme.get_stylebox(&"normal", ThemeFactory.PAD_KEY_PLACE) as PopBox
		assert_eq(cross.stripe, skin.pad_key_cross_mark, "stripe color")
		assert_eq(cross.stripe_near, 10.0, "stripe starts 10 dp from the corner")
		assert_eq(cross.stripe_far, 20.0, "stripe ends 20 dp from the corner")
		assert_eq(place.stripe.a, 0.0, "Place keys have no stripe")


func test_skin_option_shows_the_badge_only_when_selected() -> void:
	for skin: GameSkin in _skins():
		var theme: Theme = ThemeFactory.build(skin)
		var normal: PopBox = theme.get_stylebox(&"normal", ThemeFactory.SKIN_OPTION) as PopBox
		var pressed: PopBox = theme.get_stylebox(&"pressed", ThemeFactory.SKIN_OPTION) as PopBox
		assert_eq(normal.badge.a, 0.0, "no badge when not selected")
		assert_eq(pressed.badge, skin.sticker_bg, "badge in sticker_bg when selected")
		assert_eq(pressed.badge_icon, skin.sticker_text, "check in sticker_text")
		assert_eq(pressed.radius, skin.radius_card, "skin option is a card")


func test_panels_follow_section_5() -> void:
	for skin: GameSkin in _skins():
		var theme: Theme = ThemeFactory.build(skin)
		var faces: Dictionary[StringName, Color] = {
			ThemeFactory.PAGE: skin.page_bg, ThemeFactory.SCRIM: skin.scrim, ThemeFactory.CARD: skin.surface_bg,
			ThemeFactory.DIALOG: skin.surface_bg, ThemeFactory.HINT_PANEL: skin.surface_bg,
			ThemeFactory.LESSON_CARD: skin.surface_bg, ThemeFactory.BOARD_MESSAGE: skin.surface_bg,
			ThemeFactory.HUD_TIME: skin.hud_bg, ThemeFactory.HUD_SCORE: skin.hud_score_bg,
			ThemeFactory.STICKER: skin.sticker_bg, ThemeFactory.CELEBRATE_STICKER: skin.celebrate_bg,
			ThemeFactory.HINT_TAG: skin.hint_tag_bg,
		}
		for type: StringName in faces:
			var box: PopBox = theme.get_stylebox(&"panel", type) as PopBox
			assert_true(box != null, "%s is a Pop face" % type)
			if box == null:
				continue
			assert_eq(box.face, faces[type], "%s face in %s" % [type, skin.id])
			var flat: bool = type in [ThemeFactory.PAGE, ThemeFactory.SCRIM, ThemeFactory.HINT_TAG]
			assert_eq(box.shadow.a > 0.0, not flat, "%s shadow" % type)
			assert_eq(box.outline.a > 0.0, not flat, "%s outline" % type)
		var card: PopBox = theme.get_stylebox(&"panel", ThemeFactory.CARD) as PopBox
		var dialog: PopBox = theme.get_stylebox(&"panel", ThemeFactory.DIALOG) as PopBox
		assert_eq(card.pad_left, skin.space_m + skin.outline_w, "card padding")
		assert_eq(dialog.pad_left, skin.space_l + skin.outline_w, "dialog padding")
		assert_eq(card.radius, skin.radius_card, "card radius")
		var message: PopBox = theme.get_stylebox(&"panel", ThemeFactory.BOARD_MESSAGE) as PopBox
		assert_eq(message.bar, skin.conflict_mark, "full board message bar color")
		assert_eq(message.bar_w, skin.conflict_bar_w, "full board message bar width")


func test_roles_match_section_3_2() -> void:
	var rows: Array[PackedStringArray] = DesignDoc.rows("### 3.2")
	# pad_count is defined in 11.12 and code in 12.8, not in the table of 3.2.
	assert_eq(rows.size() + 2, ThemeFactory.ROLES.size(), "one role per row, and pad_count and code")
	for cells: PackedStringArray in rows:
		var role: StringName = StringName(cells[0])
		assert_true(ThemeFactory.ROLES.has(role), "role %s exists" % role)
		if not ThemeFactory.ROLES.has(role):
			continue
		var spec: Array = ThemeFactory.ROLES[role]
		assert_eq(int(spec[0]), cells[1].to_int(), "%s size" % role)
		var embolden: float = ThemeFactory.HEAVY if cells[2] == "Heavy" else ThemeFactory.SEMIBOLD
		assert_eq(float(spec[1]), embolden, "%s weight" % role)
		assert_eq(bool(spec[2]), cells[3] == "Yes", "%s capitals" % role)
		assert_eq(float(spec[3]), cells[4].to_float(), "%s tracking" % role)
		assert_eq(float(spec[4]), cells[5].to_float(), "%s width" % role)
		assert_eq(float(spec[5]), cells[6].to_float(), "%s line height" % role)


func test_weights_match_section_3_1() -> void:
	for cells: PackedStringArray in DesignDoc.rows("### 3.1"):
		var expected: float = DesignDoc.code(cells[1]).to_float() if DesignDoc.code(cells[1]) != "" else cells[1].to_float()
		match cells[0]:
			"Semibold":
				assert_eq(ThemeFactory.SEMIBOLD, expected, "semibold")
			"Bold":
				assert_eq(ThemeFactory.BOLD, expected, "bold")
			"Heavy":
				assert_eq(ThemeFactory.HEAVY, expected, "heavy")


func test_fonts_are_the_built_in_font_only() -> void:
	for skin: GameSkin in _skins():
		var theme: Theme = ThemeFactory.build(skin)
		var fonts: Array[Font] = [theme.default_font]
		for type: StringName in theme.get_font_type_list():
			for font_name: StringName in theme.get_font_list(type):
				fonts.append(theme.get_font(font_name, type))
		for font: Font in fonts:
			var variation: FontVariation = font as FontVariation
			assert_true(variation != null, "every font is a FontVariation")
			if variation != null:
				assert_eq(variation.base_font, ThemeDB.fallback_font, "every font is the built-in font")


func test_condensed_roles_pull_letters_together() -> void:
	var display: FontVariation = ThemeFactory.role_font(ThemeFactory.ROLE_DISPLAY)
	assert_true(is_equal_approx(display.variation_transform.x.x, 0.84), "display width")
	assert_eq(display.spacing_glyph, -4, "display spacing: -0.5 tracking, -3.9 for width")
	assert_true(is_equal_approx(ThemeFactory.role_font(ThemeFactory.ROLE_HEADING).variation_embolden, ThemeFactory.HEAVY), "heading is heavy")
	assert_eq(ThemeFactory.role_font(ThemeFactory.ROLE_BODY).variation_embolden, ThemeFactory.SEMIBOLD, "body is semibold")


func test_display_text_sets_capitals_by_role() -> void:
	assert_eq(ThemeFactory.display_text(ThemeFactory.TITLE, "New puzzle"), "NEW PUZZLE")
	assert_eq(ThemeFactory.display_text(ThemeFactory.BUTTON_PRIMARY, "Continue"), "CONTINUE")
	assert_eq(ThemeFactory.display_text(ThemeFactory.BODY, "New to Sudoku?"), "New to Sudoku?")
	assert_eq(ThemeFactory.display_text(ThemeFactory.VALUE, "12:48"), "12:48")
	assert_eq(ThemeFactory.display_text(&"NotAStyle", "Keep"), "Keep")


func test_skins_give_different_themes() -> void:
	var skins: Array[GameSkin] = _skins()
	if skins.size() < 2:
		return
	var light: Theme = ThemeFactory.build(skins[0])
	var dark: Theme = ThemeFactory.build(skins[1])
	var light_page: PopBox = light.get_stylebox(&"panel", ThemeFactory.PAGE) as PopBox
	var dark_page: PopBox = dark.get_stylebox(&"panel", ThemeFactory.PAGE) as PopBox
	assert_ne(light_page.face, dark_page.face, "page color follows the skin")


func test_every_stylebox_and_icon_draws_without_error() -> void:
	var item: RID = RenderingServer.canvas_item_create()
	for skin: GameSkin in _skins():
		var theme: Theme = ThemeFactory.build(skin)
		for type: StringName in theme.get_stylebox_type_list():
			for box_name: StringName in theme.get_stylebox_list(type):
				var box: StyleBox = theme.get_stylebox(box_name, type)
				for rect: Rect2 in [Rect2(0, 0, 40, 40), Rect2(3.5, 7.25, 337, 64), Rect2(0, 0, 8, 8)]:
					box.draw(item, rect)
		for type: StringName in theme.get_icon_type_list():
			for icon_name: StringName in theme.get_icon_list(type):
				var texture: Texture2D = theme.get_icon(icon_name, type)
				assert_true(texture.get_width() > 0 and texture.get_height() > 0, "%s %s has a size" % [type, icon_name])
				texture.draw(item, Vector2(10, 10))
				texture.draw_rect(item, Rect2(0, 0, 90, 26), false)
		RenderingServer.canvas_item_clear(item)
	RenderingServer.free_rid(item)


func test_press_does_not_change_size() -> void:
	var box: PopBox = ThemeFactory.build(_skins()[0]).get_stylebox(&"normal", ThemeFactory.BUTTON_PRIMARY) as PopBox
	var copy: PopBox = box.duplicate() as PopBox
	var raised: Vector2 = copy.get_minimum_size()
	copy.press = 0.5
	assert_eq(copy.get_minimum_size(), raised, "half pressed keeps the size")
	assert_eq(copy.face, box.face, "duplicate keeps the look")
	assert_eq(copy.face_rect(Rect2(0, 0, 10, 10)).position, Vector2(box.shadow_offset, box.shadow_offset) * 0.5, "face moves with press")


func test_pad_line_boxes_are_trimmed_as_section_3_5() -> void:
	var digit: FontVariation = ThemeFactory.role_font(ThemeFactory.ROLE_PAD_DIGIT)
	assert_eq(digit.spacing_top, -6, "pad_digit trimmed 6 dp at the top")
	assert_eq(digit.spacing_bottom, -6, "pad_digit trimmed 6 dp at the bottom")
	var caption: FontVariation = ThemeFactory.role_font(ThemeFactory.ROLE_PAD_CAPTION)
	assert_eq(caption.spacing_top, -2, "pad_caption trimmed 2 dp at the top")
	assert_eq(caption.spacing_bottom, -2, "pad_caption trimmed 2 dp at the bottom")
	assert_eq(ThemeFactory.ROLE_TRIMS.size(), 3, "three roles are trimmed: pad_digit, pad_caption, hud_value")
	for role: StringName in ThemeFactory.ROLES:
		if ThemeFactory.ROLE_TRIMS.has(role):
			continue
		var font: FontVariation = ThemeFactory.role_font(role)
		assert_eq(font.spacing_top, 0, "%s is not trimmed at the top" % role)
		assert_eq(font.spacing_bottom, 0, "%s is not trimmed at the bottom" % role)
	var size: int = ThemeFactory.role_size(ThemeFactory.ROLE_PAD_DIGIT)
	assert_true(is_equal_approx(digit.get_height(size), ThemeDB.fallback_font.get_height(size) - 12.0), "the digit line box is 12 dp shorter")
	assert_eq(ThemeFactory.role_line_spacing(ThemeFactory.ROLE_PAD_DIGIT), roundi(float(size) - digit.get_height(size)), "line spacing measured on the trimmed font")


func test_pad_buttons_use_the_roles_and_padding_of_section_3_5() -> void:
	assert_eq(ThemeFactory.VARIATION_ROLES[ThemeFactory.MODE_BUTTON], ThemeFactory.ROLE_MODE, "mode buttons use the mode role")
	assert_eq(ThemeFactory.VARIATION_ROLES[ThemeFactory.PAD_ACTION], ThemeFactory.ROLE_PAD_CAPTION, "Undo and Erase use the pad_caption role")
	var mode: FontVariation = ThemeFactory.role_font(ThemeFactory.ROLE_MODE)
	assert_true(is_equal_approx(mode.variation_transform.x.x, 0.88), "mode width 0.88")
	assert_eq(mode.spacing_glyph, -1, "mode spacing: no tracking, -0.92 for width")
	for skin: GameSkin in _skins():
		var theme: Theme = ThemeFactory.build(skin)
		var o: float = skin.outline_w
		var xs: float = skin.space_xs
		var mode_box: PopBox = theme.get_stylebox(&"normal", ThemeFactory.MODE_BUTTON) as PopBox
		assert_eq(Vector4(mode_box.pad_left, mode_box.pad_top, mode_box.pad_right, mode_box.pad_bottom), Vector4(xs + o, xs + o, xs + o, xs + o), "mode padding space_xs in %s" % skin.id)
		assert_eq(theme.get_constant(&"h_separation", ThemeFactory.MODE_BUTTON), roundi(skin.space_s), "mode gap space_s")
		assert_eq(theme.get_font(&"font", ThemeFactory.MODE_BUTTON), mode as Font, "mode font")
		var action: PopBox = theme.get_stylebox(&"normal", ThemeFactory.PAD_ACTION) as PopBox
		var y: float = ThemeFactory.PAD_ACTION_PAD_Y + o
		assert_eq(Vector4(action.pad_left, action.pad_top, action.pad_right, action.pad_bottom), Vector4(xs + o, y, xs + o, y), "Undo and Erase padding in %s" % skin.id)
		assert_eq(theme.get_constant(&"icon_max_width", ThemeFactory.PAD_ACTION), 20, "Undo and Erase icon at most 20")
		assert_eq(theme.get_font(&"font", ThemeFactory.PAD_ACTION), ThemeFactory.role_font(ThemeFactory.ROLE_PAD_CAPTION) as Font, "pad_caption font")
		assert_eq(theme.get_font(&"font", ThemeFactory.HUD_CAPTION), ThemeFactory.role_font(ThemeFactory.ROLE_PAD_CAPTION) as Font, "HUD captions use the trimmed pad_caption (3.6)")


func test_header_values_are_trimmed_as_section_3_6() -> void:
	var hud: FontVariation = ThemeFactory.role_font(ThemeFactory.ROLE_HUD_VALUE)
	var value: FontVariation = ThemeFactory.role_font(ThemeFactory.ROLE_VALUE)
	assert_eq(hud.spacing_top, -4, "hud_value trimmed 4 dp at the top")
	assert_eq(hud.spacing_bottom, -4, "hud_value trimmed 4 dp at the bottom")
	assert_eq(hud.variation_transform, value.variation_transform, "hud_value is the value role's width")
	assert_eq(hud.spacing_glyph, value.spacing_glyph, "and its spacing")
	assert_eq(hud.variation_embolden, value.variation_embolden, "and its weight")
	var size: int = ThemeFactory.role_size(ThemeFactory.ROLE_HUD_VALUE)
	assert_true(is_equal_approx(hud.get_height(size), value.get_height(size) - 8.0), "the value line box is 8 dp shorter")
	for type: StringName in [ThemeFactory.HUD_VALUE, ThemeFactory.SCORE_VALUE]:
		assert_eq(ThemeFactory.VARIATION_ROLES[type], ThemeFactory.ROLE_HUD_VALUE, "%s uses hud_value" % type)
	for type: StringName in [ThemeFactory.HUD_CAPTION, ThemeFactory.SCORE_CAPTION]:
		assert_eq(ThemeFactory.VARIATION_ROLES[type], ThemeFactory.ROLE_PAD_CAPTION, "%s uses pad_caption" % type)


func test_header_and_hint_paddings_follow_section_3_6() -> void:
	for skin: GameSkin in _skins():
		var theme: Theme = ThemeFactory.build(skin)
		var o: float = skin.outline_w
		var s: float = skin.space_s
		var y: float = ThemeFactory.HUD_PAD_Y + o
		assert_eq(ThemeFactory.HUD_PAD_Y, 2.0, "header blocks 2 dp at the top and bottom")
		for type: StringName in [ThemeFactory.HUD_TIME, ThemeFactory.HUD_SCORE]:
			var box: PopBox = theme.get_stylebox(&"panel", type) as PopBox
			assert_eq(Vector4(box.pad_left, box.pad_top, box.pad_right, box.pad_bottom), Vector4(s + o, y, s + o, y), "%s padding in %s" % [type, skin.id])
		var p: float = ThemeFactory.HINT_BUTTON_PAD + o
		assert_eq(ThemeFactory.HINT_BUTTON_PAD, 2.0, "Hint button 2 dp on every side")
		for state: StringName in [&"normal", &"pressed", &"disabled"]:
			var hint: PopBox = theme.get_stylebox(state, ThemeFactory.HINT_BUTTON) as PopBox
			assert_eq(Vector4(hint.pad_left, hint.pad_top, hint.pad_right, hint.pad_bottom), Vector4(p, p, p, p), "Hint %s padding in %s" % [state, skin.id])
		assert_eq(theme.get_constant(&"h_separation", ThemeFactory.HINT_BUTTON), roundi(skin.space_xs), "Hint gap space_xs")
		var panel: PopBox = theme.get_stylebox(&"panel", ThemeFactory.HINT_PANEL) as PopBox
		var m: float = skin.space_m
		var xs: float = skin.space_xs
		assert_eq(Vector4(panel.pad_left, panel.pad_top, panel.pad_right, panel.pad_bottom), Vector4(m + o, xs + o, m + o, xs + o), "hint panel padding in %s" % skin.id)


func test_header_blocks_fit_a_40_dp_face() -> void:
	# The arithmetic of section 3.6: margins 8, caption line 10, value line 20.
	for skin: GameSkin in _skins():
		var theme: Theme = ThemeFactory.build(skin)
		var box: PopBox = theme.get_stylebox(&"panel", ThemeFactory.HUD_TIME) as PopBox
		var caption: int = roundi(ThemeFactory.role_font(ThemeFactory.ROLE_PAD_CAPTION).get_height(ThemeFactory.role_size(ThemeFactory.ROLE_PAD_CAPTION)))
		var value: int = roundi(ThemeFactory.role_font(ThemeFactory.ROLE_HUD_VALUE).get_height(ThemeFactory.role_size(ThemeFactory.ROLE_HUD_VALUE)))
		var need: float = box.get_minimum_size().y + float(caption + value)
		assert_true(need <= Layout.ICON_FACE, "time block needs %.0f of a %.0f dp face in %s" % [need, Layout.ICON_FACE, skin.id])


func test_step_down_variations_keep_their_line_height() -> void:
	var steps: Dictionary[StringName, int] = {
		ThemeFactory.BODY: 14, ThemeFactory.BODY_SMALL: 13,
		ThemeFactory.BODY_SMALL_12: 12, ThemeFactory.BODY_SMALL_11: 11,
	}
	var theme: Theme = ThemeFactory.build(_skins()[0])
	for type: StringName in steps:
		var role: StringName = ThemeFactory.VARIATION_ROLES[type]
		assert_eq(theme.get_font_size(&"font_size", type), steps[type], "%s size" % type)
		assert_eq(ThemeFactory.role_font(role).variation_embolden, ThemeFactory.SEMIBOLD, "%s is semibold" % type)
		assert_false(ThemeFactory.role_caps(role), "%s keeps sentence case" % type)
		var line: float = ThemeFactory.role_font(role).get_height(steps[type]) + float(theme.get_constant(&"line_spacing", type))
		assert_true(absf(line - 1.3 * float(steps[type])) <= 0.5, "%s line height 1.3 (%.1f)" % [type, line])


func test_continue_lines_use_primary_text() -> void:
	for skin: GameSkin in _skins():
		var theme: Theme = ThemeFactory.build(skin)
		assert_eq(theme.get_font(&"font", ThemeFactory.PRIMARY_LABEL), ThemeFactory.role_font(ThemeFactory.ROLE_BUTTON) as Font, "first line in the button role")
		assert_eq(theme.get_font(&"font", ThemeFactory.PRIMARY_CAPTION), ThemeFactory.role_font(ThemeFactory.ROLE_CAPTION) as Font, "second line in the caption role")
		for type: StringName in [ThemeFactory.PRIMARY_LABEL, ThemeFactory.PRIMARY_CAPTION]:
			assert_eq(theme.get_color(&"font_color", type), skin.button_primary_text, "%s color in %s" % [type, skin.id])
	assert_eq(ThemeFactory.display_text(ThemeFactory.PRIMARY_LABEL, "Continue"), "CONTINUE")
	assert_eq(ThemeFactory.display_text(ThemeFactory.PRIMARY_CAPTION, "Medium, 12:48"), "MEDIUM, 12:48")
	assert_eq(ThemeFactory.display_text(ThemeFactory.BODY_SMALL_11, "Keep case"), "Keep case")


func test_icon_button_face_is_the_layout_constant() -> void:
	assert_eq(ThemeFactory.ICON_BUTTON_FACE, Layout.ICON_FACE, "ICON_BUTTON reads Layout.ICON_FACE")
	for skin: GameSkin in _skins():
		var theme: Theme = ThemeFactory.build(skin)
		var box: PopBox = theme.get_stylebox(&"normal", ThemeFactory.ICON_BUTTON) as PopBox
		var face: float = box.pad_left + box.pad_right + Icons.SIZE_ICON_BUTTON
		assert_eq(face, Layout.ICON_FACE, "icon button face %.0f dp in %s" % [face, skin.id])


# Version 1.1 (DESIGN_SYSTEM.md 11.12)

func _box(theme: Theme, state: StringName, type: StringName) -> PopBox:
	return theme.get_stylebox(state, type) as PopBox


func _pad_of(box: PopBox) -> Vector4:
	return Vector4(box.pad_left, box.pad_top, box.pad_right, box.pad_bottom)


func test_five_skins_are_tested() -> void:
	assert_eq(_skins().size(), 5, "light, dark, mint, grape and ocean")


func test_pad_count_role_is_11_heavy_untrimmed() -> void:
	assert_eq(ThemeFactory.ROLE_PAD_COUNT, &"pad_count", "role name")
	var spec: Array = ThemeFactory.ROLES[ThemeFactory.ROLE_PAD_COUNT]
	assert_eq(int(spec[0]), 11, "11 dp, the candidate floor")
	assert_eq(float(spec[1]), ThemeFactory.HEAVY, "heavy")
	assert_false(bool(spec[2]), "no capitals")
	assert_eq(float(spec[3]), 0.0, "tracking 0")
	assert_eq(float(spec[4]), 1.0, "width 1.0")
	assert_eq(float(spec[5]), 1.0, "line height 1.0")
	assert_false(ThemeFactory.VARIATION_ROLES.values().has(ThemeFactory.ROLE_PAD_COUNT), "the role has no variation")
	assert_true(ThemeFactory.role_font(ThemeFactory.ROLE_PAD_COUNT) is FontVariation, "a built-in font variation")


func test_future_day_cells_hatch_twice_as_wide_but_keep_face_and_outline() -> void:
	for skin: GameSkin in _skins():
		var theme: Theme = ThemeFactory.build(skin)
		for type: StringName in [ThemeFactory.DAY_BUTTON, ThemeFactory.DAY_BUTTON_DONE, ThemeFactory.DAY_BUTTON_ALL]:
			var disabled: PopBox = theme.get_stylebox(&"disabled", type) as PopBox
			assert_eq(disabled.hatch_gap, skin.hatch_gap * 2.0, "%s hatch gap in %s" % [type, skin.id])
			assert_eq(disabled.hatch, skin.button_disabled_hatch, "%s still hatched" % type)
			assert_eq(disabled.outline_w, ThemeFactory.DAY_LINE_W, "%s keeps the 1 dp outline" % type)
			assert_eq(disabled.face, skin.button_disabled_bg, "%s disabled face" % type)
		var tab: PopBox = theme.get_stylebox(&"disabled", ThemeFactory.BUTTON_SECONDARY) as PopBox
		assert_eq(tab.hatch_gap, skin.hatch_gap, "other disabled controls keep their hatch")


func test_every_button_variation_capitalises_its_label() -> void:
	for type: StringName in [ThemeFactory.TAB_BUTTON, ThemeFactory.BUTTON_HALF, ThemeFactory.BUTTON_HALF_PRIMARY]:
		assert_eq(ThemeFactory.display_text(type, "Top 10"), "TOP 10", "%s" % type)
	assert_eq(ThemeFactory.display_text(ThemeFactory.BADGE_BUTTON, "Thirty days"), "THIRTY DAYS", "badge button")


func test_new_labels_and_panels_in_every_skin() -> void:
	for skin: GameSkin in _skins():
		var theme: Theme = ThemeFactory.build(skin)
		var label: StringName = ThemeFactory.CELEBRATE_STICKER_LABEL
		assert_eq(theme.get_color(&"font_color", label), skin.celebrate_text, "sticker label color in %s" % skin.id)
		assert_eq(ThemeFactory.VARIATION_ROLES[label], ThemeFactory.ROLE_BUTTON, "button role")
		assert_eq(ThemeFactory.display_text(label, "And 2 more"), "AND 2 MORE", "button role sets capitals")
		var card: PopBox = _box(theme, &"panel", ThemeFactory.CARD)
		var calendar: PopBox = _box(theme, &"panel", ThemeFactory.CALENDAR_CARD)
		assert_eq(calendar.face, skin.surface_bg, "calendar card face in %s" % skin.id)
		assert_eq(calendar.radius, card.radius, "a card's corners")
		assert_eq(calendar.outline, card.outline, "a card's outline")
		assert_eq(calendar.shadow, card.shadow, "a card's shadow")
		var o: float = skin.outline_w
		assert_eq(_pad_of(calendar), Vector4(2.0 + o, skin.space_m + o, 2.0 + o, skin.space_m + o), "calendar card padding in %s" % skin.id)


func test_half_buttons_are_the_secondary_and_primary_with_8_dp_sides() -> void:
	for skin: GameSkin in _skins():
		var theme: Theme = ThemeFactory.build(skin)
		var pairs: Dictionary[StringName, Array] = {
			ThemeFactory.BUTTON_HALF: [ThemeFactory.BUTTON_SECONDARY, skin.button_bg, skin.button_text],
			ThemeFactory.BUTTON_HALF_PRIMARY: [ThemeFactory.BUTTON_PRIMARY, skin.button_primary_bg, skin.button_primary_text],
		}
		for type: StringName in pairs:
			var full: StringName = pairs[type][0]
			var half: PopBox = _box(theme, &"normal", type)
			var whole: PopBox = _box(theme, &"normal", full)
			assert_eq(half.face, pairs[type][1] as Color, "%s face in %s" % [type, skin.id])
			assert_eq(theme.get_color(&"font_color", type), pairs[type][2] as Color, "%s text in %s" % [type, skin.id])
			assert_eq(half.pad_left, skin.space_s + skin.outline_w, "%s side padding space_s" % type)
			assert_eq(whole.pad_left, skin.space_m + skin.outline_w, "%s keeps space_m" % full)
			assert_eq(half.shadow, whole.shadow, "%s shadow" % type)
			assert_eq(half.radius, whole.radius, "%s radius" % type)
			assert_eq(theme.get_font(&"font", type), theme.get_font(&"font", full), "%s button role font" % type)
			assert_eq(_box(theme, &"pressed", type).press, 1.0, "%s sinks" % type)


func test_tab_button_is_a_mode_button_with_the_button_role() -> void:
	for skin: GameSkin in _skins():
		var theme: Theme = ThemeFactory.build(skin)
		var tab: StringName = ThemeFactory.TAB_BUTTON
		assert_eq(ThemeFactory.VARIATION_ROLES[tab], ThemeFactory.ROLE_BUTTON, "button role label")
		assert_eq(_box(theme, &"normal", tab).face, skin.mode_toggle_bg, "raised in mode_toggle_bg in %s" % skin.id)
		assert_eq(theme.get_color(&"font_color", tab), skin.mode_toggle_text, "normal text")
		var active: PopBox = _box(theme, &"pressed", tab)
		assert_eq(active.face, skin.mode_toggle_active_bg, "active tab face in %s" % skin.id)
		assert_eq(theme.get_color(&"font_pressed_color", tab), skin.mode_toggle_active_text, "active text")
		assert_eq(active.press, 1.0, "the active tab is sunk")
		assert_eq(_box(theme, &"normal", tab).press, 0.0, "the others are raised")
		var xs: float = skin.space_xs + skin.outline_w
		assert_eq(_pad_of(_box(theme, &"normal", tab)), Vector4(xs, xs, xs, xs), "padding space_xs in %s" % skin.id)
		assert_eq(_box(theme, &"disabled", tab).hatch, skin.button_disabled_hatch, "disabled as 4.2")


func test_day_buttons_are_flat_square_cells_that_invert_when_selected() -> void:
	var faces: Dictionary[StringName, Array] = {}
	for skin: GameSkin in _skins():
		faces = {
			ThemeFactory.DAY_BUTTON: [skin.surface_bg, skin.text],
			ThemeFactory.DAY_BUTTON_DONE: [skin.sticker_bg, skin.sticker_text],
			ThemeFactory.DAY_BUTTON_ALL: [skin.celebrate_bg, skin.celebrate_text],
		}
		var theme: Theme = ThemeFactory.build(skin)
		for type: StringName in faces:
			var where: String = "%s in %s" % [type, skin.id]
			assert_eq(ThemeFactory.VARIATION_ROLES[type], ThemeFactory.ROLE_HEADING, "%s heading role" % type)
			var normal: PopBox = _box(theme, &"normal", type)
			assert_eq(normal.face, faces[type][0] as Color, "face of %s" % where)
			assert_eq(theme.get_color(&"font_color", type), faces[type][1] as Color, "label of %s" % where)
			assert_eq(normal.outline, skin.line_cell, "1 dp line_cell outline, %s" % where)
			assert_eq(normal.outline_w, 1.0, "1 dp outline, %s" % where)
			assert_eq(normal.radius, 0.0, "square corners, %s" % where)
			assert_eq(normal.shadow.a, 0.0, "no shadow, %s" % where)
			var selected: PopBox = _box(theme, &"pressed", type)
			assert_eq(selected.face, skin.mode_toggle_active_bg, "selected is inverted, %s" % where)
			assert_eq(theme.get_color(&"font_pressed_color", type), skin.mode_toggle_active_text, "selected label, %s" % where)
			assert_eq(selected.outline, skin.outline, "selected frame color, %s" % where)
			assert_eq(selected.outline_w, 3.0, "3 dp frame, %s" % where)
			assert_eq(selected.shadow.a, 0.0, "selected has no shadow, %s" % where)
			var future: PopBox = _box(theme, &"disabled", type)
			assert_eq(future.face, skin.button_disabled_bg, "future face, %s" % where)
			assert_eq(future.hatch, skin.button_disabled_hatch, "future is hatched, %s" % where)
			assert_eq(future.outline, skin.button_disabled_outline, "future outline, %s" % where)
			assert_eq(future.outline_w, 1.0, "future 1 dp, %s" % where)
			assert_eq(future.shadow.a, 0.0, "future no shadow, %s" % where)
			assert_eq(theme.get_color(&"font_disabled_color", type), skin.button_disabled_text, "future label, %s" % where)
			assert_eq(_pad_of(normal), _pad_of(selected), "a cell keeps its size when selected, %s" % where)


func test_badge_button_is_flat_until_held() -> void:
	for skin: GameSkin in _skins():
		var theme: Theme = ThemeFactory.build(skin)
		var type: StringName = ThemeFactory.BADGE_BUTTON
		for state: StringName in [&"normal", &"hover", &"disabled"]:
			var flat: PopBox = _box(theme, state, type)
			assert_eq(flat.face.a, 0.0, "%s has no face in %s" % [state, skin.id])
			assert_eq(flat.outline.a, 0.0, "%s has no outline" % state)
			assert_eq(flat.shadow.a, 0.0, "%s has no shadow" % state)
		var held: PopBox = _box(theme, &"pressed", type)
		assert_eq(held.face, skin.surface_alt_bg, "held face in %s" % skin.id)
		assert_eq(held.radius, skin.radius_control, "held face radius")
		assert_eq(held.outline.a, 0.0, "held has no outline")
		assert_true(theme.get_stylebox(&"focus", type) is StyleBoxEmpty, "no focus box")
		assert_eq(_pad_of(_box(theme, &"normal", type)), Vector4.ZERO, "its content is the screen's")


func test_done_keys_dim_the_face_and_keep_the_shape() -> void:
	for skin: GameSkin in _skins():
		var theme: Theme = ThemeFactory.build(skin)
		var cases: Dictionary[StringName, StringName] = {
			ThemeFactory.PAD_KEY_PLACE_DONE: ThemeFactory.PAD_KEY_PLACE,
			ThemeFactory.PAD_KEY_CROSS_DONE: ThemeFactory.PAD_KEY_CROSS,
		}
		for done: StringName in cases:
			var live: StringName = cases[done]
			var where: String = "%s in %s" % [done, skin.id]
			var box: PopBox = _box(theme, &"normal", done)
			var base: PopBox = _box(theme, &"normal", live)
			assert_eq(box.face, skin.pad_done_bg, "dimmed face, %s" % where)
			assert_eq(theme.get_color(&"font_color", done), skin.pad_done_text, "dimmed digit, %s" % where)
			assert_eq(theme.get_color(&"font_pressed_color", done), skin.pad_done_text, "dimmed digit pressed, %s" % where)
			assert_eq(box.shadow, skin.shadow, "still raised with its shadow, %s" % where)
			assert_eq(box.outline, skin.outline, "outline, %s" % where)
			assert_eq(box.hatch.a, 0.0, "not hatched: it still works, %s" % where)
			assert_eq(_box(theme, &"pressed", done).press, 1.0, "still sinks when tapped, %s" % where)
			assert_eq(_pad_of(box), _pad_of(base), "same padding as the live key, %s" % where)
			assert_eq(box.radius, base.radius, "same corners, %s" % where)
			assert_eq(theme.get_font(&"font", done), theme.get_font(&"font", live), "same digit font, %s" % where)
			assert_eq(box.stripe, base.stripe, "stripe kept, or still none, %s" % where)
		assert_eq(_box(theme, &"normal", ThemeFactory.PAD_KEY_CROSS_DONE).stripe, skin.pad_key_cross_mark, "the done Cross Out key keeps its stripe in %s" % skin.id)
		assert_eq(_box(theme, &"normal", ThemeFactory.PAD_KEY_PLACE_DONE).stripe.a, 0.0, "the done Place key has none")


# Version 1.2 (DESIGN_SYSTEM.md 12.15)

func test_the_eight_new_variations_and_the_code_role_exist_in_every_skin() -> void:
	assert_eq(ThemeFactory.ROLE_CODE, &"code", "the role's name")
	assert_true(ThemeFactory.ROLES.has(ThemeFactory.ROLE_CODE), "the code role is defined")
	assert_eq(ThemeFactory.role_size(ThemeFactory.ROLE_CODE), 26, "26 dp")
	assert_true(ThemeFactory.role_caps(ThemeFactory.ROLE_CODE), "capitals")
	assert_eq(ThemeFactory.ROLES[ThemeFactory.ROLE_CODE][1], ThemeFactory.HEAVY, "Heavy 0.9")
	assert_eq(ThemeFactory.ROLES[ThemeFactory.ROLE_CODE][3], 2.0, "tracking 2")
	assert_eq(ThemeFactory.ROLES[ThemeFactory.ROLE_CODE][4], 0.9, "width 0.9")
	assert_eq(ThemeFactory.ROLES[ThemeFactory.ROLE_CODE][5], 1.0, "line height 1.0")
	assert_eq(V12_VARIATIONS.size(), 8, "eight variations")
	for skin: GameSkin in _skins():
		var theme: Theme = ThemeFactory.build(skin)
		for type: StringName in V12_VARIATIONS:
			var where: String = "%s in %s" % [type, skin.id]
			assert_eq(ThemeFactory.VARIATIONS.get(type, &""), V12_VARIATIONS[type], "base of %s" % where)
			assert_true(theme.is_type_variation(type, V12_VARIATIONS[type]), "%s is a variation" % where)
			match V12_VARIATIONS[type]:
				&"Button":
					for item: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed", &"disabled", &"focus"]:
						assert_true(theme.has_stylebox(item, type), "%s has %s" % [where, item])
					assert_true(theme.has_font(&"font", type), "%s has a font" % where)
				&"PanelContainer":
					assert_true(theme.has_stylebox(&"panel", type), "%s has a panel" % where)
				&"LineEdit":
					for item: StringName in [&"normal", &"focus", &"read_only"]:
						assert_true(theme.has_stylebox(item, type), "%s has %s" % [where, item])
					for item: StringName in [&"font_color", &"font_placeholder_color", &"caret_color", &"selection_color", &"font_selected_color"]:
						assert_true(theme.has_color(item, type), "%s has %s" % [where, item])
					assert_eq(theme.get_font_size(&"font_size", type), 26, "%s in the code role" % where)
				&"Label":
					assert_eq(theme.get_color(&"font_color", type), skin.text, "%s color" % where)
					assert_eq(theme.get_font_size(&"font_size", type), ThemeFactory.role_size(ThemeFactory.ROLE_BUTTON), "%s in the button role" % where)


func test_held_keys_are_sunk_with_a_heavier_outline() -> void:
	var pairs: Dictionary[StringName, StringName] = {
		ThemeFactory.PAD_KEY_PLACE_HELD: ThemeFactory.PAD_KEY_PLACE, ThemeFactory.PAD_KEY_CROSS_HELD: ThemeFactory.PAD_KEY_CROSS,
		ThemeFactory.PAD_KEY_PLACE_DONE_HELD: ThemeFactory.PAD_KEY_PLACE_DONE, ThemeFactory.PAD_KEY_CROSS_DONE_HELD: ThemeFactory.PAD_KEY_CROSS_DONE,
	}
	for skin: GameSkin in _skins():
		var theme: Theme = ThemeFactory.build(skin)
		for held: StringName in pairs:
			var live: StringName = pairs[held]
			var where: String = "%s in %s" % [held, skin.id]
			for state: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed"]:
				var box: PopBox = _box(theme, state, held)
				assert_eq(box.press, 1.0, "sunk in %s, %s" % [state, where])
				assert_eq(box.outline_w, 3.0, "3 dp outline, %s" % where)
				assert_eq(box.outline, skin.outline, "outline color, %s" % where)
			var normal: PopBox = _box(theme, &"normal", held)
			var base: PopBox = _box(theme, &"normal", live)
			assert_true(normal.outline_w > base.outline_w, "heavier than the live key, %s" % where)
			assert_eq(_pad_of(normal), _pad_of(base), "the label stays where it was, %s" % where)
			assert_eq(normal.stripe, base.stripe, "stripe kept (Cross Out) or still none (Place), %s" % where)
			assert_eq(theme.get_color(&"font_color", held), theme.get_color(&"font_color", live), "same digit color, %s" % where)
			assert_eq(theme.get_font(&"font", held), theme.get_font(&"font", live), "same digit font, %s" % where)
			var disabled: PopBox = _box(theme, &"disabled", held)
			assert_eq(disabled.press, 0.0, "a disabled held key is still the flat hatched one, %s" % where)
		var place: PopBox = _box(theme, &"normal", ThemeFactory.PAD_KEY_PLACE_HELD)
		assert_eq(place.face, skin.pad_key_held_bg, "the held Place face is lilac in %s" % skin.id)
		assert_ne(place.face, _box(theme, &"normal", ThemeFactory.PAD_KEY_PLACE).face, "and not the normal face")
		assert_eq(_box(theme, &"normal", ThemeFactory.PAD_KEY_CROSS_HELD).face, skin.pad_key_cross_bg, "Cross Out keeps its ink face")
		assert_eq(_box(theme, &"normal", ThemeFactory.PAD_KEY_PLACE_DONE_HELD).face, skin.pad_done_bg, "done keeps its quiet face")
		assert_eq(_box(theme, &"normal", ThemeFactory.PAD_KEY_CROSS_DONE_HELD).face, skin.pad_done_bg, "done Cross Out keeps its quiet face")


func test_copied_code_plate_and_field_follow_the_skin() -> void:
	for skin: GameSkin in _skins():
		var theme: Theme = ThemeFactory.build(skin)
		var where: String = skin.id
		var copied: PopBox = _box(theme, &"normal", ThemeFactory.BUTTON_COPIED)
		assert_eq(copied.face, skin.sticker_bg, "Copied face, " + where)
		assert_eq(theme.get_color(&"font_color", ThemeFactory.BUTTON_COPIED), skin.sticker_text, "Copied text, " + where)
		assert_eq(copied.press, 0.0, "Copied is raised like the secondary button")
		var plate: PopBox = _box(theme, &"panel", ThemeFactory.CODE_PLATE)
		assert_eq(plate.face, skin.surface_alt_bg, "plate face, " + where)
		assert_eq(plate.outline, skin.outline, "plate outline, " + where)
		assert_eq(plate.outline_w, skin.outline_w, "plate outline weight")
		assert_eq(plate.shadow.a, 0.0, "the plate has no shadow, so it never looks tappable")
		assert_eq(plate.radius, skin.radius_control, "plate corners")
		assert_eq(plate.pad_left, skin.space_m + skin.outline_w, "12 dp at the sides inside the outline")
		assert_eq(plate.pad_top, skin.space_s + skin.outline_w, "8 dp above and below inside the outline")
		var normal: PopBox = _box(theme, &"normal", ThemeFactory.CODE_FIELD)
		var focus: PopBox = _box(theme, &"focus", ThemeFactory.CODE_FIELD)
		assert_eq(normal.face, skin.surface_bg, "field face, " + where)
		assert_eq(normal.shadow, skin.shadow, "the field has the hard shadow")
		assert_eq(normal.press, 0.0, "raised when not focused")
		assert_eq(focus.press, 1.0, "sunk into its shadow when focused")
		assert_eq(focus.outline, skin.selection_frame_place, "framed in the Place selection color")
		assert_eq(focus.outline_w, 3.0, "3 dp frame")
		assert_eq(focus.face, skin.surface_bg, "same face when focused")
		assert_eq(theme.get_color(&"font_color", ThemeFactory.CODE_FIELD), skin.text, "field text")
		assert_eq(theme.get_color(&"font_placeholder_color", ThemeFactory.CODE_FIELD), skin.text_muted, "field hint")
		assert_eq(theme.get_color(&"caret_color", ThemeFactory.CODE_FIELD), skin.text_accent, "caret")
		assert_eq(theme.get_color(&"selection_color", ThemeFactory.CODE_FIELD), skin.sticker_bg, "selection face")
		assert_eq(theme.get_color(&"font_selected_color", ThemeFactory.CODE_FIELD), skin.sticker_text, "selection text")
