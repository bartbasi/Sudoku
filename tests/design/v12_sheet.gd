extends SceneTree
## Proof sheet for version 1.2: the ten rank emblems, the star rows, the mistake
## marks, the progress charts, the code label, plate and field, the Copy and Copied
## buttons and the four held key looks. One PNG per skin and width.
##
## Needs a window (headless has no renderer):
##   timeout 300 godot --path . --script res://tests/design/v12_sheet.gd
## Writes build/design/v12_sheet_<skin id>_<width>.png (git ignored). Five skins at
## 360 dp wide, and Light and Dark at 320 dp wide. Not a test file.

const SKIN_PATHS: Array[String] = [
	"res://src/skins/pop_light.tres", "res://src/skins/pop_dark.tres", "res://src/skins/pop_mint.tres",
	"res://src/skins/pop_grape.tres", "res://src/skins/pop_ocean.tres",
]
const NARROW_SKINS: Array[int] = [0, 1]
const HEIGHT: float = 1500.0
const DENSITY: float = 2.0
const OUT_DIR: String = "res://build/design/"
const FRAMES_BEFORE_CAPTURE: int = 8

var _jobs: Array[Dictionary] = []
var _frames: int = 0


func _initialize() -> void:
	for i: int in SKIN_PATHS.size():
		_add(load(SKIN_PATHS[i]) as GameSkin, 360.0)
		if i in NARROW_SKINS:
			_add(load(SKIN_PATHS[i]) as GameSkin, 320.0)


func _add(skin: GameSkin, width: float) -> void:
	var viewport: SubViewport = SubViewport.new()
	viewport.size = Vector2i(roundi(width * DENSITY), roundi(HEIGHT * DENSITY))
	viewport.size_2d_override = Vector2i(roundi(width), roundi(HEIGHT))
	viewport.size_2d_override_stretch = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	viewport.add_child(_page(skin, width))
	_jobs.append({&"viewport": viewport, &"skin": skin, &"width": roundi(width)})


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames < FRAMES_BEFORE_CAPTURE:
		return false
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	var ignore: String = ProjectSettings.globalize_path(OUT_DIR + ".gdignore")
	if not FileAccess.file_exists(ignore):
		FileAccess.open(ignore, FileAccess.WRITE).store_string("")
	var failed: bool = false
	for job: Dictionary in _jobs:
		var image: Image = (job[&"viewport"] as SubViewport).get_texture().get_image()
		var out: String = ProjectSettings.globalize_path(OUT_DIR + "v12_sheet_%s_%d.png" % [(job[&"skin"] as GameSkin).id, job[&"width"]])
		var err: Error = image.save_png(out)
		failed = failed or err != OK
		print("v12 sheet %s: %s (%d by %d px)" % ["written" if err == OK else "FAILED", out, image.get_width(), image.get_height()])
	quit(1 if failed else 0)
	return true


