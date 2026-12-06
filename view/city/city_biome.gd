@tool
class_name CityBiome
extends RefCounted

const STYLES := {
	Biomes.DESERT: "desert",
	Biomes.SAVANNA: "savanna",
	Biomes.JUNGLE: "jungle",
	Biomes.SWAMP: "swamp",
	Biomes.TAIGA: "north",
	Biomes.TUNDRA: "north",
	Biomes.GLACIER: "ice",
	Biomes.STEPPE: "steppe",
}


static func style_of(w: World, st: Settlement) -> String:
	if w == null or not w.inside(st.pos.x, st.pos.y):
		return ""
	return STYLES.get(Biomes.of(w, w.idx(st.pos.x, st.pos.y)), "")


static func tint(style: Dictionary, look: String) -> void:
	if look == "":
		return
	var b: Dictionary = Palette.BIOME_HOMES[look]
	style["wall"] = Color(style["wall"]).lerp(b["wall"], 0.7)
	style["roof"] = Color(style["roof"]).lerp(b["roof"], 0.75)


static func home(a: CityArt.Pix, look: String, kind: String, at: Vector2i, era: int, rs: int) -> bool:
	if look == "" or era > 3 or not kind in ["hut", "house", "manor"]:
		return false
	var b: Dictionary = Palette.BIOME_HOMES[look]
	var x := at.x
	var y := at.y
	var big := kind == "manor"
	var wall: Color = b["wall"]
	var roof: Color = b["roof"]
	var dark: Color = Palette.CITY_COMMON["dark"]
	match look:
		"desert":
			var w := 6 if big else 4
			var h := 4 if big else 3
			a.rect(x - w / 2, y - h, w, h, wall)
			a.rect(x - w / 2, y - h, w, 1, wall.lightened(0.18))
			a.rect(x + w / 2 - 1, y - h, 1, h, wall.darkened(0.2))
			a.px(x - w / 2, y - h - 1, wall)
			a.px(x + w / 2 - 1, y - h - 1, wall)
			a.px(x - 1, y - 1, dark)
			a.px(x, y - 1, dark)
			if big:
				a.ellipse(x, y - h - 1, 2, 2, roof)
				a.px(x, y - h - 4, Palette.GOLD)
			elif rs % 4 == 0:
				_palm(a, x + w / 2 + 1, y, b)
		"savanna":
			a.rect(x - 2, y - 2, 5, 2, wall)
			a.rect(x - 2, y - 1, 5, 1, wall.darkened(0.2))
			a.tri(x, y - 5, 3, 3, roof)
			a.px(x, y - 6, roof.darkened(0.3))
			a.px(x, y - 1, dark)
			if big:
				a.rect(x + 3, y - 2, 3, 2, wall)
				a.tri(x + 4, y - 4, 2, 2, roof)
		"jungle", "swamp":
			var post: Color = b["post"]
			a.rect(x - 2, y - 2, 1, 2, post)
			a.rect(x + 2, y - 2, 1, 2, post)
			a.rect(x - 3, y - 3, 7, 1, post.lightened(0.15))
			a.rect(x - 2, y - 5, 5, 2, wall)
			a.tri(x, y - 9, 4, 4, roof)
			a.px(x - 4, y - 6, roof.darkened(0.2))
			a.px(x + 4, y - 6, roof.darkened(0.2))
			a.px(x, y - 4, dark)
			if look == "swamp":
				a.rect(x - 4, y, 9, 1, Palette.CITY_COMMON["water"].darkened(0.2))
		"north":
			var w2 := 6 if big else 5
			a.rect(x - w2 / 2, y - 3, w2, 3, wall)
			for ly in [y - 3, y - 1]:
				a.rect(x - w2 / 2, ly, w2, 1, wall.darkened(0.25))
			a.tri(x, y - 7, w2 / 2 + 1, 4, roof)
			a.rect(x - w2 / 2, y - 7, w2, 1, Color.WHITE)
			a.px(x - 1, y - 2, Palette.CITY_COMMON["lit"] if rs % 2 == 0 else dark)
			a.rect(x + 1, y - 9, 1, 2, Palette.CITY_COMMON["stone"])
		"ice":
			a.ellipse(x, y - 1, 3, 3, wall)
			a.rect(x - 3, y - 1, 7, 1, wall.darkened(0.12))
			a.px(x - 1, y - 3, wall.darkened(0.1))
			a.px(x + 1, y - 2, wall.darkened(0.1))
			a.rect(x - 1, y - 2, 2, 2, dark)
		"steppe":
			a.ellipse(x, y - 1, 3, 2, wall)
			a.rect(x - 3, y - 2, 7, 1, roof)
			a.ellipse(x, y - 3, 2, 1, wall.lightened(0.1))
			a.px(x, y - 5, roof.darkened(0.2))
			a.px(x, y - 1, dark)
			if big:
				a.rect(x + 4, y - 5, 1, 5, Palette.ART["wood"])
				a.rect(x + 5, y - 5, 2, 1, roof)
	return true


