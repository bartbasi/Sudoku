class_name Motion extends RefCounted
## Durations and easing from DESIGN_SYSTEM.md section 6, and the tween helpers
## every area uses. Motion is quick and never blocks input: the helpers never
## change mouse_filter, disable a control or wait for anything. A new call on
## the same thing finishes its running animation at once and starts its own.
##
## Durations are in seconds. CURVES gives each row's Tween transition and ease.
## Owner: ui-motion-artist.

const PRESS_DOWN: float = 0.060
const PRESS_UP: float = 0.140
const PLACE: float = 0.140
const ERASE: float = 0.100
const CROSS: float = 0.100
const RESTORE: float = 0.080
const COMPLETE_WAVE: float = 0.180
const COMPLETE_STAGGER: float = 0.012
const MODE_SWITCH: float = 0.120
const SCORE_CHANGE: float = 0.300
const PANEL_IN: float = 0.200
const PANEL_OUT: float = 0.140
const MARK_POP: float = 0.160
const DIALOG_IN: float = 0.180
const DIALOG_OUT: float = 0.120
const SCREEN_IN: float = 0.200
const SCREEN_OUT: float = 0.120
const PAUSE_IN: float = 0.150
const PAUSE_OUT: float = 0.120
const BURST_IN: float = 0.320
const SOLVED_IN: float = 0.220
const SOLVED_WOBBLE: float = 0.360
const RECEIPT_STAGGER: float = 0.050
const SCORE_COUNT: float = 0.600
const NEW_BEST_IN: float = 0.200
const LESSON_SHAKE: float = 0.240
const PRAISE_IN: float = 0.200
const LESSON_PULSE: float = 1.200
const MAKING_DELAY: float = 0.300
const MAKING_MIN: float = 0.400
const MAKING_LOOP: float = 0.900
const GROUP_FLASH: float = 0.140
const GROUP_STAGGER: float = 0.014
const TROPHY_IN: float = 0.200
const TROPHY_STAGGER: float = 0.120
const CONFETTI: float = 2.200

# Version 1.2 (DESIGN_SYSTEM.md 12.14). STAR_FIRST, STAR_STAGGER, COPIED_HOLD and
# PUZZLE_OVER_WAIT are waits and have no curve. COPY_FLIP is two halves of half its time.
const STAR_FILL: float = 0.260 ## One star of the completion row fills.
const STAR_FIRST: float = 0.240 ## The first star starts this long after the screen opens.
const STAR_STAGGER: float = 0.220 ## Start to start between stars.
const RANK_IN: float = 0.240 ## The Rank up sticker: alpha 0 to 1 and 8 dp up.
const COPY_FLIP: float = 0.180 ## The Copy button collapses and opens again.
const COPIED_HOLD: float = 2.000 ## How long the button reads Copied.
const MISTAKE_FILL: float = 0.240 ## One mistake mark: ring to disc.
const MISTAKE_CELL_IN: float = 0.160 ## The cell's corner triangle grows from its corner.
const PUZZLE_OVER_WAIT: float = 0.240 ## The Puzzle over screen arrives this long after the third mistake.

## Details given in the "What moves" column of the same table.
const SCRIM_IN: float = 0.150 ## The scrim fades in over this while a dialog appears.
const RECEIPT_ROW: float = 0.200 ## Each receipt row's own slide and fade.
const DIALOG_FROM_SCALE: float = 0.9 ## A dialog card scales from this to 1.
const MAKING_ROCK_DEG: float = 4.0 ## The making a puzzle hero rocks this many degrees either side.

