class_name CopyButton
extends Button
## The Copy button of the completion screen and the pause menu (GDD 28.2,
## DESIGN_SYSTEM.md 12.8): "Copy", then "Copied" with a check for
## Motion.COPIED_HOLD after a tap, then "Copy" again. It is one button of one
## size. The face flips with Motion.copy_flip and swaps to BUTTON_COPIED at the
## middle of the flip; a tap while it reads Copied copies again and restarts
## the hold with no flip. It does nothing while its text source gives "".
## The text goes to app.copy_text; nothing is ever read back.
## Owner: ui-systems-dev.

signal copied(text: String)

const COPY_LABEL: String = "Copy"
const COPIED_LABEL: String = "Copied"

## Gives the sentence to copy, at the moment of the tap ("" for nothing).
var text_source: Callable = Callable()
var app: AppService = null

var _is_copied: bool = false
var _timer: Timer = null


func _init() -> void:
	theme_type_variation = ThemeFactory.BUTTON_SECONDARY
	custom_minimum_size = Vector2(PlaySizes.COPY_W, PlaySizes.COPY_H)
	focus_mode = Control.FOCUS_NONE
	name = "Copy"
	_show_copy()
	pressed.connect(press_copy)


func _ready() -> void:
	_timer = Timer.new()
	_timer.one_shot = true
	_timer.wait_time = Motion.COPIED_HOLD
	_timer.timeout.connect(finish_hold)
	add_child(_timer)


## True while the button reads Copied.
func is_copied() -> bool:
	return _is_copied


## What a tap does. Nothing while there is nothing to copy.
func press_copy() -> void:
	var sentence: String = text_source.call() as String if text_source.is_valid() else ""
	if sentence == "":
		return
	if app != null:
		app.copy_text(sentence)
	copied.emit(sentence)
	if _is_copied:
		# Copied again: the two seconds start over, with no flip.
		_start_hold()
		return
	_is_copied = true
	_flip(_show_copied)
	_start_hold()


## The hold is over: back to Copy. A timer calls it; tests may too.
func finish_hold() -> void:
	if not _is_copied:
		return
	_is_copied = false
	if _timer != null:
		_timer.stop()
	_flip(_show_copy)


func _start_hold() -> void:
	if _timer != null and is_inside_tree():
		_timer.start(Motion.COPIED_HOLD)


## Runs swap at the middle of the flip, or at once outside the tree.
func _flip(swap: Callable) -> void:
	if is_inside_tree():
		Motion.copy_flip(self, swap)
	else:
		swap.call()


func _show_copy() -> void:
	theme_type_variation = ThemeFactory.BUTTON_SECONDARY
	text = ThemeFactory.display_text(ThemeFactory.BUTTON_SECONDARY, COPY_LABEL)
	icon = null


func _show_copied() -> void:
	theme_type_variation = ThemeFactory.BUTTON_COPIED
	text = ThemeFactory.display_text(ThemeFactory.BUTTON_COPIED, COPIED_LABEL)
	icon = Icons.texture(Icons.CHECK, Icons.SIZE_BUTTON)
