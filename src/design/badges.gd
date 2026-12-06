class_name Badges extends RefCounted
## The twenty trophy badges and the Top 10 medals, drawn in code from the
## skin's tokens (DESIGN_SYSTEM.md 11.4, ARCHITECTURE 17.5). Every badge is a
## silhouette (polygons, arcs and circles), a fill from the tokens, one glyph,
## an outline and a hard shadow. A badge that is not earned keeps its
## silhouette but is flat, hatched and shows the lock instead of its glyph, so
## it differs from an earned one by shape and not by color alone.
##
## plan() turns an id into a list of simple drawing steps (Op) and draw() runs
## them, so the look can be checked without a renderer. Nothing is an image.
## Owner: ui-motion-artist.

const SHIELD: StringName = &"shield"
const STAR: StringName = &"star"
const HEXAGON: StringName = &"hexagon"
const CIRCLE: StringName = &"circle"
const OCTAGON: StringName = &"octagon"
const ROSETTE: StringName = &"rosette"
const FLAME: StringName = &"flame"
const CALENDAR: StringName = &"calendar"

## Metrics at the two designed sizes: outline, shadow, one digit, two or three
## digits, icon glyph and lock, pip side, pip gap (DESIGN_SYSTEM.md 11.4).
const SIZE_SMALL: float = 56.0
const SIZE_LARGE: float = 96.0
const _AT_SMALL: Dictionary[StringName, float] = {
	&"outline": 2.0, &"shadow": 3.0, &"digit": 18.0, &"digits": 13.0, &"icon": 24.0, &"pip": 5.0, &"gap": 2.0,
}
const _AT_LARGE: Dictionary[StringName, float] = {
	&"outline": 3.0, &"shadow": 4.0, &"digit": 32.0, &"digits": 22.0, &"icon": 40.0, &"pip": 8.0, &"gap": 3.0,
}

## Height of a digit's ink as a share of its font size, to center it.
const _DIGIT_INK: float = 0.72
## Points on a full circle's polygon at most.
const _CIRCLE_MAX: int = 64
## Version 1.2 rank emblem (DESIGN_SYSTEM.md 12.5): ranks 0 (Rookie) to 9 (Grandmaster).
const RANK_COUNT: int = 10
const RANK_GRANDMASTER: int = 9
## Chevron stroke, as a share of the silhouette box, and the least it gets, dp.
const _CHEVRON_W: float = 0.09
const _CHEVRON_MIN_W: float = 1.5
## Top rows of the chevrons for a count of one, two and three (12.5).
const _CHEVRON_ROWS: Array[Array] = [[0.38], [0.30, 0.47], [0.21, 0.38, 0.55]]
## Grandmaster's three chevrons (12.5).
const _GRANDMASTER_ROWS: Array[float] = [0.46, 0.59, 0.72]
## Height of a chevron from its tip row to its wings, as a share of the box.
const _CHEVRON_DROP: float = 0.12
## Grandmaster's star: a share of the box, and where its center sits.
const _RANK_STAR: float = 0.30
const _RANK_STAR_AT: Vector2 = Vector2(0.50, 0.24)
## Chevrons stay this far, dp, inside the outline (so a wing never touches it).
const _CHEVRON_CLEAR: float = 0.5
## Medal on the Top 10 list: outline, label size (dp) at the 28 dp square.
const _MEDAL_SIDE: float = 28.0
const _MEDAL_OUTLINE: float = 2.0
const _MEDAL_LABEL: float = 14.0

const _FILL: int = 0
const _LINE: int = 1
const _TEXT: int = 2
const _ICON: int = 3


## One step of a drawing.
class Op extends RefCounted:
	var kind: int = 0
	var points: PackedVector2Array = PackedVector2Array()
	var color: Color = Color.WHITE
	var width: float = 0.0
	var closed: bool = false
	var text: String = ""
	var size: float = 0.0
	var icon: StringName = &""
	var role: StringName = &"" ## The type role of a text step.
	var rect: Rect2 = Rect2()


# Public

