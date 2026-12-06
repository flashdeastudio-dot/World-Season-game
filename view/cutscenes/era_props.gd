@tool
class_name EraProps
extends RefCounted

const LINE := EraKit.LINE


static func roof(a: EventArt.Art, at: Vector2, half: float, rows: int, col: Color) -> void:
	for k in rows:
		var span := roundf(half * (k + 1) / rows)
		a.rect(at.x - span - 1, at.y + k, span * 2.0 + 3, 1, LINE)
		a.rect(at.x - span, at.y + k, span * 2.0 + 1, 1, col if k % 2 == 0 else col.darkened(0.12))
		a.rect(at.x, at.y + k, span + 1, 1, Color(0.05, 0.03, 0.12, 0.25))
		if k % 2 == 1:
			for x in range(int(at.x - span) + (k % 4), int(at.x + span), 3):
				a.rect(x, at.y + k, 1, 1, col.darkened(0.3))
	a.rect(at.x - half - 1, at.y + rows - 1, half * 2.0 + 3, 1, col.darkened(0.4))


static func hut(a: EventArt.Art, at: Vector2, size: float, col: Color) -> void:
	EraKit.shadow(a, at, size * 2.6)
	a.rect(at.x - size - 1, at.y - size, size * 2.0 + 2, size, LINE)
	a.rect(at.x - size, at.y - size, size * 2.0, size, Palette.ART["wood"])
	EraKit.planks(a, Rect2(at.x - size, at.y - size, size * 2.0, size), Palette.ART["wood"])
	a.rect(at.x - 2, at.y - size * 0.7, 4, size * 0.7, LINE)
	a.rect(at.x - 1, at.y - size * 0.7 + 1, 2, size * 0.7 - 1, Color("ff9a3a").darkened(0.4))
	roof(a, Vector2(at.x, at.y - size * 2.0 - 1), size * 1.4, int(size) + 1, col)
	a.rect(at.x - 1, at.y - size * 2.0 - 3, 3, 2, Palette.ART["bark"])


static func tent(a: EventArt.Art, at: Vector2, h: float, col: Color) -> void:
	EraKit.shadow(a, at, h * 1.3)
	for k in int(h):
		var half := roundf(k * 0.6)
		a.rect(at.x - half - 1, at.y - h + k, half * 2.0 + 3, 1, LINE)
		a.rect(at.x - half, at.y - h + k, half * 2.0 + 1, 1, col)
		a.rect(at.x + 1, at.y - h + k, half, 1, col.darkened(0.2))
		if k == int(h * 0.55) or k == int(h * 0.6):
			a.rect(at.x - half, at.y - h + k, half * 2.0 + 1, 1, Palette.DANGER.darkened(0.2) if k % 2 else Palette.GOLD.darkened(0.2))
	a.rect(at.x - 1, at.y - h * 0.35, 3, h * 0.35, LINE)
	a.line(at + Vector2(-3, -h - 3), at + Vector2(1, -h + 2), Palette.ART["bark"], 1.0)
	a.line(at + Vector2(3, -h - 3), at + Vector2(-1, -h + 2), Palette.ART["bark"], 1.0)


static func house(a: EventArt.Art, at: Vector2, size: Vector2, wall: Color, top: Color) -> void:
	var x0 := at.x - size.x * 0.5
	var y0 := at.y - size.y
	EraKit.shadow(a, at + Vector2(1, 0), size.x + 4)
	a.rect(x0 - 1, y0, size.x + 2, size.y, LINE)
	a.rect(x0, y0, size.x, size.y, wall)
	a.rect(x0, y0, size.x, 1, wall.darkened(0.3))
	a.rect(x0 + 1, y0 + 1, 1, size.y - 1, wall.darkened(0.25))
	a.rect(x0 + size.x - 2, y0 + 1, 1, size.y - 1, wall.darkened(0.25))
	a.rect(at.x + size.x * 0.2, y0, size.x * 0.3, size.y, Color(0.05, 0.03, 0.12, 0.2))
	a.rect(x0 + 2, y0 + 2, 3, 3, LINE)
	a.rect(x0 + 3, y0 + 3, 1, 1, Palette.CITY_COMMON["lit"])
	a.rect(x0 + 1, y0 + 2, 1, 3, top.darkened(0.2))
	a.rect(at.x + 1, at.y - 5, 3, 5, LINE)
	a.rect(at.x + 2, at.y - 4, 1, 4, Palette.ART["wood"])
	roof(a, Vector2(at.x, y0 - size.x * 0.45), size.x * 0.65, int(size.x * 0.45), top)
	a.rect(at.x + size.x * 0.25, y0 - size.x * 0.4, 2, 4, LINE.lightened(0.2))


