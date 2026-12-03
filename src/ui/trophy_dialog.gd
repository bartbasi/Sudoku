class_name TrophyDialog
extends Container
## The trophy detail (DESIGN_SYSTEM.md 11.3): a DIALOG card over a scrim with
## the badge large, the title, the description and "Earned 2 Dec 2026" (or
## "Not earned yet"), and a Close button. In a content box under 400 dp tall
## the badge sits at the left and the words at the right. Back, Close and a
## tap on the scrim close it. At most UiSizes.DIALOG_MAX_W wide, at least
## space_l from the safe area's sides, never taller than the content box.
## Owner: ui-systems-dev.

signal closed()

const NOT_EARNED_TEXT: String = "Not earned yet"

var scrim: Panel = null
var card: PanelContainer = null
var badge: BadgeView = null
var title_label: Label = null
var description_label: Label = null
## The "Earned ..." or "Not earned yet" line. Hidden for an earned trophy
## that has no date.
var date_label: Label = null
var close_button: Button = null
var trophy_id: StringName = &""

var _skin: GameSkin = null
var _layout: BoxContainer = null
var _words: VBoxContainer = null
var _side: bool = false


func setup(skin: GameSkin) -> void:
	_skin = skin
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	scrim = Panel.new()
	scrim.theme_type_variation = ThemeFactory.SCRIM
	scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	scrim.gui_input.connect(_on_scrim_input)
	add_child(scrim)
	card = UiKit.panel(ThemeFactory.DIALOG)
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(card)
	var stack: VBoxContainer = UiKit.vbox(skin.space_m)
	card.add_child(stack)
	_layout = BoxContainer.new()
	_layout.vertical = true
	_layout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layout.add_theme_constant_override(&"separation", roundi(skin.space_s))
	stack.add_child(_layout)
	badge = BadgeView.new()
	badge.name = "Badge"
	badge.skin = skin
	badge.custom_minimum_size = Vector2(RecordsSizes.BADGE_BIG + skin.shadow_offset, RecordsSizes.BADGE_BIG + skin.shadow_offset)
	badge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	badge.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_layout.add_child(badge)
	_words = UiKit.vbox(skin.space_xs)
	_words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_layout.add_child(_words)
	title_label = UiKit.label(ThemeFactory.HEADING, "", true)
	title_label.name = "Title"
	_words.add_child(title_label)
	description_label = UiKit.label(ThemeFactory.BODY, "", true)
	description_label.name = "Description"
	_words.add_child(description_label)
	date_label = UiKit.label(ThemeFactory.CAPTION, "", true)
	date_label.name = "Date"
	_words.add_child(date_label)
	close_button = UiKit.button(ThemeFactory.BUTTON_SECONDARY, "Close", UiSizes.BUTTON_DIALOG)
	close_button.name = "Close"
	close_button.pressed.connect(close)
	stack.add_child(close_button)
	_align(false)
	visible = false


## Shows the detail of a trophy. earned_date is "" for an earned trophy with
## no date.
func show_trophy(id: StringName, earned: bool, earned_date: String) -> void:
	trophy_id = id
	badge.trophy_id = id
	badge.earned = earned
	UiKit.set_text(title_label, Trophies.title_of(id))
	UiKit.set_text(description_label, Trophies.description_of(id))
	if not earned:
		UiKit.set_text(date_label, NOT_EARNED_TEXT)
		date_label.visible = true
	else:
		var label: String = CalDate.label(earned_date)
		UiKit.set_text(date_label, "Earned " + label)
		date_label.visible = label != ""
	visible = true
	queue_sort()
	Motion.appear(scrim)
	Motion.appear(card)


func is_open() -> bool:
	return visible


func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


func _on_scrim_input(event: InputEvent) -> void:
	var mouse: InputEventMouseButton = event as InputEventMouseButton
	if mouse != null and mouse.button_index == MOUSE_BUTTON_LEFT and not mouse.pressed:
		close()


## Stacked: badge over the words, centered. Side: badge at the left, words at
## the right.
func _align(side: bool) -> void:
	_side = side
	_layout.vertical = not side
	var align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT if side else HORIZONTAL_ALIGNMENT_CENTER
	for label: Label in [title_label, description_label, date_label]:
		label.horizontal_alignment = align


func _notification(what: int) -> void:
	if what != NOTIFICATION_SORT_CHILDREN or card == null:
		return
	fit_child_in_rect(scrim, Rect2(Vector2.ZERO, size))
	var safe: Rect2 = UiKit.safe_rect_local(self)
	var content_h: float = maxf(0.0, safe.size.y - 2.0 * _skin.page_margin)
	var side: bool = content_h < RecordsSizes.DIALOG_SIDE_BELOW_H
	if side != _side:
		_align(side)
	var width: float = maxf(0.0, minf(UiSizes.DIALOG_MAX_W, safe.size.x - 2.0 * _skin.space_l))
	var wanted: float = _height_for(width)
	var height: float = minf(wanted, content_h)
	var at: Vector2 = safe.position + (safe.size - Vector2(width, height)) * 0.5
	fit_child_in_rect(card, Rect2(at, Vector2(width, height)))


## The card's height at this width: what its content needs. Wrapped text
## measures at the width it will get.
func _height_for(width: float) -> float:
	var inner: float = width - card.get_theme_stylebox(&"panel").get_minimum_size().x
	var text_w: float = inner
	if _side:
		text_w = inner - _layout.get_theme_constant(&"separation") - badge.custom_minimum_size.x
	text_w = maxf(1.0, text_w)
	var text_h: float = 0.0
	var shown: int = 0
	for label: Label in [title_label, description_label, date_label]:
		if not label.visible:
			continue
		label.size.x = text_w
		text_h += label.get_combined_minimum_size().y
		shown += 1
	text_h += float(maxi(shown - 1, 0)) * float(_words.get_theme_constant(&"separation"))
	var top: float = maxf(text_h, badge.custom_minimum_size.y) if _side else badge.custom_minimum_size.y + float(_layout.get_theme_constant(&"separation")) + text_h
	var stack_gap: float = float(card.get_child(0).get_theme_constant(&"separation"))
	return card.get_theme_stylebox(&"panel").get_minimum_size().y + top + stack_gap + close_button.get_combined_minimum_size().y
