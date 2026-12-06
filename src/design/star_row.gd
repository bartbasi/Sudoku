class_name StarRow extends Control
## Three stars in a row, and the one star glyph every star uses (DESIGN_SYSTEM.md
## 12.4 and 12.6). The glyph is the first_solve badge's five point star. A
## filled star is gold with a dark ring (large: and a hard shadow); an empty one
## is the disabled look (a pale face, a grey ring, large: the disabled hatch and
## no shadow), so filled and empty differ by shape cues and not by color alone.
##
## set_stars(filled, large, animate) shows 0 to 3 filled stars. With animate
## true the filled stars fill one after the other, the first Motion.STAR_FIRST
## after the call and then every Motion.STAR_STAGGER, each in Motion.STAR_FILL,
## and finished is emitted once at the end. The fill runs once per call: a
## resize or a theme change only redraws, and a row set with animate false is
## drawn finished from the first frame. The row never takes input.
##
## Large (the completion screen): three 40 dp stars 12 dp apart, 144 by 48 dp.
## Small (list rows and stats): three 12 dp stars 2 dp apart, 40 by 12 dp.
## Owner: ui-motion-artist.

## Emitted once when an animated fill has finished.
signal finished()

const COUNT: int = 3
const LARGE_SIDE: float = 40.0
const LARGE_GAP: float = 12.0
const LARGE_ROW_H: float = 48.0
const SMALL_SIDE: float = 12.0
const SMALL_GAP: float = 2.0
## Hard shadow of a large filled star, dp.
const LARGE_SHADOW: float = 3.0
## Ring width of a large star, dp, at the 40 dp size (it scales with the star).
const LARGE_RING: float = 2.5
const SMALL_RING_FILLED: float = 1.5
const SMALL_RING_EMPTY: float = 1.0
## A filling star starts at this scale and pops to POP before it settles (12.14).
const SCALE_FROM: float = 0.6
const POP: float = 1.15
## The highest value Tween.TRANS_BACK with EASE_OUT reaches on its way to 1.
const BACK_PEAK: float = 1.1

## How many stars are filled, 0 to 3.
var filled: int = 0
var large: bool = true

## Overrides the Skins autoload when set.
var skin: GameSkin = null:
	set(value):
		skin = value
		queue_redraw()

## Each star's fill, 0 (empty look) to 1 (filled look). The eased value of a
## running fill is stored here, so it can pass 1 on the way (the pop).
var _progress: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0])
var _tween: Tween = null


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = row_size(true)


func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED:
		queue_redraw()


## Shows count (held to 0 to 3) filled stars in the large or the small size.
## animate: the filled stars fill one after the other (see the class comment);
## a new call ends a running fill at once first.
func set_stars(count: int, p_large: bool, animate: bool) -> void:
	_kill_tween()
	filled = clampi(count, 0, COUNT)
	large = p_large
	custom_minimum_size = row_size(large)
	for i: int in COUNT:
		_progress[i] = 1.0 if (i < filled and not animate) else 0.0
	queue_redraw()
	if not animate:
		return
	if filled == 0:
		finished.emit.call_deferred()
	else:
		_start_fill()


## Ends a running fill now, so every filled star shows finished and finished is
## emitted. Does nothing when no fill is running.
func finish() -> void:
	if _tween == null or not _tween.is_valid():
		return
	_tween.custom_step(3600.0)
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null


## True while an animated fill is running.
func is_filling() -> bool:
	return _tween != null and _tween.is_valid() and _tween.is_running()


## The skin this row draws with: its own, else the Skins autoload's.
func current_skin() -> GameSkin:
	if skin != null:
		return skin
	return Badges.skin_of(self)


## The row's size: three stars with their gaps, and for the large row the 48 dp
## height that keeps the pop clear of the next line.
static func row_size(p_large: bool) -> Vector2:
	if p_large:
		return Vector2(float(COUNT) * LARGE_SIDE + float(COUNT - 1) * LARGE_GAP, LARGE_ROW_H)
	return Vector2(float(COUNT) * SMALL_SIDE + float(COUNT - 1) * SMALL_GAP, SMALL_SIDE)


## The star's rect for star i in a control of this size, in its own coordinates.
static func star_rect(i: int, p_large: bool, control_size: Vector2) -> Rect2:
	var side: float = LARGE_SIDE if p_large else SMALL_SIDE
	var gap: float = LARGE_GAP if p_large else SMALL_GAP
	var width: float = row_size(p_large).x
	var shadow: float = LARGE_SHADOW if p_large else 0.0
	var x: float = (control_size.x - width) * 0.5 + float(i) * (side + gap)
	var y: float = (control_size.y - side - shadow) * 0.5
	return Rect2(x, y, side, side)


func _draw() -> void:
	draw_to(get_canvas_item())


## Draws the row onto a canvas item RID (what _draw does; a test calls it too).
func draw_to(item: RID) -> void:
	var used: GameSkin = current_skin()
	if used == null:
		return
	for i: int in COUNT:
		var value: float = _progress[i]
		_paint(item, star_rect(i, large, size), used, large, clampf(value, 0.0, 1.0), pop_scale(value))


## The scale of a star whose eased fill value is value: SCALE_FROM to 1 while it
## fills, and up to POP while the BACK ease overshoots past 1 and back.
static func pop_scale(value: float) -> float:
	if value <= 0.0:
		return 1.0
	if value <= 1.0:
		return lerpf(SCALE_FROM, 1.0, value)
	return 1.0 + (POP - 1.0) * (value - 1.0) / (BACK_PEAK - 1.0)


# The static glyph

