extends UiScreen
## Level select (GDD 15.2 and 32.2, DESIGN_SYSTEM.md 7.3, 7.4 and 12.8): five
## levels, all open, then two quieter rows, "Your own puzzle" and "Enter a
## code", that open their own screens. With a puzzle in progress, choosing a
## level asks first; Start new abandons the old puzzle and starts the new one,
## Keep playing (also Back and a tap outside) changes nothing and returns to
## the puzzle, as GDD 15.2 says for a level row. The list scrolls when it must.
## Owner: ui-systems-dev.

const QUESTION: String = "Start a new %s puzzle?"

var level_buttons: Array[Button] = []
## The two quiet rows under the levels (GDD 32.2).
var own_button: Button = null
var code_button: Button = null
var confirm: ConfirmDialog = null
var _chosen: int = -1


func build() -> void:
	var s: GameSkin = skin()
	var stack: VBoxContainer = UiKit.vbox(s.space_s)
	column.add_child(stack)
	stack.add_child(UiKit.title_row("New puzzle", s.space_s, _on_back_pressed))
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.add_child(scroll)
	var rows: VBoxContainer = UiKit.vbox(s.space_m)
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(rows)
	for level: int in Levels.COUNT:
		var row: Button = _level_row(s, level)
		rows.add_child(row)
		level_buttons.append(row)
	# 16 dp after the last level (the rows' 12 and 4 more), then the two quiet rows.
	var quiet_room: MarginContainer = MarginContainer.new()
	quiet_room.name = "QuietRows"
	quiet_room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	quiet_room.add_theme_constant_override(&"margin_top", maxi(0, roundi(MenuSizes.QUIET_GAP - s.space_m)))
	var quiet: VBoxContainer = UiKit.vbox(s.space_s)
	quiet_room.add_child(quiet)
	own_button = _quiet_row(s, "Your own puzzle", AppService.OWN_ENTRY)
	own_button.name = "YourOwnPuzzle"
	quiet.add_child(own_button)
	code_button = _quiet_row(s, "Enter a code", AppService.CODE)
	code_button.name = "EnterACode"
	quiet.add_child(code_button)
	rows.add_child(quiet_room)
	var shadow_room: Control = Control.new()
	shadow_room.custom_minimum_size.y = s.shadow_offset
	rows.add_child(shadow_room)

	confirm = ConfirmDialog.new()
	confirm.name = "Confirm"
	confirm.setup(s, "", "Keep playing", "Start new", ThemeFactory.BUTTON_DANGER)
	confirm.confirmed.connect(_on_start_new)
	confirm.cancelled.connect(_on_keep_playing)
	add_child(confirm)


func handle_back() -> bool:
	if confirm.is_open():
		confirm.cancel()
		return true
	return false


## A level was chosen: start it, or ask first when a puzzle is in progress.
func choose(level: int) -> void:
	if app.is_generating():
		return
	if not app.has_puzzle_in_progress():
		app.start_new_puzzle(level)
		return
	_chosen = level
	UiKit.set_text(confirm.body, app.in_progress_text(QUESTION % Levels.name_of(level)))
	confirm.show_dialog()


func _on_start_new() -> void:
	var level: int = _chosen
	_chosen = -1
	app.abandon_puzzle()
	app.start_new_puzzle(level)


## Keep playing, Back and a tap outside return to the puzzle in progress,
## unchanged (GDD 15.2).
func _on_keep_playing() -> void:
	_chosen = -1
	if app.has_puzzle_in_progress():
		app.goto(AppService.PLAY)


## A quiet row (DESIGN_SYSTEM.md 12.8): a secondary button 48 dp tall, the
## label at the left and an arrow at the right end, opening screen. Nothing
## happens while a puzzle is being made.
func _quiet_row(s: GameSkin, text: String, screen: StringName) -> Button:
	var row: Button = UiKit.button(ThemeFactory.BUTTON_SECONDARY, text, MenuSizes.QUIET_ROW_H)
	row.alignment = HORIZONTAL_ALIGNMENT_LEFT
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var arrow: IconView = IconView.new()
	arrow.name = "Arrow"
	arrow.icon = Icons.NEXT
	arrow.theme_type_variation = ThemeFactory.BUTTON_SECONDARY
	arrow.anchor_left = 1.0
	arrow.anchor_right = 1.0
	arrow.anchor_top = 0.5
	arrow.anchor_bottom = 0.5
	var inset: float = s.space_m + s.outline_w
	arrow.offset_left = -(inset + MenuSizes.QUIET_ICON)
	arrow.offset_right = -inset
	arrow.offset_top = -MenuSizes.QUIET_ICON * 0.5
	arrow.offset_bottom = MenuSizes.QUIET_ICON * 0.5
	row.add_child(arrow)
	row.pressed.connect(_open.bind(screen))
	return row


func _open(screen: StringName) -> void:
	if app != null and not app.is_generating():
		app.goto(screen)


func _level_row(s: GameSkin, level: int) -> Button:
	var row: Button = UiKit.button(ThemeFactory.LIST_BUTTON, "", UiSizes.ROW)
	row.name = Levels.name_of(level)
	var content: HBoxContainer = UiKit.hbox(s.space_m)
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content.offset_left = s.space_m + s.outline_w
	content.offset_right = -(s.space_m + s.outline_w)
	row.add_child(content)
	var words: VBoxContainer = UiKit.vbox(0.0)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_child(words)
	words.add_child(UiKit.label(ThemeFactory.HEADING, Levels.name_of(level)))
	words.add_child(UiKit.label(ThemeFactory.CAPTION, "%d points" % Scoring.points(level)))
	var pips: LevelPips = LevelPips.new()
	pips.level = level
	pips.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(pips)
	row.pressed.connect(choose.bind(level))
	return row
