class_name ScoresMedal
extends Control
## The medal of a Top 10 row (places 1 to 3), drawn in code by
## Badges.draw_medal in the skin's colors (DESIGN_SYSTEM.md 11.4).
## Owner: ui-systems-dev.

var place: int = 1:
	set(value):
		place = value
		queue_redraw()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _get_minimum_size() -> Vector2:
	return Vector2(RecordsSizes.PLACE_BOX, RecordsSizes.PLACE_BOX)


func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED:
		queue_redraw()


func _draw() -> void:
	Badges.draw_medal(self, place, Rect2(Vector2.ZERO, size), UiKit.skin_of(self))