## The skin a view in the tree draws with: the Skins autoload's current skin,
## or null when there is none (a test or a bare scene).
static func skin_of(node: Node) -> GameSkin:
	if not node.is_inside_tree():
		return null
	var service: Node = node.get_node_or_null(^"/root/Skins")
	if service == null:
		return null
	return service.get(&"current") as GameSkin


## One trophy badge in the square rect (its largest centered square). Unknown
## id: draws nothing. Call from inside canvas's _draw().
static func draw(canvas: CanvasItem, id: StringName, rect: Rect2, skin: GameSkin, earned: bool) -> void:
	draw_rid(canvas.get_canvas_item(), id, rect, skin, earned)


## The rank emblem for rank_index 0 to 9 in the square rect (12.5): a shield in
## the metal of the rank's tier with chevrons, and for rank 9 a star over them.
## Any other index draws nothing. Call from inside canvas's _draw().
static func draw_rank(canvas: CanvasItem, rank_index: int, rect: Rect2, skin: GameSkin) -> void:
	draw_rank_rid(canvas.get_canvas_item(), rank_index, rect, skin)


## The same, onto a canvas item RID.
static func draw_rank_rid(item: RID, rank_index: int, rect: Rect2, skin: GameSkin) -> void:
	_render(item, rank_plan(rank_index, rect, skin))


## The Top 10 medal for place 1, 2 or 3; any other place draws nothing.
static func draw_medal(canvas: CanvasItem, place: int, rect: Rect2, skin: GameSkin) -> void:
	draw_medal_rid(canvas.get_canvas_item(), place, rect, skin)


## The same, onto a canvas item RID.
static func draw_medal_rid(item: RID, place: int, rect: Rect2, skin: GameSkin) -> void:
	_render(item, medal_plan(place, rect, skin))


## The same as draw, onto a canvas item RID.
static func draw_rid(item: RID, id: StringName, rect: Rect2, skin: GameSkin, earned: bool) -> void:
	_render(item, plan(id, rect, skin, earned))


## True for an id this file has a design for.
static func has_badge(id: StringName) -> bool:
	return not _spec(id).is_empty()


## The drawing steps of a badge, in order. Empty for an unknown id.
static func plan(id: StringName, rect: Rect2, skin: GameSkin, earned: bool) -> Array[Op]:
	var ops: Array[Op] = []
	var spec: Dictionary = _spec(id)
	if spec.is_empty() or rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return ops
	var side: float = minf(rect.size.x, rect.size.y)
	var metrics: Dictionary[StringName, float] = metrics_for(side)
	var origin: Vector2 = rect.get_center() - Vector2(side, side) * 0.5
	var shadow: float = metrics[&"shadow"]
	var outline_w: float = metrics[&"outline"]
	# The outline is centered on the silhouette's edge, so the silhouette is
	# drawn half an outline inside the box that holds the whole badge.
	var whole: float = side - shadow
	var box: Rect2 = Rect2(origin + Vector2(outline_w, outline_w) * 0.5, Vector2(whole - outline_w, whole - outline_w))
	var shape: StringName = spec[&"shape"]
	var sil: PackedVector2Array = silhouette(shape, box, side)
	var fill: Color = skin.get(spec[&"fill"]) as Color
	var ink: Color = skin.get(spec[&"ink"]) as Color

	if not earned:
		var flat: Color = skin.button_disabled_bg
		_fill(ops, sil, flat)
		_hatch(ops, sil, skin)
		_stroke(ops, sil, skin.button_disabled_outline, outline_w, true)
		var center: Vector2 = _bounds(sil).get_center()
		var lock: float = metrics[&"icon"]
		_icon(ops, Icons.LOCK, Rect2(center - Vector2(lock, lock) * 0.5, Vector2(lock, lock)), skin.button_disabled_text)
		return ops

	_fill(ops, _shifted(sil, shadow), skin.shadow)
	_fill(ops, sil, fill)
	if shape == CALENDAR:
		_calendar_band(ops, sil, box, skin, spec)
	_stroke(ops, sil, skin.outline, outline_w, true)
	_glyph(ops, spec, box, metrics, skin, fill, ink)
	return ops


