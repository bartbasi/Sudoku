extends UiScreen
## The Daily puzzles screen (GDD 18 and 21.3, DESIGN_SYSTEM.md 11.5): a title
## row, then one scrolling column with the streak card, the month calendar and
## the day card for the selected date, five level rows. The calendar opens on
## today's month with today selected, never goes before January 2026 or past
## the month of today, and a day after today cannot be selected. A tap on a
## level row resumes, starts or (with another puzzle in progress) asks first,
## as New puzzle does (GDD 15.2). When the phone's date is before 1 Jan 2026
## or unreadable, the screen shows only its message. Today is always read
## again from App, so a date that moves while the screen is open is followed.
##
## From a content box of DailySizes.WIDE_FROM the screen has two columns (the
## streak card and the month at the left, the day card at the right), each
## scrolling on its own; narrower it is one column. The switch follows the
## window live and keeps the selected day, the month shown and an open dialog.
## Owner: ui-systems-dev.

const TouchTarget := preload("res://src/ui/touch_target.gd")
const QUESTION: String = "Start the %s daily puzzle for %s?"
const WRONG_DATE_TEXT: String = "The phone's date looks wrong. Daily puzzles need a date from 1 Jan 2026 or later."
const NOT_SOLVED: String = "Not solved yet"
const IN_PROGRESS: String = "In progress"

var streak_value: Label = null
var best_value: Label = null
## The saver line under the streak values (GDD 31.4), and its shield.
var saver_label: Label = null
var saver_icon: IconView = null
var month_title: Label = null
var prev_button: Button = null
var next_button: Button = null
var grid: MonthGrid = null
var day_heading: Label = null
## The five level rows, Beginner to Expert, and what each shows.
var level_buttons: Array[Button] = []
var captions: Array[Label] = []
var caption_icons: Array[IconView] = []
## The small stars of a solved row (GDD 32.7), hidden for the other rows.
var row_stars: Array[StarRow] = []
## What shows when the date is wrong.
var message: Label = null
## The parts of the screen and where they sit (one column, or two when wide).
var layout: DailyLayout = null
var one_scroll: ScrollContainer = null
var left_scroll: ScrollContainer = null
var right_scroll: ScrollContainer = null
var streak_card: PanelContainer = null
var month_card: PanelContainer = null
var day_block: VBoxContainer = null
var confirm: ConfirmDialog = null

var _selected: String = ""
var _year: int = 0
var _month: int = 0
var _chosen_level: int = -1
var _chosen_date: String = ""
## The boxes inside the three scrolls, each ending with room for the shadow.
var _one_box: VBoxContainer = null
var _left_box: VBoxContainer = null
var _right_box: VBoxContainer = null


func build() -> void:
	var s: GameSkin = skin()
	layout = DailyLayout.new()
	layout.name = "Layout"
	layout.skin = s
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layout.arranged.connect(_arrange)
	add_child(layout)
	layout.add_child(UiKit.title_row("Daily puzzles", s.space_s, _on_back_pressed))
	one_scroll = _scroll("OneColumn")
	left_scroll = _scroll("LeftColumn")
	right_scroll = _scroll("RightColumn")
	_one_box = _box(one_scroll, s)
	_left_box = _box(left_scroll, s)
	_right_box = _box(right_scroll, s)
	message = UiKit.label(ThemeFactory.BODY, WRONG_DATE_TEXT, true)
	message.name = "DateMessage"
	message.visible = false
	layout.add_child(message)
	layout.message = message

	streak_card = _streak_card(s)
	month_card = _month_card(s)
	day_block = _day_block(s)
	_arrange(false)

	confirm = ConfirmDialog.new()
	confirm.name = "Confirm"
	confirm.setup(s, "", "Keep playing", "Start new", ThemeFactory.BUTTON_DANGER)
	confirm.confirmed.connect(_on_start_new)
	confirm.cancelled.connect(_on_keep_playing)
	add_child(confirm)

	refresh()
	if app != null:
		app.records_changed.connect(refresh)
		app.session_changed.connect(_on_session_changed)
		# The app came back to the front, maybe after midnight (QA L2).
		app.app_resumed.connect(refresh)


