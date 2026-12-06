class_name MonthDayCell
extends Button
## One day of the month calendar (DESIGN_SYSTEM.md 11.5). A toggle button in
## one of the DAY_BUTTON looks; its pressed look is the selected look. The
## state shows without color too: a future day is hatched and takes no tap,
## a done day has a check, a day with all five solved has a star, today has a
## ring and an underlined number. A day the streak saver saved (GDD 31.4) has a
## shield at the bottom left, 12 dp, told apart from the check and the star by
## shape; a saved day that was solved late shows both marks. A blank cell (before the first day or after
## the last) draws nothing and takes no tap.
## Owner: ui-systems-dev.

const FUTURE: StringName = &"future"
const PAST: StringName = &"past"
const DONE: StringName = &"done"
const ALL: StringName = &"all"

## The day as "YYYY-MM-DD", "" for a blank cell.
var date: String = ""
var state: StringName = PAST
var is_today: bool = false
var blank: bool = true

## The shield of a saved day (DESIGN_SYSTEM.md 12.11), at the bottom left.
var saved: bool = false
var _glyph: IconView = null
var _saved_glyph: IconView = null


func _init() -> void:
	toggle_mode = true
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = Vector2(DailySizes.DAY_MIN_W, DailySizes.DAY_H)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_glyph = IconView.new()
	_glyph.name = "Glyph"
	var reach: float = DailySizes.GLYPH + DailySizes.GLYPH_INSET
	_glyph.anchor_left = 1.0
	_glyph.anchor_right = 1.0
	_glyph.anchor_top = 1.0
	_glyph.anchor_bottom = 1.0
	_glyph.offset_left = -reach
	_glyph.offset_right = -DailySizes.GLYPH_INSET
	_glyph.offset_top = -reach
	_glyph.offset_bottom = -DailySizes.GLYPH_INSET
	_glyph.visible = false
	add_child(_glyph)
	_saved_glyph = IconView.new()
	_saved_glyph.name = "SavedGlyph"
	_saved_glyph.icon = Icons.SHIELD
	_saved_glyph.anchor_top = 1.0
	_saved_glyph.anchor_bottom = 1.0
	_saved_glyph.offset_left = DailySizes.GLYPH_INSET
	_saved_glyph.offset_right = DailySizes.GLYPH_INSET + DailySizes.GLYPH
	_saved_glyph.offset_top = -reach
	_saved_glyph.offset_bottom = -DailySizes.GLYPH_INSET
	_saved_glyph.visible = false
	add_child(_saved_glyph)
	show_blank()


## Makes this a day: its number, its state and whether it is today or the
## selected day. A future day is disabled and never selected.
func show_day(day_date: String, day_state: StringName, today: bool, selected: bool, was_saved: bool = false) -> void:
	blank = false
	saved = was_saved and day_state != FUTURE
	date = day_date
	state = day_state
	is_today = today
	modulate.a = 1.0
	mouse_filter = Control.MOUSE_FILTER_STOP
	text = str(CalDate.day_of(day_date))
	disabled = state == FUTURE
	set_pressed_no_signal(selected and state != FUTURE)
	match state:
		DONE:
			theme_type_variation = ThemeFactory.DAY_BUTTON_DONE
			_glyph.icon = Icons.CHECK
		ALL:
			theme_type_variation = ThemeFactory.DAY_BUTTON_ALL
			_glyph.icon = Icons.STAR
		_:
			theme_type_variation = ThemeFactory.DAY_BUTTON
			_glyph.icon = &""
	_glyph.theme_type_variation = theme_type_variation
	_glyph.visible = state == DONE or state == ALL
	_glyph.queue_redraw()
	_saved_glyph.theme_type_variation = theme_type_variation
	_saved_glyph.visible = saved
	_saved_glyph.queue_redraw()
	queue_redraw()


## Makes this an empty cell: nothing shows, nothing takes a tap.
func show_blank() -> void:
	blank = true
	date = ""
	state = PAST
	is_today = false
	text = ""
	disabled = false
	set_pressed_no_signal(false)
	modulate.a = 0.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glyph.visible = false
	saved = false
	_saved_glyph.visible = false
	queue_redraw()


func is_selected() -> bool:
	return button_pressed and not blank


## True when the cell shows a check or a star.
func has_glyph() -> bool:
	return _glyph.visible


func glyph_icon() -> StringName:
	return _glyph.icon


## True when the cell shows the shield of a saved day.
func has_saved_mark() -> bool:
	return _saved_glyph.visible


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAW:
		_draw_today()


## The ring and the underline of today, in the number's color.
func _draw_today() -> void:
	if blank or not is_today:
		return
	var ink: Color = _ink()
	var inner: Rect2 = Rect2(Vector2.ONE * DailySizes.RING_INSET, size - Vector2.ONE * (2.0 * DailySizes.RING_INSET))
	draw_rect(inner.grow(-DailySizes.RING_W * 0.5), ink, false, DailySizes.RING_W)
	var font: Font = get_theme_font(&"font")
	var font_size: int = get_theme_font_size(&"font_size")
	var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x
	var top: float = (size.y - font.get_height(font_size)) * 0.5
	var line_y: float = top + font.get_ascent(font_size) + DailySizes.UNDERLINE_GAP
	draw_rect(Rect2((size.x - width) * 0.5, line_y, width, DailySizes.UNDERLINE_W), ink)


func _ink() -> Color:
	if button_pressed:
		return get_theme_color(&"font_pressed_color")
	return get_theme_color(&"font_color")
