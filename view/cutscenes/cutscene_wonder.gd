@tool
class_name CutsceneWonder
extends RefCounted

const W := 160
const H := 90
const BASE := 70
const BUILD := 4.0
const LINES := {
	"garden": ["Тысячи рук носят землю на террасы.", "Великий сад зацвёл над городом."],
	"circle": ["Камни тянут на катках через всю равнину.", "Каменный круг встал. Солнце входит в его ворота."],
	"wall": ["Стена растёт от холма к холму.", "Великая стена закрыла народ от врагов."],
	"library": ["Каменщики ставят колонну за колонной.", "Библиотека стихий открыла двери мудрецам."],
	"colossus": ["Бронзу льют прямо у гавани.", "Колосс торговли держит огонь над морем."],
	"ark": ["На верфи день и ночь стучат молотки.", "Ковчег готов пережить любую зиму."],
	"observatory": ["Купол собирают из тысячи пластин.", "Небесная обсерватория смотрит в небо."],
	"clock": ["Мастера ставят шестерни величиной с дом.", "Часы мира пошли. Сила стихии копится быстрее."],
	"vault": ["Кристаллы растят в лунном холоде.", "Хранилище времени закрыло свои грани."],
	"lighthouse": ["Башню маяка поднимают над рифами.", "Великий маяк зовёт корабли со всего света."],
	"radio": ["Сталь поднимается к облакам.", "Башня голосов говорит со всем миром."],
	"ring": ["Корабли тянут сегменты кольца на орбиту.", "Орбитальное кольцо опоясало планету."],
	"gate": ["Звёздные кузни куют гигантские сегменты.", "Звёздные врата открыли путь к другим мирам."],
	"temple": ["Весь народ строит дом сам, камень за камнем.", "Дом Вечности засиял над всеми мирами."],
}


static func era_of(id: String) -> int:
	if not Wonders.LIST.has(id):
		return 0
	return int(TechTree.TECHS[Wonders.LIST[id][1]][1])


static func draw(a: EventArt.Art, t: float, season: int, id: String) -> void:
	var col: Color = Palette.PEOPLE[season]
	var era := era_of(id)
	_backdrop(a, t, era, season)
	var f := CutsceneArt.smooth(t / (BUILD - 0.4))
	var top := BASE - f * BASE if t < BUILD else -1.0
	_shape(a, id, top, col, t)
	if t < BUILD:
		_scaffold(a, t, top, era)
	else:
		_glory(a, t - BUILD, col, era, id)
	EraKit.vignette(a)
	EraKit.cut(a, t, BUILD)


static func _backdrop(a: EventArt.Art, t: float, era: int, season: int) -> void:
	if era >= 5:
		CutsceneArt.sky(a, Palette.SPACE["nebula"], 0, H)
		CutsceneArt.stars(a, t, 60, H)
		a.disc(Vector2(80, 200), 132, Color(0.4, 0.7, 1.0, 0.25))
		a.disc(Vector2(80, 202), 128, Palette.ART["earth"][1] if era < 6 else Palette.SPACE["moon"][2])
		return
	CutsceneArt.sky(a, Palette.ART["dusk"] if era >= 2 else Palette.ART["day"], 0, BASE)
	EraKit.sun(a, Vector2(28, 20), 5.0, Color("fff2c0") if era < 2 else Color("ffb070"))
	EraKit.clouds(a, t, 18, Color(1, 1, 1, 0.85))
	EraKit.hills(a, 60, 8.0, 0.05, EraKit.pan(t, 0.3), Palette.ROCK[1].darkened(0.2))
	EraKit.ground(a, BASE, EraKit.season_cols(season))
	EraKit.birds(a, t, Vector2(0, 26), 4)


static func _r(a: EventArt.Art, r: Rect2, col: Color, top: float) -> void:
	if r.end.y <= top:
		return
	var y := maxf(r.position.y, top)
	a.rect(r.position.x, y, r.size.x, r.end.y - y, col)


