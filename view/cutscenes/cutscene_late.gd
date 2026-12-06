@tool
class_name CutsceneLate
extends RefCounted

const W := 160
const H := 90
const LINE := EraKit.LINE
const NIGHT := [Color("05060f"), Color("0e1230"), Color("1b1f4a"), Color("2a2a5a")]
const BEAM := Color("7ee08a")
const HULL := [Color("d8dde8"), Color("9aa2b4"), Color("5a6274"), Color("2a3040")]


static func aliens(a: EventArt.Art, t: float, season: int) -> void:
	CutsceneArt.sky(a, NIGHT, 0, 66)
	CutsceneArt.stars(a, t, 40, 50)
	a.disc(Vector2(26, 16), 5.0, Color("f4efe0"))
	a.disc(Vector2(28, 15), 4.0, NIGHT[1])
	var style: Dictionary = Palette.CITY[season]
	for k in 12:
		var h := 10.0 + (k * 7) % 9
		EraKit.building(a, Rect2(2 + k * 13, 66 - h, 10, h), style["wall"][1].darkened(0.45), style["roof"].darkened(0.3), t * 0.2 + k)
	EraKit.ground(a, 66, [Color("1e2a26"), Color("2e3e36")])
	var down := CutsceneArt.smooth(t / 3.0) * 20.0
	var ship := Vector2(80, 4 + down)
	EraKit.glow(a, ship + Vector2(0, 4), 46.0, Color(BEAM, 0.08))
	var lifted := CutsceneArt.smooth((t - 3.0) / 3.0)
	if t > 2.4:
		for b in 3:
			var bx := ship.x - 30 + b * 30 + sin(t * 1.2 + b * 2.0) * 6.0
			for y in range(int(ship.y + 7), 70):
				var f := (y - ship.y - 7) / (70.0 - ship.y)
				var half := 2.0 + f * 9.0
				var on := (y + int(t * 20.0)) % 4 != 0
				a.rect(bx - half, y, half * 2.0, 1, Color(BEAM, 0.18 if on else 0.08))
			var hx := bx - 5
			var hy := 58.0 - lifted * (28.0 + b * 4.0)
			EraProps.house(a, Vector2(hx + 5, hy + 8), Vector2(8, 6), style["wall"][0].darkened(0.2), style["roof"])
			EraKit.sparks(a, Vector2(bx, 66), t + b, 6, BEAM)
	_saucer(a, ship, t)
	for k in 7:
		var run := fmod(t * 16.0 + k * 23.0, W + 20.0) - 10.0
		EraKit.person(a, Vector2(run, 78 + (k % 3) * 3), Palette.PEOPLE[season].darkened(0.1 * (k % 3)), t * 2.0 + k, true)
	EraKit.grass(a, H, t, Color("12201a"))
	EraKit.vignette(a)


static func _saucer(a: EventArt.Art, c: Vector2, t: float) -> void:
	EraKit.sphere(a, c + Vector2(0, -5), 9.0, [Color("c8fff0"), Color("6ee7b7"), Color("2a7a6a")])
	for y in range(-5, 7):
		var half := 46.0 * sqrt(maxf(0.0, 1.0 - pow(y / 7.0, 2.0)))
		var band := 0 if y < -2 else (1 if y < 2 else (2 if y < 5 else 3))
		a.rect(c.x - half - 1, c.y + y, half * 2.0 + 2, 1, LINE)
		a.rect(c.x - half, c.y + y, half * 2.0, 1, HULL[band])
		a.rect(c.x + half * 0.4, c.y + y, half * 0.6, 1, Color(0, 0, 0.1, 0.2))
	a.rect(c.x - 40, c.y - 2, 30, 1, Color(1, 1, 1, 0.5))
	for k in 13:
		var lx := c.x - 42 + k * 7
		var on := int(t * 8.0 - k) % 5 == 0
		a.rect(lx, c.y + 2, 2, 1, BEAM if on else Palette.GOLD.darkened(0.2))
		if on:
			EraKit.glow(a, Vector2(lx + 1, c.y + 2), 3.0, BEAM)
	a.rect(c.x - 12, c.y + 6, 24, 2, LINE)
	a.rect(c.x - 10, c.y + 6, 20, 1, BEAM.darkened(0.2))


