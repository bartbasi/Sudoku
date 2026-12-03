class_name DailyLayout
extends Container
## Places the Daily screen's parts by the width of the window's content box
## (DESIGN_SYSTEM.md 11.5). Children, in order: the title row, the one column
## scroll, the left column scroll, the right column scroll and the wrong date
## message.
##
## Narrow (content under DailySizes.WIDE_FROM): the title row, then the one
## column scroll, at most Layout.COLUMN_MAX wide and centered. Wide: the title
## row, then the left and right column scrolls side by side, Layout.SIDE_GAP
## apart, centered as a group, each scrolling on its own. While the message
## shows it takes the place of all the scrolls.
## Owner: ui-systems-dev.

## Emitted when the arrangement switches, before the children are placed.
signal arranged(wide: bool)

var skin: GameSkin = null
## The wrong date message; set by the screen. While it is visible the scrolls hide.
var message: Control = null
var _wide: bool = false


## Where everything goes in a content box.
class Plan extends RefCounted:
	var wide: bool = false
	var title: Rect2 = Rect2()
	var one: Rect2 = Rect2()
	var left: Rect2 = Rect2()
	var right: Rect2 = Rect2()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func is_wide() -> bool:
	return _wide


## True for a content box this wide.
static func wide_for(content_width: float) -> bool:
	return content_width >= DailySizes.WIDE_FROM


## The placement for content (the safe area inside the page margin), a title
## row of title_h and a gap under it.
static func plan(content: Rect2, title_h: float, gap: float) -> Plan:
	var out: Plan = Plan.new()
	out.wide = wide_for(content.size.x)
	var top: float = content.position.y + title_h + gap
	var body_h: float = maxf(0.0, content.end.y - top)
	if not out.wide:
		var width: float = minf(content.size.x, Layout.COLUMN_MAX)
		var x: float = content.position.x + (content.size.x - width) * 0.5
		out.title = Rect2(x, content.position.y, width, title_h)
		out.one = Rect2(x, top, width, body_h)
		return out
	var left_w: float = clampf(content.size.x - Layout.SIDE_GAP - DailySizes.RIGHT_MIN, DailySizes.LEFT_MIN, DailySizes.LEFT_MAX)
	var right_w: float = minf(content.size.x - Layout.SIDE_GAP - left_w, Layout.COLUMN_MAX)
	var group: float = left_w + Layout.SIDE_GAP + right_w
	var start: float = content.position.x + (content.size.x - group) * 0.5
	out.title = Rect2(start, content.position.y, group, title_h)
	out.left = Rect2(start, top, left_w, body_h)
	out.right = Rect2(start + left_w + Layout.SIDE_GAP, top, right_w, body_h)
	return out


func _notification(what: int) -> void:
	if what == NOTIFICATION_SORT_CHILDREN:
		_sort()


func _sort() -> void:
	if get_child_count() < 5 or skin == null:
		return
	var content: Rect2 = UiKit.safe_rect_local(self).grow(-skin.page_margin)
	content.size = content.size.max(Vector2.ZERO)
	var title: Control = get_child(0) as Control
	var laid: Plan = plan(content, title.get_combined_minimum_size().y, skin.space_s)
	if laid.wide != _wide:
		_wide = laid.wide
		arranged.emit(_wide)
	var shown: bool = message == null or not message.visible
	var one: Control = get_child(1) as Control
	var left: Control = get_child(2) as Control
	var right: Control = get_child(3) as Control
	one.visible = shown and not _wide
	left.visible = shown and _wide
	right.visible = shown and _wide
	fit_child_in_rect(title, laid.title)
	if _wide:
		fit_child_in_rect(left, laid.left)
		fit_child_in_rect(right, laid.right)
		fit_child_in_rect(get_child(4) as Control, Rect2(laid.title.position.x, laid.left.position.y, laid.title.size.x, laid.left.size.y))
	else:
		fit_child_in_rect(one, laid.one)
		fit_child_in_rect(get_child(4) as Control, laid.one)


func _get_minimum_size() -> Vector2:
	return Vector2.ZERO
