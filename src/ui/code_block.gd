class_name CodeBlock
extends VBoxContainer
## The puzzle code block of the completion screen and the pause menu
## (GDD 28.2, DESIGN_SYSTEM.md 12.8): the caption "Puzzle code", a plate with
## the code in the code role, and the Copy button. The completion screen's
## block is a column with the line "A friend can play this same puzzle: New
## puzzle, Enter a code." between the plate and a full width Copy button. The
## pause menu's compact block puts the plate and the button in one row and has
## no line. The plate is not a button; Copy is the only control.
## Owner: ui-systems-dev.

const CAPTION_TEXT: String = "Puzzle code"
const FRIEND_LINE: String = "A friend can play this same puzzle: New puzzle, Enter a code."

var caption: Label = null
var plate: PanelContainer = null
var code_label: CodeLabel = null
var friend_line: Label = null
var copy_button: CopyButton = null
var compact: bool = false


## compact: the plate and Copy share a row and there is no line (pause menu).
func setup(skin: GameSkin, p_compact: bool) -> void:
	compact = p_compact
	name = "CodeBlock"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override(&"separation", roundi(skin.space_xs))
	caption = UiKit.label(ThemeFactory.CAPTION, CAPTION_TEXT)
	caption.name = "Caption"
	add_child(caption)
	plate = UiKit.panel(ThemeFactory.CODE_PLATE)
	plate.name = "Plate"
	plate.custom_minimum_size.y = PlaySizes.CODE_PLATE_H
	plate.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	code_label = CodeLabel.new()
	code_label.name = "Code"
	code_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	plate.add_child(code_label)
	copy_button = CopyButton.new()
	if compact:
		# The plate shares its row with Copy, so it gives up 4 dp of padding on each
		# side (space_s instead of 12): the widest code at its smallest size then
		# still fits the 304 dp column, and a typical one the smallest half.
		plate.ready.connect(func() -> void:
			var box: StyleBox = plate.get_theme_stylebox(&"panel").duplicate() as StyleBox
			box.content_margin_left = skin.space_s
			box.content_margin_right = skin.space_s
			plate.add_theme_stylebox_override(&"panel", box))
		var row: HBoxContainer = UiKit.hbox(skin.space_s)
		row.name = "Row"
		add_child(row)
		row.add_child(plate)
		row.add_child(copy_button)
		return
	add_child(plate)
	friend_line = UiKit.label(ThemeFactory.BODY_MUTED, FRIEND_LINE, true)
	friend_line.name = "FriendLine"
	add_child(friend_line)
	copy_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(UiKit.with_shadow_room(copy_button, skin))


## Shows code and makes it the text of the block's Copy button through source,
## which gives the sentence to copy.
func show_code(code: String, app: AppService, source: Callable) -> void:
	code_label.set_code(code)
	copy_button.app = app
	copy_button.text_source = source
