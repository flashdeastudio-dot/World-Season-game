@tool
class_name GiantArt
extends RefCounted

const W := 160
const H := 90
const LINE := EraKit.LINE
const STONE := Color("8a8274")
const MOSS := Color("5f8a3a")
const RUNE := Color("ffb347")
const CUT := 3.5
const DUSK := [Color("1c1430"), Color("4a2a4a"), Color("a8505a"), Color("e08a5a")]


static func golem(a: EventArt.Art, feet: Vector2, s: float, stride: float, look: float, wake: float, stone: Color = STONE) -> void:
	var swing := sin(stride * PI)
	var lift := maxf(0.0, swing)
	var drop := maxf(0.0, -swing)
	var bob := roundf(absf(swing) * s * 0.6)
	var root := feet - Vector2(0, bob)
	EraKit.shadow(a, feet + Vector2(0, 1), 18.0 * s)
	_box(a, root, look, -6.0 * s, -9.0 * s - lift * s * 1.5, 4.5 * s, 8.0 * s, stone.darkened(0.25))
	_box(a, root, look, 1.5 * s, -9.0 * s - drop * s * 1.5, 4.5 * s, 8.0 * s, stone.darkened(0.1))
	_box(a, root, look, -7.0 * s, -1.5 * s - lift * s * 1.5, 6.0 * s, 2.0 * s, stone.darkened(0.35))
	_box(a, root, look, 1.0 * s, -1.5 * s - drop * s * 1.5, 6.0 * s, 2.0 * s, stone.darkened(0.2))
	_arm(a, root, look, s, -swing, stone.darkened(0.3), true)
	_box(a, root, look, -6.5 * s, -12.0 * s, 13.0 * s, 4.0 * s, stone.darkened(0.15))
	_box(a, root, look, -8.0 * s, -21.0 * s, 16.0 * s, 10.0 * s, stone)
	_box(a, root, look, -10.0 * s, -23.0 * s, 20.0 * s, 4.0 * s, stone.lightened(0.05))
	_moss(a, root, look, s)
	_runes(a, root, look, s, wake)
	_box(a, root, look, -3.0 * s, -27.0 * s, 7.0 * s, 5.0 * s, stone.darkened(0.05))
	_px(a, root, look, -3.0 * s, -25.0 * s, 7.0 * s, maxf(1.0, s * 0.8), stone.darkened(0.45))
	var eye := Color(RUNE, clampf(wake, 0.0, 1.0))
	_px(a, root, look, -1.5 * s, -24.0 * s, maxf(1.0, s), maxf(1.0, s * 0.8), eye)
	_px(a, root, look, 2.0 * s, -24.0 * s, maxf(1.0, s), maxf(1.0, s * 0.8), eye)
	if s >= 1.5:
		_px(a, root, look, -1.5 * s, -24.0 * s, 1, 1, Color(1, 1, 0.85, wake))
		_px(a, root, look, 2.0 * s, -24.0 * s, 1, 1, Color(1, 1, 0.85, wake))
	_arm(a, root, look, s, swing, stone, false)


static func _arm(a: EventArt.Art, root: Vector2, look: float, s: float, swing: float, col: Color, back: bool) -> void:
	var x := (8.0 if back else -12.0) * s
	var reach := swing * 2.0 * s
	_box(a, root + Vector2(reach * look, 0), look, x, -21.0 * s, 4.0 * s, 9.0 * s, col)
	_box(a, root + Vector2(reach * 1.4 * look, 0), look, x - 1.0 * s, -13.0 * s, 6.0 * s, 5.0 * s, col.darkened(0.08))
	_px(a, root + Vector2(reach * 1.4 * look, 0), look, x, -9.0 * s, 4.0 * s, maxf(1.0, s * 0.6), col.darkened(0.4))


static func _moss(a: EventArt.Art, root: Vector2, look: float, s: float) -> void:
	for k in 7:
		var x := (-9.0 + k * 2.6) * s
		var hang := (k * 5 % 3) * s
		_px(a, root, look, x, -23.0 * s, 2.0 * s, maxf(1.0, s), MOSS if k % 2 else MOSS.lightened(0.15))
		_px(a, root, look, x + s * 0.5, -22.0 * s, maxf(1.0, s * 0.6), hang, MOSS.darkened(0.2))
	_px(a, root, look, -2.0 * s, -28.0 * s, 4.0 * s, maxf(1.0, s), MOSS)


