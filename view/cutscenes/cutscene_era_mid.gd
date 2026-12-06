@tool
class_name CutsceneEraMid
extends RefCounted

const W := 160
const H := 90


static func industry(a: EventArt.Art, t: float, col: Color) -> void:
	CutsceneArt.sky(a, Palette.ART["dusk"], 0, 60)
	EraKit.sun(a, Vector2(28, 42), 9.0, Color("ffb070"))
	EraKit.rays(a, Vector2(28, 42), 5, 60.0, Color(1.0, 0.7, 0.4))
	EraKit.clouds(a, t * 0.5, 14, Color("e08a7a"))
	for k in 22:
		var x := k * 8.0 - fmod(EraKit.pan(t, 0.15), 8.0)
		var h := 10.0 + (k * 7) % 13
		a.rect(x, 50 - h, 7, h + 6, Color("4a2c44"))
		if k % 3 == 0:
			a.rect(x + 2, 50 - h - 5, 2, 5, Color("4a2c44"))
		for y in range(int(52 - h), 54, 3):
			if (k * 5 + y) % 4 == 0:
				a.rect(x + 1 + (y % 2) * 3, y, 1, 1, Color(1.0, 0.85, 0.5, 0.8))
	EraKit.mist(a, 48, t, Color("c87a6a"))
	EraProps.factory(a, Rect2(6, 42, 36, 16), Color("7a4a38"), t)
	EraProps.factory(a, Rect2(56, 38, 44, 20), Color("8a5440"), t + 3.0)
	EraProps.factory(a, Rect2(116, 44, 38, 14), Color("6a4234"), t + 5.0)
	EraKit.reflect(a, 58, 8, t, Color("5a3448"))
	for k in 6:
		a.rect(26 - k % 2, 59 + k, 6 - k % 3, 1, Color(1.0, 0.7, 0.4, 0.5 - k * 0.07))
	_bridge(a, t, col)
	a.rect(0, 66, W, 24, Color("3a3438"))
	for y in range(67, H, 2):
		for x in range((y % 4) * 2, W, 6):
			a.rect(x, y, 4, 1, Color("4a4448"))
	a.rect(0, 66, W, 1, Color("6a6066"))
	for k in 5:
		EraKit.lamp(a, 10 + k * 35, 76, Color(1.0, 0.85, 0.5))
	for k in 3:
		a.rect(20 + k * 50, 82, 10, 1, Color(1.0, 0.8, 0.5, 0.25))
	EraProps.cart(a, Vector2(fmod(150.0 - t * 9.0, W + 30.0), 80), t, Color("3a3a48"))
	EraKit.crowd(a, 6, 78, 6, t * 0.5, Color("3a3a48"))
	_newsboy(a, Vector2(118, 82), t)


static func _bridge(a: EventArt.Art, t: float, col: Color) -> void:
	var stone := Color("8a7a6a")
	a.rect(0, 52, W, 4, EraKit.LINE)
	a.rect(0, 53, W, 2, stone)
	EraKit.bricks(a, Rect2(0, 53, W, 3), stone)
	for k in 5:
		var cx := 16 + k * 32
		a.rect(cx - 3, 55, 6, 11, stone.darkened(0.1))
		a.rect(cx + 1, 55, 2, 11, stone.darkened(0.3))
		for y in 5:
			var half := 13.0 - sqrt(maxf(0.0, 25.0 - y * y)) * 2.4
			a.rect(cx + 3, 56 + y, half, 1, stone.darkened(0.1))
			a.rect(cx - 3 - half, 56 + y, half, 1, stone.darkened(0.1))
	a.rect(0, 51, W, 1, Palette.SPACE["steel"][2])
	for x in range(0, W, 4):
		a.rect(x, 52, 2, 1, Palette.ART["wood"])
	EraProps.train(a, Vector2(fmod(t * 30.0, W + 100.0) - 80.0, 51), col, t)


static func _newsboy(a: EventArt.Art, at: Vector2, t: float) -> void:
	EraKit.person(a, at, Color("6a5a48"), t, false)
	a.rect(at.x - 2, at.y - 10, 5, 1, Color("3a3a48"))
	a.rect(at.x + 2, at.y - 6, 3, 2, Color("f0ead8"))
	if int(t * 2.0) % 2 == 0:
		a.rect(at.x + 4, at.y - 13, 6, 3, Color("f0ead8"))
		a.rect(at.x + 4, at.y - 10, 1, 1, Color("f0ead8"))