## Transition and ease per constant: x is the Tween.TransitionType, y the
## Tween.EaseType. COMPLETE_STAGGER, MAKING_DELAY, MAKING_MIN, GROUP_STAGGER,
## TROPHY_STAGGER and CONFETTI are waits or run on their own curves, and have none.
const CURVES: Dictionary[StringName, Vector2i] = {
	&"PRESS_DOWN": Vector2i(Tween.TRANS_QUAD, Tween.EASE_OUT),
	&"PRESS_UP": Vector2i(Tween.TRANS_BACK, Tween.EASE_OUT),
	&"PLACE": Vector2i(Tween.TRANS_BACK, Tween.EASE_OUT),
	&"ERASE": Vector2i(Tween.TRANS_QUAD, Tween.EASE_IN),
	&"CROSS": Vector2i(Tween.TRANS_QUAD, Tween.EASE_OUT),
	&"RESTORE": Vector2i(Tween.TRANS_QUAD, Tween.EASE_IN),
	&"COMPLETE_WAVE": Vector2i(Tween.TRANS_SINE, Tween.EASE_IN_OUT),
	&"MODE_SWITCH": Vector2i(Tween.TRANS_QUAD, Tween.EASE_OUT),
	&"SCORE_CHANGE": Vector2i(Tween.TRANS_CUBIC, Tween.EASE_OUT),
	&"PANEL_IN": Vector2i(Tween.TRANS_QUART, Tween.EASE_OUT),
	&"PANEL_OUT": Vector2i(Tween.TRANS_QUART, Tween.EASE_IN),
	&"MARK_POP": Vector2i(Tween.TRANS_BACK, Tween.EASE_OUT),
	&"DIALOG_IN": Vector2i(Tween.TRANS_BACK, Tween.EASE_OUT),
	&"DIALOG_OUT": Vector2i(Tween.TRANS_QUAD, Tween.EASE_IN),
	&"SCREEN_IN": Vector2i(Tween.TRANS_QUART, Tween.EASE_OUT),
	&"SCREEN_OUT": Vector2i(Tween.TRANS_QUAD, Tween.EASE_IN),
	&"PAUSE_IN": Vector2i(Tween.TRANS_QUAD, Tween.EASE_OUT),
	&"PAUSE_OUT": Vector2i(Tween.TRANS_QUAD, Tween.EASE_IN),
	&"BURST_IN": Vector2i(Tween.TRANS_BACK, Tween.EASE_OUT),
	&"SOLVED_IN": Vector2i(Tween.TRANS_BACK, Tween.EASE_OUT),
	&"SOLVED_WOBBLE": Vector2i(Tween.TRANS_SINE, Tween.EASE_OUT),
	&"RECEIPT_STAGGER": Vector2i(Tween.TRANS_QUART, Tween.EASE_OUT),
	&"SCORE_COUNT": Vector2i(Tween.TRANS_QUART, Tween.EASE_OUT),
	&"NEW_BEST_IN": Vector2i(Tween.TRANS_BACK, Tween.EASE_OUT),
	&"LESSON_SHAKE": Vector2i(Tween.TRANS_SINE, Tween.EASE_IN_OUT),
	&"PRAISE_IN": Vector2i(Tween.TRANS_QUART, Tween.EASE_OUT),
	&"LESSON_PULSE": Vector2i(Tween.TRANS_SINE, Tween.EASE_IN_OUT),
	&"MAKING_LOOP": Vector2i(Tween.TRANS_SINE, Tween.EASE_IN_OUT),
	&"GROUP_FLASH": Vector2i(Tween.TRANS_SINE, Tween.EASE_IN_OUT),
	&"TROPHY_IN": Vector2i(Tween.TRANS_BACK, Tween.EASE_OUT),
}

## Transition and ease of the version 1.2 constants that move. COPY_FLIP lists
## the collapsing half (IN); the opening half is the same transition with EASE_OUT.
const CURVES_V12: Dictionary[StringName, Vector2i] = {
	&"STAR_FILL": Vector2i(Tween.TRANS_BACK, Tween.EASE_OUT),
	&"RANK_IN": Vector2i(Tween.TRANS_SINE, Tween.EASE_OUT),
	&"COPY_FLIP": Vector2i(Tween.TRANS_SINE, Tween.EASE_IN),
	&"MISTAKE_FILL": Vector2i(Tween.TRANS_BACK, Tween.EASE_OUT),
	&"MISTAKE_CELL_IN": Vector2i(Tween.TRANS_BACK, Tween.EASE_OUT),
}

## The Copy button's face is swapped while collapsed: scale y runs 1 to 0, then 0 to 1.
const _META_FLIP: StringName = &"_motion_flip"
const _META_PRESS: StringName = &"_motion_press"
const _META_SHOW: StringName = &"_motion_show"
const _META_EFFECTS: StringName = &"_motion_effects"
const _META_ROCK: StringName = &"_motion_rock"
## Running GROUP flashes are stored under this plus the cell, apart from the
## cell's other effect.
const _GROUP_KEY_BASE: int = 1000

## Styles a press animates: the raised looks only. A held button already
## shows its theme's pressed look.
const _BUTTON_STYLES: Array[StringName] = [&"normal", &"hover"]
const _PANEL_STYLES: Array[StringName] = [&"panel"]

const PopBox := preload("res://src/design/pop_box.gd")


static func trans(constant: StringName) -> Tween.TransitionType:
	return _curve(constant).x as Tween.TransitionType


static func ease_of(constant: StringName) -> Tween.EaseType:
	return _curve(constant).y as Tween.EaseType


