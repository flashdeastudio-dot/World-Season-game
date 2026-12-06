@tool
class_name HospitalArt
extends RefCounted

const FLOOR := 140.0
const BOTTOM := 180.0
const ZONES := [
	[0.0, 240.0, Color("cdd9e4"), Color("a9bccd")],
	[240.0, 680.0, Color("cfe0d6"), Color("9fbfae")],
	[680.0, 980.0, Color("efe2c8"), Color("cdb58f")],
	[980.0, 1280.0, Color("f2e6a8"), Color("d9c070")],
]
const LINE := Color("1a1626")
const STEEL := [Color("5a6274"), Color("9aa2b4"), Color("d8dde8")]


static func box(a: EventArt.Art, x: float, y: float, w: float, h: float, col: Color) -> void:
	a.rect(x - 1, y - 1, w + 2, h + 2, LINE)
	a.rect(x, y, w, h, col)
	a.rect(x, y, w, 1, col.lightened(0.22))
	a.rect(x, y, 1, h, col.lightened(0.1))
	a.rect(x + w - 1, y + 1, 1, h - 1, col.darkened(0.2))
	a.rect(x + 1, y + h - 1, w - 1, 1, col.darkened(0.28))


static func back(a: EventArt.Art, cam: float, t: float) -> void:
	var x0 := int(cam) - 4
	var x1 := int(cam) + 326
	for z: Array in ZONES:
		var l := maxf(z[0], x0)
		var r := minf(z[1], x1)
		if r <= l:
			continue
		var wall: Color = z[2]
		var low: Color = z[3]
		for band in 4:
			a.rect(l, 6 + band * 25, r - l, 25, wall.darkened(0.06 - band * 0.02))
		for xx in range(int(l) - int(l) % 16, int(r), 16):
			for yy in range(16, int(FLOOR) - 40, 16):
				a.rect(xx + ((yy / 16) % 2) * 8, yy, 1, 1, wall.darkened(0.08))
		a.rect(l, FLOOR - 34, r - l, 34, low)
		a.rect(l, FLOOR - 36, r - l, 1, LINE)
		a.rect(l, FLOOR - 35, r - l, 2, low.lightened(0.25))
		a.rect(l, FLOOR - 4, r - l, 4, low.darkened(0.3))
		a.rect(l, FLOOR - 5, r - l, 1, low.darkened(0.1))
		for xx in range(int(l) - int(l) % 24, int(r), 24):
			a.rect(xx, FLOOR - 33, 1, 29, low.darkened(0.12))
			a.rect(xx + 1, FLOOR - 33, 1, 29, low.lightened(0.1))
		a.rect(l, 0, r - l, 6, Color("3a4250"))
		a.rect(l, 6, r - l, 1, LINE)
		a.rect(l, 7, r - l, 2, Color(0, 0, 0, 0.12))
	_floor(a, x0, x1)
	for lx in range(60, 1280, 120):
		if lx < x0 - 40 or lx > x1 + 40:
			continue
		var flick := lx == 540 and sin(t * 23.0) * sin(t * 3.1) > 0.6
		_lamp(a, lx, not flick)


static func _floor(a: EventArt.Art, x0: int, x1: int) -> void:
	a.rect(x0, FLOOR, x1 - x0, BOTTOM - FLOOR, Color("8d9aa5"))
	for row in 4:
		var y := FLOOR + row * 10
		var off := 0 if row % 2 == 0 else 10
		a.rect(x0, y + 1, x1 - x0, 1, Color("a2aeb8"))
		for xx in range(x0 - x0 % 20 - 20 + off, x1, 20):
			a.rect(xx, y, 1, 10, Color("6f7c87"))
			a.rect(xx + 1, y + 1, 1, 9, Color("9aa6b0"))
		a.rect(x0, y, x1 - x0, 1, Color("6f7c87"))
		a.rect(x0, y + 9, x1 - x0, 1, Color(0, 0, 0, 0.05 + row * 0.02))
	a.rect(x0, FLOOR, x1 - x0, 1, LINE)