static func doctrine(a: EventArt.Art, t: float, season: int) -> void:
	CutsceneArt.sky(a, [Color("1c1430"), Color("4a2a4a"), Color("a8505a"), Color("f0a35c")], 0, 50)
	EraKit.sun(a, Vector2(80, 48), 10.0 + t * 0.5, Color("ffc070"))
	EraKit.clouds(a, t * 0.5, 12, Color("8a4a5a"))
	CutsceneArt.ridge(a, 46, 5.0, 0.05, 0.0, Color("3a2a40"))
	var green: Array = EraKit.season_cols(season)
	EraKit.ground(a, 50, [Color(green[0]).darkened(0.3), Color(green[1]).darkened(0.2), green[2]])
	var grow := CutsceneArt.smooth(t / 2.5)
	var fall := CutsceneArt.smooth((t - 2.6) / 2.0)
	for y in range(50, H):
		var f := float(y - 50) / 40.0
		a.rect(76 - f * 14, y, 8 + f * 10, 1, Palette.ART["dirt"])
		a.rect(76 - f * 14, y, 1, 1, Palette.ART["dirt"].darkened(0.3))
	for k in int(46 * grow):
		var p := Vector2(78, 50) + Vector2(-k * 1.5, -k * 0.12)
		a.rect(p.x - 2, p.y, 5, 1, Palette.GOLD.darkened(0.15))
		a.rect(p.x - 2, p.y - 1, 5, 1, Palette.GOLD.lightened(0.2))
		if k % 6 == 0:
			EraKit.glow(a, p, 3.0, Palette.GOLD)
	for k in 46:
		var p := Vector2(82, 50) + Vector2(k * 1.5, -k * 0.12)
		var gone := fall * 46.0 > 46.0 - k
		if gone:
			var drop := (fall * 46.0 - (46.0 - k)) * 0.8
			a.rect(p.x - 1, p.y + drop, 2, 1, Color(Palette.ART["dirt"], maxf(0.0, 1.0 - drop / 20.0)))
			a.rect(p.x - 2, p.y, 5, 3, Color("140820"))
			a.rect(p.x - 1, p.y + 1, 3, 1, Color(Palette.VOID, 0.6))
		else:
			a.rect(p.x - 2, p.y, 5, 1, Palette.ART["dirt"].lightened(0.15))
	_sign(a, Vector2(80, 60), fall)
	EraKit.figure(a, Vector2(80 - grow * 22.0, 84 - grow * 16.0), Palette.PEOPLE[season], 1.6 - grow * 0.6, Vector2(0.4, 0.6 + sin(t * 3.0) * 0.2))
	for k in 14:
		var life := fmod(t * 0.7 + k * 0.13, 1.0)
		a.rect(30 + k * 3 + sin(t + k) * 2.0, 50 - life * 34.0, 1, 1, Color(Palette.GOLD, 1.0 - life))
	EraKit.grass(a, H, t, Color(green[0]).darkened(0.55))
	EraKit.vignette(a)


static func _sign(a: EventArt.Art, base: Vector2, fall: float) -> void:
	a.rect(base.x - 2, base.y - 22, 4, 22, LINE)
	a.rect(base.x - 1, base.y - 21, 2, 21, Palette.ART["wood"])
	a.rect(base.x, base.y - 21, 1, 21, Palette.ART["wood"].darkened(0.3))
	a.rect(base.x - 14, base.y - 20, 13, 6, LINE)
	a.rect(base.x - 13, base.y - 19, 11, 4, Palette.ART["wood_light"])
	a.rect(base.x - 15, base.y - 18, 2, 2, LINE)
	a.rect(base.x - 11, base.y - 17, 7, 1, Palette.GOLD)
	var tilt := fall * 6.0
	a.rect(base.x + 1, base.y - 15 + tilt, 13, 6, LINE)
	a.rect(base.x + 2, base.y - 14 + tilt, 11, 4, Palette.ART["wood_light"].darkened(0.2 + fall * 0.4))
	a.rect(base.x + 4, base.y - 12 + tilt, 7, 1, LINE.lightened(0.2))
	if fall > 0.3:
		a.line(base + Vector2(4, -14 + tilt), base + Vector2(10, -10 + tilt), Palette.VOID, 1.0)


static func contact(a: EventArt.Art, t: float) -> void:
	if t < 3.0:
		_dishes(a, t)
	else:
		_screen(a, t - 3.0, t)
	EraKit.cut(a, t, 3.0)
	EraKit.vignette(a)


static func _dishes(a: EventArt.Art, t: float) -> void:
	CutsceneArt.sky(a, NIGHT, 0, 64)
	CutsceneArt.stars(a, t, 60, 60)
	for k in 5:
		var r := fmod(t * 30.0 + k * 14.0, 70.0)
		a.ring(Vector2(132, 6), r, Color(BEAM, 0.35 * (1.0 - r / 70.0)))
	EraKit.hills(a, 60, 4.0, 0.04, 0.0, Color("161a30"))
	for k in 3:
		var x := 30.0 + k * 42.0
		_dish(a, Vector2(x, 70 - k % 2 * 2), 9.0 - k % 2, t + k)
	EraKit.ground(a, 74, [Color("10142a"), Color("1e2440")])
	EraKit.lamp(a, 140, 74, BEAM)