## One star in the square rect (its largest centered square): filled gold with
## a dark ring, or empty in the disabled look. large selects the 40 dp look
## (a hard shadow when filled, the hatch when empty, a 2.5 dp ring); the small
## look (12 and 16 dp) has neither shadow nor hatch. Call from inside
## canvas's _draw().
static func draw_star(canvas: CanvasItem, rect: Rect2, filled_star: bool, p_skin: GameSkin, p_large: bool) -> void:
	_paint(canvas.get_canvas_item(), rect, p_skin, p_large, 1.0 if filled_star else 0.0, 1.0)


## The same onto a canvas item RID.
static func draw_star_rid(item: RID, rect: Rect2, filled_star: bool, p_skin: GameSkin, p_large: bool) -> void:
	_paint(item, rect, p_skin, p_large, 1.0 if filled_star else 0.0, 1.0)


## The star between its empty look (fill 0) and its filled look (fill 1): the
## face, the ring color and width, the shadow and the hatch blend, and pop
## sizes the star around its center.
static func _paint(item: RID, rect: Rect2, p_skin: GameSkin, p_large: bool, fill: float, pop: float) -> void:
	var side: float = minf(rect.size.x, rect.size.y) * pop
	if side <= 0.0:
		return
	var center: Vector2 = rect.get_center()
	var unit: float = side / LARGE_SIDE
	var ring_empty: float = LARGE_RING * unit if p_large else SMALL_RING_EMPTY
	var ring_filled: float = LARGE_RING * unit if p_large else SMALL_RING_FILLED
	var ring: float = lerpf(ring_empty, ring_filled, fill)
	var shadow: float = LARGE_SHADOW * unit * fill if p_large else 0.0
	var box: Rect2 = Rect2(center - Vector2(side, side) * 0.5, Vector2(side, side)).grow(-ring * 0.5)
	var centerline: PackedVector2Array = Badges.silhouette(Badges.STAR, box, side)
	var outer: PackedVector2Array = _offset(centerline, ring * 0.5)
	var inner: PackedVector2Array = _offset(centerline, -ring * 0.5)
	if shadow > 0.0:
		var shifted: PackedVector2Array = PackedVector2Array()
		for p: Vector2 in outer:
			shifted.append(p + Vector2(shadow, shadow))
		_polygon(item, shifted, p_skin.shadow)
	_polygon(item, outer, p_skin.button_disabled_outline.lerp(p_skin.medal_ink, fill))
	_polygon(item, inner, p_skin.button_disabled_bg.lerp(p_skin.medal_gold, fill))
	if p_large and fill < 1.0:
		var color: Color = p_skin.button_disabled_hatch
		color.a *= 1.0 - fill
		_hatch(item, inner, p_skin, color)


## poly grown by delta (shrunk when negative) with mitered corners.
static func _offset(poly: PackedVector2Array, delta: float) -> PackedVector2Array:
	var pieces: Array[PackedVector2Array] = Geometry2D.offset_polygon(poly, delta, Geometry2D.JOIN_MITER)
	if pieces.is_empty():
		return poly
	var best: PackedVector2Array = pieces[0]
	for piece: PackedVector2Array in pieces:
		if piece.size() > best.size():
			best = piece
	return best


static func _polygon(item: RID, points: PackedVector2Array, color: Color) -> void:
	if points.size() < 3:
		return
	RenderingServer.canvas_item_add_polygon(item, points, PackedColorArray([color]))


## The disabled hatch: lines rising at 45 degrees, clipped to the star.
static func _hatch(item: RID, clip: PackedVector2Array, p_skin: GameSkin, color: Color) -> void:
	if p_skin.hatch_gap <= 0.0 or clip.size() < 3:
		return
	var low: Vector2 = clip[0]
	var high: Vector2 = clip[0]
	for p: Vector2 in clip:
		low = Vector2(minf(low.x, p.x), minf(low.y, p.y))
		high = Vector2(maxf(high.x, p.x), maxf(high.y, p.y))
	var step: float = p_skin.hatch_gap * sqrt(2.0)
	var c: float = low.x + low.y + step * 0.5
	while c < high.x + high.y:
		var line: PackedVector2Array = PackedVector2Array([Vector2(c - high.y, high.y), Vector2(c - low.y, low.y)])
		for piece: PackedVector2Array in Geometry2D.intersect_polyline_with_polygon(line, clip):
			if piece.size() >= 2:
				RenderingServer.canvas_item_add_line(item, piece[0], piece[piece.size() - 1], color, p_skin.hatch_w, true)
		c += step


# The fill

func _start_fill() -> void:
	_kill_tween()
	var last: int = filled - 1
	if last < 0:
		finished.emit()
		return
	# A row outside the tree gets a SceneTree tween, so the fill still runs.
	_tween = create_tween() if is_inside_tree() else (Engine.get_main_loop() as SceneTree).create_tween()
	_tween.set_parallel(true)
	var curve_trans: Tween.TransitionType = Motion.trans(&"STAR_FILL")
	var curve_ease: Tween.EaseType = Motion.ease_of(&"STAR_FILL")
	for i: int in filled:
		var delay: float = Motion.STAR_FIRST + float(i) * Motion.STAR_STAGGER
		_tween.tween_method(_set_progress.bind(i), 0.0, 1.0, Motion.STAR_FILL).set_delay(delay).set_trans(curve_trans).set_ease(curve_ease)
	_tween.tween_callback(_on_filled).set_delay(Motion.STAR_FIRST + float(last) * Motion.STAR_STAGGER + Motion.STAR_FILL)


func _set_progress(value: float, i: int) -> void:
	_progress[i] = value
	queue_redraw()


func _on_filled() -> void:
	for i: int in COUNT:
		_progress[i] = 1.0 if i < filled else 0.0
	_tween = null
	queue_redraw()
	finished.emit()


func _kill_tween() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null