static func _runes(a: EventArt.Art, root: Vector2, look: float, s: float, wake: float) -> void:
	var col := Color(RUNE, 0.25 + 0.55 * wake)
	var u := maxf(1.0, roundf(s * 0.7))
	_px(a, root, look, -4.5 * s, -18.0 * s, u, 5.0 * s, col)
	_px(a, root, look, -3.5 * s, -17.0 * s, u, u, col)
	_px(a, root, look, -2.5 * s, -16.0 * s, u, u, col)
	_px(a, root, look, 0.0, -18.0 * s, u, u, col)
	_px(a, root, look, -1.0 * s, -17.0 * s, u, 3.0 * s, col)
	_px(a, root, look, 1.0 * s, -17.0 * s, u, 3.0 * s, col)
	_px(a, root, look, 0.0, -14.0 * s, u, u, col)
	_px(a, root, look, 3.5 * s, -18.0 * s, u, 5.0 * s, col)
	_px(a, root, look, 2.5 * s, -18.0 * s, u, u, col)
	_px(a, root, look, 4.5 * s, -15.0 * s, u, u, col)


static func _at(root: Vector2, look: float, x: float, y: float) -> Vector2:
	return root + Vector2(x * look, y)


static func _px(a: EventArt.Art, root: Vector2, look: float, x: float, y: float, w: float, h: float, col: Color) -> void:
	var left := root.x + (x if look > 0.0 else -x - w)
	a.rect(left, root.y + y, w, h, col)


static func _box(a: EventArt.Art, root: Vector2, look: float, x: float, y: float, w: float, h: float, col: Color) -> void:
	var left := root.x + (x if look > 0.0 else -x - w)
	var top := root.y + y
	a.rect(left - 1, top - 1, w + 2, h + 2, LINE)
	a.rect(left, top, w, h, col)
	var lit := maxf(1.0, roundf(w * 0.25))
	a.rect(left, top, w, 1, col.lightened(0.22))
	a.rect(left + (0.0 if look > 0.0 else w - lit), top + 1, lit, h - 1, col.lightened(0.1))
	a.rect(left + (w - lit if look > 0.0 else 0.0), top + 1, lit, h - 1, col.darkened(0.22))
	a.rect(left, top + h - 1, w, 1, col.darkened(0.35))
	if w >= 6.0 and h >= 6.0:
		var cx := left + floorf(w * 0.55)
		a.rect(cx, top + 2, 1, floorf(h * 0.3), col.darkened(0.4))
		a.rect(cx - 1, top + 2 + floorf(h * 0.3), 1, floorf(h * 0.2), col.darkened(0.4))


static func scene(a: EventArt.Art, t: float, season: int) -> void:
	if t < CUT:
		_rise(a, t)
	else:
		_march(a, t - CUT, t, season)
	EraKit.cut(a, t, CUT)
	EraKit.vignette(a)


static func _peak(a: EventArt.Art, c: float, top: float, base: float, half: float, col: Color, snow: bool) -> void:
	for x in range(int(c - half), int(c + half) + 1):
		var f := 1.0 - absf(x - c) / half
		var y := base - (base - top) * f - (sin(x * 0.7) * 1.2 if f < 0.9 else 0.0)
		a.rect(x, y, 1, H - y, col if x < c else col.darkened(0.2))
		if snow and f > 0.72:
			a.rect(x, y, 1, 2 + (x * 3) % 3, Color("e8eef6") if x < c else Color("b8c4d8"))


