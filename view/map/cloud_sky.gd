@tool
class_name CloudSky
extends RefCounted

const COUNT := 22
const KINDS := 10
const MORPH := 0.04
const CLOSE := 2.4
const PIX := 5.0
const SPEED := 40.0
const SHADOW := Vector2(28, 44)

static var _tex: Array[ImageTexture] = []
static var _dark: Array[ImageTexture] = []


static func _puffs(seed_value: int) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var n := 4 + seed_value % 3
	for k in n:
		var x := -0.62 + 1.24 * float(k) / float(n - 1) + (BlastPix.hash01(k, 1, seed_value) - 0.5) * 0.12
		var mid := 1.0 - absf(x) * 0.9
		out.append(Vector3(x, 0.25 - mid * 0.25, 0.22 + mid * 0.2 + BlastPix.hash01(k, 2, seed_value) * 0.08))
	for k in 2:
		var x := (BlastPix.hash01(k, 3, seed_value) - 0.5) * 0.5
		out.append(Vector3(x, -0.25 - k * 0.12, 0.26 + BlastPix.hash01(k, 4, seed_value) * 0.1))
	return out


static func _dens(q: Vector2, puffs: Array[Vector3], s: int) -> float:
	var best := -1.0
	for pf in puffs:
		best = maxf(best, 1.0 - Vector2(pf.x - q.x, (pf.y - q.y) * 1.25).length() / pf.z)
	return best + (StormPix._vnoise(q.x * 9.0 + 9.0, q.y * 9.0 + 9.0, 64, s) - 0.5) * 0.35 - (0.5 if q.y > 0.42 else 0.0)


static func _bake(seed_value: int, dark: bool) -> ImageTexture:
	var w := 48 + seed_value % 3 * 8
	var h := 30
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var ramp: Array = Palette.SKY["storm" if dark else "fair"]
	var puffs := _puffs(seed_value)
	var light := Vector2(-0.05, -0.09)
	for y in h:
		for x in w:
			var q := Vector2((x + 0.5) / w * 2.0 - 1.0, ((y + 0.5) / h * 2.0 - 1.0) * float(h) / float(w) * 1.6)
			var dv := _dens(q, puffs, seed_value)
			if dv < 0.04:
				continue
			var lit := _dens(q + light, puffs, seed_value)
			var level := 1
			if lit < dv - 0.04:
				level = 0
			elif lit > dv + 0.1:
				level = 2
			if q.y > 0.3 and level > 0:
				level = 3 if q.y > 0.36 else 2
			var col: Color = ramp[level]
			col.a = 0.55 if dv < 0.1 else 1.0
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


static func _ensure() -> void:
	if not _tex.is_empty():
		return
	for k in KINDS:
		_tex.append(_bake(k * 7 + 3, false))
		_dark.append(_bake(k * 11 + 5, true))


static func draw(ci: CanvasItem, w: World, view: Rect2, drift: Vector2, zoom: float) -> void:
	_ensure()
	var span := Vector2(World.W, World.H) * 10.0 + Vector2(600, 400)
	if zoom > CLOSE:
		return
	var see := clampf(0.6 - (zoom - 1.0) * 0.22, 0.1, 0.6)
	var t := Time.get_ticks_msec() / 1000.0
	for i in int(COUNT * GfxLevel.pick(0.35, 0.65, 1.0)):
		var base := Vector2(BlastPix.hash01(i, 1, 77), BlastPix.hash01(i, 2, 77)) * span
		var depth := 0.7 + BlastPix.hash01(i, 3, 77) * 0.6
		var at := Vector2(fposmod(base.x + drift.x * depth, span.x), fposmod(base.y + drift.y * depth, span.y)) - Vector2(300, 200)
		if Fronts.covers(w, at / 10.0) > 0.3:
			continue
		morph(ci, [at, 0.8 + depth * 0.5, i, false], view, t, see)


static func morph(ci: CanvasItem, a: Array, view: Rect2, t: float, alpha: float) -> void:
	_ensure()
	var at: Vector2 = a[0]
	var scale: float = a[1]
	var id: int = a[2]
	var list: Array[ImageTexture] = _dark if a[3] else _tex
	var phase := t * MORPH + BlastPix.hash01(id, 6, 5) * KINDS
	var one := posmod(int(phase), KINDS)
	var mix := phase - floorf(phase)
	var breathe := 1.0 + 0.06 * sin(t * 0.3 + id)
	var pairs: Array = [[list[one], 1.0 - mix], [list[(one + 1) % KINDS], mix]]
	if mix < 0.15 or mix > 0.85:
		pairs = [[list[one] if mix < 0.5 else list[(one + 1) % KINDS], 1.0]]
	var shade := GfxLevel.q() == 2
	for pair: Array in pairs:
		var tex: ImageTexture = pair[0]
		var size := Vector2(tex.get_width(), tex.get_height()) * PIX * scale * Vector2(breathe, 2.0 - breathe)
		var box := Rect2(at - size * 0.5, size)
		if not view.grow(160.0).intersects(box):
			continue
		var share: float = pair[1]
		var tint: Color = a[4] if a.size() > 4 else Color.WHITE
		if shade:
			ci.draw_texture_rect(tex, Rect2(box.position + SHADOW * scale, size), false, Color(0, 0, 0, 0.16 * alpha * share))
		ci.draw_texture_rect(tex, box, false, Color(tint, alpha * share))