static func stall(a: EventArt.Art, at: Vector2, col: Color, t: float) -> void:
	EraKit.shadow(a, at, 14.0)
	a.rect(at.x - 6, at.y - 4, 12, 4, Palette.ART["wood"])
	a.rect(at.x - 6, at.y - 4, 12, 1, Palette.ART["wood_light"])
	for k in 4:
		a.rect(at.x - 5 + k * 3, at.y - 6, 2, 2, [Palette.DANGER, Palette.GOLD, Palette.GOOD, Color("f0ead8")][k])
	a.rect(at.x - 6, at.y - 12, 1, 8, Palette.ART["bark"])
	a.rect(at.x + 5, at.y - 12, 1, 8, Palette.ART["bark"])
	for k in 7:
		var sway := roundf(sin(t * 2.0 + k) * 0.4)
		a.rect(at.x - 7 + k * 2, at.y - 13 + sway, 2, 3, col if k % 2 == 0 else Color("f4f0e0"))
	a.rect(at.x - 7, at.y - 10, 14, 1, Color(0, 0, 0, 0.2))


static func horse(a: EventArt.Art, at: Vector2, t: float, col: Color) -> void:
	var step := roundf(sin(t * 8.0))
	EraKit.shadow(a, at, 10.0)
	a.rect(at.x - 4, at.y - 6, 9, 4, col)
	a.rect(at.x - 4, at.y - 3, 9, 1, col.darkened(0.25))
	a.rect(at.x + 4, at.y - 9, 2, 4, col)
	a.rect(at.x + 5, at.y - 10, 3, 2, col)
	a.rect(at.x + 7, at.y - 9, 1, 1, LINE)
	a.rect(at.x + 4, at.y - 10, 1, 4, LINE.lightened(0.2))
	a.rect(at.x - 5, at.y - 6, 1, 3, LINE.lightened(0.2))
	for k in 4:
		a.rect(at.x - 3 + k * 2 + (step if k % 2 else -step), at.y - 2, 1, 2, col.darkened(0.4))


static func cart(a: EventArt.Art, at: Vector2, t: float, col: Color) -> void:
	horse(a, at + Vector2(9, 0), t, Color("7a4a2a"))
	a.rect(at.x - 8, at.y - 6, 12, 4, Palette.ART["wood"])
	EraKit.planks(a, Rect2(at.x - 8, at.y - 6, 12, 4), Palette.ART["wood"])
	a.rect(at.x - 7, at.y - 9, 10, 3, col)
	a.rect(at.x - 6, at.y - 10, 4, 1, col.lightened(0.2))
	a.rect(at.x + 4, at.y - 5, 4, 1, Palette.ART["bark"])
	var spin := int(t * 6.0) % 2
	a.disc(at + Vector2(-5, -1), 2, LINE)
	a.rect(at.x - 5 - spin, at.y - 1 - (1 - spin), 1, 1, Palette.ART["wood_light"])
	a.disc(at + Vector2(1, -1), 2, LINE)
	a.rect(at.x + 1 + spin, at.y - 1 - spin, 1, 1, Palette.ART["wood_light"])


static func windmill(a: EventArt.Art, at: Vector2, t: float) -> void:
	EraKit.shadow(a, at, 12.0)
	for k in 16:
		var half := 3.0 + k * 0.2
		a.rect(at.x - half - 1, at.y - 16 + k, half * 2.0 + 2, 1, LINE)
		a.rect(at.x - half, at.y - 16 + k, half * 2.0, 1, Color("e8dcc0").darkened(0.02 * (k % 3)))
		a.rect(at.x + 1, at.y - 16 + k, half - 1, 1, Color("c8b898"))
	roof(a, Vector2(at.x, at.y - 21), 4.0, 5, Color("8a4a2a"))
	a.rect(at.x - 1, at.y - 5, 3, 5, LINE)
	var hub := at + Vector2(0, -15)
	for k in 4:
		var d := Vector2.from_angle(t * 1.2 + k * PI * 0.5)
		a.line(hub, hub + d * 11.0, Palette.ART["bark"], 1.0)
		a.line(hub + d * 4.0 + d.orthogonal() * 2.0, hub + d * 11.0 + d.orthogonal() * 2.0, Color("f0ead8"), 1.0)
	a.rect(hub.x - 1, hub.y - 1, 2, 2, LINE)


