@tool
class_name CutsceneIntro
extends RefCounted

const W := 160
const H := 90
const SHOT := 5.5
const CENTER := Vector2(80, 42)
const NIGHT := [Color("07061a"), Color("150f38"), Color("2a1a58")]
const DUSK := [Color("1a1240"), Color("5a2a6a"), Color("c8606a")]
const VOID_COL := Color("a65cff")
const LAND := [
	[Color("2f6a2a"), Color("4f9a3a"), Color("7fc45a")],
	[Color("c8a060"), Color("e0bc7a"), Color("f4d89a")],
	[Color("8a8a3a"), Color("b0a44a"), Color("d8c86a")],
	[Color("a8c4dc"), Color("dceaf7"), Color("ffffff")],
]
const LINES := [
	"Мир был молод. Леса, пустыни, степи и льды жили сами по себе, без людей.",
	"Потом пришли первые люди. Они бродили, охотились и однажды зажгли огонь.",
	"Огонь собрал их вместе. Так родились четыре племени, и каждое нашло свою землю.",
	"А в глубине мира уже тлело Безвременье. Здесь начинается летопись: выбери место для первого города.",
]


static func draw(a: EventArt.Art, t: float) -> void:
	var shot := int(t / SHOT)
	var u := t - shot * SHOT
	match shot:
		0:
			_wild(a, u, t)
		1:
			_first_fire(a, u, t)
		2:
			_tribes(a, u, t)
		_:
			panorama(a, t, u, 76.0)
	var fade := 1.0 - CutsceneArt.smooth(u / 0.7)
	if shot > 0 and fade > 0.01:
		a.rect(0, 0, W, H, Color(0, 0, 0, fade))
	elif shot == 0:
		a.rect(0, 0, W, H, Color(0, 0, 0, 1.0 - CutsceneArt.smooth(u / 1.5)))


static func _wild(a: EventArt.Art, u: float, t: float) -> void:
	var dawn := CutsceneArt.smooth(u / 4.0)
	CutsceneArt.sky(a, DUSK, 0, 50)
	CutsceneArt.stars(a, t, int(30.0 * (1.0 - dawn)), 30)
	EraKit.glow(a, Vector2(80, 50 - dawn * 22.0), 30.0, Color(1.0, 0.7, 0.4, 0.18 * dawn))
	EraKit.sun(a, Vector2(80, 52 - dawn * 22.0), 7.0, Palette.GOLD.lightened(0.2))
	CutsceneArt.ridge(a, 44, 5.0, 0.05, 1.0, Color("2a2040").lerp(Color("4a3a5a"), dawn))
	_ground(a, 50, 1.0, 0.35 * (1.0 - dawn))
	_flora(a, 50, t, 1.0, 0.35 * (1.0 - dawn))
	for k in 5:
		var ph := fmod(t * 0.12 + k * 0.21, 1.0)
		var at := Vector2(ph * 190.0 - 20.0, 14.0 + k * 3.0 + sin(t * 2.0 + k) * 2.0)
		var flap := int(t * 6.0 + k) % 2 == 0
		a.rect(at.x, at.y, 1, 1, Color("2a2a3a"))
		a.rect(at.x - 1, at.y + (-1 if flap else 1), 1, 1, Color("2a2a3a"))
		a.rect(at.x + 1, at.y + (-1 if flap else 1), 1, 1, Color("2a2a3a"))


static func _first_fire(a: EventArt.Art, u: float, t: float) -> void:
	CutsceneArt.sky(a, NIGHT, 0, 50)
	CutsceneArt.stars(a, t, 50, 44)
	CutsceneArt.ridge(a, 46, 6.0, 0.06, 0.0, Color("1a1630"))
	var lit := CutsceneArt.smooth((u - 2.4) / 1.2)
	_ground(a, 50, 1.0, 0.6 - lit * 0.25)
	_flora(a, 50, t, 1.0, 0.6 - lit * 0.25)
	var fire := Vector2(80, 74)
	if lit > 0.0:
		EraKit.glow(a, fire, 10.0 + lit * 26.0, Color(1.0, 0.6, 0.2, 0.45 * lit))
		_fire(a, fire, t)
	elif u > 1.6:
		for k in 4:
			var sp := fmod(t * 5.0 + k * 0.37, 1.0)
			a.rect(fire.x - 2 + k + sp * 3.0, fire.y - sp * 5.0, 1, 1, Color(1.0, 0.8, 0.4, 1.0 - sp))
	a.rect(fire.x - 3, fire.y, 7, 2, Palette.ART["bark"])
	for k in 5:
		var side := -1.0 if k % 2 == 0 else 1.0
		var goal := fire + Vector2(side * (10.0 + k * 5.0), 4.0)
		var from := goal + Vector2(side * 70.0, 0.0)
		var walk := CutsceneArt.smooth(u / (1.8 + k * 0.2))
		var at := from.lerp(goal, walk)
		EraKit.person(a, at, Color("6a4a3a").lerp(Color("c8885a"), lit), t + k, walk < 1.0)