func _page(skin: GameSkin, width: float) -> Control:
	var page: PanelContainer = PanelContainer.new()
	page.custom_minimum_size = Vector2(width, HEIGHT)
	page.size = Vector2(width, HEIGHT)
	page.theme = ThemeFactory.build(skin)
	page.add_theme_stylebox_override(&"panel", page.theme.get_stylebox(&"panel", ThemeFactory.PAGE))
	var margin: MarginContainer = MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 12)
	page.add_child(margin)
	var stack: VBoxContainer = VBoxContainer.new()
	stack.add_theme_constant_override(&"separation", 6)
	margin.add_child(stack)
	var inner: float = width - 24.0

	stack.add_child(_label(ThemeFactory.TITLE, "1.2 %s, %d dp" % [skin.display_name, roundi(width)]))
	stack.add_child(_label(ThemeFactory.CAPTION, "Ranks 0 to 9 at 56 dp"))
	stack.add_child(_ranks(skin, 56.0, 5))
	stack.add_child(_ranks(skin, 56.0, 5, 5))
	stack.add_child(_label(ThemeFactory.CAPTION, "Ranks at 24 dp and 20 dp"))
	stack.add_child(_ranks(skin, 24.0, 10))
	stack.add_child(_ranks(skin, 20.0, 10))
	stack.add_child(_label(ThemeFactory.CAPTION, "Stars: large 0 to 3 (the 3 mid fill), small, menu 16"))
	for count: int in 4:
		stack.add_child(_stars(skin, count, true))
	var small: HBoxContainer = HBoxContainer.new()
	small.add_theme_constant_override(&"separation", 12)
	for count: int in 4:
		small.add_child(_stars(skin, count, false))
	stack.add_child(small)
	stack.add_child(_menu_stars(skin))
	stack.add_child(_label(ThemeFactory.CAPTION, "Mistake marks 0 to 3, and large"))
	var marks: HBoxContainer = HBoxContainer.new()
	marks.add_theme_constant_override(&"separation", 12)
	for count: int in 4:
		var m: MistakeMarks = MistakeMarks.new()
		m.skin = skin
		marks.add_child(m)
		m.set_count(count, false)
	stack.add_child(marks)
	var big: MistakeMarks = MistakeMarks.new()
	big.skin = skin
	big.large = true
	stack.add_child(big)
	big.set_count(3, false)
	stack.add_child(_label(ThemeFactory.CAPTION, "Progress charts: five, twenty, equal, one"))
	var cases: Array[PackedInt32Array] = [PackedInt32Array([540, 480, 510, 401, 300]), _twenty(), PackedInt32Array([420, 420, 420, 420]), PackedInt32Array([365])]
	for times: PackedInt32Array in cases:
		var chart: ProgressChart = ProgressChart.new()
		chart.skin = skin
		chart.custom_minimum_size = Vector2(10.0, 56.0)
		chart.set_times(times)
		stack.add_child(chart)
	stack.add_child(_label(ThemeFactory.CAPTION, "Code plate, a long code, a narrow plate, the field, Copy and Copied"))
	stack.add_child(_plate(skin, "K7Q2-9FXM", inner))
	stack.add_child(_plate(skin, "WWWW-WWWW", inner))
	stack.add_child(_plate(skin, "WWWW-WWWW", 186.0))
	var field: LineEdit = LineEdit.new()
	field.theme_type_variation = ThemeFactory.CODE_FIELD
	field.placeholder_text = "Eight letters and digits"
	field.custom_minimum_size = Vector2(10.0, 68.0)
	stack.add_child(field)
	var typed: LineEdit = LineEdit.new()
	typed.theme_type_variation = ThemeFactory.CODE_FIELD
	typed.text = "K7Q2-9FXM"
	typed.alignment = HORIZONTAL_ALIGNMENT_CENTER
	typed.custom_minimum_size = Vector2(10.0, 68.0)
	stack.add_child(typed)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 8)
	row.add_child(_button(ThemeFactory.BUTTON_SECONDARY, "Copy", Vector2(110.0, 48.0)))
	row.add_child(_button(ThemeFactory.BUTTON_COPIED, "Copied", Vector2(110.0, 48.0)))
	stack.add_child(row)
	stack.add_child(_label(ThemeFactory.CAPTION, "Keys: place, place held, cross held, done held, cross done held"))
	stack.add_child(_keys())
	return page


func _twenty() -> PackedInt32Array:
	var times: PackedInt32Array = PackedInt32Array()
	for i: int in 20:
		times.append(300 + (i * 37) % 200 - i * 3)
	return times


func _label(variation: StringName, text: String) -> Label:
	var label: Label = Label.new()
	label.theme_type_variation = variation
	label.text = ThemeFactory.display_text(variation, text)
	label.clip_text = true
	label.custom_minimum_size = Vector2(10.0, 0.0)
	return label


func _button(variation: StringName, text: String, size: Vector2) -> Button:
	var button: Button = Button.new()
	button.theme_type_variation = variation
	button.text = ThemeFactory.display_text(variation, text)
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = size
	return button


func _ranks(skin: GameSkin, side: float, per_row: int, first: int = 0) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 6)
	for rank: int in range(first, first + per_row):
		var view: BadgeView = BadgeView.new()
		view.skin = skin
		view.rank_index = rank
		view.custom_minimum_size = Vector2(side, side)
		row.add_child(view)
	return row


func _stars(skin: GameSkin, count: int, large: bool) -> StarRow:
	var row: StarRow = StarRow.new()
	row.skin = skin
	if count == 3 and large:
		row.set_stars(3, true, false)
		row._progress[2] = 0.5
	else:
		row.set_stars(count, large, false)
	return row


func _menu_stars(skin: GameSkin) -> Control:
	var holder: Control = Control.new()
	holder.custom_minimum_size = Vector2(40.0, 16.0)
	holder.draw.connect(func() -> void:
		StarRow.draw_star(holder, Rect2(0.0, 0.0, 16.0, 16.0), true, skin, false)
		StarRow.draw_star(holder, Rect2(24.0, 0.0, 16.0, 16.0), false, skin, false))
	return holder


func _plate(skin: GameSkin, code: String, width: float) -> Control:
	var plate: PanelContainer = PanelContainer.new()
	plate.theme_type_variation = ThemeFactory.CODE_PLATE
	plate.custom_minimum_size = Vector2(10.0, 48.0)
	plate.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN if width < 200.0 else Control.SIZE_EXPAND_FILL
	if width < 200.0:
		plate.custom_minimum_size.x = width
	var label: CodeLabel = CodeLabel.new()
	label.skin = skin
	label.set_code(code)
	plate.add_child(label)
	return plate


func _keys() -> Control:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 8)
	for type: StringName in [ThemeFactory.PAD_KEY_PLACE, ThemeFactory.PAD_KEY_PLACE_HELD, ThemeFactory.PAD_KEY_CROSS_HELD, ThemeFactory.PAD_KEY_PLACE_DONE_HELD, ThemeFactory.PAD_KEY_CROSS_DONE_HELD]:
		row.add_child(_button(type, "6", Vector2(48.0, 40.0)))
	return row
