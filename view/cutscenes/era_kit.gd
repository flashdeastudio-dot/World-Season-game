@tool
class_name EraKit
extends RefCounted

const W := 160
const H := 90
const LINE := Color("1a1626")
const SKIN := Color("e8c39e")

static var tone := Color(0, 0, 0, 0)
static var _edge: Array[Vector2i] = []


static func pan(t: float, depth: float) -> float:
	return t * 3.0 * depth


static func sun(a: EventArt.Art, c: Vector2, r: float, col: Color) -> void:
	for k in 5:
		a.disc(c, r + 14.0 - k * 3.0, Color(col, 0.04 + k * 0.025))
	for k in 8:
		var d := Vector2.from_angle(k * TAU / 8.0) * (r + 3.0 + (k % 2) * 2.0)
		a.rect(c.x + d.x, c.y + d.y, 1, 1, Color(col.lightened(0.3), 0.6))
	a.disc(c, r, col)
	a.disc(c + Vector2(r * 0.15, r * 0.15), r * 0.8, col.darkened(0.04))
	a.disc(c + Vector2(-r * 0.3, -r * 0.3), r * 0.45, col.lightened(0.4))
	a.rect(c.x - r * 0.4, c.y - r * 0.5, 1, 1, Color.WHITE)


static func cloud(a: EventArt.Art, at: Vector2, size: float, col: Color) -> void:
	var shade := col.darkened(0.2)
	var parts := [[Vector2.ZERO, 1.0], [Vector2(0.9, 0.3), 0.75], [Vector2(-0.9, 0.35), 0.65], [Vector2(1.6, 0.6), 0.45]]
	for p: Array in parts:
		a.disc(at + Vector2(p[0]) * size + Vector2(0, 1.5), size * float(p[1]), shade)
	for p: Array in parts:
		a.disc(at + Vector2(p[0]) * size, size * float(p[1]), col)
	a.disc(at + Vector2(-size * 0.3, -size * 0.35), size * 0.55, col.lightened(0.25))
	a.disc(at + Vector2(size * 0.8, 0), size * 0.35, col.lightened(0.15))
	a.rect(at.x - size * 1.5, at.y + size * 0.85, size * 3.4, 1, Color(shade.darkened(0.1), 0.9))


static func clouds(a: EventArt.Art, t: float, y: float, col: Color) -> void:
	for k in 5:
		var x := fmod(k * 41.0 + t * (2.0 + k * 0.6), W + 40.0) - 20.0
		cloud(a, Vector2(x, y + (k % 3) * 6.0), 2.5 + k % 3 * 1.2, col if k % 2 == 0 else col.darkened(0.05))


static func hills(a: EventArt.Art, base: float, amp: float, freq: float, shift: float, col: Color) -> void:
	var sh := int(shift)
	for x in W:
		var xs := x + sh
		var h := base - (sin(xs * freq) * 0.6 + sin(xs * freq * 2.1 + 1.3) * 0.4) * amp
		a.rect(x, h, 1, H - h, col)
		a.rect(x, h, 1, 1, col.lightened(0.18))
		a.rect(x, h + 4 + absi(xs * 7) % 3, 1, H, col.darkened(0.07))
		if absi(xs * 13) % 5 == 0:
			a.rect(x, h + 2 + absi(xs * 7) % 7, 1, 1, col.lightened(0.1))
		if absi(xs * 11) % 7 == 0:
			a.rect(x, h + 6 + absi(xs * 3) % 9, 1, 1, col.darkened(0.18))
		if absi(xs) % 9 == 0:
			a.rect(x, h - 1, 1, 1, col.lightened(0.25))


