@tool
class_name CutsceneEraFar
extends RefCounted

const W := 160
const H := 90


static func nebula(a: EventArt.Art, t: float, cols: Array) -> void:
	for k in 7:
		var c := Vector2(fmod(k * 37.0 + t * 0.4, W + 40.0) - 20.0, 10 + (k * 23) % 60)
		var col: Color = cols[k % cols.size()]
		for r in 3:
			a.disc(c + Vector2(r * 4, -r * 2), 16.0 - r * 4.0, Color(col, 0.05 + r * 0.02))
	for k in 30:
		var p := Vector2((k * 53) % W, (k * 31) % H)
		if EventArt.dith(int(p.x), int(p.y)) > 0.5:
			a.rect(p.x, p.y, 1, 1, Color(cols[k % cols.size()], 0.35))


static func earth(a: EventArt.Art, c: Vector2, r: float, t: float) -> void:
	for k in 4:
		a.disc(c, r + 5.0 - k, Color(0.4, 0.7, 1.0, 0.08 + k * 0.04))
	a.disc(c, r, Color("1d3f6b"))
	a.disc(c + Vector2(-r * 0.08, -r * 0.05), r * 0.94, Palette.ART["earth"][1])
	var land: Color = Palette.ART["earth"][2]
	var big := r > 40.0
	for k in 14:
		var p := _on_globe(c, r, k * 1.37 + t * 0.02, k, big)
		var size := r * (0.07 + (k % 3) * 0.035) if not big else 3.0 + k % 4 * 1.5
		var squash := 0.45 if big else 1.0
		_blob(a, p, size, squash, land.darkened(0.2 + 0.1 * (k % 2)))
		_blob(a, p + Vector2(size * 0.7, size * 0.2 * squash), size * 0.6, squash, land.darkened(0.1))
		_blob(a, p + Vector2(-size * 0.3, -size * 0.2 * squash), size * 0.55, squash, Color("c8a868") if k % 4 == 0 else land)
		if k % 5 == 0:
			a.rect(p.x, p.y - size * 0.4, 1, 1, Color.WHITE)
	for k in 12:
		var p := _on_globe(c, r, k * 0.91 + 0.4 + t * 0.04, k + 3, big)
		var span := (8.0 + k % 5) if big else r * 0.4
		a.rect(p.x - span * 0.5, p.y, span, 1, Color(1, 1, 1, 0.7))
		a.rect(p.x - span * 0.3, p.y - 1, span * 0.6, 1, Color(1, 1, 1, 0.45))
	for y in range(maxi(-int(r), int(-c.y)), mini(int(r), int(a.clip - c.y)) + 1):
		var half := floorf(sqrt(maxf(0.0, r * r - y * y)))
		var cut := half * 0.35
		a.rect(c.x + cut, c.y + y, half - cut + 1, 1, Color(0.02, 0.03, 0.12, 0.55))
		if y % 3 == 0 and half > 8.0:
			a.rect(c.x + cut + (absi(y * 7) % int(half - cut + 1.0)), c.y + y, 1, 1, Palette.CITY_COMMON["lit"])


static func _on_globe(c: Vector2, r: float, ang: float, k: int, big: bool) -> Vector2:
	if big:
		var u := -PI * 0.5 + sin(ang) * PI * 0.22
		return c + Vector2.from_angle(u) * r * (0.9 + (k % 4) * 0.02)
	return c + Vector2.from_angle(ang) * r * (0.15 + (k % 5) * 0.14)


static func _blob(a: EventArt.Art, c: Vector2, r: float, squash: float, col: Color) -> void:
	var rows := maxi(1, int(r * squash))
	for y in range(-rows, rows + 1):
		var half := floorf(sqrt(maxf(0.0, 1.0 - pow(float(y) / (rows + 0.5), 2.0))) * r)
		a.rect(c.x - half, c.y + y, half * 2.0 + 1.0, 1, col)