static func _block(a: EventArt.Art, r: Rect2, col: Color, top: float) -> void:
	_r(a, r.grow(1.0), EraKit.LINE, top)
	_r(a, r, col, top)
	_r(a, Rect2(r.end.x - r.size.x * 0.3, r.position.y, r.size.x * 0.3, r.size.y), col.darkened(0.22), top)
	_r(a, Rect2(r.position.x, r.position.y, r.size.x, 1), col.lightened(0.15), top)


static func _shape(a: EventArt.Art, id: String, top: float, col: Color, t: float) -> void:
	var stone: Color = Palette.CITY_COMMON["stone_light"]
	match id:
		"garden":
			for k in 4:
				_block(a, Rect2(40 + k * 8, BASE - 8 - k * 9, 80 - k * 16, 9), stone.darkened(0.1), top)
				for x in range(42 + k * 8, 118 - k * 8, 4):
					_r(a, Rect2(x, BASE - 10 - k * 9, 3, 3), Palette.TREE["spring"][k % 2], top)
					_r(a, Rect2(x + 1, BASE - 7 - k * 9, 1, 3 + (x % 3)), Palette.TREE["spring"][0], top)
			_r(a, Rect2(79, BASE - 36, 2, 36), Color(0.6, 0.85, 1.0, 0.7), top)
		"circle":
			for k in 7:
				var x := 30 + k * 16
				var y := BASE - 22 + absf(k - 3) * 2
				_block(a, Rect2(x, y, 7, BASE - y), Palette.ROCK[1], top)
				if k % 2 == 0 and k < 6:
					_block(a, Rect2(x, y - 4, 23, 4), Palette.ROCK[2], top)
		"wall":
			for k in 8:
				var y := BASE - 16 - roundi(sin(k * 0.9) * 4.0)
				_block(a, Rect2(k * 20, y, 20, BASE - y), stone.darkened(0.15), top)
				for x in range(k * 20, k * 20 + 20, 4):
					_r(a, Rect2(x, y - 3, 2, 3), stone.darkened(0.15), top)
			for k in 3:
				_block(a, Rect2(14 + k * 56, BASE - 32, 12, 32), stone, top)
		"library":
			_block(a, Rect2(34, BASE - 6, 92, 6), stone, top)
			for k in 6:
				_block(a, Rect2(40 + k * 15, BASE - 34, 6, 28), Color("eee6d4"), top)
			_block(a, Rect2(36, BASE - 40, 88, 6), stone, top)
			for k in 10:
				_r(a, Rect2(40 + k * 4, BASE - 41 - k, 80 - k * 8, 1), stone.lightened(0.05), top)
		"colossus", "temple":
			_statue(a, id, top, col, t)
		"ark":
			_block(a, Rect2(24, BASE - 22, 112, 14), Palette.ART["wood"], top)
			for k in 6:
				_r(a, Rect2(20 + k * 2, BASE - 22 + k * 2, 2, 14 - k * 2), Palette.ART["wood"], top)
				_r(a, Rect2(138 - k * 2, BASE - 22 + k * 2, 2, 14 - k * 2), Palette.ART["wood"], top)
			_block(a, Rect2(56, BASE - 34, 48, 12), Palette.ART["wood_light"], top)
			for k in 5:
				_r(a, Rect2(60 + k * 9, BASE - 30, 4, 3), Palette.CITY_COMMON["lit"], top)
		_:
			_tower(a, id, top, col, t)