static func _lamp(a: EventArt.Art, x: float, on: bool) -> void:
	box(a, x - 14, 6, 28, 3, STEEL[1])
	a.rect(x - 13, 9, 26, 1, Palette.CITY_COMMON["lit"] if on else STEEL[0])
	if not on:
		return
	for y in range(10, int(FLOOR), 4):
		var half := 12.0 + (y - 10) * 0.32
		var alpha := 0.06 * (1.0 - (y - 10) / FLOOR)
		a.rect(x - half, y, half * 2.0, 4, Color(1, 0.97, 0.8, alpha))
		if (y / 4) % 2 == 0:
			a.rect(x - half - 2, y, 2, 4, Color(1, 0.97, 0.8, alpha * 0.5))
			a.rect(x + half, y, 2, 4, Color(1, 0.97, 0.8, alpha * 0.5))
	a.rect(x - 40, FLOOR + 1, 80, 2, Color(1, 1, 1, 0.14))
	a.rect(x - 24, FLOOR + 3, 48, 2, Color(1, 1, 1, 0.08))


static func door(a: EventArt.Art, dx: float, open: bool, locked: bool) -> void:
	box(a, dx - 13, FLOOR - 68, 26, 68, STEEL[1])
	a.rect(dx - 13, FLOOR - 68, 26, 2, STEEL[2])
	if open:
		a.rect(dx - 10, FLOOR - 64, 20, 64, Color("2a2636"))
		for k in 8:
			a.rect(dx - 10, FLOOR - 64 + k * 8, 20, 8, Color(1, 0.95, 0.7, 0.02 * k))
		a.rect(dx - 10, FLOOR - 64, 20, 2, Color("1a1626"))
		box(a, dx + 8, FLOOR - 64, 5, 64, Palette.ART["wood_light"])
		return
	box(a, dx - 10, FLOOR - 64, 20, 64, Palette.ART["wood_light"])
	a.rect(dx - 8, FLOOR - 30, 16, 1, Palette.ART["wood"])
	a.rect(dx - 8, FLOOR - 30, 1, 26, Palette.ART["wood"])
	box(a, dx - 6, FLOOR - 56, 12, 14, Palette.SPACE["glass"])
	a.line(Vector2(dx - 5, FLOOR - 46), Vector2(dx + 1, FLOOR - 55), Color(1, 1, 1, 0.5), 1.0)
	a.rect(dx + 4, FLOOR - 35, 4, 3, LINE)
	a.rect(dx + 5, FLOOR - 34, 3, 1, Palette.GOLD)
	if locked:
		box(a, dx - 6, FLOOR - 40, 12, 5, Palette.DANGER)
		a.rect(dx - 4, FLOOR - 38, 8, 1, Color.WHITE)


static func window(a: EventArt.Art, ci: CanvasItem, cam: float, r: Rect2, city: Texture2D, t: float) -> void:
	a.rect(r.position.x - 4, r.position.y - 4, r.size.x + 8, r.size.y + 8, LINE)
	a.rect(r.position.x - 3, r.position.y - 3, r.size.x + 6, r.size.y + 6, Color.WHITE)
	a.rect(r.position.x - 1, r.position.y - 1, r.size.x + 2, r.size.y + 2, LINE)
	var sky: Array = Palette.ART["night"]
	for k in 3:
		a.rect(r.position.x, r.position.y + k * r.size.y / 3.0, r.size.x, r.size.y / 3.0 + 1, sky[k])
	a.disc(r.position + Vector2(r.size.x * 0.78, 8), 3.0, Color("f4efe0"))
	a.disc(r.position + Vector2(r.size.x * 0.78 + 1, 7), 2.5, sky[0])
	for k in 9:
		var sx := r.position.x + fmod(k * 17.0 + cam * 0.05, r.size.x)
		if sin(t * 2.0 + k) > -0.4:
			a.rect(sx, r.position.y + 2 + (k * 7) % int(r.size.y * 0.4), 1, 1, Palette.SPACE["star"][k % 3])
	if city != null:
		var h := r.size.y * 0.62
		var w := h * city.get_size().x / maxf(1.0, city.get_size().y)
		var px := r.position.x + (r.size.x - w) * 0.5 + (cam - r.position.x) * 0.06
		var src := Rect2(Vector2.ZERO, city.get_size())
		var dst := Rect2(Vector2(px - cam, r.end.y - h), Vector2(w, h))
		var clip := dst.intersection(Rect2(r.position - Vector2(cam, 0), r.size))
		if clip.has_area():
			var f := Vector2(src.size.x / dst.size.x, src.size.y / dst.size.y)
			ci.draw_texture_rect_region(city, clip, Rect2((clip.position - dst.position) * f, clip.size * f))
	a.line(r.position + Vector2(4, r.size.y - 4), r.position + Vector2(r.size.x * 0.4, 4), Color(1, 1, 1, 0.05), 2.0)
	a.rect(r.position.x + r.size.x * 0.5 - 1, r.position.y, 2, r.size.y, Color.WHITE)
	a.rect(r.position.x, r.position.y + r.size.y * 0.5, r.size.x, 1, Color(1, 1, 1, 0.7))
	for side in 2:
		var cx := r.position.x - 8 if side == 0 else r.end.x + 2
		a.rect(cx - 1, r.position.y - 6, 8, r.size.y + 14, LINE)
		a.rect(cx, r.position.y - 5, 6, r.size.y + 12, Color("7aa0c8"))
		for yy in range(int(r.position.y) - 5, int(r.end.y) + 7, 1):
			a.rect(cx + 1 + (yy % 4) / 2, yy, 1, 1, Color("5a80a8"))
		a.rect(cx, r.position.y - 5, 6, 1, Color("a8c4e0"))
	box(a, r.position.x - 10, r.position.y - 8, r.size.x + 20, 2, STEEL[1])
	box(a, r.position.x - 4, r.end.y + 3, r.size.x + 8, 3, Color("f4f6ff"))


