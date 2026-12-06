class_name StatsBody
extends ScrollContainer
## The stats content (GDD 13, DESIGN_SYSTEM.md 7.10): one card per level with
## started, completed, best score, best time and average time, and a bar of
## completed out of started; then lessons completed as "N of M". Every label
## in full words; "-" before a level's first completion. Under them the
## heading "Progress" and one chart card per level (GDD 30.3 and 32.6): the
## level, a ProgressChart of the last 20 final times (hidden when there are
## none) and its caption. It scrolls. The old
## stats screen and the Stats tab of the Scores screen both host it under
## their own title row.
## Owner: ui-systems-dev.

## Per level: the value labels by key, for tests and refresh.
var values: Array[Dictionary] = []
var bars: Array[ProgressBar] = []
var lessons_value: Label = null
var lesson_squares: LessonSquares = null
var app: AppService = null
## The "Progress" heading, and per level its chart and caption.
var progress_heading: Label = null
var charts: Array[ProgressChart] = []
var chart_captions: Array[Label] = []


## The caption under a level's chart (GDD 30.3): none, one or many results,
## oldest first.
static func chart_caption(times: PackedInt32Array) -> String:
	if times.is_empty():
		return "No solved puzzles yet."
	if times.size() == 1:
		return "One solved puzzle: %s." % UiKit.format_time(times[0])
	var fastest: int = times[0]
	for t: int in times:
		fastest = mini(fastest, t)
	return "Last %d solved. Fastest %s. Newest %s." % [times.size(), UiKit.format_time(fastest), UiKit.format_time(times[times.size() - 1])]


## Builds the cards from skin's spacing and keeps them up to date with
## app.stats_changed. Call once, before the body enters the tree.
func setup(new_app: AppService, skin: GameSkin) -> void:
	app = new_app
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	var cards: VBoxContainer = UiKit.vbox(skin.space_m)
	cards.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(cards)
	for level: int in Levels.COUNT:
		cards.add_child(_level_card(skin, level))
	cards.add_child(_lessons_card(skin))
	progress_heading = UiKit.label(ThemeFactory.HEADING, "Progress")
	progress_heading.name = "ProgressHeading"
	cards.add_child(progress_heading)
	for level: int in Levels.COUNT:
		cards.add_child(_chart_card(skin, level))
	var shadow_room: Control = Control.new()
	shadow_room.custom_minimum_size.y = skin.shadow_offset
	cards.add_child(shadow_room)
	refresh()
	if app != null:
		app.stats_changed.connect(refresh)


func refresh() -> void:
	if app == null or values.is_empty():
		return
	var stats: Stats = app.stats
	for level: int in Levels.COUNT:
		var row: Dictionary = values[level]
		UiKit.set_text(row["started"], str(stats.started(level)))
		UiKit.set_text(row["completed"], str(stats.completed_count(level)))
		UiKit.set_text(row["best_score"], UiKit.stat_number(stats.best_score(level)))
		UiKit.set_text(row["best_time"], UiKit.stat_time(stats.best_time(level)))
		UiKit.set_text(row["average_time"], UiKit.stat_time(stats.average_time(level)))
		var bar: ProgressBar = bars[level]
		bar.max_value = maxf(1.0, float(stats.started(level)))
		bar.value = float(stats.completed_count(level))
	for level: int in Levels.COUNT:
		var times: PackedInt32Array = app.history.times(level)
		charts[level].set_times(times)
		charts[level].visible = not times.is_empty()
		UiKit.set_text(chart_captions[level], chart_caption(times))
	var done: int = mini(app.lessons.finished_count(), AppService.LESSON_COUNT)
	UiKit.set_text(lessons_value, "%d of %d" % [done, AppService.LESSON_COUNT])
	lesson_squares.finished = done
	lesson_squares.queue_redraw()


func _level_card(s: GameSkin, level: int) -> PanelContainer:
	var card: PanelContainer = UiKit.panel(ThemeFactory.CARD)
	card.name = Levels.name_of(level)
	var inside: VBoxContainer = UiKit.vbox(s.space_s)
	card.add_child(inside)
	var top: HBoxContainer = UiKit.hbox(s.space_m)
	inside.add_child(top)
	top.add_child(UiKit.sticker(ThemeFactory.STICKER, ThemeFactory.STICKER_LABEL, Levels.name_of(level), s.sticker_tilt if level % 2 == 0 else -s.sticker_tilt))
	var bar: ProgressBar = ProgressBar.new()
	bar.theme_type_variation = ThemeFactory.STAT_BAR
	bar.show_percentage = false
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(bar)
	bars.append(bar)
	var grid: GridContainer = GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override(&"h_separation", roundi(s.space_m))
	grid.add_theme_constant_override(&"v_separation", roundi(s.space_xs))
	inside.add_child(grid)
	var row: Dictionary = {}
	var layout: Array[Array] = [
		[["started", "Started"], ["completed", "Completed"], ["best_score", "Best score"]],
		[["best_time", "Best time"], ["average_time", "Average time"], ["", ""]],
	]
	for line: Array in layout:
		for entry: Array in line:
			var caption: Label = UiKit.label(ThemeFactory.CAPTION, entry[1])
			caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			grid.add_child(caption)
		for entry: Array in line:
			var value: Label = UiKit.label(ThemeFactory.VALUE, "")
			value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			grid.add_child(value)
			if entry[0] != "":
				row[entry[0]] = value
	values.append(row)
	return card


func _chart_card(s: GameSkin, level: int) -> PanelContainer:
	var card: PanelContainer = UiKit.panel(ThemeFactory.CARD)
	card.name = "Chart" + Levels.name_of(level)
	var inside: VBoxContainer = UiKit.vbox(s.space_s)
	card.add_child(inside)
	var top: HBoxContainer = UiKit.hbox(s.space_m)
	inside.add_child(top)
	top.add_child(UiKit.sticker(ThemeFactory.STICKER, ThemeFactory.STICKER_LABEL, Levels.name_of(level), s.sticker_tilt if level % 2 == 0 else -s.sticker_tilt))
	var chart: ProgressChart = ProgressChart.new()
	chart.name = "Plot"
	chart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inside.add_child(chart)
	charts.append(chart)
	var caption: Label = UiKit.label(ThemeFactory.BODY_SMALL, "", true)
	caption.name = "Caption"
	inside.add_child(caption)
	chart_captions.append(caption)
	return card


func _lessons_card(s: GameSkin) -> PanelContainer:
	var card: PanelContainer = UiKit.panel(ThemeFactory.CARD)
	card.name = "Lessons"
	var inside: VBoxContainer = UiKit.vbox(s.space_s)
	card.add_child(inside)
	var top: HBoxContainer = UiKit.hbox(s.space_m)
	inside.add_child(top)
	var caption: Label = UiKit.label(ThemeFactory.CAPTION, "Lessons completed")
	caption.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(caption)
	lessons_value = UiKit.label(ThemeFactory.VALUE, "")
	top.add_child(lessons_value)
	lesson_squares = LessonSquares.new()
	lesson_squares.total = AppService.LESSON_COUNT
	inside.add_child(lesson_squares)
	return card
