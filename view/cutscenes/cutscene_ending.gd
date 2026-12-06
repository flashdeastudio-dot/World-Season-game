@tool
class_name CutsceneEnding
extends RefCounted

const W := 160
const H := 90
const LINE := EraKit.LINE
const SCREEN := Rect2(78, 30, 36, 19)
const WINDOW := Rect2(118, 15, 30, 22)
const WALL := Color("1c2038")
const FLOOR := 64
const DOOR := 14.0
const STEEL := [Color("d8dde8"), Color("9aa2b4"), Color("5a6274"), Color("2a3040")]


static func draw(a: EventArt.Art, t: float, season: int) -> void:
	var zoom := CutsceneArt.smooth((t - 3.0) / 1.6)
	if zoom <= 0.0:
		galaxy(a, Rect2(0, 0, W, H), t, season)
		EraKit.vignette(a)
		return
	room(a, t, season)
	var full := Rect2(0, 0, W, H)
	var rect := Rect2(full.position.lerp(SCREEN.position, zoom), full.size.lerp(SCREEN.size, zoom))
	if t < 6.0:
		galaxy(a, rect, t, season)
	else:
		_victory(a, t)
	for y in range(int(SCREEN.position.y), int(SCREEN.end.y), 2):
		a.rect(SCREEN.position.x, y, SCREEN.size.x, 1, Color(0, 0, 0, 0.12 * zoom))
	_boy(a, t, season)
	if t > 12.5:
		_cheer(a, t)


static func galaxy(a: EventArt.Art, rect: Rect2, t: float, season: int) -> void:
	var s := rect.size / Vector2(W, H)
	var cols := [Color("05040c"), Color("120a24"), Color("1e1038")]
	for k in 3:
		a.rect(rect.position.x, rect.position.y + rect.size.y * k / 3.0, rect.size.x, rect.size.y / 3.0 + 1, cols[k])
	for k in 50:
		var p := rect.position + Vector2((k * 61 + 7) % W, (k * 37 + 3) % H) * s
		a.rect(p.x, p.y, 1, 1, Color(1, 1, 1, 0.4 + 0.5 * float(sin(t * 2.0 + k) > 0.0)))
	var pull := CutsceneArt.smooth((t - 0.8) / 1.6)
	var flash := clampf(1.0 - absf(t - 2.4) * 2.5, 0.0, 1.0)
	var won := t > 2.4
	var c := rect.position + Vector2(80, 45) * s
	EraKit.glow(a, c, maxf(2.0, 18.0 * s.x), Color(0.6, 0.4, 1.0, 0.08))
	for k in 240:
		var arm := k % 3
		var r := float(k) / 240.0 * 52.0 * (1.0 - pull * 0.35)
		var ang := arm * TAU / 3.0 + r * 0.11 + t * (0.5 + pull)
		var jit := Vector2((k * 7) % 5 - 2, (k * 11) % 5 - 2) * (0.3 + r * 0.03)
		var p := c + (Vector2(cos(ang), sin(ang) * 0.55) * r + jit) * s
		var col: Color = Palette.SPACE["star"][k % 4]
		if won:
			col = Palette.PEOPLE[season].lightened(0.2 + 0.1 * (k % 3))
		a.rect(p.x, p.y, 1, 1, col)
	EraKit.glow(a, c, maxf(2.0, (6.0 + flash * 20.0) * s.x), Color(Palette.GOLD, 0.5))
	a.disc(c, maxf(1.0, (2.0 + flash * 4.0) * s.x), Color("fff4d0"))
	if flash > 0.0:
		a.rect(rect.position.x, rect.position.y, rect.size.x, rect.size.y, Color(1, 1, 1, flash * 0.7))


static func _victory(a: EventArt.Art, t: float) -> void:
	a.rect(SCREEN.position.x, SCREEN.position.y, SCREEN.size.x, SCREEN.size.y, Color("0a1a12"))
	for k in 12:
		var p := SCREEN.position + Vector2((k * 13) % 34 + 1, (k * 7) % 17 + 1)
		a.rect(p.x, p.y, 1, 1, Color(Palette.GOOD, 0.3))
	var text := "ПОБЕДА"
	var w := PixelFont.width(text, 1)
	var on := sin(t * 6.0) > -0.6
	PixelFont.write(
		a, text, Vector2i(int(SCREEN.position.x + (SCREEN.size.x - w) * 0.5), int(SCREEN.position.y) + 6), 1, Palette.GOOD if on else Palette.GOOD.darkened(0.3)
	)


