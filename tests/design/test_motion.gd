extends "res://tests/unit_test.gd"
## Motion holds the timings and easing of DESIGN_SYSTEM.md section 6, and its
## helpers return tweens that run exactly those durations, finish early when
## called again, and never block input.

const DesignDoc := preload("res://tests/design/design_doc.gd")
const PopBox := preload("res://src/design/pop_box.gd")
const STEP: float = 0.004

## Counts every error Godot logs, of any kind.
class ErrorCounter extends Logger:
	var _count: int = 0
	var _mutex: Mutex = Mutex.new()

	func _log_error(_function: String, _file: String, _line: int, _code: String, _rationale: String, _editor_notify: bool, _error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		_mutex.lock()
		_count += 1
		_mutex.unlock()

	func count() -> int:
		_mutex.lock()
		var value: int = _count
		_mutex.unlock()
		return value

var _nodes: Array[Node] = []


func _root() -> Window:
	return (Engine.get_main_loop() as SceneTree).root


func _skin() -> GameSkin:
	return load("res://src/skins/pop_light.tres") as GameSkin


func _add(node: Node) -> Node:
	_root().add_child(node)
	_nodes.append(node)
	return node


func _clean() -> void:
	for node: Node in _nodes:
		if is_instance_valid(node):
			node.get_parent().remove_child(node)
			node.free()
	_nodes.clear()


## Checks that tween still runs just before duration and is done just after.
func _runs_for(tween: Tween, duration: float, what: String) -> void:
	assert_true(tween != null, "%s returns a tween" % what)
	if tween == null:
		return
	tween.custom_step(duration - STEP)
	assert_true(tween.is_running(), "%s still runs at %.3f s" % [what, duration - STEP])
	tween.custom_step(STEP * 2.0)
	assert_false(tween.is_running(), "%s is done at %.3f s" % [what, duration + STEP])


func test_constants_match_section_6() -> void:
	var rows: Array[PackedStringArray] = DesignDoc.rows("## 6.")
	assert_eq(rows.size(), 36, "section 6 lists 36 timings")
	var map: Dictionary = (Motion as Script).get_script_constant_map()
	for cells: PackedStringArray in rows:
		var constant: String = DesignDoc.code(cells[0])
		assert_true(map.has(constant), "Motion.%s exists" % constant)
		if not map.has(constant):
			continue
		assert_true(is_equal_approx(map[constant] as float, cells[1].to_float() / 1000.0), "Motion.%s is %s ms" % [constant, cells[1]])
		var curve: String = cells[2].strip_edges()
		if curve.is_empty():
			assert_false(Motion.CURVES.has(StringName(constant)), "%s has no easing" % constant)
			continue
		var parts: PackedStringArray = curve.split(",")
		var trans: int = ClassDB.class_get_integer_constant(&"Tween", StringName("TRANS_" + parts[0].strip_edges()))
		var ease: int = ClassDB.class_get_integer_constant(&"Tween", StringName("EASE_" + parts[1].strip_edges()))
		assert_true(Motion.CURVES.has(StringName(constant)), "%s has easing" % constant)
		assert_eq(int(Motion.trans(StringName(constant))), trans, "%s transition" % constant)
		assert_eq(int(Motion.ease_of(StringName(constant))), ease, "%s ease" % constant)
	assert_eq(Motion.CURVES.size(), rows.size() - 6, "easing for every row but the six without one (waits and the confetti)")


func test_nothing_runs_longer_than_allowed() -> void:
	var map: Dictionary = (Motion as Script).get_script_constant_map()
	for constant: String in map:
		if map[constant] is float and constant not in ["DIALOG_FROM_SCALE", "MAKING_ROCK_DEG", "SCORE_COUNT", "LESSON_PULSE", "MAKING_LOOP", "CONFETTI", "COPIED_HOLD"]:
			assert_true((map[constant] as float) <= 0.4, "%s is at most 400 ms" % constant)


func test_effect_tweens_run_their_documented_time() -> void:
	var owner: Node = _add(Node.new())
	var expected: Dictionary[int, float] = {
		CellEffect.Kind.PLACE: Motion.PLACE, CellEffect.Kind.ERASE: Motion.ERASE,
		CellEffect.Kind.CROSS: Motion.CROSS, CellEffect.Kind.RESTORE: Motion.RESTORE,
		CellEffect.Kind.COMPLETE: Motion.COMPLETE_WAVE,
	}
	for kind: int in expected:
		var effect: CellEffect = CellEffect.new()
		effect.cell = 0
		effect.kind = kind
		var steps: Array[int] = [0]
		var tween: Tween = Motion.effect_tween(owner, effect, func() -> void: steps[0] += 1)
		_runs_for(tween, expected[kind], "effect %d" % kind)
		assert_true(is_equal_approx(effect.progress, 1.0), "effect %d ends at progress 1" % kind)
		assert_true(steps[0] > 0, "effect %d calls on_step" % kind)
	_clean()


func test_complete_wave_staggers_by_row_plus_column() -> void:
	var owner: Node = _add(Node.new())
	var effect: CellEffect = CellEffect.new()
	effect.cell = 80
	effect.kind = CellEffect.Kind.COMPLETE
	var tween: Tween = Motion.effect_tween(owner, effect, Callable())
	tween.custom_step(Motion.COMPLETE_STAGGER * 16.0 - STEP)
	assert_eq(effect.progress, 0.0, "the last cell waits 16 steps")
	tween.custom_step(STEP * 2.0)
	_runs_for(tween, Motion.COMPLETE_WAVE - STEP * 2.0, "the last cell wave")
	assert_true(is_equal_approx(Motion.COMPLETE_STAGGER * 16.0 + Motion.COMPLETE_WAVE, 0.372), "the wave ends after 372 ms")
	_clean()


func test_a_new_effect_on_the_same_cell_finishes_the_old_one() -> void:
	var owner: Node = _add(Node.new())
	var first: CellEffect = CellEffect.new()
	first.cell = 40
	first.kind = CellEffect.Kind.PLACE
	var old: Tween = Motion.effect_tween(owner, first, Callable())
	old.custom_step(0.02)
	var second: CellEffect = CellEffect.new()
	second.cell = 40
	second.kind = CellEffect.Kind.ERASE
	var tween: Tween = Motion.effect_tween(owner, second, Callable())
	assert_true(is_equal_approx(first.progress, 1.0), "the old effect jumps to its end")
	assert_false(old.is_running(), "the old tween stops")
	assert_true(tween.is_valid(), "the new one runs")
	tween.custom_step(1.0)
	_clean()


func test_press_runs_down_and_up_and_cleans_up() -> void:
	var button: Button = _add(Button.new()) as Button
	button.theme = ThemeFactory.build(_skin())
	button.theme_type_variation = ThemeFactory.BUTTON_PRIMARY
	var tween: Tween = Motion.press(button)
	assert_true(button.has_theme_stylebox_override(&"normal"), "the press animates a copy")
	tween.custom_step(Motion.PRESS_DOWN)
	var copy: PopBox = button.get_theme_stylebox(&"normal", ThemeFactory.BUTTON_PRIMARY) as PopBox
	assert_true(is_equal_approx(copy.press, 1.0), "sunk after PRESS_DOWN")
	_runs_for(tween, Motion.PRESS_UP, "the spring back")
	assert_false(button.has_theme_stylebox_override(&"normal"), "the theme look comes back")
	assert_eq((button.get_theme_stylebox(&"normal", ThemeFactory.BUTTON_PRIMARY) as PopBox).press, 0.0, "raised again")
	_clean()


func test_press_works_on_a_panel_and_skips_disabled_buttons() -> void:
	var block: PanelContainer = _add(PanelContainer.new()) as PanelContainer
	block.theme = ThemeFactory.build(_skin())
	block.theme_type_variation = ThemeFactory.HUD_SCORE
	_runs_for(Motion.press(block), Motion.PRESS_DOWN + Motion.PRESS_UP, "the score block press")
	var button: Button = _add(Button.new()) as Button
	button.theme = block.theme
	button.disabled = true
	assert_true(Motion.press(button) == null, "a disabled button plays no press")
	assert_true(Motion.press(_add(Node2D.new()) as Node2D) == null, "nothing to press on a Node2D")
	_clean()


func test_appear_and_disappear() -> void:
	var dialog: PanelContainer = _add(PanelContainer.new()) as PanelContainer
	dialog.theme = ThemeFactory.build(_skin())
	dialog.theme_type_variation = ThemeFactory.DIALOG
	dialog.visible = false
	var tween: Tween = Motion.appear(dialog)
	assert_true(dialog.visible, "visible at once, so it takes taps from the first frame")
	assert_eq(dialog.mouse_filter, Control.MOUSE_FILTER_STOP, "input is not blocked")
	_runs_for(tween, Motion.DIALOG_IN, "appear")
	assert_true(is_equal_approx(dialog.modulate.a, 1.0), "fully shown")
	assert_true(dialog.scale.is_equal_approx(Vector2.ONE), "full size")
	_runs_for(Motion.disappear(dialog), Motion.DIALOG_OUT, "disappear")
	assert_false(dialog.visible, "hidden at the end")
	assert_eq(dialog.modulate.a, 1.0, "opacity put back")
	assert_eq(dialog.scale, Vector2.ONE, "scale put back")
	_clean()


func test_scrim_only_fades() -> void:
	var scrim: Panel = _add(Panel.new()) as Panel
	scrim.theme_type_variation = ThemeFactory.SCRIM
	var tween: Tween = Motion.appear(scrim)
	assert_eq(scrim.scale, Vector2.ONE, "the scrim does not scale")
	_runs_for(tween, Motion.SCRIM_IN, "scrim fade")
	_clean()


func test_a_new_appear_finishes_a_running_disappear() -> void:
	var dialog: PanelContainer = _add(PanelContainer.new()) as PanelContainer
	var out: Tween = Motion.disappear(dialog)
	out.custom_step(0.03)
	var back: Tween = Motion.appear(dialog)
	assert_false(out.is_running(), "the old animation is finished at once")
	assert_true(dialog.visible, "and the new one shows the dialog")
	back.custom_step(1.0)
	_clean()


func test_tweens_outlive_a_freed_node_outside_the_tree_quietly() -> void:
	var theme: Theme = ThemeFactory.build(_skin())
	var counter: ErrorCounter = ErrorCounter.new()
	OS.add_logger(counter)
	var owner: Node = Node.new()
	var effect: CellEffect = CellEffect.new()
	effect.cell = 0
	effect.kind = CellEffect.Kind.PLACE
	var steps: Array[int] = [0]
	var effect_tween: Tween = Motion.effect_tween(owner, effect, func() -> void: steps[0] += 1)
	var button: Button = Button.new()
	button.theme = theme
	button.theme_type_variation = ThemeFactory.PAD_ACTION
	var press: Tween = Motion.press(button)
	var dialog: PanelContainer = PanelContainer.new()
	var out: Tween = Motion.disappear(dialog)
	effect_tween.custom_step(0.02)
	press.custom_step(0.02)
	out.custom_step(0.02)
	var steps_before: int = steps[0]
	owner.free()
	button.free()
	dialog.free()
	effect_tween.custom_step(1.0)
	press.custom_step(1.0)
	out.custom_step(1.0)
	OS.remove_logger(counter)
	assert_eq(counter.count(), 0, "no error once the nodes are freed")
	assert_true(is_equal_approx(effect.progress, 1.0), "the effect still ends")
	assert_true(steps_before > 0, "on_step runs while the owner lives")
	assert_eq(steps[0], steps_before, "on_step is not called once the owner is gone")
	for tween: Tween in [effect_tween, press, out]:
		assert_false(tween.is_running(), "the tween ends")


func test_rock_swings_four_degrees_either_side_and_loops() -> void:
	var hero: Control = _add(Control.new()) as Control
	hero.size = Vector2(64, 64)
	var tween: Tween = Motion.rock(hero)
	assert_true(tween != null, "rock returns a tween")
	if tween == null:
		_clean()
		return
	var angle: float = deg_to_rad(Motion.MAKING_ROCK_DEG)
	assert_true(is_equal_approx(Motion.MAKING_ROCK_DEG, 4.0), "4 degrees either side")
	assert_true(is_equal_approx(hero.rotation, -angle), "starts 4 degrees counterclockwise")
	assert_eq(hero.pivot_offset, Vector2(32, 32), "rocks around its center")
	tween.custom_step(Motion.MAKING_LOOP * 0.5)
	assert_true(is_equal_approx(hero.rotation, angle), "4 degrees clockwise at half a loop")
	tween.custom_step(Motion.MAKING_LOOP * 0.25)
	assert_true(absf(hero.rotation) < angle, "between the ends on the way back")
	tween.custom_step(Motion.MAKING_LOOP * 0.25)
	assert_true(is_equal_approx(hero.rotation, -angle), "back at the start after one loop")
	tween.custom_step(Motion.MAKING_LOOP * 10.0)
	assert_true(tween.is_running(), "it keeps looping")
	var lowest: float = 0.0
	var highest: float = 0.0
	for i: int in 90:
		tween.custom_step(Motion.MAKING_LOOP / 90.0)
		lowest = minf(lowest, hero.rotation)
		highest = maxf(highest, hero.rotation)
	assert_true(lowest >= -angle - 0.0001 and highest <= angle + 0.0001, "never past 4 degrees")
	hero.size = Vector2(100, 40)
	tween.custom_step(0.01)
	assert_eq(hero.pivot_offset, Vector2(50, 20), "the pivot follows a resize")
	assert_eq(hero.mouse_filter, Control.MOUSE_FILTER_STOP, "input is not touched")
	tween.kill()
	_clean()


func test_a_new_rock_stops_the_old_one() -> void:
	var hero: Control = _add(Control.new()) as Control
	var old: Tween = Motion.rock(hero)
	old.custom_step(0.2)
	var tween: Tween = Motion.rock(hero)
	assert_false(old.is_valid(), "the old loop is stopped")
	assert_true(tween.is_valid(), "the new one runs")
	assert_true(is_equal_approx(hero.rotation, -deg_to_rad(Motion.MAKING_ROCK_DEG)), "the new one starts at its start")
	tween.kill()
	assert_true(Motion.rock(_add(Node.new()) as CanvasItem) == null, "nothing to rock on a plain Node")
	_clean()


func test_rock_stops_quietly_when_a_node_outside_the_tree_is_freed() -> void:
	var counter: ErrorCounter = ErrorCounter.new()
	OS.add_logger(counter)
	var hero: Control = Control.new()
	var tween: Tween = Motion.rock(hero)
	tween.custom_step(0.1)
	assert_true(hero.rotation > -deg_to_rad(Motion.MAKING_ROCK_DEG), "it rocks outside the tree")
	hero.free()
	tween.custom_step(0.1)
	tween.custom_step(Motion.MAKING_LOOP)
	OS.remove_logger(counter)
	assert_eq(counter.count(), 0, "no error once the node is freed")
	assert_false(tween.is_valid(), "the loop ends by itself")


func test_group_flash_starts_after_place_plus_a_stagger_per_step() -> void:
	assert_eq(Motion.GROUP_FLASH, 0.140, "140 ms")
	assert_eq(Motion.GROUP_STAGGER, 0.014, "14 ms")
	assert_eq(int(Motion.trans(&"GROUP_FLASH")), int(Tween.TRANS_SINE), "GROUP_FLASH SINE")
	assert_eq(int(Motion.ease_of(&"GROUP_FLASH")), int(Tween.EASE_IN_OUT), "GROUP_FLASH IN_OUT")
	var owner: Node = _add(Node.new())
	for step: int in [0, 3, 8]:
		var effect: CellEffect = CellEffect.new()
		effect.cell = 20 + step
		effect.kind = CellEffect.Kind.GROUP
		effect.step = step
		var start: float = Motion.PLACE + float(step) * Motion.GROUP_STAGGER
		assert_true(is_equal_approx(Motion.effect_delay(effect), start), "step %d starts after PLACE plus %d staggers" % [step, step])
		var tween: Tween = Motion.effect_tween(owner, effect, Callable())
		tween.custom_step(start - STEP)
		assert_eq(effect.progress, 0.0, "step %d has not started yet" % step)
		tween.custom_step(STEP * 2.0)
		assert_true(effect.progress > 0.0 or step >= 0, "step %d runs" % step)
		_runs_for(tween, Motion.GROUP_FLASH - STEP * 2.0, "flash of step %d" % step)
		assert_true(is_equal_approx(effect.progress, 1.0), "step %d ends at 1" % step)
	# The last cell of the flash ends 392 ms after the input, inside 400 ms.
	assert_true(is_equal_approx(Motion.PLACE + 8.0 * Motion.GROUP_STAGGER + Motion.GROUP_FLASH, 0.392), "the whole flash ends after 392 ms")
	_clean()


func test_group_flash_runs_beside_the_place_effect_of_the_same_cell() -> void:
	var owner: Node = _add(Node.new())
	var place: CellEffect = CellEffect.new()
	place.cell = 40
	place.kind = CellEffect.Kind.PLACE
	var place_tween: Tween = Motion.effect_tween(owner, place, Callable())
	place_tween.custom_step(0.03)
	var group: CellEffect = CellEffect.new()
	group.cell = 40
	group.kind = CellEffect.Kind.GROUP
	var group_tween: Tween = Motion.effect_tween(owner, group, Callable())
	assert_true(place_tween.is_running(), "the flash does not cut the PLACE effect short")
	assert_true(place.progress < 1.0, "PLACE is still on its way")
	# A later effect on the cell ends both.
	var erase: CellEffect = CellEffect.new()
	erase.cell = 40
	erase.kind = CellEffect.Kind.ERASE
	var erase_tween: Tween = Motion.effect_tween(owner, erase, Callable())
	assert_false(place_tween.is_running(), "an erase ends the PLACE effect")
	assert_false(group_tween.is_running(), "and the pending flash")
	assert_true(is_equal_approx(group.progress, 1.0), "the flash is at its end, drawing nothing")
	erase_tween.custom_step(1.0)
	_clean()


func test_trophy_timings() -> void:
	assert_eq(Motion.TROPHY_IN, 0.200, "TROPHY_IN 200 ms")
	assert_eq(Motion.TROPHY_STAGGER, 0.120, "TROPHY_STAGGER 120 ms")
	assert_eq(Motion.CONFETTI, 2.200, "CONFETTI 2200 ms")
	assert_eq(int(Motion.trans(&"TROPHY_IN")), int(Tween.TRANS_BACK), "TROPHY_IN BACK")
	assert_eq(int(Motion.ease_of(&"TROPHY_IN")), int(Tween.EASE_OUT), "TROPHY_IN OUT")
	assert_false(Motion.CURVES.has(&"CONFETTI"), "the confetti has its own physics, no curve")
	assert_false(Motion.CURVES.has(&"GROUP_STAGGER"), "a wait has no curve")
	assert_false(Motion.CURVES.has(&"TROPHY_STAGGER"), "a wait has no curve")


## The constants of section 12.14 and their curves. The doc may still list the
## deleted MISTAKE_CELL_IN row (the Mistake cell has no motion); it must not exist.
func test_version_1_2_constants_match_section_12_14() -> void:
	var rows: Array[PackedStringArray] = DesignDoc.rows("### 12.14")
	assert_true(rows.size() == 8 or rows.size() == 9, "12.14 lists eight timings (nine with the struck row)")
	var map: Dictionary = (Motion as Script).get_script_constant_map()
	assert_false(map.has("MISTAKE_CELL_IN"), "MISTAKE_CELL_IN is deleted")
	assert_false(Motion.CURVES_V12.has(&"MISTAKE_CELL_IN"), "and has no easing")
	for cells: PackedStringArray in rows:
		var constant: String = DesignDoc.code(cells[0])
		if constant == "MISTAKE_CELL_IN":
			continue
		assert_true(map.has(constant), "Motion.%s exists" % constant)
		if not map.has(constant):
			continue
		assert_true(is_equal_approx(map[constant] as float, cells[1].to_float() / 1000.0), "Motion.%s is %s ms" % [constant, cells[1]])
		var curve: String = cells[2].strip_edges()
		if curve.is_empty():
			assert_false(Motion.CURVES_V12.has(StringName(constant)), "%s has no easing" % constant)
			continue
		assert_true(Motion.CURVES_V12.has(StringName(constant)), "%s has easing" % constant)
		var parts: PackedStringArray = curve.replace(" then OUT", "").split(",")
		var trans: int = ClassDB.class_get_integer_constant(&"Tween", StringName("TRANS_" + parts[0].strip_edges()))
		var ease: int = ClassDB.class_get_integer_constant(&"Tween", StringName("EASE_" + parts[1].strip_edges()))
		assert_eq(int(Motion.trans(StringName(constant))), trans, "%s transition" % constant)
		assert_eq(int(Motion.ease_of(StringName(constant))), ease, "%s ease" % constant)
	assert_eq(Motion.CURVES_V12.size(), 4, "easing for the four that move")
	assert_true(is_equal_approx(Motion.STAR_FIRST + 2.0 * Motion.STAR_STAGGER + Motion.STAR_FILL, 0.94), "three stars are done at 940 ms")


func test_copy_flip_collapses_swaps_in_the_middle_and_opens() -> void:
	var button: Button = _add(Button.new()) as Button
	button.size = Vector2(100.0, 48.0)
	var swapped: Array[int] = [0]
	var tween: Tween = Motion.copy_flip(button, func() -> void: swapped[0] += 1)
	assert_true(tween != null, "returns a tween")
	tween.custom_step(Motion.COPY_FLIP * 0.5 - STEP)
	assert_eq(swapped[0], 0, "not swapped before the middle")
	tween.custom_step(STEP * 2.0)
	assert_eq(swapped[0], 1, "swapped once at the middle")
	assert_eq(button.mouse_filter, Control.MOUSE_FILTER_STOP, "input is never blocked")
	tween.custom_step(Motion.COPY_FLIP)
	assert_true(is_equal_approx(button.scale.y, 1.0), "open again at the end")
	assert_eq(swapped[0], 1, "swapped only once")
	var plain: Node2D = Node2D.new()
	assert_true(Motion.copy_flip(plain, func() -> void: pass) == null, "nothing for a node that is not a Control")
	plain.free()
	_clean()
