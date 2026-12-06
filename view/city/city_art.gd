@tool
class_name CityArt
extends RefCounted

const LOTS := [4, 10, 20, 32, 48]
const SPECIAL := ["temple", "workshop", "barracks", "market", "university", "hospital", "dronehub", "aa", "silo"]


static func size_of(lv: int) -> Vector2i:
	return CityPlan.size_for(lv)


static func signature(p: People, st: Settlement, capital: bool, w: World = null) -> String:
	var lv := st.shown()
	var dmg := roundi(st.dmg * 5.0)
	var war := 1 if w != null and w.wars_of(p.season) > 0 else 0
	return "%d|%d|%d|%s|%d|%d|%d|%s|%s" % [p.season, p.era, lv, str(st.b), dmg, int(capital), war, CityBiome.style_of(w, st), str(CityPlan.exits(st, w))]


static func render(p: People, st: Settlement, capital: bool, w: World = null) -> Image:
	var lv := st.shown()
	var era := p.era
	var seed_value := People.cell_hash(st.pos)
	var plan := CityPlan.make(st, lv, seed_value, w)
	var sz := plan.sz
	var a := Pix.new(Image.create(sz.x, sz.y, false, Image.FORMAT_RGBA8))
	var style := CityBits.tint(Palette.CITY[p.season], seed_value)
	style["season"] = p.season
	style["wall"] = style["wall"][mini(2, era / 2)]
	style["seed"] = seed_value
	var look := CityBiome.style_of(w, st)
	CityBiome.tint(style, look)
	style["look"] = look
	var c := plan.c
	var farm := Buildings.level_of(st, "farm")
	if farm > 0 or lv >= 2:
		plan.fields(a, style, maxi(1, farm))
	plan.ground(a, style, era)
	var side := CityBiome.pyramid_side(w, st, plan, lv) if look == "desert" and lv >= 1 and era >= 1 else -1
	if side >= 0:
		CityBiome.pyramid(a, sz, lv, era, seed_value - posmod(seed_value, 2) + side)
	if lv >= 1:
		CityWalls.streets(a, plan, era, lv)
	var lots := _lots(plan, lv, seed_value)
	var kinds := _assign(st, lots.size(), era, lv, seed_value)
	var dmg := st.dmg
	var rs := seed_value
	for k in lots.size():
		rs = CitiesLayer.rnd(rs + k)
		var at: Vector2i = lots[k]
		if float(rs % 1000) / 1000.0 < dmg:
			_ruin(a, at, rs)
		else:
			_building(a, kinds[k], at, style, era, rs, p.season)
	if lv >= 2:
		_keep(a, Vector2i(c.x, c.y - 1), style, era, capital, p.season)
	elif capital:
		a.rect(c.x, c.y - 9, 1, 6, Color.WHITE)
		a.rect(c.x + 1, c.y - 9, 3, 2, Palette.PEOPLE[p.season])
	var walls := Buildings.level_of(st, "walls")
	var palisade := walls == 0 and lv >= 1 and w != null and w.wars_of(p.season) > 0
	if (walls > 0 and lv >= 1) or palisade:
		CityWalls.walls(a, plan, walls, era, palisade)
	if Buildings.level_of(st, "airfield") > 0:
		_airfield(a, sz)
	if Buildings.level_of(st, "spaceport") > 0:
		_spaceport(a, sz, p.season)
	var wonder := Wonders.in_city(st)
	if wonder != "":
		_wonder(a, Vector2i(c.x + int(plan.base * 0.5), c.y - int(plan.base * CityPlan.SQ) + 2), wonder)
	return a.img


