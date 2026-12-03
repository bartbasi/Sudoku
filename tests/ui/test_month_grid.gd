extends "res://tests/unit_test.gd"
## The month calendar grid (DESIGN_SYSTEM.md 11.5, GDD 21.3): the weekday of
## the first day, the number of days and rows, each day's state, and that a
## future day and a blank cell take no tap. The grid alone, no screen.

const TODAY: String = "2026-12-02"


func _log() -> DailyLog:
	var log: DailyLog = DailyLog.new()
	# 1 Dec: one level, on time. 30 Nov: all five. 29 Nov: nothing.
	log.record("2026-12-01", Levels.EASY, 600, 300, "2026-12-01")
	for level: int in Levels.COUNT:
		log.record("2026-11-30", level, 600, 300, "2026-11-30")
	return log


func _grid(year: int, month: int, selected: String = TODAY, today: String = TODAY) -> MonthGrid:
	var grid: MonthGrid = MonthGrid.new()
	grid.show_month(year, month, today, selected, _log())
	return grid


func test_december_2026_starts_on_a_tuesday_with_31_days() -> void:
	var grid: MonthGrid = _grid(2026, 12)
	assert_eq(grid.day_count(), 31)
	assert_eq(grid.row_count(), 5)
	assert_true(grid.cells[0].blank, "Monday is empty")
	assert_eq(grid.cells[1].date, "2026-12-01", "the 1st is under Tue")
	assert_eq(grid.cells[1].text, "1")
	assert_eq(grid.cells[2].date, "2026-12-02", "the 2nd is under Wed")
	assert_eq(MonthGrid.WEEKDAYS[1], "Tue")
	assert_eq(MonthGrid.WEEKDAYS[2], "Wed")
	assert_eq(MonthGrid.WEEKDAYS[0], "Mon")
	assert_eq(MonthGrid.WEEKDAYS[6], "Sun")
	grid.free()


func test_january_2026_starts_on_a_thursday() -> void:
	var grid: MonthGrid = _grid(2026, 1)
	assert_eq(grid.cells[3].date, "2026-01-01", "under Thu")
	assert_true(grid.cells[2].blank)
	assert_eq(grid.day_count(), 31)
	grid.free()


func test_rows_follow_the_month() -> void:
	var four: MonthGrid = _grid(2027, 2, "", "2027-02-10")
	assert_eq(four.day_count(), 28)
	assert_eq(four.row_count(), 4, "February 2027 starts on a Monday")
	var six: MonthGrid = _grid(2026, 8, "", "2026-12-02")
	assert_eq(six.day_count(), 31)
	assert_eq(six.row_count(), 6, "August 2026 starts on a Saturday")
	assert_true(six.cells[41].blank, "the sixth row ends blank")
	assert_false(four.cells[28].visible, "no fifth row for 28 days from Monday")
	four.free()
	six.free()


func test_each_day_state() -> void:
	var grid: MonthGrid = _grid(2026, 12, "2026-12-01")
	var future: MonthDayCell = grid.cell_of("2026-12-05")
	assert_true(future.state == MonthDayCell.FUTURE, "5 Dec is after today")
	assert_true(future.disabled)
	assert_false(future.is_selected())
	var done: MonthDayCell = grid.cell_of("2026-12-01")
	assert_true(done.state == MonthDayCell.DONE)
	assert_eq(done.theme_type_variation, ThemeFactory.DAY_BUTTON_DONE)
	assert_true(done.has_glyph())
	assert_eq(done.glyph_icon(), Icons.CHECK)
	assert_true(done.is_selected(), "1 Dec is the selected day")
	assert_false(done.is_today)
	var today: MonthDayCell = grid.cell_of(TODAY)
	assert_true(today.is_today)
	assert_true(today.state == MonthDayCell.PAST, "today with nothing solved is plain")
	assert_eq(today.theme_type_variation, ThemeFactory.DAY_BUTTON)
	assert_false(today.has_glyph())
	assert_false(today.is_selected())
	assert_false(today.disabled, "today can be selected")
	grid.free()