static func _curve(constant: StringName) -> Vector2i:
	if CURVES.has(constant):
		return CURVES[constant]
	return CURVES_V12[constant]


## Duration of a board effect, its stagger delay not included.
static func effect_duration(kind: int) -> float:
	match kind:
		CellEffect.Kind.GROUP:
			return GROUP_FLASH
		CellEffect.Kind.PLACE:
			return PLACE
		CellEffect.Kind.ERASE:
			return ERASE
		CellEffect.Kind.CROSS:
			return CROSS
		CellEffect.Kind.RESTORE:
			return RESTORE
		_:
			return COMPLETE_WAVE


## The press: the face moves into its shadow (PRESS_DOWN) and springs back
## (PRESS_UP), with the shadow staying where it is. Works on any Control
## whose theme style is a Pop face (buttons, the HUD blocks, stickers). For a
## Button, call it on pressed: the theme already shows the held look, and
## this plays the spring. Returns null, and plays nothing, for a disabled
## button or a node with no Pop face.
static func press(node: CanvasItem) -> Tween:
	var control: Control = node as Control
	if control == null:
		return null
	var button: BaseButton = control as BaseButton
	if button != null and button.disabled:
		return null
	_finish(control, _META_PRESS)
	var names: Array[StringName] = _BUTTON_STYLES if button != null else _PANEL_STYLES
	var copies: Dictionary[StringName, PopBox] = {}
	for style_name: StringName in names:
		var box: PopBox = control.get_theme_stylebox(style_name, _type_of(control)) as PopBox
		if box != null:
			copies[style_name] = box.duplicate() as PopBox
	if copies.is_empty():
		return null
	for style_name: StringName in copies:
		control.add_theme_stylebox_override(style_name, copies[style_name])
	var set_press: Callable = func(amount: float) -> void:
		for copy: PopBox in copies.values():
			copy.press = amount
	# A weak reference: a node outside the tree gets a SceneTree tween that can
	# outlive it, and a lambda that captures a freed node logs an error.
	var control_ref: WeakRef = weakref(control)
	var tween: Tween = _tween_for(control)
	tween.tween_method(set_press, 0.0, 1.0, PRESS_DOWN).set_trans(trans(&"PRESS_DOWN")).set_ease(ease_of(&"PRESS_DOWN"))
	tween.tween_method(set_press, 1.0, 0.0, PRESS_UP).set_trans(trans(&"PRESS_UP")).set_ease(ease_of(&"PRESS_UP"))
	tween.finished.connect(func() -> void:
		var target: Control = control_ref.get_ref() as Control
		if target == null:
			return
		for style_name: StringName in copies:
			if target.get_theme_stylebox(style_name, _type_of(target)) == copies[style_name]:
				target.remove_theme_stylebox_override(style_name))
	control.set_meta(_META_PRESS, tween)
	return tween


## Shows node: a dialog card fades in and scales from 0.9 to 1 (DIALOG_IN);
## a SCRIM panel only fades in (SCRIM_IN). The node is visible and takes
## input from the first frame.
static func appear(node: CanvasItem) -> Tween:
	_finish(node, _META_SHOW)
	node.visible = true
	var tween: Tween = _tween_for(node)
	tween.set_parallel(true)
	if _is_scrim(node):
		node.modulate.a = 0.0
		tween.tween_property(node, ^"modulate:a", 1.0, SCRIM_IN).set_trans(trans(&"DIALOG_IN")).set_ease(ease_of(&"DIALOG_IN"))
	else:
		_center_pivot(node)
		node.modulate.a = 0.0
		node.set(&"scale", Vector2(DIALOG_FROM_SCALE, DIALOG_FROM_SCALE))
		# The fade takes the dialog's time without BACK's overshoot, which
		# would push the opacity past 1.
		tween.tween_property(node, ^"modulate:a", 1.0, DIALOG_IN).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(node, ^"scale", Vector2.ONE, DIALOG_IN).set_trans(trans(&"DIALOG_IN")).set_ease(ease_of(&"DIALOG_IN"))
	node.set_meta(_META_SHOW, tween)
	return tween


