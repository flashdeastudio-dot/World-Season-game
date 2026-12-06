@tool
class_name MapGen
extends RefCounted

const STARTS := [Vector2(0.22, 0.26), Vector2(0.78, 0.26), Vector2(0.78, 0.74), Vector2(0.22, 0.74)]
const KINDS := {
	"continents": [0.022, 1.1, 0.0, 0.75, 0.0, ""],
	"pangaea": [0.018, 0.0, -0.3, 0.9, 0.0, ""],
	"archipelago": [0.07, 0.0, 0.3, 0.45, 0.0, ""],
	"highlands": [0.024, 0.2, -0.12, 0.75, -0.2, ""],
	"ring": [0.03, 0.0, 0.25, 0.35, 0.0, "ring"],
	"inland": [0.026, 0.0, -0.15, 0.7, 0.0, "inland"],
}
const DEEP := 0.004
const SHALLOW := 0.1


static func start(s: int) -> Vector2:
	var f: Vector2 = STARTS[s]
	return Vector2(WorldCore.W * f.x, WorldCore.H * f.y)


static func land_value(w: World, cont: FastNoiseLite, x: int, y: int) -> float:
	var kind: Array = KINDS.get(String(w.options.get("map", "continents")), KINDS["continents"])
	var v := cont.get_noise_2d(x, y) * 0.9
	var edge := minf(minf(x, WorldCore.W - 1 - x) / (WorldCore.W * 0.1), minf(y, WorldCore.H - 1 - y) / (WorldCore.H * 0.12))
	v -= (1.0 - clampf(edge, 0.0, 1.0)) * 0.7
	for s in 4:
		var d := Vector2(x, y).distance_to(start(s)) / (WorldCore.W * 0.17)
		v += maxf(0.0, 1.0 - d) * float(kind[3])
	var c := Vector2(WorldCore.W, WorldCore.H) * 0.5
	var strait := float(kind[1])
	v -= strait * (1.0 - clampf(absf(x - c.x) / 7.0, 0.0, 1.0))
	var r := Vector2((x - c.x) / (WorldCore.W * 0.5), (y - c.y) / (WorldCore.H * 0.5)).length()
	match String(kind[5]):
		"ring":
			v += 0.9 - absf(r - 0.62) * 4.0
		"inland":
			v -= maxf(0.0, 1.0 - r / 0.42) * 1.6
	v += maxf(0.0, 1.0 - Vector2((x - c.x) / 1.6, y - c.y).length() / 12.0) * 1.6
	return v - float(kind[2])


static func terrain(w: World, noise: FastNoiseLite, peaks: float) -> void:
	var kind: Array = KINDS.get(String(w.options.get("map", "continents")), KINDS["continents"])
	var cont := FastNoiseLite.new()
	cont.seed = noise.seed + 5
	cont.frequency = float(kind[0])
	cont.fractal_octaves = 4
	var c := Vector2(WorldCore.W, WorldCore.H) * 0.5
	for y in WorldCore.H:
		for x in WorldCore.W:
			var i := w.idx(x, y)
			var n := noise.get_noise_2d(x, y)
			w.season[i] = WorldCore.NONE
			w.strength[i] = 0.6 + 0.25 * w.rng.randf()
			var land := land_value(w, cont, x, y) > 0.0
			w.terrain[i] = (WorldCore.MOUNTAIN if n > peaks + float(kind[4]) else WorldCore.LAND) if land else WorldCore.WATER
			if Vector2((x - c.x) / 1.6, y - c.y).length() < 9.0 + n * 4.0:
				w.season[i] = WorldCore.VOID
				w.strength[i] = 1.0
				w.terrain[i] = WorldCore.LAND
	_rivers(w, noise)


static func _rivers(w: World, noise: FastNoiseLite) -> void:
	for s in 4:
		for k in 2:
			var at := start(s) + Vector2(w.rng.randf_range(-14, 14), w.rng.randf_range(-9, 9))
			var dir := Vector2.from_angle(w.rng.randf() * TAU)
			for step in 60:
				var cell := Vector2i(at.floor())
				if not w.inside(cell.x, cell.y) or w.season[w.idx(cell.x, cell.y)] == WorldCore.VOID:
					break
				var i := w.idx(cell.x, cell.y)
				if w.terrain[i] == WorldCore.WATER and step > 4:
					break
				w.terrain[i] = WorldCore.WATER
				dir = dir.rotated(noise.get_noise_2d(at.x * 3.0, at.y * 3.0) * 0.9).normalized()
				at += dir


static func depth(w: World) -> void:
	var dist := PackedInt32Array()
	dist.resize(WorldCore.N)
	dist.fill(99)
	var queue := PackedInt32Array()
	for i in WorldCore.N:
		if w.terrain[i] != WorldCore.WATER:
			dist[i] = 0
			queue.append(i)
	var head := 0
	while head < queue.size():
		var i := queue[head]
		head += 1
		for j in around(i):
			if dist[j] > dist[i] + 1:
				dist[j] = dist[i] + 1
				queue.append(j)
	for i in WorldCore.N:
		if w.terrain[i] == WorldCore.WATER:
			w.height[i] = lerpf(SHALLOW, DEEP, clampf((dist[i] - 1) / 7.0, 0.0, 1.0))


static func around(i: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	var x := i % WorldCore.W
	var y := i / WorldCore.W
	if x > 0:
		out.append(i - 1)
	if x < WorldCore.W - 1:
		out.append(i + 1)
	if y > 0:
		out.append(i - WorldCore.W)
	if y < WorldCore.H - 1:
		out.append(i + WorldCore.W)
	return out


static func is_coast(w: WorldCore, cell: Vector2i) -> bool:
	return harbor(w, cell).x >= 0


static func harbor(w: WorldCore, cell: Vector2i) -> Vector2i:
	for r in range(1, 5):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var c := cell + Vector2i(dx, dy)
				if w.inside(c.x, c.y) and w.terrain[w.idx(c.x, c.y)] == WorldCore.WATER and w.height[w.idx(c.x, c.y)] < SHALLOW * 0.9:
					return c
	return Vector2i(-1, -1)


static func shore(w: WorldCore, cell: Vector2i) -> Vector2i:
	for r in range(1, 4):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var c := cell + Vector2i(dx, dy)
				if w.inside(c.x, c.y) and w.terrain[w.idx(c.x, c.y)] == WorldCore.WATER:
					return c
	return Vector2i(-1, -1)