func test_past_not_done_and_done_all_five() -> void:
	var grid: MonthGrid = _grid(2026, 11)
	var plain: MonthDayCell = grid.cell_of("2026-11-29")
	assert_true(plain.state == MonthDayCell.PAST)
	assert_eq(plain.theme_type_variation, ThemeFactory.DAY_BUTTON)
	assert_false(plain.has_glyph())
	assert_false(plain.disabled)
	var all: MonthDayCell = grid.cell_of("2026-11-30")
	assert_true(all.state == MonthDayCell.ALL)
	assert_eq(all.theme_type_variation, ThemeFactory.DAY_BUTTON_ALL)
	assert_true(all.has_glyph())
	assert_eq(all.glyph_icon(), Icons.STAR)
	grid.free()


func test_the_three_look_without_color_alone() -> void:
	# Future: hatched (disabled). Done: a check. All five: a star. Today: a ring.
	var grid: MonthGrid = _grid(2026, 12)
	var future: MonthDayCell = grid.cell_of("2026-12-20")
	assert_true(future.disabled, "future is the disabled, hatched look")
	assert_false(future.has_glyph())
	assert_true(grid.cell_of("2026-12-01").has_glyph(), "done has the check")
	assert_true(grid.cell_of(TODAY).is_today, "today has the ring")
	assert_true(grid.cell_of(TODAY).is_selected(), "today is also selected here")
	grid.free()


func test_a_day_is_at_least_48_dp_tall_and_one_state_selected() -> void:
	var grid: MonthGrid = _grid(2026, 12)
	var selected: int = 0
	for cell: MonthDayCell in grid.cells:
		assert_true(cell.custom_minimum_size.y >= 48.0, "48 dp tall")
		if cell.is_selected():
			selected += 1
	assert_eq(selected, 1)
	grid.free()


func test_a_tap_selects_a_day_and_moves_the_mark() -> void:
	var grid: MonthGrid = _grid(2026, 12)
	var seen: Array[String] = []
	grid.day_selected.connect(func(date: String) -> void: seen.append(date))
	grid.cell_of("2026-12-01").pressed.emit()
	assert_eq(seen, ["2026-12-01"] as Array[String])
	assert_true(grid.cell_of("2026-12-01").is_selected())
	assert_false(grid.cell_of(TODAY).is_selected(), "the mark moved")
	grid.free()


func test_a_future_day_and_a_blank_cell_take_no_tap() -> void:
	var grid: MonthGrid = _grid(2026, 12)
	var seen: Array[String] = []
	grid.day_selected.connect(func(date: String) -> void: seen.append(date))
	var future: MonthDayCell = grid.cell_of("2026-12-03")
	future.pressed.emit()
	assert_eq(seen.size(), 0, "tomorrow cannot be selected")
	assert_false(future.is_selected())
	grid.cells[0].pressed.emit()
	assert_eq(seen.size(), 0, "a blank cell takes no tap")
	assert_eq(grid.cells[0].mouse_filter, Control.MOUSE_FILTER_IGNORE)
	assert_true(grid.cell_of(TODAY).is_selected(), "the selection stayed")
	grid.free()


func test_a_whole_future_month_is_disabled() -> void:
	var grid: MonthGrid = _grid(2027, 1)
	for cell: MonthDayCell in grid.cells:
		if not cell.blank:
			assert_true(cell.disabled, "%s" % cell.date)
	grid.free()


func test_a_done_day_after_today_stays_dim() -> void:
	# The date moved back: the stored result stays, the day is future again.
	var log: DailyLog = _log()
	var grid: MonthGrid = MonthGrid.new()
	grid.show_month(2026, 12, "2026-11-30", "2026-11-30", log)
	var cell: MonthDayCell = grid.cell_of("2026-12-01")
	assert_true(cell.state == MonthDayCell.FUTURE)
	assert_true(cell.disabled)
	grid.free()


func test_an_invalid_month_shows_nothing() -> void:
	var grid: MonthGrid = _grid(2026, 13)
	assert_eq(grid.day_count(), 0)
	grid.free()
