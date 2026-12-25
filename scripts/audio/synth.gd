class_name Synth
extends RefCounted
## A tiny offline synthesizer: renders original placeholder sounds and music
## from simple "voices" (an oscillator with a pitch sweep, an envelope, and
## optional noise, vibrato and low-pass filter) into 16-bit WAV streams.
## No audio files are needed until final sound assets exist.

const MIX_RATE := 22050

enum Wave { SINE, TRIANGLE, SAW, SQUARE, NOISE }


## One sound event: start time, length and timbre.
class Voice:
	var wave: int = Wave.SINE
	var start: float = 0.0
	var duration: float = 0.2
	var freq: float = 440.0
	## Pitch at the end of the voice (exponential sweep); 0 = no sweep.
	var freq_end: float = 0.0
	var volume: float = 0.5
	var attack: float = 0.005
	## Exponential decay rate after the attack (larger = shorter); 0 = sustain.
	var decay: float = 6.0
	## Fade-out at the very end, seconds.
	var release: float = 0.02
	## Share of white noise mixed into the tone.
	var noise: float = 0.0
	var vibrato_rate: float = 0.0
	var vibrato_depth: float = 0.0  # fraction of the pitch
	## One-pole low-pass coefficient (1 = off, small = darker).
	var lowpass: float = 1.0
	## Second oscillator detuned by this factor (0 = none), for warmth.
	var detune: float = 0.0


static func voice(wave: int, start: float, duration: float, freq: float, volume: float,
		decay := 6.0, freq_end := 0.0) -> Voice:
	var v := Voice.new()
	v.wave = wave
	v.start = start
	v.duration = duration
	v.freq = freq
	v.volume = volume
	v.decay = decay
	v.freq_end = freq_end
	return v


## Equal-tempered note frequency; 0 = A4 (440 Hz).
static func note(semitones_from_a4: float) -> float:
	return 440.0 * pow(2.0, semitones_from_a4 / 12.0)


## Mixes voices into a buffer of [param length] seconds. With [param wrap]
## voices running past the end continue at the start (seamless loops).
static func render(voices: Array, length: float, wrap := false) -> PackedFloat32Array:
	var total := int(length * MIX_RATE)
	var buffer := PackedFloat32Array()
	buffer.resize(total)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1234
	for v: Voice in voices:
		_render_voice(v, buffer, total, wrap, rng)
	return buffer


static func _render_voice(v: Voice, buffer: PackedFloat32Array, total: int, wrap: bool,
		rng: RandomNumberGenerator) -> void:
	var count := int(v.duration * MIX_RATE)
	var first := int(v.start * MIX_RATE)
	var phase := 0.0
	var phase2 := 0.0
	var filtered := 0.0
	var dt := 1.0 / MIX_RATE
	var sweep := v.freq_end > 0.0 and not is_equal_approx(v.freq_end, v.freq)
	var ratio := v.freq_end / v.freq if sweep else 1.0
	for i in count:
		var index := first + i
		if index >= total:
			if not wrap:
				break
			index %= total
		var t := i * dt
		var progress := float(i) / count
		var freq := v.freq * (pow(ratio, progress) if sweep else 1.0)
		if v.vibrato_rate > 0.0:
			freq *= 1.0 + v.vibrato_depth * sin(TAU * v.vibrato_rate * t)
		phase = fmod(phase + freq * dt, 1.0)
		var sample := _osc(v.wave, phase, rng)
		if v.detune > 0.0:
			phase2 = fmod(phase2 + freq * v.detune * dt, 1.0)
			sample = (sample + _osc(v.wave, phase2, rng)) * 0.5
		if v.noise > 0.0:
			sample = sample * (1.0 - v.noise) + rng.randf_range(-1.0, 1.0) * v.noise
		if v.lowpass < 1.0:
			filtered += (sample - filtered) * v.lowpass
			sample = filtered
		var env := minf(t / v.attack, 1.0) if v.attack > 0.0 else 1.0
		if v.decay > 0.0 and t > v.attack:
			env *= exp(-(t - v.attack) * v.decay)
		var left := v.duration - t
		if left < v.release:
			env *= maxf(left / v.release, 0.0)
		buffer[index] += sample * env * v.volume


static func _osc(wave: int, phase: float, rng: RandomNumberGenerator) -> float:
	match wave:
		Wave.SINE:
			return sin(TAU * phase)
		Wave.TRIANGLE:
			return 4.0 * absf(phase - 0.5) - 1.0
		Wave.SAW:
			return 2.0 * phase - 1.0
		Wave.SQUARE:
			return 1.0 if phase < 0.5 else -1.0
		_:
			return rng.randf_range(-1.0, 1.0)


## Converts a mixed buffer to a 16-bit mono WAV stream, normalising peaks.
static func to_stream(buffer: PackedFloat32Array, loop := false, peak := 0.9) -> AudioStreamWAV:
	var loudest := 0.0
	for sample in buffer:
		loudest = maxf(loudest, absf(sample))
	var gain := peak / loudest if loudest > peak else 1.0
	var bytes := PackedByteArray()
	bytes.resize(buffer.size() * 2)
	for i in buffer.size():
		bytes.encode_s16(i * 2, clampi(int(buffer[i] * gain * 32767.0), -32768, 32767))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	stream.stereo = false
	stream.data = bytes
	if loop:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = buffer.size()
	return stream
