class_name ScoresTopBody
extends VBoxContainer
## The Top 10 tab of the Scores screen (GDD 17 and 21.2, DESIGN_SYSTEM.md
## 11.3): a stepper over the lists (All levels, then the five levels), the
## list in a card, and the total score under it. The stepper stops at both
## ends (GDD 21.2: the left arrow is off on All levels and the right arrow is
## off on Expert; the design system's wrapping stepper loses to the GDD).
## Owner: ui-systems-dev.

const TouchTarget := preload("res://src/ui/touch_target.gd")

const EMPTY_TEXT: String = "No scores yet. Solve a puzzle to get on the board."

var app: AppService = null
## 0 is All levels; 1 to 5 are Beginner to Expert.
var level_index: int = 0
var stepper_value: Label = null
var prev_touch: Control = null
var next_touch: Control = null
var prev_button: Button = null
var next_button: Button = null
var list_scroll: ScrollContainer = null
var list_box: VBoxContainer = null
var empty_box: VBoxContainer = null
var empty_label: Label = null
var total_caption: Label = null
var total_value: Label = null
## One entry per shown row, best first: place (int), score (Label), stars
## (StarRow), detail (Label), daily (Control or null), medal (ScoresMedal or
## null), number (Label or null).
var rows: Array[Dictionary] = []
var _skin: GameSkin = null


## The text of a stepper value: "All levels" or a level's name.
static func value_text(index: int) -> String:
	return "All levels" if index <= 0 else Levels.name_of(index - 1)


## "0 hints", "1 hint", "2 hints".
static func hints_text(hints: int) -> String:
	return "%d hint" % hints if hints == 1 else "%d hints" % hints


## The second line of a row: "Hard, 22:30, 2 hints, 2 Dec 2026". An entry
## with no date has no date part.
static func detail_text(entry: ScoreEntry) -> String:
	var parts: Array[String] = [Levels.name_of(entry.level), UiKit.format_time(entry.seconds), hints_text(entry.hints)]
	var date_text: String = CalDate.label(entry.date)
	if date_text != "":
		parts.append(date_text)
	return ", ".join(parts)


func setup(new_app: AppService, skin: GameSkin) -> void:
	app = new_app
	_skin = skin
	add_theme_constant_override(&"separation", roundi(skin.space_s))
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(_stepper_row(skin))
	add_child(_list_card(skin))
	refresh()


## Moves the stepper by one value, stopping at both ends.
func step(delta: int) -> void:
	set_level_index(level_index + delta)


func set_level_index(index: int) -> void:
	level_index = clampi(index, 0, Levels.COUNT)
	refresh()


func refresh() -> void:
	if app == null or list_box == null:
		return
	UiKit.set_text(stepper_value, value_text(level_index))
	prev_button.disabled = level_index <= 0
	next_button.disabled = level_index >= Levels.COUNT
	var entries: Array[ScoreEntry] = app.scoreboard.top_overall() if level_index == 0 else app.scoreboard.top(level_index - 1)
	for child: Node in list_box.get_children():
		list_box.remove_child(child)
		child.free()
	rows.clear()
	for i: int in entries.size():
		if i > 0:
			list_box.add_child(_rule())
		list_box.add_child(_row(_skin, i + 1, entries[i]))
	list_scroll.visible = not entries.is_empty()
	empty_box.visible = entries.is_empty()
	UiKit.set_text(total_value, str(app.scoreboard.total_score()))


func _stepper_row(s: GameSkin) -> HBoxContainer:
	var row: HBoxContainer = UiKit.hbox(s.space_s)
	row.name = "Stepper"
	var back: TouchTarget = UiKit.icon_button(Icons.BACK)
	back.name = "Previous"
	back.button.pressed.connect(step.bind(-1))
	prev_touch = back
	prev_button = back.button
	row.add_child(back)
	var face: PanelContainer = UiKit.panel(ThemeFactory.CARD)
	face.name = "Value"
	face.custom_minimum_size.y = Layout.ICON_FACE
	face.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	face.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	stepper_value = UiKit.label(ThemeFactory.HEADING, value_text(0))
	stepper_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stepper_value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	face.add_child(stepper_value)
	row.add_child(face)
	var forward: TouchTarget = UiKit.icon_button(Icons.NEXT)
	forward.name = "Next"
	forward.button.pressed.connect(step.bind(1))
	next_touch = forward
	next_button = forward.button
	row.add_child(forward)
	return row