static func ring(a: EventArt.Art, c: Vector2, size: Vector2, col: Color, front: bool) -> void:
	for k in 120:
		var ang := k * TAU / 120.0
		if (sin(ang) > 0.0) != front:
			continue
		var p := c + Vector2(cos(ang) * size.x, sin(ang) * size.y)
		a.rect(p.x, p.y, 2, 1, col if k % 7 else col.darkened(0.3))
		a.rect(p.x, p.y + 1, 1, 1, Color(col, 0.4))


static func orbit(a: EventArt.Art, t: float, col: Color) -> void:
	CutsceneArt.sky(a, Palette.SPACE["sky"], 0, H)
	nebula(a, t, [Palette.SPACE["nebula"][1], Palette.SPACE["nebula"][2]])
	CutsceneArt.stars(a, t, 70, H)
	EraKit.sun(a, Vector2(146, 12), 4.0, Color("fffbe8"))
	for k in 4:
		a.disc(Vector2(146 - k * 18, 12 + k * 9), 2.0 + k % 2, Color(1.0, 0.9, 0.6, 0.12))
	earth(a, Vector2(80 - EraKit.pan(t, 0.3), 160), 100.0, t)
	var c := Vector2(80 + sin(t * 0.3) * 10.0, 32)
	a.rect(c.x - 40, c.y - 1, 80, 3, EraKit.LINE)
	a.rect(c.x - 40, c.y, 80, 1, Palette.SPACE["steel"][2])
	for x in range(-40, 40, 4):
		a.rect(c.x + x, c.y - 1, 1, 3, Palette.SPACE["steel"][1])
	for side in 2:
		for k in 2:
			var px := c.x + (-38 + k * 12 if side == 0 else 16 + k * 12)
			EraProps.panel(a, Rect2(px, c.y - 13, 10, 10))
			EraProps.panel(a, Rect2(px, c.y + 4, 10, 10))
	EraProps.module(a, Rect2(c.x - 12, c.y - 5, 24, 10), col)
	EraProps.module(a, Rect2(c.x - 4, c.y - 16, 8, 11), col)
	EraProps.module(a, Rect2(c.x - 4, c.y + 5, 8, 9), col)
	a.disc(c + Vector2(0, -18), 3, Palette.SPACE["steel"][3])
	a.rect(c.x - 6, c.y - 2, 2, 2, Palette.DANGER if int(t * 2.0) % 2 == 0 else Palette.GOOD)
	a.rect(c.x + 30, c.y - 20, 1, 1, Palette.GOOD if int(t * 3.0) % 2 == 0 else EraKit.LINE)
	var ship := Vector2(c.x + 60 - fmod(t * 6.0, 40.0), c.y + 22)
	a.rect(ship.x - 1, ship.y - 1, 10, 4, EraKit.LINE)
	a.rect(ship.x, ship.y, 8, 2, Color.WHITE)
	a.rect(ship.x + 2, ship.y - 2, 3, 2, Color.WHITE)
	a.rect(ship.x + 8, ship.y, 2, 2, Palette.GOLD)
	EraKit.glow(a, ship + Vector2(10, 1), 4.0, Palette.GOLD)
	var walker := c + Vector2(-22, 10 + sin(t) * 2.0)
	a.line(c + Vector2(-12, 2), walker, Color(1, 1, 1, 0.6), 1.0)
	a.rect(walker.x - 1, walker.y - 3, 3, 4, Color.WHITE)
	a.rect(walker.x, walker.y - 2, 1, 1, Palette.GOLD)