static func room(a: EventArt.Art, t: float, season: int) -> void:
	for band in 4:
		a.rect(0, band * 16, W, 16, WALL.lightened(0.03 * band))
	for x in range(0, W, 8):
		for y in range(4, FLOOR - 8, 8):
			a.rect(x + (y / 8) % 2 * 4, y, 1, 1, WALL.lightened(0.12))
	a.rect(0, FLOOR - 6, W, 6, WALL.darkened(0.2))
	a.rect(0, FLOOR - 7, W, 1, WALL.lightened(0.15))
	a.rect(0, FLOOR, W, H - FLOOR, Palette.ART["wood"].darkened(0.25))
	EraKit.planks(a, Rect2(0, FLOOR, W, H - FLOOR), Palette.ART["wood"].darkened(0.25))
	a.rect(0, FLOOR, W, 1, LINE)
	_window(a, t)
	_door(a, t)
	_shelf(a, season)
	_poster(a, season)
	_desk(a, t)
	EraKit.glow(a, SCREEN.get_center(), 20.0, Color(0.5, 0.7, 1.0, 0.04))
	var paw := 0.0 if t < 9.0 else CutsceneArt.smooth((t - 9.0) / 1.0)
	HospitalFolk.cat(a, 132.0 - paw * 10.0, WINDOW.end.y + 2.0 + paw * 27.0, -1.0 if paw > 0.0 else 1.0, t, paw > 0.0 and paw < 1.0)


static func _window(a: EventArt.Art, t: float) -> void:
	var r := WINDOW
	a.rect(r.position.x - 2, r.position.y - 2, r.size.x + 4, r.size.y + 4, LINE)
	a.rect(r.position.x - 1, r.position.y - 1, r.size.x + 2, r.size.y + 2, Palette.ART["wood_light"])
	a.rect(r.position.x, r.position.y, r.size.x, r.size.y * 0.5, Color("0b0d24"))
	a.rect(r.position.x, r.position.y + r.size.y * 0.5, r.size.x, r.size.y * 0.5, Color("1a1e48"))
	for k in 8:
		a.rect(r.position.x + (k * 7) % 28 + 1, r.position.y + (k * 5) % 9 + 1, 1, 1, Color(1, 1, 1, 0.5 + 0.5 * sin(t * 2.0 + k)))
	for k in 6:
		var h := 4.0 + (k * 5) % 6
		a.rect(r.position.x + k * 5, r.end.y - h, 5, h, Color("141830"))
		if (k + int(t)) % 3 != 0:
			a.rect(r.position.x + k * 5 + 2, r.end.y - h + 2, 1, 1, Palette.CITY_COMMON["lit"])
	if t > 5.0:
		for b in 3:
			var ph := fmod(t * 0.7 + b * 0.37, 1.0)
			var c := r.position + Vector2(6 + b * 9, 6 + (b % 2) * 3)
			var col: Color = Palette.PEOPLE[(b + int(t * 0.7 + b * 0.37)) % 4].lightened(0.3)
			if ph < 0.25:
				a.rect(c.x, c.y + 10.0 * (1.0 - ph * 4.0), 1, 1, col)
				continue
			var rad := (ph - 0.25) * 9.0
			for k in 8:
				var p := c + Vector2.from_angle(k * TAU / 8.0) * rad + Vector2(0, rad * rad * 0.05)
				if r.has_point(p):
					a.rect(p.x, p.y, 1, 1, Color(col, 1.0 - ph))
	a.rect(r.position.x + r.size.x * 0.5, r.position.y, 1, r.size.y, Palette.ART["wood_light"])
	a.rect(r.position.x, r.position.y + r.size.y * 0.5, r.size.x, 1, Palette.ART["wood_light"])
	a.rect(r.position.x - 4, r.end.y + 1, r.size.x + 8, 2, LINE)
	a.rect(r.position.x - 3, r.end.y + 1, r.size.x + 6, 1, Palette.ART["wood_light"])


