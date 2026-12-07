class_name PauseMenu
extends Control
## The pause menu (GDD 8 and 32.8, DESIGN_SYSTEM.md 7.8 and 12.12): a full
## screen PAGE overlay that covers everything, the board included. Centered in
## the safe area, top to bottom: PAUSED, the level sticker ("Daily Hard" for a
## daily puzzle, "Your own puzzle: Hard" for an own one) with the paused time
## beside it (no time when Show timer is off), "Mistakes: n of 3" with the
## three marks in a strict puzzle, the "Puzzle code" block with Copy (none for
## an own puzzle), then Resume, Settings, Menu and About, then the smaller Buy
## me a coffee button (GDD 15.7).
##
## Stacked at a short height the group gives way in three steps, each only
## while it does not fit (12.12): PAUSED steps from DISPLAY to TITLE, the gap
## above the buttons goes from 24 to 12, and the four buttons take 48 dp faces
## instead of 56. Side by side the first three take the left half and the
## buttons the right half; Buy me a coffee moves to the bottom of the left
## half, under the code block, as on the title screen.
## The play screen opens it and handles the buttons: About opens over the
## paused puzzle, and Buy me a coffee hands the support page to the browser;
## the puzzle stays paused for both.
## Owner: ui-systems-dev.

signal resume_pressed()
signal settings_pressed()
signal menu_pressed()
signal about_pressed()
signal coffee_pressed()

const OWN_LINE: String = "Your own puzzle: %s"
const MISTAKES_LINE: String = "Mistakes: %d of %d"

var time_label: Label = null
var level_box: CenterContainer = null
## The sticker and the time share a row (12.12).
var sticker_row: HBoxContainer = null
var title_label: Label = null
var mistakes_row: HBoxContainer = null
var mistakes_label: Label = null
var mistake_marks: MistakeMarks = null
var code_block: CodeBlock = null
var resume_button: Button = null
var settings_button: Button = null
var menu_button: Button = null
var about_button: Button = null
## The face of Buy me a coffee; coffee_touch is its 48 dp touch area.
var coffee_button: Button = null
var coffee_touch: Control = null
## PAUSED, the level and the time first, the buttons second: centered in one
## column when stacked, two halves side by side (DESIGN_SYSTEM.md 4.11).
var halves: HalvesBox = null
## The Copy button's service. The play screen sets it.
var app: AppService = null
## How many shrink steps the stacked group has taken now, 0 to 3 (12.12).
var shrink_step: int = 0

var _column: ScreenColumn = null
var _skin: GameSkin = null
var _open: bool = false
var _session: GameSession = null
var _show_timer: bool = true
var _buttons: Array[Button] = []
var _info: VBoxContainer = null
var _second: VBoxContainer = null
var _side: bool = false
var _own_label: Label = null
var _own_full_width: float = 0.0


