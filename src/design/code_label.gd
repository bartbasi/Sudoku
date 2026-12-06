class_name CodeLabel extends Control
## A puzzle code shown big (DESIGN_SYSTEM.md 12.8): the two groups of four
## letters and digits in the code role (26 dp, capitals), with the hyphen drawn as
## a 10 by 4 dp rounded bar in text_muted, 7 dp each side, so the code reads as
## two chunks. It always stays on one line: when the text is wider than the
## control it steps the size down 2 dp at a time, to 18 dp at the least, and
## never wraps. It never takes input.
## Owner: ui-motion-artist.

const MAX_SIZE: int = 26
const MIN_SIZE: int = 18
const STEP: int = 2
const BAR_W: float = 10.0
const BAR_H: float = 4.0
const BAR_GAP: float = 7.0
## Characters before the hyphen.
const GROUP: int = 4
## Height of a capital as a share of the text size.
const CAP_HEIGHT: float = 0.72

var _first: String = ""
var _second: String = ""

## Overrides the Skins autoload when set.
var skin: GameSkin = null:
	set(value):
		skin = value
		queue_redraw()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = Vector2(0.0, float(MAX_SIZE))


func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED:
		queue_redraw()
	elif what == NOTIFICATION_RESIZED:
		queue_redraw()


## Shows code: letters and digits in capitals, spaces and hyphens ignored; the first
## four characters are the first group and the rest the second.
func set_code(code: String) -> void:
	var clean: String = code.replace("-", "").replace(" ", "").to_upper()
	_first = clean.substr(0, GROUP)
	_second = clean.substr(GROUP)
	queue_redraw()


## The code as shown, with a hyphen between the groups ("" for none).
func code() -> String:
	if _second.is_empty():
		return _first
	return _first + "-" + _second


## The text size this label draws at now, dp: the largest of 26, 24 ... 18 that fits its width.
func fitted_size() -> int:
	return fit_size(_first, _second, size.x)


## The skin this label draws with: its own, else the Skins autoload's.
func current_skin() -> GameSkin:
	if skin != null:
		return skin
	return Badges.skin_of(self)


## The width the code needs at this text size: both groups, and the bar with its
## two gaps when there is a second group.
static func code_width(first: String, second: String, text_size: int) -> float:
	var font: Font = ThemeFactory.role_font(ThemeFactory.ROLE_CODE)
	var width: float = font.get_string_size(first, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size).x
	if not second.is_empty():
		width += 2.0 * BAR_GAP + BAR_W + font.get_string_size(second, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size).x
	return width


## The largest size of 26, 24 ... 18 dp at which the two groups fit width; 18 when none does.
static func fit_size(first: String, second: String, width: float) -> int:
	var text_size: int = MAX_SIZE
	while text_size > MIN_SIZE and code_width(first, second, text_size) > width:
		text_size -= STEP
	return text_size


func _draw() -> void:
	draw_to(get_canvas_item())


## Draws the code onto a canvas item RID (what _draw does; a test calls it too).
func draw_to(item: RID) -> void:
	var used: GameSkin = current_skin()
	if used == null or _first.is_empty():
		return
	var font: Font = ThemeFactory.role_font(ThemeFactory.ROLE_CODE)
	var text_size: int = fit_size(_first, _second, size.x)
	var total: float = code_width(_first, _second, text_size)
	var x: float = (size.x - total) * 0.5
	var height: float = font.get_height(text_size)
	var baseline: float = (size.y - height) * 0.5 + font.get_ascent(text_size)
	font.draw_string(item, Vector2(x, baseline), _first, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size, used.text)
	if _second.is_empty():
		return
	x += font.get_string_size(_first, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size).x + BAR_GAP
	var bar: StyleBoxFlat = StyleBoxFlat.new()
	bar.bg_color = used.text_muted
	bar.set_corner_radius_all(roundi(BAR_H * 0.5))
	bar.anti_aliasing = true
	# The bar sits at the middle of the capitals, not of the line box.
	bar.draw(item, Rect2(x, baseline - CAP_HEIGHT * float(text_size) * 0.5 - BAR_H * 0.5, BAR_W, BAR_H))
	x += BAR_W + BAR_GAP
	font.draw_string(item, Vector2(x, baseline), _second, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size, used.text)