static func building(a: EventArt.Art, r: Rect2, wall: Color, roof: Color, lit: float) -> void:
	var x0 := r.position.x
	var y0 := r.position.y
	a.rect(x0 - 1, y0 - 1, r.size.x + 2, r.size.y + 1, LINE)
	a.rect(x0, y0, r.size.x, r.size.y, wall)
	bricks(a, r, wall)
	var side := maxf(1.0, r.size.x * 0.3)
	a.rect(r.end.x - side, y0, side, r.size.y, Color(0.05, 0.03, 0.12, 0.28))
	a.rect(x0, y0, 1, r.size.y, wall.lightened(0.12))
	a.rect(x0 - 2, y0 - 3, r.size.x + 4, 3, LINE)
	a.rect(x0 - 2, y0 - 2, r.size.x + 4, 2, roof)
	a.rect(x0 - 2, y0 - 2, r.size.x + 4, 1, roof.lightened(0.25))
	a.rect(x0, y0, r.size.x, 1, wall.darkened(0.35))
	var big := r.size.x >= 10.0
	var ww := 2 if big else 1
	for y in range(int(y0) + 3, int(r.end.y) - 4, 5):
		for x in range(int(x0) + 2, int(r.end.x) - 2, 4 if big else 3):
			var on := fmod(float(x * 7 + y * 3) * 0.13 + lit, 1.0) < 0.6
			var glass: Color = Palette.CITY_COMMON["lit"] if on else Color("2a3448")
			a.rect(x - 1, y - 1, ww + 2, 4, LINE.lightened(0.1))
			a.rect(x, y, ww, 2, glass)
			a.rect(x, y, 1, 1, glass.lightened(0.4) if on else Color("4a5a78"))
			a.rect(x - 1, y + 3, ww + 2, 1, wall.lightened(0.2))
	if r.size.x >= 8.0 and r.size.y >= 10.0:
		var dx := r.get_center().x - 2.0
		a.rect(dx - 1, r.end.y - 6, 6, 6, LINE)
		a.rect(dx, r.end.y - 5, 4, 5, Palette.ART["wood"].darkened(0.2))
		a.rect(dx + 2, r.end.y - 5, 1, 5, Palette.ART["wood"].darkened(0.4))
		a.rect(dx + 4, r.end.y - 7, 1, 1, Palette.CITY_COMMON["lit"])


static func tower(a: EventArt.Art, x: float, base: float, w: float, h: float, col: Color) -> void:
	a.rect(x - 1, base - h - 1, w + 2, h + 1, LINE)
	a.rect(x, base - h, w, h, col)
	bricks(a, Rect2(x, base - h, w, h), col)
	a.rect(x + w - 3, base - h, 3, h, Color(0.05, 0.03, 0.12, 0.28))
	a.rect(x, base - h, 1, h, col.lightened(0.15))
	for k in range(0, int(w), 3):
		a.rect(x + k - 1, base - h - 4, 4, 4, LINE)
		a.rect(x + k, base - h - 3, 2, 3, col)
		a.rect(x + k, base - h - 3, 2, 1, col.lightened(0.2))
	for y in range(int(base - h) + 6, int(base) - 6, 9):
		a.rect(x + w * 0.5 - 1, y, 2, 4, LINE)
		a.rect(x + w * 0.5 - 1, y, 1, 1, col.darkened(0.4))


static func bricks(a: EventArt.Art, r: Rect2, col: Color) -> void:
	for y in range(int(r.position.y) + 2, int(r.end.y), 3):
		a.rect(r.position.x, y, r.size.x, 1, col.darkened(0.1))
		for x in range(int(r.position.x) + ((y / 3) % 2) * 3, int(r.end.x), 6):
			a.rect(x, y - 2, 1, 2, col.darkened(0.08))
			a.rect(x + 1, y - 2, 1, 1, col.lightened(0.06))


static func planks(a: EventArt.Art, r: Rect2, col: Color) -> void:
	for x in range(int(r.position.x), int(r.end.x), 3):
		a.rect(x, r.position.y, 1, r.size.y, col.darkened(0.18))
		a.rect(x + 1, r.position.y + (x * 7) % maxi(1, int(r.size.y)), 1, 1, col.lightened(0.12))


static func shadow(a: EventArt.Art, at: Vector2, w: float) -> void:
	a.rect(at.x - w * 0.5, at.y, w, 1, Color(0, 0, 0, 0.3))
	a.rect(at.x - w * 0.35, at.y + 1, w * 0.7, 1, Color(0, 0, 0, 0.15))


static func person(a: EventArt.Art, at: Vector2, col: Color, t: float, walking: bool) -> void:
	var step := roundf(sin(t * 9.0)) if walking else 0.0
	shadow(a, at, 5.0)
	a.rect(at.x - 1 + step, at.y - 2, 1, 2, LINE)
	a.rect(at.x + 1 - step, at.y - 2, 1, 2, LINE)
	a.rect(at.x - 1, at.y - 6, 3, 4, col)
	a.rect(at.x + 1, at.y - 6, 1, 4, col.darkened(0.25))
	a.rect(at.x - 1, at.y - 3, 3, 1, col.darkened(0.4))
	a.rect(at.x - 2, at.y - 6 + (1 if step > 0.0 else 0), 1, 3, col.darkened(0.15))
	a.rect(at.x + 2, at.y - 6 + (0 if step > 0.0 else 1), 1, 3, col.darkened(0.3))
	a.rect(at.x - 1, at.y - 8, 3, 2, SKIN)
	a.rect(at.x + 1, at.y - 8, 1, 2, SKIN.darkened(0.12))
	a.rect(at.x - 1, at.y - 9, 3, 1, Palette.ART["bark"])
	a.rect(at.x - 1, at.y - 8, 1, 1, Palette.ART["bark"])