func setup(skin: GameSkin) -> void:
	_skin = skin
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var page: Panel = Panel.new()
	page.theme_type_variation = ThemeFactory.PAGE
	page.mouse_filter = Control.MOUSE_FILTER_STOP
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(page)
	_column = ScreenColumn.new()
	_column.margin = skin.page_margin
	_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_column)
	halves = HalvesBox.new()
	halves.name = "Halves"
	halves.skin = skin
	halves.stacked_mode = HalvesBox.Stacked.CENTER
	halves.stacked_gap = skin.space_xl
	halves.side_gap = skin.space_xl
	_column.add_child(halves)
	_info = UiKit.vbox(skin.space_s)
	_info.name = "Info"
	_info.alignment = BoxContainer.ALIGNMENT_CENTER
	halves.add_child(_info)
	title_label = UiKit.label(ThemeFactory.DISPLAY, "Paused")
	title_label.name = "Title"
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_info.add_child(title_label)
	sticker_row = UiKit.hbox(PlaySizes.PAUSE_TIME_GAP)
	sticker_row.name = "StickerRow"
	sticker_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_info.add_child(sticker_row)
	level_box = CenterContainer.new()
	level_box.name = "LevelBox"
	level_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sticker_row.add_child(level_box)
	time_label = UiKit.label(ThemeFactory.VALUE, "")
	time_label.name = "Time"
	time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	time_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sticker_row.add_child(time_label)

	mistakes_row = UiKit.hbox(skin.space_s)
	mistakes_row.name = "MistakesRow"
	mistakes_row.alignment = BoxContainer.ALIGNMENT_CENTER
	mistakes_row.custom_minimum_size.y = PlaySizes.MISTAKES_ROW_H
	mistakes_label = UiKit.label(ThemeFactory.BODY, "")
	mistakes_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	mistakes_row.add_child(mistakes_label)
	mistake_marks = MistakeMarks.new()
	mistake_marks.name = "Marks"
	mistake_marks.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mistakes_row.add_child(mistake_marks)
	mistakes_row.visible = false
	_info.add_child(mistakes_row)

	code_block = CodeBlock.new()
	code_block.setup(skin, true)
	code_block.visible = false
	_info.add_child(code_block)

	var buttons: VBoxContainer = UiKit.vbox(skin.space_m)
	buttons.name = "Buttons"
	_second = UiKit.vbox(0.0)
	_second.name = "Second"
	_second.alignment = BoxContainer.ALIGNMENT_CENTER
	halves.add_child(_second)
	_second.add_child(UiKit.with_shadow_room(buttons, skin))
	resume_button = UiKit.button(ThemeFactory.BUTTON_PRIMARY, "Resume", Layout.BUTTON_TALL, Icons.PLAY)
	resume_button.name = "Resume"
	resume_button.pressed.connect(_emit_if_open.bind(resume_pressed))
	buttons.add_child(resume_button)
	settings_button = UiKit.button(ThemeFactory.BUTTON_SECONDARY, "Settings", Layout.BUTTON_TALL, Icons.SETTINGS)
	settings_button.name = "Settings"
	settings_button.pressed.connect(_emit_if_open.bind(settings_pressed))
	buttons.add_child(settings_button)
	menu_button = UiKit.button(ThemeFactory.BUTTON_SECONDARY, "Menu", Layout.BUTTON_TALL)
	menu_button.name = "Menu"
	menu_button.pressed.connect(_emit_if_open.bind(menu_pressed))
	buttons.add_child(menu_button)
	about_button = UiKit.button(ThemeFactory.BUTTON_SECONDARY, "About", Layout.BUTTON_TALL)
	about_button.name = "About"
	about_button.pressed.connect(_emit_if_open.bind(about_pressed))
	buttons.add_child(about_button)
	_buttons = [resume_button, settings_button, menu_button, about_button]
	var coffee: UiKit.TouchTarget = UiKit.coffee_button()
	coffee_touch = coffee
	coffee_button = coffee.button
	coffee_button.pressed.connect(_emit_if_open.bind(coffee_pressed))
	_second.add_child(coffee)
	halves.arranged.connect(_on_arranged)
	halves.resized.connect(fit_steps)
	visible = false


## Shows the level and the paused time of session. show_timer is the Show timer
## setting: off, the time is not shown (GDD 26).
func show_for(session: GameSession, show_timer: bool = true) -> void:
	_session = session
	_show_timer = show_timer
	_put_time(false)
	for child: Node in level_box.get_children():
		level_box.remove_child(child)
		child.queue_free()
	_own_label = null
	if session.is_own():
		level_box.add_child(own_sticker(session, _skin))
		_own_label = UiKit.sticker_label(level_box.get_child(0) as Control)
		_own_full_width = _text_width(ThemeFactory.STICKER_LABEL, _own_label.text) + 1.0
	else:
		level_box.add_child(level_sticker(session, _skin))
	time_label.text = UiKit.format_time(session.elapsed_seconds())
	time_label.visible = show_timer
	mistakes_row.visible = session.strict
	UiKit.set_text(mistakes_label, MISTAKES_LINE % [session.mistakes, GameSession.MAX_MISTAKES])
	mistake_marks.set_count(session.mistakes, false)
	# The code of an own puzzle is "": no block (GDD 32.8).
	var code: String = PuzzleCode.encode(session.puzzle_id)
	code_block.visible = code != ""
	code_block.show_code(code, app, _copy_sentence)
	_open = true
	visible = true
	mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED
	fit_steps()
	if is_inside_tree():
		modulate.a = 0.0
		var tween: Tween = create_tween()
		tween.tween_property(self, ^"modulate:a", 1.0, Motion.PAUSE_IN).set_trans(Motion.trans(&"PAUSE_IN")).set_ease(Motion.ease_of(&"PAUSE_IN"))


