@tool
class_name BodyGen
extends RefCounted

const REGOLITH := 13
const DUST := 14
const PLATFORM := 15
const DISC := 48.5


static func generate(w: World, kind: String, seed_value: int) -> void:
	w.body = kind
	w.rng.seed = seed_value
	w.season.resize(WorldCore.N)
	w.strength.resize(WorldCore.N)
	w.terrain.resize(WorldCore.N)
	w.biome.resize(WorldCore.N)
	w.cut.resize(WorldCore.N)
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.frequency = 0.05
	var fine := FastNoiseLite.new()
	fine.seed = seed_value + 3
	fine.frequency = 0.16
	for y in WorldCore.H:
		for x in WorldCore.W:
			var i := w.idx(x, y)
			w.season[i] = WorldCore.NONE
			w.strength[i] = 0.5
			var n := noise.get_noise_2d(x, y)
			var f := fine.get_noise_2d(x, y)
			match kind:
				"moon":
					w.terrain[i] = WorldCore.WATER if n < -0.42 else (WorldCore.MOUNTAIN if n > 0.38 + f * 0.1 else WorldCore.LAND)
					w.biome[i] = REGOLITH
				"mars":
					w.terrain[i] = WorldCore.MOUNTAIN if n > 0.42 else WorldCore.LAND
					w.biome[i] = DUST
				_:
					w.terrain[i] = WorldCore.LAND if n + f * 0.4 > 0.18 else (WorldCore.MOUNTAIN if n + f * 0.4 > 0.12 else WorldCore.WATER)
					w.biome[i] = PLATFORM
	match kind:
		"moon":
			for k in 26:
				_crater(w, Vector2(w.rng.randf_range(6, WorldCore.W - 6), w.rng.randf_range(5, WorldCore.H - 5)), w.rng.randf_range(2.5, 7.5))
		"mars":
			_canyon(w)
			for k in 3:
				_volcano(w, Vector2(w.rng.randf_range(20, WorldCore.W - 20), w.rng.randf_range(15, WorldCore.H - 15)), w.rng.randf_range(5.0, 9.0))
			_caps(w)
	if kind == "moon":
		_disc(w)
	Relief.generate(w, noise)
	MapGen.depth(w)


static func outside(x: float, y: float) -> bool:
	return Vector2(x - WorldCore.W * 0.5, y - WorldCore.H * 0.5).length() > DISC


static func fit_moon(w: World) -> void:
	_disc(w)
	w.deposits.assign(w.deposits.filter(func(d: Dictionary) -> bool: return not outside(d["pos"].x + 0.5, d["pos"].y + 0.5)))
	for p in w.peoples:
		for k in range(p.settlements.size() - 1, -1, -1):
			var c: Vector2i = p.settlements[k].pos
			if outside(c.x + 0.5, c.y + 0.5):
				w.remove_settlement(p, k)
	w._rebuild_caches()


static func _disc(w: World) -> void:
	for y in WorldCore.H:
		for x in WorldCore.W:
			if outside(x + 0.5, y + 0.5):
				var i := w.idx(x, y)
				w.terrain[i] = WorldCore.WATER
				w.biome[i] = PLATFORM


static func _crater(w: World, c: Vector2, r: float) -> void:
	for i in w.cells_in(c, r + 1.2):
		var d := (Vector2(i % WorldCore.W, i / WorldCore.W) + Vector2(0.5, 0.5)).distance_to(c)
		if d > r - 0.6:
			w.terrain[i] = WorldCore.MOUNTAIN
		elif d < r * 0.35 and r > 5.0:
			w.terrain[i] = WorldCore.WATER
		else:
			w.terrain[i] = WorldCore.LAND


static func _canyon(w: World) -> void:
	var at := Vector2(18.0, WorldCore.H * 0.55)
	var dir := Vector2.RIGHT
	for step in 150:
		var cell := Vector2i(at.floor())
		if not w.inside(cell.x, cell.y):
			break
		for dy in range(-1, 2):
			if w.inside(cell.x, cell.y + dy):
				w.terrain[w.idx(cell.x, cell.y + dy)] = WorldCore.WATER
		dir = dir.rotated(w.rng.randf_range(-0.35, 0.35)).normalized()
		dir.y = clampf(dir.y, -0.4, 0.4)
		at += dir


static func _volcano(w: World, c: Vector2, r: float) -> void:
	for i in w.cells_in(c, r):
		var d := (Vector2(i % WorldCore.W, i / WorldCore.W) + Vector2(0.5, 0.5)).distance_to(c)
		w.terrain[i] = WorldCore.MOUNTAIN if d < r * 0.85 else WorldCore.LAND


static func _caps(w: World) -> void:
	for y in WorldCore.H:
		for x in WorldCore.W:
			if y < 5 or y >= WorldCore.H - 5:
				var i := w.idx(x, y)
				w.biome[i] = Biomes.GLACIER
				w.terrain[i] = WorldCore.LAND
