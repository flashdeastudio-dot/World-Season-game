@tool
class_name CutsceneOmens
extends RefCounted

const W := 160
const H := 90
const CUT := 3.5
const LINES := {
	"eclipse": ["Посреди дня чёрный диск наползает на солнце.", "Вокруг тьмы горит корона. Народы падают на колени."],
	"aurora": ["Над снегами вспыхнули зелёные огни.", "Старики говорят: так небо поёт о великих делах."],
	"starfall": ["Ночь за ночью небо роняет звёзды.", "За холмом дымится воронка. В ней лежит тёплый камень."],
}


static func draw(a: EventArt.Art, t: float, season: int, kind: String) -> void:
	var col: Color = Palette.PEOPLE[season]
	match kind:
		"eclipse":
			if t < CUT:
				_eclipse_wide(a, t, season, col)
			else:
				_corona(a, t - CUT, col)
		"aurora":
			_aurora(a, t, col, t >= CUT)
		"starfall":
			if t < CUT:
				_falling(a, t)
			else:
				_crater(a, t - CUT, col)
	EraKit.vignette(a)
	EraKit.cut(a, t, CUT)


static func _eclipse_wide(a: EventArt.Art, t: float, season: int, col: Color) -> void:
	var f := CutsceneArt.smooth(t / CUT)
	var day: Array = Palette.ART["day"]
	var night: Array = Palette.ART["night"]
	CutsceneArt.sky(a, [day[0].lerp(night[1], f), day[1].lerp(night[2], f), day[2].lerp(Color("4a3a5a"), f)], 0, 66)
	CutsceneArt.stars(a, t, roundi(30.0 * f), 40)
	var sun := Vector2(80, 26)
	EraKit.glow(a, sun, 20.0 * (1.0 - f * 0.6), Color(1.0, 0.9, 0.6))
	a.disc(sun, 9, Color("fff2c0"))
	a.disc(Vector2(lerpf(52.0, 80.0, f), 26), 9, Color("0a0a14"))
	EraKit.hills(a, 58, 8.0, 0.05, 0.0, Palette.ROCK[0].darkened(0.3 + f * 0.3))
	EraKit.ground(a, 66, EraKit.season_cols(season))
	a.rect(0, 66, W, 24, Color(0, 0, 0, 0.45 * f))
	for k in 9:
		var at := Vector2(10 + k * 17, 84 + (k % 2) * 2)
		EraKit.person(a, at, col.darkened(0.2 + 0.1 * (k % 3)), t + k, false)
		a.rect(at.x - 2, at.y - 9 - (k % 2), 1, 3, Palette.ART["skin"])
		a.rect(at.x + 2, at.y - 9 - (k % 2), 1, 3, Palette.ART["skin"])


static func _corona(a: EventArt.Art, t: float, col: Color) -> void:
	CutsceneArt.sky(a, Palette.ART["night"], 0, H)
	CutsceneArt.stars(a, t, 60, H)
	var c := Vector2(80, 30)
	for k in 16:
		var ang := k * TAU / 16.0 + sin(t + k) * 0.05
		var r := 22.0 + (k % 3) * 8.0 + sin(t * 2.0 + k) * 2.0
		a.line(c, c + Vector2.from_angle(ang) * r, Color(1.0, 1.0, 0.95, 0.25), 2.0)
	EraKit.glow(a, c, 18.0, Color.WHITE)
	a.ring(c, 13.0, Color(1, 1, 1, 0.9))
	a.disc(c, 12, Color("05050a"))
	a.rect(c.x + 10, c.y - 3, 2, 2, Color("ff9a9a"))
	a.rect(0, 70, W, 20, Color("0a0812"))
	for k in 4:
		var at := Vector2(24 + k * 38, 92)
		EraKit.figure(a, at, Color("1a1424"), 3.0, Vector2(2.4, 2.4))
		if k % 2 == 0:
			a.rect(at.x + 12, at.y - 36, 1, 10, Palette.ART["bark"])
			CutsceneScenes.dawn_fire(a, Vector2(at.x + 12, at.y - 36), t + k)
	a.rect(0, 0, W, H, Color(col, 0.04))


static func _curtain(a: EventArt.Art, t: float, y0: float, flip: bool) -> void:
	var green := Color(0.4, 1.0, 0.6)
	var violet := Color(0.75, 0.45, 1.0)
	for x in W:
		for k in 3:
			var y := y0 + k * 7.0 + sin(x * 0.045 + t * (0.8 + k * 0.3) + k * 1.7) * 6.0
			var span := 10.0 + sin(x * 0.11 + t * 1.3 + k) * 4.0
			var c := green.lerp(violet, (sin(x * 0.03 + k + t * 0.4) + 1.0) * 0.5)
			var top := y if not flip else 2.0 * 62.0 - y - span
			a.rect(x, top, 1, span, Color(c, 0.12 + 0.05 * k))
			a.rect(x, top if not flip else top + span - 1, 1, 1, Color(c, 0.45))


