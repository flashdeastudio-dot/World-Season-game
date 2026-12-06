@tool
class_name CutsceneEra
extends RefCounted

const W := 160
const H := 90
const SHOT := 4.5
const LINES := [
	["У костров рождаются первые песни.", "Племена учатся жить вместе."],
	["Поднимаются каменные стены и башни.", "Начинается эпоха Королевств."],
	["Дымят трубы, по рельсам бежит поезд.", "Мир вступает в эпоху Индустрии."],
	["Над крышами гудят первые самолёты.", "Небо стало дорогой: эпоха Авиации."],
	["Огненный столб уносит ракету ввысь.", "Начинается эпоха Космоса."],
	["Над планетой собирают станцию.", "Орбита теперь наш дом."],
	["На пыльной равнине загорелись огни базы.", "Луна стала новой землёй."],
	["Под красным небом встают купола.", "Марс ждёт первых садов."],
	["Корабли уходят к чужим звёздам.", "Галактика открыта: начинается её эпоха."],
	["Время и материя подчиняются народу.", "Наступает Вечность."],
]


static func title(era: int) -> String:
	return "ЭПОХА " + String(People.ERA_GEN[clampi(era, 0, 9)]).to_upper()


static func draw(a: EventArt.Art, t: float, season: int, era: int) -> void:
	if t < SHOT:
		scene(a, t, season, era)
		EraKit.vignette(a)
		_title(a, t, era)
	else:
		CutsceneEraClose.draw(a, t - SHOT, season, era)
		EraKit.vignette(a)
	EraKit.cut(a, t, SHOT)


static func scene(a: EventArt.Art, t: float, season: int, era: int) -> void:
	var col: Color = Palette.PEOPLE[season]
	match clampi(era, 0, 9):
		0:
			_tribes(a, t, season, col)
		1:
			_kingdom(a, t, season, col)
		2:
			CutsceneEraMid.industry(a, t, col)
		3:
			CutsceneEraMid.aviation(a, t, season, col)
		4:
			CutsceneEraMid.launch(a, t, col)
		5:
			CutsceneEraFar.orbit(a, t, col)
		6:
			CutsceneEraFar.moon(a, t, col)
		7:
			CutsceneEraFar.mars(a, t, col)
		8:
			CutsceneEraFar.galaxy(a, t, col)
		9:
			CutsceneEraFar.eternity(a, t, col)


static func _title(a: EventArt.Art, t: float, era: int) -> void:
	var show := CutsceneArt.smooth((t - 0.8) / 0.8) * (1.0 - CutsceneArt.smooth((t - 3.3) / 0.6))
	if show <= 0.0:
		return
	var text := title(era)
	var w := PixelFont.width(text, 1)
	var x := (W - w) / 2
	var tint: Color = Palette.ERA[clampi(era, 0, 9)]
	a.rect(x - 7, 9, w + 13, 13, Color(0, 0, 0, 0.65 * show))
	a.rect(x - 7, 9, (w + 13) * show, 1, tint)
	a.rect(x - 7, 21, (w + 13) * show, 1, tint)
	a.rect(x - 7, 10, 1, 11, Color(tint, show))
	a.rect(x + w + 5, 10, 1, 11, Color(tint, show))
	for k in 2:
		a.rect(x - 10 + k * (w + 19), 14, 2, 2, Color(tint.lightened(0.3), show))
	if show > 0.5:
		PixelFont.write(a, text, Vector2i(x + 1, 13), 1, Color(0, 0, 0, 0.7))
		PixelFont.write(a, text, Vector2i(x, 12), 1, tint.lightened(0.35))


static func _night(cols: Array) -> Array:
	return [Color(cols[0]).darkened(0.55), Color(cols[1]).darkened(0.5), Color(cols[2]).darkened(0.4)]