static func _door(a: EventArt.Art, t: float) -> void:
	var open := CutsceneArt.smooth((t - 9.4) / 0.8)
	a.rect(DOOR - 10, 26, 20, FLOOR - 26, LINE)
	a.rect(DOOR - 9, 27, 18, FLOOR - 27, Palette.ART["wood"].darkened(0.3))
	var light := Color(1.0, 0.92, 0.7)
	if open > 0.0:
		a.rect(DOOR - 8, 28, 16, FLOOR - 28, light.darkened(0.6 - open * 0.6))
		for y in range(FLOOR, H, 2):
			var spread := (y - FLOOR) * 0.9
			a.rect(DOOR - 8, y, 16 + spread, 2, Color(light, 0.3 * open))
		EraKit.glow(a, Vector2(DOOR, 46), 18.0, Color(light, 0.12 * open))
	var leaf := 16.0 * (1.0 - open) + 3.0
	a.rect(DOOR - 8, 28, leaf, FLOOR - 28, Palette.ART["wood_light"].darkened(0.1))
	a.rect(DOOR - 8, 28, 1, FLOOR - 28, Palette.ART["wood_light"].lightened(0.1))
	if leaf > 8.0:
		a.rect(DOOR - 6, 31, leaf - 4, 12, Palette.ART["wood_light"].darkened(0.25))
		a.rect(DOOR - 6, 47, leaf - 4, 12, Palette.ART["wood_light"].darkened(0.25))
		a.rect(DOOR - 8 + leaf - 3, 46, 2, 2, Palette.GOLD)


static func _shelf(a: EventArt.Art, season: int) -> void:
	a.rect(29, 21, 32, 4, LINE)
	a.rect(30, 22, 30, 2, Palette.ART["wood_light"])
	var spines := [Palette.DANGER, Palette.GOOD, Palette.GOLD, Palette.SPACE["lab"], Palette.PEOPLE[season]]
	for k in 6:
		var col: Color = spines[k % 5]
		var h := 7 - (k % 2)
		a.rect(31 + k * 4, 22 - h - 1, 5, h + 1, LINE)
		a.rect(32 + k * 4, 22 - h, 3, h, col.darkened(0.15))
		a.rect(32 + k * 4, 22 - h, 1, h, col.lightened(0.15))
	EraKit.sphere(a, Vector2(56, 17), 3.0, [Palette.PEOPLE[3].lightened(0.3), Palette.PEOPLE[3], Palette.PEOPLE[3].darkened(0.3)])


static func _poster(a: EventArt.Art, season: int) -> void:
	a.rect(37, 30, 18, 20, LINE)
	a.rect(38, 31, 16, 18, Palette.PEOPLE[season].darkened(0.45))
	a.disc(Vector2(46, 38), 3.0, Palette.PEOPLE[season].lightened(0.2))
	for k in 8:
		var d := Vector2.from_angle(k * TAU / 8.0) * 5.0
		a.rect(46 + d.x, 38 + d.y, 1, 1, Palette.PEOPLE[season].lightened(0.3))
	a.rect(40, 45, 12, 1, Palette.GOLD)
	a.rect(42, 47, 8, 1, Palette.GOLD.darkened(0.3))


