class_name MonthGrid
extends Container
## The day grid of the month calendar (DESIGN_SYSTEM.md 11.5): seven columns,
## weeks starting on Monday, as many rows as the month needs (five or six),
## the cells sharing 1 dp lines, and the card's outline around the whole grid
## so it reads as a small board. Forty two cells are made once and reused;
## show_month() sets each one. A tap on a day that can be selected emits
## day_selected; a future day and a blank cell take no tap.
## Owner: ui-systems-dev.

const COLUMNS: int = 7
const SLOTS: int = 42
## The short day names, Monday first (GDD 21.3).
const WEEKDAYS: Array[String] = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]

signal day_selected(date: String)

## All forty two cells in reading order.
var cells: Array[MonthDayCell] = []
var year: int = 0
var month: int = 0

var _grid: GridContainer = null
var _frame: MonthFrame = null
var _selected: String = ""


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_grid = GridContainer.new()
	_grid.name = "Days"
	_grid.columns = COLUMNS
	_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var overlap: int = roundi(DailySizes.CELL_OVERLAP)
	_grid.add_theme_constant_override(&"h_separation", overlap)
	_grid.add_theme_constant_override(&"v_separation", overlap)
	add_child(_grid)
	for slot: int in SLOTS:
		var cell: MonthDayCell = MonthDayCell.new()
		cell.name = "Slot%d" % slot
		cell.pressed.connect(_on_cell_pressed.bind(cell))
		_grid.add_child(cell)
		cells.append(cell)
	_frame = MonthFrame.new()
	_frame.name = "Frame"
	_frame.owner_grid = self
	add_child(_frame)


## Shows one month. today and the log decide each day's state; selected is
## the chosen date (any month).
func show_month(show_year: int, show_month_number: int, today: String, selected: String, log: DailyLog) -> void:
	year = show_year
	month = show_month_number
	_selected = selected
	var first: String = CalDate.make(year, month, 1)
	var days: int = CalDate.days_in_month(year, month) if first != "" else 0
	var lead: int = CalDate.weekday(first) if first != "" else 0
	var rows: int = ceili(float(lead + days) / float(COLUMNS))
	for slot: int in SLOTS:
		var cell: MonthDayCell = cells[slot]
		cell.visible = slot < rows * COLUMNS
		var day: int = slot - lead + 1
		if day < 1 or day > days:
			cell.show_blank()
			continue
		var date: String = CalDate.make(year, month, day)
		cell.show_day(date, state_of(date, today, log), date == today, date == selected, log.is_saved_day(date, today))
	_frame.queue_redraw()
	update_minimum_size()


## The state of a day: FUTURE after today, else by how many levels are done.
static func state_of(date: String, today: String, log: DailyLog) -> StringName:
	if date > today:
		return MonthDayCell.FUTURE
	var done: int = log.levels_done(date)
	if done >= Levels.COUNT:
		return MonthDayCell.ALL
	if done >= 1:
		return MonthDayCell.DONE
	return MonthDayCell.PAST


## The cell of a date in the month shown, or null.
func cell_of(date: String) -> MonthDayCell:
	for cell: MonthDayCell in cells:
		if not cell.blank and cell.visible and cell.date == date:
			return cell
	return null


## How many days the month shown has (blank cells are not counted).
func day_count() -> int:
	var count: int = 0
	for cell: MonthDayCell in cells:
		if not cell.blank and cell.visible:
			count += 1
	return count


## How many rows of cells show.
func row_count() -> int:
	var count: int = 0
	for cell: MonthDayCell in cells:
		if cell.visible:
			count += 1
	return count / COLUMNS


func _on_cell_pressed(cell: MonthDayCell) -> void:
	if cell.blank or cell.state == MonthDayCell.FUTURE:
		# Never selected: put the look back at once.
		cell.set_pressed_no_signal(false)
		return
	_selected = cell.date
	day_selected.emit(cell.date)
	# The screen redraws the whole month; this keeps a lone grid right too.
	for other: MonthDayCell in cells:
		if not other.blank:
			other.set_pressed_no_signal(other.date == _selected)
	_frame.queue_redraw()


func _get_minimum_size() -> Vector2:
	return _grid.get_combined_minimum_size()


func _notification(what: int) -> void:
	if what == NOTIFICATION_SORT_CHILDREN:
		fit_child_in_rect(_grid, Rect2(Vector2.ZERO, size))
		fit_child_in_rect(_frame, Rect2(Vector2.ZERO, size))
		_frame.queue_redraw()


## The selected day's cell, or null.
func selected_cell() -> MonthDayCell:
	for cell: MonthDayCell in cells:
		if cell.is_selected() and cell.visible:
			return cell
	return null


## The outline around the grid and the frame of the selected day, over the
## cells' lines (a neighbor's face would cover the cell's own frame).
class MonthFrame extends Control:
	var owner_grid: MonthGrid = null

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _notification(what: int) -> void:
		if what == NOTIFICATION_THEME_CHANGED:
			queue_redraw()

	func _draw() -> void:
		var skin: GameSkin = UiKit.skin_of(self)
		draw_rect(Rect2(Vector2.ZERO, size).grow(-skin.outline_w * 0.5), skin.outline, false, skin.outline_w)
		var chosen: MonthDayCell = owner_grid.selected_cell() if owner_grid != null else null
		if chosen != null:
			draw_rect(chosen.get_rect().grow(-ThemeFactory.DAY_FRAME_W * 0.5), skin.outline, false, ThemeFactory.DAY_FRAME_W)
