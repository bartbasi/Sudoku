extends "res://tests/unit_test.gd"
## The group chime and the win fanfare: format, length, level, soft start,
## silent end, determinism, and the service gating both on the toggle.

const AudioService := preload("res://src/audio/audio_service.gd")
const FULL_SCALE: int = 32767


func _samples(stream: AudioStreamWAV) -> PackedInt32Array:
	var out: PackedInt32Array = PackedInt32Array()
	var count: int = stream.data.size() / 2
	out.resize(count)
	for i: int in count:
		out[i] = stream.data.decode_s16(i * 2)
	return out


func _peak(samples: PackedInt32Array, from: int, to: int) -> int:
	var best: int = 0
	for i: int in range(from, to):
		best = maxi(best, absi(samples[i]))
	return best


func _rms(samples: PackedInt32Array) -> float:
	var sum: float = 0.0
	for s: int in samples:
		sum += float(s) * float(s)
	return sqrt(sum / float(samples.size())) / FULL_SCALE


func _ms(stream: AudioStreamWAV, rate: int) -> float:
	return 1000.0 * float(stream.data.size() / 2) / float(rate)


func _all_streams(rate: int) -> Array[AudioStreamWAV]:
	return [ChimeSynth.build_group(rate), ChimeSynth.build_win(rate)]


func test_format_is_16_bit_mono_one_shot() -> void:
	for stream: AudioStreamWAV in _all_streams(44100):
		assert_eq(stream.format, AudioStreamWAV.FORMAT_16_BITS, "format")
		assert_eq(stream.mix_rate, 44100, "mix rate")
		assert_false(stream.stereo, "mono")
		assert_eq(stream.loop_mode, AudioStreamWAV.LOOP_DISABLED, "no loop")
		assert_eq(stream.data.size() % 2, 0, "whole samples")


func test_lengths_are_in_range() -> void:
	for rate: int in [22050, 44100, 48000]:
		var group: AudioStreamWAV = ChimeSynth.build_group(rate)
		var win: AudioStreamWAV = ChimeSynth.build_win(rate)
		assert_eq(group.mix_rate, rate, "group mix rate %d" % rate)
		assert_eq(win.mix_rate, rate, "win mix rate %d" % rate)
		assert_true(_ms(group, rate) >= 150.0 and _ms(group, rate) <= 260.0, "group %.1f ms at %d" % [_ms(group, rate), rate])
		assert_true(_ms(win, rate) >= 600.0 and _ms(win, rate) <= 1100.0, "win %.1f ms at %d" % [_ms(win, rate), rate])


func test_peak_below_full_scale_with_headroom() -> void:
	for stream: AudioStreamWAV in _all_streams(44100):
		var samples: PackedInt32Array = _samples(stream)
		var peak: int = _peak(samples, 0, samples.size())
		assert_true(peak < FULL_SCALE, "peak %d below full scale" % peak)
		assert_true(peak <= int(FULL_SCALE * 0.6), "peak %d leaves headroom" % peak)
		assert_true(peak >= FULL_SCALE / 5, "peak %d loud enough to hear" % peak)


func test_start_is_soft() -> void:
	for stream: AudioStreamWAV in _all_streams(44100):
		var samples: PackedInt32Array = _samples(stream)
		var peak: int = _peak(samples, 0, samples.size())
		assert_eq(samples[0], 0, "first sample is silent")
		assert_true(_peak(samples, 0, 44) < peak / 4, "first ms is quiet")
		for i: int in range(1, 200):
			assert_true(absi(samples[i] - samples[i - 1]) < peak / 4, "no step at sample %d" % i)


func test_tail_ends_at_silence() -> void:
	for stream: AudioStreamWAV in _all_streams(44100):
		var samples: PackedInt32Array = _samples(stream)
		var peak: int = _peak(samples, 0, samples.size())
		assert_eq(samples[samples.size() - 1], 0, "last sample is silent")
		assert_true(_peak(samples, samples.size() - 44, samples.size()) < peak / 20, "last ms is near silence")


func test_deterministic() -> void:
	assert_eq(ChimeSynth.build_group().data, ChimeSynth.build_group().data, "group")
	assert_eq(ChimeSynth.build_win().data, ChimeSynth.build_win().data, "win")


func test_group_is_quieter_than_win() -> void:
	var group: PackedInt32Array = _samples(ChimeSynth.build_group())
	var win: PackedInt32Array = _samples(ChimeSynth.build_win())
	assert_true(_peak(group, 0, group.size()) < _peak(win, 0, win.size()), "group peak below win peak")
	assert_true(_rms(group) < _rms(win), "group rms below win rms")
	var click: PackedInt32Array = _samples(ClickSynth.build())
	assert_true(_peak(group, 0, group.size()) <= _peak(click, 0, click.size()), "group not louder than the click")


func test_levels_report() -> void:
	# Printed so a reader can judge the sounds without hearing them.
	for name: String in ["group", "win"]:
		var stream: AudioStreamWAV = ChimeSynth.build_group() if name == "group" else ChimeSynth.build_win()
		var samples: PackedInt32Array = _samples(stream)
		print("  %s: %.1f ms, peak %.3f, rms %.3f" % [name, _ms(stream, 44100), float(_peak(samples, 0, samples.size())) / FULL_SCALE, _rms(samples)])
	assert_true(true, "reported")


func _make_in_tree() -> Node:
	var service: Node = AudioService.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(service)
	return service


func _drop(service: Node) -> void:
	if service.is_inside_tree():
		service.get_parent().remove_child(service)
	service.free()


func test_service_gates_group_and_win_on_enabled() -> void:
	var service: Node = _make_in_tree()
	service.set("enabled", false)
	for i: int in 3:
		service.call("play_group")
		service.call("play_win")
	assert_eq(service.get("_group_requests"), 0, "no group chime when off")
	assert_eq(service.get("_win_requests"), 0, "no fanfare when off")
	assert_false((service.get("_group_player") as AudioStreamPlayer).playing, "group silent when off")
	assert_false((service.get("_win_player") as AudioStreamPlayer).playing, "win silent when off")
	service.set("enabled", true)
	service.call("play_group")
	service.call("play_win")
	assert_eq(service.get("_group_requests"), 1, "group counted when on")
	assert_eq(service.get("_win_requests"), 1, "win counted when on")
	_drop(service)


func test_service_streams_are_built_once() -> void:
	var service: Node = _make_in_tree()
	var group: AudioStreamPlayer = service.get("_group_player") as AudioStreamPlayer
	var win: AudioStreamPlayer = service.get("_win_player") as AudioStreamPlayer
	assert_true(group.stream is AudioStreamWAV and win.stream is AudioStreamWAV, "synthesized streams")
	var group_stream: AudioStream = group.stream
	for i: int in 10:
		service.call("play_group")
	assert_true(group.stream == group_stream, "same stream reused")
	assert_eq(service.get_child_count(), 3, "no nodes added by playing")
	_drop(service)


func test_calls_outside_tree_are_safe() -> void:
	var service: Node = AudioService.new()
	service.call("play_group")
	service.call("play_win")
	assert_false((service.get("_group_player") as AudioStreamPlayer).playing, "group not playing")
	assert_false((service.get("_win_player") as AudioStreamPlayer).playing, "win not playing")
	service.free()
