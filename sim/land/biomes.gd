@tool
class_name Biomes
extends RefCounted

const OCEAN := 0
const COLD_SEA := 1
const PLAINS := 2
const FOREST := 3
const TAIGA := 4
const TUNDRA := 5
const GLACIER := 6
const STEPPE := 7
const DESERT := 8
const SAVANNA := 9
const JUNGLE := 10
const SWAMP := 11
const WASTE := 12
const REGOLITH := 13
const DUST := 14
const PLATFORM := 15

const NAMES := [
	"Океан",
	"Холодное море",
	"Луга",
	"Лес",
	"Тайга",
	"Тундра",
	"Ледник",
	"Степь",
	"Пустыня",
	"Саванна",
	"Джунгли",
	"Болото",
	"Пустошь",
	"Реголит",
	"Марсианская пыль",
	"Платформа"
]
const DATA := [
	[0.0, 1.0, 0, 1, false],
	[0.0, 1.0, 0, 0, false],
	[1.2, 1.05, 10, 1, false],
	[1.0, 0.8, 58, 1, false],
	[0.75, 0.8, 52, 0, false],
	[0.55, 0.9, 6, 0, false],
	[0.3, 0.6, 0, 0, false],
	[0.9, 1.15, 4, 1, true],
	[0.45, 0.85, 0, 2, true],
	[1.0, 1.0, 12, 2, true],
	[0.95, 0.6, 66, 2, false],
	[0.7, 0.55, 28, 1, false],
	[0.2, 0.9, 0, 1, true],
	[0.3, 0.9, 0, 1, true],
	[0.35, 0.95, 0, 2, true],
	[0.4, 1.0, 0, 1, false],
]
const NATIVE := [[FOREST, PLAINS, JUNGLE, SWAMP], [DESERT, SAVANNA, STEPPE], [STEPPE, PLAINS, SAVANNA], [TUNDRA, TAIGA, GLACIER]]
const ANCHORS := [Vector2(0.55, 0.8), Vector2(0.94, 0.08), Vector2(0.6, 0.3), Vector2(0.1, 0.52)]
const NATIVE_GROWTH := 1.15
const NATIVE_FLOOR := 0.95


static func of(w: WorldCore, i: int) -> int:
	return w.biome[i] if w.biome.size() == WorldCore.N else PLAINS


static func growth(b: int) -> float:
	return float(DATA[b][0])


static func speed(b: int) -> float:
	return float(DATA[b][1])


static func climate(b: int) -> int:
	return int(DATA[b][3])


static func cold(b: int) -> bool:
	return climate(b) == 0


static func hot(b: int) -> bool:
	return climate(b) == 2


static func dry(b: int) -> bool:
	return bool(DATA[b][4])


static func native(s: int, b: int) -> bool:
	return s >= 0 and s < 4 and NATIVE[s].has(b)


static func wooded(w: WorldCore, i: int) -> bool:
	var b := of(w, i)
	if b == DESERT and oasis(w, i):
		return People.cell_hash(Vector2i(i % WorldCore.W, i / WorldCore.W)) % 100 < 40
	return People.cell_hash(Vector2i(i % WorldCore.W, i / WorldCore.W)) % 100 < int(DATA[b][2])


static func oasis(w: WorldCore, i: int) -> bool:
	for j in MapGen.around(i):
		if w.terrain[j] == WorldCore.WATER:
			return true
	return false


static func city_mult(w: WorldCore, p: People, cell: Vector2i) -> float:
	var sum := 0.0
	var n := 0
	for i in w.cells_in(Vector2(cell) + Vector2(0.5, 0.5), 2.0):
		if w.terrain[i] == WorldCore.WATER:
			continue
		var b := of(w, i)
		var g := maxf(growth(b) * NATIVE_GROWTH, NATIVE_FLOOR) if native(p.season, b) else growth(b)
		sum += g * (1.3 if b == DESERT and oasis(w, i) else 1.0)
		n += 1
	return sum / maxf(1.0, float(n))


static func settled(w: WorldCore, p: People, st: Settlement) -> float:
	if not (not is_nan(st.bm)):
		st.bm = snappedf(city_mult(w, p, st.pos), 0.001)
	return st.bm


static func livable(w: WorldCore, s: int, cell: Vector2i) -> bool:
	var b := of(w, w.idx(cell.x, cell.y))
	return growth(b) >= 0.5 or native(s, b) or (b == DESERT and oasis(w, w.idx(cell.x, cell.y)))


static func mood(b: int) -> int:
	match b:
		FOREST, PLAINS, JUNGLE, SWAMP:
			return 0
		DESERT, SAVANNA:
			return 1
		STEPPE:
			return 2
		WASTE:
			return 4
	return 3


static func generate(w: WorldCore, seed_value: int) -> void:
	var tn := FastNoiseLite.new()
	tn.seed = seed_value + 11
	tn.frequency = 0.045
	tn.fractal_octaves = 3
	var mn := FastNoiseLite.new()
	mn.seed = seed_value + 23
	mn.frequency = 0.06
	mn.fractal_octaves = 3
	var shore := _shore(w)
	w.biome.resize(WorldCore.N)
	for y in WorldCore.H:
		for x in WorldCore.W:
			var i := y * WorldCore.W + x
			var cl := _anchor(Vector2(x, y))
			var t := cl.x + tn.get_noise_2d(x, y) * 0.2 - maxf(0.0, w.height[i] - 0.62) * 0.7
			var m := cl.y + mn.get_noise_2d(x, y) * 0.3 + maxf(0.0, 1.0 - shore[i] / 6.0) * 0.16
			if w.terrain[i] == WorldCore.WATER:
				w.biome[i] = COLD_SEA if t < 0.42 else OCEAN
			elif w.season[i] == WorldCore.VOID:
				w.biome[i] = WASTE
			else:
				w.biome[i] = classify(t, m, w.height[i])


static func classify(t: float, m: float, h: float) -> int:
	if t < 0.16:
		return GLACIER if t < 0.07 or h > 0.78 else TUNDRA
	if t < 0.32:
		return TAIGA if m > 0.36 else TUNDRA
	if t < 0.72:
		if m < 0.17:
			return DESERT
		if m < 0.4:
			return STEPPE
		if m > 0.82 and h < 0.5:
			return SWAMP
		return PLAINS if m < 0.56 else FOREST
	if m < 0.3:
		return DESERT
	if m < 0.5:
		return SAVANNA
	if m > 0.86 and h < 0.45:
		return SWAMP
	return JUNGLE if m > 0.64 else PLAINS


static func _anchor(at: Vector2) -> Vector2:
	var sum := Vector2.ZERO
	var wsum := 0.0
	for s in 4:
		var d := maxf(2.0, at.distance_to(MapGen.start(s)))
		var k := 1.0 / (d * d)
		sum += ANCHORS[s] * k
		wsum += k
	return sum / wsum


static func _shore(w: WorldCore) -> PackedInt32Array:
	var dist := PackedInt32Array()
	dist.resize(WorldCore.N)
	dist.fill(99)
	var queue := PackedInt32Array()
	for i in WorldCore.N:
		if w.terrain[i] == WorldCore.WATER:
			dist[i] = 0
			queue.append(i)
	var head := 0
	while head < queue.size():
		var i := queue[head]
		head += 1
		if dist[i] >= 8:
			continue
		for j in MapGen.around(i):
			if dist[j] > dist[i] + 1:
				dist[j] = dist[i] + 1
				queue.append(j)
	return dist