static func _rise(a: EventArt.Art, t: float) -> void:
	CutsceneArt.sky(a, DUSK, 0, 70)
	CutsceneArt.stars(a, t, 20, 26)
	EraKit.sun(a, Vector2(124, 50), 9.0, Color("ffb070"))
	EraKit.clouds(a, t * 0.5, 14, Color("6a3a5a"))
	_peak(a, 30, 34, 70, 40, Color("3a2e44"), true)
	_peak(a, 140, 30, 70, 38, Color("3a2e44"), true)
	var crack := CutsceneArt.smooth((t - 0.4) / 0.8)
	var rise := CutsceneArt.smooth((t - 1.0) / 2.0)
	var shake := Vector2(sin(t * 50.0), cos(t * 37.0)) * (1.0 - rise) * crack * 1.2
	_peak(a, 80 + shake.x, 18 + rise * 26.0, 72, 46, Color("5a4e5a"), rise < 0.5)
	if crack > 0.0 and rise < 0.95:
		var y := 40.0
		for k in 10:
			var nx := 80.0 + sin(k * 2.3) * 3.0 + shake.x
			a.rect(nx, y, 1, 3, Color(RUNE, crack))
			y += 3.0
		EraKit.glow(a, Vector2(80, 52), 14.0 * crack, Color(RUNE, 0.25 * (1.0 - rise)))
	if rise > 0.0:
		var feet := Vector2(80, 112.0 - rise * 36.0) + shake
		golem(a, feet, 1.9, 0.0, 1.0, CutsceneArt.smooth((t - 2.2) / 0.8))
	for k in 16:
		var ph := fmod(t * 0.9 + k * 0.137, 1.0)
		if rise > 0.05 and rise < 0.98:
			var v := Vector2(cos(k * 2.1) * 30.0, -24.0 - (k % 4) * 6.0)
			var p := Vector2(80, 52) + v * ph + Vector2(0, 40.0 * ph * ph)
			a.rect(p.x, p.y, 2 - k % 2, 2 - k % 2, Color("5a4e5a").lightened(0.1 * (k % 3)))
	a.rect(0, 74, W, 16, Color("241c2a"))
	a.rect(0, 74, W, 1, Color("3a2e3a"))
	for k in 5:
		EraKit.smoke(a, Vector2(56 + k * 12, 76), t * 1.6 + k, Color(0.5, 0.42, 0.48))
	for x in range(0, W, 3):
		a.rect(x, 75 + (x * 7) % 5, 2, 1, Color("3a2e3a"))


static func _march(a: EventArt.Art, u: float, t: float, season: int) -> void:
	var stride := u * 1.6
	var quake := roundf(absf(sin(stride * PI)) * 1.0)
	CutsceneArt.sky(a, DUSK, 0, 56)
	EraKit.sun(a, Vector2(40, 40), 8.0, Color("ffb070"))
	CutsceneArt.ridge(a, 44, 8.0, 0.05, 0.0, Color("4a3a4a"))
	var green: Array = EraKit.season_cols(season)
	EraKit.hills(a, 54, 4.0, 0.06, 10.0, Color(green[0]).darkened(0.45))
	EraKit.ground(a, 62 + int(quake), [Color(green[0]).darkened(0.2), green[1], green[2]])
	var style: Dictionary = Palette.CITY[season]
	var hit := CutsceneArt.smooth((u - 2.2) / 0.3)
	for k in 4:
		var x := 104 + k * 14
		var base := 66.0 + quake + (k % 2)
		if k == 0 and hit > 0.0:
			EraKit.rocks(a, Vector2(x, base), 3.0, style["wall"][0].darkened(0.3))
			EraKit.smoke(a, Vector2(x, base - 4), t * 1.5, Color(0.6, 0.55, 0.5))
			continue
		EraProps.house(a, Vector2(x, base), Vector2(10, 8 + k % 2 * 2), style["wall"][0], style["roof"])
	EraKit.flag(a, Vector2(150, 40 + quake), Palette.PEOPLE[season], t)
	golem(a, Vector2(-30 + u * 10.0, 64 + quake), 1.1, stride + 0.5, 1.0, 1.0, STONE.darkened(0.35))
	var front := Vector2(minf(78.0, 8.0 + u * 22.0), 78 + quake)
	golem(a, front, 1.7, stride, 1.0, 1.0)
	if hit > 0.0 and hit < 1.0:
		a.rect(0, 0, W, H, Color(1, 0.9, 0.7, 0.3 * (1.0 - hit)))
	if u > 2.2:
		EraKit.sparks(a, Vector2(104, 62), t, 16, Color("ffd08a"))
	for k in 5:
		var arrow := fmod(u * 1.2 + k * 0.2, 1.0)
		var p := Vector2(128 - arrow * 40.0, 60 - sin(arrow * PI) * 14.0)
		a.rect(p.x, p.y, 3, 1, LINE)
	for k in 4:
		EraKit.person(a, Vector2(122 + k * 6, 76 + quake), Palette.PEOPLE[season].darkened(0.2), t + k, false)
		a.rect(122 + k * 6 - 1, 66 + quake, 1, 8, Palette.ART["bark"])
	for k in 3:
		var run := fmod(u * 12.0 + k * 9.0, 40.0)
		EraKit.person(a, Vector2(124 + run, 84), Palette.PEOPLE[season].lightened(0.1), t * 2.0 + k, true)
	if absf(sin(stride * PI)) < 0.25:
		for k in 6:
			a.rect(front.x - 16 + k * 6, front.y - 1 - (k % 2), 3, 1, Color(0.8, 0.75, 0.65, 0.6))
	EraKit.grass(a, H, t, Color(green[0]).darkened(0.6))
