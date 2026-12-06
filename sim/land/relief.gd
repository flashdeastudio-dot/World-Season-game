@tool
class_name Relief
extends RefCounted


static func height_at(w: WorldCore, pos: Vector2) -> float:
	var c := Vector2i(pos.floor())
	if not w.inside(c.x, c.y):
		return 0.0
	return w.height[w.idx(c.x, c.y)]


static func step_factor(w: WorldCore, from: Vector2, to: Vector2) -> float:
	var dh := height_at(w, to) - height_at(w, from)
	var dist := maxf(0.05, from.distance_to(to))
	var slope := dh / dist
	var f := 1.0 - slope * Balance.RELIEF_UPHILL if slope > 0.0 else 1.0 - slope * Balance.RELIEF_DOWNHILL
	return clampf(f, Balance.RELIEF_MIN, Balance.RELIEF_MAX)


static func defense_bonus(w: WorldCore, cell: Vector2i, attacker_from: Vector2) -> float:
	var here := height_at(w, Vector2(cell) + Vector2(0.5, 0.5))
	var there := height_at(w, attacker_from)
	var bonus := 1.0 + maxf(0.0, here - there) * Balance.HIGH_GROUND_DEF * 4.0
	if w.terrain[w.idx(cell.x, cell.y)] == WorldCore.MOUNTAIN:
		bonus += 0.3
	return bonus


static func generate(w: WorldCore, noise: FastNoiseLite) -> void:
	var ridge := FastNoiseLite.new()
	ridge.seed = noise.seed + 17
	ridge.frequency = 0.035
	ridge.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	w.height.resize(WorldCore.N)
	for y in WorldCore.H:
		for x in WorldCore.W:
			var i := w.idx(x, y)
			var n := noise.get_noise_2d(x, y)
			var h := 0.42 + n * 0.35 + ridge.get_noise_2d(x, y) * 0.12
			match w.terrain[i]:
				WorldCore.MOUNTAIN:
					h = maxf(h, 0.72) + 0.1
				WorldCore.WATER:
					h = 0.05
			w.height[i] = clampf(h, 0.0, 1.0)
	_carve_banks(w)


static func _carve_banks(w: WorldCore) -> void:
	for y in WorldCore.H:
		for x in WorldCore.W:
			var i := w.idx(x, y)
			if w.terrain[i] != WorldCore.LAND:
				continue
			for d: Vector2i in [Vector2i(0, 1), Vector2i(0, -1), Vector2i(0, 2), Vector2i(0, -2)]:
				var nx := x + d.x
				var ny := y + d.y
				if w.inside(nx, ny) and w.terrain[w.idx(nx, ny)] == WorldCore.WATER:
					w.height[i] = minf(w.height[i], 0.18 + 0.08 * absi(d.y))
					break


static func from_terrain(w: WorldCore) -> void:
	w.height.resize(WorldCore.N)
	for i in WorldCore.N:
		var hashed := float((i * 2654435761) % 1000) / 1000.0
		match w.terrain[i]:
			WorldCore.MOUNTAIN:
				w.height[i] = 0.8 + hashed * 0.1
			WorldCore.WATER:
				w.height[i] = 0.05
			_:
				w.height[i] = 0.35 + hashed * 0.15