static func factory(a: EventArt.Art, r: Rect2, col: Color, t: float) -> void:
	EraKit.building(a, r, col, col.darkened(0.4), t * 0.1 + r.position.x)
	for k in range(0, int(r.size.x), 8):
		for y in 5:
			a.rect(r.position.x + k + y, r.position.y - 3 - y, 8 - y, 1, col.darkened(0.3) if y < 4 else LINE)
		a.rect(r.position.x + k + 6, r.position.y - 8, 2, 5, Color("9fe3ff").darkened(0.3))
	var cx := r.end.x - 7
	a.rect(cx - 1, r.position.y - 22, 6, 22, LINE)
	a.rect(cx, r.position.y - 21, 4, 21, Color("8a4a32"))
	a.rect(cx + 3, r.position.y - 21, 1, 21, Color("6a3424"))
	for y in range(int(r.position.y) - 19, int(r.position.y), 6):
		a.rect(cx, y, 4, 1, Color("d8d0c0"))
	EraKit.smoke(a, Vector2(cx + 2, r.position.y - 23), t + r.position.x, Color(0.35, 0.33, 0.36))


static func train(a: EventArt.Art, at: Vector2, col: Color, t: float) -> void:
	a.rect(at.x - 1, at.y - 11, 24, 10, LINE)
	a.rect(at.x, at.y - 10, 16, 8, Color("2a2a38"))
	a.rect(at.x, at.y - 10, 16, 1, Color("4a4a5a"))
	for k in 3:
		a.rect(at.x + 2 + k * 5, at.y - 10, 1, 8, Palette.GOLD.darkened(0.3))
	a.rect(at.x + 16, at.y - 16, 7, 14, LINE)
	a.rect(at.x + 17, at.y - 15, 5, 12, Color("8a2a2a"))
	a.rect(at.x + 18, at.y - 13, 3, 3, Palette.CITY_COMMON["lit"])
	a.rect(at.x + 3, at.y - 16, 3, 6, LINE)
	a.rect(at.x + 2, at.y - 17, 5, 1, LINE)
	a.rect(at.x - 3, at.y - 4, 3, 2, Palette.SPACE["steel"][1])
	EraKit.glow(a, at + Vector2(-2, -8), 7.0, Color(1.0, 0.9, 0.6))
	EraKit.smoke(a, at + Vector2(4, -18), t * 2.0, Color(0.9, 0.9, 0.92))
	for k in 3:
		var wx := at.x + 3 + k * 7
		a.disc(Vector2(wx, at.y - 1), 2, LINE)
		a.rect(wx - 1 + int(t * 8.0) % 3, at.y - 1, 1, 1, Palette.SPACE["steel"][2])
	a.rect(at.x + 2, at.y - 2, 16, 1, Palette.SPACE["steel"][1])
	for k in 3:
		var cx := at.x + 25 + k * 18
		a.rect(cx - 1, at.y - 11, 17, 10, LINE)
		a.rect(cx, at.y - 10, 15, 8, col.darkened(0.25))
		a.rect(cx, at.y - 10, 15, 1, col.lightened(0.1))
		for w in 3:
			a.rect(cx + 2 + w * 4, at.y - 8, 2, 3, Palette.CITY_COMMON["lit"])
		a.disc(Vector2(cx + 3, at.y - 1), 1.5, LINE)
		a.disc(Vector2(cx + 12, at.y - 1), 1.5, LINE)