static func _dish(a: EventArt.Art, base: Vector2, r: float, t: float) -> void:
	a.rect(base.x - 1, base.y - r, 3, r, LINE)
	a.rect(base.x, base.y - r, 1, r, HULL[2])
	a.rect(base.x - 4, base.y - 2, 9, 3, LINE)
	a.rect(base.x - 3, base.y - 1, 7, 1, HULL[2])
	var c := base + Vector2(0, -r - 2)
	var tilt := -0.6 + sin(t * 0.4) * 0.1
	for layer in 2:
		for k in range(-int(r), int(r) + 1):
			var f := float(k) / r
			var rim := Vector2(k, 0).rotated(tilt)
			var bowl := Vector2(k, 3.0 * (1.0 - f * f)).rotated(tilt)
			if layer == 0:
				a.rect(c.x + rim.x - 1, c.y + rim.y - 1, 3, 3, LINE)
				a.rect(c.x + bowl.x - 1, c.y + bowl.y - 1, 3, 3, LINE)
			else:
				a.line(c + rim, c + bowl, HULL[0] if f < -0.3 else (HULL[1] if f < 0.4 else HULL[2]), 1.0)
				a.rect(c.x + rim.x, c.y + rim.y, 1, 1, HULL[0])
	var tip := c + Vector2(0, -r * 0.8).rotated(tilt)
	a.line(c + Vector2(0, 2).rotated(tilt), tip, LINE, 1.0)
	var blink := int(t * 3.0) % 2 == 0
	a.rect(tip.x, tip.y - 1, 1, 1, Palette.DANGER if blink else HULL[3])


static func _screen(a: EventArt.Art, u: float, t: float) -> void:
	a.rect(0, 0, W, H, Color("0a0e1a"))
	for x in range(0, W, 10):
		a.rect(x, 0, 1, 60, Color(1, 1, 1, 0.03))
	var c := Vector2(80, 36)
	EraKit.glow(a, c, 56.0, Color(BEAM, 0.08))
	a.rect(26, 8, 108, 56, LINE)
	a.rect(28, 10, 104, 52, HULL[3])
	a.rect(30, 12, 100, 48, Color("06140e"))
	var noise := int(t * 24.0)
	for k in 40:
		a.rect(30 + (k * 13 + noise) % 98, 12 + (k * 7 + noise / 3) % 46, 2, 1, Color(BEAM, 0.25))
	var show := CutsceneArt.smooth((u - 0.3) / 1.2)
	if show > 0.0:
		var face := Vector2(80, 38)
		var r := 13.0 * show
		EraKit.sphere(a, face, r, [Color("b6f5d8"), Color("6ee7b7"), Color("2a8a6a")])
		for side in 2:
			var ex := face.x + (-6.0 if side == 0 else 6.0) * show
			for y in range(-2, 3):
				var half := (3.0 - absf(y) * 0.6) * show
				a.rect(ex - half, face.y - 2 + y, half * 2.0, 1, LINE)
			a.rect(ex - 1 + side, face.y - 3, 1, 1, Color(1, 1, 1, 0.8))
		a.rect(face.x - 2 * show, face.y + 7 * show, 4 * show, 1, LINE)
		for k in 2:
			var ant := face + Vector2((-5.0 + k * 10.0) * show, -r)
			a.line(ant, ant + Vector2(-3.0 + k * 6.0, -6.0) * show, Color("6ee7b7"), 1.0)
			a.disc(ant + Vector2(-3.0 + k * 6.0, -6.0) * show, 1.0, BEAM.lightened(0.4))
	for y in range(12, 60, 2):
		a.rect(30, y, 100, 1, Color(0, 0, 0, 0.18))
	a.rect(0, 62, W, 28, Color("141828"))
	a.rect(0, 62, W, 1, Color("2a3048"))
	for k in 6:
		var x := 16.0 + k * 26.0
		a.rect(x - 7, 63, 14, 4, LINE)
		a.rect(x - 6, 63, 12, 3, HULL[2])
		a.rect(x - 6, 63, 12, 1, HULL[1])
		a.rect(x - 4, 64, 2, 1, Palette.DANGER if (k + int(t * 2.0)) % 3 == 0 else BEAM)
	for k in 5:
		var x := 22.0 + k * 29.0
		var turn := sin(t * 1.3 + k) * 0.6
		a.rect(x - 7, 71, 14, 19, LINE)
		a.rect(x - 6, 72, 12, 18, Color("1e2236"))
		a.rect(x - 6, 72, 12, 1, Color(BEAM, 0.2))
		a.disc(Vector2(x + turn, 68), 5.0, LINE)
		a.disc(Vector2(x + turn, 68), 4.0, Color("2a2238"))
		a.rect(x - 3 + turn, 64, 6, 1, Color(BEAM, 0.35))