## Show timer changed while the menu is open (GDD 26): applies at once.
func set_show_timer(on: bool) -> void:
	_show_timer = on
	time_label.visible = on
	fit_steps()


## The sentence Copy puts on the clipboard (GDD 28.2).
func _copy_sentence() -> String:
	if _session == null:
		return ""
	var code: String = PuzzleCode.encode(_session.puzzle_id)
	if code == "":
		return ""
	return ShareText.pause(Levels.name_of(_session.level), code)


## The level sticker of session (GDD 21.5 and 27.4, DESIGN_SYSTEM.md 11.7 and
## 12.9), on the play screen's band. An ordinary puzzle: the green sticker with
## the level alone. A daily puzzle: the pink sticker with a calendar icon and
## "Daily " and the level, for example "Daily Hard". An own puzzle: the green
## sticker with a pencil and "Own Hard" ("Own Beyond"). Its label is the only
## Label in it; for an ordinary puzzle UiKit.sticker_label finds it too.
static func level_sticker(session: GameSession, skin: GameSkin) -> Control:
	if session.is_own():
		var own: Control = UiKit.sticker(ThemeFactory.STICKER, ThemeFactory.STICKER_LABEL, "Own %s" % Levels.grade_tag(session.level), skin.sticker_tilt)
		_put_icon_before_label(own, Icons.MODE_PLACE, ThemeFactory.STICKER_LABEL, skin)
		return own
	var level_name: String = Levels.name_of(session.level)
	if session.daily_date == "":
		return UiKit.sticker(ThemeFactory.STICKER, ThemeFactory.STICKER_LABEL, level_name, skin.sticker_tilt)
	var sticker: Control = UiKit.sticker(ThemeFactory.CELEBRATE_STICKER, ThemeFactory.CELEBRATE_STICKER_LABEL, "Daily %s" % level_name, skin.sticker_tilt)
	_put_icon_before_label(sticker, Icons.CALENDAR, ThemeFactory.CELEBRATE_STICKER_LABEL, skin)
	return sticker


## The pause menu's sticker for an own puzzle: "Your own puzzle: Hard" in the
## ordinary sticker's place. Its label wraps to two lines when it must.
static func own_sticker(session: GameSession, skin: GameSkin) -> Control:
	var sticker: Control = UiKit.sticker(ThemeFactory.STICKER, ThemeFactory.STICKER_LABEL, OWN_LINE % session.level_label(), skin.sticker_tilt)
	var label: Label = UiKit.sticker_label(sticker)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return sticker


## Replaces the sticker's lone label with an icon and the label side by side.
static func _put_icon_before_label(sticker: Control, icon_id: StringName, label_variation: StringName, skin: GameSkin) -> void:
	var face: PanelContainer = sticker.get_node(^"Face") as PanelContainer
	var label: Label = face.get_child(0) as Label
	face.remove_child(label)
	var inside: HBoxContainer = UiKit.hbox(skin.space_xs)
	face.add_child(inside)
	var icon: IconView = IconView.new()
	icon.icon = icon_id
	icon.theme_type_variation = label_variation
	icon.custom_minimum_size = Vector2(UiSizes.DAILY_ICON, UiSizes.DAILY_ICON)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	inside.add_child(icon)
	inside.add_child(label)


func is_open() -> bool:
	return _open


