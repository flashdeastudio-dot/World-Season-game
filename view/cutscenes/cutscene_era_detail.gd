@tool
class_name CutsceneEraDetail
extends RefCounted

const W := 160
const H := 90
const LINE := EraKit.LINE


static func cave(a: EventArt.Art, t: float) -> void:
	for k in 46:
		var p := Vector2((k * 37) % W, (k * 23) % 76 + 4)
		a.disc(p, 1 + k % 3, Color("4a3022").darkened(0.1 + (k % 3) * 0.1) if k % 2 else Color("5a3a28"))
		a.rect(p.x - 1, p.y - 1, 1, 1, Color("6a4a32"))
	for k in 9:
		var x := 6 + k * 18 + (k % 2) * 5
		var h := 6 + (k * 5) % 9
		for y in h:
			var half := roundf((h - y) * 0.35)
			a.rect(x - half - 1, y, half * 2.0 + 3, 1, LINE)
			a.rect(x - half, y, half * 2.0 + 1, 1, Color("5a3a28").darkened(0.05 * (y % 2)))
			a.rect(x - half, y, 1, 1, Color("7a5a40"))
		if sin(t * 2.0 + k) > 0.8:
			a.rect(x, h + 1 + fmod(t * 20.0, 6.0), 1, 1, Color(0.7, 0.85, 1.0, 0.8))
	var red := Color("9a2a1a")
	for k in 3:
		var hx := 82 + k * 9
		a.rect(hx, 24, 1, 5, red)
		a.rect(hx - 1, 26, 3, 1, red)
		a.rect(hx - 1, 29, 1, 2, red)
		a.rect(hx + 1, 29, 1, 2, red)
		a.rect(hx - 1, 22, 2, 2, red)
		a.line(Vector2(hx + 2, 23), Vector2(hx + 6, 19), red, 1.0)
	var sp := Vector2(132, 26)
	for k in 18:
		var r := k * 0.45
		var p := sp + Vector2.from_angle(k * 0.7) * r
		a.rect(p.x, p.y, 1, 1, Color("e8b040"))
	a.line(Vector2(20, 2), Vector2(28, 14), Color(0.1, 0.05, 0.03, 0.6), 1.0)
	a.line(Vector2(150, 40), Vector2(144, 58), Color(0.1, 0.05, 0.03, 0.6), 1.0)


static func cave_floor(a: EventArt.Art, t: float) -> void:
	for k in 3:
		var at := Vector2(30 + k * 16, 77)
		EraKit.shadow(a, at, 8.0)
		a.disc(at + Vector2(0, -3), 3, LINE)
		a.disc(at + Vector2(0, -3), 2, Color("a8582a"))
		a.rect(at.x - 2, at.y - 7, 5, 2, Color("a8582a"))
		a.rect(at.x - 2, at.y - 4, 5, 1, Color("e8d0a0"))
		a.rect(at.x - 1, at.y - 5, 1, 1, Color("c8784a"))
	a.rect(56, 80, 14, 3, Color("8a6a4a"))
	for x in range(56, 70, 2):
		a.rect(x, 80, 1, 1, Color("aa8a6a"))
	a.rect(72, 81, 6, 1, Color("e8e0d0"))
	a.disc(Vector2(78, 81), 1, Color("e8e0d0"))
	for k in 5:
		a.rect(40 + k * 3, 79 + sin(t * 5.0 + k) * 0.5, 1, 1, Color(1.0, 0.5, 0.2, 0.7))
	for side in 2:
		var x := 0 if side == 0 else W - 12
		for y in 18:
			a.rect(x + (y if side == 0 else 12 - y) * 0.3, H - y, 12 - y * 0.6, 1, Color("140c08"))


