extends UiScreen
## The Puzzle over screen (GDD 25.4, 25.5 and 32.3, DESIGN_SYSTEM.md 12.7): a
## calm, centered group on the page: the three filled mistake marks at their
## large size, "Puzzle over", the line "You made three mistakes. This puzzle is
## over.", then Try again (the same puzzle from the start, no dialog) and New
## puzzle (level select). No starburst, confetti, sticker or Buy me a coffee.
## Back opens the main menu. The play screen opens it, not App.
## Side by side the marks, the title and the line are the left half and the two
## buttons the right half.
## Owner: ui-systems-dev.

const TITLE: String = "Puzzle over"
const LINE: String = "You made three mistakes. This puzzle is over."

var halves: HalvesBox = null
var marks: MistakeMarks = null
var title_label: Label = null
var line_label: Label = null
var try_button: Button = null
var new_button: Button = null


func build() -> void:
	var s: GameSkin = skin()
	halves = HalvesBox.new()
	halves.name = "Halves"
	halves.skin = s
	halves.stacked_mode = HalvesBox.Stacked.CENTER
	halves.stacked_gap = s.space_xl
	halves.side_gap = s.space_xl
	column.add_child(halves)

	var message: VBoxContainer = UiKit.vbox(s.space_s)
	message.name = "Message"
	message.alignment = BoxContainer.ALIGNMENT_CENTER
	halves.add_child(message)
	var marks_box: CenterContainer = CenterContainer.new()
	marks_box.name = "MarksBox"
	marks_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	message.add_child(marks_box)
	marks = MistakeMarks.new()
	marks.name = "Marks"
	marks.large = true
	marks_box.add_child(marks)
	marks.set_count(GameSession.MAX_MISTAKES, false)
	# 24 dp between the marks and the title (the group's own 8 is added to).
	var gap: Control = Control.new()
	gap.custom_minimum_size.y = s.space_xl - s.space_s
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	message.add_child(gap)
	title_label = UiKit.label(ThemeFactory.TITLE, TITLE)
	title_label.name = "Title"
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.add_child(title_label)
	line_label = UiKit.label(ThemeFactory.BODY, LINE, true)
	line_label.name = "Line"
	line_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.add_child(line_label)

	var buttons: VBoxContainer = UiKit.vbox(s.space_m)
	buttons.name = "Buttons"
	try_button = UiKit.button(ThemeFactory.BUTTON_PRIMARY, "Try again", Layout.BUTTON_TALL)
	try_button.name = "TryAgain"
	try_button.pressed.connect(_on_try_again)
	buttons.add_child(try_button)
	new_button = UiKit.button(ThemeFactory.BUTTON_SECONDARY, "New puzzle", Layout.BUTTON_TALL)
	new_button.name = "NewPuzzle"
	new_button.pressed.connect(_on_new_puzzle)
	buttons.add_child(new_button)
	var second: VBoxContainer = UiKit.vbox(0.0)
	second.name = "Second"
	second.alignment = BoxContainer.ALIGNMENT_CENTER
	second.add_child(UiKit.with_shadow_room(buttons, s))
	halves.add_child(second)


## Try again: the same puzzle, fresh, no dialog (GDD 25.5). App ignores it while
## a puzzle is being made, and when there is no puzzle to repeat.
func _on_try_again() -> void:
	if app != null:
		app.retry_puzzle()


func _on_new_puzzle() -> void:
	if app != null and not app.is_generating():
		app.goto(AppService.LEVEL_SELECT)


## Back opens the main menu (GDD 25.5).
func handle_back() -> bool:
	if app != null:
		app.goto(AppService.MAIN_MENU)
	return true
