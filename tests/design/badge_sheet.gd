extends SceneTree
## Proof sheet for version 1.1: the twenty trophy badges earned and locked at 56
## dp, three at 96 dp, the three medals, the six new icons, a tab row, the
## half buttons, the day buttons in each state, the four pad key looks with a
## count, and a frame of confetti. One PNG per skin.
##
## Needs a window (headless has no renderer):
##   timeout 300 godot --path . --script res://tests/design/badge_sheet.gd
## Writes build/design/badge_sheet_<skin id>.png (git ignored), 720 px wide.
## Not a test file: the runner only picks up test_*.gd.

const SKIN_PATHS: Array[String] = [
	"res://src/skins/pop_light.tres", "res://src/skins/pop_dark.tres", "res://src/skins/pop_mint.tres",
	"res://src/skins/pop_grape.tres", "res://src/skins/pop_ocean.tres",
]
const WIDTH: float = 360.0
const HEIGHT: float = 1620.0
const DENSITY: float = 2.0
const OUT_DIR: String = "res://build/design/"
const FRAMES_BEFORE_CAPTURE: int = 8

var _viewports: Array[SubViewport] = []
var _skins: Array[GameSkin] = []
var _frames: int = 0


func _initialize() -> void:
	for path: String in SKIN_PATHS:
		var skin: GameSkin = load(path) as GameSkin
		_skins.append(skin)
		var viewport: SubViewport = SubViewport.new()
		viewport.size = Vector2i(roundi(WIDTH * DENSITY), roundi(HEIGHT * DENSITY))
		viewport.size_2d_override = Vector2i(roundi(WIDTH), roundi(HEIGHT))
		viewport.size_2d_override_stretch = true
		viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(viewport)
		viewport.add_child(_page(skin))
		_viewports.append(viewport)


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames < FRAMES_BEFORE_CAPTURE:
		return false
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	var ignore: String = ProjectSettings.globalize_path(OUT_DIR + ".gdignore")
	if not FileAccess.file_exists(ignore):
		FileAccess.open(ignore, FileAccess.WRITE).store_string("")
	var failed: bool = false
	for i: int in _viewports.size():
		var image: Image = _viewports[i].get_texture().get_image()
		var out: String = ProjectSettings.globalize_path(OUT_DIR + "badge_sheet_%s.png" % _skins[i].id)
		var err: Error = image.save_png(out)
		failed = failed or err != OK
		print("badge sheet %s: %s (%d by %d px)" % ["written" if err == OK else "FAILED", out, image.get_width(), image.get_height()])
	quit(1 if failed else 0)
	return true


func _page(skin: GameSkin) -> Control:
	_current = skin
	var page: PanelContainer = PanelContainer.new()
	page.custom_minimum_size = Vector2(WIDTH, HEIGHT)
	page.size = Vector2(WIDTH, HEIGHT)
	page.theme = ThemeFactory.build(skin)
	page.add_theme_stylebox_override(&"panel", page.theme.get_stylebox(&"panel", ThemeFactory.PAGE))
	var margin: MarginContainer = MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 12)
	page.add_child(margin)
	var stack: VBoxContainer = VBoxContainer.new()
	stack.add_theme_constant_override(&"separation", 6)
	margin.add_child(stack)

	stack.add_child(_label(ThemeFactory.TITLE, "1.1 %s" % skin.display_name))
	stack.add_child(_label(ThemeFactory.CAPTION, "Badges earned, 56 dp"))
	stack.add_child(_badges(skin, true, 56.0, 5))
	stack.add_child(_label(ThemeFactory.CAPTION, "Badges locked, 56 dp"))
	stack.add_child(_badges(skin, false, 56.0, 5))
	stack.add_child(_label(ThemeFactory.CAPTION, "At 96 dp: earned and locked, and the medals at 28 and 24"))
	stack.add_child(_big(skin))
	stack.add_child(_label(ThemeFactory.CAPTION, "New icons at 24 and 36"))
	stack.add_child(_icons(skin))
	stack.add_child(_label(ThemeFactory.CAPTION, "Tab row, half buttons"))
	stack.add_child(_tabs())
	stack.add_child(_halves())
	stack.add_child(_label(ThemeFactory.CAPTION, "Day cells: plain, done, all five, selected, future"))
	stack.add_child(_days())
	stack.add_child(_label(ThemeFactory.CAPTION, "Pad keys with a count: place, cross, place done, cross done"))
	stack.add_child(_keys())
	stack.add_child(_label(ThemeFactory.CAPTION, "Confetti, half a second in"))
	stack.add_child(_confetti(skin))
	return page