static func moon(a: EventArt.Art, t: float, col: Color) -> void:
	CutsceneArt.sky(a, Palette.SPACE["sky"], 0, 56)
	CutsceneArt.stars(a, t, 60, 52)
	earth(a, Vector2(128, 22), 12.0, t)
	var dust: Array = Palette.SPACE["moon"]
	EraKit.hills(a, 46, 8.0, 0.03, EraKit.pan(t, 0.1), dust[2])
	EraKit.hills(a, 54, 4.0, 0.06, EraKit.pan(t, 0.3), dust[3])
	a.rect(0, 58, W, 32, dust[3])
	for y in range(60, H, 3):
		a.rect(0, y, W, 1, Color(dust[2], 0.3))
	for k in 9:
		var c := Vector2(8 + k * 19, 64 + (k * 7) % 18)
		var r := 2.0 + k % 4
		a.disc(c, r + 1, Color(dust[4]))
		a.disc(c + Vector2(0.5, 0.5), r, dust[1])
		a.disc(c + Vector2(1, 1), r - 1.0, dust[2])
	for k in 3:
		EraProps.dome(a, Vector2(34 + k * 28, 62), 9.0 - k % 2 * 2.0, col)
		EraKit.building(a, Rect2(30 + k * 28, 55, 8, 7), Palette.SPACE["steel"][2], col, t * 0.1 + k)
		if k < 2:
			a.rect(42 + k * 28, 59, 14, 2, Palette.SPACE["steel"][1])
	for k in 2:
		EraProps.panel(a, Rect2(110 + k * 14, 56, 11, 5))
		a.rect(115 + k * 14, 61, 1, 2, Palette.SPACE["steel"][1])
	a.rect(104, 48, 1, 14, Palette.SPACE["steel"][1])
	a.disc(Vector2(104, 47), 3, Palette.SPACE["steel"][3])
	a.rect(105, 46, 2, 1, Palette.DANGER if int(t * 2.0) % 2 == 0 else EraKit.LINE)
	a.rect(132, 70, 20, 2, Color("5a5964"))
	a.rect(136, 62, 12, 7, EraKit.LINE)
	a.rect(137, 63, 10, 5, Palette.GOLD.darkened(0.25))
	a.line(Vector2(137, 68), Vector2(133, 72), Palette.SPACE["steel"][2], 1.0)
	a.line(Vector2(146, 68), Vector2(150, 72), Palette.SPACE["steel"][2], 1.0)
	var rx := fmod(t * 8.0, W + 20.0) - 10.0
	EraProps.rover(a, Vector2(rx, 80), t, col)
	for k in 5:
		a.disc(Vector2(rx - 8 - k * 3, 79 - k * 0.5), 1.0 + k * 0.4, Color(dust[4], 0.3 - k * 0.05))
	for k in 3:
		var hop := absf(sin(t * 2.0 + k)) * 3.0
		EraKit.person(a, Vector2(96 + k * 9, 76 - hop), Color.WHITE, t + k, false)
		a.rect(95 + k * 9, 66 - hop, 3, 2, Palette.GOLD.darkened(0.2))
	EraKit.flag(a, Vector2(86, 62), col, t)
	for k in 8:
		a.rect(40 + k * 7, 84 + k % 2, 2, 1, dust[1])