## The rank emblem as drawing steps; empty for an index outside 0 to 9.
static func rank_plan(rank_index: int, rect: Rect2, skin: GameSkin) -> Array[Op]:
	var ops: Array[Op] = []
	if rank_index < 0 or rank_index >= RANK_COUNT or rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return ops
	var side: float = minf(rect.size.x, rect.size.y)
	var metrics: Dictionary[StringName, float] = rank_metrics(side)
	var shadow: float = metrics[&"shadow"]
	var outline_w: float = metrics[&"outline"]
	var origin: Vector2 = rect.get_center() - Vector2(side, side) * 0.5
	var whole: float = side - shadow
	var box: Rect2 = Rect2(origin + Vector2(outline_w, outline_w) * 0.5, Vector2(whole - outline_w, whole - outline_w))
	var sil: PackedVector2Array = silhouette(SHIELD, box, side)
	var metal: Color = skin.medal_bronze
	if rank_index >= 6:
		metal = skin.medal_gold
	elif rank_index >= 3:
		metal = skin.medal_silver
	if shadow > 0.0:
		_fill(ops, _shifted(sil, shadow), skin.shadow)
	_fill(ops, sil, metal)
	_stroke(ops, sil, skin.outline, outline_w, true)

	# The chevrons are clipped to the inside of the shield: Grandmaster's lowest
	# wing ends on the shield's edge, so a stroke there would cross the outline.
	var keep: Array[PackedVector2Array] = Geometry2D.offset_polygon(sil, -(outline_w * 0.5 + _CHEVRON_CLEAR), Geometry2D.JOIN_MITER)
	if keep.is_empty():
		keep = [sil]
	var stroke_w: float = maxf(_CHEVRON_W * box.size.x, _CHEVRON_MIN_W)
	var rows: Array = []
	if rank_index == RANK_GRANDMASTER:
		rows = _GRANDMASTER_ROWS
	else:
		rows = _CHEVRON_ROWS[rank_index % 3]
	for row: float in rows:
		var path: PackedVector2Array = _map([0.28, row + _CHEVRON_DROP, 0.50, row, 0.72, row + _CHEVRON_DROP], box)
		for piece: PackedVector2Array in Geometry2D.offset_polyline(path, stroke_w * 0.5, Geometry2D.JOIN_MITER, Geometry2D.END_SQUARE):
			for clipped: PackedVector2Array in _clip(piece, keep):
				_fill(ops, clipped, skin.medal_ink)
	if rank_index == RANK_GRANDMASTER:
		var star_side: float = _RANK_STAR * box.size.x
		var center: Vector2 = box.position + _RANK_STAR_AT * box.size
		var star_box: Rect2 = Rect2(center - Vector2(star_side, star_side) * 0.5, Vector2(star_side, star_side))
		_fill(ops, silhouette(STAR, star_box, side), skin.medal_ink)
	return ops


## Outline and shadow of the rank emblem at this side, dp (12.5): 1.5 dp at 24 or
## less and 2 dp at 56, then the 11.4 rule; no shadow under 32 dp, 3 dp at 56 and
## the 11.4 shadow above.
static func rank_metrics(side: float) -> Dictionary[StringName, float]:
	var outline_w: float
	var shadow: float
	if side >= SIZE_SMALL:
		var blended: Dictionary[StringName, float] = metrics_for(side)
		outline_w = blended[&"outline"]
		shadow = blended[&"shadow"]
	else:
		outline_w = lerpf(1.5, 2.0, clampf((side - 24.0) / (SIZE_SMALL - 24.0), 0.0, 1.0))
		shadow = 3.0 * clampf((side - 32.0) / (SIZE_SMALL - 32.0), 0.0, 1.0)
	return {&"outline": outline_w, &"shadow": shadow}


