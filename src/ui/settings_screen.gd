extends UiScreen
## Settings (GDD 4.5, 4.6, 5.2, 13.2, 14, 15.7, 21.6, 25.1, 26 and 32.8,
## DESIGN_SYSTEM.md 7.11, 11.10 and 12.12): Sound, Show candidates, Light
## candidates, Auto Cross, Strict mode and Show timer with their one line each
## (Sound has none), the skin picker (the five built in skins, two
## columns), Reset Stats with its confirmation, then About
## and, last, the smaller Buy me a coffee button. Opens from the main menu
## and from the pause menu; Back returns to where it came from. About opens
## over this screen and Back there comes back here. Buy me a coffee hands
## the support page to the phone's web browser (App.open_support_page).
## Both do nothing while a puzzle is being made.
## Owner: ui-systems-dev.

const SHOW_CANDIDATES_LINE: String = "Shows the candidate ring in empty cells. Off, every tap places a digit. Your marks stay."
const AUTO_CROSS_LINE: String = "Crosses out ring digits the board rules out. Your marks stay."
const LIGHT_CANDIDATES_LINE: String = "Draws the candidate ring in light grey, so the big digits stand out. Your marks stay."
const STRICT_MODE_LINE: String = "A wrong digit is a mistake, and the third mistake ends the puzzle. Applies to puzzles you start from now on."
const SHOW_TIMER_LINE: String = "Shows the running time while you play. Off, it still counts for your score."
const RESET_TEXT: String = "Reset all stats and scores? This cannot be undone."

var sound_switch: CheckButton = null
var show_candidates_switch: CheckButton = null
var faint_candidates_switch: CheckButton = null
var auto_cross_switch: CheckButton = null
var strict_mode_switch: CheckButton = null
var show_timer_switch: CheckButton = null
var skin_buttons: Dictionary[StringName, Button] = {}
var reset_button: Button = null
var about_button: Button = null
## The face of Buy me a coffee; coffee_touch is its 48 dp touch area.
var coffee_button: Button = null
var coffee_touch: Control = null
var confirm: ConfirmDialog = null


func build() -> void:
	var s: GameSkin = skin()
	var stack: VBoxContainer = UiKit.vbox(s.space_s)
	column.add_child(stack)
	stack.add_child(UiKit.title_row("Settings", s.space_s, _on_back_pressed))
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stack.add_child(scroll)
	var rows: VBoxContainer = UiKit.vbox(s.space_m)
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(rows)

	var sound_card: PanelContainer = _row_card()
	sound_card.name = "Sound"
	rows.add_child(sound_card)
	sound_switch = _switch("Sound")
	sound_switch.toggled.connect(func(on: bool) -> void: app.set_sound(on))
	sound_card.add_child(sound_switch)

	var show_card: PanelContainer = _row_card()
	show_card.name = "ShowCandidates"
	rows.add_child(show_card)
	var show_box: VBoxContainer = UiKit.vbox(0.0)
	show_card.add_child(show_box)
	show_candidates_switch = _switch("Show candidates")
	show_candidates_switch.toggled.connect(func(on: bool) -> void: app.set_show_candidates(on))
	show_box.add_child(show_candidates_switch)
	show_box.add_child(UiKit.label(ThemeFactory.BODY_MUTED, SHOW_CANDIDATES_LINE, true))

	var faint_card: PanelContainer = _row_card()
	faint_card.name = "LightCandidates"
	rows.add_child(faint_card)
	var faint_box: VBoxContainer = UiKit.vbox(0.0)
	faint_card.add_child(faint_box)
	faint_candidates_switch = _switch("Light candidates")
	faint_candidates_switch.toggled.connect(func(on: bool) -> void: app.set_faint_candidates(on))
	faint_box.add_child(faint_candidates_switch)
	faint_box.add_child(UiKit.label(ThemeFactory.BODY_MUTED, LIGHT_CANDIDATES_LINE, true))

	var auto_card: PanelContainer = _row_card()
	auto_card.name = "AutoCross"
	rows.add_child(auto_card)
	var auto_box: VBoxContainer = UiKit.vbox(0.0)
	auto_card.add_child(auto_box)
	auto_cross_switch = _switch("Auto Cross")
	auto_cross_switch.toggled.connect(func(on: bool) -> void: app.set_auto_cross(on))
	auto_box.add_child(auto_cross_switch)
	auto_box.add_child(UiKit.label(ThemeFactory.BODY_MUTED, AUTO_CROSS_LINE, true))

	var strict_card: PanelContainer = _row_card()
	strict_card.name = "StrictMode"
	rows.add_child(strict_card)
	var strict_box: VBoxContainer = UiKit.vbox(0.0)
	strict_card.add_child(strict_box)
	strict_mode_switch = _switch("Strict mode")
	strict_mode_switch.toggled.connect(func(on: bool) -> void: app.set_strict_mode(on))
	strict_box.add_child(strict_mode_switch)
	strict_box.add_child(UiKit.label(ThemeFactory.BODY_MUTED, STRICT_MODE_LINE, true))

	var timer_card: PanelContainer = _row_card()
	timer_card.name = "ShowTimer"
	rows.add_child(timer_card)
	var timer_box: VBoxContainer = UiKit.vbox(0.0)
	timer_card.add_child(timer_box)
	show_timer_switch = _switch("Show timer")
	show_timer_switch.toggled.connect(func(on: bool) -> void: app.set_show_timer(on))
	timer_box.add_child(show_timer_switch)
	timer_box.add_child(UiKit.label(ThemeFactory.BODY_MUTED, SHOW_TIMER_LINE, true))

	rows.add_child(UiKit.label(ThemeFactory.CAPTION, "Skin"))
	# Five cards in two columns at every width: Light and Dark, Mint and Grape,
	# Ocean alone at the left (DESIGN_SYSTEM.md 11.10).
	var options: GridContainer = GridContainer.new()
	options.columns = 2
	options.add_theme_constant_override(&"h_separation", roundi(s.space_s))
	options.add_theme_constant_override(&"v_separation", roundi(s.space_m))
	options.mouse_filter = Control.MOUSE_FILTER_IGNORE
	options.name = "Skins"
	rows.add_child(options)
	var group: ButtonGroup = ButtonGroup.new()
	for id: StringName in Settings.SKIN_IDS:
		var option: Button = _skin_option(s, id, group)
		options.add_child(option)
		skin_buttons[id] = option

	var spacer: Control = Control.new()
	spacer.custom_minimum_size.y = s.space_xl - s.space_m
	rows.add_child(spacer)
	reset_button = UiKit.button(ThemeFactory.BUTTON_SECONDARY, "Reset stats", Layout.BUTTON_TALL)
	reset_button.name = "ResetStats"
	reset_button.pressed.connect(_on_reset_pressed)
	rows.add_child(reset_button)
	about_button = UiKit.button(ThemeFactory.BUTTON_SECONDARY, "About", Layout.BUTTON_TALL)
	about_button.name = "About"
	about_button.pressed.connect(_on_about)
	# About with its shadow room, then Buy me a coffee right under it with no
	# gap: 8 dp between the faces (the shadow room and the touch margin), as
	# on the title screen. Buy me a coffee ends the list.
	var end_block: VBoxContainer = UiKit.with_shadow_room(about_button, s)
	end_block.name = "End"
	rows.add_child(end_block)
	var coffee: UiKit.TouchTarget = UiKit.coffee_button()
	coffee_touch = coffee
	coffee_button = coffee.button
	coffee_button.pressed.connect(_on_coffee)
	end_block.add_child(coffee)

	confirm = ConfirmDialog.new()
	confirm.name = "Confirm"
	confirm.setup(s, RESET_TEXT, "Cancel", "Reset", ThemeFactory.BUTTON_DANGER)
	confirm.confirmed.connect(func() -> void: app.reset_stats())
	add_child(confirm)
	refresh()
	if app != null:
		app.settings_changed.connect(refresh)