static func mars(a: EventArt.Art, t: float, col: Color) -> void:
	CutsceneArt.sky(a, Palette.ART["mars"], 0, 60)
	EraKit.sun(a, Vector2(124, 14), 3.0, Color("fff0d0"))
	a.disc(Vector2(30, 12), 2, Color("b89a8a"))
	a.disc(Vector2(56, 20), 1, Color("c8aa9a"))
	for y in range(-14, 1):
		var half := sqrt(maxf(0.0, 1.0 - y * y / 196.0)) * 50.0
		a.rect(40 - half, 44 + y, half * 2.0, 1, Color("8a3a20").lightened(0.02 * (14 + y)))
	a.rect(34, 30, 12, 2, Color("6a2a14"))
	EraKit.hills(a, 50, 10.0, 0.04, EraKit.pan(t, 0.2), Color("7a2a14"))
	for y in range(52, 62, 2):
		a.rect(0, y, W, 1, Color(0.4, 0.1, 0.05, 0.2))
	EraKit.hills(a, 58, 6.0, 0.07, EraKit.pan(t, 0.45), Color("9a3a1a"))
	a.rect(0, 62, W, 28, Color("a8502a"))
	for x in range(0, W, 4):
		a.rect(x, 64 + (x * 5) % 5, 2, 1, Color("c86a3a"))
		if x % 12 == 0:
			EraKit.rocks(a, Vector2(x + 2, 70 + (x * 7) % 14), 1.5, Color("7a3418"))
	for k in 4:
		var x := 18 + k * 38
		EraProps.dome(a, Vector2(x, 64), 13.0 - (k % 2) * 3.0, col)
		for s in 4:
			EraKit.tree(a, Vector2(x - 7 + s * 5, 63), 4.0 + s % 2, Palette.TREE["spring"][1])
		a.rect(x - 1, 46 + (k % 2) * 3, 1, 4, col)
	for k in 3:
		a.rect(30 + k * 38, 62, 14, 2, Palette.SPACE["steel"][1])
	EraProps.rocket(a, Vector2(146, 72), col, 22.0)
	EraProps.rover(a, Vector2(fmod(t * 6.0 + 40.0, W + 20.0) - 10.0, 80), t, col)
	var dx := fmod(t * 10.0, W + 40.0) - 20.0
	for k in 12:
		a.disc(Vector2(dx + sin(t * 6.0 + k) * k * 0.6, 66 - k * 2.5), 1.0 + k * 0.35, Color(0.85, 0.5, 0.3, 0.22))
	for k in 16:
		var ph := fmod(t * 0.5 + k * 0.07, 1.0)
		a.rect(fmod(k * 37.0 + ph * 80.0, W), 40 + (k % 7) * 6, 3, 1, Color(0.95, 0.65, 0.45, 0.45))
	EraKit.crowd(a, 10, 82, 5, t * 0.3, Color.WHITE)


static func galaxy(a: EventArt.Art, t: float, col: Color) -> void:
	CutsceneArt.sky(a, Palette.SPACE["nebula"], 0, H)
	nebula(a, t, [Palette.SPACE["crystal"], Palette.SPACE["lab"], Color("ff7eb6")])
	CutsceneArt.stars(a, t, 80, H)
	var c := Vector2(108, 34)
	EraKit.glow(a, c, 22.0, Color(1.0, 0.85, 0.6))
	for arm in 3:
		for k in 60:
			var r := float(k) * 0.55
			var ang := k * 0.12 + arm * TAU / 3.0 + t * 0.15
			var p := c + Vector2(cos(ang) * r, sin(ang) * r * 0.42)
			var bright := 1.0 - k / 60.0
			a.rect(p.x, p.y, 1 + (1 if k < 12 else 0), 1, Color(Palette.SPACE["star"][k % 4], 0.4 + bright * 0.6))
	a.disc(c, 3, Color.WHITE)
	var g := Vector2(22, 70)
	ring(a, g, Vector2(34, 8), Color("e8d0a0"), false)
	ring(a, g, Vector2(29, 6.5), Color("b89870"), false)
	EraKit.sphere(a, g, 20.0, [Color("e8b878"), Color("c08850"), Color("6a4030")])
	for k in 6:
		var y := g.y - 14 + k * 5
		var half := sqrt(maxf(0.0, 400.0 - pow(y - g.y, 2.0)))
		a.rect(g.x - half, y, half * 2.0, 1, Color("a8683a") if k % 2 else Color("f0c890"))
	a.disc(g + Vector2(6, 4), 3, Color("c86a3a"))
	ring(a, g, Vector2(34, 8), Color("e8d0a0"), true)
	ring(a, g, Vector2(29, 6.5), Color("b89870"), true)
	EraKit.sphere(a, Vector2(56, 50), 4, [Color("b8c8e8"), Color("7a8ab0"), Color("3a4060")])
	for k in 5:
		var fly := fmod(t * (0.12 + k * 0.03) + k * 0.2, 1.0)
		var at := Vector2(-10, 80).lerp(c + Vector2(-10 + k * 5, k * 3 - 6), fly)
		var dir := (c - Vector2(-10, 80)).normalized()
		for s in 12:
			a.rect(at.x - dir.x * s * 2.5, at.y - dir.y * s * 2.5, 2, 1, Color(col.lightened(0.4), 0.6 - s * 0.05))
		ShipArt.draw(a.ci, a.o + at * a.px, dir, ["war", "battleship", "carrier", "scout", "corvette"][k], col, a.px, t + k)


