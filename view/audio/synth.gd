@tool
class_name Synth
extends RefCounted

const RATE := 22050
const MUSIC_RATE := 16000
const SCALES := [
	[0, 2, 4, 7, 9, 12, 14, 16],
	[0, 2, 4, 6, 7, 9, 11, 12],
	[0, 2, 3, 5, 7, 9, 10, 12],
	[0, 2, 3, 7, 8, 10, 12, 15],
]
const ROOTS := [60, 65, 62, 57]
const CHORDS := [[0, 4, 7], [5, 9, 12], [7, 11, 14], [3, 7, 10]]
const TEMPO := [0.25, 0.22, 0.3, 0.38]


static func note_hz(midi: float) -> float:
	return 440.0 * pow(2.0, (midi - 69.0) / 12.0)


static func wav(samples: PackedFloat32Array, rate: int, loop: bool) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = rate
	s.stereo = false
	s.data = bytes
	if loop:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_end = samples.size()
	return s


static func effect(name: String) -> AudioStreamWAV:
	var r := RandomNumberGenerator.new()
	r.seed = name.hash()
	var out := PackedFloat32Array()
	match name:
		"click":
			out = _tone(1200.0, 600.0, 0.045, "square", 0.25, r)
		"build":
			out = _tone(523.0, 523.0, 0.09, "tri", 0.4, r) + _tone(784.0, 784.0, 0.14, "tri", 0.4, r)
		"research":
			for k in 4:
				out += _tone(note_hz(72 + [0, 4, 7, 12][k]), note_hz(72 + [0, 4, 7, 12][k]), 0.11, "sine", 0.4, r)
		"wonder", "fanfare":
			out = _chord([60, 64, 67, 72] if name == "wonder" else [67, 71, 74, 79], 1.2, "saw", 0.22)
		"contest":
			out = _bell(note_hz(79), 0.7, 0.35)
		"chime":
			out = _bell(note_hz(76), 0.9, 0.3)
		"boom", "impact":
			out = _noise(0.6 if name == "boom" else 0.9, 0.08, 0.5, r)
		"nuke":
			out = _noise(2.2, 0.03, 0.7, r)
		"laser", "shot":
			out = _tone(1900.0, 260.0, 0.3 if name == "laser" else 0.08, "square", 0.22, r)
		"kinetic":
			out = _tone(200.0, 900.0, 0.25, "saw", 0.2, r) + _noise(0.5, 0.1, 0.5, r)
		"wave", "power":
			out = _tone(300.0, 1200.0, 0.7, "sine", 0.3, r)
		"space_battle":
			for k in 5:
				out += _tone(2200.0 - k * 150.0, 500.0, 0.09, "square", 0.18, r)
				out += _silence(0.05)
			out += _noise(0.4, 0.15, 0.35, r)
	return wav(out, RATE, false)


static func _silence(dur: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(dur * RATE))
	return out


static func _osc(kind: String, phase: float) -> float:
	var f := fmod(phase, 1.0)
	match kind:
		"square":
			return 1.0 if f < 0.5 else -1.0
		"tri":
			return 4.0 * absf(f - 0.5) - 1.0
		"saw":
			return 2.0 * f - 1.0
	return sin(phase * TAU)


static func _tone(f0: float, f1: float, dur: float, kind: String, vol: float, _r: RandomNumberGenerator) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	for i in n:
		var t := float(i) / n
		phase += lerpf(f0, f1, t) / RATE
		var env := minf(1.0, i / (RATE * 0.004)) * pow(1.0 - t, 1.6)
		out[i] = _osc(kind, phase) * env * vol
	return out


static func _noise(dur: float, cutoff: float, vol: float, r: RandomNumberGenerator) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	for i in n:
		var t := float(i) / n
		lp += (r.randf_range(-1.0, 1.0) - lp) * cutoff * (1.0 - 0.7 * t)
		out[i] = lp * pow(1.0 - t, 2.0) * vol * 3.0
	return out


