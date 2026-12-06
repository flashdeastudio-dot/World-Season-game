@tool
class_name SynthMotif
extends RefCounted

const LINES := [
	[0, 3, 5, 7, 5, 3],
	[0, 4, 7, 12, 7, 4],
	[0, 0, 7, 7, 5, 5],
	[0, 4, 7, 9, 7, 4],
	[0, 7, 12, 7, 0, 7],
	[0, 5, 7, 12, 14, 12],
	[0, 7, 14, 19, 14, 7],
	[0, 3, 7, 10, 7, 3],
	[0, 7, 11, 14, 18, 14],
	[0, 4, 7, 11, 14, 19],
]


static func motif(out: PackedFloat32Array, start: int, beat: float, era: int, root: int) -> void:
	var line: Array = LINES[clampi(era, 0, 9)]
	var octave := 12 if era < 4 else 24
	var vol := 0.028 + era * 0.002
	for k in line.size():
		var at := start + int(k * beat * (0.5 if era >= 4 else 0.66) * Synth.MUSIC_RATE)
		if at >= out.size():
			return
		var f := Synth.note_hz(root + octave + int(line[k]))
		if era <= 1:
			Synth._pad(out, at, mini(int(beat * 0.6 * Synth.MUSIC_RATE), out.size() - at), f, vol * 0.8)
		elif era <= 3:
			Synth._pluck(out, at, f, vol * 1.2)
		elif era <= 7:
			_square(out, at, f, vol * 0.7, beat * 0.22)
		else:
			_shimmer(out, at, f, vol, beat * 0.6)


static func _square(out: PackedFloat32Array, start: int, f: float, vol: float, dur: float) -> void:
	var n := mini(int(dur * Synth.MUSIC_RATE), out.size() - start)
	for i in n:
		var env := 1.0 - float(i) / n
		out[start + i] += (1.0 if fmod(i * f / Synth.MUSIC_RATE, 1.0) < 0.5 else -1.0) * vol * env


static func _shimmer(out: PackedFloat32Array, start: int, f: float, vol: float, dur: float) -> void:
	var n := mini(int(dur * Synth.MUSIC_RATE), out.size() - start)
	for i in n:
		var env := exp(-3.0 * float(i) / n)
		var tt := float(i) / Synth.MUSIC_RATE
		out[start + i] += (sin(TAU * f * tt) + 0.5 * sin(TAU * f * 2.01 * tt)) * vol * env