## One scrolling column: the shadow room under its last card is part of it.
func _scroll(scroll_name: String) -> ScrollContainer:
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.name = scroll_name
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	layout.add_child(scroll)
	return scroll


func _box(scroll: ScrollContainer, s: GameSkin) -> VBoxContainer:
	var box: VBoxContainer = UiKit.vbox(s.space_m)
	box.name = "Rows"
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var shadow_room: Control = Control.new()
	shadow_room.name = "ShadowRoom"
	shadow_room.custom_minimum_size.y = s.shadow_offset
	shadow_room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(shadow_room)
	scroll.add_child(box)
	return box


## Puts the three parts in one column, or the streak and the month in the left
## column and the day block in the right one. Only the parts move, so the
## selected day, the month shown, the dialog and each column's scroll stay.
func _arrange(wide: bool) -> void:
	var homes: Array[VBoxContainer] = [_one_box, _one_box, _one_box]
	if wide:
		homes = [_left_box, _left_box, _right_box]
	var parts: Array[Control] = [streak_card, month_card, day_block]
	for i: int in parts.size():
		var part: Control = parts[i]
		var from: Node = part.get_parent()
		if from == homes[i]:
			continue
		if from != null:
			from.remove_child(part)
		homes[i].add_child(part)
	for box: VBoxContainer in [_one_box, _left_box, _right_box]:
		var room: Node = box.get_node(^"ShadowRoom")
		box.move_child(room, box.get_child_count() - 1)
		# The cards keep their order: streak, month, then the day block.
		var at: int = 0
		for part: Control in parts:
			if part.get_parent() == box:
				box.move_child(part, at)
				at += 1


func handle_back() -> bool:
	if confirm.is_open():
		confirm.cancel()
		return true
	return false


func on_shown() -> void:
	refresh()


# What shows -----------------------------------------------------------------------

## The date selected in the calendar, "" while the phone's date is wrong.
func selected_date() -> String:
	return _selected


## True while the screen shows its wrong date message instead of the calendar.
func shows_wrong_date() -> bool:
	return message.visible


## True while the calendar and the day card show (the date is readable).
func shows_content() -> bool:
	return not message.visible


## Reads today again and repaints everything: the streak, the month, the day
## card. A selected date that is now after today, or a month out of range,
## falls back to today.
func refresh() -> void:
	if app == null or layout == null:
		return
	var today: String = app.today()
	var usable: bool = DailyPuzzle.is_playable(today, today)
	message.visible = not usable
	layout.queue_sort()
	# A dialog for a daily that can no longer be played (the phone's date turned
	# wrong, or went back before the chosen day) closes as Keep playing.
	if confirm != null and confirm.is_open() and (not usable or not DailyPuzzle.is_playable(_chosen_date, today)):
		confirm.cancel()
	if not usable:
		_selected = ""
		_year = 0
		_month = 0
		return
	var fell_back: bool = false
	if _selected == "" or not DailyPuzzle.is_playable(_selected, today):
		_selected = today
		fell_back = true
	var shown: int = _month_index(_year, _month)
	if fell_back or _year == 0 or shown < _month_index(CalDate.year_of(DailyPuzzle.FIRST_DATE), CalDate.month_of(DailyPuzzle.FIRST_DATE)) or shown > _month_index(CalDate.year_of(today), CalDate.month_of(today)):
		_year = CalDate.year_of(today)
		_month = CalDate.month_of(today)
	_paint(today)


func _paint(today: String) -> void:
	UiKit.set_text(streak_value, day_count_text(app.daily.current_streak(today)))
	UiKit.set_text(best_value, day_count_text(app.daily.best_streak()))
	_paint_saver(today)
	UiKit.set_text(month_title, "%s %d" % [CalDate.month_name(_month), _year])
	prev_button.disabled = _month_index(_year, _month) <= _month_index(CalDate.year_of(DailyPuzzle.FIRST_DATE), CalDate.month_of(DailyPuzzle.FIRST_DATE))
	next_button.disabled = _month_index(_year, _month) >= _month_index(CalDate.year_of(today), CalDate.month_of(today))
	grid.show_month(_year, _month, today, _selected, app.daily)
	UiKit.set_text(day_heading, "Today" if _selected == today else CalDate.label(_selected))
	for level: int in Levels.COUNT:
		_paint_row(level)


