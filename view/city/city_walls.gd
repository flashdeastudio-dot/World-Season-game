@tool
class_name CityWalls
extends RefCounted

const POINTS := 72


static func streets(a: CityArt.Pix, plan: CityPlan, era: int, lv: int) -> void:
	var road: Color = Palette.CITY_COMMON["road"][mini(2, era / 2)]
	var dirt: Color = Palette.ART["dirt"].lightened(0.25)
	for ang: float in plan.gates:
		var reach := plan.edge_at(ang) + 7.0
		_line(a, plan, Vector2(plan.c), Vector2(plan.c) + Vector2(cos(ang), sin(ang) * CityPlan.SQ) * reach, [road, dirt], lv >= 3)
	for k in range(1, plan.lobes.size()):
		var o: Vector2 = plan.lobes[k][0]
		_line(a, plan, Vector2(plan.c), Vector2(plan.c) + o, [road, dirt], false)
	if lv >= 2:
		for s in 120:
			var ang := s * TAU / 120.0
			var r := plan.edge_at(ang) * 0.55
			var p := Vector2(plan.c) + Vector2(cos(ang), sin(ang) * CityPlan.SQ) * r
			_dot(a, plan, Vector2i(p.round()), road, dirt)
	if era >= 4:
		for ang: float in plan.gates:
			for d in range(4, int(plan.edge_at(ang)), 4):
				var p := Vector2(plan.c) + Vector2(cos(ang), sin(ang) * CityPlan.SQ) * d
				a.px(int(p.x), int(p.y) - 1, Palette.CITY_COMMON["lit"])


static func _line(a: CityArt.Pix, plan: CityPlan, from: Vector2, to: Vector2, cols: Array, wide: bool) -> void:
	var n := int(from.distance_to(to))
	for k in n:
		var p := Vector2i(from.lerp(to, float(k) / maxf(1.0, n)).round())
		if plan.get_kind(p.x, p.y) == -1:
			return
		_dot(a, plan, p, cols[0], cols[1])
		if wide:
			_dot(a, plan, p + Vector2i(0, 1), cols[0], cols[1])


static func _dot(a: CityArt.Pix, plan: CityPlan, p: Vector2i, road: Color, dirt: Color) -> void:
	match plan.get_kind(p.x, p.y):
		CityPlan.IN, CityPlan.STREET:
			a.px(p.x, p.y, road)
			plan.mask[p.y * plan.sz.x + p.x] = CityPlan.STREET
		CityPlan.OUT:
			a.px(p.x, p.y, dirt)
		CityPlan.WATER:
			a.px(p.x, p.y, Palette.ART["wood_light"])
			a.px(p.x, p.y - 1, Palette.ART["wood"].darkened(0.3))
			a.px(p.x, p.y + 1, Palette.ART["wood"].darkened(0.3))


static func ring(plan: CityPlan) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in POINTS:
		var ang := k * TAU / POINTS
		var r := plan.edge_at(ang) + 2.5
		out.append(Vector2(plan.c) + Vector2(cos(ang), sin(ang) * CityPlan.SQ) * r)
	return out


static func _gate_points(plan: CityPlan) -> Dictionary:
	var out := {}
	for ang: float in plan.gates:
		out[posmod(roundi(ang / TAU * POINTS), POINTS)] = true
	return out


static func walls(a: CityArt.Pix, plan: CityPlan, level: int, era: int, palisade: bool) -> void:
	var pts := ring(plan)
	var gates := _gate_points(plan)
	var stone: Color = Palette.CITY_COMMON["stone"] if era < 4 else Palette.CITY_COMMON["road"][2]
	var col: Color = Palette.ART["wood"] if palisade else stone
	var thick := 1 if palisade or level <= 1 else 2
	for k in POINTS:
		if gates.has(k) or gates.has((k + 1) % POINTS):
			continue
		var p0 := pts[k]
		var p1 := pts[(k + 1) % POINTS]
		var n := maxi(1, int(p0.distance_to(p1)))
		for s in n:
			var p := Vector2i(p0.lerp(p1, float(s) / n).round())
			var kind := plan.get_kind(p.x, p.y)
			if kind == -1 or kind == CityPlan.WATER:
				continue
			for t in thick:
				a.px(p.x, p.y + t, col.darkened(0.15 * t))
			a.px(p.x, p.y + thick, col.darkened(0.45))
			if palisade:
				if (p.x + p.y) % 2 == 0:
					a.px(p.x, p.y - 1, col.lightened(0.25))
			elif (p.x + s) % 2 == 0:
				a.px(p.x, p.y - 1, col.lightened(0.2))
	_towers(a, plan, pts, gates, [level, era, palisade])


static func _towers(a: CityArt.Pix, plan: CityPlan, pts: PackedVector2Array, gates: Dictionary, opts: Array) -> void:
	var level: int = opts[0]
	var era: int = opts[1]
	var palisade: bool = opts[2]
	var every := 12 if palisade else (8 if level <= 1 else (6 if level == 2 else 4))
	var light: Color = Palette.CITY_COMMON["stone_light"] if era < 4 else Palette.SPACE["steel"][2]
	for k in POINTS:
		var at := Vector2i(pts[k].round())
		var kind := plan.get_kind(at.x, at.y)
		if kind == -1 or kind == CityPlan.WATER:
			continue
		var gate := gates.has((k + 1) % POINTS) or gates.has((k - 1 + POINTS) % POINTS)
		if gate and not gates.has(k):
			if palisade:
				a.rect(at.x - 1, at.y - 3, 2, 4, Palette.ART["wood"].darkened(0.2))
			else:
				a.rect(at.x - 1, at.y - 4, 3, 5, light)
				a.px(at.x, at.y - 5, light)
				a.px(at.x, at.y - 2, Palette.CITY_COMMON["dark"])
		elif k % every == 0 and not gates.has(k):
			if palisade:
				a.rect(at.x, at.y - 4, 1, 4, Palette.ART["wood"].darkened(0.1))
				a.px(at.x, at.y - 5, Palette.ART["wood_light"])
			else:
				a.rect(at.x - 1, at.y - 3, 3, 4, light)
				a.px(at.x - 1, at.y - 4, light)
				a.px(at.x + 1, at.y - 4, light)
				if era >= 4:
					a.px(at.x, at.y - 2, Palette.CITY_COMMON["lit"])