static func throne(a: EventArt.Art, t: float, col: Color) -> void:
	var stone: Color = Palette.CITY_COMMON["stone"]
	for y in range(70, H):
		var sz := 2 + (y - 70) / 4
		for x in range(0, W, sz * 2):
			a.rect(x + ((y / sz) % 2) * sz, y, sz, 1, stone.darkened(0.2))
	for px: int in [46, 112]:
		a.rect(px - 1, 6, 10, 64, LINE)
		a.rect(px, 6, 8, 64, stone.darkened(0.1))
		a.rect(px + 5, 6, 3, 64, stone.darkened(0.3))
		for k in 3:
			a.rect(px + 1 + k * 2, 8, 1, 60, stone.darkened(0.2))
		a.rect(px - 2, 6, 12, 3, stone.lightened(0.1))
		a.rect(px - 2, 67, 12, 3, stone.lightened(0.05))
	for k in 2:
		var cx := 30 + k * 100
		a.rect(cx, 40, 1, 30, Palette.GOLD.darkened(0.4))
		a.rect(cx - 3, 40, 7, 1, Palette.GOLD.darkened(0.3))
		for f in 3:
			a.rect(cx - 3 + f * 3, 38, 1, 2, Color("f0ead8"))
			a.rect(cx - 3 + f * 3, 35 - roundf(absf(sin(t * 8.0 + f))), 1, 2, Palette.GOLD)
		EraKit.glow(a, Vector2(cx, 36), 8.0, Color(1.0, 0.8, 0.4))
	for k in 2:
		var sx := 58 + k * 44
		a.disc(Vector2(sx, 26), 4, LINE)
		a.disc(Vector2(sx, 26), 3, col.darkened(0.2))
		a.rect(sx - 1, 24, 2, 4, Palette.GOLD)
	a.rect(68, 34, 24, 2, Palette.GOLD.lightened(0.2))
	for k in 4:
		a.rect(68 + k * 7, 32, 3, 2, Palette.GOLD)
	a.disc(Vector2(80, 31), 2, Palette.DANGER)


static func throne_front(a: EventArt.Art, t: float, col: Color) -> void:
	EraKit.figure(a, Vector2(16, 96), col.darkened(0.45), 2.6, Vector2(0.2, 0.2))
	EraKit.figure(a, Vector2(146, 98), Color("5a3a5a"), 2.6, Vector2(0.2, 0.4))
	for k in 10:
		var ph := fmod(t * 0.25 + k * 0.1, 1.0)
		a.rect(fmod(k * 31.0 + sin(t + k) * 6.0, W), ph * 80.0, 1, 1, Palette.DANGER.lightened(0.2))


static func forge(a: EventArt.Art, t: float) -> void:
	EraKit.bricks(a, Rect2(0, 0, 122, 74), Color("3a2420"))
	a.rect(70, 8, 30, 18, LINE)
	a.rect(71, 9, 28, 16, Color("5a4a6a"))
	a.rect(84, 9, 1, 16, LINE)
	a.rect(71, 16, 28, 1, LINE)
	EraKit.rays(a, Vector2(85, 16), 3, 50.0, Color(0.8, 0.7, 1.0))
	for k in 4:
		var hx := 8 + k * 7
		a.rect(hx, 50, 1, 12, Palette.ART["wood"])
		a.rect(hx - 1, 48 + (k % 2) * 2, 3, 3, Palette.SPACE["steel"][1])
	a.rect(5, 48, 30, 1, Palette.ART["bark"])
	for k in 8:
		a.rect(110 + (k % 2), k * 4, 2, 3, Palette.SPACE["steel"][0])
	a.rect(109, 32, 4, 4, Palette.SPACE["steel"][1])
	a.line(Vector2(40, 12), Vector2(60, 0), Color("2a2224"), 2.0)
	a.line(Vector2(40, 56), Vector2(60, 0), Color("2a2224"), 2.0)
	for k in 6:
		a.disc(Vector2(124 + k * 5, 80), 3, Color("2a2224"))
		a.rect(123 + k * 5, 79, 2, 1, Color(1.0, 0.4, 0.1, 0.5 + sin(t * 4.0 + k) * 0.3))


static func forge_front(a: EventArt.Art, t: float) -> void:
	a.rect(4, 70, 18, 16, LINE)
	a.rect(5, 71, 16, 15, Palette.ART["wood"])
	EraKit.planks(a, Rect2(5, 71, 16, 15), Palette.ART["wood"])
	a.rect(4, 74, 18, 1, Palette.SPACE["steel"][1])
	a.rect(4, 82, 18, 1, Palette.SPACE["steel"][1])
	a.rect(5, 71, 16, 2, Color("3a5a7a"))
	EraKit.smoke(a, Vector2(13, 68), t * 1.5, Color(0.85, 0.85, 0.9))
	for k in 3:
		a.ring(Vector2(32 + k * 6, 84), 2.0, Palette.SPACE["steel"][1])


static func fields(a: EventArt.Art, t: float) -> void:
	var cols := [Color("7fb552"), Color("c9a35a"), Color("5f9a3a"), Color("a8c060")]
	for row in 3:
		var y := 40 + row * 6
		var shift := fmod(t * (30.0 + row * 25.0), 24.0)
		for k in 9:
			a.rect(k * 24 - shift, y, 24, 6, cols[(k + row) % 4])
			a.rect(k * 24 - shift, y, 24, 1, Color(cols[(k + row) % 4]).lightened(0.15))
	for k in 4:
		var x := fmod(k * 47.0 - t * 40.0, W + 20.0)
		EraKit.tree(a, Vector2(x, 52), 3.0, Color("3f8f3a"))