## The saver line (GDD 31.4): waiting is plain text, the other two are muted.
func _paint_saver(today: String) -> void:
	var state: int = app.daily.saver_state(today)
	UiKit.set_text(saver_label, saver_text(state, app.daily.saver_days_left(today)))
	var variation: StringName = ThemeFactory.BODY_SMALL if state == DailyLog.SAVER_WAITING else ThemeFactory.BODY_MUTED
	saver_label.theme_type_variation = variation
	saver_icon.theme_type_variation = variation
	saver_icon.queue_redraw()


## "Yesterday was saved. Solve a puzzle today to keep your streak.", "Streak
## saver: ready" or "Streak saver: back after 5 more days" ("1 more day").
static func saver_text(state: int, days_left: int) -> String:
	if state == DailyLog.SAVER_WAITING:
		return "Yesterday was saved. Solve a puzzle today to keep your streak."
	if state == DailyLog.SAVER_READY:
		return "Streak saver: ready"
	return "Streak saver: back after %d more %s" % [days_left, "day" if days_left == 1 else "days"]


func _paint_row(level: int) -> void:
	var caption: Label = captions[level]
	var icon: IconView = caption_icons[level]
	var stars: StarRow = row_stars[level]
	stars.visible = false
	if app.is_daily_in_progress(_selected, level):
		UiKit.set_text(caption, IN_PROGRESS)
		icon.icon = Icons.PLAY
		icon.visible = true
	elif app.daily.is_level_done(_selected, level):
		var points: int = app.daily.best_score(_selected, level)
		var seconds: int = app.daily.best_seconds(_selected, level)
		UiKit.set_text(caption, solved_text(points, seconds))
		icon.icon = Icons.CHECK
		icon.visible = true
		stars.set_stars(Stars.for_daily(level, seconds, points), false, false)
		stars.visible = true
	else:
		UiKit.set_text(caption, NOT_SOLVED)
		icon.visible = false
	icon.queue_redraw()


## "0 days", "1 day", "4 days" (GDD 21.3).
static func day_count_text(days: int) -> String:
	return "%d %s" % [days, "day" if days == 1 else "days"]


## "Solved: 595 points, 22:30", "1 point" for one (GDD 21.3).
static func solved_text(score: int, seconds: int) -> String:
	return "Solved: %d %s, %s" % [score, "point" if score == 1 else "points", UiKit.format_time(seconds)]


static func _month_index(year: int, month: int) -> int:
	return year * 12 + month - 1


# Moving around the calendar ----------------------------------------------------------

## The previous month, never before January 2026.
func show_previous_month() -> void:
	_step_month(-1)


## The next month, never after the month of today.
func show_next_month() -> void:
	_step_month(1)


func _step_month(step: int) -> void:
	if app == null or _year == 0:
		return
	var today: String = app.today()
	if not DailyPuzzle.is_playable(today, today):
		return
	var index: int = _month_index(_year, _month) + step
	var first: int = _month_index(CalDate.year_of(DailyPuzzle.FIRST_DATE), CalDate.month_of(DailyPuzzle.FIRST_DATE))
	var last: int = _month_index(CalDate.year_of(today), CalDate.month_of(today))
	if index < first or index > last:
		return
	_year = index / 12
	_month = index % 12 + 1
	_paint(today)


## Selects a day. A day after today, or one that is not a real date, does
## nothing.
func select_date(date: String) -> void:
	if app == null:
		return
	var today: String = app.today()
	if not DailyPuzzle.is_playable(date, today):
		return
	_selected = date
	_paint(today)


# Starting a puzzle -----------------------------------------------------------------------

