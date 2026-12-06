@tool
class_name CityPlan
extends RefCounted

const BASES := [7.0, 11.0, 16.0, 21.0, 27.0]
const SQ := 0.7
const PX_PER_CELL := 12.5
const OUT := 0
const IN := 1
const WATER := 2
const ROCK := 3
const STREET := 4

var sz: Vector2i
var c: Vector2i
var base := 7.0
var mask := PackedByteArray()
var lobes: Array = []
var phases := PackedFloat32Array()
var gates: Array[float] = []
var edges := PackedFloat32Array()


static func size_for(lv: int) -> Vector2i:
	var b: float = BASES[clampi(lv, 0, 4)]
	return Vector2i(int(b * 3.6) + 12, int(b * 2.7) + 12)


static func make(st: Settlement, lv: int, seed_value: int, w: World) -> CityPlan:
	var plan := CityPlan.new()
	plan.sz = size_for(lv)
	plan.c = Vector2i(plan.sz.x / 2, int(plan.sz.y * 0.56))
	plan.base = BASES[clampi(lv, 0, 4)]
	var rs := seed_value
	for k in 3:
		rs = CitiesLayer.rnd(rs)
		plan.phases.append(float(rs % 628) / 100.0)
	plan.lobes = [[Vector2.ZERO, plan.base]]
	for k in maxi(0, lv - 2):
		rs = CitiesLayer.rnd(rs)
		var ang := float(rs % 628) / 100.0
		plan.lobes.append([Vector2(cos(ang), sin(ang) * SQ) * plan.base * 0.85, plan.base * 0.6])
	plan._gates(st, w)
	plan._fill(st, w)
	plan.edges.resize(72)
	for k in 72:
		plan.edges[k] = plan.edge(k * TAU / 72.0)
	return plan


func edge_at(ang: float) -> float:
	return edges[posmod(roundi(ang / TAU * 72.0), 72)]


func _gates(st: Settlement, w: World) -> void:
	if w == null:
		gates = [0.0, PI]
		return
	for d: Vector2 in exits(st, w):
		gates.append(atan2(d.y / SQ, d.x))


func _radius(ang: float) -> float:
	return 1.0 + 0.16 * sin(3.0 * ang + phases[0]) + 0.09 * sin(5.0 * ang + phases[1]) + 0.05 * sin(8.0 * ang + phases[2])


func _fill(st: Settlement, w: World) -> void:
	mask.resize(sz.x * sz.y)
	var at: Vector2i = st.pos
	for y in sz.y:
		for x in sz.x:
			var kind := OUT
			for lobe: Array in lobes:
				var o: Vector2 = lobe[0]
				var r: float = lobe[1]
				var d := Vector2((x - c.x - o.x) / r, (y - c.y - o.y) / (r * SQ))
				if d.length() < _radius(atan2(d.y, d.x)):
					kind = IN
					break
			if w != null:
				var cell := at + Vector2i((Vector2(x - c.x, y - c.y) / PX_PER_CELL).round())
				if w.inside(cell.x, cell.y) and cell != at:
					var t := w.terrain[w.idx(cell.x, cell.y)]
					if t == WorldCore.WATER:
						kind = WATER
					elif t == WorldCore.MOUNTAIN and kind == IN:
						kind = ROCK
			mask[y * sz.x + x] = kind


func get_kind(x: int, y: int) -> int:
	if x < 0 or y < 0 or x >= sz.x or y >= sz.y:
		return -1
	return mask[y * sz.x + x]


func is_in(x: int, y: int) -> bool:
	return get_kind(x, y) == IN


func edge(ang: float) -> float:
	var dir := Vector2(cos(ang), sin(ang) * SQ)
	var r := 0.0
	var last := 0.0
	while r < sz.x:
		var p := Vector2(c) + dir * r
		var k := get_kind(int(p.x), int(p.y))
		if k == -1:
			break
		if k == IN or k == STREET:
			last = r
		elif r > last + 4.0:
			break
		r += 0.5
	return last


func ground(a: CityArt.Pix, style: Dictionary, era: int) -> void:
	var g: Color = style["ground"]
	var plaza: Color = g.darkened(0.12) if era < 4 else Palette.CITY_COMMON["road"][1].lightened(0.2)
	for y in sz.y:
		for x in sz.x:
			if not is_in(x, y):
				continue
			var near := Vector2(x - c.x, (y - c.y) / SQ).length() / base
			var border := not is_in(x + 1, y) or not is_in(x - 1, y) or not is_in(x, y + 1) or not is_in(x, y - 1)
			if border and EventArt.dith(x, y) < 0.5:
				continue
			a.px(x, y, CityBits.plaza(Vector2i(x, y), plaza, int(style["seed"])) if near < 0.45 else g.darkened(0.06 if (x + y) % 9 else 0.1))


func fields(a: CityArt.Pix, style: Dictionary, level: int) -> void:
	var field: Color = style["field"]
	var reach := 3.0 + level * 2.5
	for y in sz.y:
		for x in sz.x:
			if get_kind(x, y) != OUT:
				continue
			var ang := atan2((y - c.y) / SQ, x - c.x)
			var d := Vector2(x - c.x, (y - c.y) / SQ).length() - edge_at(ang)
			if d < 1.5 or d > reach:
				continue
			var patch := (int(x / 6.0) * 7 + int(y / 4.0) * 13) % 5
			if patch == 4:
				continue
			var row := y % 2 == 0
			a.px(x, y, field.darkened(0.05 * patch) if row else field.darkened(0.3))


static func exits(st: Settlement, w: World) -> Array[Vector2]:
	var out: Array[Vector2] = []
	if w == null:
		return out
	for p in w.peoples:
		if not p.settlements.has(st):
			continue
		for e: Array in RoadNet.edges(w, p):
			if e[0] == st.pos:
				out.append(Vector2(Vector2i(e[1]) - st.pos))
			elif e[1] == st.pos:
				out.append(Vector2(Vector2i(e[0]) - st.pos))
	return out