static func _palm(a: CityArt.Pix, x: int, y: int, b: Dictionary) -> void:
	a.rect(x, y - 5, 1, 5, Palette.ART["wood"])
	a.rect(x - 2, y - 6, 5, 1, b["leaf"])
	a.px(x - 2, y - 5, b["leaf"])
	a.px(x + 2, y - 5, b["leaf"])


static func pyramid(a: CityArt.Pix, sz: Vector2i, lv: int, era: int, seed_value: int) -> void:
	var b: Dictionary = Palette.BIOME_HOMES["desert"]
	var half := 5 + lv * 2
	var base_y := 3 + half
	var cx := half + 2 if seed_value % 2 == 0 else sz.x - half - 3
	var done := lv >= 2
	var rows := half if done else half / 2 + 1
	var stone: Color = b["block"]
	for k in rows:
		var span := half - k
		var yy := base_y - k
		a.rect(cx - span, yy, span * 2 + 1, 1, stone if k % 2 == 0 else stone.darkened(0.08))
		a.rect(cx, yy, span + 1, 1, stone.darkened(0.22 if k % 2 == 0 else 0.3))
	a.rect(cx - half - 1, base_y + 1, half * 2 + 3, 1, Color(0, 0, 0, 0.25))
	if done:
		a.px(cx, base_y - half + 1, Palette.GOLD)
		a.px(cx, base_y - half, Palette.GOLD.lightened(0.3))
		if lv >= 3:
			var cx2 := cx + (half + 4) * (1 if seed_value % 2 == 0 else -1)
			for k in half / 2:
				var s2 := half / 2 - k
				a.rect(cx2 - s2, base_y - k, s2 * 2 + 1, 1, stone.darkened(0.05))
				a.rect(cx2, base_y - k, s2 + 1, 1, stone.darkened(0.28))
		return
	var top := base_y - rows
	for sx in [cx - half / 2, cx + half / 2]:
		a.rect(sx, top - 3, 1, rows + 3, Palette.ART["wood"])
	a.rect(cx - half / 2, top - 3, half + 1, 1, Palette.ART["wood_light"])
	a.rect(cx - half - 4, base_y - 1, 3, 2, stone)
	for k in 3:
		a.px(cx - half + k * 3, base_y + 1, Palette.ART["skin"])
		a.px(cx - half + k * 3, base_y + 2, Palette.ART["wood"] if era < 2 else Palette.CITY_COMMON["stone"])


static func pyramid_side(w: World, st: Settlement, plan: CityPlan, lv: int) -> int:
	if w == null:
		return -1
	var half := 5 + lv * 2
	var centre := Vector2(st.pos) + Vector2(0.5, 0.5)
	for pick in [posmod(People.cell_hash(st.pos), 2), 1 - posmod(People.cell_hash(st.pos), 2)]:
		var cx := half + 2 if pick == 0 else plan.sz.x - half - 3
		var dry := true
		for dx in [-half, 0, half]:
			for py in [3 + half, 3]:
				var off := Vector2(cx + dx - plan.c.x, py - plan.c.y) * CitiesLayer.ART_SCALE / 10.0
				var cell := Vector2i((centre + off).floor())
				if not w.inside(cell.x, cell.y) or w.terrain[w.idx(cell.x, cell.y)] != World.LAND:
					dry = false
		if dry:
			return pick
	return -1
