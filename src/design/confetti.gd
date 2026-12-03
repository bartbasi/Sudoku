class_name Confetti extends Control
## The completion screen's confetti (DESIGN_SYSTEM.md 11.6, ARCHITECTURE
## 17.5): 60 pieces thrown from the top center of the screen, falling under
## gravity and drag, gone after Motion.CONFETTI at the latest. A full rect
## Control that never takes input, added as the last child of its screen.
##
## Pieces are drawn in _draw from the skin's tokens (celebrate_bg, sticker_bg,
## button_primary_bg, medal_gold, each ringed in outline) and moved in
## _process, which turns itself off when the last piece is gone, so an idle
## Confetti costs nothing. The layout comes from a fixed seed, so every burst
## is the same. All arrays are made once; a frame allocates nothing.
## Owner: ui-motion-artist.

const PIECES: int = 60
const SEED: int = 20261202
## Launch speed, dp per second, and the cone: degrees above horizontal.
const SPEED_MIN: float = 380.0
const SPEED_MAX: float = 760.0
const ANGLE_MIN_DEG: float = 10.0
const ANGLE_MAX_DEG: float = 170.0
const SPIN_MAX_DEG: float = 720.0
const DELAY_MAX: float = 0.120
const GRAVITY: float = 1100.0
## Drag per second: velocity is multiplied by exp(-DRAG * dt).
const DRAG: float = 0.6
const SWAY: float = 12.0
const SWAY_HZ: float = 1.5
## Where the pieces start: the middle of the width, this share of the height.
const START_Y: float = 0.22
## The last stretch of a piece's life, when it fades out, seconds.
const FADE: float = 0.300
## Largest time step one frame may take, so a stall does not fling pieces.
const MAX_STEP: float = 0.1
const RING_W: float = 1.5
const RECT_SIZE: Vector2 = Vector2(6.0, 10.0)
const CIRCLE_DIAMETER: float = 5.0
const TRIANGLE_SIDE: float = 9.0
const _CIRCLE_POINTS: int = 10
## A piece is gone this far below the bottom, so none vanishes on screen.
const _MARGIN: float = 12.0
## A fluttering rectangle never gets thinner than this share of its width.
const _FLUTTER_MIN: float = 0.15

var _elapsed: float = 0.0
var _running: bool = false
var _alive_count: int = 0

var _pos: PackedVector2Array = PackedVector2Array()
var _vel: PackedVector2Array = PackedVector2Array()
var _angle: PackedFloat32Array = PackedFloat32Array()
var _spin: PackedFloat32Array = PackedFloat32Array()
var _delay: PackedFloat32Array = PackedFloat32Array()
var _age: PackedFloat32Array = PackedFloat32Array()
var _phase: PackedFloat32Array = PackedFloat32Array()
var _sway: PackedFloat32Array = PackedFloat32Array()
var _alive: PackedByteArray = PackedByteArray()

## Reused each draw: the polygon and its closed ring for each shape.
var _rect_points: PackedVector2Array = PackedVector2Array()
var _rect_ring: PackedVector2Array = PackedVector2Array()
var _circle_points: PackedVector2Array = PackedVector2Array()
var _circle_ring: PackedVector2Array = PackedVector2Array()
var _triangle_points: PackedVector2Array = PackedVector2Array()
var _triangle_ring: PackedVector2Array = PackedVector2Array()
var _fill: PackedColorArray = PackedColorArray([Color.WHITE])
var _palette: Array[Color] = [Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE]

## Overrides the Skins autoload when set.
var skin: GameSkin = null:
	set(value):
		skin = value
		queue_redraw()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	focus_mode = Control.FOCUS_NONE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	set_process(false)
	_pos.resize(PIECES)
	_vel.resize(PIECES)
	_angle.resize(PIECES)
	_spin.resize(PIECES)
	_delay.resize(PIECES)
	_age.resize(PIECES)
	_phase.resize(PIECES)
	_sway.resize(PIECES)
	_alive.resize(PIECES)
	_rect_points.resize(4)
	_rect_ring.resize(5)
	_circle_points.resize(_CIRCLE_POINTS)
	_circle_ring.resize(_CIRCLE_POINTS + 1)
	_triangle_points.resize(3)
	_triangle_ring.resize(4)


func _process(delta: float) -> void:
	advance(delta)


