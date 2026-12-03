class_name TrophyBody
extends VBoxContainer
## The Trophies tab of the Scores screen (GDD 19 and 21.2, DESIGN_SYSTEM.md
## 11.3): a count row ("7 of 20" and a bar), the hint line, and the grid of
## twenty badges in Trophies.IDS order, four columns in a narrow body and five
## from RecordsSizes.FIVE_COLUMNS_FROM wide. A cell is a flat BADGE_BUTTON
## holding the badge and its title; a tap emits trophy_pressed.
## Owner: ui-systems-dev.

signal trophy_pressed(id: StringName)

const HINT_TEXT: String = "Tap a trophy to see how to earn it."

var app: AppService = null
var count_label: Label = null
var count_bar: ProgressBar = null
var hint_label: Label = null
var scroll: ScrollContainer = null
var grid: GridContainer = null
## In Trophies.IDS order.
var cells: Array[Button] = []
var badges: Array[BadgeView] = []
var titles: Array[Label] = []


## Columns for a body this wide: 4, or 5 from FIVE_COLUMNS_FROM.
static func columns_for(width: float) -> int:
	return 5 if width >= RecordsSizes.FIVE_COLUMNS_FROM else 4


func setup(new_app: AppService, skin: GameSkin) -> void:
	app = new_app
	add_theme_constant_override(&"separation", roundi(skin.space_s))
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(_count_row(skin))
	hint_label = UiKit.label(ThemeFactory.BODY_MUTED, HINT_TEXT, true)
	hint_label.name = "Hint"
	add_child(hint_label)
	scroll = ScrollContainer.new()
	scroll.name = "Grid"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(scroll)
	grid = GridContainer.new()
	grid.columns = 4
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override(&"h_separation", 0)
	grid.add_theme_constant_override(&"v_separation", roundi(skin.space_s))
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scroll.add_child(grid)
	grid.resized.connect(_fit_titles)
	for id: StringName in Trophies.IDS:
		grid.add_child(_cell(skin, id))
	refresh()


func refresh() -> void:
	if app == null or grid == null:
		return
	var count: int = app.trophies.earned_count()
	UiKit.set_text(count_label, "%d of %d" % [count, Trophies.IDS.size()])
	count_bar.max_value = float(Trophies.IDS.size())
	count_bar.value = float(count)
	for i: int in Trophies.IDS.size():
		badges[i].earned = app.trophies.is_earned(Trophies.IDS[i])


## A title wraps at 68 dp in its cell, or 8 dp less than a cell that is
## narrower than 76 dp (the scroll bar takes some of the body), so two titles
## side by side keep a gap.
func _fit_titles() -> void:
	if grid == null or grid.columns <= 0 or grid.size.x <= 0.0:
		return
	var cell_w: float = grid.size.x / float(grid.columns)
	var wrap: float = clampf(cell_w - RecordsSizes.TITLE_SIDE, RecordsSizes.TITLE_WRAP_MIN, RecordsSizes.TITLE_WRAP)
	for title: Label in titles:
		if not is_equal_approx(title.custom_minimum_size.x, wrap):
			title.custom_minimum_size.x = wrap


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and grid != null:
		grid.columns = columns_for(size.x)
		_fit_titles()


func _count_row(s: GameSkin) -> HBoxContainer:
	var row: HBoxContainer = UiKit.hbox(s.space_s)
	row.name = "Count"
	row.custom_minimum_size.y = Layout.TOUCH_MIN
	var icon: IconView = IconView.new()
	icon.icon = Icons.TROPHY
	icon.custom_minimum_size = Vector2(RecordsSizes.COUNT_ICON, RecordsSizes.COUNT_ICON)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(icon)
	count_label = UiKit.label(ThemeFactory.HEADING, "")
	count_label.name = "CountLabel"
	count_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(count_label)
	count_bar = ProgressBar.new()
	count_bar.theme_type_variation = ThemeFactory.STAT_BAR
	count_bar.show_percentage = false
	count_bar.custom_minimum_size.y = RecordsSizes.COUNT_BAR_H
	count_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	count_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	count_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(count_bar)
	return row


func _cell(s: GameSkin, id: StringName) -> Button:
	var cell: Button = UiKit.button(ThemeFactory.BADGE_BUTTON, "", RecordsSizes.BADGE + s.space_xs + RecordsSizes.CELL_TITLE_H)
	cell.name = String(id)
	cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var inside: VBoxContainer = UiKit.vbox(s.space_xs)
	inside.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cell.add_child(inside)
	var badge: BadgeView = BadgeView.new()
	badge.trophy_id = id
	badge.skin = s
	badge.custom_minimum_size = Vector2(RecordsSizes.BADGE, RecordsSizes.BADGE)
	badge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	inside.add_child(badge)
	var title: Label = UiKit.label(ThemeFactory.CAPTION, Trophies.title_of(id), true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# Wraps at 68 dp in the cell, centered, so neighbors keep 8 dp apart.
	title.custom_minimum_size.x = RecordsSizes.TITLE_WRAP
	title.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	inside.add_child(title)
	cell.pressed.connect(func() -> void: trophy_pressed.emit(id))
	cells.append(cell)
	badges.append(badge)
	titles.append(title)
	return cell