func _label(variation: StringName, text: String) -> Label:
	var label: Label = Label.new()
	label.theme_type_variation = variation
	label.text = ThemeFactory.display_text(variation, text)
	return label


func _button(variation: StringName, text: String, size: Vector2) -> Button:
	var button: Button = Button.new()
	button.theme_type_variation = variation
	button.text = ThemeFactory.display_text(variation, text)
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = size
	return button


func _view(skin: GameSkin, id: StringName, earned: bool, side: float) -> BadgeView:
	var view: BadgeView = BadgeView.new()
	view.skin = skin
	view.trophy_id = id
	view.earned = earned
	view.custom_minimum_size = Vector2(side, side)
	return view


func _badges(skin: GameSkin, earned: bool, side: float, columns: int) -> Control:
	var grid: GridContainer = GridContainer.new()
	grid.columns = columns
	grid.add_theme_constant_override(&"h_separation", 8)
	grid.add_theme_constant_override(&"v_separation", 6)
	for id: StringName in Trophies.IDS:
		grid.add_child(_view(skin, id, earned, side))
	return grid


func _big(skin: GameSkin) -> Control:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 8)
	for id: StringName in [&"solve_medium", &"streak_7"]:
		row.add_child(_view(skin, id, true, 96.0))
	row.add_child(_view(skin, &"solved_50", false, 96.0))
	var flames: HBoxContainer = HBoxContainer.new()
	flames.add_theme_constant_override(&"separation", 8)
	for id: StringName in [&"streak_3", &"streak_7", &"streak_30"]:
		flames.add_child(_view(skin, id, false, 96.0))
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 6)
	box.add_child(row)
	box.add_child(flames)
	var medals: HBoxContainer = HBoxContainer.new()
	medals.add_theme_constant_override(&"separation", 10)
	for place: int in [1, 2, 3]:
		medals.add_child(_medal(skin, place, 28.0))
	for place: int in [1, 2, 3]:
		medals.add_child(_medal(skin, place, 24.0))
	box.add_child(medals)
	return box


func _medal(skin: GameSkin, place: int, side: float) -> Control:
	var holder: Control = _MedalView.new()
	holder.set(&"skin", skin)
	holder.set(&"place", place)
	holder.custom_minimum_size = Vector2(side, side)
	return holder


class _MedalView extends Control:
	var skin: GameSkin = null
	var place: int = 1

	func _draw() -> void:
		Badges.draw_medal(self, place, Rect2(Vector2.ZERO, size), skin)


func _icons(skin: GameSkin) -> Control:
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 6)
	for side: float in [24.0, 36.0]:
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 8)
		for icon: StringName in [Icons.TROPHY, Icons.CALENDAR, Icons.FLAME, Icons.STAR, Icons.MEDAL, Icons.NEXT, Icons.BACK]:
			var view: IconView = IconView.new()
			view.icon = icon
			view.custom_minimum_size = Vector2(side, side)
			row.add_child(view)
		box.add_child(row)
	return box


func _tabs() -> Control:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 8)
	for i: int in 3:
		var tab: Button = _button(ThemeFactory.TAB_BUTTON, ["Top 10", "Stats", "Trophies"][i], Vector2(96.0, 40.0))
		tab.toggle_mode = true
		tab.button_pressed = i == 1
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(tab)
	return row


func _halves() -> Control:
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 8)
	for variation: StringName in [ThemeFactory.BUTTON_HALF_PRIMARY, ThemeFactory.BUTTON_HALF]:
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 12)
		for text: String in ["New puzzle", "Daily"]:
			var button: Button = _button(variation, text, Vector2(120.0, 48.0))
			button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(button)
		box.add_child(row)
	return box


