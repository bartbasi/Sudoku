extends UiScreen
## The Scores screen (GDD 21.2, DESIGN_SYSTEM.md 11.3): a title row, three
## tabs (Top 10, Stats, Trophies) and one body at a time. Opens with the
## payload &"scores" (the default), &"stats" or &"trophies". Switching tabs is
## instant and each tab keeps its own state. Tapping a trophy opens its
## detail; Back closes the detail first, then leaves the screen.
## Owner: ui-systems-dev.

const TAB_SCORES: StringName = &"scores"
const TAB_STATS: StringName = &"stats"
const TAB_TROPHIES: StringName = &"trophies"
const TABS: Array[StringName] = [TAB_SCORES, TAB_STATS, TAB_TROPHIES]
const TAB_TEXTS: Array[String] = ["Top 10", "Stats", "Trophies"]

## The tab showing.
var tab: StringName = TAB_SCORES
var layout: RecordsLayout = null
var tab_box: BoxContainer = null
var tab_buttons: Dictionary[StringName, Button] = {}
var bodies: Dictionary[StringName, Control] = {}
## The rank under the title, on every tab (GDD 32.5).
var rank_strip: RankStrip = null
var top_body: ScoresTopBody = null
var stats_body: StatsBody = null
var trophy_body: TrophyBody = null
var detail: TrophyDialog = null

## The Stats tab's members, so anything that opens the old stats screen's
## place (AppService.STATS opens this screen on that tab) reads them here.
var values: Array[Dictionary]:
	get:
		return stats_body.values
var bars: Array[ProgressBar]:
	get:
		return stats_body.bars
var lessons_value: Label:
	get:
		return stats_body.lessons_value
var lesson_squares: LessonSquares:
	get:
		return stats_body.lesson_squares


## The payload names the tab to open on; anything else opens Top 10.
func open(new_payload: Variant) -> void:
	super.open(new_payload)
	tab = TAB_SCORES
	if new_payload is StringName or new_payload is String:
		var wanted: StringName = StringName(new_payload)
		if TABS.has(wanted):
			tab = wanted


func build() -> void:
	var s: GameSkin = skin()
	layout = RecordsLayout.new()
	layout.skin = s
	layout.arranged.connect(_on_arranged)
	column.add_child(layout)
	layout.add_child(UiKit.title_row("Scores", s.space_s, _on_back_pressed))
	tab_box = BoxContainer.new()
	tab_box.name = "Tabs"
	tab_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tab_box.add_theme_constant_override(&"separation", roundi(s.space_s))
	layout.add_child(tab_box)
	for i: int in TABS.size():
		tab_box.add_child(_tab(TABS[i], TAB_TEXTS[i]))
	var holder: ZoneBox = ZoneBox.new()
	holder.name = "Bodies"
	layout.add_child(holder)

	top_body = ScoresTopBody.new()
	top_body.name = "Top10"
	top_body.setup(app, s)
	holder.add_child(top_body)
	bodies[TAB_SCORES] = top_body
	stats_body = StatsBody.new()
	stats_body.name = "Stats"
	stats_body.setup(app, s)
	holder.add_child(stats_body)
	bodies[TAB_STATS] = stats_body
	trophy_body = TrophyBody.new()
	trophy_body.name = "Trophies"
	trophy_body.setup(app, s)
	trophy_body.trophy_pressed.connect(show_trophy)
	holder.add_child(trophy_body)
	bodies[TAB_TROPHIES] = trophy_body

	rank_strip = RankStrip.new()
	rank_strip.name = "RankStrip"
	rank_strip.setup(s)
	layout.add_child(rank_strip)

	detail = TrophyDialog.new()
	detail.name = "Detail"
	detail.setup(s)
	add_child(detail)

	select_tab(tab)
	if app != null:
		rank_strip.show_career(app.career)
		app.records_changed.connect(refresh)
		app.stats_changed.connect(refresh)


## Closes the trophy detail first; otherwise the screen is left.
func handle_back() -> bool:
	if detail != null and detail.is_open():
		detail.close()
		return true
	return false


func on_shown() -> void:
	refresh()


func refresh() -> void:
	if top_body == null:
		return
	if app != null:
		rank_strip.show_career(app.career)
	top_body.refresh()
	stats_body.refresh()
	trophy_body.refresh()


## Shows one tab's body and marks its button. Instant; the body starts at its top.
func select_tab(id: StringName) -> void:
	if not TABS.has(id):
		return
	tab = id
	for key: StringName in TABS:
		var on: bool = key == id
		bodies[key].visible = on
		tab_buttons[key].set_pressed_no_signal(on)
	for scroller: ScrollContainer in [top_body.list_scroll, stats_body, trophy_body.scroll]:
		scroller.scroll_vertical = 0


## Opens the detail of a trophy.
func show_trophy(id: StringName) -> void:
	if app == null or not Trophies.IDS.has(id):
		return
	detail.show_trophy(id, app.trophies.is_earned(id), app.trophies.earned_date(id))


func _tab(id: StringName, text: String) -> RecordsFillTouch:
	var button: Button = UiKit.button(ThemeFactory.TAB_BUTTON, text, Layout.ICON_FACE)
	button.name = "Tab" + String(id).capitalize()
	button.toggle_mode = true
	button.pressed.connect(select_tab.bind(id))
	tab_buttons[id] = button
	var touch: RecordsFillTouch = RecordsFillTouch.new()
	touch.name = String(id).capitalize()
	touch.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	touch.set_button(button)
	return touch


## The tabs run along the top when stacked and down a rail when side by side.
func _on_arranged(side: bool) -> void:
	tab_box.vertical = side