## Hides node, the reverse of appear (DIALOG_OUT). At the end it is hidden
## with its opacity and scale put back, ready for the next appear.
static func disappear(node: CanvasItem) -> Tween:
	_finish(node, _META_SHOW)
	var tween: Tween = _tween_for(node)
	tween.set_parallel(true)
	tween.tween_property(node, ^"modulate:a", 0.0, DIALOG_OUT).set_trans(trans(&"DIALOG_OUT")).set_ease(ease_of(&"DIALOG_OUT"))
	if not _is_scrim(node):
		_center_pivot(node)
		tween.tween_property(node, ^"scale", Vector2(DIALOG_FROM_SCALE, DIALOG_FROM_SCALE), DIALOG_OUT).set_trans(trans(&"DIALOG_OUT")).set_ease(ease_of(&"DIALOG_OUT"))
	var node_ref: WeakRef = weakref(node)
	tween.chain().tween_callback(func() -> void:
		var target: CanvasItem = node_ref.get_ref() as CanvasItem
		if target == null:
			return
		target.visible = false
		target.modulate.a = 1.0
		if "scale" in target:
			target.set(&"scale", Vector2.ONE))
	node.set_meta(_META_SHOW, tween)
	return tween


## The making a puzzle hero rocks (MAKING_LOOP, section 7.14): from
## MAKING_ROCK_DEG counterclockwise to MAKING_ROCK_DEG clockwise and back,
## around the node's center, looping until the returned tween is killed or
## the node is freed. It starts at the counterclockwise end. Only the
## rotation changes, so nothing redraws. A new call on the same node stops
## the running rock first. Returns null for a node with no rotation (neither
## a Control nor a Node2D).
static func rock(node: CanvasItem) -> Tween:
	if not (node is Control or node is Node2D):
		return null
	if node.has_meta(_META_ROCK):
		var old: Tween = node.get_meta(_META_ROCK) as Tween
		node.remove_meta(_META_ROCK)
		if old != null and old.is_valid():
			old.kill()
	var angle: float = deg_to_rad(MAKING_ROCK_DEG)
	var tween: Tween = _tween_for(node)
	# Weak references: a node outside the tree gets a SceneTree tween, and an
	# endless loop on it must stop by itself once the node is freed.
	var node_ref: WeakRef = weakref(node)
	var tween_ref: WeakRef = weakref(tween)
	var set_angle: Callable = func(value: float) -> void:
		var target: CanvasItem = node_ref.get_ref() as CanvasItem
		if target == null:
			var mine: Tween = tween_ref.get_ref() as Tween
			if mine != null and mine.is_valid():
				mine.kill()
			return
		var control: Control = target as Control
		if control != null:
			control.pivot_offset = control.size * 0.5
		target.set(&"rotation", value)
	set_angle.call(-angle)
	tween.set_loops()
	var half: float = MAKING_LOOP * 0.5
	tween.tween_method(set_angle, -angle, angle, half).set_trans(trans(&"MAKING_LOOP")).set_ease(ease_of(&"MAKING_LOOP"))
	tween.tween_method(set_angle, angle, -angle, half).set_trans(trans(&"MAKING_LOOP")).set_ease(ease_of(&"MAKING_LOOP"))
	node.set_meta(_META_ROCK, tween)
	return tween


## The Copy button's flip (COPY_FLIP, 12.8): scale y runs 1 to 0 in half the time
## (SINE, IN), at_middle() is called there so the caller swaps the face and label,
## then scale y runs 0 to 1 (SINE, OUT). The pivot is the node's center. Never
## changes mouse_filter, so a tap during the flip still lands. A new call finishes
## the running flip first. Returns null for a node that is not a Control.
static func copy_flip(node: CanvasItem, at_middle: Callable) -> Tween:
	var control: Control = node as Control
	if control == null:
		return null
	_finish(control, _META_FLIP)
	control.pivot_offset = control.size * 0.5
	var half: float = COPY_FLIP * 0.5
	var tween: Tween = _tween_for(control)
	tween.tween_property(control, ^"scale:y", 0.0, half).set_trans(trans(&"COPY_FLIP")).set_ease(ease_of(&"COPY_FLIP"))
	tween.tween_callback(at_middle)
	tween.tween_property(control, ^"scale:y", 1.0, half).set_trans(trans(&"COPY_FLIP")).set_ease(Tween.EASE_OUT)
	control.set_meta(_META_FLIP, tween)
	return tween


## Seconds an effect waits after the call before its progress starts: the
## COMPLETE wave waits COMPLETE_STAGGER per step of row plus column, and a
## GROUP flash waits PLACE (so the placed digit has landed) plus
## GROUP_STAGGER times effect.step. Zero for the other kinds.
static func effect_delay(effect: CellEffect) -> float:
	if effect.kind == CellEffect.Kind.COMPLETE:
		return COMPLETE_STAGGER * float(effect.cell / 9 + effect.cell % 9)
	if effect.kind == CellEffect.Kind.GROUP:
		return PLACE + GROUP_STAGGER * float(effect.step)
	return 0.0