func _list_card(s: GameSkin) -> PanelContainer:
	var card: PanelContainer = UiKit.panel(ThemeFactory.CARD)
	card.name = "ListCard"
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var inside: VBoxContainer = UiKit.vbox(s.space_s)
	card.add_child(inside)
	var area: VBoxContainer = UiKit.vbox(0.0)
	area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inside.add_child(area)
	list_scroll = ScrollContainer.new()
	list_scroll.name = "List"
	list_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	list_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	area.add_child(list_scroll)
	list_box = UiKit.vbox(s.space_xs)
	list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_scroll.add_child(list_box)
	empty_box = UiKit.vbox(s.space_s)
	empty_box.name = "Empty"
	empty_box.alignment = BoxContainer.ALIGNMENT_CENTER
	empty_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var medal: IconView = IconView.new()
	medal.icon = Icons.MEDAL
	medal.theme_type_variation = ThemeFactory.BODY_MUTED
	medal.custom_minimum_size = Vector2(RecordsSizes.EMPTY_ICON, RecordsSizes.EMPTY_ICON)
	medal.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	empty_box.add_child(medal)
	empty_label = UiKit.label(ThemeFactory.BODY_MUTED, EMPTY_TEXT, true)
	empty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	empty_box.add_child(empty_label)
	area.add_child(empty_box)
	inside.add_child(_rule())
	var total: HBoxContainer = UiKit.hbox(s.space_s)
	total.name = "Total"
	total_caption = UiKit.label(ThemeFactory.CAPTION, "Total score")
	total_caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	total_caption.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	total.add_child(total_caption)
	total_value = UiKit.label(ThemeFactory.VALUE, "0")
	total_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	total.add_child(total_value)
	inside.add_child(total)
	return card


func _rule() -> HSeparator:
	var rule: HSeparator = HSeparator.new()
	rule.theme_type_variation = ThemeFactory.RULE
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rule


func _row(s: GameSkin, place: int, entry: ScoreEntry) -> HBoxContainer:
	var row: HBoxContainer = UiKit.hbox(s.space_s)
	row.name = "Row%d" % place
	var info: Dictionary = {"place": place, "medal": null, "number": null, "daily": null}
	var box: Control = Control.new()
	box.custom_minimum_size = Vector2(RecordsSizes.PLACE_BOX, RecordsSizes.PLACE_BOX)
	box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if place <= 3:
		var medal: ScoresMedal = ScoresMedal.new()
		medal.place = place
		medal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		box.add_child(medal)
		info["medal"] = medal
	else:
		var number: Label = UiKit.label(ThemeFactory.VALUE, str(place))
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		number.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		box.add_child(number)
		info["number"] = number
	row.add_child(box)
	var words: VBoxContainer = UiKit.vbox(0.0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(words)
	var top: HBoxContainer = UiKit.hbox(s.space_s)
	words.add_child(top)
	var score: Label = UiKit.label(ThemeFactory.VALUE, str(entry.score))
	score.name = "Score"
	top.add_child(score)
	info["score"] = score
	# The row's three small stars beside the score (GDD 32.5), then room, so the
	# score and the daily tag keep their places.
	var stars: StarRow = StarRow.new()
	stars.name = "Stars"
	stars.set_stars(Stars.for_result(entry.level, entry.seconds, entry.hints), false, false)
	stars.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(stars)
	info["stars"] = stars
	var spread: Control = Control.new()
	spread.name = "Spread"
	spread.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spread.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(spread)
	if entry.daily:
		var tag: HBoxContainer = UiKit.hbox(s.space_xs)
		tag.name = "DailyTag"
		tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var mark: IconView = IconView.new()
		mark.icon = Icons.CALENDAR
		mark.theme_type_variation = ThemeFactory.BODY_MUTED
		mark.custom_minimum_size = Vector2(s.space_m, s.space_m)
		mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		tag.add_child(mark)
		var tag_text: Label = UiKit.label(ThemeFactory.CAPTION, "Daily")
		tag_text.name = "DailyText"
		tag.add_child(tag_text)
		top.add_child(tag)
		info["daily"] = tag_text
	var detail: Label = UiKit.label(ThemeFactory.BODY_SMALL, detail_text(entry), true)
	detail.name = "Detail"
	words.add_child(detail)
	info["detail"] = detail
	rows.append(info)
	return row
