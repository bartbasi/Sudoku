extends UiScreen
## The own puzzle entry screen (GDD 27.2, 27.3, 27.8 and 32.3, DESIGN_SYSTEM.md
## 12.9). The title row with Back, the help line, the board and pad of an
## PlayArea (with its note strip) driven by an EntryController, the check message under the board
## (at the top of the right column side by side), Start under Erase in the
## pad's right column, and the note under it all.
##
## The typed digits live in app.own_entry on every change, so Back, the main
## menu and a visit to another screen keep them until the app closes (GDD 27.2)
## and a puzzle that starts from them clears them (App does that). Start runs
## the checks on the worker thread; the first one that fails shows its message
## until the next tap or edit. A puzzle that passes starts at once, or asks
## first when another puzzle is in progress: Keep playing, Back and a tap
## outside change nothing.
##
## The area fills the window and the screen scrolls under it, so the note is
## reached by scrolling when it does not fit (DESIGN_SYSTEM.md 12.9). The
## scroll bar stays hidden: a bar would take width from the 304 dp column the
## pad needs at 320 dp.
## Owner: ui-systems-dev.

const TITLE: String = "Your own puzzle"
const HELP: String = "Tap a cell, then a digit. Erase clears a cell."
const NOTE: String = "Your own puzzles are for fun. They give no points, stars or scores, because you can type in any digits."
const START_TEXT: String = "Start"
const QUESTION: String = "Start your own puzzle?"
const TOO_FEW_TEXT: String = "A puzzle needs at least 17 digits. You have %d."
## The fifth message of GDD 27.3, also for a status the entry cannot cause.
const TOO_LONG_TEXT: String = "This puzzle is too hard to check. Check your digits, or add more."
## The messages of GDD 27.3 by CustomPuzzle status. TOO_FEW is built by message_for().
const OWN_MESSAGES: Dictionary[int, String] = {
	CustomPuzzle.CONFLICT: "Two equal digits share a row, column or box. Fix the marked cells.",
	CustomPuzzle.NO_SOLUTION: "This puzzle has no solution. Check your digits.",
	CustomPuzzle.MANY_SOLUTIONS: "This puzzle has more than one solution. Add more digits.",
	CustomPuzzle.TOO_LONG: TOO_LONG_TEXT,
	CustomPuzzle.BAD_INPUT: TOO_LONG_TEXT,
}

var host: EntryHost = null
var scroll: ScrollContainer = null
var content: Control = null
var area: PlayArea = null
var entry: EntryController = null
var title_row: HBoxContainer = null
var help_label: Label = null
var message: MessageLine = null
var start_button: Button = null
var note_label: Label = null
var confirm: ConfirmDialog = null

var _content_height: float = -1.0


## What a check that failed says: the five messages of GDD 27.3, with the
## screen's own digit count for TOO_FEW.
static func message_for(status: int, digits: int) -> String:
	if status == CustomPuzzle.TOO_FEW:
		return TOO_FEW_TEXT % digits
	if OWN_MESSAGES.has(status):
		return OWN_MESSAGES[status]
	return TOO_LONG_TEXT


func build() -> void:
	var s: GameSkin = skin()
	host = EntryHost.new()
	host.name = "Host"
	host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.sorted.connect(_layout)
	add_child(host)
	scroll = ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	host.add_child(scroll)
	content = Control.new()
	content.name = "Content"
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(content)

	area = PlayArea.new()
	area.name = "EntryArea"
	area.skin = s
	area.note_height = MenuSizes.MESSAGE_H
	content.add_child(area)
	entry = EntryController.new()
	entry.name = "Entry"
	area.setup_entry(entry)
	if app != null and app.own_entry.size() == Sudoku.CELLS:
		entry.set_givens(app.own_entry)
	entry.changed.connect(_on_changed)
	area.view.cell_pressed.connect(_on_tap)
	area.pad.digit_pressed.connect(_on_tap)
	area.pad.erase_pressed.connect(_on_tap)
	area.area_laid_out.connect(_place)

	title_row = UiKit.title_row(TITLE, s.space_s, _on_back_pressed)
	title_row.name = "TitleRow"
	content.add_child(title_row)
	help_label = UiKit.label(ThemeFactory.BODY_SMALL, HELP, true)
	help_label.name = "Help"
	content.add_child(help_label)
	message = MessageLine.new()
	message.name = "Message"
	content.add_child(message)
	start_button = UiKit.button(ThemeFactory.BUTTON_PRIMARY, START_TEXT, 0.0)
	start_button.name = "Start"
	start_button.pressed.connect(start)
	content.add_child(start_button)
	note_label = UiKit.label(ThemeFactory.BODY_MUTED, NOTE, true)
	note_label.name = "Note"
	content.add_child(note_label)

	confirm = ConfirmDialog.new()
	confirm.name = "Confirm"
	confirm.setup(s, "", "Keep playing", "Start new", ThemeFactory.BUTTON_DANGER)
	confirm.confirmed.connect(_on_start_new)
	add_child(confirm)
	if app != null:
		app.own_checked.connect(_on_checked)


