@tool
class_name AnnalsArt
extends RefCounted

const W := 160
const H := 90


static func paint(a: EventArt.Art, e: Dictionary, t: float) -> void:
	var s := clampi(int(e.get("s", 0)), 0, 3)
	var era := clampi(int(e.get("e", 0)), 0, 9)
	var id := String(e.get("id", ""))
	match String(e.get("k", "")):
		"dawn":
			CutsceneScenes.dawn(a, 5.0 + fmod(t, 3.0), s)
		"era":
			CutsceneEra.scene(a, t, s, clampi(int(id) if id.is_valid_int() else era, 0, 9))
		"wonder":
			CutsceneWonder.draw(a, 5.0 + fmod(t, 3.0), s, id)
		"war":
			CutsceneScenes.war(a, 4.5 + fmod(t, 2.5), s)
		"fall":
			CutsceneScenes.fall(a, 3.0 + fmod(t, 4.0), s)
		"omen":
			CutsceneOmens.draw(a, 4.0 + fmod(t, 3.0), 0, id if id != "" else "aurora")
		"crusher":
			CutsceneCrusher.strike(a, 5.0 + fmod(t, 3.0), false, Palette.PEOPLE[s])
		"law":
			hall(a, t)
		"ruler":
			throne(a, t, e)
		"sea":
			sea(a, t, s, era)
		_:
			CutsceneEra.scene(a, t, s, era)
			EraKit.confetti(a, t, 24)
			EraKit.firework(a, Vector2(40, 24), t, Palette.GOLD)
			EraKit.firework(a, Vector2(120, 20), t + 0.7, Palette.PEOPLE[s])
	EraKit.vignette(a)


static func hall(a: EventArt.Art, t: float) -> void:
	var stone: Color = Palette.CITY_COMMON["stone_light"]
	for y in H:
		a.rect(0, y, W, 1, stone.darkened(0.5).lerp(stone.darkened(0.25), float(y) / H))
	EraKit.rays(a, Vector2(80, -4), 5, 80.0, Color(1.0, 0.95, 0.8))
	for k in 6:
		var x := 8 + k * 28
		a.rect(x - 1, 8, 10, 62, EraKit.LINE)
		a.rect(x, 8, 8, 62, stone)
		a.rect(x + 5, 8, 3, 62, stone.darkened(0.2))
		a.rect(x - 2, 6, 12, 3, stone.lightened(0.1))
	for s in 4:
		var bx := 22 + s * 36
		for k in 8:
			a.rect(bx + k, 12 + roundi(sin(t * 2.0 + k * 0.7 + s)), 1, 14, Palette.PEOPLE[s] if k < 7 else Palette.PEOPLE[s].darkened(0.3))
		a.rect(bx + 2, 17, 4, 4, Palette.GOLD)
	a.rect(30, 58, 100, 8, Palette.ART["wood"])
	a.rect(30, 58, 100, 1, Palette.ART["wood_light"])
	a.disc(Vector2(80, 54), 4, Palette.GOLD)
	for s in 4:
		EraKit.figure(a, Vector2(38 + s * 28, 86), Palette.PEOPLE[s].darkened(0.2), 2.0, Vector2(0.3, 1.8 if (int(t) + s) % 3 == 0 else 0.3))


static func throne(a: EventArt.Art, t: float, e: Dictionary) -> void:
	var s := clampi(int(e.get("s", 0)), 0, 3)
	var deep: Color = Palette.DEEP_SEASON[s]
	for y in H:
		a.rect(0, y, W, 1, deep.darkened(0.4).lerp(deep, float(y) / H))
	EraKit.rays(a, Vector2(80, -6), 6, 90.0, Color(1.0, 0.9, 0.6))
	for k in 2:
		var cx := 34 + k * 92
		a.rect(cx, 40, 1, 40, Palette.GOLD.darkened(0.4))
		CutsceneScenes.dawn_fire(a, Vector2(cx, 40), t + k)
		EraKit.glow(a, Vector2(cx, 36), 10.0, Color(1.0, 0.7, 0.3))
	var face := {"face": hash(String(e.get("id", "")) + str(e.get("d", 0))), "age": 32}
	a.rect(54, 10, 52, 64, Palette.GOLD.darkened(0.3))
	PortraitArt.draw(EventArt.Art.new(a.ci, a.o + Vector2(56, 12) * a.px, a.px * 2.0), Vector2.ZERO, face, s, int(e.get("e", 0)))


static func sea(a: EventArt.Art, t: float, s: int, era: int) -> void:
	CutsceneArt.sky(a, Palette.ART["dusk"], 0, 50)
	EraKit.sun(a, Vector2(120, 40), 8.0, Color("ffb070"))
	EraKit.clouds(a, t, 14, Color("f0a07a"))
	for y in range(50, H):
		var f := float(y - 50) / (H - 50)
		a.rect(0, y, W, 1, Color("2a4a7a").lerp(Color("0e1e40"), f))
	for k in 40:
		var y := 52 + (k * 7) % 36
		var x := fmod(k * 37.0 + t * (6.0 + k % 4), W + 20.0) - 10.0
		a.rect(x, y, 3 + k % 4, 1, Color(1.0, 0.8, 0.6, 0.35))
	for k in 6:
		a.rect(118 - k % 3, 52 + k * 3, 5 + k, 1, Color(1.0, 0.8, 0.5, 0.5 - k * 0.06))
	for k in 3:
		var x := fmod(30.0 + k * 50.0 + t * 4.0, W + 40.0) - 20.0
		var y := 62.0 + k * 7.0 + sin(t * 2.0 + k) * 1.0
		_ship(a, Vector2(x, y), Palette.PEOPLE[s], era, 1.0 + k * 0.3)


static func _ship(a: EventArt.Art, at: Vector2, col: Color, era: int, size: float) -> void:
	var l := 12.0 * size
	a.rect(at.x - l * 0.5 - 1, at.y - 1, l + 2, 4 * size, EraKit.LINE)
	a.rect(at.x - l * 0.5, at.y, l, 3 * size, Color("5a3a22") if era < 2 else Color("3a3a48"))
	a.rect(at.x - l * 0.5, at.y, l, 1, Palette.ART["wood_light"])
	if era < 2:
		a.rect(at.x, at.y - 12 * size, 1, 12 * size, Palette.ART["bark"])
		a.rect(at.x - 5 * size, at.y - 11 * size, 10 * size, 8 * size, Color("f4eedc"))
		a.rect(at.x - 5 * size, at.y - 11 * size, 10 * size, 1, Color.WHITE)
		a.rect(at.x, at.y - 14 * size, 4 * size, 2 * size, col)
	else:
		a.rect(at.x - 4 * size, at.y - 5 * size, 8 * size, 5 * size, Color("d8d8d8"))
		a.rect(at.x - 2 * size, at.y - 9 * size, 3 * size, 4 * size, col.darkened(0.2))
	a.rect(at.x - l * 0.5 - 2, at.y + 3 * size, l + 4, 1, Color(1, 1, 1, 0.5))