static func _lots(plan: CityPlan, lv: int, seed_value: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var rs := seed_value
	var c := plan.c
	for gy in range(2, plan.sz.y - 1, 5):
		for gx in range(3, plan.sz.x - 3, 6):
			rs = CitiesLayer.rnd(rs)
			var at := Vector2i(gx + (rs % 3) - 1, gy)
			if not plan.is_in(at.x, at.y) or not plan.is_in(at.x - 2, at.y) or not plan.is_in(at.x + 2, at.y):
				continue
			if plan.get_kind(at.x, at.y + 1) == CityPlan.STREET or plan.get_kind(at.x, at.y - 1) == CityPlan.STREET:
				continue
			if absi(at.x - c.x) <= 4 and absi(at.y - c.y) <= 4 and lv >= 2:
				continue
			out.append(at)
	out.sort_custom(func(p: Vector2i, q: Vector2i) -> bool: return (p - c).length_squared() < (q - c).length_squared())
	out.resize(mini(out.size(), LOTS[lv]))
	out.sort_custom(func(p: Vector2i, q: Vector2i) -> bool: return p.y < q.y)
	return out


static func _assign(st: Settlement, n: int, era: int, lv: int, seed_value: int) -> Array[String]:
	var out: Array[String] = []
	for id: String in SPECIAL:
		if Buildings.level_of(st, id) > 0:
			out.append("%s@%d" % [id, Buildings.level_of(st, id)])
	if lv >= 1:
		out.append("landmark")
	var rs := seed_value
	while out.size() < n:
		rs = CitiesLayer.rnd(rs)
		out.append(_home(era, lv, rs))
	out.resize(n)
	var shuffled: Array[String] = []
	var order: Array[int] = []
	for k in n:
		order.append(k)
	for k in range(n - 1, 0, -1):
		rs = CitiesLayer.rnd(rs)
		var j := rs % (k + 1)
		var tmp := order[k]
		order[k] = order[j]
		order[j] = tmp
	for k in n:
		shuffled.append(out[order[k]])
	return shuffled


static func _home(era: int, lv: int, rs: int) -> String:
	if era == 0:
		return "hut"
	if era <= 2:
		return "house" if rs % 4 != 0 else "manor"
	if era == 3:
		return ["house", "manor", "tower"][rs % 3]
	if era <= 5:
		return ["tower", "sky", "manor"][rs % 3] if lv >= 2 else "tower"
	return ["sky", "dome", "tower"][rs % 3]


static func _building(a: Pix, kind: String, at: Vector2i, style: Dictionary, era: int, rs: int, season: int) -> void:
	if kind.contains("@"):
		var parts := kind.split("@")
		CityBits.special(a, parts[0], int(parts[1]), at, style)
		return
	if kind == "landmark":
		CityBits.landmark(a, at, int(style["seed"]), style)
		return
	if CityBiome.home(a, String(style.get("look", "")), kind, at, era, rs):
		return
	var wall: Color = style["wall"]
	var roof: Color = style["roof"]
	var accent: Color = style["accent"]
	var lit: Color = Palette.CITY_COMMON["lit"]
	var x := at.x
	var y := at.y
	match kind:
		"hut":
			a.rect(x - 2, y - 2, 4, 2, wall.darkened(0.2))
			a.rect(x - 3, y - 4, 6, 2, roof.lightened(0.2))
			a.px(x, y - 1, Palette.CITY_COMMON["dark"])
		"house", "manor":
			var w := 5 if kind == "house" else 6
			var h := 3 if kind == "house" else 4
			a.rect(x - w / 2, y - h, w, h, wall)
			a.rect(x - w / 2, y - 1, w, 1, wall.darkened(0.25))
			_roof(a, x, y - h, w, roof, season, era)
			a.px(x - 1, y - h + 1, lit if rs % 3 == 0 else Palette.CITY_COMMON["dark"])
			if era >= 2 and rs % 2 == 0:
				a.rect(x + w / 2 - 1, y - h - 3, 1, 2, Palette.CITY_COMMON["stone"])
		"tower", "sky":
			var tw := 4 if kind == "tower" else 5
			var th := 7 + rs % 4 if kind == "tower" else 11 + rs % 6
			a.rect(x - tw / 2, y - th, tw, th, wall if kind == "tower" else wall.darkened(0.15))
			for wy in range(y - th + 1, y - 1, 2):
				for wx in range(x - tw / 2 + 1, x + tw / 2, 2):
					a.px(wx, wy, lit if (wx + wy + rs) % 3 == 0 else Palette.CITY_COMMON["glass"].darkened(0.3))
			a.rect(x - tw / 2, y - th - 1, tw, 1, roof if kind == "tower" else accent)
			if season == World.WINTER:
				a.rect(x, y - th - 3, 1, 2, accent)
		"dome":
			a.ellipse(x, y - 3, 4, 3, Palette.CITY_COMMON["glass"].lightened(0.2))
			a.rect(x - 4, y - 1, 9, 1, wall)
			a.px(x - 1, y - 5, Color.WHITE)
		"temple":
			a.rect(x - 4, y - 1, 9, 1, Palette.CITY_COMMON["stone_light"])
			for cx in [x - 3, x - 1, x + 1, x + 3]:
				a.rect(cx, y - 5, 1, 4, Palette.CITY_COMMON["stone_light"])
			a.tri(x, y - 8, 5, 3, roof)
			a.px(x, y - 9, accent)
		"workshop":
			a.rect(x - 3, y - 4, 7, 4, Palette.CITY_COMMON["stone"])
			a.rect(x + 2, y - 8, 2, 4, Palette.CITY_COMMON["road"][1])
			a.px(x + 2, y - 9, Palette.CITY_COMMON["smoke"])
			a.px(x + 3, y - 10, Palette.CITY_COMMON["smoke"])
			a.px(x - 1, y - 2, lit)
		"barracks":
			a.rect(x - 3, y - 3, 7, 3, Palette.CITY_COMMON["stone"].darkened(0.2))
			a.rect(x + 4, y - 7, 1, 7, Palette.CITY_COMMON["stone_light"])
			a.rect(x + 5, y - 7, 2, 2, Palette.PEOPLE[season])
		"market":
			for k in 3:
				a.rect(x - 4 + k * 3, y - 3, 2, 1, [accent, Palette.DANGER, Palette.GOOD][k])
				a.rect(x - 4 + k * 3, y - 2, 2, 2, wall)
		"university":
			a.rect(x - 4, y - 4, 9, 4, Palette.CITY_COMMON["stone_light"])
			a.ellipse(x, y - 5, 2, 2, roof)
			a.px(x, y - 2, Palette.CITY_COMMON["dark"])
		"hospital":
			a.rect(x - 3, y - 4, 7, 4, Color.WHITE.darkened(0.08))
			a.rect(x, y - 4, 1, 3, Palette.CITY_COMMON["heal"])
			a.rect(x - 1, y - 3, 3, 1, Palette.CITY_COMMON["heal"])
		"dronehub":
			a.rect(x - 3, y - 2, 7, 2, Palette.CITY_COMMON["pad"])
			a.px(x - 2, y - 5, Palette.CITY_COMMON["dark"])
			a.px(x + 2, y - 6, Palette.CITY_COMMON["dark"])
			a.px(x, y - 4, Palette.DANGER)
		"aa":
			a.rect(x - 2, y - 2, 4, 2, Palette.CITY_COMMON["stone"])
			a.rect(x, y - 5, 1, 3, Palette.CITY_COMMON["dark"])
		"silo":
			a.ellipse(x, y - 1, 3, 1, Palette.CITY_COMMON["dark"])
			a.rect(x, y - 5, 1, 4, Color.WHITE)
			a.px(x, y - 6, Palette.DANGER)


static func _roof(a: Pix, x: int, y: int, w: int, roof: Color, season: int, era: int) -> void:
	match season:
		World.SUMMER:
			a.rect(x - w / 2, y - 1, w, 1, roof)
			if era >= 1 and (x + y) % 3 == 0:
				a.ellipse(x, y - 2, 1, 1, Palette.GOLD)
		World.WINTER:
			a.tri(x, y - 4, w / 2 + 1, 4, roof)
			a.rect(x - w / 2, y - 1, w, 1, Color.WHITE)
		World.AUTUMN:
			a.tri(x, y - 4, w / 2 + 1, 4, roof)
		_:
			a.tri(x, y - 3, w / 2 + 1, 3, roof)
			a.px(x, y - 3, Palette.CITY[0]["accent"])


static func _keep(a: Pix, c: Vector2i, style: Dictionary, era: int, capital: bool, season: int) -> void:
	var wall: Color = style["wall"]
	if era <= 2:
		a.rect(c.x - 4, c.y - 7, 9, 7, Palette.CITY_COMMON["stone"])
		for k in 3:
			a.rect(c.x - 4 + k * 4, c.y - 9, 2, 2, Palette.CITY_COMMON["stone"])
		a.px(c.x, c.y - 3, Palette.CITY_COMMON["dark"])
	elif era <= 5:
		a.rect(c.x - 3, c.y - 14, 7, 14, wall.darkened(0.1))
		for wy in range(c.y - 13, c.y - 1, 2):
			a.rect(c.x - 2, wy, 5, 1, Palette.CITY_COMMON["glass"])
		a.rect(c.x, c.y - 18, 1, 4, Palette.CITY_COMMON["stone_light"])
	else:
		a.ellipse(c.x, c.y - 5, 6, 5, Palette.CITY_COMMON["glass"].lightened(0.1))
		a.rect(c.x - 1, c.y - 16, 3, 11, wall)
		a.px(c.x, c.y - 17, Palette.PEOPLE[season])
	if capital:
		a.rect(c.x + 3, c.y - 20, 1, 6, Color.WHITE)
		a.rect(c.x + 4, c.y - 20, 3, 2, Palette.PEOPLE[season])


static func _ruin(a: Pix, at: Vector2i, rs: int) -> void:
	a.rect(at.x - 3, at.y - 1, 6, 1, Palette.CITY_COMMON["dark"])
	a.rect(at.x - 2, at.y - 2, 2, 1, Palette.CITY_COMMON["rubble"])
	a.rect(at.x + 1, at.y - 3, 1, 2, Palette.CITY_COMMON["rubble"])
	if rs % 2 == 0:
		a.px(at.x, at.y - 3, Palette.CITY_COMMON["ember"])
		a.px(at.x - 1, at.y - 5, Palette.CITY_COMMON["smoke"])


static func _airfield(a: Pix, sz: Vector2i) -> void:
	a.rect(2, sz.y - 3, sz.x - 4, 2, Palette.CITY_COMMON["pad"])
	for x in range(4, sz.x - 4, 4):
		a.px(x, sz.y - 2, Color.WHITE)


static func _spaceport(a: Pix, sz: Vector2i, season: int) -> void:
	var x := sz.x - 6
	var y := sz.y - 5
	a.rect(x - 4, y, 8, 2, Palette.CITY_COMMON["pad"])
	a.rect(x, y - 9, 2, 9, Color.WHITE)
	a.px(x, y - 10, Palette.PEOPLE[season])
	a.rect(x - 1, y - 2, 1, 2, Palette.DANGER)
	a.rect(x + 2, y - 2, 1, 2, Palette.DANGER)


static func _wonder(a: Pix, at: Vector2i, id: String) -> void:
	var gold := Palette.GOLD
	match id:
		"wall", "ark":
			a.rect(at.x - 5, at.y - 3, 11, 3, Palette.CITY_COMMON["stone_light"])
			a.rect(at.x - 5, at.y - 4, 11, 1, gold)
		"ring", "gate":
			a.ellipse(at.x, at.y - 5, 4, 4, gold)
			a.ellipse(at.x, at.y - 5, 2, 2, Palette.SPACE["crystal"])
		"observatory", "clock", "lighthouse", "radio":
			a.rect(at.x - 1, at.y - 10, 3, 10, Palette.CITY_COMMON["stone_light"])
			a.ellipse(at.x, at.y - 11, 2, 2, gold)
		_:
			a.tri(at.x, at.y - 8, 5, 8, gold)
			a.px(at.x, at.y - 9, Color.WHITE)


class Pix:
	var img: Image
	var w := 0
	var h := 0

	func _init(i: Image) -> void:
		img = i
		w = i.get_width()
		h = i.get_height()

	func px(x: int, y: int, col: Color) -> void:
		if x >= 0 and y >= 0 and x < w and y < h:
			img.set_pixel(x, y, col)

	func rect(x: int, y: int, rw: int, rh: int, col: Color) -> void:
		var r := Rect2i(x, y, rw, rh).intersection(Rect2i(0, 0, w, h))
		if r.size.x > 0 and r.size.y > 0:
			img.fill_rect(r, col)

	func tri(cx: int, top: int, half: int, rows: int, col: Color) -> void:
		for k in rows:
			var span := roundi(float(half) * (k + 1) / rows)
			rect(cx - span, top + k, span * 2 + 1, 1, col if k < rows - 1 else col.darkened(0.2))

	func ellipse(cx: int, cy: int, rx: int, ry: int, col: Color) -> void:
		for y in range(-ry, 1):
			var span := roundi(rx * sqrt(maxf(0.0, 1.0 - pow(float(y) / maxf(1.0, ry), 2.0))))
			rect(cx - span, cy + y, span * 2 + 1, 1, col if y > -ry else col.lightened(0.25))