static func aviation(a: EventArt.Art, t: float, season: int, col: Color) -> void:
	CutsceneArt.sky(a, Palette.ART["day"], 0, 62)
	EraKit.sun(a, Vector2(30, 18), 6.0, Color("fff2c0"))
	EraKit.clouds(a, t * 2.0, 16, Color.WHITE)
	EraProps.zeppelin(a, Vector2(fmod(t * 4.0 + 120.0, W + 60.0) - 30.0, 26), col)
	EraKit.hills(a, 50, 7.0, 0.04, EraKit.pan(t, 0.15), Palette.ROCK[1].lightened(0.15))
	var wall: Array = Palette.CITY[season]["wall"]
	var top: Color = Palette.CITY[season]["roof"]
	for k in 12:
		var x := 1 + k * 14
		var h := 14 + (k * 7) % 16
		match k % 4:
			0:
				EraKit.building(a, Rect2(x, 58 - h, 10, h), wall[k % 3], top, t * 0.05 + k)
				a.rect(x + 2, 58 - h - 5, 6, 3, EraKit.LINE)
				a.rect(x + 3, 58 - h - 4, 4, 2, wall[k % 3].lightened(0.1))
				a.rect(x + 4, 58 - h - 11, 2, 6, EraKit.LINE)
				a.rect(x + 5, 58 - h - 12, 1, 1, Palette.DANGER if int(t * 2.0) % 2 == 0 else Palette.GOLD)
			1:
				EraProps.house(a, Vector2(x + 6, 58), Vector2(12, 10), wall[k % 3], top)
			2:
				EraKit.building(a, Rect2(x, 58 - h - 4, 12, h + 4), Color("c8c0b0"), Color("8a8478"), t * 0.05 + k)
				a.disc(Vector2(x + 6, 58 - h - 7), 4, Color("8ab0a0"))
				a.rect(x + 6, 58 - h - 13, 1, 3, EraKit.LINE)
			3:
				EraKit.tree(a, Vector2(x + 5, 58), 6.0, EraKit.season_cols(season)[1])
				EraKit.building(a, Rect2(x + 4, 58 - h * 0.6, 9, h * 0.6), wall[(k + 1) % 3], top.darkened(0.15), t * 0.05 + k)
	var green: Color = EraKit.season_cols(season)[0]
	EraKit.ground(a, 58, EraKit.season_cols(season))
	a.rect(0, 64, W, 8, Color("5a5a62"))
	a.rect(0, 64, W, 1, Color("7a7a82"))
	for x in range(4, W, 10):
		a.rect(x, 68, 5, 1, Color("e8e8e0"))
	_hangar(a, Vector2(24, 64), col)
	_windsock(a, Vector2(124, 64), t)
	a.rect(140, 46, 8, 18, EraKit.LINE)
	a.rect(141, 47, 6, 17, Color("e8e0d0"))
	a.rect(139, 42, 10, 5, EraKit.LINE)
	a.rect(140, 43, 8, 3, Color("9fe3ff"))
	for k in 3:
		var x := fmod(t * (24.0 + k * 7.0) + k * 60.0, W + 40.0) - 25.0
		EraProps.biplane(a, Vector2(x, 34 + k * 8 + sin(t * 2.0 + k) * 2.0), col if k != 1 else Palette.DANGER, t + k)
	var run := fmod(t * 18.0, W + 40.0) - 20.0
	EraProps.biplane(a, Vector2(run, 66 - maxf(0.0, run - 80.0) * 0.25), Palette.GOLD.darkened(0.2), t)
	for x in range(0, W, 6):
		a.rect(x, 74, 1, 4, Palette.SPACE["steel"][1])
	a.rect(0, 75, W, 1, Palette.SPACE["steel"][1])
	EraKit.crowd(a, 30, 80, 9, t * 0.15, col.darkened(0.3))
	EraKit.birds(a, t, Vector2(0, 44), 4)
	EraKit.grass(a, H, t, green.darkened(0.4))


static func _hangar(a: EventArt.Art, at: Vector2, col: Color) -> void:
	for y in range(-15, 1):
		var edge := floorf(sqrt(maxf(0.0, 1.0 - y * y / 225.0)) * 21.0)
		a.rect(at.x - edge, at.y + y, edge * 2.0, 1, EraKit.LINE)
	for y in range(-14, 1):
		var half := floorf(sqrt(maxf(0.0, 1.0 - y * y / 196.0)) * 20.0)
		a.rect(at.x - half, at.y + y, half * 2.0, 1, Color("b8b0a0") if y % 3 else Color("8a8478"))
		a.rect(at.x + half * 0.4, at.y + y, half * 0.6, 1, Color(0.05, 0.03, 0.12, 0.2))
	a.rect(at.x - 10, at.y - 9, 20, 9, Color("2a2a34"))
	a.rect(at.x - 6, at.y - 4, 10, 2, col.darkened(0.2))
	a.rect(at.x - 3, at.y - 7, 4, 1, col)
	a.rect(at.x - 10, at.y - 9, 20, 1, Palette.CITY_COMMON["lit"].darkened(0.3))


