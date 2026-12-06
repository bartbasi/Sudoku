class_name RecordsLayout
extends Container
## Places the Scores screen's parts by the window's arrangement
## (DESIGN_SYSTEM.md 11.3, 12.5 and 4.11). Children, in order: the title row,
## the tabs (a BoxContainer), the bodies holder and, from version 1.2, the
## rank strip (a RankStrip, optional).
##
## Stacked: the title row, the rank strip, the tab row, then the body, one
## under the other. Side by side: the title row across the top with the strip
## at its right end (right aligned, in the row's 48 dp); under it the tabs as
## a rail of RecordsSizes.RAIL_W at the left and the body at the right.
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
	var strip: RankStrip = get_child(3) as RankStrip if get_child_count() > 3 else null
	var gap: float = skin.space_s
	var title_h: float = title.get_combined_minimum_size().y
	fit_child_in_rect(title, Rect2(0.0, 0.0, size.x, title_h))
	var top: float = title_h + gap
	if strip != null and _side:
		# The strip sits in the title row, right aligned, and the title row
		# takes only the width its own parts need.
		var title_w: float = minf(size.x, title.get_combined_minimum_size().x)
		fit_child_in_rect(title, Rect2(0.0, 0.0, title_w, title_h))
		var room: float = maxf(0.0, size.x - title_w - skin.space_l)
		var strip_w: float = minf(room, strip.natural_width())
		var strip_h: float = strip.height_for(strip_w)
		fit_child_in_rect(strip, Rect2(size.x - strip_w, 0.0, strip_w, strip_h))
	elif strip != null:
		var strip_h: float = strip.height_for(size.x)
		fit_child_in_rect(strip, Rect2(0.0, top, size.x, strip_h))
		top += strip_h + gap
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