## Closes at once: is_open() is false and the buttons stop answering. The
## fade only follows (Motion PAUSE_OUT), over the board already showing.
func close() -> void:
	if not _open:
		return
	_open = false
	# Taps go straight through to the board while it fades.
	mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	if not is_inside_tree():
		visible = false
		return
	var tween: Tween = create_tween()
	tween.tween_property(self, ^"modulate:a", 0.0, Motion.PAUSE_OUT).set_trans(Motion.trans(&"PAUSE_OUT")).set_ease(Motion.ease_of(&"PAUSE_OUT"))
	tween.tween_callback(func() -> void:
		if not _open:
			visible = false
			modulate.a = 1.0)


## Buy me a coffee goes to the bottom of the left half side by side, else to
## the end of the second part.
func _on_arranged(side: bool) -> void:
	_side = side
	var target: Node = halves.get_child(0) if side else halves.get_child(1)
	if coffee_touch.get_parent() != target:
		coffee_touch.get_parent().remove_child(coffee_touch)
		target.add_child(coffee_touch)
	fit_steps()


## The three shrink steps of 12.12, stacked only, each while the group does not
## fit the height it has. Side by side PAUSED is always TITLE and nothing else
## changes: the left half has room.
func fit_steps() -> void:
	_fit_own_sticker()
	var steps: int = 0
	if _side:
		_apply_steps(1)
		return
	_apply_steps(0)
	if halves.size.y <= 0.0:
		return
	while steps < 3 and _needed_height() > halves.size.y + 0.01:
		steps += 1
		_apply_steps(steps)


func _apply_steps(steps: int) -> void:
	shrink_step = steps
	var variation: StringName = ThemeFactory.TITLE if steps >= 1 else ThemeFactory.DISPLAY
	if title_label.theme_type_variation != variation:
		title_label.theme_type_variation = variation
		UiKit.set_text(title_label, "Paused")
	halves.stacked_gap = _skin.space_m if steps >= 2 else _skin.space_xl
	var face: float = PlaySizes.PAUSE_BUTTON_SMALL if steps >= 3 else Layout.BUTTON_TALL
	for button: Button in _buttons:
		button.custom_minimum_size.y = face


func _needed_height() -> float:
	return _info.get_combined_minimum_size().y + halves.stacked_gap + _second.get_combined_minimum_size().y


## The own sticker's label is as wide as its text, but at most the room the row
## leaves beside the time (the sticker's own chrome is 36 dp, tilt included), so
## it wraps to a second line when it must (12.12).
func _fit_own_sticker() -> void:
	if _own_label == null or halves.size.x <= 0.0:
		return
	# The width the group is given, not the width it has (which grows to fit).
	var allotted: float = (halves.size.x - halves.side_gap) * 0.5 if _side else halves.size.x
	var alone: float = allotted - 36.0
	var room: float = alone
	if time_label.visible:
		room -= PlaySizes.PAUSE_TIME_GAP + time_label.get_combined_minimum_size().x
	# One line is the rule for every ordinary grade. When the sticker fits
	# alone but not beside the time, the time goes under it; only a sticker
	# too long even alone ("Beyond Expert") wraps (12.12).
	var time_under: bool = time_label.visible and _own_full_width > room and _own_full_width <= alone
	_put_time(time_under)
	if time_under or not time_label.visible:
		room = alone
	var width: float = minf(_own_full_width, maxf(room, 1.0))
	if not is_equal_approx(_own_label.custom_minimum_size.x, width):
		_own_label.custom_minimum_size.x = width


## The time beside the sticker (the usual place) or under it.
func _put_time(under: bool) -> void:
	var target: Control = _info if under else sticker_row
	if time_label.get_parent() == target:
		return
	time_label.get_parent().remove_child(time_label)
	target.add_child(time_label)
	if under:
		_info.move_child(time_label, sticker_row.get_index() + 1)


## The width of text on one line in the role a label variation uses, in dp.
static func _text_width(variation: StringName, text: String) -> float:
	var role: StringName = ThemeFactory.VARIATION_ROLES[variation]
	return ThemeFactory.role_font(role).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, ThemeFactory.role_size(role)).x


func _emit_if_open(sig: Signal) -> void:
	if _open:
		sig.emit()