func _exit_tree() -> void:
	if app != null and app.own_checked.is_connected(_on_checked):
		app.own_checked.disconnect(_on_checked)


## A dialog closes first; Back then returns to level select, and the digits
## stay in app.own_entry.
func handle_back() -> bool:
	if confirm != null and confirm.is_open():
		confirm.cancel()
		return true
	return false


func relayout() -> void:
	host.queue_sort()


## Start: runs the checks. Nothing happens while a puzzle is being made or
## checked.
func start() -> void:
	if app == null or app.is_generating():
		return
	message.clear()
	app.start_own(entry.givens())


func _on_checked(status: int, _conflict_cells: PackedInt32Array) -> void:
	if status != CustomPuzzle.OK:
		message.show_text(message_for(status, entry.digit_count()))
		return
	message.clear()
	if app.has_puzzle_in_progress():
		UiKit.set_text(confirm.body, app.in_progress_text(QUESTION))
		confirm.show_dialog()
	else:
		app.start_checked_own()


func _on_start_new() -> void:
	app.abandon_puzzle()
	app.start_checked_own()


## A digit was typed or erased: keep it for a visit elsewhere.
func _on_changed() -> void:
	message.clear()
	if app != null:
		app.own_entry = entry.givens()


## A tap on a cell or a key takes the message away.
func _on_tap(_value: int = 0) -> void:
	message.clear()


# Layout -----------------------------------------------------------------------------

## The area fills the window. The note takes the strip under the pad when that
## costs the board nothing (a tall window: nothing scrolls, DESIGN_SYSTEM.md
## 12.9); else it sits under the area, in the scroll. The help line's height sets
## the header, so the area is laid out again after it.
func _layout() -> void:
	if area == null:
		return
	var s: GameSkin = skin()
	var width: float = scroll.size.x
	var view_h: float = scroll.size.y
	area.position = Vector2.ZERO
	area.size = Vector2(width, view_h)
	area.footer_height = 0.0
	var column_w: float = area.header_rect().size.x
	help_label.size = Vector2(maxf(1.0, column_w), help_label.size.y)
	var help_h: float = help_label.get_combined_minimum_size().y
	area.header_height = Layout.HEADER_ROW + s.space_xs + help_h + s.space_xs
	note_label.size = Vector2(maxf(1.0, column_w), note_label.size.y)
	var note_h: float = note_label.get_combined_minimum_size().y
	note_label.size = Vector2(maxf(1.0, column_w), note_h)
	# Try the strip: it stays when the board and the arrangement do not change.
	var board_before: float = area.view.size.x
	var arrangement_before: int = area.arrangement()
	area.footer_height = note_h + s.space_xs
	var fits: bool = area.arrangement() == arrangement_before and area.view.size.x >= board_before - 0.5 		and arrangement_before == Layout.Arrangement.STACKED
	if not fits:
		area.footer_height = 0.0
	_place()
	var total: float = view_h
	if fits:
		note_label.position = Vector2(area.header_rect().position.x, area.footer_rect().position.y + s.space_xs)
	else:
		note_label.position = Vector2(area.header_rect().position.x, view_h)
		total = view_h + note_h + s.page_margin
	if not is_equal_approx(total, _content_height):
		_content_height = total
		content.custom_minimum_size = Vector2(0.0, total)


## Puts the title row, the help line, the message and Start on the rects of the
## area. Runs after every layout of the area.
func _place() -> void:
	if area == null or start_button == null:
		return
	var s: GameSkin = skin()
	var header: Rect2 = area.header_rect()
	title_row.position = header.position
	title_row.size = Vector2(header.size.x, Layout.HEADER_ROW)
	var help_h: float = help_label.get_combined_minimum_size().y
	help_label.position = header.position + Vector2(0.0, Layout.HEADER_ROW + s.space_xs)
	help_label.size = Vector2(header.size.x, help_h)
	var strip: Rect2 = area.note_rect()
	message.position = strip.position
	message.size = strip.size
	var face: Rect2 = area.pad.control_rect_global(NumberPad.START)
	var local: Rect2 = content.get_global_transform().affine_inverse() * face
	start_button.position = local.position
	start_button.size = local.size


## Fits its child to the safe rect of the window and says so, so the screen can
## lay out under it (the way ScreenColumn re-sorts when the window changes).
class EntryHost extends Container:
	signal sorted()

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _notification(what: int) -> void:
		if what == NOTIFICATION_SORT_CHILDREN:
			var safe: Rect2 = UiKit.safe_rect_local(self)
			for child: Node in get_children():
				var control: Control = child as Control
				if control != null:
					fit_child_in_rect(control, safe)
			sorted.emit()
		elif what == NOTIFICATION_RESIZED or what == NOTIFICATION_ENTER_TREE:
			queue_sort()

	func _get_minimum_size() -> Vector2:
		return Vector2.ZERO