static func cockpit_front(a: EventArt.Art, t: float, col: Color) -> void:
	a.rect(0, 4, W, 6, LINE)
	a.rect(0, 5, W, 4, col.darkened(0.15))
	for x in range(4, W, 12):
		a.rect(x, 5, 1, 4, col.darkened(0.35))
	a.line(Vector2(100, 9), Vector2(126, 52), Color(0.2, 0.2, 0.25), 1.0)
	a.line(Vector2(14, 9), Vector2(8, 52), Color(0.2, 0.2, 0.25), 1.0)
	for k in 3:
		var g := Vector2(24 + k * 14, 72)
		a.disc(g, 5, LINE)
		a.disc(g, 4, Color("f0ead8"))
		a.line(g, g + Vector2.from_angle(-PI * 0.8 + sin(t * (2.0 + k)) * 0.6 + k) * 3.0, Palette.DANGER, 1.0)
	for x in range(2, W, 6):
		a.rect(x, 66, 1, 1, col.lightened(0.2))
	a.rect(104, 68, 26, 7, LINE)
	a.rect(105, 69, 24, 5, Color("3a2418"))
	for k in 4:
		a.rect(107 + k * 6, 70, 3, 3, Palette.GOLD.darkened(0.3) if k % 2 else Color("9fe3ff").darkened(0.3))


static func control_wall(a: EventArt.Art, t: float) -> void:
	for x in range(0, W, 20):
		a.rect(x, 0, 1, H, Color("1a2232"))
	for k in 5:
		EraKit.glow(a, Vector2(16 + k * 32, 2), 6.0, Color(0.7, 0.85, 1.0))
		a.rect(10 + k * 32, 0, 12, 2, Color("c8d8f0"))
	a.disc(Vector2(52, 4), 3, Color("f0ead8"))
	a.line(Vector2(52, 4), Vector2(52, 4) + Vector2.from_angle(t) * 2.0, LINE, 1.0)
	a.disc(Vector2(108, 4), 3, Color("f0ead8"))
	a.line(Vector2(108, 4), Vector2(108, 4) + Vector2.from_angle(t * 0.2 + 1.0) * 2.0, LINE, 1.0)


static func control_desk(a: EventArt.Art, t: float) -> void:
	a.rect(30, 70, 6, 5, Color("f0ead8"))
	a.rect(31, 71, 4, 1, Color("8a8a90"))
	a.rect(31, 73, 3, 1, Color("8a8a90"))
	a.rect(124, 69, 4, 5, Color("e8e0d0"))
	a.rect(125, 70, 2, 3, Color("6a3a1a"))
	if int(t * 2.0) % 2 == 0:
		a.rect(126, 66, 1, 2, Color(1, 1, 1, 0.4))
	for k in 4:
		a.rect(10 + k * 40, 78, 20, 4, Color("1a2030"))
		for x in 6:
			a.rect(11 + k * 40 + x * 3, 79, 2, 2, Color("3a4458"))


static func suit(a: EventArt.Art, feet: Vector2, s: float, col: Color) -> void:
	a.rect(feet.x - 2.0 * s - 3, feet.y - 9.0 * s, 3, 5.0 * s, Color("c8ccd8"))
	a.rect(feet.x - 2.0 * s - 3, feet.y - 9.0 * s, 1, 5.0 * s, Color("e4e8f2"))
	a.rect(feet.x - s, feet.y - 8.0 * s, s * 2.0, s, col)
	a.rect(feet.x - s, feet.y - 6.5 * s, 2, 1, Palette.DANGER)
	a.rect(feet.x, feet.y - 6.5 * s, 2, 1, Palette.GOOD)
	a.rect(feet.x - 2.0 * s, feet.y - 4.6 * s, 4.0 * s, 1, Color("9aa0b0"))


static func helmet(a: EventArt.Art, c: Vector2, t: float) -> void:
	a.disc(c, 7, LINE)
	a.disc(c, 6, Color("eef1fb"))
	a.disc(c + Vector2(1, 0), 5, Palette.GOLD.darkened(0.2))
	a.disc(c + Vector2(2, 1), 3, Palette.GOLD.darkened(0.4))
	a.rect(c.x - 1, c.y - 3, 2, 1, Color(1, 1, 1, 0.8))
	a.rect(c.x - 2, c.y - 2, 1, 1, Color(1, 1, 1, 0.6))
	a.rect(c.x + 2, c.y + 2, 2, 1, Color(0.4, 0.7, 1.0, 0.7))
	a.rect(c.x - 6, c.y + 1, 1, 2, Palette.DANGER if int(t * 2.0) % 2 == 0 else LINE)


