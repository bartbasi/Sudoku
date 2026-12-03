class_name RecordsLayout
extends Container
## Places the Scores screen's three parts by the window's arrangement
## (DESIGN_SYSTEM.md 11.3 and 4.11). Children, in order: the title row, the
## tabs (a BoxContainer) and the bodies holder.
##
## Stacked: the title row, the tab row, then the body, one under the other.
## Side by side: the title row across the top; under it the tabs as a rail of
## RecordsSizes.RAIL_W at the left and the body at the right.
## Owner: ui-systems-dev.

## Emitted when the arrangement switches, before it lays out.
signal arranged(side: bool)

var skin: GameSkin = null
var _side: bool = false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func is_side() -> bool:
	return _side


func _notification(what: int) -> void:
	if what != NOTIFICATION_SORT_CHILDREN or get_child_count() < 3 or skin == null:
		return
	var title: Control = get_child(0) as Control
	var tabs: Control = get_child(1) as Control
	var body: Control = get_child(2) as Control
	var side: bool = UiKit.arrangement_of(self, skin) == Layout.Arrangement.SIDE
	if side != _side:
		_side = side
		arranged.emit(side)
	var gap: float = skin.space_s
	var title_h: float = title.get_combined_minimum_size().y
	fit_child_in_rect(title, Rect2(0.0, 0.0, size.x, title_h))
	var top: float = title_h + gap
	if _side:
		var rail: float = minf(RecordsSizes.RAIL_W, size.x * 0.5)
		fit_child_in_rect(tabs, Rect2(0.0, top, rail, maxf(0.0, size.y - top)))
		var left: float = rail + Layout.SIDE_GAP
		fit_child_in_rect(body, Rect2(left, top, maxf(0.0, size.x - left), maxf(0.0, size.y - top)))
	else:
		var tabs_h: float = tabs.get_combined_minimum_size().y
		fit_child_in_rect(tabs, Rect2(0.0, top, size.x, tabs_h))
		var below: float = top + tabs_h + gap
		fit_child_in_rect(body, Rect2(0.0, below, size.x, maxf(0.0, size.y - below)))


func _get_minimum_size() -> Vector2:
	return Vector2.ZERO