static func _tribes(a: EventArt.Art, t: float, season: int, col: Color) -> void:
	CutsceneArt.sky(a, Palette.ART["night"], 0, 60)
	for k in 60:
		var p := Vector2(fmod(k * 13.7, W), 4 + k * 0.6 + sin(k) * 4.0)
		a.rect(p.x, p.y, 1, 1, Color(0.8, 0.8, 1.0, 0.18))
	CutsceneArt.stars(a, t, 46, 46)
	EraKit.sphere(a, Vector2(130, 18), 6, [Color("fffbe8"), Color("e8e2c8"), Color("9a96a8")])
	a.rect(128, 17, 2, 1, Color("c8c2a8"))
	a.rect(132, 20, 1, 1, Color("c8c2a8"))
	EraKit.glow(a, Vector2(130, 18), 16.0, Color(0.9, 0.9, 1.0))
	EraKit.hills(a, 40, 9.0, 0.03, EraKit.pan(t, 0.1), Color("1c2242"))
	EraKit.hills(a, 50, 6.0, 0.05, EraKit.pan(t, 0.3), Color("141a30"))
	for k in 16:
		var x := fmod(k * 11.0 - EraKit.pan(t, 0.3), W + 10.0) - 5.0
		EraKit.pine(a, Vector2(x, 54 - (k % 3)), 6.0 + k % 4, Color("0e1a22"))
	EraKit.reflect(a, 56, 6, t, Color("142240"))
	for k in 5:
		a.rect(126 - k % 2, 57 + k, 5 - k % 3, 1, Color(1, 1, 0.85, 0.4 - k * 0.06))
	var grass := _night(EraKit.season_cols(season))
	EraKit.ground(a, 62, grass)
	EraKit.glow(a, Vector2(80, 70), 40.0 + sin(t * 9.0) * 2.0, Color(1.0, 0.55, 0.2))
	EraProps.tent(a, Vector2(24, 70), 16.0, Color("8a6040"))
	EraProps.tent(a, Vector2(48, 66), 12.0, Color("9a7048"))
	EraProps.tent(a, Vector2(126, 68), 15.0, Color("7a5034"))
	EraProps.hut(a, Vector2(146, 74), 6.0, Color("8a7a3a"))
	_totem(a, Vector2(104, 70), col)
	for k in 3:
		a.rect(58 + k * 4, 60, 1, 8, Palette.ART["bark"])
	a.rect(57, 61, 10, 1, Palette.ART["bark"])
	for k in 3:
		a.rect(58 + k * 3, 62, 2, 3, Color("c8a878"))
	var fire := Vector2(80, 72)
	EraKit.smoke(a, fire + Vector2(0, -10), t, Color(0.35, 0.32, 0.36))
	for k in 5:
		a.rect(fire.x - 4 + k * 2, fire.y + 1, 2, 1, Palette.ROCK[0])
	CutsceneScenes.dawn_fire(a, fire, t)
	EraKit.sparks(a, fire + Vector2(0, -6), t * 0.5, 14, Color(1.0, 0.7, 0.3))
	for k in 6:
		var ang := k * TAU / 6.0 + t * 0.4
		var at := fire + Vector2(cos(ang) * 15.0, sin(ang) * 4.0 + 4.0)
		EraKit.person(a, at, col.darkened(0.2 + 0.1 * (k % 2)), t * 1.6 + k, true)
	_drummer(a, Vector2(62, 76), t, col)
	a.rect(92, 76, 6, 2, Color("6a5a48"))
	a.rect(97, 75, 2, 2, Color("6a5a48"))
	a.rect(98, 75, 1, 1, EraKit.LINE)
	for k in 6:
		if sin(t * 3.0 + k * 1.7) > 0.3:
			a.rect(fmod(k * 29.0 + t * 3.0, W), 64 + (k * 7) % 12, 1, 1, Color(1.0, 1.0, 0.5, 0.9))
	var shoot := fmod(t * 0.4, 1.0)
	if shoot < 0.3:
		a.line(Vector2(30 + shoot * 200.0, 6 + shoot * 40.0), Vector2(22 + shoot * 200.0, 2 + shoot * 40.0), Color(1, 1, 1, 0.8), 1.0)
	EraKit.rocks(a, Vector2(8, 80), 4.0, Color("2a2a34"))
	EraKit.pine(a, Vector2(154, 82), 24.0, Color("08100e"))
	EraKit.grass(a, H, t, Color("0a1408"))


static func _totem(a: EventArt.Art, at: Vector2, col: Color) -> void:
	EraKit.shadow(a, at, 6.0)
	var faces := [col, Color("c8642a"), Color("3a8a6a"), Palette.GOLD.darkened(0.2)]
	for k in 4:
		var y := at.y - 5 - k * 5
		a.rect(at.x - 3, y, 6, 5, EraKit.LINE)
		a.rect(at.x - 2, y, 4, 5, Color(faces[k]).darkened(0.25))
		a.rect(at.x - 2, y + 1, 1, 1, Color.WHITE)
		a.rect(at.x + 1, y + 1, 1, 1, Color.WHITE)
		a.rect(at.x - 1, y + 3, 2, 1, EraKit.LINE)
	a.rect(at.x - 6, at.y - 21, 12, 2, Color(faces[0]).darkened(0.1))
	a.rect(at.x - 6, at.y - 21, 12, 1, Color(faces[0]).lightened(0.2))


static func _drummer(a: EventArt.Art, at: Vector2, t: float, col: Color) -> void:
	EraKit.shadow(a, at, 7.0)
	a.rect(at.x - 1, at.y - 4, 3, 3, col.darkened(0.3))
	a.rect(at.x - 1, at.y - 6, 3, 2, EraKit.SKIN)
	a.rect(at.x - 1, at.y - 7, 3, 1, Palette.ART["bark"])
	a.rect(at.x + 2, at.y - 3, 4, 3, Palette.ART["wood"])
	a.rect(at.x + 2, at.y - 3, 4, 1, Color("e8d8b8"))
	var hit := int(t * 6.0) % 2
	a.rect(at.x + 2, at.y - 5 + hit, 1, 2, EraKit.SKIN)