static func _statue(a: EventArt.Art, id: String, top: float, _col: Color, t: float) -> void:
	if id == "temple":
		for k in 12:
			_r(a, Rect2(30 + k * 4, BASE - 4 - k * 4, 100 - k * 8, 4), Palette.GOLD.darkened(0.3 - k * 0.02), top)
		if top < 0.0:
			EraKit.glow(a, Vector2(80, BASE - 50), 18.0, Color.WHITE)
			a.rect(78, 0, 4, BASE - 48, Color(1.0, 1.0, 0.85, 0.6))
		return
	_block(a, Rect2(66, BASE - 10, 28, 10), Palette.CITY_COMMON["stone"], top)
	var bronze := Color("b8783a")
	if top > 16.0:
		_block(a, Rect2(70, BASE - 62, 20, 52), bronze, top)
	else:
		EraKit.tone = bronze
		EraKit.figure(a, Vector2(80, BASE - 10), bronze, 3.0, Vector2(0.3, 2.8))
		EraKit.tone = Color(0, 0, 0, 0)
	if top < 0.0:
		var torch := EraKit.hand(Vector2(80, BASE - 10), 3.0, 2.8, 1)
		a.rect(torch.x, torch.y - 4, 2, 5, bronze.darkened(0.3))
		CutsceneScenes.dawn_fire(a, torch + Vector2(1, -4), t)
		EraKit.glow(a, torch + Vector2(1, -6), 14.0, Color(1.0, 0.6, 0.2))
	for x in range(0, W, 3):
		a.rect(x, BASE + 4 + (x * 7) % 3, 2, 1, Color(0.6, 0.85, 1.0, 0.6))


static func _tower(a: EventArt.Art, id: String, top: float, col: Color, t: float) -> void:
	var stone: Color = Palette.CITY_COMMON["stone_light"]
	match id:
		"observatory":
			_block(a, Rect2(60, BASE - 30, 40, 30), stone, top)
			for y in 14:
				var half := sqrt(maxf(0.0, 196.0 - y * y))
				_r(a, Rect2(80 - half, BASE - 30 - y, half * 2.0, 1), Color("c8ccd8").darkened(0.02 * y), top)
			_r(a, Rect2(84, BASE - 44, 3, 14), EraKit.LINE, top)
		"clock":
			_block(a, Rect2(68, BASE - 60, 24, 60), stone.darkened(0.1), top)
			if top < BASE - 50:
				a.disc(Vector2(80, BASE - 46), 8, Color("f4f0d8"))
				a.ring(Vector2(80, BASE - 46), 8.0, EraKit.LINE)
				a.line(Vector2(80, BASE - 46), Vector2(80, BASE - 46) + Vector2.from_angle(t * 2.0) * 6.0, EraKit.LINE, 1.0)
				a.line(Vector2(80, BASE - 46), Vector2(80, BASE - 46) + Vector2.from_angle(t * 0.3) * 4.0, EraKit.LINE, 1.0)
			_r(a, Rect2(66, BASE - 64, 28, 4), col, top)
		"lighthouse":
			for k in 12:
				_r(a, Rect2(70 + k * 0.5, BASE - 5 - k * 5, 20 - k, 5), Color.WHITE if k % 2 == 0 else Palette.DANGER, top)
			if top < 0.0:
				EraKit.glow(a, Vector2(80, BASE - 64), 12.0, Palette.GOLD)
				var ang := t * 1.5
				a.line(Vector2(80, BASE - 64), Vector2(80, BASE - 64) + Vector2(cos(ang) * 90.0, sin(ang) * 10.0), Color(1.0, 0.95, 0.6, 0.4), 4.0)
		"radio":
			for k in 16:
				var half := 14.0 - k * 0.8
				_r(a, Rect2(80 - half, BASE - 4 - k * 4, half * 2.0, 1), Palette.SPACE["steel"][1], top)
				_r(a, Rect2(80 - half, BASE - 4 - k * 4, 1, 4), Palette.SPACE["steel"][1], top)
				_r(a, Rect2(80 + half - 1, BASE - 4 - k * 4, 1, 4), Palette.SPACE["steel"][1], top)
			if top < 0.0:
				a.rect(79, BASE - 68, 2, 2, Palette.DANGER if int(t * 2.0) % 2 == 0 else Palette.GOLD)
				for k in 3:
					a.ring(Vector2(80, BASE - 67), 6.0 + fmod(t * 14.0 + k * 10.0, 30.0), Color(0.6, 0.9, 1.0, 0.4))
		_:
			_space(a, id, top, col, t)