static func biplane(a: EventArt.Art, at: Vector2, col: Color, t: float) -> void:
	a.rect(at.x - 1, at.y - 1, 17, 5, LINE)
	a.rect(at.x, at.y, 15, 3, col)
	a.rect(at.x, at.y + 2, 15, 1, col.darkened(0.3))
	a.rect(at.x + 2, at.y - 5, 9, 2, LINE)
	a.rect(at.x + 3, at.y - 4, 7, 1, col.lightened(0.3))
	a.rect(at.x + 2, at.y + 4, 9, 2, LINE)
	a.rect(at.x + 3, at.y + 4, 7, 1, col.lightened(0.15))
	a.rect(at.x + 4, at.y - 3, 1, 7, Palette.ART["bark"])
	a.rect(at.x + 9, at.y - 3, 1, 7, Palette.ART["bark"])
	a.rect(at.x + 7, at.y - 2, 2, 2, Palette.ART["bark"])
	a.rect(at.x + 7, at.y - 3, 2, 1, EraKit.SKIN)
	a.rect(at.x - 2, at.y - 3, 3, 3, col.darkened(0.2))
	a.rect(at.x + 15, at.y - 1, 2, 5, Color("2a2a3a"))
	var blade := int(t * 30.0) % 2 == 0
	a.rect(at.x + 17, at.y - (3 if blade else 1), 1, 9 if blade else 5, Color(0.9, 0.9, 0.95, 0.6))
	a.rect(at.x + 5, at.y + 6, 1, 2, LINE)
	a.disc(Vector2(at.x + 5, at.y + 8), 1, LINE)
	for s in 6:
		a.rect(at.x - 3 - s * 3, at.y + 1, 2, 1, Color(1, 1, 1, 0.45 - s * 0.07))


static func zeppelin(a: EventArt.Art, at: Vector2, col: Color) -> void:
	for y in range(-6, 7):
		var half := floorf(sqrt(maxf(0.0, 1.0 - y * y / 42.0)) * 20.0)
		a.rect(at.x - half - 1, at.y + y, half * 2.0 + 2, 1, LINE)
		a.rect(at.x - half, at.y + y, half * 2.0, 1, Color("c8ccd8").darkened(0.04 * absi(y)) if y < 3 else Color("9aa0b0"))
	for x in range(-16, 17, 5):
		a.rect(at.x + x, at.y - 5, 1, 10, Color(0, 0, 0, 0.08))
	a.rect(at.x - 6, at.y + 6, 12, 3, LINE)
	a.rect(at.x - 5, at.y + 7, 10, 1, Palette.CITY_COMMON["lit"])
	a.rect(at.x - 24, at.y - 4, 4, 8, col)
	a.rect(at.x - 18, at.y - 1, 10, 2, col)


static func lattice(a: EventArt.Art, x: float, top: float, base: float, col: Color) -> void:
	a.rect(x, top, 1, base - top, col)
	a.rect(x + 6, top, 1, base - top, col)
	for y in range(int(top), int(base), 6):
		a.rect(x, y, 7, 1, col)
		a.line(Vector2(x, y), Vector2(x + 6, y + 6), col.darkened(0.2), 1.0)
	a.rect(x - 1, top - 2, 9, 2, col.lightened(0.2))
	a.rect(x + 3, top - 4, 1, 2, Palette.DANGER)


static func rocket(a: EventArt.Art, at: Vector2, col: Color, h: float) -> void:
	var x0 := at.x - 5
	var y0 := at.y - h
	a.rect(x0 - 1, y0 - 1, 12, h + 1, LINE)
	a.rect(x0, y0, 10, h, Color("f4f6ff"))
	a.rect(x0 + 7, y0, 3, h, Color("c8ccd8"))
	a.rect(x0, y0, 1, h, Color.WHITE)
	for k in range(int(y0) + 8, int(at.y) - 4, 10):
		a.rect(x0, k, 10, 1, Color("9aa0b0"))
		a.rect(x0, k + 1, 10, 2, col if (k / 10) % 2 == 0 else Color("2a2a3a"))
	for k in 5:
		a.rect(x0 + 2 + k * 0.5, y0 - 2 - k * 2, 6 - k, 2, col.darkened(0.1 * k))
	a.rect(x0 + 4, y0 - 12, 2, 2, Palette.DANGER)
	a.rect(x0 + 3, y0 + 4, 4, 4, LINE)
	a.rect(x0 + 4, y0 + 5, 2, 2, Color("9fe3ff"))
	for side in 2:
		var fx := x0 - 4 if side == 0 else x0 + 10
		for k in 6:
			a.rect(fx + (3 - k * 0.5 if side == 0 else 0), at.y - 8 + k, 4 - (3 - k * 0.5) + 1, 1, col.darkened(0.25))
	a.rect(x0 + 1, at.y, 8, 2, Color("4a4a58"))


