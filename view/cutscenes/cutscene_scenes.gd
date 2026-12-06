@tool
class_name CutsceneScenes
extends RefCounted

const W := 160
const H := 90


static func dawn(a: EventArt.Art, t: float, season: int) -> void:
	var f := CutsceneArt.smooth(t / 6.0)
	var night: Array = Palette.ART["night"]
	var dusk: Array = Palette.ART["dusk"]
	var cols: Array = [night[0].lerp(dusk[0], f), night[1].lerp(dusk[1], f), night[2].lerp(dusk[2], f)]
	CutsceneArt.sky(a, cols, 0, 58)
	CutsceneArt.stars(a, t, roundi(40.0 * (1.0 - f)), 40)
	var sun := Vector2(80, 64.0 - f * 30.0)
	EraKit.rays(a, sun, 7, 70.0 * f, Color(1.0, 0.85, 0.5))
	EraKit.sun(a, sun, 7.0, Palette.GOLD.lightened(0.2))
	EraKit.clouds(a, t, 16, Color("f0a35c").lerp(Color("ffd8c0"), f).darkened(0.5 - f * 0.4))
	CutsceneArt.ridge(a, 46, 12.0, 0.035, 0.0, Palette.ROCK[1].darkened(0.55 - f * 0.3))
	var green: Color = EraKit.season_cols(season)[0]
	EraKit.hills(a, 54, 6.0, 0.05, 20.0, green.darkened(0.6 - f * 0.4))
	for k in 18:
		EraKit.pine(a, Vector2(k * 9 + 3, 56 - (k % 3)), 5.0 + k % 4, green.darkened(0.75 - f * 0.4))
	EraKit.reflect(a, 57, 5, t, Color("2a2a50").lerp(Color("a8456a"), f))
	for k in 5:
		a.rect(78 - k % 2, 58 + k, 5 - k % 3, 1, Color(1.0, 0.85, 0.5, f * (0.7 - k * 0.1)))
	var grass: Array = EraKit.season_cols(season)
	EraKit.ground(a, 62, [Color(grass[0]).darkened(0.5 - f * 0.4), Color(grass[1]).darkened(0.5 - f * 0.4), grass[2]])
	EraKit.mist(a, 60, t, Color(1, 1, 1))
	for s in 4:
		var x := 20 + s * 40
		var home := Vector2(x - 10, 72)
		if s % 2 == 0:
			EraProps.tent(a, home, 12.0, Palette.PEOPLE[s].darkened(0.45))
		else:
			EraProps.hut(a, home, 5.0, Palette.PEOPLE[s].darkened(0.4))
		EraKit.glow(a, Vector2(x, 75), 14.0, Color(1.0, 0.6, 0.2))
		_fire(a, Vector2(x, 76), t + s, Palette.PEOPLE[s])
		for k in 3:
			var hop := absf(sin(t * 3.0 + k + s)) * (1.5 if k == 1 else 0.0)
			EraKit.person(a, Vector2(x - 6 + k * 6, 80 - hop), Palette.PEOPLE[s].darkened(0.2), t + k + s, false)
	if f > 0.5:
		EraKit.birds(a, t, Vector2(0, 26), 6)
	EraKit.grass(a, H, t, green.darkened(0.7))


static func dawn_fire(a: EventArt.Art, at: Vector2, t: float) -> void:
	_fire(a, at, t, Palette.GOLD)


static func _fire(a: EventArt.Art, at: Vector2, t: float, col: Color) -> void:
	a.rect(at.x - 4, at.y, 9, 2, Palette.ART["bark"])
	a.rect(at.x - 3, at.y, 1, 1, Palette.ART["wood_light"])
	a.rect(at.x + 2, at.y + 1, 1, 1, Palette.ART["wood_light"])
	for k in 5:
		var h := 3.0 + absf(sin(t * 9.0 + k * 1.7)) * 4.0
		a.rect(at.x - 2 + k, at.y - h, 1, h, Palette.GOLD if k % 2 == 0 else Color("ff7a2a"))
		a.rect(at.x - 2 + k, at.y - h, 1, 1, Color("ffe8a0") if k % 2 == 0 else Color("ff4a1a"))
	a.rect(at.x, at.y - 2, 1, 2, Color.WHITE)
	for k in 3:
		var rise := fmod(t * 6.0 + k * 5.0, 20.0)
		a.rect(at.x + sin(t + k) * 2.0, at.y - 8 - rise, 1, 1, Color(col.lightened(0.4), 0.6 * (1.0 - rise / 20.0)))