static func _kingdom(a: EventArt.Art, t: float, season: int, col: Color) -> void:
	CutsceneArt.sky(a, Palette.ART["day"], 0, 56)
	EraKit.sun(a, Vector2(134, 20), 6.0, Color("fff2c0"))
	EraKit.clouds(a, t, 22, Color("f4f6ff"))
	CutsceneArt.ridge(a, 40, 14.0, 0.035, EraKit.pan(t, 0.1), Color("8a94b0"))
	var green: Color = EraKit.season_cols(season)[0]
	EraKit.hills(a, 52, 9.0, 0.05, EraKit.pan(t, 0.25), green.darkened(0.15))
	EraKit.ground(a, 62, EraKit.season_cols(season))
	for k in 8:
		EraKit.tree(a, Vector2(fmod(k * 21.0 + 6.0 - EraKit.pan(t, 0.25), W + 12.0) - 6.0, 56 - (k % 2) * 2), 5.0 + k % 3, green.lightened(0.1))
	_castle(a, t, col)
	for y in range(62, H):
		var half := 3.0 + (y - 62) * 0.9
		var cx := 80.0 + sin((y - 62) * 0.15) * 6.0
		a.rect(cx - half, y, half * 2.0, 1, Palette.CITY_COMMON["road"][0])
		if y % 2 == 0:
			a.rect(cx - half + (y * 7) % int(half * 2.0 + 1.0), y, 2, 1, Palette.CITY_COMMON["road"][0].darkened(0.15))
	var walls: Array = Palette.CITY[season]["wall"]
	var top: Color = Palette.CITY[season]["roof"]
	for k in 3:
		EraProps.house(a, Vector2(14 + k * 18, 70 + k % 2 * 2), Vector2(10, 7), walls[k % 3], top)
		EraProps.house(a, Vector2(112 + k * 16, 70 + (k + 1) % 2 * 2), Vector2(9, 7), walls[(k + 1) % 3], top.darkened(0.1))
	EraProps.windmill(a, Vector2(148, 60), t)
	EraProps.stall(a, Vector2(58, 76), col, t)
	EraProps.stall(a, Vector2(104, 76), Palette.DANGER, t + 1.0)
	var cx := fmod(t * 7.0, 60.0)
	EraProps.cart(a, Vector2(66 + cx * 0.3, 84 - cx * 0.3), t, Color("c8a050"))
	for k in 5:
		EraKit.person(a, Vector2(fmod(20.0 + k * 31.0 + t * 6.0, W), 79 + k % 2), col if k % 2 == 0 else Color("8a7a6a"), t + k, true)
	EraKit.birds(a, t, Vector2(0, 12), 5)
	for x in range(2, W, 12):
		a.rect(x, 82, 1, 6, Palette.ART["wood"])
	a.rect(0, 83, 48, 1, Palette.ART["wood_light"])
	a.rect(112, 83, 48, 1, Palette.ART["wood_light"])
	EraKit.grass(a, H, t, green.darkened(0.35))


static func _castle(a: EventArt.Art, t: float, col: Color) -> void:
	var stone: Color = Palette.CITY_COMMON["stone_light"]
	EraKit.shadow(a, Vector2(80, 60), 80.0)
	a.rect(47, 38, 66, 22, EraKit.LINE)
	a.rect(48, 39, 64, 21, stone.darkened(0.05))
	EraKit.bricks(a, Rect2(48, 39, 64, 21), stone.darkened(0.05))
	for x in range(48, 112, 4):
		a.rect(x - 1, 35, 4, 4, EraKit.LINE)
		a.rect(x, 36, 2, 3, stone)
	EraKit.tower(a, 68, 38, 24, 16, stone)
	EraProps.roof(a, Vector2(80, 10), 13.0, 12, col.darkened(0.25))
	EraKit.flag(a, Vector2(80, -2), col, t)
	for tx: int in [38, 108]:
		EraKit.tower(a, tx, 60, 14, 34, stone.darkened(0.08))
		EraProps.roof(a, Vector2(tx + 7, 17), 9.0, 9, col.darkened(0.3))
		EraKit.flag(a, Vector2(tx + 7, 6), col, t + tx)
	a.rect(72, 46, 16, 14, EraKit.LINE)
	a.disc(Vector2(80, 46), 8, EraKit.LINE)
	a.rect(73, 47, 14, 13, Color("1a1416"))
	a.disc(Vector2(80, 47), 7, Color("1a1416"))
	var gate := minf(1.0, t / 3.0) * 10.0
	for x in range(74, 87, 3):
		a.rect(x, 41, 1, 19 - gate, Palette.SPACE["steel"][0])
	for y in range(44, int(60 - gate), 3):
		a.rect(73, y, 14, 1, Palette.SPACE["steel"][0])
	for k in 2:
		var gx := 68 + k * 24
		EraKit.person(a, Vector2(gx, 62), Palette.SPACE["steel"][2], t, false)
		a.rect(gx + 2, 50, 1, 12, Palette.ART["bark"])
		a.rect(gx + 2, 49, 1, 1, Palette.SPACE["steel"][3])
