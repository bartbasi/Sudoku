class_name MessageLine
extends Control
## A check message (DESIGN_SYSTEM.md 12.8 and 12.9): a bar in conflict_mark and
## the text in BODY_SMALL, two lines tall always, so the controls under it never
## move. With no text it draws nothing and keeps its height. Not tappable. The
## entry screen and the code screen show their messages in one.
## Owner: ui-systems-dev.

var label: Label = null


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size.y = MenuSizes.MESSAGE_H
	label = UiKit.label(ThemeFactory.BODY_SMALL, "", true)
	label.name = "Text"
	label.visible = false
	add_child(label)


func show_text(text: String) -> void:
	UiKit.set_text(label, text)
	label.visible = text != ""
	_place()
	queue_redraw()


func clear() -> void:
	show_text("")


## The text on show, "" for none.
func text() -> String:
	return label.text if label.visible else ""


func is_showing() -> bool:
	return label.visible


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_place()
	elif what == NOTIFICATION_THEME_CHANGED:
		queue_redraw()


func _place() -> void:
	var s: GameSkin = UiKit.skin_of(self)
	var left: float = MenuSizes.MESSAGE_BAR_W + s.space_s
	label.position = Vector2(left, 0.0)
	label.size = Vector2(maxf(1.0, size.x - left), size.y)


func _draw() -> void:
	if not label.visible:
		return
	draw_rect(Rect2(0.0, 0.0, MenuSizes.MESSAGE_BAR_W, size.y), UiKit.skin_of(self).conflict_mark)