## A level row was tapped. That daily is the puzzle in progress: open the
## play screen. No puzzle in progress: start it. Another puzzle in progress:
## ask first. Nothing happens while a puzzle is being made.
func choose(level: int) -> void:
	if app.is_generating():
		return
	var date: String = _selected
	if date == "" or not Levels.is_valid(level) or not DailyPuzzle.is_playable(date, app.today()):
		return
	if app.is_daily_in_progress(date, level):
		app.goto(AppService.PLAY)
		return
	if not app.has_puzzle_in_progress():
		app.start_daily(date, level)
		return
	_chosen_level = level
	_chosen_date = date
	UiKit.set_text(confirm.body, app.in_progress_text(QUESTION % [Levels.name_of(level), CalDate.label(date)]))
	confirm.show_dialog()


func _on_start_new() -> void:
	var level: int = _chosen_level
	var date: String = _chosen_date
	_chosen_level = -1
	_chosen_date = ""
	# The date can have moved while the dialog was open: never abandon a
	# puzzle for a daily that cannot start.
	if not Levels.is_valid(level) or not DailyPuzzle.is_playable(date, app.today()):
		_on_keep_playing()
		return
	app.abandon_puzzle()
	app.start_daily(date, level)


## Keep playing returns to the puzzle in progress, unchanged.
func _on_keep_playing() -> void:
	_chosen_level = -1
	_chosen_date = ""
	if app.has_puzzle_in_progress():
		app.goto(AppService.PLAY)


func _on_session_changed(_session: GameSession) -> void:
	refresh()


# Building ------------------------------------------------------------------------------------

func _streak_card(s: GameSkin) -> PanelContainer:
	var card: PanelContainer = UiKit.panel(ThemeFactory.CARD)
	card.name = "StreakCard"
	var inside: VBoxContainer = UiKit.vbox(s.space_s)
	card.add_child(inside)
	var row: HBoxContainer = UiKit.hbox(s.space_m)
	inside.add_child(row)
	var badge: PanelContainer = UiKit.panel(ThemeFactory.CELEBRATE_STICKER)
	badge.name = "Badge"
	badge.custom_minimum_size = Vector2(DailySizes.STREAK_BADGE, DailySizes.STREAK_BADGE)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var center: CenterContainer = CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_child(center)
	var flame: IconView = IconView.new()
	flame.name = "Flame"
	flame.icon = Icons.FLAME
	flame.theme_type_variation = ThemeFactory.CELEBRATE_STICKER_LABEL
	flame.custom_minimum_size = Vector2(DailySizes.STREAK_ICON, DailySizes.STREAK_ICON)
	center.add_child(flame)
	row.add_child(badge)
	streak_value = _stat(row, s, "Streak")
	best_value = _stat(row, s, "Best streak")
	# The saver line, 8 dp under the values: a 14 dp shield, 6 dp, the words.
	var saver: HBoxContainer = UiKit.hbox(s.space_s - 2.0)
	saver.name = "SaverLine"
	saver_icon = IconView.new()
	saver_icon.name = "SaverShield"
	saver_icon.icon = Icons.SHIELD
	saver_icon.theme_type_variation = ThemeFactory.BODY_MUTED
	saver_icon.custom_minimum_size = Vector2(MenuSizes.SAVER_ICON, MenuSizes.SAVER_ICON)
	saver_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	saver.add_child(saver_icon)
	saver_label = UiKit.label(ThemeFactory.BODY_MUTED, "", true)
	saver_label.name = "SaverText"
	saver_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	saver.add_child(saver_label)
	inside.add_child(saver)
	return card


## A caption over a value, added to row. Returns the value label.
func _stat(row: HBoxContainer, s: GameSkin, caption: String) -> Label:
	var box: VBoxContainer = UiKit.vbox(0.0)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(UiKit.label(ThemeFactory.CAPTION, caption))
	var value: Label = UiKit.label(ThemeFactory.VALUE, "")
	box.add_child(value)
	row.add_child(box)
	return value