func _days() -> Control:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 0)
	var cells: Array = [
		[ThemeFactory.DAY_BUTTON, "7", &"", false, false],
		[ThemeFactory.DAY_BUTTON_DONE, "8", Icons.CHECK, false, false],
		[ThemeFactory.DAY_BUTTON_ALL, "9", Icons.STAR, false, false],
		[ThemeFactory.DAY_BUTTON_DONE, "10", Icons.CHECK, true, false],
		[ThemeFactory.DAY_BUTTON, "11", &"", true, false],
		[ThemeFactory.DAY_BUTTON, "12", &"", false, true],
		[ThemeFactory.DAY_BUTTON, "13", &"", false, true],
	]
	for cell: Array in cells:
		var button: Button = _button(cell[0] as StringName, cell[1] as String, Vector2(46.0, 48.0))
		button.toggle_mode = true
		button.button_pressed = cell[3] as bool
		button.disabled = cell[4] as bool
		if cell[2] != &"":
			var mark: IconView = IconView.new()
			mark.icon = cell[2] as StringName
			mark.size = Vector2(12.0, 12.0)
			mark.position = Vector2(30.0, 32.0)
			button.add_child(mark)
		row.add_child(button)
	return row


func _keys() -> Control:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 8)
	var looks: Array = [
		[ThemeFactory.PAD_KEY_PLACE, 6, false],
		[ThemeFactory.PAD_KEY_CROSS, 6, false],
		[ThemeFactory.PAD_KEY_PLACE_DONE, 0, false],
		[ThemeFactory.PAD_KEY_CROSS_DONE, 0, false],
	]
	for look: Array in looks:
		var key: Button = _button(look[0] as StringName, str(4), Vector2(74.0, 52.0))
		var done: bool = (look[1] as int) == 0
		var count: Control = Label.new()
		count.set(&"text", str(look[1]))
		count.add_theme_font_override(&"font", ThemeFactory.role_font(ThemeFactory.ROLE_PAD_COUNT))
		count.add_theme_font_size_override(&"font_size", ThemeFactory.role_size(ThemeFactory.ROLE_PAD_COUNT))
		var cross: bool = look[0] == ThemeFactory.PAD_KEY_CROSS or look[0] == ThemeFactory.PAD_KEY_CROSS_DONE
		var color_name: StringName = &"pad_count_cross" if cross else &"pad_count_place"
		if done:
			color_name = &"pad_done_text"
		count.add_theme_color_override(&"font_color", _skin_color(color_name))
		count.position = Vector2(6.0, 2.0)
		count.visible = not done
		key.add_child(count)
		if done:
			var check: IconView = IconView.new()
			check.icon = Icons.CHECK
			check.size = Vector2(10.0, 10.0)
			check.position = Vector2(6.0, 6.0)
			check.theme_type_variation = look[0] as StringName
			key.add_child(check)
		row.add_child(key)
	return row


## The skin of the page being built, set by _confetti's caller order: the
## current page's skin (the last one passed to _page).
var _current: GameSkin = null


func _skin_color(token: StringName) -> Color:
	return _current.get(token) as Color if _current != null else Color.WHITE


func _confetti(skin: GameSkin) -> Control:
	var holder: PanelContainer = PanelContainer.new()
	holder.theme_type_variation = ThemeFactory.CARD
	holder.custom_minimum_size = Vector2(WIDTH - 24.0, 190.0)
	var confetti: Confetti = Confetti.new()
	confetti.skin = skin
	holder.add_child(confetti)
	confetti.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.resized.connect(func() -> void: pass)
	confetti.size = Vector2(WIDTH - 24.0, 190.0)
	confetti.burst()
	confetti.skin = skin
	# Hold it at half a second: the sheet stills the burst.
	confetti.set_process(false)
	for i: int in 30:
		confetti.advance(1.0 / 60.0)
	confetti.set_meta(&"still", true)
	return holder