## The Top 10 medal as drawing steps: a circle in the medal color with an
## outline ring and the place digit. Empty for any place but 1, 2 and 3.
static func medal_plan(place: int, rect: Rect2, skin: GameSkin) -> Array[Op]:
	var ops: Array[Op] = []
	if place < 1 or place > 3 or rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return ops
	var side: float = minf(rect.size.x, rect.size.y)
	var scale: float = side / _MEDAL_SIDE
	var ring: float = _MEDAL_OUTLINE
	var center: Vector2 = rect.get_center()
	var colors: Array[Color] = [skin.medal_gold, skin.medal_silver, skin.medal_bronze]
	var points: PackedVector2Array = _circle(center, side * 0.5 - ring * 0.5, _circle_steps(side))
	_fill(ops, points, colors[place - 1])
	_stroke(ops, points, skin.outline, ring, true)
	_text(ops, str(place), center, _MEDAL_LABEL * scale, skin.medal_ink, ThemeFactory.ROLE_BUTTON)
	return ops


## The sizes of one badge drawn in a square of this side, in dp: outline,
## shadow, digit, digits, icon, pip and gap. The two designed sizes (56 and
## 96) give exactly the table of 11.4; between them the numbers blend, below
## 56 they shrink with the side, and above 96 they grow with it.
static func metrics_for(side: float) -> Dictionary[StringName, float]:
	var result: Dictionary[StringName, float] = {}
	for key: StringName in _AT_SMALL:
		var small: float = _AT_SMALL[key]
		var large: float = _AT_LARGE[key]
		var value: float
		if side >= SIZE_LARGE:
			value = large * side / SIZE_LARGE
		elif side >= SIZE_SMALL:
			value = lerpf(small, large, (side - SIZE_SMALL) / (SIZE_LARGE - SIZE_SMALL))
		else:
			value = small * side / SIZE_SMALL
		if key == &"outline" or key == &"shadow":
			value = maxf(value, 1.0)
		result[key] = value
	return result


## The silhouette of a shape inside box, as one polygon.
static func silhouette(shape: StringName, box: Rect2, side: float) -> PackedVector2Array:
	var unit: PackedVector2Array = PackedVector2Array()
	match shape:
		SHIELD:
			unit = _unit([0.10, 0.06, 0.90, 0.06, 0.90, 0.50, 0.84, 0.70, 0.70, 0.86, 0.50, 0.98, 0.30, 0.86, 0.16, 0.70, 0.10, 0.50])
		STAR:
			for k: int in 10:
				var radius: float = 0.50 if k % 2 == 0 else 0.22
				var angle: float = -PI * 0.5 + TAU * float(k) / 10.0
				unit.append(Vector2(0.50, 0.53) + Vector2(cos(angle), sin(angle)) * radius)
		HEXAGON:
			for k: int in 6:
				var angle: float = -PI * 0.5 + TAU * float(k) / 6.0
				unit.append(Vector2(0.50, 0.50) + Vector2(cos(angle), sin(angle)) * 0.50)
		CIRCLE:
			return _circle(box.get_center(), box.size.x * 0.5, _circle_steps(side))
		OCTAGON:
			unit = _unit([0.26, 0.04, 0.74, 0.04, 0.96, 0.26, 0.96, 0.74, 0.74, 0.96, 0.26, 0.96, 0.04, 0.74, 0.04, 0.26])
		ROSETTE:
			var disc: PackedVector2Array = _circle(Vector2(0.50, 0.40), 0.38, 48)
			var merged: PackedVector2Array = disc
			for tail: PackedVector2Array in [
				_unit([0.30, 0.70, 0.44, 0.70, 0.38, 0.98, 0.24, 0.90]),
				_unit([0.70, 0.70, 0.56, 0.70, 0.62, 0.98, 0.76, 0.90]),
			]:
				merged = _union(merged, tail)
			unit = merged
		FLAME:
			unit = _unit([0.50, 0.02, 0.60, 0.18, 0.74, 0.31, 0.84, 0.46, 0.89, 0.62, 0.85, 0.80, 0.72, 0.92, 0.50, 0.98, 0.28, 0.92, 0.15, 0.80, 0.11, 0.62, 0.16, 0.47, 0.25, 0.40, 0.31, 0.47, 0.38, 0.48, 0.42, 0.37, 0.41, 0.22])
		CALENDAR:
			var body: PackedVector2Array = _rounded(Vector2(0.06, 0.12), Vector2(0.94, 0.96), 0.10)
			var merged_calendar: PackedVector2Array = body
			for tab: PackedVector2Array in [
				_unit([0.26, 0.02, 0.34, 0.02, 0.34, 0.20, 0.26, 0.20]),
				_unit([0.66, 0.02, 0.74, 0.02, 0.74, 0.20, 0.66, 0.20]),
			]:
				merged_calendar = _union(merged_calendar, tab)
			unit = merged_calendar
	var points: PackedVector2Array = PackedVector2Array()
	for u: Vector2 in unit:
		points.append(box.position + u * box.size)
	return points


