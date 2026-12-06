@tool
class_name ShieldArt
extends RefCounted

const CELL := 7.0
const LIGHT := Vector2(-0.55, -0.75)

static var cache := {}


static func dome(ci: CanvasItem, c: Vector2, r: Vector2, a: Array) -> void:
	var col: Color = a[0]
	var t: float = a[1]
	var charge: float = a[2]
	var h := r.y * 1.35
	var key := "%d,%d,%s,%d" % [roundi(r.x), roundi(h), col.to_html(), roundi(charge * 4.0)]
	if not cache.has(key):
		if cache.size() > 64:
			cache.clear()
		cache[key] = ImageTexture.create_from_image(_bake(Vector2(r.x, h), col, roundi(charge * 4.0) / 4.0))
	var tex: ImageTexture = cache[key]
	var top := (c - Vector2(r.x, h)).floor()
	ci.draw_texture(tex, top, Color(1, 1, 1, 0.85 + 0.15 * sin(t * 2.0)))
	if GfxLevel.q() == 0 or BlastPix.coarse > 1.6:
		return
	var v := fmod(t * 0.35, 1.3) - 0.15
	if v > 0.0 and v < 1.0:
		var half := r.x * sqrt(maxf(0.0, 1.0 - v * v))
		var y := floorf(c.y - v * h)
		for x in range(int(-half), int(half) + 1, 2):
			ci.draw_rect(Rect2(Vector2(floorf(c.x) + x, y), Vector2(2, 1)), Color(col.lightened(0.6), 0.55))
	_base(ci, c, r, col, t)


static func _bake(size: Vector2, col: Color, charge: float) -> Image:
	var w := int(size.x * 2.0) + 1
	var hgt := int(size.y) + 1
	var img := Image.create(w, hgt, false, Image.FORMAT_RGBA8)
	for py in hgt:
		for px in w:
			var u := (px - size.x) / size.x
			var v := (size.y - py) / size.y
			var d := u * u + v * v
			if d > 1.0 or v < 0.0:
				continue
			var z := sqrt(1.0 - d)
			var sx := asin(clampf(u, -1.0, 1.0)) * size.x * 0.9
			var sy := asin(clampf(v, -1.0, 1.0)) * size.y * 0.9
			var tri := _lattice(Vector2(sx, sy))
			var edge := 1.0 - z
			var lit := (u * LIGHT.x - v * LIGHT.y) * z
			var alpha := 0.04 + edge * edge * edge * 0.5
			if tri:
				alpha += 0.3 + 0.2 * z
			if d > 0.86:
				alpha = 0.75
			if lit > 0.45 and edge < 0.6:
				alpha += 0.2
			if tri and BlastPix.hash01(int(sx / CELL), int(sy / CELL), 7) > charge + 0.3:
				alpha *= 0.3
			var tint := col.lightened(0.55) if tri or lit > 0.45 or d > 0.86 else col
			img.set_pixel(px, py, Color(tint, clampf(alpha, 0.0, 0.85)))
	return img


static func _lattice(q: Vector2) -> bool:
	for k in 3:
		var n := Vector2.from_angle(k * PI / 3.0)
		var f := fposmod(q.dot(n) / CELL, 1.0)
		if f < 0.16:
			return true
	return false


static func _base(ci: CanvasItem, c: Vector2, r: Vector2, col: Color, t: float) -> void:
	for k in 4:
		var ang := TAU * k / 4.0 + t * 0.6
		var at := (c + Vector2(cos(ang) * r.x, sin(ang) * r.y * 0.28)).floor()
		ci.draw_rect(Rect2(at - Vector2(1, 2), Vector2(3, 3)), Palette.SPACE["steel"][1])
		ci.draw_rect(Rect2(at - Vector2(0, 1), Vector2(1, 1)), col.lightened(0.6))
