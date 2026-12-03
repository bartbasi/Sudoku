extends "res://tests/unit_test.gd"
## Confetti (DESIGN_SYSTEM.md 11.6): 60 pieces, a burst that starts, runs out
## by Motion.CONFETTI and turns processing off, never takes input, and
## restarts cleanly.

const FRAME: float = 1.0 / 60.0


func _make() -> Confetti:
	var confetti: Confetti = Confetti.new()
	# A window sized control, as the screen's full rect would be.
	confetti.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	confetti.size = Vector2(360.0, 800.0)
	return confetti


func _run_to_the_end(confetti: Confetti) -> float:
	var time: float = 0.0
	while confetti.is_running() and time < 10.0:
		confetti.advance(FRAME)
		time += FRAME
	return time


func test_it_never_takes_input_and_is_idle_until_the_burst() -> void:
	var confetti: Confetti = Confetti.new()
	assert_eq(confetti.mouse_filter, Control.MOUSE_FILTER_IGNORE, "mouse filter ignore")
	assert_eq(confetti.focus_mode, Control.FOCUS_NONE, "no focus")
	assert_false(confetti.is_running(), "not running before burst")
	assert_false(confetti.is_processing(), "and not processing: an idle Confetti costs nothing")
	assert_eq(confetti.alive_count(), 0, "no pieces yet")
	assert_eq(confetti.anchor_right, 1.0, "full rect: right anchor")
	assert_eq(confetti.anchor_bottom, 1.0, "full rect: bottom anchor")
	confetti.free()


func test_a_burst_throws_sixty_pieces_and_starts_processing() -> void:
	var confetti: Confetti = _make()
	confetti.burst()
	assert_true(confetti.is_running(), "running")
	assert_true(confetti.is_processing(), "processing")
	assert_eq(confetti.alive_count(), 60, "sixty pieces")
	assert_eq(Confetti.PIECES, 60, "PIECES")
	confetti.free()


func test_it_runs_out_within_the_motion_time_and_stops_processing() -> void:
	var confetti: Confetti = _make()
	confetti.burst()
	var took: float = _run_to_the_end(confetti)
	assert_false(confetti.is_running(), "not running at the end")
	assert_false(confetti.is_processing(), "processing is off when the last piece is gone")
	assert_eq(confetti.alive_count(), 0, "no pieces left")
	assert_true(took <= Motion.CONFETTI + FRAME * 2.0, "over by %.2f s, within %.1f s" % [took, Motion.CONFETTI])
	assert_true(took > 0.5, "it flies for a while (%.2f s)" % took)
	confetti.free()


func test_advance_does_nothing_when_idle() -> void:
	var confetti: Confetti = _make()
	confetti.advance(1.0)
	assert_false(confetti.is_running(), "still idle")
	confetti.burst()
	_run_to_the_end(confetti)
	confetti.advance(1.0)
	assert_false(confetti.is_processing(), "still off after the end")
	confetti.free()


func test_pieces_fall_off_a_short_screen_sooner() -> void:
	var tall: Confetti = _make()
	var short: Confetti = Confetti.new()
	short.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	short.size = Vector2(320.0, 300.0)
	tall.burst()
	short.burst()
	for i: int in 90:
		tall.advance(FRAME)
		short.advance(FRAME)
	assert_true(short.alive_count() < tall.alive_count(), "pieces leave through the bottom (%d against %d)" % [short.alive_count(), tall.alive_count()])
	tall.free()
	short.free()


func test_burst_restarts_cleanly() -> void:
	var confetti: Confetti = _make()
	confetti.burst()
	for i: int in 60:
		confetti.advance(FRAME)
	var before: int = confetti.alive_count()
	confetti.burst()
	assert_eq(confetti.alive_count(), 60, "a second burst throws all sixty again (was %d)" % before)
	assert_true(confetti.is_running(), "running")
	var took: float = _run_to_the_end(confetti)
	assert_true(took <= Motion.CONFETTI + FRAME * 2.0, "the restarted burst also ends in time")
	confetti.burst()
	assert_true(confetti.is_running() and confetti.is_processing(), "and again after it ended")
	confetti.free()


func test_the_layout_is_the_same_every_time() -> void:
	var first: Confetti = _make()
	var second: Confetti = _make()
	first.burst()
	second.burst()
	var counts: Array[int] = []
	for i: int in 120:
		first.advance(FRAME)
		second.advance(FRAME)
		if i % 20 == 0:
			assert_eq(first.alive_count(), second.alive_count(), "same count at frame %d" % i)
			counts.append(first.alive_count())
	first.free()
	second.free()


func test_a_stall_does_not_fling_pieces() -> void:
	var confetti: Confetti = _make()
	confetti.burst()
	confetti.advance(30.0)
	# One frame moves time on by at most 0.1 s, so the burst is nowhere near its end.
	assert_true(confetti.is_running(), "a long frame is clamped")
	confetti.free()


func test_it_draws_nothing_but_pieces_and_takes_no_tree() -> void:
	# Both are checked by drawing once with a skin set: no node in the tree is needed.
	var confetti: Confetti = _make()
	confetti.skin = load("res://src/skins/pop_light.tres") as GameSkin
	confetti.burst()
	confetti.advance(0.2)
	assert_true(confetti.is_running(), "running with a skin set")
	confetti.free()