static func _bell(f: float, dur: float, vol: float) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / RATE
		var env := exp(-t * 4.0)
		out[i] = (sin(TAU * f * t) + 0.5 * sin(TAU * f * 2.76 * t) + 0.25 * sin(TAU * f * 5.4 * t)) * env * vol * 0.6
	return out


static func _chord(notes: Array, dur: float, kind: String, vol: float) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for k in notes.size():
		var f := note_hz(notes[k])
		var start := int(k * 0.08 * RATE)
		for i in range(start, n):
			var t := float(i - start) / RATE
			var env := minf(1.0, t / 0.03) * exp(-t * 2.2)
			out[i] += _osc(kind, f * t) * env * vol * 0.5
	return out


static func music(season: int, band: int = 0, tense: bool = false, era: int = -1) -> AudioStreamWAV:
	var bars := 4
	var beat: float = TEMPO[season] * 4.0 * (1.0 - band * 0.08) * (0.8 if tense else 1.0)
	var total := int(bars * 4 * beat * MUSIC_RATE)
	var out := PackedFloat32Array()
	out.resize(total)
	var root: int = ROOTS[season]
	var scale: Array = SCALES[3] if tense else SCALES[season]
	var r := RandomNumberGenerator.new()
	r.seed = 1000 + season + band * 17
	for bar in bars:
		var chord: Array = CHORDS[3 if tense and bar % 2 == 0 else (bar + season) % CHORDS.size()]
		var start := int(bar * 4 * beat * MUSIC_RATE)
		var length := int(4 * beat * MUSIC_RATE)
		for tone: int in chord:
			_pad(out, start, length, note_hz(root - 12 + tone), 0.05)
		for step in 8:
			if r.randf() < 0.75:
				var deg: int = scale[r.randi() % scale.size()]
				_pluck(out, start + int(step * beat * 0.5 * MUSIC_RATE), note_hz(root + 12 + deg), 0.07)
		_layers(out, start, beat, mini(3, band + (1 if tense else 0)), root + chord[0])
		if era >= 0:
			SynthMotif.motif(out, start, beat, era, root + chord[0])
		if tense:
			for step in 8:
				_drum(out, start + int((step + 0.5) * beat * 0.5 * MUSIC_RATE), 0.06)
	return wav(out, MUSIC_RATE, true)


static func _layers(out: PackedFloat32Array, start: int, beat: float, band: int, root: int) -> void:
	for step in 4:
		var at := start + int(step * beat * MUSIC_RATE)
		if band >= 1:
			_drum(out, at, 0.12 if step % 2 == 0 else 0.05)
		if band >= 2:
			for k in 4:
				_pluck(out, at + int(k * beat * 0.25 * MUSIC_RATE), note_hz(root + 24 + [0, 7, 12, 7][k]), 0.025)
		if band >= 3 and step == 0:
			_pad(out, at, mini(int(4 * beat * MUSIC_RATE), out.size() - at), note_hz(root + 31), 0.02)


static func _drum(out: PackedFloat32Array, start: int, vol: float) -> void:
	var n := mini(int(0.18 * MUSIC_RATE), out.size() - start)
	for i in n:
		var t := float(i) / MUSIC_RATE
		out[start + i] += sin(TAU * (90.0 - t * 200.0) * t) * exp(-t * 22.0) * vol


static func _pad(out: PackedFloat32Array, start: int, length: int, f: float, vol: float) -> void:
	for i in length:
		var t := float(i) / MUSIC_RATE
		var env := minf(1.0, float(i) / (length * 0.25)) * minf(1.0, float(length - i) / (length * 0.25))
		out[start + i] += (sin(TAU * f * t) + 0.6 * sin(TAU * f * 1.003 * t + 1.0)) * env * vol


static func _pluck(out: PackedFloat32Array, start: int, f: float, vol: float) -> void:
	var n := mini(int(1.2 * MUSIC_RATE), out.size() - start)
	for i in n:
		var t := float(i) / MUSIC_RATE
		out[start + i] += (sin(TAU * f * t) + 0.3 * sin(TAU * f * 2.0 * t)) * exp(-t * 3.5) * vol