static func ward(a: EventArt.Art, t: float, found: Dictionary) -> void:
	box(a, 48, FLOOR - 40, 3, 40, STEEL[1])
	box(a, 122, FLOOR - 30, 3, 30, STEEL[1])
	box(a, 51, FLOOR - 24, 71, 7, Color.WHITE)
	box(a, 51, FLOOR - 17, 71, 3, Color("9fb0bf"))
	box(a, 54, FLOOR - 30, 16, 6, Color("f4f6ff"))
	a.rect(56, FLOOR - 26, 12, 1, Color("d0d8e4"))
	box(a, 72, FLOOR - 27, 50, 5, HospitalFolk.GOWN[1])
	for k in 6:
		a.rect(76 + k * 8, FLOOR - 26, 1, 4, HospitalFolk.GOWN[0])
	a.rect(72, FLOOR - 27, 50, 1, HospitalFolk.GOWN[2])
	a.rect(53, FLOOR - 13, 2, 13, STEEL[0])
	a.rect(118, FLOOR - 13, 2, 13, STEEL[0])
	a.disc(Vector2(54, FLOOR - 1), 1.5, LINE)
	a.disc(Vector2(119, FLOOR - 1), 1.5, LINE)
	if not found.has("coin"):
		a.rect(85, FLOOR - 2, 2, 2, Palette.GOLD)
		a.rect(85, FLOOR - 2, 1, 1, Color.WHITE)
	a.rect(112, 6, 1, 26, LINE)
	var sway := sin(t * 1.3) * 3.0
	EraKit.cloud(a, Vector2(112 + sway, 35), 3.5, Color.WHITE)
	for k in 3:
		a.rect(108 + sway + k * 4, 41 + (int(t * 8.0) + k * 2) % 6, 1, 2, Color("7fb6ff"))
	EraKit.glow(a, Vector2(146, FLOOR - 60), 14.0, Color(Palette.GOOD, 0.06))
	box(a, 132, FLOOR - 70, 28, 20, STEEL[0])
	a.rect(134, FLOOR - 68, 24, 16, Color("0e1a14"))
	var beat := fmod(t * 1.2, 1.0)
	for k in 24:
		var spike := absf(k / 24.0 - beat) < 0.04
		a.rect(134 + k, FLOOR - 61 + (-6 if spike else 0), 1, 1 + (6 if spike else 0), Palette.GOOD)
	a.rect(135, FLOOR - 67, 5, 1, Color(Palette.GOOD, 0.6))
	box(a, 146, FLOOR - 50, 2, 50, STEEL[1])
	box(a, 141, FLOOR - 3, 12, 2, STEEL[0])
	box(a, 170, FLOOR - 82, 1, 82, STEEL[2])
	box(a, 166, FLOOR - 86, 9, 10, Color(Palette.SPACE["lab"], 0.75))
	a.rect(167, FLOOR - 85, 2, 8, Color(1, 1, 1, 0.4))
	for k in 4:
		_drawing(a, Vector2(186 + (k % 2) * 20, 30 + (k / 2) * 22), k)
	box(a, 128, FLOOR - 16, 14, 16, Palette.ART["wood"])
	a.rect(130, FLOOR - 11, 10, 1, Palette.ART["wood"].darkened(0.3))
	a.rect(134, FLOOR - 9, 2, 1, Palette.GOLD)
	box(a, 132, FLOOR - 24, 6, 8, Palette.SPACE["glass"])
	a.rect(135, FLOOR - 28, 1, 5, Palette.TREE["spring"][0])
	a.disc(Vector2(135, FLOOR - 29), 2, Palette.PEOPLE[0])
	a.rect(134, FLOOR - 30, 1, 1, Color.WHITE)