static func _tribes(a: EventArt.Art, u: float, t: float) -> void:
	CutsceneArt.sky(a, DUSK, 0, 50)
	CutsceneArt.stars(a, t, 20, 26)
	EraKit.sun(a, Vector2(130, 20), 6.0, Palette.GOLD)
	_ground(a, 50, 1.0, 0.15)
	_flora(a, 50, t, 1.0, 0.15)
	for s in 4:
		var x := 18 + s * 41
		var grow := CutsceneArt.smooth((u - 0.4 - s * 0.6) / 1.2)
		var home := Vector2(x - 9, 78.0)
		if grow > 0.0:
			if s % 2 == 0:
				EraProps.tent(a, home + Vector2(0, (1.0 - grow) * 8.0), 11.0 * grow, Palette.PEOPLE[s].darkened(0.45))
			else:
				EraProps.hut(a, home + Vector2(0, (1.0 - grow) * 8.0), 5.0 * grow, Palette.PEOPLE[s].darkened(0.4))
		if grow >= 1.0:
			_fire(a, Vector2(x + 4, 82), t + s)
			for k in 4:
				var sp := fmod(t * 0.3 + k * 0.25 + s * 0.1, 1.0)
				a.rect(x + 4 + sin(t + k) * 2.0 + sp * 6.0, 72 - sp * 30.0, 2, 2, Color(0.8, 0.8, 0.85, 0.4 * (1.0 - sp)))
		EraKit.glow(a, Vector2(x, 70), 10.0, Color(Palette.PEOPLE[s], 0.25 * grow))
		for k in 2:
			EraKit.person(a, Vector2(x + k * 8 - 2, 86), Palette.PEOPLE[s].darkened(0.15), t + k + s, grow < 1.0)


static func _ground(a: EventArt.Art, horizon: int, bloom: float, night: float) -> void:
	for x in W:
		var cols: Array = LAND[x / 40]
		var lift := sin(x * 0.21 + x / 40) * 2.0 + (sin(x * 0.07) * 3.0 if x / 40 == 1 else 0.0)
		var top := horizon + lift
		a.rect(x, top, 1, H - top, _tint(cols[0], bloom, night))
		a.rect(x, top, 1, 3, _tint(cols[2], bloom, night))
		a.rect(x, top + 3, 1, 4, _tint(cols[1], bloom, night))
		if (x * 7) % 5 == 0:
			a.rect(x, top + 9 + (x * 3) % 14, 1, 1, _tint(cols[2], bloom, night))


static func _tint(col: Color, bloom: float, night: float) -> Color:
	return Color(0.35, 0.33, 0.38).lerp(col, bloom).darkened(night)


static func _flora(a: EventArt.Art, horizon: int, t: float, bloom: float, night: float) -> void:
	if bloom <= 0.05:
		return
	for k in 6:
		var x := 4 + k * 6
		EraKit.tree(a, Vector2(x, horizon + 4 + (k % 2) * 4), 4.0 + k % 3, Color("3f8a3a").darkened(night))
	for k in 3:
		var x := 46 + k * 11
		var y := horizon + 8 + (k % 2) * 5
		a.rect(x, y - 6, 2, 7, Color("4f9a3a").darkened(night))
		a.rect(x - 2, y - 4, 2, 1, Color("4f9a3a").darkened(night))
		a.rect(x - 2, y - 6, 1, 2, Color("4f9a3a").darkened(night))
		a.rect(x + 2, y - 3, 2, 1, Color("4f9a3a").darkened(night))
		a.rect(x + 3, y - 5, 1, 2, Color("4f9a3a").darkened(night))
	for k in 10:
		var x := 92 + k * 3
		var h := 2.0 + absf(sin(t * 2.0 + k)) * 1.5
		a.rect(x, horizon + 10 - h, 1, h, Color("e0cc6a").darkened(night))
	EraProps.horse(a, Vector2(108, horizon + 12), t, Color("7a4a2a").darkened(night))
	for k in 5:
		EraKit.pine(a, Vector2(126 + k * 7, horizon + 5 + (k % 2) * 4), 5.0 + k % 2, Color("1f4a3a").darkened(night))
		a.rect(126 + k * 7 - 1, horizon + 1 + (k % 2) * 4, 3, 1, Color(1, 1, 1, 0.9 * bloom))