static func eternity(a: EventArt.Art, t: float, col: Color) -> void:
	for y in H:
		var f := float(y) / H
		a.rect(0, y, W, 1, Color("1a0a30").lerp(Color("ffe08a"), clampf(f * f, 0.0, 0.6)))
	CutsceneArt.stars(a, t, 60, 60)
	var c := Vector2(80, 40)
	for k in 6:
		var r := 10.0 + k * 7.0 + fmod(t * 6.0, 7.0)
		a.ring(c, r, Color(Palette.GOLD, 0.35 - k * 0.05))
	for k in 12:
		var ang := k * TAU / 12.0 + t * 0.2
		a.line(c, c + Vector2(cos(ang), sin(ang)) * 70.0, Color(1.0, 0.95, 0.7, 0.1), 1.0)
	for k in 3:
		var ang := t * (0.5 + k * 0.2) + k * 2.0
		a.ring(c + Vector2(cos(ang) * 4.0, 0), 20.0 + k * 3.0, Color(0.8, 0.6, 1.0, 0.25))
	EraKit.glow(a, c, 22.0, Color.WHITE)
	a.disc(c, 6, Color.WHITE)
	for k in 3:
		_island(a, Vector2(20 + k * 60, 62 + sin(t + k) * 2.0 - (k % 2) * 10.0), 12.0 - (k % 2) * 3.0, t + k, col)
	for k in 8:
		var ang := k * TAU / 8.0 - t * 0.3
		var at := c + Vector2(cos(ang) * 30.0, sin(ang) * 12.0 + 22.0)
		EraKit.person(a, at, col.lightened(0.3), t + k, false)
		a.rect(at.x - 2, at.y - 11, 5, 1, Color(Palette.GOLD, 0.8))
	for k in 24:
		var ph := fmod(t * 0.3 + k * 0.04, 1.0)
		a.rect(fmod(k * 41.0, W), H - ph * H, 1, 1, Color(1.0, 0.95, 0.7, 1.0 - ph))


static func _island(a: EventArt.Art, at: Vector2, size: float, t: float, col: Color) -> void:
	for y in int(size):
		var half := size * (1.0 - float(y) / size) * 1.4
		a.rect(at.x - half, at.y + y, half * 2.0, 1, Color("6a4a5a").darkened(0.05 * y))
	a.rect(at.x - size * 1.4, at.y, size * 2.8, 2, Color("9adf8a"))
	a.rect(at.x - size * 1.4, at.y, size * 2.8, 1, Color("c8ffb0"))
	for k in 3:
		var sx := at.x - size + k * size
		var h := 8.0 + k * 3.0
		a.rect(sx - 1, at.y - h, 3, h, Palette.SPACE["crystal"].lightened(0.2))
		a.rect(sx, at.y - h - 2, 1, 2, Color.WHITE)
		a.rect(sx + 1, at.y - h, 1, h, Palette.SPACE["crystal"].darkened(0.2))
	for k in 6:
		var ph := fmod(t * 0.8 + k / 6.0, 1.0)
		a.rect(at.x + size * 0.8, at.y + size * ph * 2.0, 1, 2, Color(0.8, 0.9, 1.0, 1.0 - ph))
	a.rect(at.x - 2, at.y - 3, 4, 3, col.lightened(0.2))