static func _drawing(a: EventArt.Art, at: Vector2, s: int) -> void:
	a.rect(at.x + 1, at.y + 1, 16, 18, Color(0, 0, 0, 0.15))
	a.rect(at.x - 1, at.y - 1, 18, 20, LINE)
	a.rect(at.x, at.y, 16, 18, Color.WHITE)
	a.rect(at.x, at.y + 17, 16, 1, Color("e0e0e8"))
	a.rect(at.x + 6, at.y - 2, 4, 2, Color(Palette.CITY_COMMON["lit"], 0.8))
	var c: Color = Palette.PEOPLE[s]
	match s:
		0:
			a.rect(at.x + 7, at.y + 10, 2, 6, Palette.ART["bark"])
			a.disc(at + Vector2(8, 8), 4, c)
			a.rect(at.x + 6, at.y + 6, 1, 1, c.lightened(0.3))
		1:
			a.disc(at + Vector2(8, 11), 4, c)
			a.disc(at + Vector2(8, 8), 2, Palette.GOLD)
		2:
			for k in 3:
				a.rect(at.x + 3 + k, at.y + 5 + k * 4, 9, 1, c)
		3:
			a.rect(at.x + 7, at.y + 4, 2, 11, c)
			a.rect(at.x + 3, at.y + 9, 10, 2, c)
	a.rect(at.x + 2, at.y + 15, 4, 1, Color("404040"))


static func corridor(a: EventArt.Art, t: float, tv: String) -> void:
	box(a, 276, FLOOR - 26, 56, 26, Color("c9d3dc"))
	a.rect(277, FLOOR - 25, 54, 3, Color("8fa3b5"))
	a.rect(280, FLOOR - 18, 48, 1, Color("aebccb"))
	box(a, 312, FLOOR - 34, 14, 8, STEEL[0])
	a.rect(313, FLOOR - 33, 12, 6, Color("2a5a7a"))
	a.rect(314, FLOOR - 32, 4, 1, Color(1, 1, 1, 0.4))
	box(a, 284, FLOOR - 30, 8, 4, Color("f4efe0"))
	box(a, 328, FLOOR - 64, 18, 20, Color.WHITE)
	a.rect(328, FLOOR - 64, 18, 4, Palette.DANGER)
	for k in 12:
		a.rect(330 + (k % 4) * 4, FLOOR - 58 + (k / 4) * 4, 2, 2, Color("9aa6b8") if k != 7 else Palette.DANGER)
	_aquarium(a, Vector2(380, FLOOR - 52), t)
	_tv(a, Vector2(482, 26), t, tv)
	_wet_sign(a, Vector2(457, FLOOR))
	for k in 4:
		a.rect(440 + k * 14, FLOOR + 2 + (k % 2) * 3, 10, 1, Color(1, 1, 1, 0.35))
		a.rect(442 + k * 14, FLOOR + 3 + (k % 2) * 3, 4, 1, Color(0.6, 0.85, 1.0, 0.3))
	_heart_painting(a, Vector2(546, 30), t)
	box(a, 590, FLOOR - 16, 22, 3, Palette.ART["wood"])
	box(a, 599, FLOOR - 13, 3, 13, Palette.ART["wood"])
	for k in 4:
		a.disc(Vector2(593 + k * 5, FLOOR - 18), 1.5, LINE)
		a.disc(Vector2(593 + k * 5, FLOOR - 18), 1.0, Palette.ART["void"][2] if k % 2 == 0 else Color.WHITE)
	_plant(a, Vector2(664, FLOOR), t)


static func _wet_sign(a: EventArt.Art, at: Vector2) -> void:
	a.line(at + Vector2(-5, 0), at + Vector2(-1, -15), LINE, 2.0)
	a.line(at + Vector2(5, 0), at + Vector2(1, -15), LINE, 2.0)
	for y in range(-14, -1):
		var half := 1.0 + (y + 14) * 0.3
		a.rect(at.x - half, at.y + y, half * 2.0, 1, Palette.GOLD)
	a.rect(at.x - 1, at.y - 10, 2, 4, LINE)
	a.rect(at.x - 1, at.y - 5, 2, 1, LINE)