static func _windsock(a: EventArt.Art, at: Vector2, t: float) -> void:
	a.rect(at.x, at.y - 16, 1, 16, EraKit.LINE)
	for k in 6:
		var droop := roundf(sin(t * 4.0 + k * 0.7) * 0.6) + k * 0.2
		a.rect(at.x + 1 + k, at.y - 16 + droop, 1, 3 - k / 3, Color("ff7a2a") if k % 2 == 0 else Color.WHITE)


static func launch(a: EventArt.Art, t: float, col: Color) -> void:
	CutsceneArt.sky(a, Palette.ART["dusk"], 0, 64)
	CutsceneArt.stars(a, t, 16, 28)
	EraKit.sphere(a, Vector2(136, 14), 4, [Color("f4f0d8"), Color("d8d2c0"), Color("8a8698")])
	EraKit.hills(a, 58, 5.0, 0.05, 0.0, Color("3a2a40"))
	a.rect(0, 64, W, 26, Color("3a3a40"))
	for y in range(65, H, 3):
		a.rect(0, y, W, 1, Color("444448"))
	_vab(a, col)
	a.rect(146, 30, 6, 10, EraKit.LINE)
	a.disc(Vector2(149, 30), 5, Color("c8ccd8"))
	a.rect(147, 40, 1, 24, Palette.SPACE["steel"][1])
	a.rect(150, 40, 1, 24, Palette.SPACE["steel"][1])
	var rise := CutsceneArt.smooth((t - 1.6) / 4.0) * 80.0
	var base := Vector2(80, 64 - rise)
	EraProps.lattice(a, 92, 22, 64, Palette.SPACE["steel"][1])
	for k in 3:
		var arm := 28 + k * 12
		a.rect(86 if rise < 2.0 else 90, arm, 6 if rise < 2.0 else 2, 1, Palette.SPACE["steel"][2])
	a.rect(60, 64, 40, 3, Color("5a5a60"))
	a.rect(74, 64, 12, 4, EraKit.LINE)
	if t > 1.0:
		EraKit.glow(a, base + Vector2(0, 4), 30.0, Color(1.0, 0.6, 0.2))
		for k in 12:
			var fl := 6.0 + absf(sin(t * 22.0 + k)) * 12.0
			a.rect(76 + k % 8, base.y + 2, 1, fl, Palette.GOLD if k % 3 else Color.WHITE)
		for k in 20:
			var ph := fmod(t * 0.6 + k / 20.0, 1.0)
			EraKit.smoke(a, Vector2(80 + (k - 10) * ph * 6.0, 66 - ph * 4.0), t * 0.2 + k, Color(0.92, 0.9, 0.9))
	EraProps.rocket(a, base, col, 34.0)
	for k in 2:
		var sx := 20.0 + k * 120.0
		var ang := -PI * 0.5 + sin(t * 0.7 + k * 2.0) * 0.4
		a.line(Vector2(sx, 70), Vector2(sx, 70) + Vector2.from_angle(ang) * 90.0, Color(1.0, 1.0, 0.85, 0.12), 6.0)
		a.rect(sx - 2, 70, 5, 3, Palette.SPACE["steel"][1])
	for x in range(0, W, 5):
		a.rect(x, 74, 1, 5, Palette.SPACE["steel"][1])
	a.rect(0, 75, W, 1, Palette.SPACE["steel"][1])
	EraKit.crowd(a, 4, 82, 12, t * 0.1, Color("4a5a6a"))
	for k in 4:
		EraKit.flag(a, Vector2(14 + k * 40, 66), Palette.PEOPLE[k], t + k)


static func _vab(a: EventArt.Art, col: Color) -> void:
	EraKit.shadow(a, Vector2(24, 64), 40.0)
	a.rect(5, 23, 38, 41, EraKit.LINE)
	a.rect(6, 24, 36, 40, Color("d8d8d8"))
	a.rect(30, 24, 12, 40, Color("b0b0b8"))
	for y in range(26, 64, 4):
		a.rect(6, y, 36, 1, Color("c0c0c8"))
	a.rect(12, 30, 12, 16, col.darkened(0.15))
	a.rect(12, 30, 12, 8, Color("2a3a7a"))
	for k in 3:
		a.rect(13 + k * 4, 31, 2, 2, Color.WHITE)
	a.rect(26, 40, 10, 24, Color("8a8a90"))
	for y in range(42, 64, 3):
		a.rect(26, y, 10, 1, Color("6a6a70"))