func _month_card(s: GameSkin) -> PanelContainer:
	var card: PanelContainer = UiKit.panel(ThemeFactory.CALENDAR_CARD)
	card.name = "MonthCard"
	var inside: VBoxContainer = UiKit.vbox(0.0)
	card.add_child(inside)

	var header: HBoxContainer = UiKit.hbox(0.0)
	header.custom_minimum_size.y = Layout.HEADER_ROW
	var prev: TouchTarget = UiKit.icon_button(Icons.BACK)
	prev.name = "PrevMonth"
	prev.button.pressed.connect(show_previous_month)
	prev_button = prev.button
	header.add_child(prev)
	month_title = UiKit.label(ThemeFactory.VALUE, "")
	month_title.name = "MonthTitle"
	month_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	month_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	month_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.add_child(month_title)
	var next: TouchTarget = UiKit.icon_button(Icons.NEXT)
	next.name = "NextMonth"
	next.button.pressed.connect(show_next_month)
	next_button = next.button
	header.add_child(next)
	inside.add_child(header)
	inside.add_child(_gap(s.space_s))

	var weekdays: HBoxContainer = UiKit.hbox(DailySizes.CELL_OVERLAP)
	weekdays.name = "Weekdays"
	for name_of_day: String in MonthGrid.WEEKDAYS:
		var heading: Label = UiKit.label(ThemeFactory.CAPTION, name_of_day)
		heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		weekdays.add_child(heading)
	inside.add_child(weekdays)
	inside.add_child(_gap(s.space_xs))

	grid = MonthGrid.new()
	grid.name = "Grid"
	grid.day_selected.connect(select_date)
	inside.add_child(grid)
	return card


func _gap(height: float) -> Control:
	var gap: Control = Control.new()
	gap.custom_minimum_size.y = height
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return gap


func _day_block(s: GameSkin) -> VBoxContainer:
	var block: VBoxContainer = UiKit.vbox(s.space_s)
	block.name = "DayBlock"
	day_heading = UiKit.label(ThemeFactory.VALUE, "")
	day_heading.name = "DayHeading"
	block.add_child(day_heading)
	var rows: VBoxContainer = UiKit.vbox(s.space_m)
	block.add_child(rows)
	for level: int in Levels.COUNT:
		rows.add_child(_level_row(s, level))
	return block


func _level_row(s: GameSkin, level: int) -> Button:
	var row: Button = UiKit.button(ThemeFactory.LIST_BUTTON, "", UiSizes.ROW)
	row.name = Levels.name_of(level)
	var line: HBoxContainer = UiKit.hbox(s.space_m)
	line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	line.offset_left = s.space_m + s.outline_w
	line.offset_right = -(s.space_m + s.outline_w)
	row.add_child(line)
	var words: VBoxContainer = UiKit.vbox(0.0)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(words)
	var name_line: HBoxContainer = UiKit.hbox(s.space_m)
	name_line.name = "NameLine"
	name_line.add_child(UiKit.label(ThemeFactory.HEADING, Levels.name_of(level)))
	var spread: Control = Control.new()
	spread.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spread.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_line.add_child(spread)
	var stars: StarRow = StarRow.new()
	stars.name = "Stars"
	stars.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	stars.visible = false
	name_line.add_child(stars)
	row_stars.append(stars)
	words.add_child(name_line)
	var under: HBoxContainer = UiKit.hbox(s.space_xs)
	words.add_child(under)
	var icon: IconView = IconView.new()
	icon.name = "CaptionIcon"
	icon.theme_type_variation = ThemeFactory.BODY_SMALL
	icon.custom_minimum_size = Vector2(DailySizes.CAPTION_ICON, DailySizes.CAPTION_ICON)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.visible = false
	under.add_child(icon)
	var caption: Label = UiKit.label(ThemeFactory.BODY_SMALL, NOT_SOLVED)
	caption.name = "Caption"
	under.add_child(caption)
	var pips: LevelPips = LevelPips.new()
	pips.level = level
	pips.size_flags_vertical = Control.SIZE_EXPAND_FILL
	line.add_child(pips)
	row.pressed.connect(choose.bind(level))
	level_buttons.append(row)
	captions.append(caption)
	caption_icons.append(icon)
	return row