static func _plant(a: EventArt.Art, at: Vector2, t: float) -> void:
	box(a, at.x - 6, at.y - 10, 12, 10, Color("c8603a"))
	a.rect(at.x - 6, at.y - 10, 12, 2, Color("e07a4a"))
	for k in 7:
		var ang := -PI * 0.5 + (k - 3) * 0.35 + sin(t + k) * 0.05
		var tip := at + Vector2(0, -10) + Vector2.from_angle(ang) * (14.0 + (k % 3) * 4.0)
		a.line(at + Vector2(0, -10), tip, Palette.TREE["summer"][0], 2.0)
		a.rect(tip.x, tip.y, 1, 1, Palette.TREE["summer"][1])


static func _aquarium(a: EventArt.Art, at: Vector2, t: float) -> void:
	box(a, at.x - 4, at.y + 24, 48, 28, Palette.ART["wood"])
	a.rect(at.x - 2, at.y + 30, 44, 1, Palette.ART["wood"].darkened(0.3))
	a.rect(at.x + 18, at.y + 36, 4, 2, Palette.GOLD)
	a.rect(at.x - 1, at.y - 1, 42, 26, LINE)
	a.rect(at.x, at.y, 40, 24, Color("2a6a9a"))
	a.rect(at.x, at.y, 40, 4, Color("4a8aba"))
	a.rect(at.x, at.y + 20, 40, 4, Color("c2a46a"))
	for k in 6:
		a.rect(at.x + 3 + k * 6, at.y + 20, 2, 1, Color("e0c48a"))
	for k in 3:
		var sx := at.x + 4 + k * 12
		a.rect(sx + roundf(sin(t * 1.5 + k)), at.y + 4, 3, 16, Color(1, 1, 1, 0.04))
	for k in 4:
		var h := 6 + k * 2
		a.rect(at.x + 6 + k * 9 + roundf(sin(t * 2.0 + k)), at.y + 20 - h, 1, h, Palette.TREE["spring"][k % 2])
	for k in 5:
		var fx := at.x + 4 + fmod(t * (6.0 + k * 2.0) + k * 9.0, 32.0)
		var fy := at.y + 6 + (k * 3) % 12 + sin(t * 2.0 + k) * 1.5
		var col: Color = Palette.PEOPLE[k] if k < 4 else Color("120a1a")
		if k == 4:
			fx = at.x + 18 + sin(t * 0.5) * 2.0
			fy = at.y + 15
		a.rect(fx, fy, 3, 2, col)
		a.rect(fx - 1, fy, 1, 2, col.darkened(0.3))
		a.rect(fx + 2, fy, 1, 1, Color.WHITE if k < 4 else Palette.SPACE["crystal"])
	for k in 3:
		var bub := fmod(t * 10.0 + k * 7.0, 20.0)
		a.rect(at.x + 30 + k, at.y + 20 - bub, 1, 1, Color(1, 1, 1, 0.6))
	a.rect(at.x, at.y, 2, 24, Color(1, 1, 1, 0.15))


static func _tv(a: EventArt.Art, at: Vector2, t: float, text: String) -> void:
	box(a, at.x - 2, at.y - 2, 48, 32, Color("2a2a36"))
	a.rect(at.x, at.y, 44, 28, Palette.ART["night"][0])
	var news: Array = Palette.ART["day"]
	a.rect(at.x + 2, at.y + 2, 40, 16, news[1])
	a.rect(at.x + 2, at.y + 2, 40, 5, news[0])
	a.disc(at + Vector2(14, 10), 5, Palette.PEOPLE[2])
	a.disc(at + Vector2(13, 9), 2, Palette.PEOPLE[2].lightened(0.3))
	for k in 4:
		a.rect(at.x + 24 + k * 3, at.y + 6 + (int(t * 10.0) + k) % 6, 2, 1, Color.WHITE)
	a.rect(at.x + 2, at.y + 19, 40, 7, Palette.DANGER.darkened(0.3))
	var shift := fmod(t * 18.0, float(PixelFont.width(text, 1) + 40))
	for k in text.length():
		var cx := at.x + 42.0 - shift + k * 6.0
		if cx >= at.x + 2.0 and cx <= at.x + 37.0:
			PixelFont.write(a, text[k], Vector2i(int(cx), int(at.y) + 19), 1, Color.WHITE)
	for y in range(int(at.y), int(at.y) + 28, 2):
		a.rect(at.x, y, 44, 1, Color(0, 0, 0, 0.12))
	a.rect(at.x + 20, at.y + 30, 4, 3, LINE)