static func war(a: EventArt.Art, t: float, season: int) -> void:
	CutsceneArt.sky(a, Palette.ART["dusk"], 0, 56)
	EraKit.sun(a, Vector2(130, 24), 7.0, Color("ff8a6a"))
	EraKit.clouds(a, t * 0.6, 14, Color("c86a6a"))
	CutsceneArt.ridge(a, 44, 8.0, 0.06, 4.0, Palette.ROCK[0].darkened(0.1))
	var enemy := (season + 2) % 4
	for side in 2:
		var cx := 14 if side == 0 else W - 26
		var tint: Color = Palette.PEOPLE[season if side == 0 else enemy]
		EraKit.tower(a, cx, 52, 12, 18, Color("5a4a4a"))
		EraKit.flag(a, Vector2(cx + 6, 28), tint, t + side)
	EraKit.hills(a, 52, 4.0, 0.05, 0.0, Color("4a3a2a"))
	a.rect(0, 58, W, 32, Color("4a3a2a"))
	for x in range(0, W, 3):
		a.rect(x, 58 + (x * 5) % 4, 2, 1, Color("5a4a32"))
		if x % 15 == 0:
			EraKit.rocks(a, Vector2(x, 66 + (x * 7) % 18), 1.5, Color("6a5a48"))
	var march := CutsceneArt.smooth(t / 4.5) * 34.0
	for row in 3:
		for k in 6:
			var y := 62 + row * 7
			_trooper(a, Vector2(6 + k * 6 + march - row * 2, y), Palette.PEOPLE[season], 1.0, t + k)
			_trooper(a, Vector2(W - 8 - k * 6 - march + row * 2, y), Palette.PEOPLE[enemy], -1.0, t + k + 0.5)
	_banner(a, Vector2(8 + march, 48), Palette.PEOPLE[season], t, 1.0)
	_banner(a, Vector2(W - 10 - march, 48), Palette.PEOPLE[enemy], t, -1.0)
	if t > 2.6 and t < 4.6:
		for k in 10:
			var ph := clampf((t - 2.6 - k * 0.05) / 1.4, 0.0, 1.0)
			var p := Vector2(30 + k * 3, 62).lerp(Vector2(120 - k * 3, 64), ph) + Vector2(0, -sin(ph * PI) * 30.0)
			a.rect(p.x, p.y, 2, 1, EraKit.LINE)
	if t > 4.2:
		for k in 10:
			var sx := 80 + sin(t * 13.0 + k * 2.1) * 12.0
			var sy := 68 + cos(t * 11.0 + k) * 8.0
			a.rect(sx, sy, 1, 1, Color(1, 1, 0.7, 0.9))
		for k in 6:
			EraKit.smoke(a, Vector2(64 + k * 6, 80), t + k, Color(0.7, 0.6, 0.45))
	EraKit.birds(a, t, Vector2(0, 20), 4)
	EraKit.grass(a, H, t, Color("2a2a1a"))


static func _trooper(a: EventArt.Art, at: Vector2, col: Color, face: float, t: float) -> void:
	var step := roundf(sin(t * 8.0))
	EraKit.shadow(a, at + Vector2(0, 7), 4.0)
	a.rect(at.x - 1, at.y, 3, 5, col.darkened(0.25))
	a.rect(at.x + (0 if face > 0.0 else -1), at.y, 1, 5, col.darkened(0.45))
	a.rect(at.x - 1, at.y + 2, 3, 1, Color("8a6a3a"))
	a.rect(at.x, at.y - 2, 2, 2, Palette.ART["skin"])
	a.rect(at.x - 1, at.y - 3, 3, 1, Palette.SPACE["steel"][2])
	a.rect(at.x - face * 2.0, at.y + 1, 2, 3, col.darkened(0.1))
	a.rect(at.x - 1, at.y + 5, 1, 2 + step, Palette.OUTLINE)
	a.rect(at.x + 1, at.y + 5, 1, 2 - step, Palette.OUTLINE)
	a.rect(at.x + face * 2.0, at.y - 5, 1, 7, Color(0.85, 0.85, 0.95))
	a.rect(at.x + face * 2.0, at.y - 6, 1, 1, Color.WHITE)