# What each id looks like.

static func _spec(id: StringName) -> Dictionary:
	match id:
		&"first_solve":
			return {&"shape": STAR, &"fill": &"medal_gold", &"ink": &"medal_ink", &"glyph": &"number", &"text": "1", &"at": Vector2(0.50, 0.56)}
		&"solve_beginner":
			return _level_spec(&"sticker_bg", &"sticker_text", 1)
		&"solve_easy":
			return _level_spec(&"hint_tag_bg", &"hint_tag_text", 2)
		&"solve_medium":
			return _level_spec(&"button_primary_bg", &"button_primary_text", 3)
		&"solve_hard":
			return _level_spec(&"celebrate_bg", &"celebrate_text", 4)
		&"solve_expert":
			return _level_spec(&"button_danger_bg", &"button_danger_text", 5)
		&"all_levels":
			return {&"shape": HEXAGON, &"fill": &"medal_gold", &"ink": &"medal_ink", &"glyph": &"icon", &"icon": Icons.STAR}
		&"no_hints":
			return {&"shape": CIRCLE, &"fill": &"celebrate_bg", &"ink": &"celebrate_text", &"glyph": &"hint_slash", &"ring": false}
		&"expert_no_hints":
			return {&"shape": CIRCLE, &"fill": &"medal_gold", &"ink": &"medal_ink", &"glyph": &"hint_slash", &"ring": true}
		&"speedy":
			return {&"shape": CIRCLE, &"fill": &"sticker_bg", &"ink": &"sticker_text", &"glyph": &"bolt"}
		&"high_score":
			return {&"shape": OCTAGON, &"fill": &"button_primary_bg", &"ink": &"button_primary_text", &"glyph": &"number", &"text": "1000", &"at": Vector2(0.50, 0.50)}
		&"solved_10":
			return {&"shape": ROSETTE, &"fill": &"medal_bronze", &"ink": &"medal_ink", &"glyph": &"number", &"text": "10", &"at": Vector2(0.50, 0.40)}
		&"solved_50":
			return {&"shape": ROSETTE, &"fill": &"medal_silver", &"ink": &"medal_ink", &"glyph": &"number", &"text": "50", &"at": Vector2(0.50, 0.40)}
		&"solved_100":
			return {&"shape": ROSETTE, &"fill": &"medal_gold", &"ink": &"medal_ink", &"glyph": &"number", &"text": "100", &"at": Vector2(0.50, 0.40)}
		&"daily_first":
			return {&"shape": CALENDAR, &"fill": &"surface_bg", &"ink": &"text", &"band": &"celebrate_bg", &"glyph": &"icon_below_band", &"icon": Icons.CHECK}
		&"streak_3":
			return {&"shape": FLAME, &"fill": &"medal_bronze", &"ink": &"medal_ink", &"glyph": &"number", &"text": "3", &"at": Vector2(0.50, 0.62)}
		&"streak_7":
			return {&"shape": FLAME, &"fill": &"medal_bronze", &"ink": &"medal_ink", &"glyph": &"number", &"text": "7", &"at": Vector2(0.50, 0.62)}
		&"streak_30":
			return {&"shape": FLAME, &"fill": &"medal_bronze", &"ink": &"medal_ink", &"glyph": &"number", &"text": "30", &"at": Vector2(0.50, 0.62)}
		&"full_month":
			return {&"shape": CALENDAR, &"fill": &"medal_gold", &"ink": &"medal_ink", &"band": &"outline", &"glyph": &"days"}
		&"graduate":
			return {&"shape": CIRCLE, &"fill": &"hint_tag_bg", &"ink": &"hint_tag_text", &"glyph": &"cap"}
	return {}


