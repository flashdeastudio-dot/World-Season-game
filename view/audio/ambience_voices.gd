@tool
class_name AmbienceVoices
extends RefCounted

const RATE := 16000


static func sample(kind: String, t: float, slow: float, v: Vector3) -> float:
	var white := v.x
	var lp := v.y
	var deep := v.z
	match kind:
		"forest":
			return lp * 0.5 * (0.5 + 0.5 * slow)
		"fire":
			return deep * 1.1 + lp * 0.15
		"wind":
			return lp * (0.25 + 0.75 * slow) * 0.9 + sin(TAU * (650.0 + 250.0 * slow) * t) * 0.025 * slow
		"ice":
			return deep * 0.7 + sin(TAU * 55.0 * t) * 0.03
		"void":
			return sin(TAU * 55.0 * t) * 0.16 + sin(TAU * 55.7 * t) * 0.16 + sin(TAU * 110.0 * t) * 0.05 * slow + deep * 0.3
		"city":
			return lp * 0.22 + deep * 0.35
		"rain":
			return (white - lp) * 0.22 + deep * 0.25
		"space":
			return sin(TAU * 40.0 * t) * 0.12 + sin(TAU * 60.3 * t) * 0.08 * slow + sin(TAU * 80.5 * t) * 0.05 + deep * 0.12
		"battle":
			return deep * 0.5
	return 0.0


static func events(kind: String, out: PackedFloat32Array, r: RandomNumberGenerator) -> void:
	match kind:
		"forest":
			for k in 4:
				_chirp(out, r.randi() % (out.size() - 4000), r.randf_range(2600.0, 3600.0), r)
		"fire":
			for k in 40:
				_click(out, r.randi() % out.size(), r.randf_range(0.2, 0.6), 18.0, r)
		"ice":
			for k in 3:
				_ring(out, r.randi() % (out.size() - 8000), r.randf_range(1800.0, 2600.0), 0.08)
			_creak(out, r.randi() % (out.size() - 8000), r)
		"city":
			for k in 6:
				_ring(out, r.randi() % (out.size() - 8000), r.randf_range(1100.0, 1500.0), 0.05)
			for k in 3:
				_click(out, r.randi() % out.size(), 0.5, 120.0, r)
		"rain":
			for k in 90:
				_click(out, r.randi() % out.size(), r.randf_range(0.1, 0.3), 6.0, r)
		"battle":
			for k in 6:
				_ring(out, r.randi() % (out.size() - 8000), r.randf_range(500.0, 800.0), 0.12)
			for k in 3:
				_click(out, r.randi() % out.size(), 0.9, 400.0, r)
		"void":
			for k in 2:
				_whisper(out, r.randi() % (out.size() - 12000), r)


static func _chirp(out: PackedFloat32Array, at: int, f: float, r: RandomNumberGenerator) -> void:
	for n in r.randi_range(2, 4):
		var start := at + n * 1400
		var phase := 0.0
		for i in mini(900, out.size() - start):
			var k := float(i) / 900.0
			phase += lerpf(f, f * 1.3, k) / RATE
			out[start + i] += sin(phase * TAU) * sin(k * PI) * 0.06


static func _click(out: PackedFloat32Array, at: int, amp: float, decay: float, r: RandomNumberGenerator) -> void:
	for i in mini(int(decay * 8.0), out.size() - at):
		out[at + i] += r.randf_range(-1.0, 1.0) * amp * exp(-i / decay)


static func _ring(out: PackedFloat32Array, at: int, f: float, amp: float) -> void:
	for i in mini(7000, out.size() - at):
		var t := float(i) / RATE
		out[at + i] += (sin(TAU * f * t) + 0.5 * sin(TAU * f * 2.76 * t)) * exp(-t * 7.0) * amp


static func _creak(out: PackedFloat32Array, at: int, r: RandomNumberGenerator) -> void:
	var phase := 0.0
	for i in mini(7000, out.size() - at):
		var k := float(i) / 7000.0
		phase += (60.0 + 40.0 * k + r.randf_range(-6.0, 6.0)) / RATE
		out[at + i] += (fmod(phase, 1.0) * 2.0 - 1.0) * sin(k * PI) * 0.08


static func _whisper(out: PackedFloat32Array, at: int, r: RandomNumberGenerator) -> void:
	var lp := 0.0
	for i in mini(12000, out.size() - at):
		var k := float(i) / 12000.0
		lp += (r.randf_range(-1.0, 1.0) - lp) * 0.3
		out[at + i] += lp * sin(k * PI) * 0.12 * (0.5 + 0.5 * sin(k * 40.0))
