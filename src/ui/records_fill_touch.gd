class_name RecordsFillTouch
extends Container
## A touch area of at least Layout.TOUCH_MIN tall around a button face that
## fills its width and is only `face` tall (DESIGN_SYSTEM.md 4.4 and 11.3:
## the tab faces are 40 dp in a 48 dp area). A tap on the area around the face
## counts as a tap on the button. Used by the Scores tabs.
## Owner: ui-systems-dev.

var button: Button = null
var face: float = Layout.ICON_FACE


func set_button(new_button: Button, face_height: float = Layout.ICON_FACE) -> void:
	button = new_button
	face = face_height
	button.custom_minimum_size.y = 0.0
	add_child(button)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _get_minimum_size() -> Vector2:
	var inner: Vector2 = button.get_combined_minimum_size() if button != null else Vector2.ZERO
	return Vector2(inner.x, maxf(Layout.TOUCH_MIN, face))


func _notification(what: int) -> void:
	if what == NOTIFICATION_SORT_CHILDREN and button != null:
		var high: float = maxf(face, button.get_combined_minimum_size().y)
		fit_child_in_rect(button, Rect2(0.0, (size.y - high) * 0.5, size.x, high))


func _gui_input(event: InputEvent) -> void:
	var mouse: InputEventMouseButton = event as InputEventMouseButton
	if mouse == null or mouse.button_index != MOUSE_BUTTON_LEFT or mouse.pressed:
		return
	if button == null or button.disabled or not button.visible:
		return
	if Rect2(Vector2.ZERO, size).has_point(mouse.position):
		accept_event()
		button.pressed.emit()