static func _level_spec(fill: StringName, ink: StringName, level: int) -> Dictionary:
	return {&"shape": SHIELD, &"fill": fill, &"ink": ink, &"glyph": &"level", &"level": level}


## The glyph of an earned badge, in the text color that pairs with its fill.
static func _glyph(ops: Array[Op], spec: Dictionary, box: Rect2, metrics: Dictionary[StringName, float], skin: GameSkin, fill: Color, ink: Color) -> void:
	var size: Vector2 = box.size
	match spec[&"glyph"]:
		&"number":
			var text: String = spec[&"text"]
			var at: Vector2 = box.position + (spec[&"at"] as Vector2) * size
			var font_size: float = metrics[&"digit"] if text.length() == 1 else metrics[&"digits"]
			_text(ops, text, at, font_size, ink, ThemeFactory.ROLE_PAD_DIGIT)
		&"level":
			var level: int = spec[&"level"]
			_text(ops, str(level), box.position + Vector2(0.50, 0.40) * size, metrics[&"digit"], ink, ThemeFactory.ROLE_PAD_DIGIT)
			var pip: float = metrics[&"pip"]
			var gap: float = metrics[&"gap"]
			var row: float = 5.0 * pip + 4.0 * gap
			var left: float = box.position.x + size.x * 0.5 - row * 0.5
			var top: float = box.position.y + size.y * 0.74 - pip * 0.5
			for k: int in 5:
				var x: float = left + float(k) * (pip + gap)
				var square: PackedVector2Array = PackedVector2Array([Vector2(x, top), Vector2(x + pip, top), Vector2(x + pip, top + pip), Vector2(x, top + pip)])
				if k < level:
					_fill(ops, square, ink)
				else:
					# A 1 dp outlined square, drawn inside its own box.
					var inset: PackedVector2Array = PackedVector2Array()
					for p: Vector2 in square:
						inset.append(p + (square[0] + Vector2(pip, pip) * 0.5 - p).normalized() * 0.7071)
					_stroke(ops, inset, ink, 1.0, true)
		&"icon":
			var icon: float = metrics[&"icon"]
			var center: Vector2 = box.get_center()
			_icon(ops, spec[&"icon"], Rect2(center - Vector2(icon, icon) * 0.5, Vector2(icon, icon)), ink)
		&"hint_slash":
			var icon: float = metrics[&"icon"]
			var center: Vector2 = box.get_center()
			if spec[&"ring"]:
				_stroke(ops, _circle(center, size.x * 0.40, _circle_steps(size.x)), ink, maxf(1.0, metrics[&"outline"] * 0.5), true)
			_icon(ops, Icons.HINT, Rect2(center - Vector2(icon, icon) * 0.5, Vector2(icon, icon)), ink)
			# A falling slash across it, with a gap of the fill color on each
			# side so it stays visible over the bulb.
			var from: Vector2 = box.position + Vector2(0.28, 0.26) * size
			var to: Vector2 = box.position + Vector2(0.72, 0.74) * size
			var thick: float = 0.07 * size.x
			_stroke(ops, PackedVector2Array([from, to]), fill, thick + 2.0 * maxf(1.0, thick * 0.5), false)
			_stroke(ops, PackedVector2Array([from, to]), ink, thick, false)
		&"bolt":
			_fill(ops, _map([0.56, 0.18, 0.34, 0.54, 0.48, 0.54, 0.42, 0.82, 0.66, 0.44, 0.52, 0.44], box), ink)
		&"cap":
			_fill(ops, _map([0.32, 0.50, 0.32, 0.64, 0.50, 0.72, 0.68, 0.64, 0.68, 0.50], box), ink)
			var rhombus: PackedVector2Array = _map([0.50, 0.28, 0.82, 0.42, 0.50, 0.56, 0.18, 0.42], box)
			# The cap's top is cut off from the board by a gap of the fill color.
			_stroke(ops, rhombus, fill, maxf(1.0, 0.03 * size.x), true)
			_fill(ops, rhombus, ink)
			_stroke(ops, _map([0.82, 0.42, 0.82, 0.62], box), ink, maxf(1.0, 0.04 * size.x), false)
		&"icon_below_band":
			var icon: float = metrics[&"icon"] * 0.7
			var center: Vector2 = box.position + Vector2(0.50, 0.66) * size
			_icon(ops, spec[&"icon"], Rect2(center - Vector2(icon, icon) * 0.5, Vector2(icon, icon)), ink)
		&"days":
			# A 4 by 3 grid of squares below the band.
			var square: float = maxf(2.0, 0.055 * size.x * 1.0)
			var gap: float = square * 0.9
			var cols: int = 4
			var rows: int = 3
			var width: float = float(cols) * square + float(cols - 1) * gap
			var height: float = float(rows) * square + float(rows - 1) * gap
			var left: float = box.position.x + size.x * 0.50 - width * 0.5
			var top: float = box.position.y + size.y * 0.66 - height * 0.5
			for r: int in rows:
				for c: int in cols:
					var x: float = left + float(c) * (square + gap)
					var y: float = top + float(r) * (square + gap)
					_fill(ops, PackedVector2Array([Vector2(x, y), Vector2(x + square, y), Vector2(x + square, y + square), Vector2(x, y + square)]), ink)


