@tool
class_name SynthKit
extends RefCounted

const RATE := 22050
const AMB_RATE := 16000
const AMB_LEN := 4.0
const NAMES := [
	"warp", "pew", "charge", "beam", "shatter", "coin", "horn", "whoosh", "step", "door", "clunk", "meow", "beep", "achieve", "spy", "great", "birds"
]
const AMBIENCE := ["forest", "fire", "wind", "ice", "void", "city", "rain", "space", "battle"]


static func has(name: String) -> bool:
	return NAMES.has(name)


static func _sweep(f0: float, f1: float, dur: float, kind: String, vol: float) -> PackedFloat32Array:
	return Synth._tone(f0, f1, dur, kind, vol, null)


static func _hiss(dur: float, cutoff: float, vol: float, r: RandomNumberGenerator) -> PackedFloat32Array:
	return Synth._noise(dur, cutoff, vol, r)


static func effect(name: String) -> AudioStreamWAV:
	var r := RandomNumberGenerator.new()
	r.seed = name.hash()
	var out := PackedFloat32Array()
	match name:
		"warp":
			out = _mix(_sweep(180.0, 2600.0, 0.7, "sine", 0.3), _hiss(0.7, 0.25, 0.35, r))
		"pew":
			out = _sweep(2800.0, 700.0, 0.12, "square", 0.16)
		"charge":
			out = _tremolo(_sweep(70.0, 1100.0, 1.7, "saw", 0.22), 14.0)
		"beam":
			out = _mix(_tremolo(_sweep(55.0, 70.0, 1.8, "saw", 0.3), 30.0), _hiss(1.8, 0.4, 0.25, r))
		"shatter":
			out = _mix(_hiss(2.8, 0.04, 0.9, r), _crackle(2.8, 0.5, r))
		"coin":
			out = Synth._bell(Synth.note_hz(91), 0.18, 0.35) + Synth._bell(Synth.note_hz(96), 0.4, 0.35)
		"horn":
			out = _mix(_vibrato(Synth.note_hz(45), 1.4, 0.28), _vibrato(Synth.note_hz(52), 1.4, 0.18))
		"whoosh":
			out = _hiss(0.35, 0.3, 0.3, r)
		"step":
			out = _hiss(0.07, 0.12, 0.5, r)
		"door":
			out = _mix(_tremolo(_sweep(130.0, 230.0, 0.55, "saw", 0.15), 22.0), _hiss(0.1, 0.3, 0.3, r))
		"clunk":
			out = _mix(_sweep(110.0, 60.0, 0.2, "sine", 0.5), _hiss(0.15, 0.15, 0.4, r))
		_:
			out = _more(name, r)
	return Synth.wav(out, RATE, false)


static func _more(name: String, r: RandomNumberGenerator) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	match name:
		"meow":
			out = _sweep(650.0, 1050.0, 0.22, "tri", 0.22) + _sweep(1050.0, 560.0, 0.35, "tri", 0.22)
		"beep":
			out = _sweep(1000.0, 1000.0, 0.08, "sine", 0.18)
		"achieve":
			for n: int in [72, 76, 79, 84]:
				out += Synth._bell(Synth.note_hz(n), 0.16, 0.32)
			out += Synth._bell(Synth.note_hz(88), 0.9, 0.3)
		"spy":
			out = _sweep(240.0, 170.0, 0.35, "tri", 0.18) + _hiss(0.2, 0.2, 0.15, r)
		"great":
			out = Synth._chord([60, 64, 67, 72, 76], 1.4, "tri", 0.3)
		"talk":
			for k in 5:
				var f := 300.0 + r.randf() * 260.0
				out += _sweep(f, f * (0.85 + r.randf() * 0.3), 0.055, "square", 0.07) + Synth._silence(0.025 + r.randf() * 0.03)
		"birds":
			for k in 4:
				out += _sweep(2400.0 + k * 300.0, 3600.0, 0.09, "sine", 0.12) + Synth._silence(0.06 + 0.05 * k)
	return out


static func _mix(a: PackedFloat32Array, b: PackedFloat32Array) -> PackedFloat32Array:
	var out := a.duplicate() if a.size() >= b.size() else b.duplicate()
	var other := b if a.size() >= b.size() else a
	for i in other.size():
		out[i] += other[i]
	return out


static func _tremolo(s: PackedFloat32Array, hz: float) -> PackedFloat32Array:
	for i in s.size():
		s[i] *= 0.65 + 0.35 * sin(TAU * hz * i / RATE)
	return s


static func _vibrato(f: float, dur: float, vol: float) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	for i in n:
		var t := float(i) / RATE
		phase += f * (1.0 + 0.012 * sin(TAU * 5.5 * t)) / RATE
		var env := minf(1.0, t / 0.15) * minf(1.0, (dur - t) / 0.3)
		out[i] = (Synth._osc("saw", phase) * 0.6 + sin(phase * TAU) * 0.4) * env * vol
	return out


static func _crackle(dur: float, vol: float, r: RandomNumberGenerator) -> PackedFloat32Array:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for k in int(dur * 40.0):
		var at := r.randi() % n
		var amp := r.randf_range(0.3, 1.0) * vol * (1.0 - float(at) / n)
		for i in mini(80, n - at):
			out[at + i] += r.randf_range(-1.0, 1.0) * amp * exp(-i / 12.0)
	return out


static func ambience(kind: String) -> AudioStreamWAV:
	var n := int(AMB_LEN * AMB_RATE)
	var fade := int(0.25 * AMB_RATE)
	var out := PackedFloat32Array()
	out.resize(n + fade)
	var r := RandomNumberGenerator.new()
	r.seed = kind.hash()
	var lp := 0.0
	var lp2 := 0.0
	for i in n + fade:
		var t := float(i) / AMB_RATE
		var slow := sin(TAU * t / AMB_LEN) * 0.5 + 0.5
		var white := r.randf_range(-1.0, 1.0)
		lp += (white - lp) * 0.05
		lp2 += (white - lp2) * 0.006
		out[i] = AmbienceVoices.sample(kind, t, slow, Vector3(white, lp, lp2))
	AmbienceVoices.events(kind, out, r)
	for i in fade:
		var k := float(i) / fade
		out[i] = out[i] * k + out[n + i] * (1.0 - k)
	out.resize(n)
	return Synth.wav(out, AMB_RATE, true)