static func _desk(a: EventArt.Art, t: float) -> void:
	EraKit.shadow(a, Vector2(99, FLOOR + 2), 76.0)
	a.rect(63, 51, 72, 6, LINE)
	a.rect(64, 52, 70, 4, Palette.ART["wood_light"])
	a.rect(64, 52, 70, 1, Palette.ART["wood_light"].lightened(0.2))
	a.rect(64, 55, 70, 1, Palette.ART["wood_light"].darkened(0.25))
	for x in [66, 128]:
		a.rect(x - 1, 56, 5, FLOOR - 55, LINE)
		a.rect(x, 56, 3, FLOOR - 56, Palette.ART["wood"])
	a.rect(75, 27, 42, 26, LINE)
	a.rect(76, 28, 40, 24, STEEL[2])
	a.rect(76, 28, 40, 1, STEEL[1])
	a.rect(91, 51, 10, 2, STEEL[1])
	a.rect(66, 50, 18, 2, LINE)
	a.rect(67, 50, 16, 1, STEEL[0])
	for k in 5:
		a.rect(68 + k * 3, 50, 2, 1, STEEL[1] if (int(t * 12.0) + k) % 4 != 0 or t > 8.0 else Palette.GOOD)
	EraKit.glow(a, Vector2(123, 39), 9.0, Color(1.0, 0.85, 0.5, 0.07))
	a.rect(121, 40, 3, 12, LINE)
	a.rect(122, 41, 1, 11, STEEL[1])
	a.rect(119, 36, 8, 4, LINE)
	a.rect(120, 37, 6, 2, Palette.CITY_COMMON["lit"])
	a.rect(105, 49, 6, 3, LINE)
	a.rect(106, 49, 4, 2, Color.WHITE)
	a.rect(106, 49, 4, 1, Palette.ART["wood"])


static func _boy(a: EventArt.Art, t: float, season: int) -> void:
	var k := Folk.look(HospitalFolk.HAIR, "short", Palette.PEOPLE[season].darkened(0.15), Color("3a4a6a"))
	k["cut"] = "hoodie"
	k["shoes"] = Color("e8eef6")
	var chair := Vector2(52, 66)
	a.rect(chair.x - 6, chair.y - 20, 3, 20, LINE)
	a.rect(chair.x - 5, chair.y - 19, 1, 19, STEEL[2])
	if t < 8.0:
		k["reach"] = 2 if sin(t * 16.0) > 0.0 else 1
		_seat(a, chair)
		Folk.figure(a, chair.x + 4, chair.y, 1.0, k, 0.0, "sit", t)
		return
	_seat(a, chair)
	if t < 9.6:
		var hop := roundf(absf(sin((t - 8.0) * 6.0)) * 3.0)
		k["raise"] = 1.0
		k["smile"] = true
		Folk.figure(a, chair.x + 8, chair.y - hop, 1.0, k, 0.0, "stand", t)
		EraKit.sparks(a, Vector2(chair.x + 8, chair.y - 30), t, 10, Palette.GOLD)
		return
	var walk := CutsceneArt.smooth((t - 9.6) / 2.6)
	var x := lerpf(chair.x + 8, DOOR + 2, walk)
	if walk < 1.0:
		Folk.figure(a, x, chair.y, -1.0, k, t * 9.0, "walk", t)
		return
	k["smile"] = true
	k["raise"] = 0.5 + 0.5 * absf(sin(t * 4.0))
	Folk.figure(a, x, chair.y, 1.0, k, 0.0, "stand", t)


static func _seat(a: EventArt.Art, at: Vector2) -> void:
	a.rect(at.x - 6, at.y - 10, 14, 3, LINE)
	a.rect(at.x - 5, at.y - 9, 12, 1, STEEL[1])
	a.rect(at.x, at.y - 7, 2, 7, LINE)
	a.rect(at.x - 4, at.y - 1, 10, 1, LINE)


static func _cheer(a: EventArt.Art, t: float) -> void:
	EraKit.confetti(a, t, 60)
	for b in 3:
		EraKit.firework(a, Vector2(30 + b * 50, 22 + (b % 2) * 6), t + b * 0.4, Palette.PEOPLE[(b * 3 + 1) % 4])
	var text := "ПОЗДРАВЛЯЕМ!"
	var w := PixelFont.width(text, 2)
	var x := (W - w) / 2
	var rise := CutsceneArt.smooth((t - 12.5) / 0.6)
	var y := int(lerpf(-14.0, 13.0, rise))
	a.rect(x - 4, y - 3, w + 8, 18, Color(0, 0, 0, 0.5))
	PixelFont.write(a, text, Vector2i(x + 1, y + 1), 2, LINE)
	PixelFont.write(a, text, Vector2i(x, y), 2, Palette.GOLD)
