class_name ProgressChart extends Control
## The progress chart of one level (DESIGN_SYSTEM.md 12.10, GDD 30.3): the last
## 20 final times, oldest first, as dots joined by a line in a quiet plot. A dot's
## height is how fast the time was against the others: the fastest at the top,
## the slowest at the bottom, so the line goes up when the player gets faster.
## The newest dot is bigger with a ring, and the fastest is marked by shape, a
## gold star drawn over its dot. There is no text in the chart; the caption is
## the screen's. It never takes input.
##
## No times: nothing is drawn. One time: a single big dot in the middle. All
## times equal: a flat line in the middle, the star on the newest dot.
## Owner: ui-motion-artist.

## The most results the chart shows (the newest ones).
const MAX_TIMES: int = 20
## The plot's height, dp. Its width is the control's.
const PLOT_H: float = 56.0
## Clear space between the plot's border and any mark, dp, on every side.
const MARGIN: float = 8.0
const LINE_W: float = 2.0
const DOT: float = 6.0
const DOT_HALO: float = 1.5
## The newest dot's disc, and the outline ring around it.
const NEWEST_DOT: float = 8.0
const NEWEST_RING: float = 2.0
const STAR_SIDE: float = 14.0
const EDGE_W: float = 1.0
## Where a dot's center may be, from the plot's edge: MARGIN plus the star's half
## side, so the star (the biggest mark) keeps MARGIN clear of the border.
const INSET: float = MARGIN + STAR_SIDE * 0.5
const _DISC_STEPS: int = 20

var _times: PackedInt32Array = PackedInt32Array()

## Overrides the Skins autoload when set.
var skin: GameSkin = null:
	set(value):
		skin = value
		queue_redraw()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = Vector2(0.0, PLOT_H)


func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED:
		queue_redraw()


## The final times in seconds, oldest first. More than 20 keep the newest 20.
func set_times(times: PackedInt32Array) -> void:
	if times.size() > MAX_TIMES:
		_times = times.slice(times.size() - MAX_TIMES)
	else:
		_times = times.duplicate()
	queue_redraw()


## The times the chart shows.
func times() -> PackedInt32Array:
	return _times.duplicate()


## The skin this chart draws with: its own, else the Skins autoload's.
func current_skin() -> GameSkin:
	if skin != null:
		return skin
	return Badges.skin_of(self)


## Each time's height from 0 (the slowest) to 1 (the fastest):
## (slowest - t) / (slowest - fastest). When every time is equal each is 0.5.
static func heights(times: PackedInt32Array) -> PackedFloat32Array:
	var result: PackedFloat32Array = PackedFloat32Array()
	if times.is_empty():
		return result
	var slowest: int = times[0]
	var fastest: int = times[0]
	for t: int in times:
		slowest = maxi(slowest, t)
		fastest = mini(fastest, t)
	for t: int in times:
		if slowest == fastest:
			result.append(0.5)
		else:
			result.append(float(slowest - t) / float(slowest - fastest))
	return result


## The index of the fastest time; the newest of them when several tie. -1 for none.
static func fastest_index(times: PackedInt32Array) -> int:
	var best: int = -1
	for i: int in times.size():
		if best < 0 or times[i] <= times[best]:
			best = i
	return best


## Where each dot's center is in a plot of this size: spread evenly from the left
## margin to the right margin, and by height over the space between the top and
## the bottom inset. One time sits in the middle of the plot.
static func dot_positions(times: PackedInt32Array, plot: Vector2) -> PackedVector2Array:
	var result: PackedVector2Array = PackedVector2Array()
	var count: int = times.size()
	if count == 0:
		return result
	if count == 1:
		result.append(plot * 0.5)
		return result
	var tall: PackedFloat32Array = heights(times)
	var span_x: float = maxf(0.0, plot.x - 2.0 * INSET)
	var span_y: float = maxf(0.0, plot.y - 2.0 * INSET)
	for i: int in count:
		result.append(Vector2(INSET + span_x * float(i) / float(count - 1), INSET + span_y * (1.0 - tall[i])))
	return result


func _draw() -> void:
	draw_to(get_canvas_item())


## Draws the chart onto a canvas item RID (what _draw does; a test calls it too).
func draw_to(item: RID) -> void:
	var used: GameSkin = current_skin()
	if used == null or _times.is_empty():
		return
	var plot: Vector2 = Vector2(size.x, minf(size.y, PLOT_H) if size.y > 0.0 else PLOT_H)
	var face: StyleBoxFlat = StyleBoxFlat.new()
	face.bg_color = used.surface_alt_bg
	face.border_color = used.line_cell
	face.set_border_width_all(roundi(EDGE_W))
	face.set_corner_radius_all(roundi(used.radius_control))
	face.anti_aliasing = true
	face.draw(item, Rect2(Vector2.ZERO, plot))

	var points: PackedVector2Array = dot_positions(_times, plot)
	var count: int = points.size()
	var star_at: int = fastest_index(_times) if count >= 2 else -1
	if count >= 2:
		RenderingServer.canvas_item_add_polyline(item, points, PackedColorArray([used.chart_bar]), LINE_W, true)
		# Round joins and ends: a disc of the line's width at every point.
		for p: Vector2 in points:
			_disc(item, p, LINE_W * 0.5, used.chart_bar)
	for i: int in count:
		if i == count - 1 or i == star_at:
			continue
		_disc(item, points[i], DOT * 0.5 + DOT_HALO, used.surface_alt_bg)
		_disc(item, points[i], DOT * 0.5, used.chart_bar)
	# The newest dot: bigger, with a ring. The star replaces it when it is the fastest.
	if star_at != count - 1:
		_disc(item, points[count - 1], NEWEST_DOT * 0.5 + NEWEST_RING, used.outline)
		_disc(item, points[count - 1], NEWEST_DOT * 0.5, used.chart_bar)
	if star_at >= 0:
		var rect: Rect2 = Rect2(points[star_at] - Vector2(STAR_SIDE, STAR_SIDE) * 0.5, Vector2(STAR_SIDE, STAR_SIDE))
		StarRow.draw_star_rid(item, rect, true, used, false)


static func _disc(item: RID, center: Vector2, radius: float, color: Color) -> void:
	var points: PackedVector2Array = PackedVector2Array()
	for k: int in _DISC_STEPS:
		var angle: float = TAU * float(k) / float(_DISC_STEPS)
		points.append(center + Vector2(cos(angle), sin(angle)) * radius)
	RenderingServer.canvas_item_add_polygon(item, points, PackedColorArray([color]))