## The calendar's header: the top 0.30 of the face, clipped to the silhouette.
static func _calendar_band(ops: Array[Op], sil: PackedVector2Array, box: Rect2, skin: GameSkin, spec: Dictionary) -> void:
	var top: float = 0.12
	var bottom: float = top + 0.30 * (0.96 - 0.12)
	var strip: PackedVector2Array = _map([0.0, top, 1.0, top, 1.0, bottom, 0.0, bottom], box)
	var band: Color = skin.get(spec[&"band"]) as Color
	for piece: PackedVector2Array in Geometry2D.intersect_polygons(sil, strip):
		_fill(ops, piece, band)


# Drawing steps

static func _fill(ops: Array[Op], points: PackedVector2Array, color: Color) -> void:
	if points.size() < 3:
		return
	var op: Op = Op.new()
	op.kind = _FILL
	op.points = points
	op.color = color
	ops.append(op)


static func _stroke(ops: Array[Op], points: PackedVector2Array, color: Color, width: float, closed: bool) -> void:
	if points.size() < 2:
		return
	var op: Op = Op.new()
	op.kind = _LINE
	op.points = points
	op.color = color
	op.width = width
	op.closed = closed
	ops.append(op)


## Diagonal hatch lines rising at 45 degrees, clipped to the silhouette.
static func _hatch(ops: Array[Op], sil: PackedVector2Array, skin: GameSkin) -> void:
	if skin.hatch_gap <= 0.0:
		return
	var bounds: Rect2 = _bounds(sil)
	var step: float = skin.hatch_gap * sqrt(2.0)
	var low: float = bounds.position.x + bounds.position.y
	var high: float = bounds.end.x + bounds.end.y
	var c: float = low + step * 0.5
	while c < high:
		var line: PackedVector2Array = PackedVector2Array([Vector2(c - bounds.end.y, bounds.end.y), Vector2(c - bounds.position.y, bounds.position.y)])
		for piece: PackedVector2Array in Geometry2D.intersect_polyline_with_polygon(line, sil):
			if piece.size() >= 2:
				_stroke(ops, PackedVector2Array([piece[0], piece[piece.size() - 1]]), skin.button_disabled_hatch, skin.hatch_w, false)
		c += step


## Text centered on center by the height of a digit's ink.
static func _text(ops: Array[Op], text: String, center: Vector2, size: float, color: Color, role: StringName) -> void:
	var font: Font = ThemeFactory.role_font(role)
	var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(roundf(size))).x
	var op: Op = Op.new()
	op.kind = _TEXT
	op.text = text
	op.size = roundf(size)
	op.color = color
	op.role = role
	op.points = PackedVector2Array([Vector2(center.x - width * 0.5, center.y + size * _DIGIT_INK * 0.5)])
	ops.append(op)


static func _icon(ops: Array[Op], icon: StringName, rect: Rect2, color: Color) -> void:
	var op: Op = Op.new()
	op.kind = _ICON
	op.icon = icon
	op.rect = rect
	op.color = color
	ops.append(op)