static func dome(a: EventArt.Art, c: Vector2, r: float, col: Color) -> void:
	EraKit.shadow(a, c, r * 2.4)
	for y in range(-int(r), 1):
		var half := floorf(sqrt(maxf(0.0, r * r - y * y)))
		a.rect(c.x - half - 1, c.y + y - 1, half * 2.0 + 3, 1, Color(0.6, 0.8, 1.0, 0.5))
		a.rect(c.x - half, c.y + y, half * 2.0 + 1, 1, Color(0.6, 0.85, 1.0, 0.16 + 0.04 * (absi(y) % 2)))
	for k in range(-int(r) + 3, int(r) - 2, 5):
		var hy := sqrt(maxf(0.0, r * r - k * k))
		a.rect(c.x + k, c.y - hy, 1, hy, Color(0.7, 0.85, 1.0, 0.25))
	a.rect(c.x - r * 0.5, c.y - r * 0.8, 2, 1, Color(1, 1, 1, 0.8))
	a.rect(c.x - r * 0.65, c.y - r * 0.6, 1, 2, Color(1, 1, 1, 0.6))
	a.rect(c.x - r - 1, c.y - 1, r * 2.0 + 3, 3, Palette.SPACE["steel"][1])
	a.rect(c.x - r - 1, c.y - 1, r * 2.0 + 3, 1, Palette.SPACE["steel"][3])
	for k in range(int(c.x - r) + 2, int(c.x + r), 5):
		a.rect(k, c.y, 1, 1, col)


static func rover(a: EventArt.Art, at: Vector2, t: float, col: Color) -> void:
	EraKit.shadow(a, at + Vector2(0, 1), 12.0)
	a.rect(at.x - 6, at.y - 5, 12, 4, LINE)
	a.rect(at.x - 5, at.y - 4, 10, 2, Palette.SPACE["steel"][2])
	a.rect(at.x - 5, at.y - 4, 10, 1, Palette.SPACE["steel"][3])
	a.rect(at.x + 2, at.y - 8, 4, 3, Palette.SPACE["glass"])
	a.rect(at.x - 4, at.y - 9, 1, 4, Palette.SPACE["steel"][1])
	a.rect(at.x - 6, at.y - 10, 5, 1, Palette.SPACE["solar"][1])
	a.rect(at.x - 4, at.y - 3, 2, 1, col)
	for k in 3:
		a.disc(at + Vector2(-4 + k * 4, 0), 1.5, LINE)
		a.rect(at.x - 4 + k * 4 + (int(t * 8.0) % 2), at.y, 1, 1, Palette.SPACE["steel"][1])


static func panel(a: EventArt.Art, r: Rect2) -> void:
	a.rect(r.position.x - 1, r.position.y - 1, r.size.x + 2, r.size.y + 2, LINE)
	a.rect(r.position.x, r.position.y, r.size.x, r.size.y, Palette.SPACE["solar"][1])
	for x in range(int(r.position.x) + 2, int(r.end.x), 3):
		a.rect(x, r.position.y, 1, r.size.y, Palette.SPACE["solar"][0])
	for y in range(int(r.position.y) + 2, int(r.end.y), 3):
		a.rect(r.position.x, y, r.size.x, 1, Palette.SPACE["solar"][0])
	a.rect(r.position.x, r.position.y, r.size.x, 1, Palette.SPACE["solar"][2])


static func module(a: EventArt.Art, r: Rect2, col: Color) -> void:
	a.rect(r.position.x - 1, r.position.y - 1, r.size.x + 2, r.size.y + 2, LINE)
	a.rect(r.position.x, r.position.y, r.size.x, r.size.y, Palette.SPACE["steel"][2])
	a.rect(r.position.x, r.position.y, r.size.x, 1, Palette.SPACE["steel"][3])
	a.rect(r.position.x, r.end.y - 2, r.size.x, 2, Palette.SPACE["steel"][1])
	for x in range(int(r.position.x) + 2, int(r.end.x) - 1, 4):
		a.rect(x, r.position.y + 2, 1, r.size.y - 4, Palette.SPACE["steel"][1])
	a.rect(r.position.x + 1, r.get_center().y - 1, 2, 2, Color("9fe3ff"))
	a.rect(r.end.x - 3, r.position.y + 1, 2, 1, col)
