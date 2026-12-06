@tool
class_name Borders
extends RefCounted

const EVERY := 8
const START_RADIUS := 3.5
const VOID_PUSH := 0.09
const CONTEST := 0.5


static func radius(p: People, st: Settlement) -> float:
	var lv := People.level(st.pop)
	return 3.2 + lv * 1.1 + mini(p.era, 4) * 0.4 + 0.7 * Buildings.level_of(st, "temple")


static func claim_start(w: World) -> void:
	for p in w.peoples:
		for st in p.settlements:
			for i in w.cells_in(Vector2(st.pos) + Vector2(0.5, 0.5), START_RADIUS):
				if w.terrain[i] != WorldCore.WATER and w.season[i] == WorldCore.NONE:
					w.set_season(i, p.season, 0.8)


static func update(w: World) -> void:
	for p in w.peoples:
		if (w.day + p.season * 2) % EVERY != 0:
			continue
		var push := VOID_PUSH * (1.0 + 0.1 * p.era) * Seasons.mult(p, "defense")
		for st in p.settlements:
			_around(w, p, st, push)


static func _around(w: World, p: People, st: Settlement, push: float) -> void:
	var pos: Vector2i = st.pos
	var r := radius(p, st)
	var n := ceili(r)
	var r2 := r * r
	for dy in range(-n, n + 1):
		var y := pos.y + dy
		if y < 0 or y >= WorldCore.H:
			continue
		for dx in range(-n, n + 1):
			var x := pos.x + dx
			var d2 := dx * dx + dy * dy
			if x < 0 or x >= WorldCore.W or d2 > r2:
				continue
			var i := y * WorldCore.W + x
			if (w.season[i] == p.season and w.strength[i] >= 1.0) or w.terrain[i] == WorldCore.WATER:
				continue
			_claim(w, p, i, 1.0 - sqrt(d2) / r, push)


static func _claim(w: World, p: People, i: int, power: float, push: float) -> void:
	var owner := w.season[i]
	var gain := 0.05 + 0.12 * power
	if owner == p.season:
		if w.strength[i] < 1.0:
			w.set_strength(i, minf(1.0, w.strength[i] + gain))
	elif owner == WorldCore.NONE:
		w.set_season(i, p.season, 0.25 + 0.25 * power)
	elif owner == WorldCore.VOID:
		var st := w.strength[i] - push * (0.4 + power) / Balance.CLOUD_VOID_RESIST
		if st <= 0.0:
			w.set_season(i, p.season, 0.2)
		else:
			w.set_strength(i, st)
	elif w.settle_grid[i] == -1:
		var left := w.strength[i] - gain * CONTEST
		if left <= 0.0:
			w.set_season(i, p.season, 0.2)
		else:
			w.set_strength(i, left)


static func reach(w: WorldCore, s: int, at: Vector2, dist: float) -> bool:
	for st in w.peoples[s].settlements:
		if (Vector2(st.pos) + Vector2(0.5, 0.5)).distance_to(at) <= dist:
			return true
	for a in w.peoples[s].armies:
		if Vector2(a.pos).distance_to(at) <= 6.0:
			return true
	return false


static func reset_owners(w: World) -> void:
	for i in WorldCore.N:
		if w.season[i] != WorldCore.VOID and not (w.terrain[i] == WorldCore.WATER and w.season[i] == WorldCore.WINTER):
			w.set_season(i, WorldCore.NONE, 0.5)
	claim_start(w)