## Throws the pieces, once. Starts over cleanly when one is already flying.
func burst() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = SEED
	var origin: Vector2 = Vector2(size.x * 0.5, size.y * START_Y)
	for i: int in PIECES:
		var up: float = deg_to_rad(rng.randf_range(ANGLE_MIN_DEG, ANGLE_MAX_DEG))
		var speed: float = rng.randf_range(SPEED_MIN, SPEED_MAX)
		_pos[i] = origin
		_vel[i] = Vector2(cos(up), -sin(up)) * speed
		_angle[i] = rng.randf_range(0.0, TAU)
		_spin[i] = deg_to_rad(rng.randf_range(-SPIN_MAX_DEG, SPIN_MAX_DEG))
		_delay[i] = rng.randf_range(0.0, DELAY_MAX)
		_age[i] = 0.0
		_phase[i] = rng.randf_range(0.0, TAU)
		_sway[i] = rng.randf_range(0.4, 1.0) * SWAY
		_alive[i] = 1
	_alive_count = PIECES
	_elapsed = 0.0
	_running = true
	set_process(true)
	queue_redraw()


func is_running() -> bool:
	return _running


## How many pieces are still in flight, or waiting for their delay.
func alive_count() -> int:
	return _alive_count


## Moves every piece by delta seconds and stops when the last is gone. The
## screen calls nothing but burst(); _process calls this.
func advance(delta: float) -> void:
	if not _running:
		return
	var step: float = minf(delta, MAX_STEP)
	_elapsed += step
	var drag: float = exp(-DRAG * step)
	for i: int in PIECES:
		if _alive[i] == 0:
			continue
		if _elapsed >= Motion.CONFETTI or _pos[i].y > size.y + _MARGIN:
			_alive[i] = 0
			_alive_count -= 1
			continue
		var age: float = _elapsed - _delay[i]
		if age <= 0.0:
			continue
		var dt: float = age - _age[i]
		_age[i] = age
		var velocity: Vector2 = _vel[i] * drag
		velocity.y += GRAVITY * dt
		_vel[i] = velocity
		_pos[i] += velocity * dt
		_angle[i] += _spin[i] * dt
	if _alive_count <= 0:
		_running = false
		set_process(false)
	queue_redraw()


func _draw() -> void:
	if not _running:
		return
	var used: GameSkin = skin if skin != null else Badges.skin_of(self)
	if used == null:
		return
	_palette[0] = used.celebrate_bg
	_palette[1] = used.sticker_bg
	_palette[2] = used.button_primary_bg
	_palette[3] = used.medal_gold
	var fade: float = clampf((Motion.CONFETTI - _elapsed) / FADE, 0.0, 1.0)
	for i: int in PIECES:
		if _alive[i] == 0 or _elapsed < _delay[i]:
			continue
		var fill: Color = _palette[i % 4]
		fill.a *= fade
		var ring_color: Color = used.outline
		ring_color.a *= fade
		_fill[0] = fill
		var center: Vector2 = _pos[i] + Vector2(_sway[i] * sin(TAU * SWAY_HZ * (_elapsed - _delay[i]) + _phase[i]), 0.0)
		match i % 3:
			0:
				_set_rect(center, _angle[i])
				draw_polygon(_rect_points, _fill)
				draw_polyline(_rect_ring, ring_color, RING_W, true)
			1:
				_set_circle(center)
				draw_polygon(_circle_points, _fill)
				draw_polyline(_circle_ring, ring_color, RING_W, true)
			_:
				_set_triangle(center, _angle[i])
				draw_polygon(_triangle_points, _fill)
				draw_polyline(_triangle_ring, ring_color, RING_W, true)


## A rectangle that flutters: its short side follows the cosine of the spin.
func _set_rect(center: Vector2, angle: float) -> void:
	var flutter: float = maxf(absf(cos(angle * 1.7)), _FLUTTER_MIN)
	var half: Vector2 = Vector2(RECT_SIZE.x * 0.5 * flutter, RECT_SIZE.y * 0.5)
	var turn: Transform2D = Transform2D(angle, Vector2.ZERO)
	_rect_points[0] = center + turn * Vector2(-half.x, -half.y)
	_rect_points[1] = center + turn * Vector2(half.x, -half.y)
	_rect_points[2] = center + turn * Vector2(half.x, half.y)
	_rect_points[3] = center + turn * Vector2(-half.x, half.y)
	for k: int in 4:
		_rect_ring[k] = _rect_points[k]
	_rect_ring[4] = _rect_points[0]


func _set_circle(center: Vector2) -> void:
	for k: int in _CIRCLE_POINTS:
		var around: float = TAU * float(k) / float(_CIRCLE_POINTS)
		_circle_points[k] = center + Vector2(cos(around), sin(around)) * CIRCLE_DIAMETER * 0.5
		_circle_ring[k] = _circle_points[k]
	_circle_ring[_CIRCLE_POINTS] = _circle_points[0]


func _set_triangle(center: Vector2, angle: float) -> void:
	var radius: float = TRIANGLE_SIDE / sqrt(3.0)
	for k: int in 3:
		var around: float = angle - PI * 0.5 + TAU * float(k) / 3.0
		_triangle_points[k] = center + Vector2(cos(around), sin(around)) * radius
		_triangle_ring[k] = _triangle_points[k]
	_triangle_ring[3] = _triangle_points[0]
