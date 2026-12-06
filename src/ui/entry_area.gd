class_name EntryArea
extends PlayArea
## The play area of the own puzzle entry screen (GDD 27.2, DESIGN_SYSTEM.md
## 12.9): PlayArea's layout with a message strip that sits under the board when
## stacked and at the top of the right column, over the pad, when side by side.
##
## PlayArea has a band above the board, not below it. Stacked, this class gives
## the band the strip's height (the message and the gap above it), lets PlayArea
## lay out as usual, then moves the board up into the band, so the strip is left
## between the board and the pad. Side by side the band already is where the
## message goes. Nothing else of PlayArea changes.
## Owner: ui-systems-dev.

## Emitted after every layout, so the screen can put its own controls on the
## rects of the area (the title, the message, Start).
signal laid_out()

## The message strip's height (two lines of BODY_SMALL).
var message_height: float = MenuSizes.MESSAGE_H

var _message: Rect2 = Rect2()


## Where the message goes, in this control's coordinates.
func message_rect() -> Rect2:
	return _message


func _layout() -> void:
	var current: GameSkin = Support.skin_for(self, skin)
	if current == null or view == null:
		super._layout()
		return
	var side: bool = Layout.arrangement(_layout_box(current), current) == Layout.Arrangement.SIDE
	_band_height = message_height if side else message_height + current.space_s
	super._layout()
	if side:
		_message = _band
	else:
		var band: Rect2 = _band
		view.position.y -= band.size.y
		_message = Rect2(band.position.x, view.position.y + view.size.y + current.space_s, band.size.x, message_height)
	laid_out.emit()