static func _render(item: RID, ops: Array[Op]) -> void:
	for op: Op in ops:
		match op.kind:
			_FILL:
				RenderingServer.canvas_item_add_polygon(item, op.points, PackedColorArray([op.color]))
				# A hairline along the edge smooths it.
				var ring: PackedVector2Array = op.points.duplicate()
				ring.append(op.points[0])
				RenderingServer.canvas_item_add_polyline(item, ring, PackedColorArray([op.color]), 0.5, true)
			_LINE:
				var line: PackedVector2Array = op.points.duplicate()
				if op.closed:
					line.append(op.points[0])
				RenderingServer.canvas_item_add_polyline(item, line, PackedColorArray([op.color]), op.width, true)
			_TEXT:
				var font: Font = ThemeFactory.role_font(op.role)
				font.draw_string(item, op.points[0], op.text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(op.size), op.color)
			_ICON:
				Icons.draw_rid(item, op.icon, op.rect, op.color)


# Geometry

static func _unit(flat: Array) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in range(0, flat.size(), 2):
		points.append(Vector2(float(flat[i]), float(flat[i + 1])))
	return points


## Shares of the box as pixel points.
static func _map(flat: Array, box: Rect2) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for u: Vector2 in _unit(flat):
		points.append(box.position + u * box.size)
	return points


static func _shifted(points: PackedVector2Array, offset: float) -> PackedVector2Array:
	var result: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in points:
		result.append(p + Vector2(offset, offset))
	return result


static func _bounds(points: PackedVector2Array) -> Rect2:
	var low: Vector2 = points[0]
	var high: Vector2 = points[0]
	for p: Vector2 in points:
		low = Vector2(minf(low.x, p.x), minf(low.y, p.y))
		high = Vector2(maxf(high.x, p.x), maxf(high.y, p.y))
	return Rect2(low, high - low)


static func _circle_steps(side: float) -> int:
	return clampi(int(ceilf(side * 0.8)), 24, _CIRCLE_MAX)


static func _circle(center: Vector2, radius: float, steps: int) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	for k: int in steps:
		var angle: float = TAU * float(k) / float(steps)
		points.append(center + Vector2(cos(angle), sin(angle)) * radius)
	return points


static func _rounded(from: Vector2, to: Vector2, radius: float) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	var centers: Array[Vector2] = [Vector2(to.x - radius, from.y + radius), Vector2(to.x - radius, to.y - radius), Vector2(from.x + radius, to.y - radius), Vector2(from.x + radius, from.y + radius)]
	for c: int in 4:
		var start: float = -PI * 0.5 + PI * 0.5 * float(c)
		for i: int in 7:
			var angle: float = start + PI * 0.5 * float(i) / 6.0
			points.append(centers[c] + Vector2(cos(angle), sin(angle)) * radius)
	return points


## poly clipped to every polygon of keep (the pieces that remain).
static func _clip(poly: PackedVector2Array, keep: Array[PackedVector2Array]) -> Array[PackedVector2Array]:
	var result: Array[PackedVector2Array] = []
	for area: PackedVector2Array in keep:
		for piece: PackedVector2Array in Geometry2D.intersect_polygons(poly, area):
			result.append(piece)
	return result


## The outer outline of two overlapping polygons as one.
static func _union(a: PackedVector2Array, b: PackedVector2Array) -> PackedVector2Array:
	var pieces: Array[PackedVector2Array] = Geometry2D.merge_polygons(a, b)
	var best: PackedVector2Array = a
	var best_area: float = -1.0
	for piece: PackedVector2Array in pieces:
		# Holes wind the other way round; the outer outline has the most area.
		var area: float = absf(_area(piece))
		if not Geometry2D.is_polygon_clockwise(piece) or pieces.size() == 1:
			if area > best_area:
				best = piece
				best_area = area
	return best


static func _area(points: PackedVector2Array) -> float:
	var total: float = 0.0
	for i: int in points.size():
		var p: Vector2 = points[i]
		var q: Vector2 = points[(i + 1) % points.size()]
		total += p.x * q.y - q.x * p.y
	return total * 0.5