static func _heart_painting(a: EventArt.Art, at: Vector2, t: float) -> void:
	a.rect(at.x - 1, at.y + 1, 32, 28, Color(0, 0, 0, 0.15))
	box(a, at.x - 3, at.y - 3, 34, 30, Palette.GOLD)
	a.rect(at.x - 2, at.y - 2, 32, 1, Palette.GOLD.lightened(0.4))
	a.rect(at.x, at.y, 28, 24, Palette.ART["void"][0])
	var r := 6.0 + sin(t * 2.0) * 1.0
	EraKit.glow(a, at + Vector2(14, 12), r + 5.0, Color(Palette.ART["void"][2], 0.25))
	a.disc(at + Vector2(14, 12), r + 2, Palette.ART["void"][1])
	a.disc(at + Vector2(14, 12), r, Palette.ART["void"][2])
	a.rect(at.x + 13, at.y + 11, 2, 2, Palette.SPACE["crystal"])


static func cafe(a: EventArt.Art, t: float, vend_lit: bool) -> void:
	EraKit.glow(a, Vector2(715, FLOOR - 34), 18.0, Color(1.0, 0.8, 0.4, 0.05))
	box(a, 701, FLOOR - 55, 28, 55, Palette.PEOPLE[1].darkened(0.2))
	box(a, 704, FLOOR - 50, 18, 30, Palette.SPACE["glass"])
	for k in 6:
		box(a, 706 + (k % 3) * 6, FLOOR - 47 + (k / 3) * 12, 3, 7, Palette.PEOPLE[k % 4])
	a.rect(704, FLOOR - 36, 18, 1, STEEL[2])
	a.rect(724, FLOOR - 44, 3, 8, Palette.GOLD if vend_lit else LINE)
	if vend_lit:
		EraKit.glow(a, Vector2(725, FLOOR - 40), 5.0, Palette.GOLD)
	a.rect(705, FLOOR - 12, 18, 6, LINE)
	PixelFont.write(a, "КОФЕ", Vector2i(704, int(FLOOR) - 18), 1, Color.WHITE)
	box(a, 748, FLOOR - 70, 30, 70, Palette.ART["wood"])
	for k in 4:
		a.rect(750, FLOOR - 68 + k * 17, 26, 2, Palette.ART["bark"])
		for b in 5:
			var col: Color = Palette.PEOPLE[(b + k) % 4].darkened(0.25)
			var h := 13 - (b % 3)
			a.rect(751 + b * 5, FLOOR - 66 + k * 17 + (13 - h), 4, h, col)
			a.rect(751 + b * 5, FLOOR - 66 + k * 17 + (13 - h), 1, h, col.lightened(0.2))
			a.rect(752 + b * 5, FLOOR - 62 + k * 17, 2, 1, Palette.GOLD.darkened(0.2))
	for tx: float in [820.0, 900.0]:
		Folk.shadow(a, tx, FLOOR, 30.0)
		box(a, tx - 16, FLOOR - 20, 32, 3, Color.WHITE)
		box(a, tx - 1, FLOOR - 17, 2, 17, STEEL[1])
		box(a, tx - 22, FLOOR - 12, 6, 2, Palette.ART["wood"])
		box(a, tx - 22, FLOOR - 10, 2, 10, Palette.ART["wood"])
		box(a, tx - 22, FLOOR - 22, 2, 10, Palette.ART["wood"])
	box(a, 894, FLOOR - 24, 6, 4, Palette.DANGER)
	box(a, 904, FLOOR - 23, 4, 3, Palette.GOLD)
	box(a, 930, FLOOR - 30, 46, 30, Color("b7a27a"))
	a.rect(930, FLOOR - 32, 46, 3, Color("8f7a54"))
	a.rect(934, FLOOR - 24, 38, 1, Color("8f7a54"))
	var steam := fmod(t * 8.0, 10.0)
	a.rect(944 + sin(t * 3.0), FLOOR - 40 - steam, 1, 3, Color(1, 1, 1, 0.4))
	box(a, 938, FLOOR - 36, 10, 4, STEEL[2])
	box(a, 956, FLOOR - 37, 4, 5, Color.WHITE)