static func crowd(a: EventArt.Art, x0: float, y: float, n: int, t: float, col: Color) -> void:
	for k in n:
		var x := fmod(x0 + k * 11.0 + t * (4.0 + k % 3), W + 20.0) - 10.0
		person(a, Vector2(x, y + (k % 2)), col.darkened(0.1 * (k % 3)) if k % 4 else col.lerp(Color("8a7a6a"), 0.5), t + k, true)


static func smoke(a: EventArt.Art, at: Vector2, t: float, col: Color) -> void:
	for s in 7:
		var ph := fmod(t * 0.35 + s / 7.0, 1.0)
		var p := at + Vector2(ph * 10.0 + sin(t + s) * 1.5, -ph * 22.0)
		var r := 1.5 + ph * 4.5
		a.disc(p + Vector2(0.5, 0.8), r, Color(col.darkened(0.25), 0.45 * (1.0 - ph)))
		a.disc(p, r, Color(col, 0.55 * (1.0 - ph)))
		a.disc(p + Vector2(-r * 0.3, -r * 0.3), r * 0.45, Color(col.lightened(0.25), 0.4 * (1.0 - ph)))


static func tree(a: EventArt.Art, at: Vector2, size: float, col: Color) -> void:
	shadow(a, at, size * 1.4)
	a.rect(at.x, at.y - size * 0.7, 2, size * 0.7, Palette.ART["bark"])
	a.rect(at.x + 1, at.y - size * 0.7, 1, size * 0.7, Palette.ART["bark"].darkened(0.3))
	var c := at + Vector2(1, -size)
	a.disc(c + Vector2(0, 1), size * 0.62, col.darkened(0.35))
	a.disc(c, size * 0.6, col.darkened(0.15))
	a.disc(c + Vector2(-size * 0.25, -size * 0.2), size * 0.42, col)
	a.disc(c + Vector2(-size * 0.3, -size * 0.35), size * 0.2, col.lightened(0.2))
	for k in 4:
		var d := Vector2.from_angle(k * 1.9 + size) * size * 0.4
		a.rect(c.x + d.x, c.y + d.y, 1, 1, col.lightened(0.3) if k % 2 == 0 else col.darkened(0.4))


static func pine(a: EventArt.Art, at: Vector2, size: float, col: Color) -> void:
	shadow(a, at, size)
	a.rect(at.x, at.y - 2, 1, 2, Palette.ART["bark"])
	for k in int(size):
		var half := roundf((k + 1) * 0.45)
		a.rect(at.x - half, at.y - 2 - size + k, half * 2.0 + 1.0, 1, col if k % 3 else col.lightened(0.15))
		a.rect(at.x + 1, at.y - 2 - size + k, half, 1, col.darkened(0.2))


static func glow(a: EventArt.Art, c: Vector2, r: float, col: Color) -> void:
	for k in 4:
		a.disc(c, r * (1.0 - k * 0.22), Color(col, 0.06 + k * 0.06))


static func ground(a: EventArt.Art, y: int, cols: Array) -> void:
	var base: Color = cols[0]
	var light: Color = cols[1]
	a.rect(0, y, W, H - y, base)
	a.rect(0, y, W, 1, light)
	for yy in range(y + 6, H, 3):
		a.rect(0, yy, W, 1, Color(0, 0, 0, 0.05 + (yy - y) * 0.004))
	for x in range(0, W, 3):
		a.rect(x, y + 1 + (x * 7) % 4, 2, 1, light)
		a.rect(x + 1, y + 6 + (x * 5) % 6, 1, 1, light.darkened(0.25))
		if x % 9 == 0:
			a.rect(x, y + 3 + (x * 3) % 8, 2, 1, Color("6a645a"))
			a.rect(x, y + 2 + (x * 3) % 8, 1, 1, Color("b9b1a2"))
		if cols.size() > 2 and x % 12 == 3:
			a.rect(x, y + 2 + (x * 11) % 9, 1, 1, cols[2])
			a.rect(x, y + 3 + (x * 11) % 9, 1, 1, light.darkened(0.3))


