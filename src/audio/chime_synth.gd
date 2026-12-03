class_name ChimeSynth
extends RefCounted
## Builds the group chime and the win fanfare in code. No audio files.
##
## Every note is a soft bell: a sine with two quiet overtones, a raised
## cosine attack so there is no click, and an exponential decay. Notes are
## mixed into one buffer, scaled so the loudest sample hits the sound's peak
## level, and faded to exactly zero at the end. Nothing is random, so the
## same call always gives the same bytes.

## Group chime: two rising notes, D6 then G6 (a fourth apart).
const GROUP_LENGTH_SEC: float = 0.21
const GROUP_NOTE_1_HZ: float = 1174.66
const GROUP_NOTE_2_HZ: float = 1567.98
const GROUP_NOTE_2_START_SEC: float = 0.075
const GROUP_DECAY_PER_SEC: float = 24.0
## About minus 10.5 dBFS, under the click (0.45) so it never annoys.
const GROUP_PEAK: float = 0.30

## Win fanfare: a rising C major run, C5 E5 G5 C6, the last one rings out.
const WIN_LENGTH_SEC: float = 0.95
const WIN_NOTE_HZ: Array[float] = [523.25, 659.25, 783.99, 1046.50]
const WIN_NOTE_START_SEC: Array[float] = [0.0, 0.11, 0.22, 0.33]
const WIN_RUN_DECAY_PER_SEC: float = 9.0
const WIN_LAST_DECAY_PER_SEC: float = 4.2
## About minus 5 dBFS. Two overlapping fanfares are not expected.
const WIN_PEAK: float = 0.55

const ATTACK_SEC: float = 0.008
const FADE_SEC: float = 0.02
const OVERTONE_2_GAIN: float = 0.25
const OVERTONE_3_GAIN: float = 0.08


static func build_group(mix_rate: int = 44100) -> AudioStreamWAV:
	var rate: int = maxi(mix_rate, 8000)
	var count: int = int(round(GROUP_LENGTH_SEC * rate))
	var mix: PackedFloat32Array = _silence(count)
	_add_note(mix, rate, 0.0, GROUP_NOTE_1_HZ, GROUP_DECAY_PER_SEC, 1.0)
	_add_note(mix, rate, GROUP_NOTE_2_START_SEC, GROUP_NOTE_2_HZ, GROUP_DECAY_PER_SEC, 1.0)
	return _finish(mix, rate, GROUP_PEAK)


static func build_win(mix_rate: int = 44100) -> AudioStreamWAV:
	var rate: int = maxi(mix_rate, 8000)
	var count: int = int(round(WIN_LENGTH_SEC * rate))
	var mix: PackedFloat32Array = _silence(count)
	var last: int = WIN_NOTE_HZ.size() - 1
	for n: int in WIN_NOTE_HZ.size():
		var decay: float = WIN_LAST_DECAY_PER_SEC if n == last else WIN_RUN_DECAY_PER_SEC
		_add_note(mix, rate, WIN_NOTE_START_SEC[n], WIN_NOTE_HZ[n], decay, 1.0)
	# The ending note gets a quiet fifth above it so it rings fuller.
	_add_note(mix, rate, WIN_NOTE_START_SEC[last], WIN_NOTE_HZ[last] * 1.5, WIN_LAST_DECAY_PER_SEC, 0.35)
	return _finish(mix, rate, WIN_PEAK)


static func _silence(count: int) -> PackedFloat32Array:
	var mix: PackedFloat32Array = PackedFloat32Array()
	mix.resize(count)
	return mix


## Adds one soft bell note into the mix, starting at start_sec.
static func _add_note(mix: PackedFloat32Array, rate: int, start_sec: float, freq: float, decay: float, gain: float) -> void:
	var first: int = int(round(start_sec * rate))
	var attack: int = maxi(1, int(round(ATTACK_SEC * rate)))
	for i: int in range(first, mix.size()):
		var k: int = i - first
		var t: float = float(k) / rate
		var phase: float = TAU * freq * t
		var tone: float = sin(phase) + OVERTONE_2_GAIN * sin(2.0 * phase) + OVERTONE_3_GAIN * sin(3.0 * phase)
		var env: float = exp(-decay * t)
		if k < attack:
			env *= 0.5 - 0.5 * cos(PI * float(k) / float(attack))
		mix[i] += gain * tone * env


## Fades the end to zero, scales to the peak level and packs 16 bit samples.
static func _finish(mix: PackedFloat32Array, rate: int, peak: float) -> AudioStreamWAV:
	var count: int = mix.size()
	var fade: int = maxi(1, int(round(FADE_SEC * rate)))
	var loudest: float = 0.0
	for i: int in count:
		var from_end: int = count - 1 - i
		if from_end < fade:
			mix[i] *= 0.5 - 0.5 * cos(PI * float(from_end) / float(fade))
		loudest = maxf(loudest, absf(mix[i]))

	var gain: float = peak / loudest if loudest > 0.0 else 0.0
	var data: PackedByteArray = PackedByteArray()
	data.resize(count * 2)
	for i: int in count:
		var sample: int = clampi(int(round(mix[i] * gain * 32767.0)), -32767, 32767)
		data.encode_s16(i * 2, sample)

	var stream: AudioStreamWAV = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.stereo = false
	stream.loop_mode = AudioStreamWAV.LOOP_DISABLED
	stream.data = data
	return stream