static func playroom(a: EventArt.Art, t: float, found: Dictionary) -> void:
	for k in 14:
		var sx := 1000 + (k * 41) % 270
		var sy := 14 + (k * 23) % 60
		var tw := sin(t * 2.0 + k) > 0.0
		a.rect(sx, sy, 1, 1, Palette.GOLD.lightened(0.3))
		if tw:
			a.rect(sx - 1, sy, 3, 1, Color(Palette.GOLD, 0.4))
			a.rect(sx, sy - 1, 1, 3, Color(Palette.GOLD, 0.4))
	_rug(a, Vector2(1010, FLOOR + 6), t)
	box(a, 1080, FLOOR - 60, 40, 3, Palette.ART["wood"])
	box(a, 1080, FLOOR - 40, 40, 3, Palette.ART["wood"])
	box(a, 1084, FLOOR - 70, 6, 10, Palette.PEOPLE[0])
	box(a, 1092, FLOOR - 68, 6, 8, Palette.PEOPLE[3])
	a.disc(Vector2(1110, FLOOR - 65), 4.0, LINE)
	a.disc(Vector2(1110, FLOOR - 65), 3.0, Palette.PEOPLE[1])
	a.rect(1109, FLOOR - 67, 1, 1, Color.WHITE)
	if not found.has("cartridge"):
		box(a, 1104, FLOOR - 49, 8, 9, STEEL[0])
		a.rect(1105, FLOOR - 48, 6, 4, Palette.GOLD)
	box(a, 1086, FLOOR - 48, 10, 8, Color("c77dff"))
	for k in 3:
		box(a, 1130 + k * 7, FLOOR - 6 - (k % 2) * 6, 6, 6, Palette.PEOPLE[k + 1])
		a.rect(1132 + k * 7, FLOOR - 4 - (k % 2) * 6, 2, 2, Color.WHITE)
	Folk.shadow(a, 1222, FLOOR, 64.0)
	box(a, 1190, FLOOR - 26, 64, 4, Palette.ART["wood_light"])
	box(a, 1194, FLOOR - 22, 3, 22, Palette.ART["wood"])
	box(a, 1247, FLOOR - 22, 3, 22, Palette.ART["wood"])
	EraKit.glow(a, Vector2(1224, FLOOR - 42), 18.0, Color(0.5, 0.7, 1.0, 0.05))
	box(a, 1206, FLOOR - 54, 36, 26, STEEL[0])
	a.rect(1209, FLOOR - 51, 30, 19, Palette.ART["night"][0])
	for k in 10:
		a.rect(1211 + (k * 7) % 26, FLOOR - 49 + (k * 5) % 15, 1, 1, Palette.SPACE["star"][k % 3])
	a.disc(Vector2(1224, FLOOR - 42), 3 + sin(t * 3.0), Palette.GOLD)
	box(a, 1220, FLOOR - 29, 8, 3, STEEL[1])
	box(a, 1212, FLOOR - 27, 24, 1, STEEL[2])
	box(a, 1172, FLOOR - 18, 14, 3, Palette.ART["cloak"])
	box(a, 1172, FLOOR - 32, 3, 14, Palette.ART["cloak"])
	box(a, 1178, FLOOR - 15, 2, 15, STEEL[0])
	a.rect(1173, FLOOR - 1, 12, 1, LINE)


static func _rug(a: EventArt.Art, at: Vector2, t: float) -> void:
	box(a, at.x, at.y, 60, 12, Palette.ART["wood"])
	for k in 4:
		a.rect(at.x + 2 + (k % 2) * 28, at.y + 1 + (k / 2) * 5, 28, 5, Palette.PEOPLE[[0, 1, 3, 2][k]].darkened(0.1))
	box(a, at.x + 26, at.y + 4, 8, 4, Palette.ART["void"][1])
	a.rect(at.x + 29, at.y + 5, 2, 2, Palette.ART["void"][2] if sin(t * 4.0) > 0.0 else Palette.SPACE["crystal"])
	a.rect(at.x + 2, at.y + 6, 56, 1, Color("3d7fbf"))
	for k in range(0, 60, 4):
		a.rect(at.x + k, at.y + 12, 2, 2, Palette.ART["wood"].lightened(0.2))
