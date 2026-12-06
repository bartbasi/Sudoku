class_name BadgeView extends Control
## Draws one trophy badge (Badges.draw) over its square rect with the current
## skin. Earned badges are in color, the rest show the locked look. Redraws
## when the theme changes, which is when the skin changes. It never takes
## input: wrap it in a button for taps.
##
## The skin comes from the Skins autoload; set skin to draw with another (a
## test or a capture).
## Owner: ui-motion-artist.

@export var trophy_id: StringName = &"":
	set(value):
		trophy_id = value
		queue_redraw()

@export var earned: bool = false:
	set(value):
		earned = value
		queue_redraw()

## 0 to 9 shows that rank's emblem (Badges.draw_rank, 12.5) instead of a trophy
## badge; -1 (the default) shows the trophy_id badge.
@export var rank_index: int = -1:
	set(value):
		rank_index = value
		queue_redraw()

## Overrides the Skins autoload when set.
var skin: GameSkin = null:
	set(value):
		skin = value
		queue_redraw()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE


func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED:
		queue_redraw()


func _draw() -> void:
	var used: GameSkin = current_skin()
	if used == null:
		return
	if rank_index >= 0:
		Badges.draw_rank(self, rank_index, Rect2(Vector2.ZERO, size), used)
		return
	Badges.draw(self, trophy_id, Rect2(Vector2.ZERO, size), used, earned)


## The skin this view draws with now: its own, else the autoload's.
func current_skin() -> GameSkin:
	if skin != null:
		return skin
	return Badges.skin_of(self)