static func _banner(a: EventArt.Art, at: Vector2, col: Color, t: float, face: float) -> void:
	a.rect(at.x, at.y, 1, 18, Palette.ART["wood"])
	a.rect(at.x, at.y - 1, 1, 1, Palette.GOLD)
	for k in 9:
		var wave := roundf(sin(t * 6.0 + k * 0.8))
		a.rect(at.x + face * (1 + k), at.y + 1 + wave, 1, 7, col if k < 8 else col.darkened(0.3))
		a.rect(at.x + face * (1 + k), at.y + 1 + wave, 1, 1, col.lightened(0.3))
		a.rect(at.x + face * (1 + k), at.y + 7 + wave, 1, 1, col.darkened(0.3))
	a.rect(at.x + face * 4, at.y + 3 + roundf(sin(t * 6.0 + 3.0)), 2, 2, Palette.GOLD)


static func fall(a: EventArt.Art, t: float, season: int) -> void:
	CutsceneArt.sky(a, [Color("1a0a10"), Color("4a1418"), Color("8a2a18")], 0, 60)
	CutsceneArt.stars(a, t, 8, 30)
	EraKit.hills(a, 50, 6.0, 0.04, 0.0, Color("2a1418"))
	a.rect(0, 60, W, 30, Color("1a1214"))
	var style: Dictionary = Palette.CITY[season]
	EraKit.glow(a, Vector2(80, 52), 60.0, Color(1.0, 0.4, 0.1))
	for k in 9:
		var x := 18 + k * 14
		var h := 12 + (k * 7) % 11
		EraKit.building(a, Rect2(x, 60 - h, 11, h), style["wall"][0].darkened(0.55), style["roof"].darkened(0.5), t + k)
		for f in 5:
			var fh := 2.0 + absf(sin(t * 8.0 + k * 1.3 + f)) * 6.0
			a.rect(x + f * 2, 58 - h - fh, 1, fh, Color("ff7a2a") if f % 2 == 0 else Palette.GOLD)
		EraKit.smoke(a, Vector2(x + 5, 52 - h), t + k, Color(0.2, 0.18, 0.2))
	for k in 6:
		var rx := 8 + k * 28
		a.rect(rx, 70, 8, 4, Color("3a3034"))
		a.rect(rx + 2, 67, 3, 3, Color("3a3034"))
		a.rect(rx, 70, 8, 1, Color("5a4a4a"))
	var drop := CutsceneArt.smooth((t - 2.5) / 2.5)
	var base := Vector2(80, 76)
	for k in 18:
		var ang := lerpf(-PI * 0.5, -0.12, drop)
		var p := base + Vector2(cos(ang), sin(ang)) * k
		a.rect(p.x, p.y, 1, 1, Palette.ART["wood"])
	var tip := base + Vector2(cos(lerpf(-PI * 0.5, -0.12, drop)), sin(lerpf(-PI * 0.5, -0.12, drop))) * 17.0
	for k in 7:
		a.rect(tip.x + 1 + k * (1.0 - drop * 0.5), tip.y + k * drop * 0.6, 1, 5 - roundi(drop * 2.0), Palette.PEOPLE[season].darkened(0.2 + drop * 0.3))
	EraKit.figure(a, Vector2(112, 88), Color("2a2024"), 2.0, Vector2(0.4, 0.2 + drop))
	for k in 24:
		var ember := fmod(t * (6.0 + k % 4) + k * 4.0, 60.0)
		a.rect((k * 37) % W + sin(t + k) * 3.0, 62 - ember, 1, 1, Color(1, 0.6, 0.2, 1.0 - ember / 60.0))