static func _aurora(a: EventArt.Art, t: float, col: Color, close: bool) -> void:
	CutsceneArt.sky(a, Palette.ART["night"], 0, 62)
	CutsceneArt.stars(a, t, 50, 50)
	_curtain(a, t, 6.0, false)
	EraKit.hills(a, 54, 6.0, 0.05, 0.0, Color("c9dcef").darkened(0.45))
	a.rect(0, 62, W, 28, Color("1a2a40"))
	_curtain(a, t, 6.0, true)
	for x in range(0, W, 3):
		a.rect(x, 62 + (x * 7) % 4, 2, 1, Color("dfe9f5", 0.3))
	if not close:
		for k in 6:
			var x := 10 + k * 26
			EraKit.building(a, Rect2(x, 46, 14, 10), Color("dfe9f5").darkened(0.35), Color("5b8fd6").darkened(0.3), t * 0.05 + k)
			a.rect(x - 2, 44, 18, 2, Color("f2f7ff"))
		return
	for k in 3:
		var at := Vector2(40 + k * 40, 92)
		EraKit.figure(a, at, col.darkened(0.25 + k * 0.1) if k != 1 else Color("5a5a6a"), 3.0 if k != 1 else 2.0, Vector2(0.4, 2.6 if k == 0 else 0.3))
		a.rect(at.x - 6, at.y - 30, 12, 2, Color(0.5, 1.0, 0.7, 0.15))


static func _falling(a: EventArt.Art, t: float) -> void:
	CutsceneArt.sky(a, Palette.ART["night"], 0, 60)
	CutsceneArt.stars(a, t, 60, 58)
	for k in 14:
		var ph := fmod(t * (0.5 + (k % 4) * 0.15) + k * 0.31, 1.0)
		var start := Vector2((k * 43) % W + 30.0, (k * 7) % 20)
		var head := start + Vector2(-50.0, 30.0) * ph
		for s in 8:
			a.rect(head.x + s * 1.6, head.y - s * 1.0, 1, 1, Color(1.0, 0.95, 0.8, (1.0 - ph) * (1.0 - s / 8.0)))
	EraKit.hills(a, 56, 7.0, 0.05, 0.0, Color("1a1a2a"))
	a.rect(0, 62, W, 28, Color("0e1a30"))
	for k in 30:
		var x := (k * 53) % W
		var y := 64 + (k * 11) % 24
		var on := sin(t * 3.0 + k) > 0.0
		a.rect(x, y, 2 if on else 1, 1, Color(1, 1, 1, 0.5 if on else 0.2))
	a.rect(0, 60, W, 2, Color("1a1a2a"))


static func _crater(a: EventArt.Art, t: float, col: Color) -> void:
	CutsceneArt.sky(a, Palette.ART["night"], 0, 60)
	CutsceneArt.stars(a, t, 40, 50)
	EraKit.hills(a, 50, 10.0, 0.04, 0.0, Color("2a2030"))
	for k in 16:
		EraKit.pine(a, Vector2(k * 10 + 4, 52 - (k % 3) * 2), 6.0 + k % 4, Color("141020"))
	for k in 4:
		var bx := 48 + k * 20
		a.line(Vector2(bx, 64), Vector2(bx + (k - 1.5) * 4.0, 56), Color("3a2a24"), 1.0)
	a.rect(0, 60, W, 30, Color("2a2224"))
	var c := Vector2(80, 66)
	EraKit.glow(a, c, 34.0 + sin(t * 4.0) * 2.0, Color(1.0, 0.55, 0.25))
	for k in 6:
		a.disc(c + Vector2(0, 4 - k), 22 - k * 3, Color("3a2a24").lightened(0.04 * k))
	a.disc(c, 6, Color("4a3a40"))
	a.disc(c + Vector2(-1, -1), 4, Color("ff9a3a"))
	a.disc(c + Vector2(-2, -2), 2, Color("ffe08a"))
	EraKit.smoke(a, c + Vector2(0, -4), t, Color(0.4, 0.38, 0.4))
	for k in 5:
		var walk := minf(t * 6.0, 26.0)
		var side := -1.0 if k % 2 == 0 else 1.0
		var at := Vector2(80 + side * (66 - walk - k * 6), 77 + (k % 2) * 2)
		EraKit.person(a, at, col.darkened(0.2), t + k, walk < 26.0)
		a.rect(at.x + side * -2.0, at.y - 12, 1, 4, Palette.ART["bark"])
		a.rect(at.x + side * -2.0, at.y - 14, 1, 2, Palette.GOLD if int(t * 8.0 + k) % 2 else Color("ff7a2a"))