static func _crater(a: EventArt.Art, c: Vector2, t: float, power: float) -> void:
	EraKit.glow(a, c, 16.0 * power + 6.0, Color(VOID_COL, 0.22))
	for y in range(-4, 5):
		var half := floori(sqrt(maxf(0.0, 36.0 - y * y * 2.2)))
		a.rect(c.x - half, c.y + y, half * 2 + 1, 1, Color("140820"))
	var beat := 1.0 + 0.3 * absf(sin(t * 3.0))
	a.disc(c + Vector2(0, -1), 2.5 * beat * power + 1.0, VOID_COL)
	a.disc(c + Vector2(0, -1), 1.2 * beat, VOID_COL.lightened(0.5))
	for k in 6:
		var ang := PI + k * PI / 5.0
		var len := (6.0 + 3.0 * sin(t * 2.0 + k)) * power * 2.0
		a.line(c, c + Vector2.from_angle(ang) * len, Color(VOID_COL, 0.7), 1.0)


static func panorama(a: EventArt.Art, t: float, u: float, foot: float = 86.0) -> void:
	CutsceneArt.sky(a, NIGHT, 0, 50)
	CutsceneArt.stars(a, t, 50, 44)
	for k in 6:
		var y := 8 + k * 2
		for x in range(110, 160):
			a.rect(x, y + sin(x * 0.18 + t * 1.5 + k) * 2.0, 1, 1, Color(0.4, 1.0, 0.7, 0.16 - k * 0.02))
	a.disc(Vector2(28, 14), 5.0, Color("f4efe0"))
	a.disc(Vector2(30, 13), 4.0, NIGHT[1])
	CutsceneArt.ridge(a, 46, 6.0, 0.06, 0.0, Color("1a1630"))
	_ground(a, 50, 1.0, 0.45)
	_flora(a, 50, t, 1.0, 0.45)
	_crater(a, Vector2(80, 58), t, 1.0)
	for s in 4:
		var x := 18 + s * 41
		var home := Vector2(x - 9, foot - 8.0)
		if s % 2 == 0:
			EraProps.tent(a, home, 11.0, Palette.PEOPLE[s].darkened(0.45))
		else:
			EraProps.hut(a, home, 5.0, Palette.PEOPLE[s].darkened(0.4))
		EraKit.glow(a, Vector2(x + 4, foot - 6.0), 13.0, Color(1.0, 0.6, 0.2, 0.5))
		_fire(a, Vector2(x + 4, foot - 4.0), t + s)
		for k in 2:
			EraKit.person(a, Vector2(x + k * 8, foot), Palette.PEOPLE[s].darkened(0.15), t + k + s, false)
	if u > 2.2:
		var f := CutsceneArt.smooth((u - 2.2) / 1.5)
		var name := Global.TITLE.to_upper()
		var w := PixelFont.width(name, 1)
		a.rect((W - w) / 2 - 3, 20, w + 5, 11, Color(0, 0, 0, 0.55 * f))
		PixelFont.write(a, name, Vector2i((W - w) / 2, 22), 1, Color(Palette.GOLD, f))


static func _fire(a: EventArt.Art, at: Vector2, t: float) -> void:
	a.rect(at.x - 3, at.y, 7, 2, Palette.ART["bark"])
	for k in 5:
		var h := 2.0 + absf(sin(t * 9.0 + k * 1.7)) * 4.0
		a.rect(at.x - 2 + k, at.y - h, 1, h, Palette.GOLD if k % 2 == 0 else Color("ff7a2a"))
	a.rect(at.x, at.y - 2, 1, 2, Color.WHITE)
	for k in 3:
		var sp := fmod(t * 0.8 + k * 0.33, 1.0)
		a.rect(at.x + sin(t * 3.0 + k) * 2.0, at.y - 6 - sp * 10.0, 1, 1, Color(1.0, 0.7, 0.3, 1.0 - sp))