func handle_back() -> bool:
	if confirm.is_open():
		confirm.cancel()
		return true
	return false


func on_shown() -> void:
	refresh()


## Shows the settings as they are, without sending any change back.
func refresh() -> void:
	if app == null:
		return
	sound_switch.set_pressed_no_signal(app.settings.sound)
	show_candidates_switch.set_pressed_no_signal(app.settings.show_candidates)
	faint_candidates_switch.set_pressed_no_signal(app.settings.faint_candidates)
	auto_cross_switch.set_pressed_no_signal(app.settings.auto_cross)
	strict_mode_switch.set_pressed_no_signal(app.settings.strict_mode)
	show_timer_switch.set_pressed_no_signal(app.settings.show_timer)
	for id: StringName in skin_buttons:
		skin_buttons[id].set_pressed_no_signal(id == app.settings.skin_id)


func _on_about() -> void:
	if app != null and not app.is_generating():
		app.goto(AppService.ABOUT)


func _on_coffee() -> void:
	if app != null and not app.is_generating():
		app.open_support_page()


func _on_reset_pressed() -> void:
	confirm.show_dialog()


func _row_card() -> PanelContainer:
	var card: PanelContainer = UiKit.panel(ThemeFactory.CARD)
	card.custom_minimum_size.y = UiSizes.ROW
	return card


## A row name in heading style with the switch at the right. The switch
## draws its own ON or OFF caption (ThemeFactory SWITCH).
func _switch(text: String) -> CheckButton:
	var node: CheckButton = CheckButton.new()
	node.theme_type_variation = ThemeFactory.SWITCH
	node.text = ThemeFactory.display_text(ThemeFactory.HEADING, text)
	node.focus_mode = Control.FOCUS_NONE
	node.name = text.replace(" ", "")
	return node


func _skin_option(s: GameSkin, id: StringName, group: ButtonGroup) -> Button:
	var option: Button = Button.new()
	option.theme_type_variation = ThemeFactory.SKIN_OPTION
	option.toggle_mode = true
	option.button_group = group
	option.focus_mode = Control.FOCUS_NONE
	option.custom_minimum_size.y = UiSizes.SKIN_OPTION_H
	option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	option.name = String(id)
	var own: GameSkin = app.builtin_skin(id) if app != null else load("res://src/skins/%s.tres" % id) as GameSkin
	# The preview takes the card's height less the name, so it is as large as
	# the 120 dp card allows, and sits in the middle of the card.
	var inside: VBoxContainer = UiKit.vbox(s.space_xs)
	inside.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var pad: float = s.space_s + s.outline_w
	inside.offset_left = pad
	inside.offset_top = pad
	inside.offset_right = -pad
	inside.offset_bottom = -pad
	option.add_child(inside)
	var preview: SkinPreview = SkinPreview.new()
	preview.skin = own
	preview.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	inside.add_child(preview)
	inside.add_child(UiKit.label(ThemeFactory.HEADING, own.display_name if own != null else String(id)))
	option.pressed.connect(func() -> void:
		Motion.press(option)
		app.set_skin(id))
	return option
