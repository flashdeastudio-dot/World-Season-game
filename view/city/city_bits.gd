@tool
class_name CityBits
extends RefCounted

const LANDMARKS := ["fountain", "statue", "clock", "windmill", "bigtree", "obelisk", "lighthouse", "pagoda", "arena", "bell"]


static func tint(style: Dictionary, seed_value: int) -> Dictionary:
	var out := style.duplicate()
	var roof: Color = style["roof"]
	roof.h = fposmod(roof.h + ((seed_value % 9) - 4) * 0.012, 1.0)
	roof.v = clampf(roof.v + ((seed_value >> 4) % 5 - 2) * 0.04, 0.2, 1.0)
	out["roof"] = roof
	return out


static func plaza(at: Vector2i, base: Color, seed_value: int) -> Color:
	match seed_value % 4:
		1:
			return base.darkened(0.06) if (at.x + at.y) % 2 == 0 else base
		2:
			return base.lightened(0.05) if EventArt.dith(at.x, at.y) > 0.6 else base
		3:
			return Palette.GOOD.darkened(0.45) if (at.x * 7 + at.y * 3) % 11 == 0 else base
	return base


static func special(a: CityArt.Pix, id: String, lv: int, at: Vector2i, look: Dictionary) -> void:
	var x := at.x
	var y := at.y
	var roof: Color = look["roof"]
	var accent: Color = look["accent"]
	var season: int = look["season"]
	var lit: Color = Palette.CITY_COMMON["lit"]
	var stone: Color = Palette.CITY_COMMON["stone_light"]
	match id:
		"temple":
			a.rect(x - 4 - lv, y - 1, 9 + lv * 2, 1, stone)
			for cx in range(x - 3 - lv, x + 4 + lv, 2):
				a.rect(cx, y - 5, 1, 4, stone)
			a.tri(x, y - 8, 5 + lv, 3, roof)
			if lv >= 2:
				a.ellipse(x, y - 9, 2, 2, Palette.GOLD)
			a.px(x, y - 11 if lv >= 2 else y - 9, accent)
		"workshop":
			a.rect(x - 4, y - 4, 8, 4, Palette.CITY_COMMON["stone"])
			a.px(x - 2, y - 2, lit)
			for k in lv:
				a.rect(x + 1 - k * 3, y - 8, 2, 4, Palette.CITY_COMMON["road"][1])
				a.px(x + 1 - k * 3, y - 10 - (k % 2), Palette.CITY_COMMON["smoke"])
		"barracks":
			a.rect(x - 4, y - 3, 8, 3, Palette.CITY_COMMON["stone"].darkened(0.2))
			a.rect(x - 4, y - 4, 8, 1, roof.darkened(0.3))
			for k in lv:
				a.rect(x + 4 + k * 2, y - 7, 1, 7, stone)
				a.rect(x + 5 + k * 2, y - 7, 2, 2, Palette.PEOPLE[season])
		"market":
			for k in 1 + lv:
				var sx := x - 5 + k * 3
				a.rect(sx, y - 3, 2, 1, [accent, Palette.DANGER, Palette.GOOD, Palette.GOLD][k % 4])
				a.rect(sx, y - 2, 2, 2, look["wall"])
		"university":
			a.rect(x - 4, y - 4, 9, 4, stone)
			for cx in range(x - 3, x + 4, 2):
				a.px(cx, y - 3, Palette.CITY_COMMON["glass"])
			a.ellipse(x, y - 5, 2, 2, roof)
			if lv >= 2:
				a.rect(x + 4, y - 9, 2, 9, stone)
				a.px(x + 4, y - 10, Palette.SPACE["lab"])
		"hospital":
			a.rect(x - 3 - lv, y - 4, 7 + lv * 2, 4, Color.WHITE.darkened(0.08))
			a.rect(x, y - 4, 1, 3, Palette.CITY_COMMON["heal"])
			a.rect(x - 1, y - 3, 3, 1, Palette.CITY_COMMON["heal"])
		"dronehub":
			a.rect(x - 3, y - 2, 7, 2, Palette.CITY_COMMON["pad"])
			for k in 1 + lv * 2:
				a.px(x - 3 + k * 2, y - 5 - (k % 2) * 2, Palette.CITY_COMMON["dark"])
				a.px(x - 3 + k * 2, y - 6 - (k % 2) * 2, Palette.DANGER if k % 2 == 0 else Palette.SPACE["lab"])
		"aa":
			for k in lv:
				a.rect(x - 2 + k * 4, y - 2, 3, 2, Palette.CITY_COMMON["stone"])
				a.rect(x - 1 + k * 4, y - 5, 1, 3, Palette.CITY_COMMON["dark"])
		"silo":
			a.ellipse(x, y - 1, 3, 1, Palette.CITY_COMMON["dark"])
			a.rect(x, y - 6, 1, 5, Color.WHITE)
			a.px(x, y - 7, Palette.DANGER)


static func landmark(a: CityArt.Pix, at: Vector2i, seed_value: int, look: Dictionary) -> void:
	var x := at.x
	var y := at.y
	var accent: Color = look["accent"]
	var stone: Color = Palette.CITY_COMMON["stone_light"]
	match LANDMARKS[(seed_value >> 3) % LANDMARKS.size()]:
		"fountain":
			a.ellipse(x, y - 1, 3, 1, stone)
			a.rect(x - 2, y - 2, 5, 1, Palette.CITY_COMMON["water"])
			a.rect(x, y - 5, 1, 3, Palette.SPACE["ice"])
		"statue":
			a.rect(x - 1, y - 2, 3, 2, stone)
			a.rect(x, y - 6, 1, 4, Palette.GOLD)
			a.px(x - 1, y - 5, Palette.GOLD)
		"clock":
			a.rect(x - 1, y - 10, 3, 10, stone)
			a.px(x, y - 8, Palette.CITY_COMMON["dark"])
			a.tri(x, y - 13, 2, 3, look["roof"])
		"windmill":
			a.rect(x - 1, y - 6, 3, 6, look["wall"])
			for k in 4:
				var d := Vector2(cos(k * PI / 2.0 + 0.4), sin(k * PI / 2.0 + 0.4)) * 3.0
				a.px(x + roundi(d.x), y - 7 + roundi(d.y), Palette.ART["wood_light"])
		"bigtree":
			a.rect(x, y - 4, 1, 4, Palette.ART["bark"])
			a.ellipse(x, y - 5, 3, 3, look["tree"])
		"obelisk":
			a.rect(x - 1, y - 9, 2, 9, stone)
			a.px(x, y - 10, accent)
		"lighthouse":
			a.rect(x - 1, y - 9, 3, 9, Color.WHITE)
			a.rect(x - 1, y - 6, 3, 1, Palette.DANGER)
			a.px(x, y - 10, Palette.CITY_COMMON["lit"])
		"pagoda":
			for k in 3:
				a.rect(x - 3 + k, y - 3 - k * 3, 7 - k * 2, 1, look["roof"])
				a.rect(x - 2 + k, y - 2 - k * 3, 5 - k * 2, 2, look["wall"])
		"arena":
			a.ellipse(x, y - 1, 5, 3, stone)
			a.ellipse(x, y - 1, 3, 1, look["ground"])
		"bell":
			a.rect(x - 1, y - 7, 3, 7, look["wall"])
			a.ellipse(x, y - 8, 1, 1, Palette.GOLD)
