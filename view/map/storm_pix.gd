@tool
class_name StormPix
extends RefCounted

const SIDE := 88
const FRAMES := 16
const TURN := 0.3
const SHAPE := {"hurricane": [2, 2.3, 0.08], "typhoon": [2, 2.9, 0.065], "cyclone": [3, 1.6, 0.0]}

static var cache := {}


static func frame(kind: String, spin: float, t: float) -> Texture2D:
	var key := kind + ("+" if spin >= 0.0 else "-")
	if not cache.has(key):
		var empty: Array = []
		empty.resize(FRAMES)
		cache[key] = empty
	var arms := int(SHAPE.get(kind, SHAPE["hurricane"])[0])
	var idx := int(t * TURN / (TAU / arms) * FRAMES) % FRAMES
	var list: Array = cache[key]
	if list[idx] == null:
		list[idx] = ImageTexture.create_from_image(_bake(kind, signf(spin) if spin != 0.0 else 1.0, idx))
	return list[idx]


static func _vnoise(u: float, v: float, wrap: int, s: int) -> float:
	var iu := floori(u)
	var iv := floori(v)
	var fu := u - iu
	var fv := v - iv
	fu = fu * fu * (3.0 - 2.0 * fu)
	fv = fv * fv * (3.0 - 2.0 * fv)
	var a := BlastPix.hash01(posmod(iu, wrap), iv, s)
	var b := BlastPix.hash01(posmod(iu + 1, wrap), iv, s)
	var c := BlastPix.hash01(posmod(iu, wrap), iv + 1, s)
	var d := BlastPix.hash01(posmod(iu + 1, wrap), iv + 1, s)
	return lerpf(lerpf(a, b, fu), lerpf(c, d, fu), fv)


static func _density(q: Vector2, shape: Array, phase: float, dir: float) -> float:
	var d := q.length()
	if d > 1.0:
		return -1.0
	var arms := int(shape[0])
	var eye: float = shape[2]
	var a := dir * (atan2(q.y, q.x) + float(shape[1]) * log(d + 0.04)) - phase
	var arm := 0.5 + 0.5 * cos(arms * a)
	var around := fposmod(a * arms / TAU, 1.0)
	var nz := _vnoise(around * 8.0, d * 7.0, 8, 5) * 0.6 + _vnoise(around * 16.0, d * 15.0, 16, 9) * 0.4
	var body := (pow(arm, 1.4) * 0.75 + 0.3) * (1.0 - smoothstep(0.5, 1.0, d))
	var dens := body + nz * 0.6 - 0.34 + maxf(0.0, 0.35 - d) * 0.9
	if eye > 0.0:
		dens += exp(-pow((d - eye * 1.7) / 0.06, 2.0)) * 0.55
		if d < eye:
			return -1.0
	return dens


static func _bake(kind: String, dir: float, idx: int) -> Image:
	var shape: Array = SHAPE.get(kind, SHAPE["hurricane"])
	var pal: Array = Palette.STORM.get(kind, Palette.STORM["hurricane"])
	var ramp := [pal[3], pal[2], pal[1], pal[0], Color(pal[0]).darkened(0.35)]
	var phase := float(idx) / FRAMES * TAU / int(shape[0])
	var img := Image.create(SIDE, SIDE, false, Image.FORMAT_RGBA8)
	var half := SIDE * 0.5
	var step := Vector2(0.035, 0.045)
	for y in SIDE:
		for x in SIDE:
			var q := (Vector2(x, y) + Vector2(0.5, 0.5) - Vector2(half, half)) / half
			var dv := _density(q, shape, phase, dir)
			if dv < 0.08:
				continue
			var lit := _density(q - step, shape, phase, dir)
			var level := 0 if dv > 0.72 else (1 if dv > 0.48 else (2 if dv > 0.26 else 3))
			if lit - dv > 0.07:
				level += 1
			elif dv - lit > 0.07:
				level -= 1
			var col: Color = ramp[clampi(level, 0, 4)]
			col.a = 0.55 if dv < 0.16 else (0.8 if dv < 0.24 else 1.0)
			img.set_pixel(x, y, col)
	return img