static func season_cols(season: int) -> Array:
	var tree_cols: Array = Palette.TREE[["spring", "summer", "autumn", "winter"][season]]
	return [tree_cols[0].darkened(0.1), tree_cols[1], tree_cols[2]]


static func sphere(a: EventArt.Art, c: Vector2, r: float, cols: Array) -> void:
	var lit: Color = cols[0]
	var mid: Color = cols[1]
	var dark: Color = cols[2]
	for y in range(-int(r), int(r) + 1):
		var half := floorf(sqrt(maxf(0.0, r * r - y * y)))
		var left := c.x - half
		var span := half * 2.0 + 1.0
		var cut1 := floorf(span * (0.35 + y / r * 0.1))
		var cut2 := floorf(span * (0.72 + y / r * 0.08))
		a.rect(left, c.y + y, span, 1, mid)
		a.rect(left, c.y + y, cut1, 1, lit)
		a.rect(left + cut2, c.y + y, span - cut2, 1, dark)
		if absi(y) % 2 == 0:
			a.rect(left + cut1, c.y + y, 1, 1, lit)
			a.rect(left + cut2 - 1, c.y + y, 1, 1, dark)
	a.disc(c + Vector2(-r * 0.4, -r * 0.4), maxf(1.0, r * 0.18), Color(1, 1, 1, 0.35))


static func reflect(a: EventArt.Art, y: float, h: float, t: float, col: Color) -> void:
	a.rect(0, y, W, h, col)
	a.rect(0, y, W, 1, col.lightened(0.25))
	for k in 26:
		var ry := y + 2 + (k * 7) % maxi(1, int(h) - 2)
		var rx := fmod(k * 37.0 + t * (4.0 + k % 3), W + 20.0) - 10.0
		a.rect(rx, ry, 3 + k % 4, 1, Color(1, 1, 1, 0.18 + (k % 3) * 0.06))


static func rocks(a: EventArt.Art, at: Vector2, size: float, col: Color) -> void:
	shadow(a, at, size * 2.2)
	a.disc(at + Vector2(0, -size * 0.5), size, col.darkened(0.2))
	a.disc(at + Vector2(-size * 0.3, -size * 0.7), size * 0.7, col)
	a.rect(at.x - size * 0.6, at.y - size * 1.2, 1, 1, col.lightened(0.3))
	a.disc(at + Vector2(size * 1.1, -size * 0.2), size * 0.5, col.darkened(0.1))


static func lamp(a: EventArt.Art, x: float, base: float, col: Color) -> void:
	a.rect(x, base - 10, 1, 10, LINE)
	a.rect(x - 1, base - 1, 3, 1, LINE)
	a.rect(x - 1, base - 12, 3, 2, LINE)
	a.rect(x, base - 11, 1, 1, col)
	glow(a, Vector2(x, base - 11), 7.0, col)


static func flag(a: EventArt.Art, top: Vector2, col: Color, t: float) -> void:
	a.rect(top.x, top.y, 1, 14, Palette.ART["bark"])
	a.rect(top.x, top.y - 1, 1, 1, Palette.GOLD)
	for k in 8:
		var wave := roundf(sin(t * 6.0 + k * 0.8))
		a.rect(top.x + 1 + k, top.y + 1 + wave, 1, 5, col if k < 7 else col.darkened(0.3))
		a.rect(top.x + 1 + k, top.y + 1 + wave, 1, 1, col.lightened(0.25))
		a.rect(top.x + 1 + k, top.y + 5 + wave, 1, 1, col.darkened(0.25))


static func vignette(a: EventArt.Art) -> void:
	if _edge.is_empty():
		for y in range(0, H, 2):
			for x in range(0, W, 2):
				var d := Vector2((x - W * 0.5) / (W * 0.5), (y - H * 0.5) / (H * 0.5)).length()
				if d > 0.85 and EventArt.dith(x, y) < (d - 0.85) * 2.5:
					_edge.append(Vector2i(x, y))
	for p in _edge:
		a.rect(p.x, p.y, 2, 2, Color(0, 0, 0, 0.35))