static func _space(a: EventArt.Art, id: String, top: float, col: Color, t: float) -> void:
	var c := Vector2(80, 40)
	var crystal: Color = Palette.SPACE["crystal"]
	match id:
		"vault":
			for k in 6:
				_block(a, Rect2(56 + k * 8, BASE - 16 - (k * 7) % 22, 7, 16 + (k * 7) % 22), crystal.lightened(0.05 * k), top)
			if top < 0.0:
				EraKit.glow(a, Vector2(80, BASE - 22), 20.0, crystal)
		"ring":
			_r(a, Rect2(79, 30, 2, BASE), Palette.SPACE["steel"][2], top)
			if top < 30.0:
				for k in 48:
					var ang := k * TAU / 48.0 + t * 0.1
					var p := c + Vector2(cos(ang) * 64.0, sin(ang) * 10.0)
					a.rect(p.x, p.y, 2, 1, Palette.SPACE["steel"][3] if sin(ang) < 0.0 else Palette.SPACE["steel"][2])
		"gate":
			var built := 1.0 - clampf(top / BASE, 0.0, 1.0)
			for k in roundi(40 * built):
				var ang := k * TAU / 40.0 - PI * 0.5
				var p := c + Vector2(cos(ang), sin(ang)) * 26.0
				a.rect(p.x - 1, p.y - 1, 3, 3, Palette.SPACE["steel"][2] if k % 4 else col)
			if top < 0.0:
				for k in 30:
					var ang := k * 0.7 + t * 2.0
					var r := fmod(k * 0.8 + t * 6.0, 24.0)
					a.rect(c.x + cos(ang) * r, c.y + sin(ang) * r, 1, 1, Color(0.6, 0.8, 1.0, 1.0 - r / 24.0))


static func _scaffold(a: EventArt.Art, t: float, top: float, era: int) -> void:
	var wood: Color = Palette.ART["wood"] if era < 3 else Palette.SPACE["steel"][1]
	var y0 := maxf(top - 6.0, 4.0)
	for x in range(28, 136, 18):
		a.rect(x, y0, 1, BASE - y0, wood)
	for y in range(BASE - 6, int(y0), -10):
		a.rect(28, y, 108, 1, wood)
	a.rect(140, 6, 2, BASE - 6, EraKit.LINE)
	a.rect(100, 6, 44, 2, EraKit.LINE)
	var hook := Vector2(104 + sin(t * 1.2) * 12.0, 8.0 + (0.5 + sin(t * 1.6) * 0.5) * (top - 8.0))
	a.rect(hook.x, 8, 1, hook.y - 8, Color(0.85, 0.85, 0.85, 0.8))
	a.rect(hook.x - 3, hook.y, 7, 4, Palette.CITY_COMMON["stone"])
	for k in 6:
		var level := int(BASE - 6 - (k % 3) * 10)
		if level < y0:
			continue
		var x := 30 + fmod(k * 23.0 + t * (8.0 + k * 2.0), 100.0)
		EraKit.person(a, Vector2(x, level), Palette.PEOPLE[k % 4].darkened(0.2), t + k, true)
	EraKit.crowd(a, 0, BASE + 9, 4, t * 0.6, Color("8a7a6a"))
	if int(t * 3.0) % 2 == 0:
		EraKit.sparks(a, Vector2(80, top + 2.0), t, 6, Palette.GOLD)


static func _glory(a: EventArt.Art, t: float, col: Color, era: int, id: String) -> void:
	EraKit.rays(a, Vector2(80, -10), 7, 90.0, Color(1.0, 0.95, 0.7))
	EraKit.crowd(a, 0, BASE + 10, 9, t, col.darkened(0.15))
	for k in 3:
		EraKit.firework(a, Vector2(30 + k * 50, 20 + (k % 2) * 8), t + k * 0.4, Palette.PEOPLE[(k + 1) % 4] if era > 0 else Palette.GOLD)
	EraKit.confetti(a, t, 30)
	var label: String = String(Wonders.LIST[id][0]).to_upper() if Wonders.LIST.has(id) else ""
	var w := PixelFont.width(label, 1)
	var show := CutsceneArt.smooth(t / 0.8)
	a.rect((W - w) / 2 - 4, 6, w + 8, 11, Color(0, 0, 0, 0.6 * show))
	if show > 0.5:
		PixelFont.write(a, label, Vector2i((W - w) / 2, 8), 1, Palette.GOLD.lightened(0.3))
