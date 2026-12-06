class_name MistakeMarks extends Control
## The three lives of a strict puzzle (DESIGN_SYSTEM.md 12.3, 12.7): three marks
## in a row, filled from the left one per mistake. An empty mark is a ring in
## the outline color; a filled mark is a solid disc in mistake_mark with an X in
## mistake_mark_ink, so the two differ by shape and not by color alone. The
## control never takes input.
##
## Normal size: 16 dp marks 4 dp apart, 56 by 16 dp (the play screen's band).
## Large: 28 dp marks 8 dp apart, 100 by 28 dp (the Puzzle over screen).
##
## set_count(n, animate) shows n filled marks (held to 0 to 3). With animate
## true each mark that becomes filled turns from ring to disc over
## Motion.MISTAKE_FILL: the disc scales 0.4 to 1.15 to 1 with its X. A count
## that goes down shows at once.
## Owner: ui-motion-artist.

const COUNT: int = 3
const SIDE: float = 16.0
const GAP: float = 4.0
const LARGE_SIDE: float = 28.0
const LARGE_GAP: float = 8.0
## Ring width and the X's arm length and stroke at the 16 dp size, dp. They scale with the mark.
const RING_W: float = 2.0
const X_ARM: float = 3.5
const X_W: float = 2.2
## A filling disc starts at this scale and pops to POP on the way (12.3).
const SCALE_FROM: float = 0.4
const POP: float = 1.15
## The highest value Tween.TRANS_BACK with EASE_OUT reaches on its way to 1.
const BACK_PEAK: float = 1.1
const _RING_STEPS: int = 32

## How many marks are filled, 0 to 3.
var count: int = 0

## The 28 dp size of the Puzzle over screen.
@export var large: bool = false:
	set(value):
		large = value
		custom_minimum_size = control_size(large)
		queue_redraw()

## Overrides the Skins autoload when set.
var skin: GameSkin = null:
	set(value):
		skin = value
		queue_redraw()

## Each mark's fill, 0 (ring) to 1 (disc); a running fill goes past 1 on the way (the pop).
var _progress: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0])
var _tween: Tween = null


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = control_size(false)


func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED:
		queue_redraw()


## Shows n marks filled (held to 0 to 3); animate fills the new ones with MISTAKE_FILL.
func set_count(n: int, animate: bool) -> void:
	var target: int = clampi(n, 0, COUNT)
	_kill_tween()
	var before: int = count
	count = target
	var fresh: Array[int] = []
	for i: int in COUNT:
		var now: float = 1.0 if i < target else 0.0
		if animate and i >= before and i < target:
			fresh.append(i)
			_progress[i] = 0.0
		else:
			_progress[i] = now
	queue_redraw()
	if fresh.is_empty():
		return
	# A control outside the tree gets a SceneTree tween, so the fill still runs.
	_tween = create_tween() if is_inside_tree() else (Engine.get_main_loop() as SceneTree).create_tween()
	_tween.set_parallel(true)
	for i: int in fresh:
		_tween.tween_method(_set_progress.bind(i), 0.0, 1.0, Motion.MISTAKE_FILL).set_trans(Motion.trans(&"MISTAKE_FILL")).set_ease(Motion.ease_of(&"MISTAKE_FILL"))
	_tween.chain().tween_callback(_on_done)


## Ends a running fill now.
func finish() -> void:
	if _tween == null or not _tween.is_valid():
		return
	_tween.custom_step(3600.0)
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null


## The skin this control draws with: its own, else the Skins autoload's.
func current_skin() -> GameSkin:
	if skin != null:
		return skin
	return Badges.skin_of(self)


## 56 by 16 dp, or 100 by 28 dp for the large size.
static func control_size(p_large: bool) -> Vector2:
	var side: float = LARGE_SIDE if p_large else SIDE
	var gap: float = LARGE_GAP if p_large else GAP
	return Vector2(float(COUNT) * side + float(COUNT - 1) * gap, side)


## Mark i's square in a control of this size, left aligned and centered vertically.
static func mark_rect(i: int, p_large: bool, control_extent: Vector2) -> Rect2:
	var side: float = LARGE_SIDE if p_large else SIDE
	var gap: float = LARGE_GAP if p_large else GAP
	return Rect2(float(i) * (side + gap), (control_extent.y - side) * 0.5, side, side)


## The scale of a mark whose eased fill value is value (the disc's pop, 12.3).
static func pop_scale(value: float) -> float:
	if value <= 0.0:
		return SCALE_FROM
	if value <= 1.0:
		return lerpf(SCALE_FROM, 1.0, value)
	return 1.0 + (POP - 1.0) * (value - 1.0) / (BACK_PEAK - 1.0)


func _draw() -> void:
	draw_to(get_canvas_item())


## Draws the marks onto a canvas item RID (what _draw does; a test calls it too).
func draw_to(item: RID) -> void:
	var used: GameSkin = current_skin()
	if used == null:
		return
	for i: int in COUNT:
		draw_mark(item, mark_rect(i, large, size), _progress[i], used)


## One mark in the square rect: a ring for fill 0, the disc with its X for 1
## and more (the pop). Between 0 and 1 the ring stays under the growing disc.
static func draw_mark(item: RID, rect: Rect2, fill: float, skin_used: GameSkin) -> void:
	var side: float = minf(rect.size.x, rect.size.y)
	if side <= 0.0:
		return
	var unit: float = side / SIDE
	var center: Vector2 = rect.get_center()
	if fill < 1.0:
		var ring: PackedVector2Array = _circle(center, side * 0.5 - RING_W * unit * 0.5)
		ring.append(ring[0])
		RenderingServer.canvas_item_add_polyline(item, ring, PackedColorArray([skin_used.outline]), RING_W * unit, true)
	if fill <= 0.0:
		return
	var pop: float = pop_scale(fill) if fill != 1.0 else 1.0
	var disc: PackedVector2Array = _circle(center, side * 0.5 * pop)
	RenderingServer.canvas_item_add_polygon(item, disc, PackedColorArray([skin_used.mistake_mark]))
	var arm: float = X_ARM * unit * pop
	var width: float = X_W * unit * pop
	for dir: Vector2 in [Vector2(1.0, 1.0), Vector2(1.0, -1.0)]:
		var along: Vector2 = dir.normalized()
		var across: Vector2 = Vector2(-along.y, along.x) * width * 0.5
		var a: Vector2 = center - dir * arm
		var b: Vector2 = center + dir * arm
		# Square ends: the stroke runs half its width past the arm's end.
		a -= along * width * 0.5
		b += along * width * 0.5
		RenderingServer.canvas_item_add_polygon(item, PackedVector2Array([a + across, b + across, b - across, a - across]), PackedColorArray([skin_used.mistake_mark_ink]))


static func _circle(center: Vector2, radius: float) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for k: int in _RING_STEPS:
		var angle: float = TAU * float(k) / float(_RING_STEPS)
		points.append(center + Vector2(cos(angle), sin(angle)) * radius)
	return points


func _set_progress(value: float, i: int) -> void:
	_progress[i] = value
	queue_redraw()


func _on_done() -> void:
	for i: int in COUNT:
		_progress[i] = 1.0 if i < count else 0.0
	_tween = null
	queue_redraw()


func _kill_tween() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null