static func figure(a: EventArt.Art, feet: Vector2, body: Color, s: float, arms: Vector2) -> void:
	var skin := SKIN if tone.a == 0.0 else tone
	var hair: Color = Palette.ART["bark"] if tone.a == 0.0 else tone.darkened(0.25)
	var hw := 2.0 * s
	var pants := body.darkened(0.55) if tone.a == 0.0 else tone.darkened(0.1)
	for side in 2:
		var lx := feet.x - hw * 0.8 if side == 0 else feet.x + hw * 0.8 - s * 1.4
		a.rect(lx - 1, feet.y - 4.0 * s, s * 1.4 + 2, 4.0 * s, LINE)
		a.rect(lx, feet.y - 4.0 * s, s * 1.4, 4.0 * s - s * 0.8, pants.lightened(0.08 * side))
		a.rect(lx, feet.y - s * 0.8, s * 1.4 + (1 if side == 1 else 0), s * 0.8, LINE.lightened(0.15))
	var top := feet.y - 9.0 * s
	a.rect(feet.x - hw - 1, top - 1, hw * 2.0 + 2, 5.0 * s + 2, LINE)
	a.rect(feet.x - hw, top, hw * 2.0, 5.0 * s, body)
	a.rect(feet.x + hw * 0.35, top, hw * 0.65, 5.0 * s, body.darkened(0.2))
	a.rect(feet.x - hw, top, hw * 2.0, 1, body.lightened(0.2))
	for y in range(int(top), int(top + 5.0 * s), 2):
		a.rect(feet.x + hw * 0.35 - 1, y, 1, 1, body.darkened(0.2))
	a.rect(feet.x - hw, top, 1, 5.0 * s, body.lightened(0.15))
	a.rect(feet.x - hw * 0.45, top + s * 1.4, 1, s * 2.4, body.darkened(0.12))
	a.rect(feet.x + hw * 0.1, top + s * 2.0, 1, s * 1.6, body.darkened(0.12))
	a.rect(feet.x - s, top, s * 2.0, maxf(1.0, s * 0.4), body.lightened(0.3))
	for y in range(int(top + s), int(feet.y - 5.0 * s), maxi(2, int(s))):
		a.rect(feet.x - 0.5, y, 1, 1, body.darkened(0.35))
	a.rect(feet.x - hw, feet.y - 5.0 * s, hw * 2.0, maxf(1.0, s * 0.5), body.darkened(0.45))
	a.rect(feet.x - s * 0.3, feet.y - 5.0 * s, maxf(1.0, s * 0.5), maxf(1.0, s * 0.5), Palette.GOLD.darkened(0.2))
	a.rect(feet.x - s * 0.5, top, s, s * 0.8, skin.darkened(0.1))
	_head(a, Vector2(feet.x - 1.5 * s, feet.y - 12.5 * s), s, skin, hair)
	_arms(a, feet, body, s, arms)


static func _head(a: EventArt.Art, at: Vector2, s: float, skin: Color, hair: Color) -> void:
	var w := 3.0 * s
	var h := 3.5 * s
	a.rect(at.x - 1, at.y, w + 2, h, LINE)
	a.rect(at.x, at.y - 1, w, h + 2, LINE)
	a.rect(at.x, at.y, w, h, skin)
	a.rect(at.x + w - s * 0.8, at.y, s * 0.8, h, skin.darkened(0.1))
	a.rect(at.x, at.y, w, s * 1.1, hair)
	a.rect(at.x, at.y, s * 0.8, s * 2.4, hair)
	a.rect(at.x + s * 0.8, at.y + s * 1.1, s * 0.9, maxf(1.0, s * 0.35), hair)
	a.rect(at.x + w - 1, at.y - 1, 1, 1, LINE)
	var px := maxf(1.0, s * 0.4)
	a.rect(at.x + s * 1.9, at.y + s * 1.4, px, px, LINE)
	a.rect(at.x + s * 1.7, at.y + s * 1.15, px * 1.6, 1, hair.darkened(0.2))
	a.rect(at.x + w, at.y + s * 1.8, 1, px, skin.darkened(0.15))
	a.rect(at.x + s * 1.6, at.y + s * 2.7, px * 1.5, 1, skin.darkened(0.35))
	a.rect(at.x + s * 1.2, at.y + s * 2.1, px, px, Color("e8907a") if tone.a == 0.0 else skin.lightened(0.1))