static func lander(a: EventArt.Art, at: Vector2) -> void:
	EraKit.shadow(a, at, 28.0)
	a.line(at + Vector2(-8, -8), at + Vector2(-13, 0), Palette.SPACE["steel"][2], 1.0)
	a.line(at + Vector2(8, -8), at + Vector2(13, 0), Palette.SPACE["steel"][2], 1.0)
	a.rect(at.x - 15, at.y, 4, 1, Palette.SPACE["steel"][3])
	a.rect(at.x + 11, at.y, 4, 1, Palette.SPACE["steel"][3])
	a.rect(at.x - 9, at.y - 14, 18, 8, LINE)
	a.rect(at.x - 8, at.y - 13, 16, 6, Palette.GOLD.darkened(0.2))
	for x in range(int(at.x) - 8, int(at.x) + 8, 3):
		a.rect(x, at.y - 13, 1, 6, Palette.GOLD.darkened(0.45))
	a.rect(at.x - 6, at.y - 22, 12, 8, LINE)
	a.rect(at.x - 5, at.y - 21, 10, 6, Palette.SPACE["steel"][2])
	a.rect(at.x - 3, at.y - 20, 3, 2, Color("2a3448"))
	a.rect(at.x + 2, at.y - 26, 1, 4, Palette.SPACE["steel"][1])
	for y in range(int(at.y) - 6, int(at.y), 2):
		a.rect(at.x + 4, y, 3, 1, Palette.SPACE["steel"][3])


static func greenhouse(a: EventArt.Art, t: float) -> void:
	EraKit.hills(a, 40, 6.0, 0.05, t, Color("9a3a1a"))
	for k in 3:
		var y := 28 + k * 14
		a.rect(0, y, 30, 2, Palette.SPACE["steel"][1])
		a.rect(130, y, 30, 2, Palette.SPACE["steel"][1])
		for p in 5:
			var px := 3 + p * 6
			for side in 2:
				var x := px + side * 130
				a.rect(x, y - 4, 1, 4, Palette.TREE["spring"][0])
				a.rect(x - 1, y - 5, 3, 2, Palette.TREE["spring"][1])
				if (p + k) % 2 == 0:
					a.rect(x + 1, y - 3, 1, 1, Palette.DANGER)
	for k in 3:
		var lx := 40 + k * 40
		a.rect(lx, 22, 1, 6, LINE)
		a.rect(lx - 5, 28, 11, 2, LINE)
		a.rect(lx - 4, 30, 9, 1, Color("d870ff"))
		for r in 3:
			a.rect(lx - 6 - r * 3, 31 + r * 6, 13 + r * 6, 1, Color(0.85, 0.45, 1.0, 0.05))
	a.rect(0, 62, W, 2, Palette.SPACE["steel"][1])
	for k in 6:
		var ph := fmod(t * 0.4 + k / 6.0, 1.0)
		a.rect(12 + k * 26, 62, 1, 1, Color(0.6, 0.85, 1.0, 1.0 - ph))


static func bridge(a: EventArt.Art, t: float) -> void:
	for side in 2:
		var x := 2 if side == 0 else W - 12
		a.rect(x, 8, 10, 44, Color("05060f"))
		a.rect(x, 8, 10, 1, Palette.SPACE["steel"][1])
		for k in 6:
			a.rect(x + (k * 3) % 9, 10 + (k * 7) % 40, 1, 1, Color.WHITE)
	for k in 6:
		EraKit.glow(a, Vector2(16 + k * 26, 0), 5.0, Color(0.5, 0.7, 1.0))
	var p := minf(1.0, t / 4.0)
	EraKit.sphere(a, Vector2(80, 31), 2.0 + p * 7.0, [Color("9adf8a"), Color("3d7fbf"), Color("1d3f6b")])
	a.rect(64, 58, 32, 3, LINE)
	a.rect(65, 59, 30, 1, Palette.SPACE["steel"][1])
	a.rect(70, 61, 20, 7, Color("2a3048"))


static func temple(a: EventArt.Art, t: float) -> void:
	for side in 2:
		var x := 10 if side == 0 else W - 22
		for k in 3:
			var h := 30.0 + k * 8.0
			var cx := x + k * 4
			a.rect(cx - 1, 84 - h, 4, h, Color("fff4c8"))
			a.rect(cx + 2, 84 - h, 1, h, Color("e8c868"))
			a.rect(cx, 84 - h - 2, 2, 2, Color.WHITE)
	for k in 5:
		var ph := fmod(t * 0.3 + k * 0.2, 1.0)
		var x := 20 + k * 30
		a.rect(x - 6, 60 - ph * 40.0, 12, 2, Color(1.0, 0.95, 0.8, 0.25 * (1.0 - ph)))