## Drives effect.progress from 0 to 1 with the effect's duration and easing,
## and calls on_step() (no arguments) after every change so the caller can
## redraw its effects layer. COMPLETE waits COMPLETE_STAGGER for every step
## of row plus column first. progress is eased: PLACE uses BACK, so it runs
## a little past 1 before settling on 1. GROUP waits effect_delay(): PLACE
## plus GROUP_STAGGER per effect.step. A new effect on the same cell finishes
## the running one at once (a GROUP flash only another GROUP flash; any other
## effect also finishes the cell's flash).
static func effect_tween(owner: Node, effect: CellEffect, on_step: Callable) -> Tween:
	var running: Dictionary = owner.get_meta(_META_EFFECTS, {}) as Dictionary
	# A GROUP flash runs beside the cell's PLACE effect (it starts after it),
	# so it has its own slot; any other effect ends both of the cell's.
	var key: int = _effect_key(effect)
	var keys: Array[int] = [key]
	if effect.kind != CellEffect.Kind.GROUP:
		keys.append(_GROUP_KEY_BASE + effect.cell)
	for old_key: int in keys:
		var old: Tween = running.get(old_key, null) as Tween
		if old != null and old.is_valid():
			_finish_tween(old)
	var curve: StringName = _effect_curve(effect.kind)
	var tween: Tween = _tween_for(owner)
	effect.progress = 0.0
	var delay: float = effect_delay(effect)
	if delay > 0.0:
		tween.tween_interval(delay)
	# Weak references to owner, so no lambda captures a node that may be freed
	# while its SceneTree tween still runs. Once owner is gone, on_step is not
	# called: it redraws owner's layer.
	var owner_ref: WeakRef = weakref(owner)
	var step: Callable = func(value: float) -> void:
		effect.progress = value
		if owner_ref.get_ref() != null and on_step.is_valid():
			on_step.call()
	tween.tween_method(step, 0.0, 1.0, effect_duration(effect.kind)).set_trans(trans(curve)).set_ease(ease_of(curve))
	running[key] = tween
	owner.set_meta(_META_EFFECTS, running)
	# A weak reference, so the tween does not keep itself alive through its
	# own signal.
	var mine: WeakRef = weakref(tween)
	tween.finished.connect(func() -> void:
		var target: Node = owner_ref.get_ref() as Node
		if target != null and target.has_meta(_META_EFFECTS):
			var now: Dictionary = target.get_meta(_META_EFFECTS) as Dictionary
			if now.get(key, null) == mine.get_ref():
				now.erase(key))
	return tween


static func _effect_key(effect: CellEffect) -> int:
	return _GROUP_KEY_BASE + effect.cell if effect.kind == CellEffect.Kind.GROUP else effect.cell


static func _effect_curve(kind: int) -> StringName:
	match kind:
		CellEffect.Kind.GROUP:
			return &"GROUP_FLASH"
		CellEffect.Kind.PLACE:
			return &"PLACE"
		CellEffect.Kind.ERASE:
			return &"ERASE"
		CellEffect.Kind.CROSS:
			return &"CROSS"
		CellEffect.Kind.RESTORE:
			return &"RESTORE"
		_:
			return &"COMPLETE_WAVE"


## A tween bound to node, so it pauses and ends with it. A node outside the
## tree gets a tween on the SceneTree instead, so the animation still runs
## at once and never waits for the node to be added.
static func _tween_for(node: Node) -> Tween:
	if node.is_inside_tree():
		return node.create_tween()
	return (Engine.get_main_loop() as SceneTree).create_tween()


## The theme type a control looks its styles up under.
static func _type_of(control: Control) -> StringName:
	return control.theme_type_variation if control.theme_type_variation != &"" else StringName(control.get_class())


static func _is_scrim(node: CanvasItem) -> bool:
	var control: Control = node as Control
	return control != null and control.theme_type_variation == ThemeFactory.SCRIM


static func _center_pivot(node: CanvasItem) -> void:
	var control: Control = node as Control
	if control != null:
		control.pivot_offset = control.size * 0.5


## Finishes the tween stored on node under key, so its end state shows now.
static func _finish(node: Object, key: StringName) -> void:
	if not node.has_meta(key):
		return
	var tween: Tween = node.get_meta(key) as Tween
	node.remove_meta(key)
	if tween != null and tween.is_valid():
		_finish_tween(tween)


static func _finish_tween(tween: Tween) -> void:
	# A step longer than any animation runs every tweener and callback to its end.
	tween.custom_step(3600.0)
	if tween.is_valid():
		tween.kill()