static func _arms(a: EventArt.Art, feet: Vector2, body: Color, s: float, arms: Vector2) -> void:
	var hw := 2.0 * s
	var skin := SKIN if tone.a == 0.0 else tone
	for layer in 2:
		for side in 2:
			var ang := arms.x if side == 0 else arms.y
			var sh := Vector2(feet.x + (-hw - s * 0.6 if side == 0 else hw - s * 0.4), feet.y - 8.5 * s)
			var dir := Vector2(sin(ang) * (-1.0 if side == 0 else 1.0), cos(ang))
			for k in 5:
				var p := sh + dir * k * s * 0.8
				if layer == 0:
					a.rect(p.x - 1, p.y - 1, s + 2, s + 2, LINE)
				else:
					a.rect(p.x, p.y, s, s, (body.darkened(0.08 + side * 0.12)) if k < 4 else skin)


static func rays(a: EventArt.Art, from: Vector2, n: int, length: float, col: Color) -> void:
	for k in n:
		var ang := PI * 0.5 + (k - n * 0.5) * 0.16
		a.line(from, from + Vector2(cos(ang), sin(ang)) * length, Color(col, 0.07 + 0.04 * (k % 2)), 2.0 + k % 3)


static func birds(a: EventArt.Art, t: float, at: Vector2, n: int) -> void:
	for k in n:
		var p := at + Vector2(fmod(t * (8.0 + k) + k * 13.0, W + 30.0) - 15.0 - at.x, sin(t + k) * 3.0 + (k % 3) * 5.0)
		var up := int(t * 6.0 + k) % 2 == 0
		a.rect(p.x, p.y, 1, 1, LINE)
		a.rect(p.x - 1, p.y + (-1 if up else 0), 1, 1, LINE)
		a.rect(p.x + 1, p.y + (-1 if up else 0), 1, 1, LINE)


static func sparks(a: EventArt.Art, at: Vector2, t: float, n: int, col: Color) -> void:
	for k in n:
		var ph := fmod(t * 1.4 + k * 0.137, 1.0)
		var v := Vector2(cos(k * 2.3) * 22.0, -18.0 - (k % 4) * 6.0)
		var p := at + v * ph + Vector2(0, 30.0 * ph * ph)
		a.rect(p.x, p.y, 1, 1, Color(col, 1.0 - ph))


static func grass(a: EventArt.Art, y: float, t: float, col: Color) -> void:
	for x in range(0, W, 2):
		var h := 3.0 + (x * 7) % 5
		var lean := roundf(sin(t * 1.5 + x * 0.2) * 1.0)
		a.rect(x, y - h, 1, h, col)
		a.rect(x + lean, y - h - 1, 1, 1, col.lightened(0.15))


static func mist(a: EventArt.Art, y: float, t: float, col: Color) -> void:
	for k in 3:
		var x := fmod(t * (3.0 + k) + k * 50.0, W + 60.0) - 60.0
		a.rect(x, y + k * 3, 70 + k * 10, 2, Color(col, 0.18))
		a.rect(x + 20, y + k * 3 - 1, 40, 1, Color(col, 0.12))


static func cut(a: EventArt.Art, t: float, at: float) -> void:
	var k := 1.0 - absf(t - at) / 0.35
	if k > 0.0:
		a.rect(0, 0, W, H, Color(0, 0, 0, clampf(k * 1.4, 0.0, 1.0)))


static func confetti(a: EventArt.Art, t: float, n: int) -> void:
	for k in n:
		var ph := fmod(t * 0.4 + k * 0.071, 1.0)
		var x := fmod(k * 37.0 + sin(t * 2.0 + k) * 4.0, W)
		a.rect(x, ph * H, 1 + k % 2, 1, Palette.PEOPLE[k % 4].lightened(0.2))


static func firework(a: EventArt.Art, c: Vector2, t: float, col: Color) -> void:
	var ph := fmod(t * 0.6, 1.0)
	if ph < 0.25:
		a.rect(c.x, c.y + 40.0 * (1.0 - ph * 4.0), 1, 2, Color(col, 0.8))
		return
	var r := (ph - 0.25) * 30.0
	for k in 12:
		var d := Vector2.from_angle(k * TAU / 12.0) * r
		a.rect(c.x + d.x, c.y + d.y + r * r * 0.02, 1, 1, Color(col.lightened(0.3), 1.0 - ph))


static func hand(feet: Vector2, s: float, ang: float, side: int) -> Vector2:
	var sh := Vector2(feet.x + (-2.6 * s if side == 0 else 1.6 * s), feet.y - 8.5 * s)
	return sh + Vector2(sin(ang) * (-1.0 if side == 0 else 1.0), cos(ang)) * 3.2 * s + Vector2(s, s) * 0.5
